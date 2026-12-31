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
## Kinds side by side are so far apart (in their radius), beads under them further; so much stays free between them and the next heap, and heaps
## higher or lower than this are not beside them.
const SIDE_STEP := 2.3
const HELD_STEP := 1.6
const SPACE := 0.4
const BESIDE := 2.8
## Without that room one kind keeps its size and the others are marks so large in a row under it, so far apart (in their own radius), the row so
## far below its middle, further under beads (in the radius of a symbol).
const MARK := 0.56
const MARK_STEP := 2.6
const MARK_AT := 2.25
const MARK_HELD_AT := 2.9
const MARK_BESIDE := 2.1
## An arrow this steep (share of straight down) lies where the row of marks would be.
const DOWN := 0.5
## A name stands so far under its site (in the radius of its sign).
const NAME_AT := 2.05
## The sides of a site its name may stand on, the first one first.
const NAME_WAYS: Array[Vector2] = [Vector2.DOWN, Vector2.RIGHT, Vector2.LEFT, Vector2.UP]
## A light of the crew takes so much (in the size of its picture) over its site.
const LAMP := Vector2(0.8, 1.75)
## The COMMANDER is so many times as large as the others.
const STAR_BIG := 1.33
## And takes so many times their width, its row of marks so many times as low.
const STAR_WIDE := 1.9
const STAR_AT := 1.2
## Where the number of a symbol sits (in its radius), and how large its disc is (in the size of the figure).
const COUNT_AT := Vector2(1.05, 0.95)
const COUNT_BIG := 0.68
## So little of a cover (px at 1080p) is none, and a metre further costs so much of one.
const FREE := 3.0
const FAR_COSTS := 0.02
## What is yours counts so many times as much as another heap.
const OURS := 1.4
## A heap gives way faster than this many seconds.
const TAKES := 0.18
## The knot of cars on the corner of a JAM (car steps from its middle).
const KNOT := 1.4

## Corner -> how far (metres) its heap has gone aside in the frame at hand.
var goes: Dictionary = {}
## Corners where even that is not enough for kinds side by side.
var tight: Dictionary = {}
## Name of a site they are after -> the side of its sign it is written on.
var names: Dictionary = {}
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
## one on top. Equal ones are one symbol with a number. Kinds stand side by side where there is room beside the next heaps. Where there is none
## the weightiest (the COMMANDER before all) keeps its size and its number, and the others are small marks in a row under it, without one.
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
	var r := marks.look.unit_px * marks.k()
	var wide := {}  # corner -> half of what its kinds take side by side (px)
	for c: int in stacks:
		wide[c] = _half(stacks[c]) * r
	var out := {}
	for c: int in stacks:
		var l: Array = (stacks[c] as Dictionary).values()
		l.sort_custom(func(a: Array, b: Array) -> bool: return _before(marks, a, b))
		var heap: Array = []
		if l.size() == 1 or (_room(marks, c, wide, r) and not marks.heaps.tight.has(c)):
			var x: float = -wide[c]
			for i in range(l.size() - 1, -1, -1):  # the weightiest is drawn last
				var half := _half_of(l[i]) * r
				heap.append([l[i][0], l[i].size(), Vector2(x + half, 0.0), STAR_BIG if l[i][0]["kind"] == "COMMANDER" else 1.0, l[i]])
				x += half * 2.0
		else:
			var y := (MARK_HELD_AT if int(l[0][0]["hold"]) > 0 else MARK_AT) * r * (STAR_AT if l[0][0]["kind"] == "COMMANDER" else 1.0)
			var row := Rect2(marks._at(c) + Vector2(-l.size() * 0.5 * MARK_STEP * MARK * r, y - MARK * r * ROUND), Vector2(l.size() * MARK_STEP * MARK, MARK * ROUND * 2.0) * r)
			var over := Rect2(row.position - Vector2(0, y * 2.0), row.size)
			var lamps := beacons(marks)
			var under_lit := lamps.any(func(q: Rect2) -> bool: return q.intersects(row))
			var over_lit := lamps.any(func(q: Rect2) -> bool: return q.intersects(over))
			var first_at := Vector2((1.0 - l.size() * 0.5) * MARK_STEP * MARK * r, y)
			if under_lit or _heads_down(marks, l[0][0]):  # never on a light of the crew, nor under its own arrow
				if not over_lit:
					first_at.y = -y  # over the heap then
				elif not under_lit:
					first_at = Vector2((MARK_BESIDE * (STAR_AT if l[0][0]["kind"] == "COMMANDER" else 1.0)) * r, 0.0)  # or beside it
			for i in range(1, l.size()):
				heap.append([l[i][0], l[i].size(), first_at + Vector2((i - 1) * MARK_STEP * MARK * r, 0.0), MARK, l[i]])
			heap.append([l[0][0], l[0].size(), Vector2.ZERO, STAR_BIG if l[0][0]["kind"] == "COMMANDER" else 1.0, l[0]])
		out[c] = heap
	return out


## Whether the arrow of unit `u` points down the picture, to where its marks would be.
static func _heads_down(marks: RaidBoardMarks, u: Dictionary) -> bool:
	if int(u["next"]) < 0:
		return false
	var way := marks.model.path([int(u["corner"]), int(u["next"])])
	var d := (marks.stage.pixel(way[1]) - marks.stage.pixel(way[0])).normalized() * (-1.0 if int(u["back"]) > 0 else 1.0)
	return d.y > DOWN


## Where the lights of the crew and their names stand at their sites on the map (px).
static func beacons(marks: RaidBoardMarks) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var sites: Array = marks.model.data["sites"]
	for i in sites.size():
		if RaidBoardModel.who_at(marks.frame(), i) != "":
			var foot := marks.stage.pixel(Vector2(sites[i]["x"], sites[i]["y"])) - Vector2(0, marks.look.site_px * 0.6 * marks.k())
			var scale := marks.look.beacon_px * marks.k()
			var lean := float(marks.lamp_leans.get(i, 0.0))
			var beside := 0.0
			if is_zero_approx(lean):
				out.append(Rect2(foot - Vector2(LAMP.x * 0.5, LAMP.y) * scale, LAMP * scale))
			else:  # it leans aside from the way of the raid: its sign, and its cone
				var tip := Vector2(0, -(LAMP.y - LAMP.x * 0.5) * scale).rotated(lean)
				beside = maxf(0.0, tip.x)
				out.append(_square(foot + tip, LAMP.x * 0.5 * scale))
				out.append(_square(foot + tip * 0.4, LAMP.x * 0.3 * scale))
			var wide := Palette.display().get_string_size(RaidBoardModel.who_at(marks.frame(), i), HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(UiTheme.font_px(UiTheme.LABEL) * marks.k()))
			var name_at := foot + Vector2(beside + (marks.look.site_px * 1.35 + 22.0) * marks.k(), -RaidBeaconLayer.FRAME_PX.y / 100.0 * scale * 0.45)
			out.append(Rect2(name_at - wide * 0.5, wide))
	return out


## Whether of two kinds on a corner `a` is the weightier: the COMMANDER, then who is nearest to the site, then by their girth, then the more of them, then who still comes at you.
static func _before(marks: RaidBoardMarks, a: Array, b: Array) -> bool:
	var of := func(q: Array) -> Array:
		return [int(q[0]["kind"] == "COMMANDER"), int(q.any(func(u: Dictionary) -> bool: return int(u["id"]) == marks.first)), float(marks.look.girth.get(StringName(q[0]["kind"]), 1.0)), q.size(), int(not marks.turned_round(q[0])), -int(q[0]["id"])]
	var x: Array = of.call(a)
	var y: Array = of.call(b)
	for i in x.size():
		if x[i] != y[i]:
			return x[i] > y[i]
	return false


## Half of the width one symbol takes beside others, and all kinds of a corner side by side (in the radius of a symbol).
static func _half_of(q: Array) -> float:
	return SIDE_STEP * 0.5 * (HELD_STEP if int(q[0]["hold"]) > 0 else 1.0) * (STAR_WIDE if q[0]["kind"] == "COMMANDER" else 1.0)


static func _half(kinds: Dictionary) -> float:
	var out := 0.0
	for q: Array in kinds.values():
		out += _half_of(q)
	return out


## Whether the kinds of corner `c` have room side by side: the next heaps left and right are far enough off, even when theirs stand like that too.
static func _room(marks: RaidBoardMarks, c: int, wide: Dictionary, r: float) -> bool:
	for o: int in wide:
		var off := (marks._at(o) - marks._at(c)).abs()
		if o != c and off.y < BESIDE * r and off.x < float(wide[c]) + float(wide[o]) + SPACE * r:
			return false
	return true


## Who is on corner `n`, all of them: kind -> how many, the weightiest first.
func who(n: int) -> Dictionary:
	var here: Array = (_marks.frame().get("units", []) as Array).filter(func(u: Dictionary) -> bool: return not u["out"] and int(u["corner"]) == n)
	var heap: Array = laid(_marks, here).get(n, [])
	heap.sort_custom(func(a: Array, b: Array) -> bool: return _before(_marks, a[4], b[4]))
	var out := {}
	for q: Array in heap:
		out[q[0]["kind"]] = int(out.get(q[0]["kind"], 0)) + int(q[1])
	return out


## Whether what is drawn `big` large is only a mark: no number, no beads, no arrow.
static func is_mark(big: float) -> bool:
	return big < 0.75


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
	out.append_array(beacons(_marks))
	for box in stage.props.sign_boxes():
		var pts := PackedVector2Array()
		for p in box:
			pts.append(stage.camera.project(p))
		out.append(PencilShapes.bounds(pts))
	return out


## What of yours lies on the map, and the names of the sites they are after (px).
func _ours_named() -> Array[Rect2]:
	var out := ours()
	for g: Dictionary in _marks.model.data["targets"]:
		out.append(name_box(_marks._at(int(g["corner"])), g["name"]))
	return out


static func _square(mid: Vector2, half: float) -> Rect2:
	return Rect2(mid - Vector2.ONE * half, Vector2.ONE * half * 2.0)


## Works out where the heaps go, once for each frame and size of the map; while the camera is down in the street it stays as it was.
func _settle() -> void:
	if _marks.frame().is_empty() or (_marks.stage.near() > 0.02 and not _known.is_empty()):
		return
	var now: Array = [_marks.frame(), roundf(_marks.stage.px(100.0)), _marks.stage.props.sign_names(), _marks.lamp_leans.duplicate()]
	if not _known.is_empty() and is_same(_known[0], now[0]) and _known[1] == now[1] and _known[2] == now[2] and _known[3] == now[3]:
		return
	_known = now
	goes = {}
	var units := (_marks.frame()["units"] as Array).filter(func(u: Dictionary) -> bool: return not u["out"] and int(u["corner"]) >= 0 and not _marks._told(u).has("at"))
	tight.clear()
	var heaps := laid(_marks, units)
	var order := heaps.keys()
	IdSort.sort_ids(order)
	var fixed := ours()
	fixed.append_array(_marks.keep_clear)
	for q: Dictionary in _marks.model.data["sites"]:
		fixed.append(_square(_marks.stage.pixel(Vector2(q["x"], q["y"])), _marks.look.site_px * _marks.k()))
	names.clear()
	_set_names(fixed)
	var mine := _ours_named()
	var left := _place(heaps, order, mine)
	for c: int in order:  # with its kinds side by side it still covers something: then as one symbol with marks
		if (heaps[c] as Array).size() > 1 and float(left[c]) > FREE * _marks.k():
			tight[c] = true
	if not tight.is_empty():
		heaps = laid(_marks, units)
		_place(heaps, order, mine)
	for c: int in order:  # where a heap still lies on a name, the name makes way
		var mid := _marks.stage.pixel(_marks.model.corners[c] + (goes.get(c, Vector2.ZERO) as Vector2))
		for box in _boxes(heaps[c]):
			fixed.append(Rect2(box.position + mid, box.size))
	_set_names(fixed)


## Puts every heap of `heaps` where it covers least of what is yours (`mine`) and of the others. Returns corner -> how much (px) it still covers.
func _place(heaps: Dictionary, order: Array, mine: Array[Rect2]) -> Dictionary:
	var sizes := {}
	var left := {}
	goes = {}
	for c: int in order:
		sizes[c] = _boxes(heaps[c])
	for turn in ROUNDS:
		for c: int in order:
			var others := _others(c, order, sizes)
			var home := _marks.stage.pixel(_marks.model.corners[c])
			var best := _cover(sizes[c], home, mine) * OURS + _cover(sizes[c], home, others)
			goes.erase(c)
			left[c] = best
			if best <= FREE * _marks.k():
				continue
			for q in _ways(c):
				var there := _marks.stage.pixel(_marks.model.corners[c] + q)
				var covers := _cover(sizes[c], there, mine) * OURS + _cover(sizes[c], there, others)
				var costs := covers + q.length() * FAR_COSTS * _marks.k()
				if costs < best - 0.01:
					best = costs
					left[c] = covers
					goes[c] = q
	return left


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


## Where the name of a site they are after is written on the map (px), its sign at `at`.
func name_box(at: Vector2, text: String) -> Rect2:
	return _name_on(at, text, names.get(text, Vector2.DOWN))


## The same on the side `way` of its sign.
func _name_on(at: Vector2, text: String, way: Vector2) -> Rect2:
	var r := _marks.look.site_px * _marks.k()
	var wide := Palette.display().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(UiTheme.font_px(UiTheme.LABEL) * _marks.k()))
	var mid := at + Vector2(way.x * (NAME_AT * r + wide.x * 0.5), way.y * NAME_AT * r)
	return Rect2(mid - wide * 0.5, wide)


## Every name goes to the side of its site where it lies on least of `things` (px): under it, unless another side is freer.
func _set_names(things: Array[Rect2]) -> void:
	var room := Rect2(Vector2.ZERO, _marks.size)
	for g: Dictionary in _marks.model.data["targets"]:
		var at := _marks._at(int(g["corner"]))
		var least := INF
		for way: Vector2 in NAME_WAYS:
			var box := _name_on(at, g["name"], way)
			var costs := _cover([box], Vector2.ZERO, things) + (0.0 if room.encloses(box) else box.size.x)
			if costs < least - FREE * _marks.k():
				least = costs
				names[g["name"]] = way


## The symbols of a heap from its middle (px), with what hangs under them and their number.
func _boxes(heap: Array) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var r := _marks.look.unit_px * _marks.k()
	for q: Array in heap:
		var big: float = r * q[3]
		var box := _square(q[2], big * ROUND)
		if int(q[0]["hold"]) > 0 and not is_mark(q[3]):
			box.end.y = q[2].y + big * HANGS
		if int(q[1]) > 1 and not is_mark(q[3]):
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
