class_name RaidBTrail
extends RefCounted
## The corners a unit came by, from where it stands back to its door. A link is never changed once it is made, so a raid
## and its copies share them.

var corner: int = 0
var before: RaidBTrail = null


func _init(n: int, p: RaidBTrail = null) -> void:
	corner = n
	before = p
