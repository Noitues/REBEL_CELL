class_name RootWayLookData
extends Resource
## Look of the way from our HQ on the city map to the wheel /root and back, and of the slap of a doctrine onto it (`RootWay`;
## docs/storyboards/transitions/G2_root_sticker.md). Seconds, shares, and px of a 1280 x 720 screen. Read-only at runtime.

const PATH := "res://content/config/root_way_look.tres"

@export_group("There")
@export var grow := 0.35
## The house fades out of the wheel over this share of the way, and the HQ's page is there after this one.
@export var house := Vector2(0.55, 1.0)
@export var page := 0.6

@export_group("Slap")
@export var slam := 0.1
## The sticker is so much larger as it comes down.
@export var lift := 1.35
## All stands for this long on contact, the wedge white.
@export var stop := 0.05
## The wheel gives so far away from the blow (px) and turns so far (degrees); the page jumps so far (px).
@export var give := 6.0
@export var turn := 3.0
@export var knock := 4.0
## So long, and so often back and forth, until it is at rest; then it stands before it goes.
@export var swing := 0.3
@export var swings := 1.5
@export var stand := 0.35

@export_group("Back")
@export var home := 0.35


## The shipped look (loaded once).
static func shipped() -> RootWayLookData:
	return load(PATH) as RootWayLookData


## Problems with this look, empty when it is valid.
func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	for key in ["grow", "page", "slam", "lift", "stop", "swing", "home"]:
		if float(get(key)) <= 0.0:
			errors.append("RootWayLookData: %s must be over 0" % key)
	if house.x < 0.0 or house.y <= house.x:
		errors.append("RootWayLookData: house must rise")
	return errors
