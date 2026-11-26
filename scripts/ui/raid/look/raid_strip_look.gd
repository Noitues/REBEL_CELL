class_name RaidStripLook
extends Control
## The raid strip in the raid look (set 7, direction C: pictograms and numbers for everything live) on glass: the
## core tape (shield glyph, one cell per core point, kept / lost, and the number), the rounds as diamonds (the one now
## lit), leaked units as the drop and number (HUD1: credits and Heat are the HUD bar's). Sits in
## the `RaidStrip` seam in place of its worded labels (which stay in the tree, hidden). View only.

const NODE_NAME := "RaidStripLook"

var look: RaidLook = RaidLook.shared()
var core: int = 0
var core_max: int = 0
var round_now: int = 1
var rounds: int = 0
var credits: int = 0
var leaked: int = 0
var heat: int = 0
## RH1: the HQ integrity this raid cost (the aftermath record's hqDmg); shown only when above 0, in the raid's own strip.
var hq_dmg: int = 0


func _ready() -> void:
	name = NODE_NAME
	mouse_filter = Control.MOUSE_FILTER_PASS


## Sets what the strip shows and sizes it (Call Down from the skin).
func show_values(p_core: int, p_core_max: int, p_round: int, p_rounds: int, p_credits: int, p_leaked: int, p_heat: int, p_hq_dmg: int = 0) -> void:
	core = p_core
	core_max = p_core_max
	round_now = p_round
	rounds = p_rounds
	credits = p_credits
	leaked = p_leaked
	heat = p_heat
	hq_dmg = p_hq_dmg
	# SC4a: the heart is this raid's CORE pool, not the campaign's HQ integrity (the tape over the board).
	UiTip.note(self, TranslationServer.translate("CORE %d / %d: this raid's pool, not HQ integrity") % [core, core_max])
	custom_minimum_size = Vector2(_layout(false), look.glyph_px + look.strip_pad * 2.0)
	queue_redraw()


func _draw() -> void:
	_layout(true)


func _num(x: float, cy: float, t: String, draw: bool) -> float:
	var f: Font = Palette.display()
	if draw:
		draw_string(f, Vector2(x, cy + f.get_ascent(look.number_px) * 0.4), t, HORIZONTAL_ALIGNMENT_LEFT, -1, look.number_px, look.number_ink)
	return f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, look.number_px).x


## Lays the strip out from the left (drawing when `draw`); returns its width.
func _layout(draw: bool) -> float:
	var h: float = look.glyph_px + look.strip_pad * 2.0
	var cy: float = h * 0.5
	if draw:
		draw_rect(Rect2(Vector2.ZERO, size), look.glass)
		draw_rect(Rect2(Vector2.ZERO, size), look.glass_edge, false, look.glass_edge_px)
	var x: float = look.strip_pad
	var g: float = look.glyph_px
	# Core tape.
	if draw:
		RaidGlyphs.draw(self, look, look.glyph_core, Vector2(x + g * 0.5, cy), g, look.heart)
	x += g + look.strip_pad * 0.5
	for on in RaidLookMarks.core_cells(core, core_max):
		if draw:
			var r := Rect2(Vector2(x, cy - look.core_cell.y * 0.5), look.core_cell)
			draw_rect(r, look.core_on if on else look.core_off)
			draw_rect(r, look.glyph_ink, false, 1.0)
		x += look.core_cell.x + 2.0
	x += look.strip_pad * 0.5
	x += _num(x, cy, str(core), draw) + look.strip_gap
	# Rounds.
	for m in RaidLookMarks.round_marks(round_now, rounds):
		if draw:
			var c := Vector2(x + look.round_px, cy)
			var d := PackedVector2Array([c + Vector2(0, -look.round_px), c + Vector2(look.round_px, 0), c + Vector2(0, look.round_px), c + Vector2(-look.round_px, 0)])
			if m == RaidLookMarks.ROUND_NOW:
				draw_colored_polygon(d, look.round_now)
			else:
				d.append(d[0])
				draw_polyline(d, look.round_now if m == RaidLookMarks.ROUND_DONE else look.round_off, 2.0, true)
		x += look.round_px * 2.0 + 4.0
	x += look.strip_gap
	# Leaked.
	if draw:
		RaidGlyphs.draw(self, look, look.glyph_leak, Vector2(x + g * 0.5, cy), g, look.leak_color)
	x += g + 2.0
	x += _num(x, cy, str(leaked), draw) + look.strip_pad
	# RH1: what the raid cost HQ (only once the rules have the number: the aftermath)
	if hq_dmg > 0:
		x += look.strip_gap
		var word: String = TranslationServer.translate("HQ -%d") % hq_dmg
		if draw:
			var f: Font = Palette.display()
			draw_string(f, Vector2(x, cy + f.get_ascent(look.number_px) * 0.4), word, HORIZONTAL_ALIGNMENT_LEFT, -1, look.number_px, look.leak_color)
		x += Palette.display().get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, look.number_px).x + look.strip_pad
	return x
