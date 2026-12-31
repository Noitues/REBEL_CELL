class_name RaidBGoal
extends RefCounted
## A site they want in the last raid, before our HQ. Never changed: when it falls another one takes its place in the list.

var corner: int = 0
var district: int = 0
var kind: String = ""
## The step it fell in, 0 while it stands.
var fell: int = 0


func _init(n: int, d: int, of_kind: String, step: int = 0) -> void:
	corner = n
	district = d
	kind = of_kind
	fell = step
