class_name RaidBoardBackfire
extends RaidBoardPart
## BACKFIRE (docs/storyboards/raid/backfire.md), package 7 of the raid board: a TRUCK is half way through our roadblock as the car behind it goes up. The
## fire runs along the road and under it, and the blast throws it backwards off the roadblock, over its tail onto its roof and its side. It burns there
## under its name, then it falls to 0s and 1s. The roadblock stands. View only; its clock runs from the moment the car goes up.

## It comes apart from its tail to its nose (own heights).
const FROM_TAIL: Array[Vector3] = [Vector3(0.0, 0.3, -0.8), Vector3(0.0, 0.3, 0.8)]
## The fire runs under it as far as its nose (own heights before its middle).
const UNDER := 0.6
## So often a second it shoves on while the fire comes, and how hard.
const SHOVES := 9.0
## Who is so near to the way they came (own heights) is in their way.
const ASIDE := 3.2
## The one behind leans so far (radians) when the first comes down on its nose.
const KNOCKED := 0.22
const TRAIL_POINTS := 12
const GLASS := 14
## What burns on it as it flies (own heights): its two rear corners.
const BURNS: Array[Vector3] = [Vector3(-0.32, 0.3, 0.7), Vector3(0.32, 0.3, 0.7)]

var flames: RaidBoardFlames
var trails := RaidBoardTrails.new()
var _flip: RaidBoardBackflip
var _run: Dictionary = {}  # what is on: {frame, us: ids, the one at the roadblock first, from: id -> city point, way: the way it rams, wall: city point, line: the way of the fire}
var _t := -1.0  # seconds since the car went up, less than 0 before
var _done: Dictionary = {}
var _base := Transform3D.IDENTITY  # where the model of the first stands (world)
var _over := false
var _shoved := 0.0


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(trails) and trails.get_parent() == null:  # no city was built: it never got there
		trails.free()


func built(stage: RaidBoardStage) -> void:
	_flip = RaidBoardBackflip.new(view.look)
	if flames == null:
		flames = RaidBoardFlames.new(view.look)
		stage.add_to_city(flames)
		stage.add_to_city(trails)


func opening(_model: RaidBoardModel) -> void:
	_clear()


func leave(phase: StringName) -> void:
	if phase == EVENT:
		_clear()


func finishes() -> void:
	_over = true
	_put_out()


func _clear() -> void:
	_run = {}
	_t = -1.0
	_done.clear()
	_over = false
	_put_out()


func _put_out() -> void:
	trails.clear()
	if flames != null:
		flames.clear()


func _n(name: StringName) -> float:
	return view.look.number(name)


func _high() -> float:
	return view.look.body_high * view.look.low_bulk


## The trucks that `frame` throws in a BACKFIRE and the roadblock they ram; empty when it throws none.
func _plan(frame: Dictionary) -> Dictionary:
	var street := {}
	for q: Dictionary in frame.get("thrown", []):
		if q["combo"] == "BACKFIRE":
			street[int(q["unit"])] = int(q["street"])
	var trap := int(view.what().get("trap", -1))
	if street.is_empty() or trap < 0:
		return {}
	var us: Array[int] = []
	var came := {}
	var corner := {}
	var wall := {}
	for u: Dictionary in view.marks.frame()["units"]:
		var id := int(u["id"])
		var n := int(u["corner"])
		if not street.has(id) or n < 0 or u["out"]:
			continue
		us.append(id)
		corner[id] = n
		wall[id] = view.model.middle(street[id])[0] if int(street[id]) >= 0 else view.model.corners[n]
		came[id] = int(u["came"])
	if us.is_empty():
		return {}
	IdSort.sort_ids(us)  # as they queue at a roadblock (RaidBoardRams.rammers)
	var first: int = us[0]
	var at: Vector2 = view.model.corners[corner[first]]
	var way: Vector2 = ((wall[first] as Vector2) - at).normalized()
	var back := PackedVector2Array([wall[first], at])  # the way they came, from the roadblock
	back.append_array(view.model.path([corner[first], came[first]]).slice(1) if int(came[first]) >= 0 else PackedVector2Array([at - way * _high() * 20.0]))
	var from_wall := _high() * RaidBoardRams.NOSE
	var from := {first: (wall[first] as Vector2) - way * from_wall}
	var ends := RaidBoardMarks.along(back, from_wall + _flip.reach() * _high())
	var behind := maxf(from_wall + _high() * RaidBoardRams.QUEUE, ((wall[first] as Vector2).distance_to(at) if trap == int(corner[first]) else 0.0) + _high() * _n(&"FLIP_CLEAR"))
	for i in range(1, us.size()):  # the next waits behind the car
		from[us[i]] = RaidBoardMarks.along(back, behind + _high() * RaidBoardRams.QUEUE * (i - 1))
	var line := PackedVector2Array([view.model.corners[trap]])
	if trap != int(corner[first]):
		line = RaidBoardBusy.street(view.model, RaidBoardFront.even(view.model, trap, 1.0), trap, corner[first])
	line.append(from[first] + way * _high() * UNDER)
	return {"frame": frame, "us": us, "from": from, "way": way, "wall": wall[first], "line": line, "ends": ends, "back": back, "bare": behind + _high() * RaidBoardRams.QUEUE * (us.size() - 1)}


## "maker": the truck at its roadblock; "victim": that, and where it will lie.
func looks(what: String, frame: Dictionary) -> PackedVector2Array:
	var q := _run if not _run.is_empty() else _plan(frame)
	if q.is_empty() or not what in ["victim", "maker"]:
		return PackedVector2Array()
	var out := PackedVector2Array([q["wall"], q["from"][q["us"][0]]])
	if what == "victim":
		out.append(q["ends"])
	return out


## Cue {do: "part", what: "burn"}: they are at the roadblock, and the car behind them is about to go up.
func cue(q: Dictionary) -> void:
	if q.get("what", "") != "burn" or Settings.reduce_motion:
		return
	_clear()
	_run = _plan(view.marks.coming())


func _blast() -> float:
	return _n(&"FLIP_CAR") + _n(&"FLIP_RUNS")


func _lands() -> float:
	return _blast() + _flip.lands()


## Second when all of them lie or stand still.
func _rests() -> float:
	return _blast() + _flip.rests()


## The side of the first (its own x) that looks to the camera.
func _side() -> float:
	return 1.0 if Vector2(_run["way"].y, -_run["way"].x).dot(_eye()) >= 0.0 else -1.0


## The way to the camera over the ground.
func _eye() -> Vector2:
	var eye := deg_to_rad(view.look.yaw_deg + view.look.low_turn)
	return Vector2(-cos(eye), sin(eye))


func falls(u: Dictionary, frame: Dictionary) -> Dictionary:
	var id := int(u["id"])
	if _run.is_empty() or not is_same(frame, _run["frame"]) or not (_run["us"] as Array).has(id):
		return {}
	_t = maxf(0.0, _t)
	return {"in": maxf(0.0, _rests() + _n(&"FLIP_LIES") - _t), "to": Vector2.ZERO, "takes": _n(&"FLIP_FALLS"), "bits": int(_n(&"FLIP_BITS")), "lasts": _n(&"FLIP_LASTS"), "way": FROM_TAIL}


func shown(_before: Dictionary, frame: Dictionary, _jump: bool) -> void:
	if not _run.is_empty() and not is_same(frame, _run["frame"]):
		_clear()


## When the blast is, and when it lies there and burns.
func facts() -> Dictionary:
	if _run.is_empty() or _t < 0.0:
		return {}
	return {"contact": _blast() - _t, "settled": _rests() - _t}


## It goes round the one that burns.
func loop_round(combo: Dictionary) -> PackedVector2Array:
	if _run.is_empty() or combo["word"] != "BACKFIRE":
		return PackedVector2Array()
	var at := view.stage.city_point(view.stage.pixel(_run["ends"]) + Vector2.UP * view.stage.px(_high()) * _n(&"FLIP_RISEN"))
	var r := _high() * _n(&"FLIP_LOOP")
	return PackedVector2Array([at + Vector2(r, 0), at - Vector2(r, 0), at + Vector2(0, r), at - Vector2(0, r)])


func stands(units: Dictionary, _delta: float) -> void:
	if _run.is_empty() or view.stage.near() < 0.01:
		return
	var us: Array = _run["us"]
	_make_room(units)
	if _over:
		return
	for i in us.size():
		if not units.has(us[i]):
			continue
		var q: Dictionary = units[us[i]]
		var t := _t - _blast() if _t >= 0.0 else -1.0
		q["at"] = _run["from"][us[i]]
		q["look"] = _run["way"] if i == 0 else (_ahead(q["at"]))
		q["ram"] = 0.0
		if i == 0 and t < 0.0:
			q["ram"] = 0.5 + 0.5 * sin(_shoved * SHOVES * PI)
		elif i == 0:
			q["place"] = _flip.place(t, _side())
			if t >= _flip.lands():
				q["unit"] = (q["unit"] as Dictionary).merged({"by": "FIRE", "hold": 1}, true)  # it burns as everybody does who is held in a fire
			q["white"] = t < _flip.still
			var straight: Vector2 = q["at"] - _run["way"] * _flip.reach() * _high()
			q["at"] += (_run["ends"] - straight) * clampf((t - _flip.still) / _flip.takes, 0.0, 1.0)  # where the street bends it comes down on the street
		else:  # it is knocked over to one side by the one that comes down before it
			var over := smoothstep(0.0, 1.0, (t - _flip.lands()) / (_flip.hits + RaidBoardBackflip.ROLLS_FOR))
			q["place"] = Transform3D(Basis(Vector3.BACK, -_side() * KNOCKED * over), Vector3(0.0, 0.0, -0.3 * over))


## The way ahead of who stands at `at` on the way they came.
func _ahead(at: Vector2) -> Vector2:
	var back: PackedVector2Array = _run["back"]
	var d := RaidBoardRams._along(back, at)
	return (RaidBoardMarks.along(back, maxf(0.0, d - 4.0)) - RaidBoardMarks.along(back, d + 4.0)).normalized()


## Nobody else is where they fly and where the car burns: who stands there waits farther up the street.
func _make_room(units: Dictionary) -> void:
	var back: PackedVector2Array = _run["back"]
	var n := 0
	var ids := units.keys()
	IdSort.sort_ids(ids)
	for id: int in ids:
		if (_run["us"] as Array).has(id):
			continue
		var d := RaidBoardRams._along(back, units[id]["at"])
		if d < float(_run["bare"]) + _high() and (RaidBoardMarks.along(back, d) - units[id]["at"]).length() < _high() * ASIDE:
			n += 1
			units[id]["at"] = RaidBoardMarks.along(back, float(_run["bare"]) + _high() * RaidBoardRams.QUEUE * n)
			units[id]["look"] = _ahead(units[id]["at"])


func advance(delta: float) -> void:
	if not _run.is_empty() and _t >= 0.0 and view.stage.near() < 0.01:  # the camera is back over the map
		_clear()
	if flames != null:
		flames.advance(delta)
	_shoved += delta
	if _run.is_empty() or _over or _t < 0.0:
		return
	_t += delta
	var first: int = _run["us"][0]
	var at: Vector2 = _run["from"][first]
	var back := Vector3(-_run["way"].x, 0.0, -_run["way"].y)
	var metre := view.look.metre
	var debris := view.stage.props.debris
	if _t >= _n(&"FLIP_CAR") and _once("runs"):
		flames.run(_run["line"], _n(&"FLIP_RUNS"), _n(&"FLIP_LOW") * _high() * metre, _n(&"FLIP_RUNS") + _n(&"FLIP_GLOWS"), _n(&"FLIP_EACH"))
	if _t >= _blast() and _once("blast"):
		flames.burst(at, _high() * _n(&"FLIP_WIDE"), _n(&"FLIP_TALL") * _high() * metre, _n(&"FLIP_LIVES"), int(_n(&"FLIP_FLAMES")))
		view.marks.hits.knock(Vector2(0.6, -0.8), _n(&"FLIP_KNOCK"))
		debris.flash(_world(at), _n(&"FLIP_FLASH"), view.look.fire)
		view.stage.strike(at, _n(&"FLIP_LIGHT"), view.look.fire, _n(&"STRIKE_FADES") * 1.6)
		debris.sparks(_world(at), int(_n(&"FLIP_SPARKS")), back)
		debris.ring(_world(at), _high() * 2.0 * metre, view.look.lamp)
	if _t >= _lands() and _once("down"):
		view.marks.hits.knock(Vector2(0.0, 1.0), _n(&"FLIP_LANDS"))
		var against: Vector2 = _run["ends"]
		if (_run["us"] as Array).size() > 1:  # on the nose of the one behind
			against = against.lerp(_run["from"][_run["us"][1]], 0.5)
			debris.glass(_world(against), GLASS, back)
		debris.sparks(_world(against), int(_n(&"FLIP_SPARKS")), back)
		debris.flash(_world(against), _n(&"FLIP_FLASH") * 0.7, view.look.impact)
		view.stage.strike(against, _n(&"FLIP_LIGHT") * 0.7, view.look.lamp, _n(&"STRIKE_FADES"))
		for side: float in [-1.0, 0.0, 1.0]:  # it burns behind and at both ends: its square stays clear
			flames.burst(_run["ends"] - _eye() * _high() * 0.5 + (_run["way"] as Vector2) * side * _high() * 0.8, _high() * 0.35, _n(&"FLIP_BURNS") * _high() * metre, _flip.rests() - _flip.lands() + _n(&"FLIP_LIES") + _n(&"FLIP_FALLS") * 2.0, 5)
	_draw_fire(first, _t - _blast())


## True the first time it is asked for `what`.
func _once(what: String) -> bool:
	if _done.has(what):
		return false
	_done[what] = true
	return true


func _world(p: Vector2) -> Vector3:
	return Vector3(p.x, 0.0, p.y) * view.look.metre


## The truck draws its fire through the air behind it.
func _draw_fire(id: int, t: float) -> void:
	var body: Node3D = view.stage.figures._bodies.get(id)
	if body != null and t < _flip.lands():
		var way: Vector2 = _run["way"]
		_base = Transform3D(Basis(Vector3.UP, atan2(way.x, way.y)).scaled(Vector3.ONE * _high() * view.look.metre), body.position)
	for i in BURNS.size():
		var pts := PackedVector3Array()
		for k in TRAIL_POINTS:
			var then := t - _n(&"FLIP_TRAIL") * k / float(TRAIL_POINTS - 1)
			if then >= _flip.still and then <= _flip.lands():
				pts.append(_base * (_flip.place(then) * BURNS[i]))
		var wide := _n(&"FLIP_TRAIL_WIDE") * _high() * view.look.metre
		trails.draw("%d out" % i, pts, wide, view.look.fire, view.stage.figures.facing.z)
		trails.draw("%d in" % i, pts, wide * 0.45, view.look.lamp, view.stage.figures.facing.z, 1)
