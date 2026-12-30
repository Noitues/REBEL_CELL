class_name RaidBoardBeads
extends RefCounted
## One bead under a unit per step it is still held, in the colour of what holds it: under its symbol on the map, on the road under its model.

const BEAD := Vector2(6.5, 17.0)
## More are not counted.
const MOST := 6

var look: RaidBoardLookData
var _marks: RaidBoardMarks


func _init(p_marks: RaidBoardMarks) -> void:
	_marks = p_marks
	look = p_marks.look


## The colour of what holds unit `held`: a trap's own; a wall, a gate or a stall is ours, and lime.
func color_of(held: Dictionary) -> Color:
	return look.trap_color(String(held["by"])) if String(held["by"]) != "" else look.border


## What stands under the symbol of unit `_u` at `_at` (px), `_r` big. False: the beads or the tick, as the marks draw them.
func below(_on: CanvasItem, _u: Dictionary, _at: Vector2, _r: float) -> bool:
	return false


## The sticker of trap `t` on the map at `at` (px), `r` big.
func trap(on: CanvasItem, t: Dictionary, at: Vector2, r: float, color: Color, lift: float, alpha: float) -> void:
	RaidBoardGlyphs.trap_sticker(on, t["kind"], at, r, color, lift, 0.0, alpha)


## The corners whose trap does not peel off between frames `_before` and `_now`: it was not sprung, a scout cut it through.
static func cut_through(_before: Dictionary, _now: Dictionary) -> Array[int]:
	return []


## On the map: under the symbol of unit `held` at `at` (px), `r` big.
func under_symbol(on: CanvasItem, held: Dictionary, at: Vector2, r: float) -> void:
	var c := color_of(held)
	var k := _marks.k()
	var n := mini(MOST, int(held["hold"]))
	for i in n:
		var p := at + Vector2((i - (n - 1) * 0.5) * 10.0 * k, r * 1.5)
		on.draw_circle(p, 6.0 * k, Palette.VINYL_INK, true, -1.0, true)
		on.draw_circle(p, 4.2 * k, c, true, -1.0, true)


## Under a model that is held: one bead per step it still holds, in the colour of what holds it.
func under_models(on: CanvasItem) -> void:
	if _marks.stage.near() < 0.5:
		return
	var told := PackedVector2Array()
	for u: Dictionary in _marks.frame()["units"]:
		var held := _marks.held(u)
		var n := mini(MOST, int(held["hold"]))
		if n <= 0 or not _marks.spots().has(int(u["id"])) or _marks.walks(int(u["id"])):
			continue
		var c := color_of(held)
		var at := _marks.stage.pixel(_marks.spots()[int(u["id"])]) + Vector2(0, BEAD.y * 0.5 * _marks.k() + _marks.stage.figures.below(int(u["id"])) * _marks.stage.px(1.0))  # JOIN (acts): clear of its feet
		if Array(told).any(func(p: Vector2) -> bool: return p.distance_to(at) < BEAD.y * 2.4 * _marks.k()):
			continue  # one tag tells it for all who stand together
		told.append(at)
		var pill := Vector2((n - 1) * BEAD.y * 0.23, 0) * _marks.k()
		for end: Vector2 in [-pill, pill]:
			on.draw_circle(at + end, BEAD.x * 1.0 * _marks.k(), Palette.VINYL_INK, true, -1.0, true)
		on.draw_line(at - pill, at + pill, Palette.VINYL_INK, BEAD.x * 2.0 * _marks.k())
		for i in n:
			var p := at + Vector2((i - (n - 1) * 0.5) * BEAD.y * 0.46 * _marks.k(), 0)
			on.draw_circle(p, BEAD.x * 0.8 * _marks.k(), Palette.VINYL_INK, true, -1.0, true)
			on.draw_circle(p, BEAD.x * 0.56 * _marks.k(), c, true, -1.0, true)
