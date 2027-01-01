class_name FirstNightLookData
extends Resource
## The numbers of the first night (`scripts/ui/city_view/first_night.gd`), art-owned: tune `content/config/first_night_look.tres`, never the
## view. Times in seconds, lengths metres of city, px of a 1280x720 screen. Board: docs/storyboards/transitions/A3_first_night.md.

const CONFIG_PATH := "res://content/config/first_night_look.tres"

## START of a new campaign plays it (false: START leads on as it did). It needs a map that is a `CityView` on the World.
@export var on: bool = false

@export_group("Camera")
## Back from their tower to us; how long it stands there; up to REST. Later campaigns: straight from there to REST.
@export var back_seconds: float = 1.3
@export var stand_seconds: float = 3.0
@export var up_seconds: float = 1.4
@export var later_seconds: float = 1.5

@export_group("Light, from START: start and end")
## The lights go out from their tower outwards.
@export var dark: Vector2 = Vector2(0.0, 1.25)
## Our house: its light comes on, goes out once more, stays. What is lit round it then, and how far its light reaches.
@export var house: PackedFloat32Array = PackedFloat32Array([1.45, 1.55, 1.63])
@export var house_lit: float = 230.0
@export var house_reach: float = 330.0
@export var house_strength: float = 1.0
## Our districts, from the house outwards.
@export var ours: Vector2 = Vector2(2.1, 2.75)
## Their tower lights storey by storey; then their lamps, outwards from it.
@export var tower: Vector2 = Vector2(2.9, 3.35)
@export var theirs: Vector2 = Vector2(3.1, 3.9)
## How dark the near houses on ground that is not ours stay when their lamps are on, 0 to 1.
@export_range(0.0, 1.0) var shut_dark: float = 0.55
## Where the picked upgrade's sign sets off from: the upgrade page (px).
@export var picked_at: Vector2 = Vector2(670, 360)
## The same for later campaigns.
@export var later_dark: Vector2 = Vector2(0.0, 0.5)
@export var later_ours: Vector2 = Vector2(0.5, 1.1)
@export var later_theirs: Vector2 = Vector2(0.6, 1.3)

@export_group("Words, from START: written from, to; wiped from, to")
@export var us_word: Vector4 = Vector4(1.8, 2.05, 4.1, 4.3)
@export var theirs_word: Vector4 = Vector4(3.45, 3.75, 4.1, 4.3)
## US and THEIRS are so much larger than the other words.
@export var whose_size: float = 1.45
## Under this lens (degrees) the air thins as the lens closes, on the way up to the city view.
@export var air_lens: float = 40.0
## From our window on the screen.
@export var us_word_at: Vector2 = Vector2(0, -62)
@export var theirs_word_at: Vector2 = Vector2(150, -20)
## The chevrons on our house stand so long before the choice opens.
@export var ask_after: float = 0.3

@export_group("After the pick: start and end")
@export var fly: Vector2 = Vector2(0.0, 0.35)
@export var fly_size: Vector2 = Vector2(34, 15)
@export var ring: Vector2 = Vector2(0.38, 0.85)
@export var lamp_seconds: float = 0.18
@export var lines: Vector2 = Vector2(0.75, 1.2)
@export var start_word: Vector2 = Vector2(0.6, 0.95)
@export var loop: Vector2 = Vector2(1.3, 1.6)
@export var end_word: Vector2 = Vector2(1.55, 1.85)
@export var hand: Vector2 = Vector2(1.85, 2.4)
@export var hand_step: float = 0.1
@export var line_in: Vector2 = Vector2(2.1, 2.4)
## Later campaigns: all of it so much faster.
@export var later_faster: float = 2.4
@export var start_word_at: Vector2 = Vector2(-95, 84)
## Its arrow to our house: so far off the word it begins, and where it ends, from the house (px).
@export var start_line_gap: float = 8.0
@export var start_line_to: Vector2 = Vector2(30, 14)
## Where an arrow that comes from the right ends, from its place (px).
@export var line_over: Vector2 = Vector2(12, -24)
@export var end_word_at: Vector2 = Vector2(126, -24)
## The loop round their tower, wider than it by so many px.
@export var loop_room: Vector2 = Vector2(18, 14)
## How far a line to a place stays off both coins, and how much it is bent (share of its length).
@export var line_off: float = 32.0
@export var line_bend: float = 0.08


## What is wrong with it, by name (empty: nothing).
func validate() -> Array[String]:
	var out: Array[String] = []
	for key in ["back_seconds", "up_seconds", "later_seconds", "house_lit", "house_reach", "lamp_seconds", "later_faster"]:
		if float(get(key)) <= 0.0:
			out.append("%s: must be more than 0" % key)
	for key in ["dark", "ours", "tower", "theirs", "later_dark", "later_ours", "later_theirs", "fly", "ring", "lines", "start_word", "loop", "end_word", "hand", "line_in"]:
		var v: Vector2 = get(key)
		if v.y <= v.x:
			out.append("%s: must end after it starts" % key)
	if house.size() != 3:
		out.append("house: three times, on, off, on")
	return out
