class_name RaidBoardPlatePlace
extends RefCounted
## Looks for the place of the plate (name and hearts) by the large sign of the site the raid is about. The sign stands on its corner whatever comes; the plate
## goes round it: under it while nothing lies there, else to the nearest side where it covers no other sign, no roadblock, trap or way of theirs and no panel
## covers it. All it needs is read once; `look_on` then goes on for so many places, so that the search can take more than one picture.

## Under the sign, as near as it stands: [the way from the sign (radians), how far off (in its usual distance)].
const UNDER := Vector2(PI * 0.5, 1.0)
## It is tried in so many directions, and so far off.
const WAYS := 32
const FARS: Array[float] = [1.0, 1.25, 1.5]
## Halvings until its edge is as far from the sign as it should be.
const HALVES := 14
## What a px of the plate outside the picture, under a panel, on a sign, a trap or their way costs, or of a roadblock's place that is hidden, against a px of way
## from its place under the sign.
const CUT_COSTS := 40.0
const AWAY_COSTS := 1.0
## Hiding the place of a roadblock that does not lie yet costs so much a pixel.
const MAY_COST := 4.0
## The lines of the crosshair reach so far (in its ring).
const CROSS_LONG := 1.45
## A crossing of their announced way takes so much room (in the size of a symbol); a px of the plate on it costs so much.
const CROWD_ROOM := 1.6
const CROWD_COSTS := 6.0
## The red way is so wide with its edge (px, half).
const RED := 15.0
## The plate keeps so far (px) off the cards in the hand.
const HAND_OFF := 18.0
## So much better (px) another place has to be.
const BETTER := 0.5

## The best place as far as it has looked, as `UNDER`.
var found := UNDER
var done := false
var _tries: Array[Vector2] = []  # the nearest to its place under the sign first
var _next := 0
var _least := INF
var _at := Vector2.ZERO  # the sign (px)
var _size := Vector2.ZERO
var _off := 0.0  # so far from the sign's middle its edge is
var _room := Rect2()
var _panels: Array[Rect2] = []
var _taken: Array[Array] = []  # [room (px), what a px of the plate on it costs]
var _ways: Array[PackedVector2Array] = []
var _red := 0.0
var _bars: Array[Array] = []  # [what it costs to hide it, the places (px) a roadblock has in that street]
var _half := 0.0
var _gap := 0.0


## The plate `wide` (px), `turn` from the middle of its sign (`UNDER`), its edge `off` px from there when it stands as near as it does.
static func box(wide: Vector2, turn: Vector2, off: float) -> Rect2:
	var way := Vector2.from_angle(turn.x)
	var want := off * turn.y
	var near := 0.0
	var far := want + wide.length()
	for i in HALVES:
		var mid := (near + far) * 0.5
		if ((way * mid).abs() - wide * 0.5).max(Vector2.ZERO).length() < want:
			near = mid
		else:
			far = mid
	return Rect2(way * far - wide * 0.5, wide)


## By the sign of site `i`, its plate `wide` (px) and `off` px from it.
func _init(marks: RaidBoardMarks, i: int, wide: Vector2, off: float) -> void:
	var k := marks.k()
	_at = marks.site_pixel(i)
	_size = wide
	_off = off
	_half = marks.look.barrier_px * 0.5 * k
	_gap = RaidBoardBars.GAP * k
	_red = RED * k
	_room = Rect2(Vector2.ZERO, marks.size).grow(-marks.heaps.PLATE_EDGE * k)
	_panels = marks.keep_clear.duplicate()
	if marks.later.has_area():
		_panels.append(marks.later.grow(HAND_OFF * k))
	if marks.soon.has_area():
		_panels.append(marks.soon.grow(HAND_OFF * 0.5 * k))
	_read_things(marks, i)
	_read_bars(marks, marks.ring_r(i), _off * FARS[-1] + wide.length())
	if _costs(UNDER, INF, CUT_COSTS) <= 0.0:
		done = true  # nothing that lies there is in its way; what may come yet moves only one that has to go
		return
	_least = _costs(UNDER, INF)
	for far in FARS:
		for n in WAYS:
			_tries.append(Vector2(UNDER.x + TAU * n / WAYS, far))
	_tries.sort_custom(func(a: Vector2, b: Vector2) -> bool: return _away(a) < _away(b) if absf(_away(a) - _away(b)) > 0.01 else a.x < b.x)


## Tries `most` more places. Whether it is done.
func look_on(most: int) -> bool:
	for n in most:
		if done:
			return true
		if _next >= _tries.size() or _away(_tries[_next]) >= _least - BETTER:
			done = true
			return true
		var away := _away(_tries[_next])
		var costs := away + _costs(_tries[_next], _least - BETTER - away)
		if costs < _least - BETTER:
			_least = costs
			found = _tries[_next]
		_next += 1
	return done


## What it costs (px) that it does not stand under its sign.
func _away(turn: Vector2) -> float:
	return box(_size, turn, _off).get_center().distance_to(box(_size, UNDER, _off).get_center()) * AWAY_COSTS


## The other signs and whoever stands over them, the traps, the crossings of their announced way and the way itself: no plate on them.
func _read_things(marks: RaidBoardMarks, i: int) -> void:
	var k := marks.k()
	var f := marks.frame()
	var places := {}
	for p: Dictionary in marks.model.data["places"]:
		places[int(p["site"])] = true
	for j in (marks.model.data["sites"] as Array).size():
		if j == i or marks.aimed_at(j) < 0 and RaidBoardModel.who_at(f, j) == "" and not (f["phase"] == "crew" and places.has(j)):
			continue
		var at := marks.site_pixel(j)
		_taken.append([Rect2(at, Vector2.ZERO).grow(marks.ring_r(j) * (CROSS_LONG if marks.aimed_at(j) >= 0 else 1.0)), CUT_COSTS])
		if marks.aimed_at(j) < 0 and RaidBoardModel.who_at(f, j) != "":
			var tall := marks.look.beacon_px * k
			_taken.append([Rect2(marks.foot_of(j, at) - Vector2(RaidBoardHeaps.LAMP.x * 0.5, RaidBoardHeaps.LAMP.y) * tall, RaidBoardHeaps.LAMP * tall), CUT_COSTS])
	var home := int(marks.model.data["targets"][marks.aimed_at(i)]["corner"])
	for way: Array in f["routes"]:
		_ways.append(marks.route._pixels(way))
		for n: float in way.slice(1):
			if int(n) != home:
				_taken.append([Rect2(marks._at(int(n)), Vector2.ZERO).grow(marks.look.unit_px * CROWD_ROOM * k), CROWD_COSTS])
	for t: Dictionary in f["traps"]:
		_taken.append([Rect2(marks._at(int(t["corner"])), Vector2.ZERO).grow(marks.look.trap_px * k), CUT_COSTS])


## Every street nearer to the sign than `most` (px) a roadblock lies in, or may yet: its places there, past the
## sign's `ring` (px).
func _read_bars(marks: RaidBoardMarks, ring: float, most: float) -> void:
	var model := marks.model
	var streets: Array = model.data["streets"]
	for e in streets.size():
		if marks.stage.pixel(model.middle(e)[0]).distance_to(_at) >= most:
			continue
		var lies: bool = (marks.frame()["roadblocks"] as Array).has(float(e))
		if not lies and RaidBoardInUse.CLOSED.has(String(streets[e]["kind"])):
			continue
		var line := model.course(e)
		var places := PackedVector2Array()
		for i in range(1, line.size()):
			var parts := maxi(1, ceili(line[i - 1].distance_to(line[i]) / RaidBoardBars.STEP))
			for n in parts + 1:
				var p := line[i - 1].lerp(line[i], float(n) / parts)
				var px := marks.stage.pixel(p)
				if minf(p.distance_to(line[0]), p.distance_to(line[-1])) >= RaidBoardBars.STEP and px.distance_to(_at) >= ring * RaidBoardBars.AT_DOOR:
					places.append(px)
		if places.is_empty():
			var m := model.middle(e)
			var px := marks.stage.pixel(m[0])
			places.append(RaidBoardBars.at_door(px, (marks.stage.pixel(m[0] + m[1] * 10.0) - px).normalized(), _at, ring))
		_bars.append([CUT_COSTS if lies else MAY_COST, places])


## How badly (px, 0: it is free) the plate lies there: out of the picture or under a panel, the cards to burn that may come too; on another sign, a trap, their
## way; or on a street so that its roadblock has no place left: of those that cost `dear` at least. Past `most` it stops counting.
func _costs(turn: Vector2, most: float, dear: float = 0.0) -> float:
	var plate := box(_size, turn, _off)
	plate.position += _at
	var seen := plate.intersection(_room)
	var out := (plate.size.x - seen.size.x + plate.size.y - seen.size.y) * CUT_COSTS
	for p in _panels:
		out += _on(plate, p) * CUT_COSTS
	for q in _taken:
		if out > most:
			return out
		if float(q[1]) >= dear:
			out += _on(plate, q[0]) * float(q[1])
	var wide := plate.grow(_red)
	for way in _ways:
		for n in range(1, way.size()):
			out += RaidBoardPostPlace._runs_in(wide, way[n - 1], way[n]) * CUT_COSTS
	for q in _bars:
		if out > most:
			return out
		if float(q[0]) < dear:
			continue
		var free := -INF
		for p: Vector2 in q[1]:
			free = maxf(free, p.distance_to(p.clamp(plate.position, plate.end)) - _half)
			if free >= _gap:
				break
		out += maxf(_gap - free, 0.0) * float(q[0])
	return out


static func _on(a: Rect2, b: Rect2) -> float:
	var over := a.intersection(b).size
	return minf(over.x, over.y)
