class_name GenomeCoreLookData
extends Resource
## The look of THE GENOME CORE in the city (`content/config/genome_core_look.tres`): its light, its beam, how dark a length without power is.

const CONFIG_PATH := "res://content/config/genome_core_look.tres"

@export_group("Light")
## The colour it throws on the houses round it, and of its beam.
@export var light: Color
## How far it reaches (metres), on roofs and on walls.
@export var reach := 950.0
@export var on_roofs := 0.3
@export var on_walls := 0.24

@export_group("Power")
## What is left of a length whose power is out (1 = nothing is taken).
@export_range(0.0, 1.0) var out := 0.1
## How much brighter than the bare model a length with power is.
@export var burns := 1.7
## Metres between two lengths that stay dark, and how sharp the edge of a power is while it runs.
@export var gap := 15.0
@export var edge := 14.0
## How much brighter the front of a power is while it runs.
@export var front := 2.2

@export_group("Beam")
## Metres: how wide at its top, how high.
@export var beam_size := Vector2(460, 4200)
@export_range(0.0, 1.0) var beam_foot := 0.16
@export var beam_strength := 0.75


## What is wrong with it, by name; empty: nothing.
func validate() -> PackedStringArray:
	var bad := PackedStringArray()
	if light.get_luminance() <= 0.0:
		bad.append("light: it gives none")
	if reach <= 0.0:
		bad.append("reach: not above 0")
	if gap < 0.0 or edge <= 0.0:
		bad.append("gap, edge: below 0")
	if beam_size.x <= 0.0 or beam_size.y <= 0.0:
		bad.append("beam_size: not above 0")
	return bad
