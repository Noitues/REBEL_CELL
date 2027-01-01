class_name RaidBoardBlast
extends RaidBoardPart
## Package 7 of the raid board, what puts a unit out by itself: WIPEOUT (docs/storyboards/raid/wipeout.md), a BIKE that meets foam ploughs a way
## into it, bare to the road, until its front wheel is sunk and stuck; its tail comes up and it falls on its side. The foam stands round it all the while.
## View only; its clock runs from the cue "bolt".

const WORD := "WIPEOUT"
## Something so near to the trap (metres) is in its own knock; farther off the foam knocks once more as it gets there.
const AT_TRAP := 45.0
## So far beside the first the next one goes in (metres).
const LANE := 9.0
## The picture has room for so much (own heights) behind and before where they are stuck.
const BEHIND := 1.5
const BEFORE := 0.9
## The loop goes from its tail to the foam its wheel is in (own heights along it).
const LOOPED: Array[float] = [-0.5, 0.7]
const LUMPS := 7
## Whoever slides comes apart from its tail to its front (own heights): so its digits lie along the road like a skid mark. The other way round both
## movements cancel, and all of them lie in one heap.
const FROM_TAIL: Array[Vector3] = [Vector3(0.0, 0.3, -0.7), Vector3(0.0, 0.3, 0.7)]

var _tumble: RaidBoardTumble
var _run: Dictionary = {}  # what is on: {frame, us: ids, the nearest first, from: id -> city point, way: id -> the way it goes, meets: id -> second the foam has it, trap}
var _t := 0.0
var _done: Dictionary = {}  # what has happened: "id met", "id down"
var _over := false  # somebody pressed: all of it has


func built(_stage: RaidBoardStage) -> void:
	_tumble = RaidBoardTumble.new(view.look)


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


func _clear() -> void:
	for id: int in _run.get("us", []):
		view.stage.effects.carve_none(_key(id))
	_run = {}
	_done.clear()
	_over = false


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
	var far := _n(&"WIPE_BOLT") + _tumble.deep * _high()
	for i in us.size():  # from wherever at the corner it stands: it comes down on the road, each in a lane of its own
		var line := view.model.path(on[us[i]]) if on[us[i]][1] >= 0 else PackedVector2Array([at, at + Vector2.RIGHT * far * 2.0])
		var road := (line[1] - line[0]).normalized()
		way[us[i]] = (RaidBoardMarks.along(line, far) + road.orthogonal() * LANE * [0.0, 1.0, -1.0][i % 3] - from[us[i]]).normalized()
	return {"frame": frame, "us": us, "from": from, "way": way, "meets": {}, "trap": at, "ahead": _seen_along(way[us[0]])} if not us.is_empty() else {}


## All of them, from where they stand to where the last of them will lie.
func looks(what: String, frame: Dictionary) -> PackedVector2Array:
	var q := _run if not _run.is_empty() else _plan(frame)
	if what != "victim" or q.is_empty():
		return PackedVector2Array()
	var out := PackedVector2Array()
	for id: int in q["us"]:
		out.append(_end_of(q, id) - q["way"][id] * _high() * BEHIND)
		out.append(_end_of(q, id) + q["way"][id] * _high() * BEFORE)
	return out


## The way (city, 1 long) the camera looks at one that goes along `way`: from the side that costs the smaller turn, a little against it, so that its front
## wheel and the way behind it are both seen.
func _seen_along(way: Vector2) -> Vector2:
	var yaw := deg_to_rad(view.look.yaw_deg + view.look.low_turn)
	var across := way.orthogonal() * (1.0 if way.orthogonal().dot(Vector2(cos(yaw), -sin(yaw))) >= 0.0 else -1.0)
	return (across - way * tan(deg_to_rad(_n(&"WIPE_SEEN")))).normalized()


func behind() -> float:
	if not String(view.what().get("list", "")).begins_with(WORD):
		return INF
	var q := _run if not _run.is_empty() else _plan(view.marks.coming())
	return INF if q.is_empty() else wrapf(rad_to_deg(atan2(-q["ahead"].y, q["ahead"].x)) - view.look.yaw_deg - view.look.low_turn, -180.0, 180.0)


## No lamp post of the street before it.
func keeps_clear() -> Array[Vector2]:
	var out: Array[Vector2] = []
	if not _run.is_empty() and not _over:
		for id: int in _run["us"]:
			for share: float in [-1.0, 0.0, 1.0]:
				out.append(_end_of(_run, id) + _run["way"][id] * _high() * share)
	return out


## To which side of unit `id` its wheels turn as it falls: to the camera.
func _side(q: Dictionary, id: int) -> float:
	var way: Vector2 = q["way"][id]
	return 1.0 if Vector2(way.y, -way.x).dot(q["ahead"]) < 0.0 else -1.0


static func _key(id: int) -> StringName:
	return StringName("wipe%d" % id)


func _high() -> float:
	return view.look.body_high * view.look.low_bulk


## Where the foam meets unit `id`, and where the last of it lies (city metres).
func _met_at(q: Dictionary, id: int) -> Vector2:
	return q["from"][id] + q["way"][id] * _n(&"WIPE_BOLT")


func _end_of(q: Dictionary, id: int) -> Vector2:
	return _met_at(q, id) + q["way"][id] * _tumble.deep * _high()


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


## So long after it met the foam one lies still: broken, but whole enough to be known.
func _rests() -> float:
	return _tumble.rests()


## When the first of them meets the foam, and when it is stuck, its tail up.
func facts() -> Dictionary:
	if _run.is_empty():
		return {}
	var meets: float = _run["meets"][_run["us"][0]]
	return {"contact": meets - _t, "settled": meets + _tumble.up() - _t}


## Round each of them, whole, with its wheel in the foam.
func loop_round(combo: Dictionary) -> PackedVector2Array:
	var out := PackedVector2Array()
	if _run.is_empty() or combo["word"] != WORD:
		return out
	var body := view.stage.px(_high())
	for id: int in _run["us"]:
		for share: float in LOOPED:
			var over := view.stage.pixel(_end_of(_run, id) + _run["way"][id] * _high() * share) + Vector2.UP * body * _n(&"WIPE_RISEN")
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
			var share := smoothstep(0.0, 1.0, (_t - float(_run["meets"][one])) / _tumble.up())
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
		q["at"] = (_run["from"][id] as Vector2).lerp(_met_at(_run, id), s * s) + _run["way"][id] * _tumble.ploughed(t) * _high()
		q["look"] = _run["way"][id]
		q["place"] = RaidBoardTumble.bolt(s) if t < 0.0 else _tumble.place(t, _side(_run, id))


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
		if _t >= meets:  # the road is bare behind it; its front wheel is in what stands before it
			var nose := _met_at(_run, id) + way * (_tumble.ploughed(_t - meets) + RaidBoardTumble.AXLE.z - _n(&"WIPE_SUNK")) * _high()
			stage.effects.carve(_key(id), _met_at(_run, id) - way * _high() * _n(&"WIPE_OPEN"), nose, _n(&"WIPE_WIDE") * _high())
		if _t >= meets + _tumble.sticks() and not _done.has("%d stuck" % id):
			_done["%d stuck" % id] = true
			var hub := _world(_end_of(_run, id) + way * RaidBoardTumble.AXLE.z * _high()) + Vector3.UP * RaidBoardTumble.AXLE.y * _high() * view.look.metre
			view.marks.hits.knock(way, _n(&"WIPE_LANDS") / (1.0 + (_run["us"] as Array).find(id)))
			stage.props.debris.throw(hub, LUMPS, "FOAM", along)
		if _t >= meets + maxf(_tumble.sticks(), _tumble.up() - _n(&"WIPE_LIT")) and not _done.has("%d lit" % id):  # the light of the blow, young enough to stay under the name
			_done["%d lit" % id] = true
			var wheel := _world(_end_of(_run, id) + way * RaidBoardTumble.AXLE.z * _high()) + Vector3.UP * RaidBoardTumble.AXLE.y * _high() * view.look.metre
			var to: Vector3 = stage.figures.facing.z
			stage.props.debris.flash(wheel + (along * 0.42 + to * 0.9) * _high() * view.look.metre, _n(&"WIPE_FLASH"), view.look.impact, to)
			stage.figures.hit(id, wheel, -along, 0.8, false)


func _world(p: Vector2) -> Vector3:
	return Vector3(p.x, 0.0, p.y) * view.look.metre
