class_name CityHintLine
extends RefCounted
## Where the line that says how it goes (PUT SOMEONE ON A PLACE) can stand, and the way of its arrow to a place: neither ever crosses a coin. px throughout.

## How far the line may stand higher (or lower) than where it belongs, the nearest first, and how far its arrow may swing out to one side.
const LIFTS: Array[float] = [0.0, -34.0, 30.0, 58.0, 84.0, -68.0, -102.0, -136.0, -170.0, -204.0]
const BENDS: Array[float] = [0.0, 45.0, -45.0, 90.0, -90.0, 140.0, -140.0, 200.0, -200.0, 260.0, -260.0]
## Or it goes up so far beside the coin, and comes from there.
const SIDES: Array[float] = [105.0, 135.0, 170.0, -105.0, -135.0, -170.0]
## The writing is so high above its line and so deep below it; the arrow begins so far behind it.
const HIGH := 30.0
const DEEP := 14.0
const GAP := 8.0
const CLEAR := 7.0
## The arrow is broad and has a head: it goes so far round a name, if there is a way.
const NAME_AIR := 14.0
## The arrow is at least so long.
const SHORT := 24.0


## [where the writing begins, then the points of the line under it and of the arrow]; empty when no way is free. The writing is `wide` and belongs at `at`,
## `goals` are the coins that can be pointed at, `coins` all there are, `radius` how large one is; `signs`: what else may never be crossed;
## `names`: what is written beside the coins, kept clear of while it can be.
static func lay(at: Vector2, wide: float, goals: Array[Vector2], coins: Array[Vector2], radius: float, names: Array[Rect2] = [], signs: Array[Rect2] = []) -> PackedVector2Array:
	for air: float in [NAME_AIR, 0.0, -1.0]:
		var kept := signs.duplicate()
		if air >= 0.0:
			for n in names:
				kept.append(n.grow(air))
		for lift in LIFTS:
			var here := at + Vector2(0, lift)
			var text := Rect2(here.x, here.y - HIGH, wide, HIGH + DEEP)
			if coins.any(func(c: Vector2) -> bool: return c.distance_to(c.clamp(text.position, text.end)) < radius + CLEAR) or kept.any(func(n: Rect2) -> bool: return n.grow(CLEAR).intersects(text)):
				continue
			var from := here + Vector2(wide + GAP, 6)
			var near := goals.filter(func(c: Vector2) -> bool: return c.distance_to(from) > radius * 2.0 + SHORT and (goals.size() == 1 or c.x > from.x + radius * 2.0))  # the only one is pointed at wherever it lies
			near.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_to(from) < b.distance_to(from))
			for goal: Vector2 in near:
				var ways: Array[PackedVector2Array] = []
				for bend in BENDS:
					ways.append(_way(from, goal, bend, radius))
				for side in SIDES:
					ways.append(_round(from, goal, side, radius))
				for way in ways:
					if _free(way, goal, coins, radius, kept, text):
						return PackedVector2Array([here, here + Vector2(0, 9)]) + way
	return PackedVector2Array()


## A line from coin `from` to coin `to` that bends round every other coin, and round the `names` if it can.
static func between(from: Vector2, to: Vector2, coins: Array[Vector2], radius: float, names: Array[Rect2] = []) -> PackedVector2Array:
	var others := coins.filter(func(c: Vector2) -> bool: return not c.is_equal_approx(from) and not c.is_equal_approx(to))
	var all: Array[Vector2] = []
	all.assign(others)
	for kept: Array[Rect2] in [names, [] as Array[Rect2]]:
		for bend in BENDS:
			var mid := from.lerp(to, 0.5) + (to - from).normalized().orthogonal() * bend
			var way := PencilShapes.chaikin(PackedVector2Array([from.move_toward(mid, radius + 4.0), mid, to.move_toward(mid, radius + 4.0)]))
			if _free(way, to, all, radius, kept, Rect2()):
				return way
	return PackedVector2Array()


static func _way(from: Vector2, goal: Vector2, bend: float, radius: float) -> PackedVector2Array:
	var out := (goal - from).normalized().orthogonal() * bend
	var mid := Vector2(lerpf(from.x, goal.x, 0.55), from.y + 4.0) if bend == 0.0 else from.lerp(goal, 0.5) + out
	return PencilShapes.chaikin(PackedVector2Array([from, mid, goal.move_toward(mid, radius + 12.0)]))


## Past the coin, up beside it and back to it from that side: what hangs under a coin is gone round.
static func _round(from: Vector2, goal: Vector2, side: float, radius: float) -> PackedVector2Array:
	var beside := goal + Vector2(side, 10.0)
	return PencilShapes.chaikin(PackedVector2Array([from, Vector2(beside.x, from.y + 2.0), beside, goal.move_toward(beside, radius + 12.0)]))


static func _free(way: PackedVector2Array, goal: Vector2, coins: Array[Vector2], radius: float, names: Array[Rect2], text: Rect2) -> bool:
	for i in way.size() - 1:
		for c in coins:
			if c != goal and c.distance_to(Geometry2D.get_closest_point_to_segment(c, way[i], way[i + 1])) < radius + CLEAR:
				return false
		if text.has_point(way[i + 1]) or text.has_point(way[i].lerp(way[i + 1], 0.5)):
			return false
		for n in names:
			if Array(PackedFloat32Array([0.0, 0.25, 0.5, 0.75, 1.0])).any(func(k: float) -> bool: return n.has_point(way[i].lerp(way[i + 1], k))):
				return false
	return true
