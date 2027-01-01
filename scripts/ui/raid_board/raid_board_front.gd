class_name RaidBoardFront
extends RefCounted
## A front that runs down the raid's streets from one corner: fire, an order from machine to machine, bulbs, a spark along its cable, the
## dark. It says when it touches what, so that whoever it touches reacts then and not before. Metres are counted along the streets, not as
## the crow flies. No node, no clock: ask it with the seconds since it started.

## So often the way back from seconds to metres is halved.
const HALVINGS := 24

var _model: RaidBoardModel
var _course: PackedVector2Array
var _speed := 0.0
var _far: PackedFloat32Array = []  # corner -> metres from where it starts, INF: no street leads there


## From corner `from`, by `course` ((seconds, metres), rising, as in RaidBoardEffects.arrival; `speed` = how fast it starts out, 0: evenly). It
## does not enter the streets `shut`.
func _init(p_model: RaidBoardModel, from: int, course: PackedVector2Array, speed: float = 0.0, shut: Array[int] = []) -> void:
	_model = p_model
	_course = course
	_speed = speed
	_far.resize(p_model.corners.size())
	_far.fill(INF)
	_far[from] = 0.0
	var ends: Array[PackedInt32Array] = []  # corner -> the streets that end there, the lower number first
	ends.resize(p_model.corners.size())
	var long := PackedFloat64Array()
	for i in (p_model.data["streets"] as Array).size():
		var s: Dictionary = p_model.data["streets"][i]
		long.append(0.0 if shut.has(i) else PencilShapes.length_of(p_model.course(i)))
		if not shut.has(i):
			ends[int(s["a"])].append(i)
			if int(s["b"]) != int(s["a"]):
				ends[int(s["b"])].append(i)
	var open: Array[int] = [from]
	while not open.is_empty():
		var n := open[0]
		for c in open:  # the nearest first, of two as near the lower number
			if _far[c] < _far[n] or (_far[c] == _far[n] and c < n):
				n = c
		open.erase(n)
		for i in ends[n]:
			var s: Dictionary = p_model.data["streets"][i]
			var to := int(s["b"]) if int(s["a"]) == n else int(s["a"])
			var far := _far[n] + long[i]
			if far < _far[to]:
				_far[to] = far
				if not open.has(to):
					open.append(to)


## A front that runs `speed` metres a second all the way.
static func even(p_model: RaidBoardModel, from: int, speed: float, shut: Array[int] = []) -> RaidBoardFront:
	return RaidBoardFront.new(p_model, from, PackedVector2Array([Vector2.ZERO, Vector2(1.0, speed)]), 0.0, shut)


## Metres along the streets to corner `n`.
func far_to(n: int) -> float:
	return _far[n]


## Metres along the streets to the place on them nearest to city point `p`.
func far_at(p: Vector2) -> float:
	var least := INF
	var out := INF
	for i in (_model.data["streets"] as Array).size():
		var s: Dictionary = _model.data["streets"][i]
		var line := _model.course(i)
		var long := PencilShapes.length_of(line)
		var gone := 0.0
		for k in line.size() - 1:
			var on := Geometry2D.get_closest_point_to_segment(p, line[k], line[k + 1])
			var off := on.distance_to(p)
			var here := gone + line[k].distance_to(on)
			var far := minf(_far[int(s["a"])] + here, _far[int(s["b"])] + long - here)
			if off < least - 0.01 or (off < least + 0.01 and far < out):
				least = minf(least, off)
				out = far
			gone += line[k].distance_to(line[k + 1])
	return out


## Seconds after its start until it is at corner `n` (INF: never).
func when_to(n: int) -> float:
	return _when(_far[n])


## The same for city point `p`, by the nearest street.
func when_at(p: Vector2) -> float:
	return _when(far_at(p))


func _when(far: float) -> float:
	return INF if far == INF else maxf(0.0, RaidBoardEffects.arrival(_course, far, _speed))


## How far (metres) it has run `t` seconds after its start.
func run(t: float) -> float:
	var least := 0.0
	var most := _course[_course.size() - 1].y
	while _when(most) < t:
		most *= 2.0
	for i in HALVINGS:
		var mid := (least + most) * 0.5
		if _when(mid) <= t:
			least = mid
		else:
			most = mid
	return least


## Where it is `t` seconds after its start: a city point in every street it runs through just then.
func heads(t: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var far := run(t)
	for i in (_model.data["streets"] as Array).size():
		var s: Dictionary = _model.data["streets"][i]
		var line := _model.course(i)
		var long := PencilShapes.length_of(line)
		for from: String in ["a", "b"]:
			var other: float = _far[int(s["b" if from == "a" else "a"])]
			var gone := far - _far[int(s[from])]
			if gone < 0.0 or gone > long or other + long - gone < far:  # not here yet, through, or it has met the one that came from the other end
				continue
			out.append(RaidBoardMarks.along(line, gone if from == "a" else long - gone))
	return out
