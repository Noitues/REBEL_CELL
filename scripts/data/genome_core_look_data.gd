class_name GenomeCoreLookData
extends Resource
## The look of THE GENOME CORE in the city (`content/config/genome_core_look.tres`): its light, its beam, how dark a length without power is.

const CONFIG_PATH := "res://content/config/genome_core_look.tres"

@export_group("Size")
## Metres from wall to wall of the helix: what its cleared ground has room for (docs/storyboards/WORLD.md 5). Its height follows.
@export var wide := 200.0
## Its plinth: how much wider than the helix, and how high (metres).
@export var plinth := Vector2(1.12, 14.0)

@export_group("Light")
## The colour it throws on the houses round it, and of its beam.
@export var light: Color
## How far it reaches (metres), and how strong it is on a wall that looks at it.
@export var reach := 1100.0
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

@export_group("Beam")
## Metres: how wide at its top, how high.
@export var beam_size := Vector2(380, 3600)
@export_range(0.0, 1.0) var beam_foot := 0.16
@export var beam_strength := 0.75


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
