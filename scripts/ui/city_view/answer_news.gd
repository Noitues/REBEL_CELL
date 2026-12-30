class_name AnswerNews
extends Control
## The marks only the city's answers have, over the city view's own: a choice that waits (at a photo, at our HQ), a level's number.

## The size of a level's number on its coin.
const LEVEL_PX := 18
const WAITS := 13.0
const LENGTH_SIGN := 13.0
## So much larger when the pointer is on it, and where its word stands from our house, and from a photo's place.
const HOT := 1.3
const CHOOSE_AT := Vector2(48, -16)
const CHOOSE_BY_PHOTO := Vector2(86, -18)

var stage: CityViewGround
var state: Dictionary = {}
## The pointer is on this place, where a choice waits (NOWHERE: on none), and the place whose photo is on its way to a page.
var hot := CityViewModel.NOWHERE
var away := CityViewModel.NOWHERE
## How much of a new level's number is still seen.
var number := 1.0


func _init(p_stage: CityViewGround) -> void:
	stage = p_stage
	name = "News"


func show_state(p_state: Dictionary) -> void:
	state = p_state
	queue_redraw()


func _draw() -> void:
	if state.is_empty():
		return
	var here: float = state.get("here", 1.0)  # how much of the map is seen
	for spot: Array in state.get("waits", []):  # [site, px beside it]
		if int(spot[0]) == away or here < 0.05:
			continue
		_waits(stage.pixel(stage.at(int(spot[0]))) + (spot[1] as Vector2), here * (float(spot[2]) if spot.size() > 2 else 1.0) * (HOT if int(spot[0]) == hot else 1.0))
	for l: Array in state.get("lengths", []):  # [its number from the foot, how far up (metres), px beside it, still theirs]
		var by := stage.pixel(stage.at(CityViewModel.THEIRS), l[1]) + (l[2] as Vector2)
		CityPowerSign.paint(self, int(l[0]), by, LENGTH_SIGN)
		CityViewSigns.words(self, Opening.POWERS[int(l[0])], by + Vector2(24, 9), 26, Palette.TEXT_HI if l[3] else Palette.TEXT_MID)
	if hot != CityViewModel.NOWHERE:
		CityViewSigns.words(self, "CHOOSE", stage.pixel(stage.at(hot)) + (CHOOSE_AT if hot == CityViewModel.HOME else CHOOSE_BY_PHOTO), 22, Palette.CELL_ACID)
	for l: Array in state.get("levels", []):  # [site, px beside it, the new level]
		if int(l[0]) == away:
			continue
		var at := stage.pixel(stage.at(int(l[0]))) + (l[1] as Vector2)
		draw_circle(at, WAITS, Color(Palette.VINYL_EXTRUDE, number), true, -1.0, true)
		draw_string(Palette.display(), at + Vector2(-13, 7), str(l[2]), HORIZONTAL_ALIGNMENT_CENTER, 26, LEVEL_PX, Color(Palette.CELL_ACID, number))


## Something is to be chosen here: two chevrons in our lime, the same sign wherever it stands.
func _waits(at: Vector2, k: float) -> void:
	draw_circle(at, (WAITS + 2.5) * k, Palette.STICKER_DIE_CUT, true, -1.0, true)
	draw_circle(at, WAITS * k, Palette.VINYL_EXTRUDE, true, -1.0, true)
	for y: float in [-2.5, 4.5]:
		draw_polyline(PackedVector2Array([at + Vector2(-6, y + 2) * k, at + Vector2(0, y - 4) * k, at + Vector2(6, y + 2) * k]), Palette.CELL_ACID, 3.4 * k, true)
