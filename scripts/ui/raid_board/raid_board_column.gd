class_name RaidBoardColumn
extends Control
## The raid's column as the intercepted order lists it: one row per group, a mark per unit; the group on the way is
## inked, a unit that is out is struck through in red pencil.

const ROW := 24.0
const MARK := 6.5
const GAP := 17.0
const NUMBER := 22.0

var look: RaidBoardLookData
var _units: Array = []
var _round := 0


func _init(p_look: RaidBoardLookData) -> void:
	look = p_look
	name = "Column"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Shows `units` (the frame's) in round `round_now`.
func show_units(units: Array, round_now: int) -> void:
	_units = units
	_round = round_now
	var most := 0
	for u: Dictionary in units:
		most = maxi(most, int(u["group"]))
	custom_minimum_size = Vector2(150, ROW * (most + 1))
	queue_redraw()


func _draw() -> void:
	var at := {}
	var counts := {}
	for u: Dictionary in _units:
		counts[int(u["group"])] = int(counts.get(int(u["group"]), 0)) + 1
	var font := Palette.paper_bold()
	var px := UiTheme.font_px(UiTheme.LABEL)
	for u: Dictionary in _units:
		var g := int(u["group"])
		if not at.has(g):
			at[g] = NUMBER
			draw_string(font, Vector2(0, ROW * g + ROW * 0.68), str(g + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, px, Palette.INK if g <= _round else Palette.PAPER_INK_SOFT)
		var p := Vector2(at[g] + MARK, ROW * (g + 0.5))
		at[g] += minf(GAP, (size.x - NUMBER - MARK) / counts[g])
		var ring := RaidBoardGlyphs.unit_shape(u["kind"], p, MARK)
		if g <= _round:
			draw_colored_polygon(ring, Palette.INK if not u["out"] else Color(Palette.INK, 0.35))
		else:
			RaidBoardGlyphs.outline(self, ring, Palette.PAPER_INK_SOFT, 2.0)
		if u["out"]:
			draw_line(p + Vector2(-MARK, MARK) * 1.2, p + Vector2(MARK, -MARK) * 1.2, Palette.PENCIL_THREAT, 3.0, true)
