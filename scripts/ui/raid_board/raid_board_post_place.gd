class_name RaidBoardPostPlace
extends RefCounted
## Where whoever holds the site they come for stands on the map: at the upper side of its large sign, where their light, their picture and their name cover
## nothing that counts: the ring of the sign, the red line, roadblocks, stickers, units. It is the nearest such place, and they keep it while it is free.

## So far from the sign's middle (in its ring), the nearest first, and so steep (degrees over the level), first to the right, then to the left.
const FAR: Array[float] = [1.65, 1.95, 2.3, 2.7]
const STEEP: Array[float] = [18.0, 40.0, 62.0, 2.0]
## Their light is so wide and so high, their picture over it too (in the size of it all).
const LIGHT := Vector2(0.45, 0.85)
const PICTURE := Vector2(0.85, 0.95)
## The red line is so wide with its edge (px, half).
const RED := 15.0
## The crosshair reaches so far (in the ring).
const CROSS := 1.35
## What a px costs that lies on something, in the picture's edge or a panel, and on the side their arrow comes from; one of a symbol of theirs, which walks on.
const COVER := 40.0
const SIDE := 8.0
const UNIT := 6.0
## A px of a street's place away costs 1; leaving the place they have so much (px).
const MOVING := 60.0

var _marks: RaidBoardMarks
var _red: Array[PackedVector2Array] = []
var _things: Array[Rect2] = []
var _units: Array[Rect2] = []


func _init(marks: RaidBoardMarks) -> void:
	_marks = marks


## How far (px) their foot stands off the middle `at` of the sign of site `i`; `had`: where it stood (INF: nowhere yet).
func find(i: int, at: Vector2, had: Vector2) -> Vector2:
	_read()
	var ring := _marks.ring_r(i)
	var comes := _marks.route.enters(_marks.aimed_at(i))
	var tries: Array[Vector2] = []
	if had != Vector2.INF:
		tries.append(had)
	for far in FAR:
		for steep in STEEP:
			for side: float in [1.0, -1.0]:
				tries.append(Vector2(cos(deg_to_rad(steep)) * side, -sin(deg_to_rad(steep))) * ring * far)
	var least := INF
	var out := tries[0]
	for n in tries.size():
		var by := tries[n]
		var costs := by.length() + (MOVING * _marks.k() if had != Vector2.INF and n > 0 else 0.0)
		if costs >= least:
			continue
		costs += _covers(i, at, by, ring, least - costs)
		if comes != Vector2.INF and (comes - at).x * by.x > 0.0 and absf((comes - at).x) > ring:
			costs += SIDE * ring
		if costs < least - 0.5:
			least = costs
			out = by
	return out


## What they take of the picture with their foot at `foot` (px), standing on `side` of site `i`: light, picture, name.
func boxes(i: int, foot: Vector2, side: float) -> Array[Rect2]:
	var tall := _marks.look.beacon_px * _marks.k()
	return [Rect2(foot - Vector2(LIGHT.x * 0.5, LIGHT.y) * tall, LIGHT * tall), Rect2(foot - Vector2(PICTURE.x * 0.5, LIGHT.y + PICTURE.y) * tall, PICTURE * tall), _marks._tag_box(i, foot, side, 0.0)]


func _read() -> void:
	var k := _marks.k()
	var f := _marks.frame()
	_red = _marks.route.ahead()
	_things.clear()
	_units.clear()
	for t: Dictionary in f["traps"]:
		_things.append(Rect2(_marks.fan.at(int(t["corner"])), Vector2.ZERO).grow(_marks.look.trap_px * RaidBoardHeaps.TILE * k))
	for e: float in f["roadblocks"]:
		_things.append(_marks.bar_box(int(e)))
	for t in (_marks.model.data["targets"] as Array).size():
		var called: String = _marks.model.data["targets"][t]["name"]
		if _marks.heaps.life_px(called) > 0.0:
			_things.append(_marks.heaps.name_box(_marks.target_pixel(t), called))
	for u: Dictionary in f["units"]:
		if not u["out"] and int(u["corner"]) >= 0:
			_units.append(Rect2(_marks._at(int(u["corner"])), Vector2.ZERO).grow(_marks.look.unit_px * k))


func _covers(i: int, at: Vector2, by: Vector2, ring: float, most: float) -> float:
	var k := _marks.k()
	var out := 0.0
	var room := _marks._post_room()
	for box in boxes(i, at + by, signf(by.x)):
		var seen := box.intersection(room)
		out += (box.size.x - seen.size.x + box.size.y - seen.size.y) * COVER
		for panel in _marks.keep_clear:
			out += _shared(box, panel) * COVER
		for thing in _things:
			out += _shared(box, thing) * COVER
		for unit in _units:
			out += _shared(box, unit) * UNIT
		out += maxf(0.0, ring * CROSS - at.distance_to(at.clamp(box.position, box.end))) * COVER
		if out > most:
			return out
		var wide := box.grow(RED * k)
		for line in _red:
			for n in range(1, line.size()):
				out += _runs_in(wide, line[n - 1], line[n]) * COVER
	return out


static func _shared(a: Rect2, b: Rect2) -> float:
	var over := a.intersection(b).size
	return minf(over.x, over.y)


## So much (px) of the line from `a` to `b` lies in `box`.
static func _runs_in(box: Rect2, a: Vector2, b: Vector2) -> float:
	if not box.intersects(Rect2(a, Vector2.ZERO).expand(b).grow(0.1)):
		return 0.0
	var from := 0.0
	var to := 1.0
	for axis in 2:
		var d := b[axis] - a[axis]
		if absf(d) < 0.001:
			if a[axis] < box.position[axis] or a[axis] > box.end[axis]:
				return 0.0
			continue
		var one := (box.position[axis] - a[axis]) / d
		var two := (box.end[axis] - a[axis]) / d
		from = maxf(from, minf(one, two))
		to = minf(to, maxf(one, two))
	return maxf(0.0, to - from) * a.distance_to(b)
