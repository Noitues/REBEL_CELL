class_name LevelWayLookData
extends Resource
## Look of the way of a photo from the city map to its page in CREW and back (`LevelWay`; docs/storyboards/transitions/G1_level.md). Seconds and
## shares. Read-only at runtime.

const PATH := "res://content/config/level_way_look.tres"

@export var grow := 0.35
@export var home := 0.35
## The photo of the map turns into the one of the page over this share of the way there.
@export var print_over := Vector2(0.85, 1.0)
## So long the wheel with its new talents is left to be read before the photo goes home.
@export var read := 1.1


## The shipped look (loaded once).
static func shipped() -> LevelWayLookData:
	return load(PATH) as LevelWayLookData


## Problems with this look, empty when it is valid.
func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	for key in ["grow", "home", "read"]:
		if float(get(key)) <= 0.0:
			errors.append("LevelWayLookData: %s must be over 0" % key)
	if print_over.x < 0.0 or print_over.y <= print_over.x:
		errors.append("LevelWayLookData: print_over must rise")
	return errors
