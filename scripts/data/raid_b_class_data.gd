class_name RaidBClassData
extends Resource
## What one class of netrunner brings to every slow-burn raid.

@export var id: String = ""
## The traps, by kind (RaidBState.TRAPS); how many more of a kind the others bring; roadblocks, once a raid.
@export var brings: Array[String] = []
@export var copies: int = 0
@export var roadblocks: int = 0


## What is wrong with it, in words; empty when nothing is.
func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	if id.is_empty():
		errors.append("raid class: no id")
	for k in brings:
		if not RaidBState.TRAPS.has(k):
			errors.append("raid class %s: no such trap %s" % [id, k])
	if brings.is_empty() and copies < 1:
		errors.append("raid class %s: brings nothing" % id)
	return errors
