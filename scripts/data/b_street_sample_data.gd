class_name BStreetSampleData
extends BContentData
## A sample street the prototype generated (street_gen.json `samples`): the parity fixture for the street
## generator (slice S5). `layers` is an Array of layers, each an Array of node Dictionaries
## {id, layer, row, type, arch, tier, links}; arch is null for a node without an archetype.

@export var seed_value: int = 0
@export var site_tier: int = 0
@export var depth: int = 0
@export var places: PackedStringArray = PackedStringArray()
@export var layers: Array = []
## True for the Corp HQ street sample.
@export var hq: bool = false


func kind_name() -> String:
	return "street_sample"


func validate() -> PackedStringArray:
	var errors := super.validate()
	if layers.size() != depth:
		errors.append("Street sample %s: %d layers for depth %d." % [id, layers.size(), depth])
	if places.size() != depth:
		errors.append("Street sample %s: %d places for depth %d." % [id, places.size(), depth])
	return errors
