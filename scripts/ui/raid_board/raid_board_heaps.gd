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
## A street's bends are made up for in so many tries.
const BENDS := 3
## Of its room a symbol leaves so much free (in its radius); two that touch go apart by so much at most.
const SLACK := 0.2
const PARTS := 1.6
## How large a symbol is to its neighbours, how far what hangs under a held one reaches, and what lies on a tile's rim (shares of their radius).
const ROUND := 1.3
const HANGS := 2.2
const TILE := 1.15
## Kinds one behind another are so far apart (in their radius), beads under them further.
const SIDE_STEP := 2.5
const HELD_STEP := 1.4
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
const NAME_AT := 1.75
## And off the last of their way: so far back from the site (in the size of its sign).
const WAY_CLEAR := 7.0
## The hearts under it are so far apart (px).
const LIFE := 36.0
## The plate with the name and the hearts of the site they come for: it stands so far under the sign (in the site's size), has so much room round them (px), and
## stays so far from the picture's edge.
const PLATE_AT := 1.85
const PLATE_PAD := Vector2(10, 5)
const PLATE_EDGE := 6.0
## The number of a place, where they come for several: its size, and so far (px) before the name.
const NUMBER := UiTheme.DISPLAY
const NUMBER_TALL := 0.8  # the height of its figures, of that
const NUMBER_LIGHT := 0.3  # so much lighter than the pencil of their way: it stands on the night
const NUMBER_ENDS: Array[String] = ["ST", "ND", "RD"]
const NUMBER_GAP := 7.0
## A name under a panel cannot be read at all: that counts so many times.
const PANELS := 10.0
## The sides of a site its name may stand on, the first one first.
const NAME_WAYS: Array[Vector2] = [Vector2.DOWN, Vector2.RIGHT, Vector2.LEFT, Vector2.UP,
	Vector2(-0.85, 0.85), Vector2(0.85, 0.85), Vector2(-0.85, -0.85), Vector2(0.85, -0.85)]
## A light of the crew takes so much (in the size of its picture) over its site.
const LAMP := Vector2(0.8, 1.75)
## The COMMANDER is so many times as large as the others.
const STAR_BIG := 1.33
## A symbol that stands for more than one is so many times as large, where it has room.
const MORE_BIG := 1.22
## Where a second kind may stand beside the first, whole, when the street has no room: so far apart (in the radius of each), the first free one.
const BESIDE := 1.4
const BESIDE_WAYS: Array[Vector2] = [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP]
## And takes so many times their length of a street, its row of marks so many times as low.
const STAR_LONG := 1.45
const STAR_AT := 1.2
## Where the number of a symbol sits (in its radius), and how far its paper reaches round it (in the size of the figure).
const COUNT_AT := Vector2(1.3, -0.95)
const COUNT_BIG := Vector2(0.4, 0.52)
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
var _plate := Rect2()  # the plate from the middle of its sign, and for what that is
var _plate_for: Array = []
## Corners where even that is not enough for kinds side by side.
var tight: Dictionary = {}
## Corners where a symbol for more than one is no larger than the others: there is no room.
var plain: Dictionary = {}
## The corners where even that hides something of yours: the first of them is no larger than the others there.
var cramped: Dictionary[int, bool] = {}
## Name of a site they are after -> the side of its sign it is written on.
var names: Dictionary = {}
var _from: Dictionary = {}  # the same as the frame came
var _slots: Dictionary = {}  # id -> where its symbol is from the middle of its heap (px), and how large (z)
var _had: Dictionary = {}  # the same in the frame before
var _t := INF
var _known: Array = []  # what `goes` was worked out for
var _laid: Dictionary = {}  # as it was laid last: in which picture, with the camera where, for which frame
var _laid_in := -1
var _laid_with := -1
var _laid_for: Dictionary = {}
var _ways_of: Dictionary[int, PackedVector2Array] = {}  # what `_ways` says: a street does not move
var _ways_in: RaidBoardModel = null
var _marks: RaidBoardMarks


func _init(marks: RaidBoardMarks) -> void:
	_marks = marks


## Another frame is on the board; `jump`: at once.
func turn(jump: bool) -> void:
	_from = {} if jump else goes.duplicate()
	_had = {} if jump else _slots.duplicate()
	_t = INF if jump or Settings.reduce_motion else 0.0
	_known.clear()


## `rests`: nothing has moved on the map since the picture before.
func advance(delta: float, rests: bool = false) -> void:
	_t += delta
	if rests and _t > TAKES + delta and _laid_with == _marks.stage.camera.version:
		return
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
## one on top. Equal ones are one symbol with a number. The kinds stand one behind another along the street they came by, the weightiest (the COMMANDER
## before all) on the corner, where that has room beside the next heaps. Where it has none the weightiest keeps its size and its number, and the others
## are small marks in a row under it, without one.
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
	var kinds := {}  # corner -> its kinds, the weightiest first
	var out := {}
	var boxes := {}
	for c: int in stacks:
		var l: Array = (stacks[c] as Dictionary).values()
		l.sort_custom(func(a: Array, b: Array) -> bool: return _before(marks, a, b))
		kinds[c] = l
		out[c] = _file(marks, c, l, r)
		boxes[c] = marks.heaps._boxes(out[c]).map(func(q: Rect2) -> Rect2: return Rect2(q.position + marks._at(c), q.size))
	for c: int in stacks:
		if (kinds[c] as Array).size() > 1 and (marks.heaps.tight.has(c) or not _room(c, boxes)):
			var beside := _beside(marks, c, kinds[c], r, boxes)
			out[c] = beside if not beside.is_empty() else _pile(marks, c, kinds[c], r)
			boxes[c] = marks.heaps._boxes(out[c]).map(func(q: Rect2) -> Rect2: return Rect2(q.position + marks._at(c), q.size))
	return out


## How much more than an ordinary symbol the kind `q` of corner `c` takes of its street.
static func _long(marks: RaidBoardMarks, c: int, q: Array) -> float:
	return maxf(1.0, _big(marks, c, q) * marks._size_of(q[0]) / (STAR_BIG if q[0]["kind"] == "COMMANDER" else 1.0))


static func _big(marks: RaidBoardMarks, c: int, q: Array) -> float:
	return (STAR_BIG if q[0]["kind"] == "COMMANDER" else 1.0) * (MORE_BIG if q.size() > 1 and not marks.heaps.plain.has(c) else 1.0)


## The kinds `l` of corner `c` one behind another along the street the first of them came by.
static func _file(marks: RaidBoardMarks, c: int, l: Array, r: float) -> Array:
	var line := PackedVector2Array()
	if l.size() > 1:
		for p in _back(marks, c, l[0][0]):
			line.append(marks.stage.pixel(p) - marks._at(c))
	var out: Array = []
	var far := 0.0
	for i in l.size():
		if i > 0:
			var need := (_half_of(l[i - 1]) * _long(marks, c, l[i - 1]) + _half_of(l[i]) * _long(marks, c, l[i])) * r
			var last: Vector2 = out[0][2]
			far += need
			for bend in BENDS:  # round a corner of the street they are nearer to each other than along it
				far += maxf(0.0, need - _on(line, far).distance_to(last))
		out.push_front([l[i][0], l[i].size(), Vector2.ZERO if i == 0 else _on(line, far), _big(marks, c, l[i]), l[i]])
	return out


## The point `far` (px) along `line`, and on in its last direction past its end.
static func _on(line: PackedVector2Array, far: float) -> Vector2:
	var long := PencilShapes.length_of(line)
	var end := line[line.size() - 1]
	return RaidBoardMarks.along(line, far) if far <= long else end + (end - line[line.size() - 2]).normalized() * (far - long)


## The street behind unit `u` on corner `c`, from there: the one it came by, else the one that leads furthest away from where it goes.
static func _back(marks: RaidBoardMarks, c: int, u: Dictionary) -> PackedVector2Array:
	var m := marks.model
	var at := m.corners[c]
	var ahead := at.direction_to(m.corners[int(u["next"])]) if int(u["next"]) >= 0 else Vector2.RIGHT
	var best := PackedVector2Array([at, at - ahead * 100.0])
	var least := INF
	for e in (m.data["streets"] as Array).size():
		var s: Dictionary = m.data["streets"][e]
		if int(s["a"]) != c and int(s["b"]) != c:
			continue
		var to := int(s["b"]) if int(s["a"]) == c else int(s["a"])
		var with := -2.0 if to == int(u["came"]) else at.direction_to(m.corners[to]).dot(ahead)
		if with < least and to != int(u["next"]):
			least = with
			best = m.course(e).duplicate()
			if int(s["b"]) == c:
				best.reverse()
	return best


## Two kinds `l` of corner `c` side by side, the second one as large as ever, at the first place that is free of the other heaps (`boxes`: corner -> where they
## are, px), of what is yours and of the first one's way on. Empty: there is none, or there are more of them.
static func _beside(marks: RaidBoardMarks, c: int, l: Array, r: float, boxes: Dictionary) -> Array:
	if l.size() != 2:
		return []
	var ahead := Vector2.ZERO
	if int(l[0][0]["next"]) >= 0:
		ahead = marks._at(c).direction_to(marks._at(int(l[0][0]["next"]))) * (-1.0 if int(l[0][0]["back"]) > 0 else 1.0)
	var taken := marks.heaps.ours()
	for t in (marks.model.data["targets"] as Array).size():
		taken.append(marks.heaps.name_box(marks.target_pixel(t), marks.model.data["targets"][t]["name"]))
	for i in (marks.model.data["sites"] as Array).size():
		taken.append(_square(marks.site_pixel(i), marks.ring_r(i)))
	for o: int in boxes:
		if o != c:
			taken.append_array(boxes[o])
	for way in BESIDE_WAYS:
		if way.dot(ahead) > DOWN:
			continue
		var first := _big(marks, c, l[0]) * marks._size_of(l[0][0]) * (HELD_STEP if way == Vector2.DOWN and int(l[0][0]["hold"]) > 0 else 1.0)
		var far := BESIDE * r * (first + _big(marks, c, l[1]) * marks._size_of(l[1][0]))
		var second := [l[1][0], l[1].size(), way * far, _big(marks, c, l[1]), l[1]]
		var free := func(b: Rect2) -> bool:
			var box := Rect2(b.position + marks._at(c), b.size)
			return Rect2(Vector2.ZERO, marks.size).encloses(box) and not taken.any(func(q: Rect2) -> bool: return q.intersects(box))
		if marks.heaps._boxes([second]).all(free):
			return [second, [l[0][0], l[0].size(), Vector2.ZERO, _big(marks, c, l[0]), l[0]]]
	return []


## The kinds `l` of corner `c` where they have no room: the first as large as ever, the others small.
static func _pile(marks: RaidBoardMarks, c: int, l: Array, r: float) -> Array:
	var heap: Array = []
	var star: float = STAR_AT if l[0][0]["kind"] == "COMMANDER" else 1.0
	var y := (MARK_HELD_AT if int(l[0][0]["hold"]) > 0 else MARK_AT) * r * star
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
			first_at = Vector2(MARK_BESIDE * star * r, 0.0)  # or beside it
	for i in range(1, l.size()):
		heap.append([l[i][0], l[i].size(), first_at + Vector2((i - 1) * MARK_STEP * MARK * r, 0.0), MARK, l[i]])
	heap.append([l[0][0], l[0].size(), Vector2.ZERO, _big(marks, c, l[0]), l[0]])
	return heap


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
			var foot := marks.foot_of(i, marks.site_pixel(i))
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
			var name_at := marks.tag_of(i, foot, beside)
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


## Half of the way one symbol takes along a street (in the radius of a symbol).
static func _half_of(q: Array) -> float:
	return SIDE_STEP * 0.5 * (HELD_STEP if int(q[0]["hold"]) > 0 else 1.0) * (STAR_LONG if q[0]["kind"] == "COMMANDER" else 1.0)


## Whether the symbols of corner `c` lie on none of another corner (`boxes`: corner -> where they are, px).
static func _room(c: int, boxes: Dictionary) -> bool:
	for o: int in boxes:
		if o != c and (boxes[c] as Array).any(func(a: Rect2) -> bool: return (boxes[o] as Array).any(func(b: Rect2) -> bool: return a.intersects(b))):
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
	_laid = out
	_laid_in = Engine.get_process_frames()
	_laid_with = _marks.stage.camera.version
	_laid_for = _marks.frame()
	_slots.clear()
	for c: int in out:
		for q: Array in out[c]:
			for u: Dictionary in q[4]:
				_slots[int(u["id"])] = Vector3(q[2].x, q[2].y, q[3])
	return out


## The same for the picture at hand, laid once.
func lay_once(units: Array) -> Dictionary:
	return _laid if _laid_in == Engine.get_process_frames() and _laid_with == _marks.stage.camera.version and is_same(_laid_for, _marks.frame()) else lay(units)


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
		out.append(_square(_marks.fan.at(int(t["corner"])), _marks.look.trap_px * TILE * k))
	for e: float in frame["roadblocks"]:
		out.append(_marks.bar_box(int(e)))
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
	for t in (_marks.model.data["targets"] as Array).size():
		out.append(name_box(_marks.target_pixel(t), _marks.model.data["targets"][t]["name"]))
	return out


static func _square(mid: Vector2, half: float) -> Rect2:
	return Rect2(mid - Vector2.ONE * half, Vector2.ONE * half * 2.0)


## Works out where the heaps go, once for each frame and size of the map; while the camera is down in the street it stays as it was.
func _settle() -> void:
	if _marks.frame().is_empty() or (_marks.stage.near() > 0.02 and not _known.is_empty()):
		return
	var now: Array = [_marks.frame(), roundf(_marks.stage.px(100.0)), _marks.stage.props.sign_names(), _marks.lamp_leans.duplicate(), _marks.keep_clear.duplicate()]
	if not _known.is_empty() and is_same(_known[0], now[0]) and _known[1] == now[1] and _known[2] == now[2] and _known[3] == now[3] and _known[4] == now[4]:
		return
	_known = now
	goes = {}
	var units := (_marks.frame()["units"] as Array).filter(func(u: Dictionary) -> bool: return not u["out"] and int(u["corner"]) >= 0 and not _marks._told(u).has("at"))
	tight.clear()
	plain.clear()
	cramped.clear()
	var heaps := laid(_marks, units)
	var order := heaps.keys()
	IdSort.sort_ids(order)
	var fixed := ours()
	fixed.append_array(_marks.keep_clear)
	for i in (_marks.model.data["sites"] as Array).size():
		var q: Dictionary = _marks.model.data["sites"][i]
		fixed.append(_square(_marks.site_pixel(i), _marks.ring_r(i)))
	fixed.append_array(_marks.route.ends(_marks.look.site_px * WAY_CLEAR * _marks.k(), _marks.look.site_px * 0.4 * _marks.k()))
	names.clear()
	_set_names(fixed)
	var mine := _ours_named()
	var left := _place(heaps, order, mine)
	for c: int in order:  # with its kinds side by side it still covers something: then as one symbol with marks
		if (heaps[c] as Array).size() > 1 and float(left[c]) > FREE * _marks.k():
			tight[c] = true
		if float(left[c]) > FREE * _marks.k():
			plain[c] = true
			if _cover(_boxes(heaps[c]), _lies(c), mine) > FREE * _marks.k():
				cramped[c] = true
	if not tight.is_empty() or not plain.is_empty():
		heaps = laid(_marks, units)
		_place(heaps, order, mine)
	_part(heaps, order, mine)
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
	var k := _marks.k()
	var free := FREE * k
	var sites: Array[Rect2] = []  # with the signs of features, as they lie now (px)
	for i in (_marks.model.data["sites"] as Array).size():
		sites.append(_square(_marks.site_pixel(i), _marks.ring_r(i)))
	for c: int in order:
		sizes[c] = _boxes(heaps[c])
	for turn in ROUNDS:
		for c: int in order:
			var others := _others(c, order, sizes) + sites
			var home := _marks.stage.pixel(_marks.model.corners[c])
			var best := _cover(sizes[c], home, mine) * OURS + _cover(sizes[c], home, others)
			goes.erase(c)
			left[c] = best
			if best <= free:
				continue
			for q in _ways(c):
				var there := _marks.stage.pixel(_marks.model.corners[c] + q)
				var covers := _cover(sizes[c], there, mine) * OURS + _cover(sizes[c], there, others)
				var costs := covers + q.length() * FAR_COSTS * k
				if costs < best - 0.01:
					best = costs
					left[c] = covers
					goes[c] = q
	return left


## Two heaps that still touch go apart, the lighter one, a little and in any direction: no symbol lies on another.
func _part(heaps: Dictionary, order: Array, mine: Array[Rect2]) -> void:
	var r := _marks.look.unit_px * _marks.k()
	var one := _marks.stage.pixel(Vector2.ONE * 100.0) - _marks.stage.pixel(Vector2.ZERO)  # px of 100 metres
	var sizes := {}
	var by := {}
	for c: int in order:
		sizes[c] = _boxes(heaps[c]).map(func(b: Rect2) -> Rect2: return b.grow(-minf(r * SLACK, minf(b.size.x, b.size.y) * 0.25)))
		by[c] = Vector2.ZERO
	for turn in ROUNDS * 2:
		for i in order.size():
			for j in range(i + 1, order.size()):
				var a: int = order[i]
				var b: int = order[j]
				var goer := b if _before(_marks, heaps[a][-1][4], heaps[b][-1][4]) else a
				var stays := a if goer == b else b
				var ways := _apart(sizes[goer], _lies(goer) + (by[goer] as Vector2), sizes[stays], _lies(stays) + (by[stays] as Vector2))
				if ways.is_empty():
					continue
				var tries := [[goer, ways[0]], [goer, ways[1]], [stays, -ways[0]], [stays, -ways[1]]]
				var least := INF
				var best := []
				for q: Array in tries:  # the first way that lays nothing on what is yours
					var there := ((by[q[0]] as Vector2) + (q[1] as Vector2)).limit_length(r * PARTS)
					var costs := _cover(sizes[q[0]], _lies(q[0]) + there, mine)
					if costs < least - 0.5:
						least = costs
						best = [q[0], there]
				by[best[0]] = best[1]
	for c: int in order:
		if by[c] != Vector2.ZERO:
			goes[c] = (goes.get(c, Vector2.ZERO) as Vector2) + (by[c] as Vector2) / one * 100.0


## The two ways (px: across and up or down, the shorter one first) that bring the symbols `a`, their middle at `at`, off the symbols `b` at `other`; none: they do not touch.
static func _apart(a: Array, at: Vector2, b: Array, other: Vector2) -> Array[Vector2]:
	var far := Vector2.ZERO
	var way := Vector2.ZERO
	for p: Rect2 in a:
		for q: Rect2 in b:
			var over := Rect2(p.position + at, p.size).intersection(Rect2(q.position + other, q.size)).size
			if over.x > 0.0 and over.y > 0.0 and over.length() > far.length():
				far = over
				way = (p.get_center() + at) - (q.get_center() + other)
	if far == Vector2.ZERO:
		return []
	var out: Array[Vector2] = [Vector2(far.x * (1.0 if way.x >= 0.0 else -1.0), 0.0), Vector2(0.0, far.y * (1.0 if way.y >= 0.0 else -1.0))]
	if far.y < far.x:
		out.reverse()
	return out


## Where the heap of corner `n` will stand (px), wherever it is on its way there.
func _lies(n: int) -> Vector2:
	return _marks.stage.pixel(_marks.model.corners[n] + (goes.get(n, Vector2.ZERO) as Vector2))


## The other heaps, as they lie now (px).
func _others(c: int, order: Array, sizes: Dictionary) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for o: int in order:
		if o == c:
			continue
		var mid := _marks.stage.pixel(_marks.model.corners[o] + (goes.get(o, Vector2.ZERO) as Vector2))
		for b: Rect2 in sizes[o]:
			out.append(Rect2(b.position + mid, b.size))
	return out


## Where the name of a site they are after is written on the map (px), its sign at `at`: the plate of the one the raid is about where it has room (RaidBoardPlatePlace).
func name_box(at: Vector2, text: String) -> Rect2:
	return _plate_on(at, text) if life_px(text) > 0.0 else _name_on(at, text, names.get(text, Vector2.DOWN))


## How high the row of hearts under the name of site `text` is (px), as far apart as they stand: only the one the raid is about has it.
func life_px(text: String) -> float:
	return LIFE * _marks.k() if _marks.model.data["targets"].back()["name"] == text and not _marks._over_now else 0.0


## Which of several places they come for site `text` is (1: the first), 0: it is the only one, or none.
func number_of(text: String) -> int:
	var targets: Array = _marks.model.data["targets"]
	if targets.size() < 2 or _marks._over_now:
		return 0
	for t in targets.size():
		if targets[t]["name"] == text:
			return t + 1
	return 0


## How much room (px) that number takes before the name.
func number_px(text: String) -> float:
	var n := number_of(text)
	return 0.0 if n == 0 else (PencilSet.word_size(number_word(n), NUMBER).x + NUMBER_GAP) * _marks.k()


## How that number is written: 1ST, 2ND, 3RD. A bare one is the group that comes in there.
static func number_word(n: int) -> String:
	return str(n) + (NUMBER_ENDS[n - 1] if n <= NUMBER_ENDS.size() else "TH")


## How large the name of site `text` is with its number (px).
func _name_size(text: String) -> Vector2:
	var out := Palette.display().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(UiTheme.font_px(UiTheme.LABEL) * _marks.k()))
	if number_of(text) > 0:
		out = Vector2(out.x + number_px(text), maxf(out.y, UiTheme.font_px(NUMBER) * NUMBER_TALL * _marks.k()))
	return out


## The same on the side `way` of its sign.
func _name_on(at: Vector2, text: String, way: Vector2) -> Rect2:
	var r := _marks.look.site_px * _marks.k() * _marks.look.site_big
	var wide := _name_size(text)
	var mid := at + Vector2(way.x * (NAME_AT * r + wide.x * 0.5), way.y * NAME_AT * r)
	return Rect2(mid - wide * 0.5, wide)


## The plate of site `text` by its sign at `at` (px).
func _plate_on(at: Vector2, text: String) -> Rect2:
	var k := _marks.k()
	var wide := _name_size(text)
	var room := Vector2(maxf(wide.x, life_px(text) * RaidBoardMarks.HEARTS), wide.y + life_px(text)) + PLATE_PAD * 2.0 * k
	var off := PLATE_AT * _marks.look.site_px * _marks.look.site_big * k
	var turn := _marks.plate_turn(room, off)
	if _plate_for != [room, turn, off]:
		_plate_for = [room, turn, off]
		_plate = RaidBoardPlatePlace.box(room, turn, off)
	return Rect2(at + _plate.position, room)


## Every other name goes to the side of its site where it lies on least of `things` (px): under it, unless another side is freer.
func _set_names(things: Array[Rect2]) -> void:
	var room := Rect2(Vector2.ZERO, _marks.size)
	things = things.duplicate()
	for t in (_marks.model.data["targets"] as Array).size():  # the plate has its place before them
		if life_px(_marks.model.data["targets"][t]["name"]) > 0.0:
			things.append(_plate_on(_marks.target_pixel(t), _marks.model.data["targets"][t]["name"]))
	for t in (_marks.model.data["targets"] as Array).size():
		var g: Dictionary = _marks.model.data["targets"][t]
		if life_px(g["name"]) > 0.0:
			continue
		var at := _marks.target_pixel(t)
		var least := INF
		for way: Vector2 in NAME_WAYS:
			var box := _name_on(at, g["name"], way)
			var costs := _cover([box], Vector2.ZERO, things) + (0.0 if room.encloses(box) else box.size.x) + _cover([box], Vector2.ZERO, _marks.keep_clear) * PANELS
			if costs < least - FREE * _marks.k():
				least = costs
				names[g["name"]] = way


## The symbols of a heap from its middle (px), with what hangs under them and their number.
func _boxes(heap: Array) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var r := _marks.look.unit_px * _marks.k()
	for q: Array in heap:
		var big: float = r * q[3] * _marks._size_of(q[0])
		var box := _square(q[2], big * ROUND)
		if int(q[0]["hold"]) > 0 and not is_mark(q[3]):
			box.end.y = q[2].y + big * HANGS
		out.append(box)
		if int(q[1]) > 1 and not is_mark(q[3]):  # its number has a box of its own: between the two there is room
			out.append(_square(q[2] + COUNT_AT * big, r * 0.6))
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
	var m := _marks.model
	if not is_same(_ways_in, m):
		_ways_in = m
		_ways_of.clear()
	if not _ways_of.has(n):
		_ways_of[n] = _ways_from(m, n)
	return _ways_of[n]


func _ways_from(m: RaidBoardModel, n: int) -> PackedVector2Array:
	var out := PackedVector2Array()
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
