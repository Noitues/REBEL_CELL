class_name LockStays
extends LockMove
## A fight is left and its door stays shut: the page goes off the ring, which hangs there as it was left.

## The page is gone.
signal gone


func _init() -> void:
	super()
	name = "LockStays"


func _begin(_wheel: Dictionary) -> void:
	lock.on_glass = false


func _state(at: float) -> Dictionary:
	var out := super(at)
	out["glass"] = 1.0 - clampf(at / _seconds(), 0.0, 1.0)
	return out


## As long as a fight's page takes to come.
func _seconds() -> float:
	var show: Array = StreetRouteConfigData.shipped().passages["in_fight"]["show"]
	return float(show[1]) - float(show[0])


func _ended() -> void:
	gone.emit()
