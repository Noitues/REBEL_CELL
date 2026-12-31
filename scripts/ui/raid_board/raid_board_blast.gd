class_name RaidBoardBlast
extends RaidBoardPart
## Package 7 of the raid board, what puts a unit out by itself: WIPEOUT (docs/storyboards/raid/wipeout.md), a BIKE that meets foam goes over its
## front wheel, comes down beyond it and leaves its 0s and 1s along the road. View only; its clock runs from the cue "bolt".

const TRAIL_POINTS := 14
## Something so near to the trap (metres) is in its own knock; farther off the foam knocks once more as it gets there.
const AT_TRAP := 45.0
## So far beside the first the next one comes down (metres).
const LANE := 9.0
## The picture has room for so much (own heights) behind where they stand.
const BEHIND := 1.0
const LANDS_WIDE := 0.7
const LUMPS := 9
## Whoever slides comes apart from its tail to its front (own heights): so its digits lie along the road like a skid mark. The other way round both
## movements cancel, and all of them lie in one heap.
const FROM_TAIL: Array[Vector3] = [Vector3(0.0, 0.3, -0.7), Vector3(0.0, 0.3, 0.7)]

var trails := RaidBoardTrails.new()
var _tumble: RaidBoardTumble
var _run: Dictionary = {}  # what is on: {frame, us: ids, the nearest first, from: id -> city point, way: id -> the way it goes, meets: id -> second the foam has it, trap}
var _t := 0.0
var _bases: Dictionary = {}  # unit id -> where its model stands, without what the tumble does (world)
var _done: Dictionary = {}  # what has happened: "id met", "id down"
var _over := false  # somebody pressed: all of it has


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(trails) and trails.get_parent() == null:  # no city was built: it never got there
		trails.free()


func built(stage: RaidBoardStage) -> void:
	_tumble = RaidBoardTumble.new(view.look)
	if trails.get_parent() == null:
		stage.add_to_city(trails)


func opening(_model: RaidBoardModel) -> void:
	_clear()


func leave(phase: StringName) -> void:
	if phase == EVENT:
		_clear()


func shown(_before: Dictionary, frame: Dictionary, _jump: bool) -> void:
	if not _run.is_empty() and not is_same(frame, _run["frame"]):
		_clear()


func finishes() -> void:
	_over = true
	trails.clear()


func _clear() -> void:
	_run = {}
	_bases.clear()
	_done.clear()
	_over = false
	trails.clear()


func _n(name: StringName) -> float:
	return view.look.number(name)


## The units that `frame` throws in a WIPEOUT, the nearest to its trap first, and where and which way each goes; empty when it throws none.
func _plan(frame: Dictionary) -> Dictionary:
	var thrown := {}
	for q: Dictionary in frame.get("thrown", []):
		if q["combo"] == "WIPEOUT":
			thrown[int(q["unit"])] = true
	var trap := int(view.what().get("trap", -1))
	if thrown.is_empty() or trap < 0:
		return {}
	var marks := view.marks
	var at := view.model.corners[trap]
	var from := {}
	var way := {}
	var on := {}  # id -> the corners of the street it goes down
	var us: Array[int] = []
	for u: Dictionary in marks.frame()["units"]:
		var id := int(u["id"])
		var n := int(u["corner"])
		if not thrown.has(id) or n < 0 or u["out"]:
			continue
		us.append(id)
		from[id] = marks.spots()[id] if view.stage.near() > 0.5 and marks.spots().has(id) else marks.out_from_under(view.model.corners[n], n)
		on[id] = [n, trap if n != trap else int(u["next"])]
	us.sort_custom(func(a: int, b: int) -> bool:
		var far_a := (from[a] as Vector2).distance_to(at)
		var far_b := (from[b] as Vector2).distance_to(at)
		return a < b if is_equal_approx(far_a, far_b) else far_a < far_b)
	var far := _n(&"WIPE_BOLT") + _tumble.reach() * _high()
	for i in us.size():  # from wherever at the corner it stands: it comes down on the road, each in a lane of its own
		var line := view.model.path(on[us[i]]) if on[us[i]][1] >= 0 else PackedVector2Array([at, at + Vector2.RIGHT * far * 2.0])
		var road := (line[1] - line[0]).normalized()
		way[us[i]] = (RaidBoardMarks.along(line, far) + road.orthogonal() * LANE * [0.0, 1.0, -1.0][i % 3] - from[us[i]]).normalized()
	return {"frame": frame, "us": us, "from": from, "way": way, "meets": {}, "trap": at} if not us.is_empty() else {}


## All of them, from where they stand to where the last of them will lie.
func looks(what: String, frame: Dictionary) -> PackedVector2Array:
	var q := _run if not _run.is_empty() else _plan(frame)
	if what != "victim" or q.is_empty():
		return PackedVector2Array()
	var out := PackedVector2Array()
	for id: int in q["us"]:
		out.append(q["from"][id] - q["way"][id] * _high() * BEHIND)
		out.append(_end_of(q, id))
	return out


func _high() -> float:
	return view.look.body_high * view.look.low_bulk


## Where the foam meets unit `id`, and where the last of it lies (city metres).
func _met_at(q: Dictionary, id: int) -> Vector2:
	return q["from"][id] + q["way"][id] * _n(&"WIPE_BOLT")


func _end_of(q: Dictionary, id: int) -> Vector2:
	return _met_at(q, id) + q["way"][id] * _tumble.reach() * _high()


## Cue {do: "part", what: "bolt", aim: seconds until the trap goes off}: they jump at the foam that is about to come.
func cue(q: Dictionary) -> void:
	if q.get("what", "") != "bolt" or Settings.reduce_motion:
		return
	_clear()
	_run = _plan(view.marks.coming())
	if _run.is_empty():
		return
	_t = 0.0
	var first: int = _run["us"][0]
	var meets := float(q["aim"]) + maxf(0.0, view.stage.effects.takes("FOAM", _met_at(_run, first).distance_to(_run["trap"])))
	for i in (_run["us"] as Array).size():
		_run["meets"][_run["us"][i]] = meets + _n(&"WIPE_NEXT") * i


func falls(u: Dictionary, frame: Dictionary) -> Dictionary:
	var id := int(u["id"])
	if _run.is_empty() or not is_same(frame, _run["frame"]) or not _run["meets"].has(id):
		return {}
	return {"in": maxf(0.0, _run["meets"][id] + _rests() + _n(&"WIPE_LIES") - _t), "to": Vector2.ZERO, "takes": _n(&"WIPE_FALLS"), "bits": int(_n(&"WIPE_BITS")), "lasts": _n(&"WIPE_LASTS"), "way": FROM_TAIL}


## So long after the foam has its wheel one lies still: broken, but whole enough to be known.
func _rests() -> float:
	return _tumble.lands() + _tumble.slides


## When the first of them is met, and when it lies still.
func facts() -> Dictionary:
	if _run.is_empty():
		return {}
	var meets: float = _run["meets"][_run["us"][0]]
	return {"contact": meets - _t, "settled": meets + _rests() - _t}


## Round what is left of them: along where they slid, a little over the road.
func loop_round(combo: Dictionary) -> PackedVector2Array:
	var out := PackedVector2Array()
	if _run.is_empty() or combo["word"] != "WIPEOUT":
		return out
	var body := view.stage.px(_high())
	for id: int in _run["us"]:
		var end := _end_of(_run, id)
		for at: Vector2 in [end - _run["way"][id] * _tumble.slide * _high(), end]:
			var over := view.stage.pixel(at) + Vector2.UP * body * _n(&"WIPE_RISEN")
			for side: Vector2 in [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP]:
				out.append(view.stage.city_point(over + side * body * _n(&"WIPE_LOOP")))
	return out


## The foam pushes everybody else away from where one of them will lie, so that its whole outline is seen.
func _make_room(units: Dictionary) -> void:
	var room := _n(&"WIPE_ROOM") * _high()
	for id: int in units:
		if (_run["us"] as Array).has(id):
			continue
		for one: int in _run["us"]:
			var end := _end_of(_run, one)
			var off := (units[id]["at"] as Vector2) - end
			if off.length() >= room:
				continue
			var away := off.normalized() if off.length() > 0.1 else (_run["way"][one] as Vector2)
			var share := smoothstep(0.0, 1.0, (_t - float(_run["meets"][one])) / _tumble.lands())
			units[id]["at"] = (units[id]["at"] as Vector2).lerp(end + away * room, share)


func stands(units: Dictionary, _delta: float) -> void:
	if _run.is_empty() or _over or view.stage.near() < 0.01:
		return
	_make_room(units)
	for id: int in _run["us"]:
		if not units.has(id):
			continue
		var q: Dictionary = units[id]
		var t: float = _t - _run["meets"][id]
		var s := clampf(1.0 + t / _n(&"WIPE_BOLTS"), 0.0, 1.0)
		q["at"] = (_run["from"][id] as Vector2).lerp(_met_at(_run, id), s * s)
		q["look"] = _run["way"][id]
		q["place"] = RaidBoardTumble.bolt(s) if t < 0.0 else _tumble.place(t)


func advance(delta: float) -> void:
	if not _run.is_empty() and view.stage.near() < 0.01:  # the camera is back over the map
		_clear()
	if _run.is_empty() or _over:
		return
	var was := _t
	_t += delta
	var stage := view.stage
	for id: int in _run["us"]:
		var meets: float = _run["meets"][id]
		var way: Vector2 = _run["way"][id]
		var along := Vector3(way.x, 0.0, way.y)
		var goes := meets - _n(&"WIPE_BOLTS")
		if was <= goes and _t > goes:
			stage.props.debris.dust(_world(_run["from"][id]), RaidBoardMarks.CREEP_DUST * 2.0)
		if _t >= meets and not _done.has("%d met" % id):
			_done["%d met" % id] = true
			if id == _run["us"][0] and _met_at(_run, id).distance_to(_run["trap"]) > AT_TRAP:
				view.marks.hits.knock(way, _n(&"WIPE_KNOCK"))
			stage.props.debris.throw(_world(_met_at(_run, id)), LUMPS, "FOAM", along)
		if _t >= meets + _tumble.lands() and not _done.has("%d down" % id):
			_done["%d down" % id] = true
			var at := _world(_end_of(_run, id) - way * _tumble.slide * _high())
			view.marks.hits.knock(Vector2(0.3, 1.0), _n(&"WIPE_LANDS") / (1.0 + (_run["us"] as Array).find(id)))
			stage.props.debris.sparks(at, int(_n(&"WIPE_SPARKS")), along)
			stage.props.debris.flash(at, LANDS_WIDE, view.look.lamp)
			stage.strike(_end_of(_run, id) - way * _tumble.slide * _high(), _n(&"WIPE_LIGHT"), view.look.lamp, _n(&"STRIKE_FADES"))
		_draw_rings(id, _t - meets)


func _world(p: Vector2) -> Vector3:
	return Vector3(p.x, 0.0, p.y) * view.look.metre


## The two red arcs its rings leave in the air.
func _draw_rings(id: int, t: float) -> void:
	var body: Node3D = view.stage.figures._bodies.get(id)
	if body != null and t < _tumble.lands():
		var high := view.look.body_high * view.stage.bulk * view.look.metre
		var way: Vector2 = _run["way"][id]
		_bases[id] = Transform3D(Basis(Vector3.UP, atan2(way.x, way.y)).scaled(Vector3.ONE * high), body.position)
	if not _bases.has(id):
		return
	for i in RaidBoardTumble.RINGS.size():
		var pts := _tumble.trail(i, t, _n(&"WIPE_TRAIL"), TRAIL_POINTS)
		for k in pts.size():
			pts[k] = _bases[id] * pts[k]
		trails.draw("%d %d" % [id, i], pts, _n(&"WIPE_TRAIL_WIDE") * _high() * view.look.metre, view.look.enemy, view.stage.figures.facing.z)
