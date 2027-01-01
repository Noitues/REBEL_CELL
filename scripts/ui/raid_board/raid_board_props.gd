class_name RaidBoardProps
extends Node3D
## What stands in the city because of the raid. In here: the signs of the traps that do not spread (a JAM's lights, FALSE ORDERS' board, the
## BLACKOUT's dead mains), each with its sticker's glyph as its light, and how far a blackout has run. Its parts: RaidBoardWalls,
## RaidBoardBoxes, RaidBoardJam, RaidBoardArrows. View only: it shows the frame it is given.

const SIGNS := {"JAM": preload("res://assets/raid/props/sign_jam.glb"), "ORDERS": preload("res://assets/raid/props/sign_orders.glb"), "DARK": preload("res://assets/raid/props/sign_dark.glb")}
## How far a sign leans back to the camera (0: upright, 1: flat to it) and turns to show its side (radians).
const SIGN_UP := 0.35
const SIGN_TURN := 0.38
const ORDER := 3
const IN_FRONT := 30.0
## Seconds a prop takes to come up or go.
const POP := 0.3
const ALL := 100000.0
## A sign stands on the pavement of its corner, this many half roads from the middle.
const KERB := 1.3
## Two signs on the map are so far apart at least (of their height), beside each other or one behind another, if there is a side of the corner
## where they are: closer they look like one.
const SIGN_ROOM := Vector2(0.75, 1.9)
## And its middle so far from a trap and a roadblock, which are drawn over it.
const THING_ROOM := Vector2(0.6, 0.75)

var look: RaidBoardLookData
var facing := Basis.IDENTITY
## The parts, each a file of its own: roadblocks, containers, traffic, the arrows of the way back.
var walls: RaidBoardWalls
var boxes: RaidBoardBoxes
var jam: RaidBoardJam
var arrows: RaidBoardArrows
var _model: RaidBoardModel
var _signs: Dictionary = {}  # "KIND corner" -> {node, t, dying}
## What a part says of a sign ("KINDcorner", its node's name) down in the street: {big: of its size there, kerb: how far from the middle of the crossing it stands instead of KERB, flash: 0 to 1 white}.
var told: Dictionary = {}
var _lost: Dictionary = {}  # id -> true: the dark turned it round, not our sign: no arrow shows it the way
var _lies := PackedVector2Array()  # the traps and roadblocks of the frame (city metres)
var _darks: Dictionary = {}  # corner -> metres it has run
## The same as a part has it (RaidBoardDark), as long as it says so.
var dark_told: Dictionary = {}
## Where dust and stones go.
var debris: RaidBoardDebris
## How far down in the street the camera is (0 to 1).
var low := 0.0
## What things are of their size on the map: smaller down in the street.
var bulk := 1.0:
	set(v):
		bulk = v
		jam.set_bulk(v)
var _meshes: Dictionary = {}


func _init(p_look: RaidBoardLookData) -> void:
	look = p_look
	name = "Props"
	debris = RaidBoardDebris.new(look)
	add_child(debris)
	walls = RaidBoardWalls.new(look, self)
	boxes = RaidBoardBoxes.new(look, self)
	jam = RaidBoardJam.new(look, self)
	arrows = RaidBoardArrows.new(look, self)
	for c: Node3D in [walls, boxes, jam, arrows]:
		add_child(c)


func open(p_model: RaidBoardModel, yard_cars: Array[Array] = []) -> void:
	_model = p_model
	debris.clear()
	for q: Dictionary in _signs.values():
		(q["node"] as Node).queue_free()
	_signs.clear()
	_darks.clear()
	dark_told.clear()
	told.clear()
	arrows.open(p_model)
	_lost.clear()
	walls.open(p_model)
	boxes.open(p_model)
	jam.open(p_model, yard_cars)


## No car is parked where a machine comes along one of `ways` (RaidBoardJam).
func clear_ways(ways: Array[PackedVector2Array], reach: float, anew: bool) -> void:
	jam.clear_ways(ways, reach, anew)


## Parked cars are not where one of `units` stands (RaidBoardJam).
func keep_off(units: PackedVector4Array) -> void:
	jam.keep_off(units)


## The headlights of the truck that rams a roadblock and of the cars that stand in a JAM (RaidBoardWalls, RaidBoardJam).
func headlights() -> PackedVector4Array:
	return walls.headlights + jam.headlights()


## Shows frame `f`, that came after `before`; `jump` with everything as it is, not as it comes.
func show_frame(f: Dictionary, before: Dictionary, jump: bool) -> void:
	_lies.clear()
	for t: Dictionary in f["traps"]:
		_lies.append(_model.corners[int(t["corner"])])
	for e: float in f["roadblocks"]:
		_lies.append(_model.middle(int(e))[0])
	var want := {}
	for z: Dictionary in f["jams"]:
		want["JAM %d" % int(z["at"])] = int(z["at"])
	jam.show_frame(f, jump)
	var darks := {}
	for z: Dictionary in f["dark"]:
		darks[int(z["at"])] = true
		want["DARK %d" % int(z["at"])] = int(z["at"])
		if not _darks.has(int(z["at"])):
			_darks[int(z["at"])] = ALL if jump else -look.hit_hold * look.spread_speed
	for n: int in _darks.keys():
		if not darks.has(n):
			_darks.erase(n)
	var turned := (f["units"] as Array).filter(func(u: Dictionary) -> bool: return int(u["back"]) > 0 and not u["out"])
	if not turned.is_empty():
		for key: String in _signs:
			if key.begins_with("ORDERS"):
				want[key] = int(key.get_slice(" ", 1))
		var stay := {}
		for t: Dictionary in f["traps"]:
			stay[int(t["corner"])] = true
		for t: Dictionary in before.get("traps", []):
			if t["kind"] == "ORDERS" and not stay.has(int(t["corner"])):
				want["ORDERS %d" % int(t["corner"])] = int(t["corner"])
	for key: String in want:
		if not _signs.has(key):
			_signs[key] = {"node": _put_sign(key.get_slice(" ", 0), want[key]), "at": want[key], "t": POP if jump else -look.hit_hold, "dying": false}
			_grow(_signs[key])
	for key: String in _signs:
		_signs[key]["dying"] = not want.has(key)
	_see_lost(turned, before, want.keys().any(func(key: String) -> bool: return key.begins_with("ORDERS")))
	arrows.lay(turned.filter(func(u: Dictionary) -> bool: return not _lost.has(int(u["id"]))))
	walls.show_frame(f, before, jump)
	boxes.show_frame(f, jump)


## The old traffic light stands at corner `n` before the JAM there goes off: dark.
func ready_lamp(n: int) -> void:
	if not _signs.has("JAM %d" % n):
		_signs["JAM %d" % n] = {"node": _put_sign("JAM", n), "at": n, "t": POP, "dying": false}
		_grow(_signs["JAM %d" % n])


## How far (metres) the BLACKOUT of corner `n` has run.
func dark_front(n: int) -> float:
	return float(dark_told.get(n, _darks.get(n, ALL)))


## A part is done with the dark of corner `n`: all of it is there.
func dark_done(n: int) -> void:
	dark_told.erase(n)
	if _darks.has(n):
		_darks[n] = ALL


## The signs at this corner are not seen from the street: they would stand before what happens there. -1: none.
var unseen := -1


## Moves everything on; `near` = how close the camera is (0 the map, 1 the street).
func advance(delta: float, near: float) -> void:
	for n: int in _darks:
		_darks[n] = float(_darks[n]) + delta * look.spread_speed * look.dark_speed
	for key: String in _signs.keys():
		var q: Dictionary = _signs[key]
		q["t"] = clampf(float(q["t"]) + (-delta if q["dying"] else delta), -look.hit_hold, POP)
		_grow(q)
		(q["node"] as Node3D).visible = near < 0.3 or int(q["at"]) != unseen
		if q["dying"] and float(q["t"]) <= 0.0:
			(q["node"] as Node).queue_free()
			_signs.erase(key)
	jam.advance(delta)
	walls.advance(delta, near)
	arrows.advance()
	boxes.advance(delta)
	debris.advance(delta)


## A sign is as tall as its time says; it overshoots a little.
func _grow(q: Dictionary) -> void:
	var s := maxf(0.0, float(q["t"]) / POP)
	if String((q["node"] as Node).name).begins_with("JAM"):
		((q["node"] as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter(&"sign_color", jam.lamp(int(q["at"])))
	_lean(q["node"], int(q["at"]), maxf(0.01, s * (1.0 + 0.35 * sin(s * PI))), told.get(String((q["node"] as Node).name), {}))


## City point `p` in the world, `y` metres up.
func world(p: Vector2, y: float = 0.0) -> Vector3:
	return Vector3(p.x, y, p.y) * look.metre


## The signs that stand and stay ("KIND corner").
func sign_names() -> Array:
	return _signs.keys().filter(func(key: String) -> bool: return not _signs[key]["dying"])


## The corners (world) of each sign that stands, as large as it is once it is up.
func sign_boxes() -> Array[PackedVector3Array]:
	var out: Array[PackedVector3Array] = []
	for key: String in sign_names():
		var q: Dictionary = _signs[key]
		var node := q["node"] as MeshInstance3D
		_lean(node, int(q["at"]), 1.0)
		var box := node.mesh.get_aabb()
		var pts := PackedVector3Array()
		for i in 8:
			pts.append(node.transform * box.get_endpoint(i))
		out.append(pts)
		_grow(q)
	return out


## Where sign `called` (its node's name) stands in the world; INF: there is none.
func sign_at(called: String) -> Vector3:
	for q: Dictionary in _signs.values():
		if String((q["node"] as Node).name) == called:
			return (q["node"] as Node3D).position
	return Vector3.INF


# --- signs ---------------------------------------------------------------------------------

## What trap `kind` has got hold of at corner `n`, beside the way: a traffic light, a road board, a transformer.
func _put_sign(kind: String, n: int) -> MeshInstance3D:
	var node := model_of(self, "%s%d" % [kind, n], kind, SIGNS[kind], look.prop_high)
	(node.material_override as ShaderMaterial).set_shader_parameter(&"wear", 0.8)
	(node.material_override as ShaderMaterial).set_shader_parameter(&"stain", look.rust.darkened(0.35))
	if kind == "JAM":
		(node.material_override as ShaderMaterial).set_shader_parameter(&"paint_all", look.old_paint)
	(node.material_override as ShaderMaterial).set_shader_parameter(&"sign_color", look.enemy if kind == "JAM" else look.trap_color(kind))
	node.set_meta("side", _side_of(n))
	return node


## Who of `turned` has just turned round while none of our signs stood (`signs`): a BLACKOUT did it.
func _see_lost(turned: Array, before: Dictionary, signs: bool) -> void:
	var now := {}
	for u: Dictionary in turned:
		var id := int(u["id"])
		if _lost.has(id):
			now[id] = true
		elif not signs and (before.get("units", []) as Array).any(func(w: Dictionary) -> bool: return int(w["id"]) == id and int(w["back"]) <= 0):
			now[id] = true
	_lost = now


## On which side of corner `n` a new sign stands on the map: where it always does (1), or on the other (-1) when it would stand before one that
## is there and has room there.
func _side_of(n: int) -> float:
	var out := 1.0
	var most := -1.0
	var across := Vector2(facing.x.x, facing.x.z).normalized()
	for side: float in [1.0, -1.0]:
		var at := _model.corners[n] + Vector2(facing.x.x, facing.x.z) * look.prop_side * side
		var room := INF
		for q: Dictionary in _signs.values():
			if not q["dying"]:
				var off := at - _model.corners[int(q["at"])] - Vector2(facing.x.x, facing.x.z) * look.prop_side * float((q["node"] as Node).get_meta("side"))
				room = minf(room, maxf(absf(off.dot(across)) / SIGN_ROOM.x, absf(off.cross(across)) / SIGN_ROOM.y))
		var mid := at + Vector2.UP * look.prop_high * 0.5  # it stands up from there
		for p in _lies:
			room = minf(room, maxf(absf((mid - p).dot(across)) / THING_ROOM.x, absf((mid - p).cross(across)) / THING_ROOM.y))
		if room >= look.prop_high:
			return side
		if room > most:
			most = room
			out = side
	return out


## Sign `node` stands by corner `n`, turned to the camera, `tall` of its height.
func _lean(node: Node3D, n: int, tall: float, says: Dictionary = {}) -> void:
	var upright := Basis(facing.x, Vector3.UP, facing.x.cross(Vector3.UP))
	var turned := upright.get_rotation_quaternion().slerp(facing.get_rotation_quaternion(), SIGN_UP) * Quaternion(Vector3.UP, SIGN_TURN)
	if low > 0.0:
		turned = turned.slerp(upright.get_rotation_quaternion() * Quaternion(Vector3.UP, SIGN_TURN), low)  # in the street it stands
	var share := lerpf(bulk * bulk, minf(bulk * bulk, look.low_sign), low) * lerpf(1.0, says.get("big", 1.0), low)
	((node as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter(&"flash", float(says.get("flash", 0.0)))
	node.basis = Basis(turned).scaled(Vector3.ONE * tall * look.prop_high * share * look.metre)
	node.position = world(_model.corners[n]) + facing.x * lerpf(look.prop_side * share * float(node.get_meta("side", 1.0)), -look.road_half * float(says.get("kerb", KERB)), low) * look.metre + ahead()


# --- the way back --------------------------------------------------------------------------

# --- for the parts ----------------------------------------------------------------------------

## The middle of street `e` in the world.
func at_street(e: int) -> Vector3:
	return world(_model.middle(e)[0]) + ahead()


## How far before its spot a thing is drawn: on the map towards the camera, in the street not at all; it stands on the road.
func ahead() -> Vector3:
	return facing.z * IN_FRONT * (1.0 - low) + Vector3.UP * RaidBoardFigures.ROAD * look.metre * low


## A model of `scene` (kept as `key`) that is one piece, a child of `under`, `high` metres to a length of 1 on it.
func model_of(under: Node3D, called: String, key: String, scene: PackedScene, high: float) -> MeshInstance3D:
	if not _meshes.has(key):
		_meshes[key] = RaidBoardDebris.mesh_of(scene)
	var node := MeshInstance3D.new()
	node.name = called
	node.mesh = _meshes[key]
	node.material_override = RaidBoardParts.skin(high * look.metre, ORDER, true)
	under.add_child(node)
	return node


## How a thing lies across street `e`: never edge on to the camera, and leaning to it.
func over_street(e: int) -> Basis:
	var d := _model.middle(e)[1]
	var across := Vector3(-d.y, 0, d.x)
	if across.dot(facing.x) < 0.0:
		across = -across
	across = across.lerp(facing.x, 0.35 if absf(across.dot(facing.x)) > 0.5 else 0.85).normalized()
	var upright := Basis(across, Vector3.UP, across.cross(Vector3.UP))
	return Basis(Quaternion(across, -deg_to_rad(look.pitch_deg) * 0.4 * (1.0 - low))) * upright
