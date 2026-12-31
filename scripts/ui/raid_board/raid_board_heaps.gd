class_name RaidBoardHeaps
extends RefCounted
## Units that stand on one corner of the raid's map are a heap of symbols. Where a heap would lie on another or on something of yours (a trap, a roadblock,
## the sign of a trap that was sprung, the cars of a JAM), the heap makes way: it goes along one of the streets of its corner as far as it must,
## and stays nearer to its own corner than to the next. What it would have covered never moves.

## Of a street a heap goes so much at most (share), in steps of so many metres.
const MOST := 0.45
const STEP := 6.0
## They look round so many times: one that went aside gives the next one room.
const ROUNDS := 2
## How large a symbol is to its neighbours, how far what hangs under a held one reaches, and what lies on a tile's rim (shares of their radius).
const ROUND := 1.3
const HANGS := 2.2
const TILE := 1.15
## Two kinds side by side are so far apart (in their radius), unless the next heap is nearer than this: then they are a fan too.
const SIDE_STEP := 2.3
const TIGHT := 5.2
## In a fan each lies before the one behind it, to its lower left: the lower right of every one is free for its number. The commander lies further
## before them. The more they are the smaller, between these two.
const FAN_STEP := Vector2(-1.25, 1.25)
const STAR_STEP := 1.4
const FAN_WIDE := 2.7
const FAN_SMALL := 0.8
const FAN_LEAST := 0.6
## Beads hang under held ones: they are so many times as far apart.
const HELD_STEP := 1.6
## The COMMANDER is so many times as large as the others.
const STAR_BIG := 1.33
## Where the number of a symbol sits (in its radius), and how large its disc is (in the size of the figure).
const COUNT_AT := Vector2(1.05, 0.95)
const COUNT_BIG := 0.68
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
var _slots: Dictionary = {}  # id -> where its symbol is from the middle of its heap (px), and how large (z)
var _had: Dictionary = {}  # the same in the frame before
var _t := INF
var _known: Array = []  # what `goes` was worked out for
var _marks: RaidBoardMarks


func _init(marks: RaidBoardMarks) -> void:
	_marks = marks


## Another frame is on the board; `jump`: at once.
func turn(jump: bool) -> void:
	_from = {} if jump else goes.duplicate()
	_had = {} if jump else _slots.duplicate()
	_t = INF if jump or Settings.reduce_motion else 0.0
	_known.clear()


func advance(delta: float) -> void:
	_t += delta
	_settle()
	lay((_marks.frame().get("units", []) as Array).filter(func(u: Dictionary) -> bool: return not u["out"] and int(u["corner"]) >= 0))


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


## The heap of each corner of `units`: [[unit, how many, where it is drawn from the heap's middle (px), how large, [those units]], ...], the last
## one on top. Equal ones are one symbol with a number. Two kinds stand side by side where there is room; more are a fan, a bit smaller, the
## COMMANDER before all of them. Of each at least two thirds are free, and its middle.
static func laid(marks: RaidBoardMarks, units: Array) -> Dictionary:
	var stacks := {}  # corner -> {look key: [units]}
	for u: Dictionary in units:
		var c := int(u["corner"])
		if not stacks.has(c):
			stacks[c] = {}
		var key := "%s/%d/%s/%s%s" % [u["kind"], int(u["hold"]), marks.turned_round(u), u["dark"], marks._told(u).get("at", "")]
		if not (stacks[c] as Dictionary).has(key):
			stacks[c][key] = []
		(stacks[c][key] as Array).append(u)
	var out := {}
	for c: int in stacks:
		var others: Array = []
		var stars: Array = []
		for q: Array in (stacks[c] as Dictionary).values():
			(stars if q[0]["kind"] == "COMMANDER" else others).append(q)
		var n := others.size() + stars.size()
		var held := (others + stars).any(func(q: Array) -> bool: return int(q[0]["hold"]) > 0)
		var r := marks.look.unit_px * marks.k()
		var fan := n > 2 or n == 2 and _next_to(marks, c, stacks) < TIGHT * r
		var small := 1.0 if n <= 2 else clampf(FAN_WIDE / n, FAN_LEAST, FAN_SMALL)
		var step := (FAN_STEP * Vector2(1.0, HELD_STEP if held else 1.0) if fan else Vector2(SIDE_STEP * (HELD_STEP if held else 1.0), 0.0)) * r * small
		var at := Vector2.ZERO
		var heap: Array = []
		for q: Array in others + stars:
			var star: bool = q[0]["kind"] == "COMMANDER"
			if not heap.is_empty():
				at += step * (STAR_STEP if star else 1.0)
			heap.append([q[0], q.size(), at, small * (STAR_BIG if star else 1.0), q])
		for q: Array in heap:
			q[2] -= at * 0.5
		out[c] = heap
	return out


## How far (px) the next corner with a heap is from corner `c`.
static func _next_to(marks: RaidBoardMarks, c: int, stacks: Dictionary) -> float:
	var out := INF
	for o: int in stacks:
		if o != c:
			out = minf(out, marks._at(o).distance_to(marks._at(c)))
	return out


## Lays out all `units` of the frame at hand, and knows from then on where each one's symbol is in its heap.
func lay(units: Array) -> Dictionary:
	var out := laid(_marks, units)
	_slots.clear()
	for c: int in out:
		for q: Array in out[c]:
			for u: Dictionary in q[4]:
				_slots[int(u["id"])] = Vector3(q[2].x, q[2].y, q[3])
	return out


## Where unit `id`, `share` of its way done, is drawn from its place on the street (px), and how large (z): it leaves its place in the heap it
## was in and comes to the one it has in the next.
func slot(id: int, share: float) -> Vector3:
	var to: Vector3 = _slots.get(id, Vector3(0, 0, 1))
	var from: Vector3 = _had.get(id, Vector3(0, 0, to.z))
	var place := from * (1.0 - smoothstep(0.0, 0.4, share)) + to * smoothstep(0.6, 1.0, share)
	return Vector3(place.x, place.y, lerpf(from.z, to.z, share))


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
	for turn in ROUNDS:
		for c: int in order:
			var others := _others(c, order, sizes)
			var home := _marks.stage.pixel(_marks.model.corners[c])
			var best := _cover(sizes[c], home, mine) + _cover(sizes[c], home, others)
			goes.erase(c)
			if best <= FREE * _marks.k():
				continue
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
		var big: float = r * q[3]
		var box := _square(q[2], big * ROUND)
		if int(q[0]["hold"]) > 0:
			box.end.y = q[2].y + big * HANGS
		if int(q[1]) > 1:
			box = box.expand(q[2] + COUNT_AT * big + Vector2.ONE * r * 0.6)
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
