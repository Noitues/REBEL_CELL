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
	var out := LockTake.won(_take, at)
	if float(out["open"]) > 0.0 and lock.on_glass:
		lock.on_glass = false  # from here on it is on the door: what stands before the wall stands before it
	return out


func _seconds() -> float:
	return LockTake.won_seconds(_take)


func _ended() -> void:
	opened.emit()
