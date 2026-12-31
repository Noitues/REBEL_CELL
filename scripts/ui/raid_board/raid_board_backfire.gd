class_name RaidBoardBackfire
extends RaidBoardPart
## BACKFIRE (docs/storyboards/raid/backfire.md), package 7 of the raid board: a TRUCK is half way through our roadblock as the car behind it goes up. The
## car shoots a jet of fire under it, that lifts its tail while it still shoves: roadblock, truck and car in one line, seen from the side. Then the blast
## throws it backwards off the roadblock, over its tail onto its roof, on to the car. It burns there under its name, then it falls to 0s and 1s. The
## roadblock stands. View only; its clock runs from the moment the car goes up.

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
## The jet, from the outside in: how wide (shares of FLIP_JET), how far it goes towards white.
const JET: Array[Vector2] = [Vector2(1.0, 0.0), Vector2(0.6, 0.5), Vector2(0.2, 0.8)]
const JET_POINTS := 9
## How high over the road it runs, and how far it sways (own heights).
const JET_HIGH := 0.2
const JET_SWAYS := 0.05
## It comes out on our side of the truck (own heights from its middle), so that it is seen.
const JET_NEAR := 0.42
const JET_FARTHEST := 3.4
## At so many points along its flight no lamp post stands before it.
const BARED := 8
## Where it smokes from as it flies (own heights): its tail.
const SMOKES := Vector3(0.0, 0.3, -0.8)

var flames: RaidBoardFlames
var jet := RaidBoardTrails.new()
var _flip: RaidBoardBackflip
var _run: Dictionary = {}  # what is on: {frame, us: ids, the one at the roadblock first, from: id -> city point, way: the way it rams, wall: city point, line: the way of the fire}
var _t := -1.0  # seconds since the car went up, less than 0 before
var _done: Dictionary = {}
var _over := false
var _shoved := 0.0
var _puffs := 0  # clouds of smoke it has left in the air
var _lit := false  # the jet lights the truck


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		if is_instance_valid(jet) and jet.get_parent() == null:  # no city was built: it never got there
			jet.free()


func built(stage: RaidBoardStage) -> void:
	_flip = RaidBoardBackflip.new(view.look)
	if flames == null:
		flames = RaidBoardFlames.new(view.look)
		stage.add_to_city(flames)
		jet.on_street = true
		stage.add_to_city(jet)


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
	_puffs = 0
	if view != null and view.stage != null:
		view.stage.bared = PackedVector2Array()
	_put_out()


func _put_out() -> void:
	jet.clear()
	if view != null and view.stage != null and _lit:
		view.stage.figures.glow_at = Vector4.ZERO
		_lit = false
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
	var falls := from_wall + _flip.reach() * _high()
	if trap == int(corner[first]):  # on to the car, where that is near enough
		falls = clampf((wall[first] as Vector2).distance_to(at) + _high() * _n(&"FLIP_ONTO"), falls * 0.75, falls * 1.35)
	var ends := RaidBoardMarks.along(back, falls)
	var behind := maxf(from_wall + _high() * RaidBoardRams.QUEUE, ((wall[first] as Vector2).distance_to(at) if trap == int(corner[first]) else 0.0) + _high() * _n(&"FLIP_CLEAR"))
	for i in range(1, us.size()):  # the next waits behind the car
		from[us[i]] = RaidBoardMarks.along(back, behind + _high() * RaidBoardRams.QUEUE * (i - 1))
	var line := PackedVector2Array([view.model.corners[trap]])
	if trap != int(corner[first]):
		line = RaidBoardBusy.street(view.model, RaidBoardFront.even(view.model, trap, 1.0), trap, corner[first])
	line.append(from[first] + way * _high() * UNDER)
	return {"frame": frame, "us": us, "from": from, "way": way, "wall": wall[first], "car": view.model.corners[trap], "line": line, "ends": ends, "back": back, "bare": behind + _high() * RaidBoardRams.QUEUE * (us.size() - 1)}


## "maker": the truck at its roadblock; "victim": that, and where it will lie.
func looks(what: String, frame: Dictionary) -> PackedVector2Array:
	var q := _run if not _run.is_empty() else _plan(frame)
	if q.is_empty() or not what in ["victim", "maker"]:
		return PackedVector2Array()
	var out := PackedVector2Array([q["wall"], q["from"][q["us"][0]]])
	if what == "victim":
		var ahead := _seen_along(q)
		var right := Vector2(-ahead.y, ahead.x)
		for p: Vector2 in [q["wall"], q["from"][q["us"][0]], q["ends"]]:
			out.append_array([p + ahead * _high() * _n(&"SEEN_HIGH"), p - ahead * _high() * 0.4, p - right * _high() * 0.5, p + right * _high() * 0.5])
		out.append((q["ends"] as Vector2) - (q["way"] as Vector2) * _high() * _n(&"SEEN_PAST"))  # its nose, as it lies
	return out


## The camera stands so that roadblock, truck and car are in one line across the picture.
func behind() -> float:
	var q := _run if not _run.is_empty() else _plan(view.marks.coming())
	if q.is_empty():
		return INF
	var ahead := _seen_along(q)
	return wrapf(rad_to_deg(atan2(-ahead.y, ahead.x)) - view.look.yaw_deg - view.look.low_turn, -180.0, 180.0)


## The way (city, 1 long) the camera looks at `q` (as _plan): across the street, from the side that costs the smaller turn, and a little on to the
## nose of the truck.
func _seen_along(q: Dictionary) -> Vector2:
	var yaw := deg_to_rad(view.look.yaw_deg + view.look.low_turn)
	var used := Vector2(cos(yaw), -sin(yaw))
	var way: Vector2 = q["way"]
	var across := way.orthogonal() * (1.0 if way.orthogonal().dot(used) >= 0.0 else -1.0)
	return (across - way * tan(deg_to_rad(_n(&"SEEN_NOSE")))).normalized()


## Cue {do: "part", what: "burn"}: they are at the roadblock, and the car behind them is about to go up.
func cue(q: Dictionary) -> void:
	if q.get("what", "") != "burn" or Settings.reduce_motion:
		return
	_clear()
	_run = _plan(view.marks.coming())
	if not _run.is_empty():  # no lamp post stands before its flight
		var near := _eye() * _high() * 0.8
		for k in BARED:
			view.stage.bared.append((_run["wall"] as Vector2).lerp(_run["ends"], k / float(BARED - 3)) + near)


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
	var eye := deg_to_rad(view.look.yaw_deg + view.look.low_turn + view.stage.stand.x)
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


## It goes round the one that burns and the car it lies on.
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
		if i == 0:
			q["soot"] = smoothstep(0.0, 1.0, (t + _n(&"FLIP_RUNS")) / _n(&"FLIP_RUNS")) if t < 0.0 else 1.0  # it blackens in the jet
			q["charred"] = float(q["soot"]) * _n(&"FLIP_CHARRED")
		if i == 0 and t < 0.0:
			q["ram"] = 0.5 + 0.5 * sin(_shoved * SHOVES * PI)
			q["place"] = _lifted(smoothstep(0.0, 1.0, (_t - _n(&"FLIP_CAR") - _n(&"JET_TAKES")) / (_n(&"FLIP_RUNS") - _n(&"JET_TAKES"))) * (1.0 + 0.12 * sin(_shoved * 60.0)))
		elif i == 0:
			q["place"] = _flip.place(t, _side()) * _lifted(1.0 - smoothstep(0.0, 0.4, (t - _flip.still) / _flip.takes))  # from where the jet had it
			if t >= _flip.lands():
				q["unit"] = (q["unit"] as Dictionary).merged({"by": "FIRE", "hold": 1}, true)  # it burns as everybody does who is held in a fire
			q["white"] = t < _flip.still
			var straight: Vector2 = q["at"] - _run["way"] * _flip.reach() * _high()
			q["at"] += (_run["ends"] - straight) * clampf((t - _flip.still) / _flip.takes, 0.0, 1.0)  # where the street bends it comes down on the street
		else:  # it is knocked over to one side by the one that comes down before it
			var over := smoothstep(0.0, 1.0, (t - _flip.lands()) / RaidBoardBackflip.ROLLS_FOR)
			q["place"] = Transform3D(Basis(Vector3.BACK, -_side() * KNOCKED * over), Vector3(0.0, 0.0, -0.3 * over))


## The jet has the truck by its tail, by `share`: it stands on its nose so far.
func _lifted(share: float) -> Transform3D:
	var nose := Vector3(0.0, 0.0, 0.9)
	var tips := Basis(Vector3.RIGHT, _n(&"JET_LIFTS") * share)
	return Transform3D(tips, nose - tips * nose)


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
		debris.flash(_world(at - (_run["way"] as Vector2) * _high() * 0.9), _n(&"FLIP_FLASH") * 0.6, view.look.lamp)  # where it comes from: under its tail
		flames.run(_run["line"], _n(&"FLIP_RUNS"), _n(&"FLIP_LOW") * _high() * metre, _n(&"FLIP_RUNS") + _n(&"FLIP_GLOWS"), _n(&"FLIP_EACH"))
	if _t >= _n(&"FLIP_CAR") + _n(&"JET_TAKES") and _once("jet"):  # it breaks at the plough
		flames.burst(at + (_run["way"] as Vector2) * _high() * UNDER + _eye() * _high() * JET_NEAR, _high() * 0.22, _n(&"JET_BREAKS") * _high() * metre, _n(&"FLIP_RUNS") * 1.6, 6)
	if _t >= _blast() - _n(&"FLIP_RUNS") * 0.5 and _once("nose"):  # its plough digs into the road
		debris.sparks(_world(at + (_run["way"] as Vector2) * _high() * 0.95), int(_n(&"FLIP_SPARKS")) / 3, back)
	if _t >= _blast() and _once("blast"):
		for share: float in [0.15, 0.5, 0.85]:  # low fire on our side of its flight: it is in the fire, not before it
			flames.burst(at.lerp(_run["ends"], share) + _eye() * _high() * 0.75, _high() * 0.3, _n(&"FLIP_FRONT") * _high() * metre, _n(&"FLIP_TAKES") * 1.2, 4)
		flames.burst(at, _high() * _n(&"FLIP_WIDE"), _n(&"FLIP_TALL") * _high() * metre, _n(&"FLIP_LIVES"), int(_n(&"FLIP_FLAMES")))
		view.marks.hits.knock(Vector2(0.6, -0.8), _n(&"FLIP_KNOCK"))
		debris.flash(_world(at), _n(&"FLIP_FLASH"), view.look.fire)
		view.stage.strike(at, _n(&"FLIP_LIGHT"), view.look.fire, _n(&"STRIKE_FADES") * 1.6)
		debris.sparks(_world(at), int(_n(&"FLIP_SPARKS")), back)
		debris.ring(_world(at), _high() * 2.0 * metre, view.look.lamp)
	if _t >= _lands() and _once("down"):
		view.marks.hits.knock(Vector2(0.0, 1.0), _n(&"FLIP_LANDS"))
		var struck := (_run["ends"] as Vector2) + (_run["way"] as Vector2) * RaidBoardBackflip.SCRAPES * _high()
		debris.sparks(_world(struck), int(_n(&"FLIP_SPARKS")), back)
		debris.ring(_world(struck), _high() * 2.2 * metre, view.look.dust_color)  # it presses the fire flat
		debris.dust(_world(struck), 0.5, view.look.soot_stain)
	if _t >= _rests() - 0.1 and _once("burns"):
		for side: float in [-1.0, 0.0, 1.0]:  # it burns behind and at both ends: its square stays clear
			flames.burst(_run["ends"] - _eye() * _high() * 0.5 + (_run["way"] as Vector2) * side * _high() * 0.8, _high() * 0.35, _n(&"FLIP_BURNS") * _high() * metre, _n(&"FLIP_LIES") + _n(&"FLIP_FALLS") * 2.0, 5)
	_draw_jet(at)
	_smoke(first, _t - _blast())


## True the first time it is asked for `what`.
func _once(what: String) -> bool:
	if _done.has(what):
		return false
	_done[what] = true
	return true


func _world(p: Vector2) -> Vector3:
	return Vector3(p.x, 0.0, p.y) * view.look.metre


## The car shoots its fire along the road, under the truck at `at` as far as its nose.
func _draw_jet(at: Vector2) -> void:
	var since := _t - _n(&"FLIP_CAR")
	var on := since > 0.0 and _t < _blast() + _flip.still
	var car: Vector2 = _run["car"]
	if car.distance_to(at) > _high() * JET_FARTHEST:  # it burns a street away: its fire comes round the houses, and shoots from right behind the truck
		car = at - (_run["way"] as Vector2) * _high() * JET_FARTHEST * 0.6
	var near := _eye() * _high() * JET_NEAR
	var to := at + (_run["way"] as Vector2) * _high() * UNDER + near
	car += near
	var share := clampf(since / _n(&"JET_TAKES"), 0.0, 1.0)
	var metre := view.look.metre
	var side := (to - car).normalized().orthogonal()
	for i in JET.size():
		var pts := PackedVector3Array()
		if on:
			for k in JET_POINTS:
				var d := share * (1.0 - float(k) / (JET_POINTS - 1))
				var p := car.lerp(to, d) + side * sin(_t * 47.0 + d * 11.0 + i) * JET_SWAYS * _high() * d
				pts.append(Vector3(p.x, _high() * (JET_HIGH + JET_SWAYS * sin(_t * 61.0 + d * 8.0 + i * 2.0)), p.y) * metre)
		jet.draw("%d" % i, pts, _n(&"FLIP_JET") * JET[i].x * _high() * metre * (1.0 + 0.15 * sin(_t * 70.0 + i)), view.look.fire.lerp(view.look.lamp, minf(1.0, JET[i].y * 2.0)).lerp(Palette.NO_TINT, maxf(0.0, JET[i].y * 2.0 - 1.0)), view.stage.figures.facing.z, i)
	if on and share >= 1.0:
		var from := view.stage.props.world(at.lerp(car, 0.4), _high() * 0.2)
		view.stage.figures.glow_at = Vector4(from.x, from.y, from.z, _high() * 3.0 * metre)
		view.stage.figures.glow_color = view.look.fire.srgb_to_linear() * _n(&"JET_LIGHT")
		_lit = true
	elif _t >= _blast() and _t < _lands():  # the fire under it lights it from below all the way
		var body: Node3D = view.stage.figures._bodies.get(_run["us"][0])
		if body != null:
			var under := at.lerp(_run["ends"], clampf((_t - _blast() - _flip.still) / _flip.takes, 0.0, 1.0))
			view.stage.figures.glow_at = Vector4(under.x * metre, 0.0, under.y * metre, _high() * 3.4 * metre)
			view.stage.figures.glow_color = view.look.fire.srgb_to_linear() * _n(&"JET_LIGHT")
			_lit = true
	elif _lit:
		view.stage.figures.glow_at = Vector4.ZERO
		_lit = false


## The truck leaves smoke in the air behind its tail, and smokes on as it lies.
func _smoke(id: int, t: float) -> void:
	var body: Node3D = view.stage.figures._bodies.get(id)
	if body == null or t < _flip.still or t > _flip.lands() or t < _flip.still + _puffs * _n(&"FLIP_PUFFS"):
		return
	_puffs += 1
	var way: Vector2 = _run["way"]
	var base := Transform3D(Basis(Vector3.UP, atan2(way.x, way.y)).scaled(Vector3.ONE * _high() * view.look.metre), body.position)
	view.stage.props.debris.dust(base * (_flip.place(t, _side()) * SMOKES), _n(&"FLIP_SMOKE"), view.look.soot_stain)
