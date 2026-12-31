class_name RaidBPassing
extends RefCounted
## Somebody about to pass a street, and the corners of their way from where they stand.

var unit: RaidBUnit = null
var way: PackedInt32Array = []


func _init(u: RaidBUnit, corners: PackedInt32Array) -> void:
	unit = u
	way = corners
