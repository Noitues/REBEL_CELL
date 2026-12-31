class_name ClimbAir
extends RefCounted
## The air over a city that a run climbs above: how far one sees, the real houses under it, the traffic on the streets that lead to its foot. It comes over
## the street's own air and goes again little by little (`share`): the camera does not cut, so the air must not either. `World` asks it for its numbers.

## Where the street's haze begins at the nearest, and how far it then lets see (world units).
const STREET := Vector2(0.0, 24.0)

## As `STREET`, for this air.
var haze := STREET
## How far off the climb looks, for the fog of the far city (world units).
var reach := 1.0
## How much of the light on the chosen place stays however near the eye comes (0 to 1).
var spot := 0.0
## The traffic of the streets that run at the foot: how strongly it shines, how far beside the foot one may pass, how far out (world units).
var lead := Vector3.ZERO
var share := 0.0
var goal := 0.0
## Whose air it is: one that leaves later must not take away what the next has asked for.
var of: Node = null


## `by` climbs now.
func rise(by: Node) -> void:
	of = by
	goal = 1.0


## `by` climbs no more.
func fall(by: Node) -> void:
	if of == by:
		of = null
		goal = 0.0


## Goes on by `step` (1: all the way); whether anything changed.
func go(step: float) -> bool:
	if share == goal:
		return false
	share = move_toward(share, goal, step)
	return true


## Whether there is any of it.
func is_there() -> bool:
	return share > 0.0


## The haze now. How thick it is goes evenly, not how far one sees.
func haze_now() -> Vector2:
	return Vector2(lerpf(STREET.x, haze.x, share), 1.0 / lerpf(1.0 / STREET.y, 1.0 / haze.y, share))


## The distance the far city's fog is measured with, when the eye looks `off` far.
func reach_now(off: float) -> float:
	return 1.0 / lerpf(1.0 / off, 1.0 / reach, share)
