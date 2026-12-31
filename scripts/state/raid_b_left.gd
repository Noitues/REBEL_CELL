class_name RaidBLeft
extends RefCounted
## Somebody who stayed behind, and at which place of the last raid (the number after the last site: our HQ).

var sign: String = ""
var kind: String = ""
var place: int = 0


func _init(q: RaidBPerson, i: int) -> void:
	sign = q.sign
	kind = q.kind
	place = i
