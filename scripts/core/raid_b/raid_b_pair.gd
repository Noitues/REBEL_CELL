class_name RaidBPair
extends RefCounted
## Two of our sites (or one) the last raid could come for before the HQ, and which of the views that needs.

var districts: PackedInt32Array = []
var view: int = 0


func _init(of: PackedInt32Array, in_view: int) -> void:
	districts = of
	view = in_view
