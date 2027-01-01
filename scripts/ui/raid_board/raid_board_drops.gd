class_name RaidBoardDrops
extends RefCounted
## Where on its street a container comes down: at the end where the most of those it hits stand, not in the empty middle. No node in here, and
## no chance: the same raid has it in the same place, however it is opened.


## So much further into the street lies one that bars it: a whole truck stands before it.
const BARS_IN := 3.0


## City point (metres) of the container on street `e` of `model`, `inside` metres into the street from that end; the middle of the street when it hits nobody.
static func spot(model: RaidBoardModel, e: int, inside: float) -> Vector2:
	return _step(model, e, inside)[0]


## The way into the street (1 long) where its container lies, from the end it came down at.
static func way(model: RaidBoardModel, e: int, inside: float) -> Vector2:
	var step := _step(model, e, inside)
	return (step[-1] - step[0]).normalized()  # on a bend its second point is the first once more


## The metre of street `e` that begins where its container lies.
static func _step(model: RaidBoardModel, e: int, inside: float) -> PackedVector2Array:
	var end := end_of(model, e)
	if end < 0:
		var middle := model.middle(e)
		return PackedVector2Array([middle[0], middle[0] + middle[1]])
	var line := model.course(e).duplicate()
	if int(model.data["streets"][e]["b"]) == end:
		line.reverse()
	var at := minf(inside * (BARS_IN if bars(model, e) else 1.0), PencilShapes.length_of(line) * 0.5)
	return PencilShapes.trim(line, at, at + 1.0)


## Whether the container of street `e` came down on a truck alone, so that it lies across the street and shuts it for good (ROADBLOCK FOR
## GOOD). When it crushed a held crowd as well it lies on them.
static func bars(model: RaidBoardModel, e: int) -> bool:
	var i := _fell(model, e)
	if i < 0:
		return false
	var combos: Array = model.frames[i]["combos"]
	return combos.any(func(c: Dictionary) -> bool: return c["kind"] == "GOOD" and int(c["street"]) == e) and not combos.any(func(c: Dictionary) -> bool: return c["word"] == "CRUSH")


## The frame with which the container of street `e` came down as the one that was dropped, or -1.
static func _fell(model: RaidBoardModel, e: int) -> int:
	for i in range(1, model.frames.size()):
		if (model.frames[i]["containers"] as Array).any(func(q: float) -> bool: return int(q) == e):
			return i if RaidBoardMarks.fresh_box(model.frames[i - 1], model.frames[i]) == e else -1  # -1: it came with another
	return -1


## The corner of street `e` its container comes down at, or -1: where the most of its victims stand, of two alike where the first of them does;
## when nobody stands at either, the one nearer to them.
static func end_of(model: RaidBoardModel, e: int) -> int:
	var hit := victims(model, e)
	if hit.is_empty():
		return -1
	var a := int(model.data["streets"][e]["a"])
	var b := int(model.data["streets"][e]["b"])
	var at_a := 0
	var at_b := 0
	var far_a := 0.0
	var far_b := 0.0
	var first := -1
	for u in hit:
		var n := int(u["corner"])
		at_a += int(n == a)
		at_b += int(n == b)
		if first < 0 and n in [a, b]:
			first = n
		far_a += model.corners[n].distance_to(model.corners[a])
		far_b += model.corners[n].distance_to(model.corners[b])
	if first < 0:
		return a if far_a <= far_b else b
	return first if at_a == at_b else (a if at_a > at_b else b)


## Whether somebody is left standing at the corner where the container of street `e` came down: on the map its sign lies clear of them.
static func has_left(model: RaidBoardModel, e: int) -> bool:
	var i := _fell(model, e)
	var end := end_of(model, e)
	return i >= 0 and end >= 0 and (model.frames[i]["units"] as Array).any(func(u: Dictionary) -> bool: return not u["out"] and int(u["corner"]) == end)


## The ids of those who stand at that end: they are under it. The others it puts out stand streets away.
static func under(model: RaidBoardModel, e: int) -> Array[int]:
	var end := end_of(model, e)
	var out: Array[int] = []
	for u in victims(model, e):
		if int(u["corner"]) == end:
			out.append(int(u["id"]))
	return out


## The container of street `e`, `inside` metres into it, and every corner (city metres) where it puts somebody out: what a picture of it has to show.
static func all_of_it(model: RaidBoardModel, e: int, inside: float) -> PackedVector2Array:
	var out := PackedVector2Array([spot(model, e, inside)])
	for u in victims(model, e):
		if not out.has(model.corners[int(u["corner"])]):
			out.append(model.corners[int(u["corner"])])
	return out


## Whether all of that lies within `most` metres: one picture shows it with models in it, not signs.
static func fits(model: RaidBoardModel, e: int, inside: float, most: float) -> bool:
	var pts := all_of_it(model, e, inside)
	return Array(pts).all(func(a: Vector2) -> bool: return Array(pts).all(func(b: Vector2) -> bool: return a.distance_to(b) <= most))


## The units that the container on street `e` puts out, as they stood before it fell. What a truck's wreck shuts besides hits nobody.
static func victims(model: RaidBoardModel, e: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var i := _fell(model, e)
	if i < 0:
		return out
	var gone := {}
	for u: Dictionary in model.frames[i]["units"]:
		if u["out"]:
			gone[int(u["id"])] = true
	for u: Dictionary in model.frames[i - 1]["units"]:
		if gone.has(int(u["id"])) and not u["out"] and int(u["corner"]) >= 0:
			out.append(u)
	return out
