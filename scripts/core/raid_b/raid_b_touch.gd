class_name RaidBTouch
extends RefCounted
## What a trap would do to one unit.

var unit: RaidBUnit = null
## Steps it is held, or blocks it is sent back; out for good.
var value: int = 0
var out: bool = false
## The combo that changes what happens to it, and the one that reaches it at all ("": none).
var combo: String = ""
var via: String = ""
## A truck sent back: the roadblock it will ram, and the corner it rams it from.
var aim_street: int = -1
var aim_corner: int = -1
## The way it runs instead of the way it came (GHOST); it is slowed, not held (NECROSIS).
var trail: RaidBTrail = null
var slows: bool = false


func _init(u: RaidBUnit, much: int, by: String = "", through: String = "", gone: bool = false) -> void:
	unit = u
	value = much
	combo = by
	via = through
	out = gone
