class_name RaidBFuse
extends RefCounted
## A CAR FIRE that has been set off and starts later (SHRAPNEL). Never changed: another one takes its place.

var trap: RaidBTrap = null
## Steps until it burns; the number of the spring that lit it.
var left: int = 0
var spring: int = 0


func _init(t: RaidBTrap, steps: int, id: int) -> void:
	trap = t
	left = steps
	spring = id


## The same with one step less to go.
func shorter() -> RaidBFuse:
	return RaidBFuse.new(trap, left - 1, spring)
