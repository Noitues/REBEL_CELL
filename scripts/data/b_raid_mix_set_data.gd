class_name BRaidMixSetData
extends BContentData
## A corp unit mix of a site raid (raid_mix.json `sets`, v58d): the raid seed picks set (raidSeed >>> 4) % n of its Heat
## tier; unit i of every wave takes type `units[i % units.size()]`. Heat 25 one type, 50 two, 75 three, 100 four.

@export var heat_tier: int = 25
@export var set_index: int = 0
## Unit ids (units.json), in the order they are dealt along a wave.
@export var units: PackedStringArray = PackedStringArray()
## SY23 (prototype C5, raid_mix.json `sets_c5`): non-empty = this is a C5 set (one-for-one swaps [{from, to, at}] of the set of the same
## tier and index); used instead of that set only while the campaign lever behaviorRule is 1.
@export var replaces: Array = []


func kind_name() -> String:
	return "raid_mix_set"


func validate() -> PackedStringArray:
	var errors := super.validate()
	if heat_tier <= 0 or set_index < 0:
		errors.append("Raid mix set %s: tier or index out of range." % id)
	if units.is_empty():
		errors.append("Raid mix set %s: no units." % id)
	return errors
