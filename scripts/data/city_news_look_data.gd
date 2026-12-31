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
## The same where no new place can be reached yet.
@export var tier_alone: float = 1.05
@export var hq_open: float = 5.6
@export var raid: float = 0.6
## The news begin close, at the place won: the camera goes back to REST in this time once the ground is told, under what follows.
@export var draw_back: float = 0.78

@export_group("Way back (E1)")
## One flight, no cut, from the street to the city; then a breath.
@export var rise: float = 1.7
@export var breath: float = 0.15
## After every run but the campaign's first: the flight is this long, the ground just won begins to light up so long before its end, and the news run so much
## faster. What opens once in a campaign (new places of a tier, their HQ) keeps its time.
@export var rise_again: float = 1.45
@export var early_again: float = 0.5
@export var pace_again: float = 1.35
## How far (metres) the one lit block reaches as the camera leaves it, and at the end of the flight: it grows, or the picture leaves nothing of it.
@export var light_reach: Vector2 = Vector2(130, 480)
## The word under the photo goes in this time (seconds).
@export var peel: float = 0.15
## A new level's number stands at the photo so long, then goes in this time (seconds).
@export var number_stays: float = 1.5
@export var number_goes: float = 0.3
## The photo of who did not come back gets this small (a share of a card in the hand) in this share of the flight: it crosses our lit city
## and must not hide it.
@export var photo_lost_size: float = 0.75
## Where the photo hangs over the street when no picture of the run's end hung it up: its middle (px) and size, clear of the light that runs through the middle.
@export var wall_at: Vector2 = Vector2(1130, 560)
@export var wall_size: float = 1.0
## The credits count to what they are now once the camera is up, in so many seconds; then the difference still stands beside them for `money_stays`.
@export var money_seconds: float = 0.6
@export var money_stays: float = 0.6
@export var photo_shrinks: float = 0.3
## A lost block's last light: once the picture is `dying_from` metres wide (before that the block lies below its edge) it goes off, on, off ... at these seconds and stays off. Then its lamp comes on.
@export var dying_from: float = 1200.0
@export var dying: PackedFloat32Array = PackedFloat32Array([0.12, 0.18, 0.24, 0.31, 0.35])

@export_group("Look")
## A power their boss loses flares so bright before it runs out.
@export var flare: float = 2.0
## A raid is at hand: the city is this much darker for a beat, then as the city view has it.
@export_range(0.0, 1.0) var raid_beat: float = 0.72


## What is wrong with the numbers, one line each; empty = fine.
func validate() -> PackedStringArray:
	var out := PackedStringArray()
	for key: StringName in [&"ground", &"photo", &"padlock", &"chevrons", &"power", &"choice", &"recruit", &"heat", &"lamps", &"rest", &"tier", &"tier_alone", &"hq_open", &"raid", &"draw_back", &"rise"]:
		if float(get(key)) <= 0.0:
			out.append("%s must be longer than 0 seconds" % key)
	if rise_again <= 0.0 or early_again < 0.0 or early_again > minf(rise_again, ground / maxf(pace_again, 0.01)) or pace_again < 1.0:
		out.append("a later run: rise_again above 0, early_again not longer than the ground's own news, pace_again at least 1")
	if gap < 0.0:
		out.append("gap must not be negative")
	if black < 0.0 or black >= ground:
		out.append("black must be shorter than ground")
	for i in dying.size():
		if dying[i] <= (dying[i - 1] if i > 0 else 0.0):
			out.append("dying must rise")
			break
	for key: StringName in [&"dying_from", &"peel", &"photo_shrinks"]:
		if float(get(key)) <= 0.0:
			out.append("%s must be more than 0" % key)
	return out
