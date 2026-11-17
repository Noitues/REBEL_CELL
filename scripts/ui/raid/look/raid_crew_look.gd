class_name RaidCrewLook
extends Control
## CREW in the raid look (designer ruling 4, option B; set 7): the full roster as vinyl stickers in their class
## colour and die-cut, two per row: callsign, class glyph and level pips (no role or level words); each held weapon
## as a dark slanted gear tag with its glyph (or its abbreviation where the set has no glyph) and its stars. An
## operative away from this raid is grey vinyl. The pencil under a sticker (a tick for a placed operative, the kill
## tally, an away one's site in red, "salvage kept" at `salvage_word_at`) is laid by the skin on the screen's one pencil
## layer at `foot_of` (the kit's wax, test_b1b_wax_pencil). Sits at the
## top of the `CrewPanel` seam; the placement controls under it stay build's. View only.

## A pressed gear tag (S8e hold seam, A-135 gap 3): the weapon's piece id ("w:ID"); the view holds it, as `Hold_`.
signal gear_pressed(pid: String)

const NODE_NAME := "CrewRoster"
## The star's points and inner radius (share of the outer).
const STAR_POINTS := 5
const STAR_INNER := 0.45
## The gear tag's slant (share of its height) and how far it overhangs the sticker's top right (share of its size).
const TAG_SLANT := 0.3
const TAG_OVERHANG := Vector2(0.25, 0.45)
## Up to this many gear tags per sticker (the rest are in the build's rows under it).
const MAX_TAGS := 2
## Critic r1 (raid 2): a second tag fans up and right behind the first (shares of the tag's size), never down over
## the callsign.
const TAG_FAN := Vector2(0.28, -0.42)

var look: RaidLook = RaidLook.shared()
var deface: DefaceLook = DefaceLook.shared()
## RaidLookMarks.roster entries.
var roster: Array[Dictionary] = []
## Art lane B batch 4 (A-159 b): crew id -> RaidCrewStates state (the chip under the sticker; {} = none), crew id ->
## levels gained this raid (LEVEL UP over the sticker; only those above 0), and the salvage kept ([{cs, k, st, glyph, abbr}]).
var states: Dictionary = {}
var levels: Dictionary = {}
var salvage: Array[Dictionary] = []


func _ready() -> void:
	name = NODE_NAME
	mouse_filter = Control.MOUSE_FILTER_PASS  # the gear tags take a press (hold seam); the rest passes on


## Sets the roster and sizes the control (Call Down from the skin).
func show_roster(p_roster: Array[Dictionary]) -> void:
	roster = p_roster
	_size_to_fit()


## Sets the crew's state chips, LEVEL UP chips and salvage (Call Down from the skin, after `show_roster`).
func show_states(p_states: Dictionary, p_levels: Dictionary = {}, p_salvage: Array[Dictionary] = []) -> void:
	states = p_states
	levels = p_levels
	salvage = p_salvage
	_size_to_fit()


func _size_to_fit() -> void:
	var cols: int = maxi(1, look.roster_columns)
	var rows_n: int = ceili(float(roster.size()) / float(cols))
	custom_minimum_size = Vector2(cols * (look.sticker_size.x + look.sticker_gap.x), rows_n * (_top() + look.sticker_size.y + look.sticker_gap.y)
		+ look.sticker_gap.y * 0.5 + (look.salvage_h if not salvage.is_empty() else 0.0))
	queue_redraw()


## The band over each row the LEVEL UP chips take (px; 0 without one).
func _top() -> float:
	return look.result_band_px if not levels.is_empty() else 0.0


## The centre of roster sticker `i` (local px).
func centre_of(i: int) -> Vector2:
	var cols: int = maxi(1, look.roster_columns)
	var cell := look.sticker_size + look.sticker_gap
	return Vector2((i % cols) * cell.x + cell.x * 0.5, (i / cols) * (cell.y + _top()) + _top() + look.sticker_size.y * 0.5 + look.sticker_gap.y * 0.5)


## The roster place of the operative with crew id `id` (-1 = not shown).
func index_of(id: int) -> int:
	for i in roster.size():
		if int(roster[i].get("id", -1)) == id:
			return i
	return -1


## Sticker `i`'s box (local px): its die-cut body round its centre.
func sticker_rect(i: int) -> Rect2:
	return Rect2(centre_of(i) - look.sticker_size * 0.5, look.sticker_size)


## The state chip's words under sticker `i` ("" = none).
func state_word(i: int) -> String:
	var st: String = String(states.get(int(roster[i].get("id", -1)), "")) if i >= 0 and i < roster.size() else ""
	return tr(st.replace("_", " ").to_upper()) if st != "" else ""


## The state chip's size under sticker `i` (px; zero = none).
func state_chip_size(i: int) -> Vector2:
	var w: String = state_word(i)
	if w == "":
		return Vector2.ZERO
	var f: Font = Palette.display()
	return Vector2(f.get_string_size(w, HORIZONTAL_ALIGNMENT_LEFT, -1, look.crew_state_px).x, f.get_ascent(look.crew_state_px)) + look.crew_chip_pad * 2.0


## True when sticker `i` is grey vinyl: away from this raid, or a state that is not fighting here (OFF, FELL BACK).
func is_grey(i: int) -> bool:
	var e: Dictionary = roster[i]
	return String(e["state"]) == RaidLookMarks.AWAY if states.is_empty() else RaidCrewStates.GREY.has(String(states.get(int(e.get("id", -1)), "")))


## Where the pencil under sticker `i` goes (local px).
func foot_of(i: int) -> Vector2:
	return centre_of(i) + Vector2(0.0, look.sticker_size.y * 0.5 + look.sticker_gap.y * 0.35)


## The centre of gear tag `t` on sticker `i` (local px).
func tag_centre(i: int, t: int) -> Vector2:
	var body: Vector2 = look.sticker_size * 0.84
	return centre_of(i) + Vector2(body.x * 0.5 - look.gear_size.x * TAG_OVERHANG.x, -body.y * 0.5 + look.gear_size.y * TAG_OVERHANG.y) \
		+ look.gear_size * TAG_FAN * float(t)


## The weapon piece id under local point `p` ("" = no pressable tag there).
func tag_at(p: Vector2) -> String:
	for i in roster.size():
		var gear: Array = roster[i]["weapons"]
		for t in mini(MAX_TAGS, gear.size()):
			if Rect2(tag_centre(i, t) - look.gear_size * 0.5, look.gear_size).has_point(p):
				return String((gear[t] as Dictionary).get("pid", ""))
	return ""


func _gui_input(e: InputEvent) -> void:
	var mb := e as InputEventMouseButton
	if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	var pid: String = tag_at(mb.position)
	if pid != "":
		gear_pressed.emit(pid)
		accept_event()


func _draw() -> void:
	for i in roster.size():
		_sticker(i, roster[i])
	for i in roster.size():
		_state_chip(i)
		_result_chips(i)
	_salvage()


## The state chip under sticker `i` (HERE / HELPS / AT HQ / OFF / FELL BACK / DEFENDS), at its pencil foot.
func _state_chip(i: int) -> void:
	var w: String = state_word(i)
	if w == "":
		return
	var st: String = String(states[int(roster[i]["id"])])
	var sz: Vector2 = state_chip_size(i)
	_chip(Rect2(foot_of(i) - sz * 0.5, sz), w, look.crew_state_px, look.crew_state_fills.get(st, Palette.TEXT_LO), look.crew_state_inks.get(st, Palette.INK))


## LEVEL UP over sticker `i` on the result, when the operative gained a level this raid (crewStats `up`).
func _result_chips(i: int) -> void:
	if int(levels.get(int(roster[i].get("id", -1)), 0)) <= 0:
		return
	var f: Font = Palette.display()
	var top: Vector2 = centre_of(i) - Vector2(0.0, look.sticker_size.y * 0.5)
	var lw: String = tr("LEVEL UP")
	var lsz := Vector2(f.get_string_size(lw, HORIZONTAL_ALIGNMENT_LEFT, -1, look.level_up_px).x, f.get_ascent(look.level_up_px)) + look.stop_chip_pad * 2.0
	draw_set_transform(top - Vector2(0.0, lsz.y * 0.5 + deface.keyline_px * 2.0), deg_to_rad(look.level_up_tilt_deg), Vector2.ONE)
	var lr := Rect2(-lsz * 0.5, lsz)
	draw_rect(lr.grow(deface.keyline_px * 2.0), deface.die_cut)
	_chip(lr, lw, look.level_up_px, look.level_up_fill, look.level_up_ink)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## "salvage kept" under the roster: the first kept weapon's gear tag (the pencil beside it is the skin's).
func _salvage() -> void:
	if salvage.is_empty() or roster.is_empty():
		return
	_tag(_salvage_tag_centre(), salvage[0], 1.0)


func _salvage_tag_centre() -> Vector2:
	return Vector2(look.gear_size.x * 0.5 + look.sticker_gap.x, custom_minimum_size.y - look.salvage_h * 0.5)


## The words "salvage kept" beside the kept weapon's tag ("" = no salvage shown).
func salvage_word() -> String:
	return tr("salvage kept") if not salvage.is_empty() and not roster.is_empty() else ""


## The centre of the pencil "salvage kept" beside the kept weapon's tag (local px), for the skin's pencil layer.
func salvage_word_at() -> Vector2:
	var tag_c: Vector2 = _salvage_tag_centre()
	return Vector2(tag_c.x + look.gear_size.x * 0.5 + look.sticker_gap.x + PencilSet.word_size(salvage_word(), look.salvage_px).x * 0.5, tag_c.y)


## A die-cut chip: `fill` with an ink edge, `word` in Anton `px` and `ink`, centred in `r`.
func _chip(r: Rect2, word: String, px: int, fill: Color, ink: Color) -> void:
	var f: Font = Palette.display()
	draw_rect(r.grow(deface.keyline_px), Palette.INK)
	draw_rect(r, fill)
	var tw: float = f.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	draw_string(f, Vector2(r.get_center().x - tw * 0.5, r.end.y - look.crew_chip_pad.y - f.get_descent(px) * 0.4), word, HORIZONTAL_ALIGNMENT_LEFT, -1,
		px, ink)


func _sticker(i: int, e: Dictionary) -> void:
	var c: Vector2 = centre_of(i)
	var away: bool = is_grey(i)
	var tilt: float = look.sticker_tilt_deg * (1.0 if i % 2 == 0 else -1.0)
	var body: Vector2 = look.sticker_size * 0.84
	var shape: PackedVector2Array = DefaceDraw.silhouette(look.class_shape(String(e["cls"])), body)
	var alpha: float = look.away_alpha if away else 1.0
	draw_set_transform(c, deg_to_rad(tilt), Vector2.ONE)
	DefaceDraw.die_cut(self, shape, look.class_color(String(e["cls"])), deface, deface.die_cut_for(look.callsign_px), away)
	var g: String = String(look.class_glyphs.get(String(e["cls"]), ""))
	RaidGlyphs.draw(self, look, g, Vector2(0.0, -body.y * 0.24), look.class_glyph_px, look.glyph_fill, alpha)
	var f: Font = Palette.display()
	var cs: String = String(e["cs"])
	var w: float = f.get_string_size(cs, HORIZONTAL_ALIGNMENT_LEFT, -1, look.callsign_px).x
	var base := Vector2(-w * 0.5, body.y * 0.1 + f.get_ascent(look.callsign_px) * 0.4)
	var key: Color = DefaceDraw.grey(deface.keyline, deface.disabled_alpha) if away else deface.keyline
	draw_string_outline(f, base, cs, HORIZONTAL_ALIGNMENT_LEFT, -1, look.callsign_px, int(deface.keyline_px * 2.0), key)
	draw_string(f, base, cs, HORIZONTAL_ALIGNMENT_LEFT, -1, look.callsign_px, Color(deface.die_cut, alpha))
	var lv: int = maxi(1, int(e["lv"]))
	var py: float = body.y * 0.34
	for p in lv:
		draw_circle(Vector2((p - (lv - 1) * 0.5) * look.pip_px * 3.0, py), look.pip_px, Color(look.pip_on, alpha))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var gear: Array = e["weapons"]
	for t in range(mini(MAX_TAGS, gear.size()) - 1, -1, -1):  # the first tag on top of the fan
		_tag(tag_centre(i, t), gear[t], alpha)


func _tag(c: Vector2, w: Dictionary, alpha: float) -> void:
	draw_gear_tag(self, look, deface, c, w, alpha)


## A gear tag on canvas item `ci` centred at `c`, `k` times the roster's size (critic r1 raid 1: the board's placed and
## held weapons are the same sticker): the dark slanted tag with a die-cut edge, its glyph (or abbreviation) and stars.
static func draw_gear_tag(ci: CanvasItem, look: RaidLook, deface: DefaceLook, c: Vector2, w: Dictionary, alpha: float, k: float = 1.0) -> void:
	var h := look.gear_size * 0.5 * k
	var sl: float = look.gear_size.y * TAG_SLANT * k
	var poly := PackedVector2Array([c + Vector2(-h.x + sl, -h.y), c + Vector2(h.x, -h.y), c + Vector2(h.x - sl, h.y), c + Vector2(-h.x, h.y)])
	var cut: Array = Geometry2D.offset_polygon(poly, 2.0 * k, Geometry2D.JOIN_ROUND)
	for p in cut:
		ci.draw_colored_polygon(p, Color(deface.die_cut, alpha))
	ci.draw_colored_polygon(poly, Color(look.gear_tag, alpha))
	var gx: float = c.x - h.x * 0.35
	if not RaidGlyphs.draw(ci, look, String(w["glyph"]), Vector2(gx, c.y), look.gear_glyph_px * k, look.glyph_fill, alpha):
		var f: Font = Palette.display()
		var t: String = String(w["abbr"])
		var px: int = roundi(look.number_px * k)
		var tw: float = f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		ci.draw_string(f, Vector2(gx - tw * 0.5, c.y + f.get_ascent(px) * 0.4), t, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(look.glyph_fill, alpha))
	var st: int = int(w["st"])
	for s in st:
		draw_star(ci, Vector2(c.x + h.x * 0.45, c.y + (s - (st - 1) * 0.5) * look.gear_star_px * 2.2 * k), look.gear_star_px * k, Color(look.gear_star, alpha))


## A five-point star on `ci` at `c`, outer radius `r`.
static func draw_star(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for k in STAR_POINTS * 2:
		var a: float = -PI * 0.5 + PI * k / STAR_POINTS
		pts.append(c + Vector2.from_angle(a) * (r if k % 2 == 0 else r * STAR_INNER))
	ci.draw_colored_polygon(pts, col)
