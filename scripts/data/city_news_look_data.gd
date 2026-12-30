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
## The news begin close, at the place won: the camera goes back to REST in this time once the ground is told, under what follows.
@export var draw_back: float = 0.78

@export_group("Way back (E1)")
## One flight, no cut: the photo leaves the wall, the street falls away (both with the street, not built here), the city rises round the
## place; a breath.
@export var peel: float = 0.15
@export var fall: float = 0.45
@export var rise: float = 0.7
@export var breath: float = 0.15
## Metres across the picture where the city half of the flight begins, and how far (metres) the one lit block reaches then and at the end:
## it grows a little, or the picture leaves nothing of it.
@export var first_wide: float = 1300.0
@export var light_reach: Vector2 = Vector2(130, 300)
## The photo's size beside its light where that half begins, as a share of a card in the hand.
@export var photo_size: float = 1.5
## The same for the photo of who did not come back: it crosses our lit city and must not hide it.
@export var photo_lost_size: float = 0.75
## A lost block's last light: it goes off, on, off ... at these seconds of the flight's city half and stays off. Then its lamp comes on.
@export var dying: PackedFloat32Array = [0.12, 0.18, 0.24, 0.31, 0.35]

@export_group("Look")
## The front: a step of its edge is this wide (metres). Streets are white-hot for one step and warm for one more; houses follow up to
## `front_late` steps behind, in clusters this wide (metres), and flash as they come on.
@export var front_wide: float = 150.0
@export var front_hot: float = 2.4
@export var front_late: float = 2.0
@export var front_cluster: float = 140.0
@export var front_bright: float = 1.6
## A road is lit by the houses beside it, no further than this from their walls (metres).
@export var road_beside: float = 55.0
## A raid is at hand: the city is this much darker for a beat, then for as long as it waits. The place they want stays lit.
@export_range(0.0, 1.0) var raid_beat: float = 0.72
@export_range(0.0, 1.0) var raid_dark: float = 0.25


## What is wrong with the numbers, one line each; empty = fine.
func validate() -> PackedStringArray:
	var out := PackedStringArray()
	for key: StringName in [&"ground", &"photo", &"padlock", &"chevrons", &"power", &"choice", &"recruit", &"heat", &"lamps", &"rest", &"tier", &"hq_open", &"raid", &"draw_back", &"rise"]:
		if float(get(key)) <= 0.0:
			out.append("%s must be longer than 0 seconds" % key)
	if gap < 0.0:
		out.append("gap must not be negative")
	if black < 0.0 or black >= ground:
		out.append("black must be shorter than ground")
	for i in dying.size():
		if dying[i] <= (dying[i - 1] if i > 0 else 0.0):
			out.append("dying must rise")
			break
	for key: StringName in [&"front_wide", &"front_cluster", &"first_wide"]:
		if float(get(key)) <= 0.0:
			out.append("%s must be more than 0 metres" % key)
	return out
