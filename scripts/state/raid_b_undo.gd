class_name RaidBUndo
extends RefCounted
## The hand and the streets before one move of a planning, to take it back.

const _LISTS: Array[StringName] = [
	&"own", &"bag", &"bricks", &"brick_at", &"blocks", &"traps", &"gates", &"placed_blocks", &"placed_traps",
	&"hand_blocks", &"hand_traps", &"outside", &"radio", &"twins", &"wires",
	&"spare_blocks", &"spare_traps", &"hired",
]

var _was: Dictionary[StringName, Variant] = {}
var _kit: Dictionary[String, int] = {}


func _init(s: RaidBState) -> void:
	for k in _LISTS:
		_was[k] = s.get(k)
	_kit = s.kit.duplicate()


## Puts everything back.
func back(s: RaidBState) -> void:
	for k in _LISTS:
		s.set(k, _was[k])
	s.kit = _kit
