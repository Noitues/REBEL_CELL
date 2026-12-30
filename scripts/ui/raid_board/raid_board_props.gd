class_name RaidBoardProps
extends Node3D
## What the traps that do not spread put into the city: a JAM's lights and the traffic it piles up, FALSE ORDERS' sign
## and the arrows down the way back, the BLACKOUT's dead mains, and the roadblocks as real barricades. Each object wears
## its sticker's glyph as its light, as the units wear their symbols. View only: it shows the frame it is given.

const CAR := preload("res://shaders/raid_board/raid_car.gdshader")
const SEDAN := preload("res://assets/raid/props/traffic.glb")
const WALL := preload("res://assets/raid/props/roadblock.glb")
## Stones a blow at a roadblock throws.
const RAM_STONES := 5
const SIGNS := {"JAM": preload("res://assets/raid/props/sign_jam.glb"), "ORDERS": preload("res://assets/raid/props/sign_orders.glb"), "DARK": preload("res://assets/raid/props/sign_dark.glb")}
## How far a sign leans back to the camera (0: upright, 1: flat to it) and turns to show its side (radians).
const SIGN_UP := 0.35
const SIGN_TURN := 0.38
## Parked cars: how far from a corner they begin (metres), and the share of places that are taken.
const PARK_FROM := 52.0
const PARKED := 0.45
## They stand this far out from the middle of the street, in shares of road_lane: a TRUCK gets by.
const KERBSIDE := 0.98
const BOX := preload("res://assets/raid/props/container.glb")
const ARROW := preload("res://shaders/raid_board/raid_arrow.gdshader")
const ORDER := 3
const SHADE := preload("res://shaders/raid_board/raid_pool.gdshader")
const IN_FRONT := 30.0
## Seconds a prop takes to come up or go.
const POP := 0.3
const ALL := 100000.0
## How far cars are drawn before the low roofs beside their street, seen from the map (world units).
const OVER := 6.0
const LANE := 7.0
## Of the cars in a JAM this many have their headlights on, which shine this far (1 = a unit's torch; squared).
const HEADLIGHTS := 8
const CAR_LIGHT := 0.72
## From close a jam's lanes are full this far (shares of jam_queue).
const QUEUE := 0.7
## A sign stands on the pavement of its corner, this many half roads from the middle.
const KERB := 1.3
## A container's one bounce: seconds, metres.
## How many places parked cars keep clear of (as in raid_car.gdshader).
const KEPT := 12
const ARROWS_OVER := 60.0
## Headlights reach so far (share) when the first cars stand, and their full way after the jam has run this much further (metres).
const LAMP_LEAST := 0.55
const LAMPS_COME := 160.0
const HOP := 0.16
const HOP_HIGH := 2.5

var look: RaidBoardLookData
var facing := Basis.IDENTITY
var _model: RaidBoardModel
var _signs: Dictionary = {}  # "KIND corner" -> {node, t, dying}
var _cars: Dictionary = {}  # corner -> {node, mat, front, dying, left}
var _darks: Dictionary = {}  # corner -> metres it has run
var _arrows: MeshInstance3D
## Where the units that were sent back stand (id -> city metres): their arrows start under them.
var stands: Dictionary = {}
var _walls: Dictionary = {}  # street -> MeshInstance3D
var _blows: Dictionary = {}  # street -> the way of the blow that breaks its roadblock (world)
var _due: Dictionary = {}  # street -> seconds until its roadblock breaks
var _rammed: Dictionary = {}  # street -> the way it is shoved
var _boxes: Dictionary = {}  # street -> {node, t: seconds until it is down, less than 0 when it is}
## Where dust and stones go.
var debris: RaidBoardDebris
## How far down in the street the camera is (0 to 1).
var low := 0.0
## What things are of their size on the map: smaller down in the street.
var bulk := 1.0:
	set(v):
		bulk = v
		if _parked != null:
			_parked.visible = v < 0.99
			(_parked.material_override as ShaderMaterial).set_shader_parameter(&"bulk", v)
var _parked: MultiMeshInstance3D
var _meshes: Dictionary = {}
var _t := 0.0


func _init(p_look: RaidBoardLookData) -> void:
	look = p_look
	name = "Props"
	debris = RaidBoardDebris.new(look)
	add_child(debris)


func open(p_model: RaidBoardModel, yard_cars: Array[Array] = []) -> void:
	_model = p_model
	debris.clear()
	for c in get_children():
		if c != debris:
			c.queue_free()
	for d: Dictionary in [_signs, _cars, _darks, _walls, _rammed, _boxes, _due]:
		d.clear()
	_arrows = null
	_park(yard_cars)


## Shows frame `f`, that came after `before`; `jump` with everything as it is, not as it comes.
func show_frame(f: Dictionary, before: Dictionary, jump: bool) -> void:
	var want := {}
	var jams := {}
	for z: Dictionary in f["jams"]:
		jams[int(z["at"])] = true
		want["JAM %d" % int(z["at"])] = int(z["at"])
		if not _cars.has(int(z["at"])):
			_cars[int(z["at"])] = pile(z, jump)
	for n: int in _cars:
		_cars[n]["dying"] = not jams.has(n)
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
	_lay_arrows(turned)
	_wall_news(f, before, jump)
	_box_news(f, jump)


## Parked cars are not where a jam stands, nor where a unit does (`units`: world x, z, reach; at most KEPT of both).
func keep_off(units: PackedVector4Array) -> void:
	if _parked == null:
		return
	var out := PackedVector4Array()
	for n: int in _cars:
		var at := _model.corners[n] * look.metre
		out.append(Vector4(at.x, at.y, look.jam_queue * QUEUE * look.metre, 0.0))
	for e: int in _boxes:
		var at := at_street(e)
		out.append(Vector4(at.x, at.z, look.box_size.x * 0.75 * bulk * look.metre, 0.0))
	for u in units:
		if u.z > 0.0:
			out.append(u)
	out.resize(KEPT)
	(_parked.material_override as ShaderMaterial).set_shader_parameter(&"kept_off", out)


## How far (metres) the BLACKOUT of corner `n` has run.
func dark_front(n: int) -> float:
	return float(_darks.get(n, ALL))


## No car is parked where a machine comes along one of `ways` (city metres), nearer to it than `reach`. `anew` = those that were cleared before are back.
func clear_ways(ways: Array[PackedVector2Array], reach: float, anew: bool) -> void:
	if _parked == null:
		return
	var mm := _parked.multimesh
	for i in mm.instance_count:
		var was := mm.get_instance_custom_data(i)
		var gone := was.a > 0.5 and not anew
		var there := mm.get_instance_transform(i).origin / look.metre
		var p := Vector2(there.x, there.z)
		for way in ways:
			for k in way.size() - 1:
				if not gone and Geometry2D.get_closest_point_to_segment(p, way[k], way[k + 1]).distance_to(p) < reach:
					gone = true
		was.a = 1.0 if gone else 0.0
		mm.set_instance_custom_data(i, was)


## The headlights of the cars that stand in a JAM: world x, z and the way they shine, each.
func headlights() -> PackedVector4Array:
	var out := PackedVector4Array()
	for q: Dictionary in _cars.values():
		if not q["dying"] and float(q["front"]) > look.car_step * 3.0:
			var on := lerpf(LAMP_LEAST, 1.0, smoothstep(0.0, LAMPS_COME, float(q["front"]) - look.car_step * 3.0))  # they do not all light at once
			for l: Vector4 in q["shine"]:
				out.append(Vector4(l.x, l.y, l.z * on, l.w * on))
	return out


## Moves everything on; `near` = how close the camera is (0 the map, 1 the street).
func advance(delta: float, near: float) -> void:
	_t += delta
	for n: int in _darks:
		_darks[n] = float(_darks[n]) + delta * look.spread_speed * look.dark_speed
	for key: String in _signs.keys():
		var q: Dictionary = _signs[key]
		q["t"] = clampf(float(q["t"]) + (-delta if q["dying"] else delta), -look.hit_hold, POP)
		_grow(q)
		if q["dying"] and float(q["t"]) <= 0.0:
			(q["node"] as Node).queue_free()
			_signs.erase(key)
	for n: int in _cars.keys():
		var q: Dictionary = _cars[n]
		q["front"] = float(q["front"]) + delta * look.spread_speed
		(q["mat"] as ShaderMaterial).set_shader_parameter(&"front", q["front"])
		(q["mat"] as ShaderMaterial).set_shader_parameter(&"bulk", bulk)
		(q["mat"] as ShaderMaterial).set_shader_parameter(&"over", lerpf(OVER, 0.4, low))  # down there roofs do hide it
		if q["dying"]:
			q["left"] = float(q["left"]) - delta
			(q["mat"] as ShaderMaterial).set_shader_parameter(&"gone", 1.0 - clampf(float(q["left"]) / POP, 0.0, 1.0))
			if float(q["left"]) <= 0.0:
				(q["node"] as Node).queue_free()
				_cars.erase(n)
	for e: int in _due.keys():
		_due[e] -= delta
		if float(_due[e]) <= 0.0:
			_due.erase(e)
			_burst(e)
			(_walls[e] as Node).queue_free()
			_walls.erase(e)
	for e: int in _walls:
		var w: MeshInstance3D = _walls[e]
		w.visible = near > 0.01
		w.scale = Vector3.ONE * maxf(0.01, near) * look.wall_high * bulk * look.metre
		w.position = at_street(e)
		if _rammed.has(e) and not Settings.reduce_motion:
			var beat := fmod(_t, look.ram_seconds)
			var shove := exp(-beat * 9.0)
			w.position += (_rammed[e] as Vector3) * look.ram_shove * look.metre * shove + facing.x * sin(_t * 46.0) * 0.5 * shove
			w.position.y += 2.0 * look.metre * shove
			if beat < delta and near > 0.5:  # a blow: its stones and dust
				debris.throw(at_street(e), RAM_STONES, "RAM")
				debris.dust(at_street(e), 0.1)
	if _arrows != null:
		(_arrows.material_override as ShaderMaterial).set_shader_parameter(&"over", _arrow_over())
	for e: int in _boxes:
		_fall(e, delta)
	debris.advance(delta)


## A sign is as tall as its time says; it overshoots a little.
func _grow(q: Dictionary) -> void:
	var s := maxf(0.0, float(q["t"]) / POP)
	_lean(q["node"], int(q["at"]), maxf(0.01, s * (1.0 + 0.35 * sin(s * PI))))


func _world(p: Vector2, y: float = 0.0) -> Vector3:
	return Vector3(p.x, y, p.y) * look.metre


# --- signs ---------------------------------------------------------------------------------

## What trap `kind` has got hold of at corner `n`, beside the way: a traffic light, a road board, a transformer.
func _put_sign(kind: String, n: int) -> MeshInstance3D:
	var node := _model_of("%s%d" % [kind, n], kind, SIGNS[kind], look.prop_high)
	(node.material_override as ShaderMaterial).set_shader_parameter(&"wear", 0.8)
	(node.material_override as ShaderMaterial).set_shader_parameter(&"stain", look.rust.darkened(0.35))
	if kind == "JAM":
		(node.material_override as ShaderMaterial).set_shader_parameter(&"paint_all", look.old_paint)
	(node.material_override as ShaderMaterial).set_shader_parameter(&"sign_color", look.enemy if kind == "JAM" else look.trap_color(kind))
	return node


## Sign `node` stands by corner `n`, turned to the camera, `tall` of its height.
func _lean(node: Node3D, n: int, tall: float) -> void:
	var upright := Basis(facing.x, Vector3.UP, facing.x.cross(Vector3.UP))
	var turned := upright.get_rotation_quaternion().slerp(facing.get_rotation_quaternion(), SIGN_UP) * Quaternion(Vector3.UP, SIGN_TURN)
	if low > 0.0:
		turned = turned.slerp(upright.get_rotation_quaternion() * Quaternion(Vector3.UP, SIGN_TURN), low)  # in the street it stands
	var share := lerpf(bulk * bulk, minf(bulk * bulk, look.low_sign), low)
	node.basis = Basis(turned).scaled(Vector3.ONE * tall * look.prop_high * share * look.metre)
	node.position = _world(_model.corners[n]) + facing.x * lerpf(look.prop_side * share, -look.road_half * KERB, low) * look.metre + _ahead()


# --- traffic -------------------------------------------------------------------------------

## The cars a JAM piles up: a knot on its corners and queues down every street that meets there.
func pile(z: Dictionary, jump: bool) -> Dictionary:
	var spots: Array[Array] = []  # place, way it came, metres it came
	for n: float in z["area"]:
		var at := _model.corners[int(n)]
		for i in 5:
			var turn := i * 2.4 + 0.5
			spots.append([at + Vector2.RIGHT.rotated(turn) * (0.0 if i == 0 else look.car_step * 0.85), Vector2.RIGHT.rotated(turn * 1.7), 20.0])
		for s in (_model.data["streets"] as Array).size():
			var q: Dictionary = _model.data["streets"][s]
			if int(q["a"]) != int(n) and int(q["b"]) != int(n):
				continue
			var line := _model.course(s).duplicate()
			if int(q["b"]) == int(n):
				line.reverse()
			var most := minf(look.jam_queue, PencilShapes.length_of(line) * 0.8)
			var gone := look.car_step * 1.5
			while gone < most:
				var part := PencilShapes.trim(line, gone, gone + 1.0)
				if part.size() > 1:
					var d := (part[part.size() - 1] - part[0]).normalized()
					var side := LANE if spots.size() % 2 == 0 else -LANE
					spots.append([part[0] + d.orthogonal() * side, -d.rotated((RaidBoardEffects.luck(spots.size()) - 0.5) * 0.5), gone])
				gone += look.car_step * (0.8 + 0.4 * RaidBoardEffects.luck(spots.size() + 60))
	if not _meshes.has("car"):
		_meshes["car"] = RaidBoardDebris.mesh_of(SEDAN)
	var afar := spots.size()  # those show on the map; from close they are small, so others stand bumper to bumper
	for n: float in z["area"]:
		_gridlock(int(n), spots)
	var shine := PackedVector4Array()
	for i in range(afar, mini(afar + HEADLIGHTS, spots.size())):
		var d: Vector2 = spots[i][1] * CAR_LIGHT
		var nose: Vector2 = spots[i][0] + spots[i][1] * look.car_long * 0.2
		shine.append(Vector4(nose.x * look.metre, nose.y * look.metre, d.x, d.y))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _meshes["car"]
	mm.instance_count = spots.size()
	for i in spots.size():
		var d: Vector2 = spots[i][1]
		mm.set_instance_transform(i, Transform3D(Basis(Vector3(d.y, 0, -d.x), Vector3.UP, Vector3(d.x, 0, d.y)).scaled(Vector3.ONE * look.car_long * look.metre), _world(spots[i][0], 1.4)))
		mm.set_instance_custom_data(i, Color(spots[i][2], RaidBoardEffects.luck(i + 7), 1.0 if i < afar else 2.0, 0))
	var mat := ShaderMaterial.new()
	mat.shader = CAR
	mat.render_priority = ORDER
	mat.set_shader_parameter(&"hazard", look.jam)
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = mat
	node.custom_aabb = AABB(Vector3.ONE * -2000.0, Vector3.ONE * 4000.0)
	add_child(node)
	return {"node": node, "mat": mat, "shine": shine, "front": ALL if jump else -look.hit_hold * look.spread_speed, "dying": false, "left": POP}


## The jam at corner `n` as it is from close, added to `spots` as pile() has them: four that met in the middle, and full lanes behind them.
func _gridlock(n: int, spots: Array[Array]) -> void:
	var at := _model.corners[n]
	var long := look.car_long * look.low_bulk
	var from := spots.size()
	for i in 4:
		var turn := i * TAU / 4.0 + 0.35 + 0.5 * RaidBoardEffects.luck(i + n)
		spots.append([at + Vector2.RIGHT.rotated(turn) * long * 1.0, -Vector2.RIGHT.rotated(turn + 0.45), 20.0])
	for s in (_model.data["streets"] as Array).size():
		var q: Dictionary = _model.data["streets"][s]
		if (int(q["a"]) != n and int(q["b"]) != n) or q["kind"] == "tunnel":
			continue
		var line := _model.course(s).duplicate()
		if int(q["b"]) == n:
			line.reverse()
		for side: float in [-1.0, 1.0]:
			var gone := look.road_lane + long * lerpf(0.8, 1.2, RaidBoardEffects.luck(spots.size() + 11))
			while gone < minf(look.jam_queue * QUEUE, PencilShapes.length_of(line) * 0.8):
				var part := PencilShapes.trim(line, gone, gone + 1.0)
				var d := (part[part.size() - 1] - part[0]).normalized() if part.size() > 1 else Vector2.ZERO
				var there := part[0] + d.orthogonal() * side * look.road_lane * 0.45 if part.size() > 1 else Vector2.INF
				if d != Vector2.ZERO and spots.slice(from).all(func(o: Array) -> bool: return (o[0] as Vector2).distance_to(there) > long):  # none in another
					spots.append([there, -d.rotated((RaidBoardEffects.luck(spots.size()) - 0.5) * 0.4) * (1.0 if side < 0.0 else -1.0), gone if side < 0.0 else look.jam_queue - gone])  # who leaves stopped first at the far end
				gone += long * lerpf(1.12, 1.5, RaidBoardEffects.luck(spots.size() + 60))


## Cars that stand at the kerbs of the raid's streets and at `yards` ([city point, the way it faces] each), seen in the close look only.
func _park(yards: Array[Array]) -> void:
	var spots: Array[Transform3D] = []
	for q in yards:
		var d: Vector2 = q[1]
		spots.append(Transform3D(Basis(Vector3(d.y, 0, -d.x), Vector3.UP, Vector3(d.x, 0, d.y)).scaled(Vector3.ONE * look.car_long * look.metre), _world(q[0], 1.4)))
	for s in (_model.data["streets"] as Array).size():
		if _model.data["streets"][s]["kind"] == "tunnel":
			continue
		var line := _model.course(s)
		var long := PencilShapes.length_of(line)
		var at := PARK_FROM
		while at < long - PARK_FROM:
			var n := spots.size() * 3 + s * 7
			var part := PencilShapes.trim(line, at, at + 1.0)
			if part.size() > 1 and RaidBoardEffects.luck(n) < PARKED:
				var d := (part[part.size() - 1] - part[0]).normalized() * (1.0 if RaidBoardEffects.luck(n + 1) < 0.5 else -1.0)
				spots.append(Transform3D(Basis(Vector3(d.y, 0, -d.x), Vector3.UP, Vector3(d.x, 0, d.y)).scaled(Vector3.ONE * look.car_long * look.metre), _world(part[0] - d.orthogonal() * look.road_lane * KERBSIDE, 1.4)))
				at += look.car_step * 0.3
			at += look.car_step * (0.4 + RaidBoardEffects.luck(n + 2))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = RaidBoardDebris.mesh_of(SEDAN)
	mm.instance_count = spots.size()
	for i in spots.size():
		mm.set_instance_transform(i, spots[i])
		var there := 0.0  # no way to come
		mm.set_instance_custom_data(i, Color(there, RaidBoardEffects.luck(i + 7), 0, 0))
	var mat := ShaderMaterial.new()
	mat.shader = CAR
	mat.render_priority = ORDER - 2
	mat.set_shader_parameter(&"hazard", look.asphalt)
	mat.set_shader_parameter(&"front", ALL)
	mat.set_shader_parameter(&"lit", 0.0)
	mat.set_shader_parameter(&"over", 0.0)
	_parked = MultiMeshInstance3D.new()
	_parked.multimesh = mm
	_parked.material_override = mat
	_parked.custom_aabb = AABB(Vector3.ONE * -2000.0, Vector3.ONE * 4000.0)
	_parked.visible = false
	add_child(_parked)


# --- the way back --------------------------------------------------------------------------

## Lit arrows down the streets the `turned` units go back by.
func _lay_arrows(turned: Array) -> void:
	if _arrows != null:
		_arrows.queue_free()
		_arrows = null
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var done := {}
	for u: Dictionary in turned:
		var way: Array = [u["corner"]] + (u.get("way_back", []) as Array)
		var gone := 0.0
		for k in range(1, way.size()):
			var line := _model.path([way[k - 1], way[k]])
			var from: Vector2 = stands.get(int(u["id"]), line[0]) if k == 1 else line[0]
			if from.distance_to(line[0]) > 1.0 and Geometry2D.get_closest_point_to_segment(from, line[0], line[1]).distance_to(from) > look.road_half:
				line.insert(0, from)  # beside its corner: by the corner, then on
			var long := PencilShapes.length_of(line)
			var key := "%d %d" % [int(way[k - 1]), int(way[k])]
			if not done.has(key):
				done[key] = true
				var s := look.arrow_step * 0.25
				while s < long - 2.0:
					var part := PencilShapes.trim(line, s, s + 2.0)
					if part.size() > 1:
						arrow(st, part[0], (part[part.size() - 1] - part[0]).normalized(), gone + s)
					s += look.arrow_step
			gone += long
	if done.is_empty():
		return
	_arrows = MeshInstance3D.new()
	_arrows.mesh = st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = ARROW
	mat.render_priority = ORDER - 1
	mat.set_shader_parameter(&"tone", look.orders)
	mat.set_shader_parameter(&"over", _arrow_over())
	_arrows.material_override = mat
	add_child(_arrows)


## How far before the city the arrows are drawn: on the map nothing hides them, down there the highway above them does.
func _arrow_over() -> float:
	return ARROWS_OVER * smoothstep(0.75, 1.0, 1.0 - low)


func arrow(st: SurfaceTool, at: Vector2, d: Vector2, gone: float) -> void:
	var n := d.orthogonal()
	var a := look.arrow_big
	for side: float in [-1.0, 1.0]:
		var q := [at + d * a * 0.5, at + d * a * 0.1, at - d * a * 0.5 + n * side * a * 0.62, at - d * a * 0.1 + n * side * a * 0.62]
		for i: int in [0, 1, 2, 0, 2, 3]:
			st.set_uv(Vector2(gone, 0))
			st.add_vertex(_world(q[i], 1.7))


# --- roadblocks ----------------------------------------------------------------------------

func at_street(e: int) -> Vector3:
	return _world(_model.middle(e)[0]) + _ahead()


## How far before its spot a thing is drawn: on the map towards the camera, in the street not at all; it stands on the road.
func _ahead() -> Vector3:
	return facing.z * IN_FRONT * (1.0 - low) + Vector3.UP * RaidBoardFigures.ROAD * look.metre * low


func _wall_news(f: Dictionary, before: Dictionary, jump: bool) -> void:
	var stands := {}
	for e: float in f["roadblocks"]:
		if (_model.data["steel"] as Array).has(e):
			continue  # a gate, not a roadblock
		stands[int(e)] = true
		if not _walls.has(int(e)):
			_walls[int(e)] = _barricade(int(e))
	_rammed.clear()
	for u: Dictionary in f["units"]:
		if int(u["smash"]) >= 0 and not u["out"]:
			var way := _model.middle(int(u["smash"]))[0] - _model.corners[int(u["corner"])]
			_rammed[int(u["smash"])] = Vector3(way.x, 0, way.y).normalized()
	for e: int in _walls.keys():
		if stands.has(e):
			continue
		if not jump and (before.get("units", []) as Array).any(func(u: Dictionary) -> bool: return int(u["smash"]) == e):
			_due[e] = look.ram_charge  # it stands until the last blow lands
			for u: Dictionary in before["units"]:
				if int(u["smash"]) == e:
					var way := _model.middle(e)[0] - _model.corners[int(u["corner"])]
					_blows[e] = Vector3(way.x, 0, way.y).normalized()
			continue
		(_walls[e] as Node).queue_free()
		_walls.erase(e)
		_due.erase(e)


## The barricade of street `e`: concrete barriers with what is left of their hazard paint, and lamps on them.
func _barricade(e: int) -> MeshInstance3D:
	var node := _model_of("Wall%d" % e, "wall", WALL, look.wall_high)
	node.basis = over_street(e).scaled(Vector3.ONE * look.wall_high * look.metre)
	(node.material_override as ShaderMaterial).set_shader_parameter(&"blink", 1.0)
	(node.material_override as ShaderMaterial).set_shader_parameter(&"stain", look.asphalt.lightened(0.2))
	node.visible = false
	return node


## A model that is one piece, `high` metres to a length of 1 on it.
func _model_of(called: String, key: String, scene: PackedScene, high: float) -> MeshInstance3D:
	if not _meshes.has(key):
		_meshes[key] = RaidBoardDebris.mesh_of(scene)
	var node := MeshInstance3D.new()
	node.name = called
	node.mesh = _meshes[key]
	node.material_override = RaidBoardParts.skin(high * look.metre, ORDER, true)
	add_child(node)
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


# --- containers ----------------------------------------------------------------------------

## The containers of frame `f` that are not in the street yet come down, one after another: the first is the one that was dropped.
func _box_news(f: Dictionary, jump: bool) -> void:
	var late := 0
	var there := {}
	for q: float in f["containers"]:
		var e := int(q)
		there[e] = true
		if _boxes.has(e):
			continue
		_boxes[e] = {"node": _container(e), "t": 0.0 if jump else look.drop_seconds + look.drop_next * late}
		late += 1
		if jump:
			debris.crack(e, _world(_model.middle(e)[0]), true)
		_fall(e, 0.0)
	for e: int in _boxes.keys():
		if not there.has(e):
			(_boxes[e]["node"] as Node).queue_free()
			_lift_shade(_boxes[e])
			debris.heal(e)
			_boxes.erase(e)


## Container `e` falls on; it bounces once and throws up stones.
func _fall(e: int, delta: float) -> void:
	var q: Dictionary = _boxes[e]
	var was: float = q["t"]
	q["t"] = was - delta
	var up := clampf(q["t"] / look.drop_seconds, 0.0, 1.0)
	var node: Node3D = q["node"]
	var hop := clampf(-float(q["t"]) / HOP, 0.0, 1.0)
	node.visible = float(q["t"]) <= look.drop_seconds
	var tilt := Basis(Vector3(1.0, 0.0, 0.5).normalized(), look.box_tilt * (hop if up <= 0.0 else -0.6))
	node.basis = (tilt * _box_way(e)).scaled(Vector3.ONE * look.box_size.y * bulk * look.metre)
	node.position = at_street(e) + Vector3.UP * look.metre * (look.drop_high * (1.0 - (1.0 - up) * (1.0 - up)) + HOP_HIGH * sin(PI * hop) - look.box_size.y * bulk * look.box_sunk * float(up <= 0.0))
	if up > 0.0 and node.visible:
		if not q.has("shade"):
			q["shade"] = _shade_of(e)
		var grown := (1.0 - up) * (1.0 - up)  # it gathers as the container comes near
		var shade: MeshInstance3D = q["shade"]
		shade.scale = Vector3(look.box_size.x, 1.0, look.box_size.x * 0.6) * lerpf(0.5, 1.15, grown) * bulk * look.metre
		(shade.material_override as ShaderMaterial).set_shader_parameter(&"shade", lerpf(0.25, 0.85, grown))
	else:
		if not q.has("shade"):
			q["shade"] = _shade_of(e)
		var under: MeshInstance3D = q["shade"]  # it stands in its own shadow
		under.scale = Vector3(look.box_size.x, 1.0, look.box_size.x * 0.62) * 0.95 * bulk * look.metre
		(under.material_override as ShaderMaterial).set_shader_parameter(&"shade", 0.9 * float(node.visible))
	if was > 0.0 and up <= 0.0:
		var at := at_street(e)
		debris.crack(e, _world(_model.middle(e)[0]), false)
		debris.flash(_world(_model.middle(e)[0]), 1.0)
		debris.throw(at, look.chunks, "BOX")
		debris.dust(at)


## The shadow on the street under a container that is still in the air.
func _shade_of(e: int) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var flat := PlaneMesh.new()
	flat.size = Vector2.ONE * 2.0
	node.mesh = flat
	var mat := ShaderMaterial.new()
	mat.shader = SHADE
	mat.render_priority = ORDER - 1
	mat.set_shader_parameter(&"strength", 0.0)
	mat.set_shader_parameter(&"span", 0.56)
	node.material_override = mat
	node.position = at_street(e)
	var across := over_street(e).x
	node.rotation.y = atan2(-across.z, across.x)
	add_child(node)
	return node


func _lift_shade(q: Dictionary) -> void:
	if q.has("shade"):
		(q["shade"] as Node).queue_free()
		q.erase("shade")


## A steel container that has seen some use. It lies askew over street `e`.
func _container(e: int) -> MeshInstance3D:
	var node := _model_of("Container%d" % e, "box", BOX, look.box_size.y)
	(node.material_override as ShaderMaterial).set_shader_parameter(&"wear", 0.75)
	(node.material_override as ShaderMaterial).set_shader_parameter(&"paint_all", look.box_paint)
	(node.material_override as ShaderMaterial).set_shader_parameter(&"stain", look.rust)
	return node


## How it lies: askew, and flat on the street once the camera is down there.
func _box_way(e: int) -> Basis:
	return over_street(e) * Basis.from_euler(Vector3(0, look.box_askew * (1.0 if e % 2 == 0 else -1.0), 0.03))


## What stands in street `e` bursts: slabs, steel, stones and dust.
func _burst(e: int) -> void:
	var way: Vector3 = _blows.get(e, Vector3.ZERO)
	debris.throw(at_street(e), look.chunks, "WALL", way)
	debris.flash(at_street(e), 0.6)
	debris.sparks(at_street(e) - way * look.wall_high * bulk * look.metre * 0.3, 16, way)
	debris.dust(at_street(e) + way * look.wall_high * bulk * look.metre, 1.0)
