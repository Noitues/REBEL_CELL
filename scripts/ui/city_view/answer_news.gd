class_name AnswerNews
extends Control
## The marks only the city's answers have, over the city view's own: a choice that waits (at a photo, at our HQ), a level's number.

## The size of a level's number on its coin.
const LEVEL_PX := 18
const WAITS := 13.0
## So much larger when the pointer is on it, and where its word stands from the house.
const HOT := 1.3
const CHOOSE_AT := Vector2(48, -16)

var stage: CityViewGround
var state: Dictionary = {}
## The pointer is on our HQ while a choice waits there.
var hot := false


func _init(p_stage: CityViewGround) -> void:
	stage = p_stage
	name = "News"


func show_state(p_state: Dictionary) -> void:
	state = p_state
	queue_redraw()


func _draw() -> void:
	if state.is_empty():
		return
	for spot: Array in state.get("waits", []):  # [site, px beside it]
		_waits(stage.pixel(stage.at(int(spot[0]))) + (spot[1] as Vector2), (float(spot[2]) if spot.size() > 2 else 1.0) * (HOT if hot and int(spot[0]) == CityViewModel.HOME else 1.0))
	if hot:
		CityViewSigns.words(self, "CHOOSE", stage.pixel(stage.at(CityViewModel.HOME)) + CHOOSE_AT, 22, Palette.CELL_ACID)
	if state.has("level_at"):
		var l: Array = state["level_at"]
		var at := stage.pixel(stage.at(int(l[0]))) + (l[1] as Vector2)
		draw_circle(at, WAITS, Palette.VINYL_EXTRUDE, true, -1.0, true)
		draw_string(Palette.display(), at + Vector2(-13, 7), str(l[2]), HORIZONTAL_ALIGNMENT_CENTER, 26, LEVEL_PX, Palette.CELL_ACID)


## Something is to be chosen here: two chevrons in our lime, the same sign wherever it stands.
func _waits(at: Vector2, k: float) -> void:
	draw_circle(at, (WAITS + 2.5) * k, Palette.STICKER_DIE_CUT, true, -1.0, true)
	draw_circle(at, WAITS * k, Palette.VINYL_EXTRUDE, true, -1.0, true)
	for y: float in [-2.5, 4.5]:
		draw_polyline(PackedVector2Array([at + Vector2(-6, y + 2) * k, at + Vector2(0, y - 4) * k, at + Vector2(6, y + 2) * k]), Palette.CELL_ACID, 3.4 * k, true)
