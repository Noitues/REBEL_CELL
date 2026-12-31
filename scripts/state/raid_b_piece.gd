class_name RaidBPiece
extends RefCounted
## A trap in hand: what it is, whose, and for which place of the last raid (-1: any). What upgrades add is nobody's and is not listed.

var kind: String = ""
var who: String = ""
var place: int = -1


func _init(of_kind: String, call_sign: String, of_place: int = -1) -> void:
	kind = of_kind
	who = call_sign
	place = of_place
