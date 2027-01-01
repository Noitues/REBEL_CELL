class_name WorldLookData
extends Resource
## The numbers of the one world (`scripts/ui/world/`), art-owned: tune `content/config/world_look.tres`. Lengths are metres of city, times seconds.
## "Across" is the width of the picture: it alone decides what stands there (docs/storyboards/WORLD.md 3). A pair is (it begins, it is complete).

const CONFIG_PATH := "res://content/config/world_look.tres"

@export_group("What stands there, by metres across")
@export var houses: Vector2 = Vector2(4300, 1500)
@export var stuff: Vector2 = Vector2(2300, 900)
@export var bow: Vector2 = Vector2(2300, 750)
## How much the camera has to look across the street (0 along it, 1 straight at its far side) before the houses of the near side go down, and for all of them.
@export var bow_across: Vector2 = Vector2(0.25, 0.6)
## How strongly the lamps and skylights on the roofs of near houses burn (0: none).
@export var roofs_lit: float = 1.0
## Seconds in which the air of a climb comes and goes.
@export var air_seconds: float = 1.6
## From so many degrees down (and wholly from the second) they go down however it looks: from over the roofs they would hide the street.
@export var bow_steep: Vector2 = Vector2(10.0, 20.0)
@export var fronts: Vector2 = Vector2(1000, 260)
## How much light the city behind a street loses while the whole run is looked at, so that our street stands out (`World.step_back`); its windows stay lit.
## Counted in light: 0.58 less of it looks not quite a third darker.
@export_range(0.0, 0.8) var steps_back: float = 0.58
@export var low: Vector2 = Vector2(1300, 380)
## From so high up (metres, and wholly from the second) a won city has the map's colours, also with a horizon.
@export var won_map: Vector2 = Vector2(330, 480)
## The wet ground of the street: it comes when `low` has made the city's roads there as dark as it is.
@export var wet: Vector2 = Vector2(560, 300)
## Up to such a height of the eye (metres) the wet ground of the street mirrors what stands there, and its cars are drawn; higher up nobody sees the one, and
## the light of the traffic stands for the other.
@export var mirrors_to: float = 560.0
@export var cars_to: float = 700.0
## From so high up (metres of the eye) the houses round the street begin and end to go back to the far city's masses: from there they are specks.
@export var houses_to: Vector2 = Vector2(650.0, 780.0)
## Metres the eye is above the ground when the houses round our HQ begin and end to go back to masses, and how many metres of blocks change at once.
@export var home_eye: Vector2 = Vector2(900, 260)
@export var home_turn: float = 160.0
## The city view's own signs and cards on the way down: whole, and gone, at this share of the width the picture had.
@export var screen_out: Vector2 = Vector2(0.98, 0.72)
@export var spot_out: Vector2 = Vector2(4200, 1800)
## The street counts while the eye looks at it: within this share of the picture's width plus so many metres, and out of it at the second pair.
@export var at_street: Vector2 = Vector2(0.25, 150)
@export var off_street: Vector2 = Vector2(0.5, 300)

@export_group("The way down")
@export var down_first: float = 6.4
@export var down_again: float = 3.0
@export var up_seconds: float = 3.0
## Metres across below which a street that is not built yet is waited for, and how fast the picture turns meanwhile (degrees a second).
@export var wait_across: float = 1700.0
@export var wait_turn: float = 2.0
## In the street: metres across, lens and pitch, turned past the front so far; how high above the ground is looked at.
@export var street_across: float = 165.0
@export var street_lens: float = 52.0
@export var street_pitch: float = 7.0
@export var street_turn: float = 9.0
@export var street_up: float = 31.0
## Where the eye comes down first (metres past the rooms of the run's first step).
@export var first_stand: float = 36.0
@export var run_across: float = 400.0

@export_group("Building")
## Milliseconds of a frame that building may take.
@export var build_ms: float = 6.0
@export var run_long: float = 420.0
@export var run_steps: int = 8
## Near houses this far beyond the ends of the run, and round our own HQ.
@export var run_rim: float = 520.0
@export var home_reach: float = 420.0

@export_group("Air and sky")
@export var air: float = 0.7
@export var air_color: Color = Color(0.178, 0.22, 0.32)
@export var street_sky: Color = Color(0.17, 0.2, 0.32)

@export_group("Street")
## What a sign without a colour of its own throws on the wall, and the corporation's own colour.
@export var plain_sign: Color = Color(1.0, 0.72, 0.42)
@export var corp_sign: Color = Color(0.1, 0.92, 0.66)
@export var corp_word: String = "SOLACE"
## The share of the pink and violet signs that stay so.
@export var pink_share: float = 0.2
## A front's windows: metres from one to the next (least, most), the share that is lit, the share of floors lit all along, and their lights (most of a house has one of the first two).
@export var window_gap: Vector2 = Vector2(6.5, 9.5)
@export var window_lit: float = 0.52
@export var window_floor: float = 0.08
## The least and the most of its light a lit window has, and the share of them in the house's own colour.
@export var window_strong: Vector2 = Vector2(0.6, 1.05)
@export var window_own: float = 0.45
## What is behind the lit ones, in shares: bare, curtain, plants, screen, shelf, small lights on a string, blind, a neon tube. And the share of the dark ones that is shut.
@export var window_inside: PackedFloat32Array = PackedFloat32Array([0.1, 0.2, 0.14, 0.13, 0.13, 0.12, 0.1, 0.08])
@export var window_shut: float = 0.25
@export var window_lights: PackedColorArray = PackedColorArray([Color(1.0, 0.6, 0.2), Color(1.0, 0.78, 0.42), Color(1.0, 0.42, 0.14), Color(0.3, 0.76, 0.95), Color(0.85, 0.92, 0.9), Color(1.0, 0.26, 0.56), Color(1.0, 0.66, 0.28), Color(0.42, 0.42, 1.0)])
## What a lit window throws on its wall, and how far (metres).
@export var window_throw: float = 0.42
@export var window_reach: float = 11.0
## While the run asks where to go the windows round its rooms lose this much of their light and of their warmth, over so many seconds.
@export var window_back: Vector2 = Vector2(0.42, 0.45)
@export var window_back_seconds: float = 0.4
## Boards on arms over the pavement: metres from one to the next, how far its middle is out of the wall, how it is turned to the street's length (degrees,
## least and most), and what it throws on the wall.
@export var hang_gap: float = 17.0
@export var hang_out: float = 5.2
@export var hang_turn: Vector2 = Vector2(24, 44)
@export var hang_throw: float = 1.15
## The share of houses with a fire escape, and how wide it is (metres).
@export var stair_share: float = 0.6
@export var stair_wide: float = 9.0
## Metres long, and from one to the next.
@export var car_long: float = 10.5
@export var car_gap: float = 58.0
## Cars that drive, for every lane; and what the shops throw on the wet road, and how far (metres).
@export var lane_cars: int = 8
@export var shop_throw: float = 0.55
@export var shop_reach: float = 19.0
## So far beyond the walls of a house whose lights are out (WorldStreet.set_front_light) the lamps are out too (metres).
@export var fall_reach: float = 25.0
## How far the lamp of WorldStreet.set_front_lamp shines (metres).
@export var lamp_reach: float = 46.0
@export var steam_columns: int = 12
## Metres high, the lowest and the highest.
@export var steam_high: Vector2 = Vector2(12, 34)


## What is wrong with these numbers, by name (empty when all is well).
func validate() -> Array[String]:
	var out: Array[String] = []
	for key in ["houses", "stuff", "bow", "fronts", "low", "wet", "spot_out", "home_eye", "screen_out"]:
		var v: Vector2 = get(key)
		if v.y <= 0.0 or v.x <= v.y:
			out.append("%s: must begin wider than it ends" % key)
	for key in ["down_first", "down_again", "up_seconds", "build_ms", "run_long", "run_steps", "street_across", "street_lens", "home_reach", "home_turn", "car_long", "car_gap"]:
		if float(get(key)) <= 0.0:
			out.append("%s: must be more than 0" % key)
	if wait_across <= bow.y:
		out.append("wait_across: the wait must come before the houses have bowed")
	return out
