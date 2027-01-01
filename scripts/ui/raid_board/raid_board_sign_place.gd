class_name RaidBoardSignPlace
extends RefCounted
## Looks for the place of the large sign of a site on the map: how far it stands off its corner so that its plate, whoever holds the site and the roadblocks
## round it have room. It tries the nearest places first and is done when no farther one can be better. All it needs is read once; `look_on` then goes on for
## so many places, so that the search can take more than one picture.

## A sign off its corner is tried in so many steps to each side.
const STEPS := 12
## At most so far (in its width with the ring).
const MOST := 1.5
## The lines of the crosshair reach so far (in its ring), with half a roadblock's depth.
const CROSS_LONG := 1.45
## What a px of plate or person outside the picture, under a panel or on a trap costs, or of a roadblock's place that is hidden, against a px of way.
const CUT_COSTS := 40.0
## Hiding the place of a roadblock that does not lie yet costs so much a pixel.
const MAY_COST := 4.0
## A crossing of their announced way takes so much room (in the size of a symbol); a px of the plate on it costs so much.
const CROWD_ROOM := 1.6
const CROWD_COSTS := 6.0
## The plate keeps so far (px) off the cards in the hand.
const HAND_OFF := 18.0
## So much better (px) another place has to be.
const BETTER := 0.5

static var _offs: PackedVector2Array = []  # the steps, the nearest first

## How far (px) the sign goes off its corner, as far as it has looked.
var found := Vector2.ZERO
var done := false
var _next := 0
var _least := INF
var _step := 0.0
var _at := Vector2.ZERO  # the corner (px)
var _plate := Rect2()  # from the sign
var _has_plate := false
var _posts: Array[Rect2] = []  # where whoever holds it may stand, from the sign
var _room := Rect2()
var _post_room := Rect2()
var _panels: Array[Rect2] = []
var _taken: Array[Array] = []  # [room (px), what a px of the plate on it costs]
var _bars: Array[Array] = []  # [what it costs to hide it, the places (px) a roadblock has in that street]
var _reach := 0.0
var _half := 0.0
var _gap := 0.0


func _init(marks: RaidBoardMarks, i: int) -> void:
	var q: Dictionary = marks.model.data["sites"][i]
	var k := marks.k()
	_at = marks.stage.pixel(Vector2(q["x"], q["y"]))
	_step = marks.ring_r(i) * 2.0 * MOST / STEPS
	_reach = marks.ring_r(i) * CROSS_LONG
	_half = marks.look.barrier_px * 0.5 * k
	_gap = RaidBoardBars.GAP * k
	_has_plate = marks.heaps.life_px(q["name"]) > 0.0
	if _has_plate:
		_plate = marks.heaps.name_box(Vector2.ZERO, q["name"])
	_posts = [marks._post_box(i, Vector2.ZERO, 1.0), marks._post_box(i, Vector2.ZERO, -1.0)]
	_room = Rect2(Vector2.ZERO, marks.size).grow(-marks.heaps.PLATE_EDGE * k)
	_post_room = marks._post_room()
	_panels = marks.keep_clear.duplicate()
	if marks.later.has_area():
		_panels.append(marks.later.grow(HAND_OFF * k))
	if _has_plate:
		_read_ways(marks, i)
	_read_bars(marks, marks.ring_r(i) * (1.0 + MOST * 2.0))
	if _costs(Vector2.ZERO, INF, CUT_COSTS) <= 0.0:
		done = true  # nothing that lies there is in its way; what may come yet moves only one that has to go
		return
	_least = _costs(Vector2.ZERO, INF)
	if _offs.is_empty():
		_offs = _near_first()


## Tries `most` more places. Whether it is done.
func look_on(most: int) -> bool:
	for n in most:
		if done:
			return true
		if _next >= _offs.size() or _offs[_next].length() * _step >= _least - BETTER:
			done = true
			return true
		var by := _offs[_next] * _step
		var costs := by.length() + _costs(by, _least - BETTER - by.length())
		if costs < _least - BETTER:
			_least = costs
			found = by
		_next += 1
	return done


static func _near_first() -> PackedVector2Array:
	var by_far := {}
	for y in range(-STEPS, STEPS + 1):
		for x in range(-STEPS, STEPS + 1):
			var far := x * x + y * y
			if not by_far.has(far):
				by_far[far] = PackedVector2Array()
			by_far[far].append(Vector2(x, y))
	var out := PackedVector2Array()
	for far in range(1, STEPS * STEPS * 2 + 1):
		if by_far.has(far):
			out.append_array(by_far[far])
	return out


## The crossings of their announced way and the traps: no plate on them.
func _read_ways(marks: RaidBoardMarks, i: int) -> void:
	var k := marks.k()
	var home := int(marks.model.data["targets"][marks.aimed_at(i)]["corner"])
	for way: Array in marks.frame()["routes"]:
		for n: float in way.slice(1):
			if int(n) != home:
				_taken.append([Rect2(marks._at(int(n)), Vector2.ZERO).grow(marks.look.unit_px * CROWD_ROOM * k), CROWD_COSTS])
	for t: Dictionary in marks.frame()["traps"]:
		_taken.append([Rect2(marks._at(int(t["corner"])), Vector2.ZERO).grow(marks.look.trap_px * k), CUT_COSTS])


## Every street nearer to the corner than `most` (px) a roadblock lies in, or may yet.
func _read_bars(marks: RaidBoardMarks, most: float) -> void:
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
		var near := true
		for i in range(1, line.size()):
			var parts := maxi(1, ceili(line[i - 1].distance_to(line[i]) / RaidBoardBars.STEP))
			for n in parts + 1:
				var p := line[i - 1].lerp(line[i], float(n) / parts)
				if minf(p.distance_to(line[0]), p.distance_to(line[-1])) >= RaidBoardBars.STEP:
					places.append(marks.stage.pixel(p))
					near = near and places[-1].distance_to(_at) < most
		if near and not places.is_empty():
			_bars.append([CUT_COSTS if lies else MAY_COST, places])


## How badly (px, 0: it is free) the sign lies `by` off its corner: plate or keeper out of the picture or under a panel, the cards to burn that may come too;
## plate on a trap or a crossing of their way; or a street hidden so far that its roadblock has no place left: of those that cost `dear` at least. Past `most` it stops counting.
func _costs(by: Vector2, most: float, dear: float = 0.0) -> float:
	var at := _at + by
	var plate := Rect2(_plate.position + at, _plate.size)
	var out := 0.0
	if _has_plate:
		out += _hidden(plate, _room)
		for q in _taken:
			var on := plate.intersection(q[0] as Rect2).size
			out += minf(on.x, on.y) * float(q[1])
	if out > most:
		return out
	out += minf(_hidden(Rect2(_posts[0].position + at, _posts[0].size), _post_room), _hidden(Rect2(_posts[1].position + at, _posts[1].size), _post_room))
	for q in _bars:
		if out > most:
			return out
		if float(q[0]) < dear:
			continue
		var free := -INF
		for p: Vector2 in q[1]:
			free = maxf(free, minf(p.distance_to(at) - _reach, p.distance_to(p.clamp(plate.position, plate.end)) - _half))
			if free >= _gap:
				break
		out += maxf(_gap - free, 0.0) * float(q[0])
	return out


func _hidden(box: Rect2, room: Rect2) -> float:
	var seen := box.intersection(room)
	var out := box.size.x - seen.size.x + box.size.y - seen.size.y
	for p in _panels:
		var over := box.intersection(p).size
		out += minf(over.x, over.y)
	return out * CUT_COSTS
