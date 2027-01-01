class_name RaidBWider
extends RefCounted
## Corners a combo adds to a trap's own, and how much longer or farther it works there.

var combo: String = ""
var corners: PackedInt32Array = []
var more: int = 0


func _init(id: String, at: PackedInt32Array, much: int) -> void:
	combo = id
	corners = at
	more = much
