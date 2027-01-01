class_name GenomeCoreLookData
extends Resource
## The look of THE GENOME CORE in the city (`content/config/genome_core_look.tres`): its light, its beam, how dark a length without power is.

const CONFIG_PATH := "res://content/config/genome_core_look.tres"

@export_group("Size")
## Metres from wall to wall of the helix. Its height follows. The largest that fits: from a plinth of 330 m on it would lie on streets that others use.
@export var wide := 300.0
## Its plinth: how much wider than the helix, and how high (metres).
@export var plinth := Vector2(1.06, 14.0)

@export_group("Plinth")
## The wall round its rim: how thick and how high (metres).
@export var rim := Vector2(2.2, 1.7)
## Beside each gate a flight of stairs leads up: how many steps, how far its middle is from the gate's, how wide (metres).
@export var stairs := 12
@export var stairs_at := 24.0
@export var stairs_wide := 16.0
## The stepped middle: how wide at its foot, how many steps, how deep and high each (metres).
@export var dais := 126.0
@export var dais_steps := 4
@export var dais_step := Vector2(3.0, 0.9)
## Its lamps: how high, how far from the middle along and across (each stands eight times), how wide their light on the ground (metres), and how strong.
@export var lamp_high := 9.0
@export var lamp_at := Vector2(80.0, 144.0)
@export var lamp_pool := 34.0
@export var lamp_light := 1.6
## The parking places: how broad one is, how far from the middle (metres).
@export var bay := Vector2(6.4, 111.0)
## How bright the lines of light in the ground and the lamps burn.
@export var deck_burns := 0.9

@export_group("Light")
## The colour it throws on the houses round it, and of its beam.
@export var light: Color
## How far it reaches (metres), and how strong it is on a wall that looks at it.
@export var reach := 1500.0
@export var on_houses := 0.42

@export_group("Power")
## How bright a length with power burns.
@export var burns := 1.25
## Metres between two lengths that stay dark, and how sharp the edge of a power is while it runs.
@export var gap := 15.0
@export var edge := 14.0
## Seen from far off: the px that stay dark between two lengths, from how many metres to a px on (begins, fully), and how much the stone of a length
## with power shines with its tubes.
@export var gap_px := 6.0
@export var far_from := Vector2(1.5, 4.5)
@export_range(0.0, 1.0) var far_fill := 0.5
## How much brighter the front of a power is while it runs.
@export var front := 2.2

@export_group("Ours")
## Our light on the houses and in the beam, and how much of it there is on the houses before the bridges burn.
@export var ours_light := Color(1.0, 0.62, 0.16)
@export_range(0.0, 1.0) var ours_share := 0.6
## How much brighter the lit city is, seen from low, once the Core is all ours (0: not at all).
@export var city_ours := 0.9
## What lies nearer to its middle than this share of its half width is a bridge, no strand.
@export_range(0.0, 1.0) var inner := 0.62

@export_group("Deck")
## What stands on the plinth. Alpha 0: it burns with the lowest power.
@export var deck_stone := Color(0.2, 0.235, 0.25)
@export var deck_metal := Color(0.05, 0.058, 0.07)
@export var deck_glass := Color(0.02, 0.03, 0.04)
## Of the parked cars, in turn.
@export var deck_paint: Array[Color] = [Color(0.16, 0.17, 0.19), Color(0.3, 0.32, 0.33), Color(0.05, 0.09, 0.12), Color(0.22, 0.05, 0.06)]
@export var deck_lamp := Color(1, 1, 1, 0)
@export var deck_tail := Color(1.0, 0.08, 0.05, 0)

@export_group("Beam")
## Metres: how wide at its top, how high.
@export var beam_size := Vector2(380, 3600)
@export_range(0.0, 1.0) var beam_foot := 0.16
@export var beam_strength := 0.75
## How strong it still is once it stands open to us, however few of its powers burn.
@export_range(0.0, 1.0) var open_beam := 0.8


## What is wrong with it, by name; empty: nothing.
func validate() -> PackedStringArray:
	var bad := PackedStringArray()
	if light.get_luminance() <= 0.0:
		bad.append("light: it gives none")
	if wide <= 0.0:
		bad.append("wide: not above 0")
	if reach <= 0.0:
		bad.append("reach: not above 0")
	if gap < 0.0 or edge <= 0.0:
		bad.append("gap, edge: below 0")
	if beam_size.x <= 0.0 or beam_size.y <= 0.0:
		bad.append("beam_size: not above 0")
	return bad
