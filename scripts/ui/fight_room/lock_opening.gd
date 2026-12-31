class_name LockOpening
extends LockMove
## The end of a won fight: the ring breaks at the door's seam and both halves go with the leaves (`LockTake.won`).

## The store stands open.
signal opened

var _glass := LockGlass.new()


func _init() -> void:
	super()
	name = "LockOpening"
	add_child(_glass)


func _begin(_wheel: Dictionary) -> void:
	_glass.lock = lock


func _state(at: float) -> Dictionary:
	return LockTake.won(_take, at)


func _seconds() -> float:
	return LockTake.won_seconds(_take)


func _ended() -> void:
	opened.emit()
