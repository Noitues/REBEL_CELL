class_name RaidBoardColumn
extends Control
## The raid's column as the intercepted order lists it: one row per group, a mark per unit; the group on the way is
## inked, a unit that is out is struck through in red pencil.

const ROW := 24.0
const MARK := 6.5
const GAP := 17.0
const NUMBER := 22.0
## Seconds the pencil takes over one unit.
const STROKE := 0.16

var look: RaidBoardLookData
var _units: Array = []
var _round := 0
var _out: Dictionary = {}  # unit id -> seconds until its stroke is done


func _init(p_look: RaidBoardLookData) -> void:
	look = p_look
	name = "Column"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Shows `units` (the frame's) in round `round_now`; who went out only now is struck through after `wait` seconds (0: is so already).
func show_units(units: Array, round_now: int, wait: float = 0.0) -> void:
	var before := _out
	_out = {}
	for u: Dictionary in units:
		if u["out"]:
			_out[int(u["id"])] = float(before.get(int(u["id"]), wait + STROKE)) if wait > 0.0 else 0.0
	_units = units
	_round = round_now
	var most := 0
	for u: Dictionary in units:
		most = maxi(most, int(u["group"]))
	custom_minimum_size = Vector2(150, ROW * (most + 1))
	queue_redraw()


func _process(delta: float) -> void:
	for id: int in _out:
		if float(_out[id]) > 0.0:
			_out[id] = maxf(0.0, float(_out[id]) - delta)
			queue_redraw()


## How much of the stroke through unit `id` is drawn (0 to 1).
func stroke(id: int) -> float:
	return 1.0 - clampf(float(_out[id]) / STROKE, 0.0, 1.0) if _out.has(id) else 0.0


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
		var struck := stroke(int(u["id"]))
		var p := Vector2(at[g] + MARK, ROW * (g + 0.5))
		at[g] += minf(GAP, (size.x - NUMBER - MARK) / counts[g])
		var ring := RaidBoardGlyphs.unit_shape(u["kind"], p, MARK)
		if g <= _round:
			draw_colored_polygon(ring, Palette.INK if struck < 1.0 else Color(Palette.INK, 0.35))
		else:
			RaidBoardGlyphs.outline(self, ring, Palette.PAPER_INK_SOFT, 2.0)
		if struck > 0.0:
			draw_line(p + Vector2(-MARK, MARK) * 1.2, p + Vector2(MARK, -MARK) * 1.2 * (2.0 * struck - 1.0), Palette.PENCIL_THREAT, 3.0, true)
