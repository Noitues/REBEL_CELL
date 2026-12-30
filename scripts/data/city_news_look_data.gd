class_name CityNewsLookData
extends Resource
## How long each piece of news of the city takes and how it looks (docs/storyboards/transitions/E2_what_changed.md), art-owned:
## tune `content/config/city_news_look.tres`, never the views.

const CONFIG_PATH := "res://content/config/city_news_look.tres"

@export_group("Seconds")
## Nothing starts for this long between two news. Filmed: 0.15 left dead frames, below 0.08 two news read as one.
@export var gap: float = 0.08
## Their light goes out, then our power runs from the site to the district's edge.
@export var ground: float = 0.6
@export var black: float = 0.08
## The photo lands, its padlock shuts, and (only with a level) the chevrons land.
@export var photo: float = 0.15
@export var padlock: float = 0.1
@export var chevrons: float = 0.15
@export var power: float = 0.4
@export var choice: float = 0.2
@export var recruit: float = 0.25
@export var heat: float = 0.3
## All new lamps together, each this much after the one before.
@export var lamps: float = 0.35
@export var lamp_apart: float = 0.06
## The camera's way to a new REST, before the lamps.
@export var rest: float = 0.6
@export var tier: float = 2.8
@export var hq_open: float = 5.6
@export var raid: float = 0.6

@export_group("Look")
## New ground is this much brighter where the front is, over this many metres.
@export var front_bright: float = 2.2
@export var front_wide: float = 190.0
## The city is this much darker while a raid is at hand.
@export_range(0.0, 1.0) var raid_dark: float = 0.25


## What is wrong with the numbers, one line each; empty = fine.
func validate() -> PackedStringArray:
	var out := PackedStringArray()
	for key: StringName in [&"ground", &"photo", &"padlock", &"chevrons", &"power", &"choice", &"recruit", &"heat", &"lamps", &"rest", &"tier", &"hq_open", &"raid"]:
		if float(get(key)) <= 0.0:
			out.append("%s must be longer than 0 seconds" % key)
	if gap < 0.0:
		out.append("gap must not be negative")
	if black < 0.0 or black >= ground:
		out.append("black must be shorter than ground")
	if front_wide <= 0.0:
		out.append("front_wide must be more than 0 metres")
	return out
