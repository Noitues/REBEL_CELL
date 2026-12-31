class_name PracticeLookData
extends Resource
## The numbers of our house and of the way to practice and back (`OurHouse`, `PracticeFlight`), art-owned: tune
## `content/config/practice_look.tres`, never the view. Lengths in metres, times in seconds, px of a 1280x720 screen. In the room x is to
## the right, y up from its floor, z from the back wall to our window. Board: docs/storyboards/transitions/A6_tutorial.md.

const CONFIG_PATH := "res://content/config/practice_look.tres"

## SIMULATE on the title flies home to our ring (false: the tutorial opens as it did). It waits for the four-wedge fight.
@export var on: bool = false

@export_group("House")
## The way one looks from our window to the back wall, as a camera's yaw: so that their HQ stands in the far window.
@export var faces: float = 144.1
## Where it stands, from the spot of our HQ on the map (metres: east, south): an empty lot between the true houses, from
## whose far window nothing hides their HQ, and which the start page sees whole.
@export var stands: Vector2 = Vector2(-26, 48)
## Height of our room's floor over the street, half the room's width, its height and depth.
@export var floor_at: float = 58.0
@export var half_wide: float = 5.2
@export var high: float = 4.9
@export var deep: float = 9.0
## The old house under it: from and to (right, towards the window).
@export var body_from: Vector2 = Vector2(-9.0, -7.0)
@export var body_to: Vector2 = Vector2(13.0, 13.0)
## The window in the back wall: right, up, its size.
@export var far_window: Rect2 = Rect2(-4.8, 1.25, 1.95, 2.95)
@export var brick: Color = Color(0.085, 0.045, 0.045, 0.0)
@export var felt: Color = Color(0.03, 0.028, 0.045, 0.0)
@export var metal: Color = Color(0.03, 0.034, 0.05, 0.0)
@export var sign_light: Color = Color(1.0, 0.08, 0.42)

@export_group("Room")
## How long (metres) one unit of the wall's plates is.
@export var plate_unit: float = 3.4
## The light on the back wall; the things in the room; the lamps.
@export var wall: Color = Color(0.29, 0.12, 0.155)
@export var dark: Color = Color(0.016, 0.015, 0.024)
@export var cloth: Color = Color(0.13, 0.015, 0.06)
@export var crate: Color = Color(0.12, 0.075, 0.03)
@export var bulb: Color = Color(1.0, 0.62, 0.25)
@export var screen: Color = Color(0.1, 0.75, 0.85)
@export var needle: Color = Color(0.09, 0.085, 0.12)
## Our sticker over the couch: how wide, and where its middle is (from the back wall, up).
@export var sign_wide: float = 2.9
@export var sign_at: Vector2 = Vector2(4.0, 2.7)
## The ring: its middle over the floor, its radius (as group "fight" has it on a room's door).
@export var ring_up: float = 2.15
@export var ring_radius: float = 1.75
## How bright the room is from outside, and when the ring is what counts.
@export var level_far: float = 1.7
@export var level_still: float = 0.45

@export_group("Camera")
## At rest before the ring: so far from the back wall, so high; the lens.
@export var eye_back: float = 8.4
@export var eye_up: float = 1.635
@export var lens: float = 62.0
## In: how long, and how many times sooner it has turned to the window than it is there. Home: how long.
@export var in_seconds: float = 1.7
@export var lead: float = 1.7
@export var home_seconds: float = 1.3
## The shares of the way between which it swings round to look in square.
@export var swing: Vector2 = Vector2(0.35, 0.88)

@export_group("What comes when, from the press: start and end")
@export var tag: Vector2 = Vector2(0.0, 0.35)
@export var dim: Vector2 = Vector2(1.3, 1.7)
@export var ring: Vector2 = Vector2(1.45, 1.95)
## On the way home: the ring is put away, the light comes back, the tag lands on its row.
@export var ring_home: Vector2 = Vector2(0.0, 0.3)
@export var tag_home: Vector2 = Vector2(1.1, 1.45)
## Where the tag hangs while we practise (its middle), and its share of the sticker's size.
@export var tag_at: Vector2 = Vector2(400, 32)
@export var tag_size: float = 0.5
## Seconds in which the fight is laid over the room, and goes.
@export var deal_seconds: float = 0.25


## What is wrong with it, by name (empty: nothing).
func validate() -> Array[String]:
	var out: Array[String] = []
	for key in ["floor_at", "half_wide", "high", "deep", "plate_unit", "ring_radius", "eye_back", "lens", "in_seconds", "home_seconds", "lead", "tag_size"]:
		if float(get(key)) <= 0.0:
			out.append("%s: must be more than 0" % key)
	for key in ["swing", "tag", "dim", "ring", "ring_home", "tag_home"]:
		var v: Vector2 = get(key)
		if v.y <= v.x:
			out.append("%s: must end after it starts" % key)
	if eye_back >= deep:
		out.append("eye_back: the camera stands inside, before the window")
	return out
