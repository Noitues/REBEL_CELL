class_name RaidBoardDrops
extends RefCounted
## Where on its street a container comes down: at the end where the most of those it hits stand, not in the empty middle. No node in here, and
## no chance: the same raid has it in the same place, however it is opened.


## City point (metres) of the container on street `e` of `model`, `inside` metres into the street from that end; the middle of the street when it hits nobody.
static func spot(model: RaidBoardModel, e: int, inside: float) -> Vector2:
	var end := end_of(model, e)
	if end < 0:
		return model.middle(e)[0]
	var line := model.course(e).duplicate()
	if int(model.data["streets"][e]["b"]) == end:
		line.reverse()
	var at := minf(inside, PencilShapes.length_of(line) * 0.5)
	return PencilShapes.trim(line, at, at + 1.0)[0]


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


## The ids of those who stand at that end: they are under it. The others it puts out stand streets away.
static func under(model: RaidBoardModel, e: int) -> Array[int]:
	var end := end_of(model, e)
	var out: Array[int] = []
	for u in victims(model, e):
		if int(u["corner"]) == end:
			out.append(int(u["id"]))
	return out


## The units that the container on street `e` puts out, as they stood before it fell. What a truck's wreck shuts besides hits nobody.
static func victims(model: RaidBoardModel, e: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in range(1, model.frames.size()):
		var before: Dictionary = model.frames[i - 1]
		var now: Dictionary = model.frames[i]
		if not (now["containers"] as Array).any(func(q: float) -> bool: return int(q) == e):
			continue
		if RaidBoardMarks.fresh_box(before, now) != e:
			return out  # it lay there before, or came with another
		var gone := {}
		for u: Dictionary in now["units"]:
			if u["out"]:
				gone[int(u["id"])] = true
		for u: Dictionary in before["units"]:
			if gone.has(int(u["id"])) and not u["out"] and int(u["corner"]) >= 0:
				out.append(u)
		return out
	return out
