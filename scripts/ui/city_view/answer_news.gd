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
## On a photo in the hand: where the sign stands from its upper left corner, and the word from the sign.
const AT_FACE := Vector2(6, 6)
const CHOOSE_BY_FACE := Vector2(20, -14)

var stage: CityViewGround
var hand: CityHand
var state: Dictionary = {}
## The pointer is on this place, where a choice waits (NOWHERE: on none), and the place whose photo is on its way to a page.
var hot := CityViewModel.NOWHERE
var away := CityViewModel.NOWHERE
## The same for somebody in the hand, by their number.
var hot_face := CityViewChoice.NOBODY
var away_face := CityViewChoice.NOBODY
## How much of a new level's number is still seen.
var number := 1.0


func _init(p_stage: CityViewGround, p_hand: CityHand) -> void:
	stage = p_stage
	hand = p_hand
	name = "News"


func show_state(p_state: Dictionary) -> void:
	state = p_state
	queue_redraw()


## Whose level's sign in the hand is at px `at`, NOBODY: none.
func face_at(at: Vector2) -> int:
	for i in hand.photos.size():
		if _asks(i) and _corner(i).distance_to(at) <= WAITS * HOT + 4.0:
			return i
	return CityViewChoice.NOBODY


## Photo `i` lies in the hand and a level could go to them.
func _asks(i: int) -> bool:
	var p := hand.photos[i]
	return p.visible and not p.lit and p.back.is_empty() and i != away_face and p.person.get("level", false) and not p.person.get("lost", false) \
		and int(p.person.get("site", CityViewModel.NOWHERE)) == CityViewModel.NOWHERE


## What CHOOSE stands beside: the sign under the pointer, while something still waits there (a pointer that rests does not tell when it went). [px], or none.
func word_at() -> PackedVector2Array:
	if hot_face >= 0 and hot_face < hand.photos.size() and _asks(hot_face):
		return [_corner(hot_face) + CHOOSE_BY_FACE]
	for spot: Array in state.get("waits", []):
		if int(spot[0]) == hot and hot != away:
			return [(hand.marks.spot(hot) if hot == CityViewModel.HOME else stage.pixel(stage.at(hot))) + (CHOOSE_AT if hot == CityViewModel.HOME else CHOOSE_BY_PHOTO)]
	return []


## The sign stays where it is while its photo rises: else it would run away from the pointer that goes for it.
func _corner(i: int) -> Vector2:
	return hand.photos[i].area().position + AT_FACE + Vector2(0, hand.raised(i))


func _draw() -> void:
	if state.is_empty():
		return
	var here: float = state.get("here", 1.0)  # how much of the map is seen
	for spot: Array in state.get("waits", []):  # [site, px beside it]
		if int(spot[0]) == away or here < 0.05 or int(spot[0]) == CityViewModel.HOME and hand.marks.hurt():  # a house on fire asks for nothing
			continue
		_waits(stage.pixel(stage.at(int(spot[0]))) + (spot[1] as Vector2), here * (float(spot[2]) if spot.size() > 2 else 1.0) * (HOT if int(spot[0]) == hot else 1.0))
	for i in hand.photos.size():
		if _asks(i) and here >= 0.05:
			_waits(_corner(i), here * (HOT if i == hot_face else 1.0))
	for at in word_at():
		CityViewSigns.words(self, "CHOOSE", at, 22, Palette.CELL_ACID)
	for l: Array in state.get("lengths", []):  # [its number from the foot, how far up (metres), px beside it, still theirs, its name]
		var by := stage.pixel(stage.at(CityViewModel.THEIRS), l[1]) + (l[2] as Vector2)
		CityPowerSign.paint(self, int(l[0]), by, LENGTH_SIGN)
		CityViewSigns.words(self, l[4], by + Vector2(24, 9), 26, Palette.TEXT_HI if l[3] else Palette.TEXT_MID)
	for l: Array in state.get("levels", []):  # [site, px beside it, the new level, whose]
		var in_hand := int(l[0]) == CityViewModel.NOWHERE
		if int(l[3]) == away_face or not in_hand and int(l[0]) == away:
			continue
		var at := _corner(int(l[3])) if in_hand else stage.pixel(stage.at(int(l[0]))) + (l[1] as Vector2)
		draw_circle(at, WAITS + 2.5, Color(Palette.STICKER_DIE_CUT, number), true, -1.0, true)
		draw_circle(at, WAITS, Color(Palette.CELL_ACID, number), true, -1.0, true)
		draw_string(Palette.display(), at + Vector2(-13, 7), str(l[2]), HORIZONTAL_ALIGNMENT_CENTER, 26, LEVEL_PX, Color(Palette.VINYL_INK, number))


## Something is to be chosen here: two chevrons on our lime, the same sign wherever it stands.
func _waits(at: Vector2, k: float) -> void:
	draw_circle(at, (WAITS + 2.5) * k, Palette.STICKER_DIE_CUT, true, -1.0, true)
	draw_circle(at, WAITS * k, Palette.CELL_ACID, true, -1.0, true)
	for y: float in [-2.5, 4.5]:
		draw_polyline(PackedVector2Array([at + Vector2(-6, y + 2) * k, at + Vector2(0, y - 4) * k, at + Vector2(6, y + 2) * k]), Palette.VINYL_INK, 3.4 * k, true)
