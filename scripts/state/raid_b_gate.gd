class_name RaidBGate
extends RefCounted
## A STEEL GATE of ours: its streets, whether it stands open, how often it may still be opened and shut. Never changed.

var streets: PackedInt32Array = []
var open: bool = false
var opens: int = 0
var shuts: int = 0


func _init(es: PackedInt32Array, is_open: bool, may_open: int, may_shut: int) -> void:
	streets = es
	open = is_open
	opens = may_open
	shuts = may_shut
