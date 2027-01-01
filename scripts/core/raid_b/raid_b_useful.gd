class_name RaidBUseful
extends RefCounted
## A piece somebody could be caught with: the corners where one has to stand for it, and the trap's own corner (-1: no trap).

var corners: PackedInt32Array = []
var trap: int = -1


func _init(at: PackedInt32Array, n: int = -1) -> void:
	corners = at
	trap = n
