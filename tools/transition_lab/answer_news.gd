class_name AnswerNews
extends Control
## Lab: the marks only the city's answers have, over the city view's own: a choice that waits (at a photo, at our HQ), a power
## their boss has lost, the Heat line at the moment it is crossed, a level's number.

const WAITS := 13.0
## So much larger when the pointer is on it, and where its word stands from the house.
const HOT := 1.3
const CHOOSE_AT := Vector2(48, -16)
## A tower's bar `bar` hangs in the middle of its storey; the foot below takes this share of the height (see `CityViewTower`).
const FOOT := 0.16

var stage: CityViewGround
var state: Dictionary = {}
## The pointer is on our HQ while a choice waits there.
var hot := false


func _init(p_stage: CityViewGround) -> void:
	stage = p_stage
	name = "News"


## How high (metres) bar `bar`, counted from the foot, hangs on a tower `high` metres high.
static func bar_height(high: float, bar: int) -> float:
	return high * (FOOT + (1.0 - FOOT) * (bar + 0.5) / CityViewTower.BARS)


func show_state(p_state: Dictionary) -> void:
	state = p_state
	queue_redraw()


func _draw() -> void:
	if state.is_empty():
		return
	if state.has("power_goes"):  # the tower's bar itself is `CityViewGround.set_tower`'s; the only flash of the city, so the eye finds it
		var flash := float(state["power_goes"])
		var c := stage.pixel(stage.at(CityViewModel.THEIRS), bar_height(stage.look.tower_size.y, int(state["bar"])))
		draw_circle(c, 34.0 * flash, Color(Palette.PENCIL_THREAT, 0.4 * flash), true, -1.0, true)
		draw_line(c - Vector2(8.0 + 18.0 * flash, 0), c + Vector2(8.0 + 18.0 * flash, 0), Color(Palette.TEXT_HI, minf(1.0, flash * 2.0)), 3.0 + 6.0 * flash)
		var fly := 1.0 - flash
		for i in 6:  # it bursts into the bits it was made of
			var at := c + Vector2((i - 2.5) * (5.0 + 12.0 * fly), 5.0 - (i % 3) * 9.0 * fly + 26.0 * fly * fly)
			draw_string(Palette.display(), at, str(i % 2), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Palette.PENCIL_THREAT)
	for spot: Array in state.get("waits", []):  # [site, px beside it]
		_waits(stage.pixel(stage.at(int(spot[0]))) + (spot[1] as Vector2), (float(spot[2]) if spot.size() > 2 else 1.0) * (HOT if hot and int(spot[0]) == CityViewModel.HOME else 1.0))
	if hot:
		CityViewSigns.words(self, tr("CHOOSE"), stage.pixel(stage.at(CityViewModel.HOME)) + CHOOSE_AT, 22, Palette.CELL_ACID)  # TR
	if state.has("level_at"):
		var l: Array = state["level_at"]
		var at := stage.pixel(stage.at(int(l[0]))) + (l[1] as Vector2)
		draw_circle(at, WAITS, Palette.VINYL_EXTRUDE, true, -1.0, true)
		draw_string(Palette.display(), at + Vector2(-13, 7), str(l[2]), HORIZONTAL_ALIGNMENT_CENTER, 26, 18, Palette.CELL_ACID)
	if state.has("crossed"):
		var x := stage.look.heat_bar.position.x + stage.look.heat_bar.size.x * float(state["crossed"]) / 100.0
		var y := stage.look.heat_bar
		var grow := float(state.get("crossed_size", 1.0))
		draw_line(Vector2(x, y.position.y - 12.0 * grow), Vector2(x, y.end.y + 12.0 * grow), Palette.VINYL_EXTRUDE, 12.0 * grow)
		draw_line(Vector2(x, y.position.y - 10.0 * grow), Vector2(x, y.end.y + 10.0 * grow), Palette.PENCIL_THREAT, 7.0 * grow)
		RaidBoardGlyphs.unit(self, "TROOPER", Vector2(x, y.end.y + 26), 15.0 * grow, Palette.PENCIL_THREAT)
		var px := roundi(28.0 * grow)
		var word := tr("RAID")  # TR
		var at := Vector2(x - 26.0 * grow - Palette.display().get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x, y.end.y + 26.0 + 10.0 * grow)  # on the side Heat has passed: the next line's words stand on the other
		draw_string_outline(Palette.display(), at, word, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 8, Palette.VINYL_EXTRUDE)
		draw_string(Palette.display(), at, word, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Palette.PENCIL_THREAT)


## Something is to be chosen here: two chevrons in our lime, the same sign wherever it stands.
func _waits(at: Vector2, k: float) -> void:
	draw_circle(at, (WAITS + 2.5) * k, Palette.STICKER_DIE_CUT, true, -1.0, true)
	draw_circle(at, WAITS * k, Palette.VINYL_EXTRUDE, true, -1.0, true)
	for y: float in [-2.5, 4.5]:
		draw_polyline(PackedVector2Array([at + Vector2(-6, y + 2) * k, at + Vector2(0, y - 4) * k, at + Vector2(6, y + 2) * k]), Palette.CELL_ACID, 3.4 * k, true)
