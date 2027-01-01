class_name RaidBPerson
extends RefCounted
## One of the crew in a raid, and what they bring to it. Never changed.

var sign: String = ""
## SAPPER, GUNNER, HACKER or FIXER.
var kind: String = ""
var traps: Array[String] = []
var roadblocks: int = 0


func _init(call_sign: String, of_kind: String) -> void:
	sign = call_sign
	kind = of_kind
