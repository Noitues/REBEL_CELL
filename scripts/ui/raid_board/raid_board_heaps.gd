class_name RaidBoardHeaps
extends RefCounted
## Units that stand on one corner of the raid's map are a heap of symbols. Where a heap would lie on something of yours (a trap, a roadblock,
## the sign of a trap that was sprung, the cars of a JAM), the heap makes way: it goes along one of the streets of its corner as far as it must,
## and stays nearer to its own corner than to the next. What it would have covered never moves.

## Of a street a heap goes so much at most (share), in steps of so many metres.
const MOST := 0.45
const STEP := 6.0
## How large a symbol is to its neighbours, how far what hangs under a held one reaches, and what lies on a tile's rim (shares of their radius).
const ROUND := 1.3
const HANGS := 2.2
const TILE := 1.15
## So little of a cover (px at 1080p) is none, and a metre further costs so much of one.
const FREE := 3.0
const FAR_COSTS := 0.02
## A heap gives way faster than this many seconds.
const TAKES := 0.18
## The knot of cars on the corner of a JAM (car steps from its middle).
const KNOT := 1.4

## Corner -> how far (metres) its heap has gone aside in the frame at hand.
var goes: Dictionary = {}
var _from: Dictionary = {}  # the same as the frame came
var _t := INF
var _known: Array = []  # what `goes` was worked out for
var _marks: RaidBoardMarks


func _init(marks: RaidBoardMarks) -> void:
	_marks = marks


## Another frame is on the board; `jump`: at once.
func turn(jump: bool) -> void:
	_from = {} if jump else goes.duplicate()
	_t = INF if jump or Settings.reduce_motion else 0.0
	_known.clear()


func advance(delta: float) -> void:
	_t += delta
	_settle()


## The heap of corner `n` stands so far (metres) from it.
func aside(n: int) -> Vector2:
	var to: Vector2 = goes.get(n, Vector2.ZERO)
	return (_from.get(n, to) as Vector2).lerp(to, smoothstep(0.0, TAKES, _t))


## The middle of the heap of corner `n` (px).
func at(n: int) -> Vector2:
	return _marks.stage.pixel(_marks.model.corners[n] + aside(n))


## One that walks from corner `a` to corner `b`, `share` of its way done: it leaves the heap it was in and comes to the next one's place.
func walker(a: int, b: int, share: float) -> Vector2:
	var from: Vector2 = _from.get(a, Vector2.ZERO)
	return from * (1.0 - smoothstep(0.0, 0.4, share)) + (goes.get(b, Vector2.ZERO) as Vector2) * smoothstep(0.6, 1.0, share)


## The heap of each corner of `units`: [[unit, how many, where it is drawn from the heap's middle (px)], ...]. Equal ones are one symbol with a number.
static func laid(marks: RaidBoardMarks, units: Array) -> Dictionary:
	var stacks := {}  # corner -> {look key: [units]}
	for u: Dictionary in units:
		var c := int(u["corner"])
		if not stacks.has(c):
			stacks[c] = {}
		var key := "%s/%d/%s/%s%s" % [u["kind"], int(u["hold"]), int(u["back"]) > 0, u["dark"], marks._told(u).get("at", "")]
		if not (stacks[c] as Dictionary).has(key):
			stacks[c][key] = []
		(stacks[c][key] as Array).append(u)
	var out := {}
	for c: int in stacks:
		var l: Array = (stacks[c] as Dictionary).values()
		l.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]["kind"] == "COMMANDER") < int(b[0]["kind"] == "COMMANDER"))  # it is drawn last
		var wide := l.any(func(q: Array) -> bool: return int(q[0]["hold"]) > 0)
		var step := marks.look.unit_px * RaidBoardMarks.STACK_STEP * marks.k() * (RaidBoardMarks.HELD_STEP if wide else 1.0)
		var rows := ceili(l.size() / float(RaidBoardMarks.ROW_OF))
		out[c] = []
		for i in l.size():
			var row := i / RaidBoardMarks.ROW_OF
			var here := mini(RaidBoardMarks.ROW_OF, l.size() - row * RaidBoardMarks.ROW_OF)
			out[c].append([l[i][0], (l[i] as Array).size(), Vector2((i % RaidBoardMarks.ROW_OF - (here - 1) * 0.5) * step, (row - (rows - 1) * 0.5) * step)])
	return out


## What of yours lies on the map (px).
func ours() -> Array[Rect2]:
	var out: Array[Rect2] = []
	var stage := _marks.stage
	var k := _marks.k()
	var frame := _marks.frame()
	for t: Dictionary in frame["traps"]:
		out.append(_square(stage.pixel(_marks.model.corners[int(t["corner"])]), _marks.look.trap_px * TILE * k))
	for e: float in frame["roadblocks"]:
		var bar := _marks.bar_at(int(e))
		var half := (bar[1].orthogonal().abs() * 0.5 + bar[1].abs() * RaidBoardWallMarks.DEEP) * _marks.look.barrier_px * k
		out.append(Rect2(bar[0] - half, half * 2.0))
	for z: Dictionary in frame["jams"]:
		for n: float in z["area"]:
			out.append(_square(stage.pixel(_marks.model.corners[int(n)]), stage.px(_marks.look.car_step * KNOT)))
	for box in stage.props.sign_boxes():
		var pts := PackedVector2Array()
		for p in box:
			pts.append(stage.camera.project(p))
		out.append(PencilShapes.bounds(pts))
	return out


static func _square(mid: Vector2, half: float) -> Rect2:
	return Rect2(mid - Vector2.ONE * half, Vector2.ONE * half * 2.0)


## Works out where the heaps go, once for each frame and size of the map; while the camera is down in the street it stays as it was.
func _settle() -> void:
	if _marks.frame().is_empty() or (_marks.stage.near() > 0.02 and not _known.is_empty()):
		return
	var now: Array = [_marks.frame(), roundf(_marks.stage.px(100.0)), _marks.stage.props.sign_names()]
	if not _known.is_empty() and is_same(_known[0], now[0]) and _known[1] == now[1] and _known[2] == now[2]:
		return
	_known = now
	goes = {}
	var units := (_marks.frame()["units"] as Array).filter(func(u: Dictionary) -> bool: return not u["out"] and int(u["corner"]) >= 0 and not _marks._told(u).has("at"))
	var heaps := laid(_marks, units)
	var order := heaps.keys()
	IdSort.sort_ids(order)
	var sizes := {}
	for c: int in order:
		sizes[c] = _boxes(heaps[c])
	var mine := ours()
	for c: int in order:
		var home := _marks.stage.pixel(_marks.model.corners[c])
		var best := _cover(sizes[c], home, mine)
		if best <= FREE * _marks.k():
			continue
		var others := _others(c, order, sizes)
		best += _cover(sizes[c], home, others)
		for q in _ways(c):
			var there := _marks.stage.pixel(_marks.model.corners[c] + q)
			var costs := _cover(sizes[c], there, mine) + _cover(sizes[c], there, others) + q.length() * FAR_COSTS * _marks.k()
			if costs < best - 0.01:
				best = costs
				goes[c] = q


## The other heaps, the sites and the signs of features, as they lie now (px).
func _others(c: int, order: Array, sizes: Dictionary) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for o: int in order:
		if o == c:
			continue
		var mid := _marks.stage.pixel(_marks.model.corners[o] + (goes.get(o, Vector2.ZERO) as Vector2))
		for b: Rect2 in sizes[o]:
			out.append(Rect2(b.position + mid, b.size))
	for q: Dictionary in _marks.model.data["sites"]:
		out.append(_square(_marks.stage.pixel(Vector2(q["x"], q["y"])), _marks.look.site_px * _marks.k()))
	return out


## The symbols of a heap from its middle (px), with what hangs under them and their number.
func _boxes(heap: Array) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var r := _marks.look.unit_px * _marks.k()
	for q: Array in heap:
		var box := _square(q[2], r * ROUND)
		if int(q[0]["hold"]) > 0:
			box.end.y = q[2].y + r * HANGS
		if int(q[1]) > 1:
			box = box.expand(q[2] + Vector2(r * 2.0, r * 1.7))
		out.append(box)
	return out


## How far (px) the symbols `boxes` of a heap at `mid` lie over `things`, all in all.
static func _cover(boxes: Array, mid: Vector2, things: Array[Rect2]) -> float:
	var out := 0.0
	for b: Rect2 in boxes:
		var box := Rect2(b.position + mid, b.size)
		for t in things:
			if box.intersects(t):
				var over := box.intersection(t).size
				out += minf(over.x, over.y)
	return out


## Where the heap of corner `n` may go: metres from it, along each of its streets.
func _ways(n: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	var m := _marks.model
	for e in (m.data["streets"] as Array).size():
		var s: Dictionary = m.data["streets"][e]
		if int(s["a"]) != n and int(s["b"]) != n:
			continue
		var line := m.course(e).duplicate()
		if int(s["b"]) == n:
			line.reverse()
		var far := STEP
		var most := PencilShapes.length_of(line) * MOST
		while far <= most:
			out.append(_marks.along(line, far) - m.corners[n])
			far += STEP
	return out
