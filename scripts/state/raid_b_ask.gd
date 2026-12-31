class_name RaidBAsk
extends RefCounted
## A question a raid waits for: a place of the last raid has fallen; does its operative stay behind?

var place: int = 0
var who: String = ""
## Their traps that were not laid: {kind: how many}.
var lost: Dictionary[String, int] = {}


func _init(i: int, call_sign: String, traps: Dictionary[String, int]) -> void:
	place = i
	who = call_sign
	lost = traps
