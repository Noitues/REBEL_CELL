class_name RaidBMove
extends RefCounted
## Somebody's move in one step: from which corner, whether back the way it came, and the trail it then has.

var unit: RaidBUnit = null
var from: int = 0
var back: bool = false
var trail: RaidBTrail = null


func _init(u: RaidBUnit, was: int, backwards: bool, then: RaidBTrail) -> void:
	unit = u
	from = was
	back = backwards
	trail = then
