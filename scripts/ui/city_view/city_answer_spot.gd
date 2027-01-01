class_name CityAnswerSpot
extends RefCounted
## Where the answers to a question about one place hang beside it: under its name, or on another side where they hide less. Pure maths (px).

## A coin hidden, a name touched, the photos touched, and every px the screen's edge pushes them off their side.
const COSTS := Vector4(1.0, 2.0, 4.0, 0.1)
## They change sides only for at least so much less.
const KEEPS := 0.5


## [the upper left corner of the answers, which of `sides` that is]. They are `all` large and belong to the place at `at`; `sides`: from there to the
## point of them that z and w name (shares of their size), the best first. `coins`, each `radius` large, `names` and `over`, what hangs over the city,
## are kept clear of while that can be; `room`: the screen; `now`: the side they hang at already (-1: none).
static func find(at: Vector2, all: Vector2, sides: Array[Vector4], coins: Array[Vector2], radius: float, names: Array[Rect2], over: Array[Rect2], room: Rect2, now: int = -1) -> Array:
	var best: Array = [at, -1]
	var least := INF
	for k in sides.size():
		var s := sides[k]
		var from := at + Vector2(s.x, s.y) - all * Vector2(s.z, s.w)
		var on := Rect2(from.clamp(room.position, room.end - all), all)
		var cost := on.position.distance_to(from) * COSTS.w
		for c in coins:
			cost += COSTS.x * float(c.distance_to(c.clamp(on.position, on.end)) < radius)
		for n in names:
			cost += COSTS.y * float(n.intersects(on))
		for o in over:
			cost += COSTS.z * float(o.intersects(on))
		if k != now:
			cost += KEEPS * float(now >= 0)
		if cost < least - 0.001:
			least = cost
			best = [on.position, k]
	return best
