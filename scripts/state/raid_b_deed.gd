class_name RaidBDeed
extends RefCounted
## A piece of ours that went off, by the number its combos carry. Never changed.

var id: int = 0
var step: int = 0
## What it was: a trap's kind, WALL, GATE, BOX or BRIDGE; a trap's corner, a gate's street, a bridge's number; whose trap, of which place, doubled; how a roadblock came: held, moved or market; whose container: yard.
var piece: String = ""
var corner: int = -1
var street: int = -1
var who: String = ""
var place: int = -1
var twin: bool = false
## A trap that was bought for this raid.
var bought: bool = false
var wall: String = ""


func _init(what: String, how: String = "") -> void:
	piece = what
	wall = how
