class_name RaidBoardFigures
extends Node3D
## The units as models, for when the camera is close: Solace's machines in worn ivory plate, after
## docs/art_reference/raid/gemini_target/units.jpg. Each wears its map symbol as a red light built into its armour, and goes the way it
## faces. Built by tools/art_pipeline/raid/build_raid_units.py, a trooper 1 high, in parts that RaidBoardPoses moves. View only: the
## marks say who stands where.

const BODY := preload("res://shaders/raid_board/raid_body.gdshader")
const INK := preload("res://shaders/raid_board/raid_body_ink.gdshader")
const BEAM := preload("res://shaders/raid_board/raid_beam.gdshader")
const POOL := preload("res://shaders/raid_board/raid_pool.gdshader")
## A model is drawn this far (world units) towards the camera: the roofs before it do not hide it.
const IN_FRONT := 60.0
const MODELS := {
	"SCOUT": preload("res://assets/raid/units/scout.glb"),
	"TROOPER": preload("res://assets/raid/units/trooper.glb"),
	"BIKE": preload("res://assets/raid/units/bike.glb"),
	"TRUCK": preload("res://assets/raid/units/truck.glb"),
	"COMMANDER": preload("res://assets/raid/units/commander.glb"),
}
## How much of a model the foam hides (share of its height).
const SUNK := 0.16
const ORDER := 6
## Where flames cling to a unit (shares of its height).
const BURNS: Array[Vector3] = [Vector3(-0.3, 0.62, 0.15), Vector3(0.28, 0.4, 0.2), Vector3(0.05, 0.05, 0.3), Vector3(-0.2, 0.1, 0.25)]
## How far a model leans back to the camera (0 upright, 1 flat to it); its light leans the rest.
const LEAN := 0.5
## Seconds a trap's hit takes to pass, and to get going or stop.
const HIT := 0.45
const START := 0.12
## Radians a second it turns; which way (from straight at the camera) one faces that has not gone anywhere yet.
const TURN := 9.0
const UNDER_BOX := 4
const AT_REST := 0.6
const TORCH := Vector2(80, 190)

var look: RaidBoardLookData
## The camera's basis: models face it.
var facing := Basis.IDENTITY
var _bodies: Dictionary = {}  # unit id -> Node3D: its parts under "Model", its beam and its pool of light
var _states: Dictionary = {}  # unit id -> RaidBoardPoses state, plus at (metres), yaw (0 = at the camera), mat, rest
## Where the digits of a unit that breaks up go.
var bits: RaidBoardBits
## Units a hit is about to reach, or has: id -> {after: seconds until then, by: the piece, white: seconds it stays white}.
var knocks: Dictionary = {}
var _breaking: Array[Dictionary] = []  # {body, mat, rest, age}
var _surfaces: Dictionary = {}  # kind -> the spots its digits come from
var _beam: ArrayMesh
var _pool: ArrayMesh
var _t := 0.0
## What a model is of its size on the map: smaller down in the street.
var bulk := 1.0


func _init(p_look: RaidBoardLookData) -> void:
	look = p_look
	name = "Figures"


func clear() -> void:
	for b: Node in _bodies.values():
		b.queue_free()
	for q in _breaking:
		(q["body"] as Node).queue_free()
	_breaking.clear()
	_bodies.clear()
	_states.clear()
	knocks.clear()


## A hit by piece `by` reaches unit `id` in `after` seconds: until then it stands as it did.
func knock(id: int, after: float, by: String) -> void:
	knocks[id] = {"after": after, "by": by, "white": look.hit_hold}


## Shows `units` (id -> {unit, at: city metres, tint, look: the way it goes, ram: 1 as it strikes a wall}) at `near` (0 = symbols on the map, 1 = models).
func place(units: Dictionary, near: float, delta: float) -> void:
	if not Settings.reduce_effects:
		_t += delta
	_come_apart(delta)
	visible = near > 0.01
	if not visible:
		knocks.clear()
		return
	for id: int in _bodies.keys():
		if not units.has(id):
			(_bodies[id] as Node).queue_free()
			_bodies.erase(id)
			_states.erase(id)
	var upright := Basis(facing.x, Vector3.UP, facing.x.cross(Vector3.UP))
	var stand := Basis(upright.get_rotation_quaternion().slerp(facing.get_rotation_quaternion(), LEAN))
	for id: int in units:
		var q: Dictionary = units[id]
		var u: Dictionary = q["unit"]
		if not _bodies.has(id):
			_add(id, u["kind"], q["at"])
		var b: Node3D = _bodies[id]
		var st := _live(id, q, delta)
		b.transform = Transform3D(stand.scaled(Vector3.ONE * maxf(near, 0.01) * look.body_high * bulk * look.metre), Vector3(q["at"].x, 0, q["at"].y) * look.metre + facing.z * IN_FRONT)
		var model: Node3D = b.get_node("Model")
		model.transform = Transform3D(Basis(Vector3.UP, st["yaw"]), Vector3.ZERO) * RaidBoardPoses.root(u["kind"], st)
		for part: Node3D in model.get_children():
			var home: Vector3 = st["rest"][part.name]
			part.transform = Transform3D(Basis.IDENTITY, home) * RaidBoardPoses.part(u["kind"], part.name, st)
		var mat: ShaderMaterial = st["mat"]
		mat.set_shader_parameter(&"sign_color", q["tint"])
		mat.set_shader_parameter(&"fire_color", look.fire)
		var free: bool = knocks.has(id) and float(knocks[id]["after"]) > 0.0
		mat.set_shader_parameter(&"flash", 1.0 if knocks.has(id) and not free and float(knocks[id]["white"]) > 0.0 else 0.0)
		mat.set_shader_parameter(&"hot", 1.0 if not free and u["by"] == "FIRE" and int(u["hold"]) > 0 else 0.0)
		mat.set_shader_parameter(&"dim", look.dark_body if u["dark"] else 1.0)
		for m: ShaderMaterial in [mat, mat.next_pass]:
			m.set_shader_parameter(&"from_world", Projection(b.global_transform.affine_inverse()))
			m.set_shader_parameter(&"sunk", SUNK if not free and u["by"] == "FOAM" and int(u["hold"]) > 0 else -100.0)
		var pool: MeshInstance3D = b.get_node("Pool")
		pool.global_transform = global_transform * Transform3D(Basis.from_scale(Vector3.ONE * look.pool_wide * bulk * look.metre * near), Vector3(q["at"].x * look.metre, 0.3, q["at"].y * look.metre))
		pool.visible = not u["dark"]
		_torch(b, q, near)
		_alight(b, not free and u["by"] == "FIRE" and int(u["hold"]) > 0)


## Unit `id` of `kind` is out: its model stands white for a moment, then comes apart into digits. Without a model of it
## in the picture nothing happens (false). `flat` = what is left of its height, under a container (which hides it).
func break_up(id: int, kind: String, tint: Color, flat: float = 1.0) -> bool:
	if not visible or not _bodies.has(id):
		return false
	var b: Node3D = _bodies[id]
	var model: Node3D = b.get_node("Model")
	b.scale_object_local(Vector3(1.0, flat, 1.0))
	model.visible = flat >= 1.0
	if not _surfaces.has(kind):
		_surfaces[kind] = RaidBoardBits.surface_of(model.get_children(), look.model_bits)
	var spots: Array[Dictionary] = []
	var i := 0
	for q: Dictionary in _surfaces[kind]:
		i += 1
		if flat < 1.0 and i % UNDER_BOX != 0:
			continue  # the container keeps the rest under it
		var at: Vector3 = (model.get_node(String(q["part"])) as Node3D).global_transform * (q["at"] as Vector3)
		var own := b.global_transform.affine_inverse() * at
		var paint: Color = q["color"]
		var after := look.break_flash + look.break_seconds * (clampf(own.y / 1.35, 0.0, 1.0) * 0.7 + 0.3 * RaidBoardEffects.luck(i)) * (1.0 if flat >= 1.0 else 0.2)
		spots.append({"at": at, "color": tint if paint.a > 0.1 and paint.a < 0.9 else Color(paint, 1.0), "after": after, "way": RaidBoardBits.thrown(Vector2(own.x, own.y - 0.5), i)})
	bits.burst(spots, look.model_bit_high * look.body_high * bulk * look.metre, look.body_high * bulk * look.metre * 0.6)
	for left: String in ["Beam", "Pool"]:
		(b.get_node(left) as Node3D).visible = false
	_breaking.append({"body": b, "mat": _states[id]["mat"], "age": 0.0})
	_bodies.erase(id)
	_states.erase(id)
	return true


func _come_apart(delta: float) -> void:
	for q in _breaking:
		q["age"] += delta
		var share := clampf((q["age"] - look.break_flash) / look.break_seconds, 0.0, 1.0)
		var mat: ShaderMaterial = q["mat"]
		mat.set_shader_parameter(&"flash", 1.0 if q["age"] < look.break_flash else 0.0)
		for m: ShaderMaterial in [mat, mat.next_pass]:
			m.set_shader_parameter(&"gone", share)
		if share >= 1.0:
			(q["body"] as Node).queue_free()
	_breaking = _breaking.filter(func(q: Dictionary) -> bool: return q["age"] < look.break_flash + look.break_seconds)


## Moves the state of unit `id` on by `delta` and the way it went since the last time.
func _live(id: int, q: Dictionary, delta: float) -> Dictionary:
	var st: Dictionary = _states[id]
	var went: float = (q["at"] as Vector2).distance_to(st["at"])
	st["at"] = q["at"]
	var held := 1.0 if int(q["unit"]["hold"]) > 0 else 0.0
	if Settings.reduce_motion:
		st.merge(RaidBoardPoses.rest(), true)
		st["held"] = held
		st["yaw"] = _yaw(q, st["yaw"])
		return st
	if knocks.has(id):
		var k: Dictionary = knocks[id]
		if float(k["after"]) > 0.0:
			k["after"] -= delta
			held = 0.0
			if float(k["after"]) <= 0.0:
				st["hit"] = 1.0
				st["by"] = k["by"]
		else:
			k["white"] -= delta
	elif held > st["held"] and delta > 0.0:
		st["hit"] = 1.0
	st["held"] = held
	st["hit"] = move_toward(st["hit"], 0.0, delta / HIT)
	st["gait"] = fmod(st["gait"] + went / (look.body_high * bulk * RaidBoardPoses.GAIT_LONG) * TAU, TAU * 1000.0)
	st["go"] = move_toward(st["go"], 1.0 if went > 0.01 and float(q.get("ram", 0.0)) <= 0.0 else 0.0, delta / START)
	st["ram"] = q.get("ram", 0.0)
	st["t"] = _t + id * 1.9
	st["yaw"] = rotate_toward(st["yaw"], _yaw(q, st["yaw"]), delta * TURN)
	return st


## The way it faces: where it goes, or as it did.
func _yaw(q: Dictionary, was: float) -> float:
	var d: Vector2 = q["look"]
	return was if d == Vector2.ZERO else Vector3(d.x, 0, d.y).signed_angle_to(facing.x.cross(Vector3.UP), Vector3.DOWN)


## In a BLACKOUT they go by torchlight: a beam on the street, the way they look.
## Flames cling to a unit the fire holds.
func _alight(b: Node3D, on: bool) -> void:
	var fire := b.get_node_or_null("Flames") as MultiMeshInstance3D
	if not on or Settings.reduce_effects:
		if fire != null:
			fire.queue_free()
			fire.name = "Gone"
		return
	if fire != null:
		return
	var card := QuadMesh.new()
	card.center_offset = Vector3(0, 0.5, 0)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = card
	mm.instance_count = BURNS.size()
	var from := 0.0  # it burns at once
	for i in BURNS.size():
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(0.3, 0.42 - 0.05 * i, 1.0)), BURNS[i]))
		mm.set_instance_custom_data(i, Color(from, RaidBoardEffects.luck(i + int(b.get_instance_id() % 50)) * 0.5, 0.0))
	fire = MultiMeshInstance3D.new()
	fire.name = "Flames"
	fire.multimesh = mm
	var mat := ShaderMaterial.new()
	mat.shader = RaidBoardEffects.FLAME
	mat.render_priority = ORDER + 1
	mat.set_shader_parameter(&"front", 1000.0)
	fire.material_override = mat
	b.add_child(fire)


func _torch(b: Node3D, q: Dictionary, near: float) -> void:
	var beam: MeshInstance3D = b.get_node("Beam")
	beam.visible = q["unit"]["dark"] and q["look"] != Vector2.ZERO and near > 0.5
	if beam.visible:
		var d: Vector2 = (q["look"] as Vector2).rotated(sin(_t * 1.7 + int(q["unit"]["id"])) * 0.22)
		beam.global_transform = Transform3D(Basis(Vector3(-d.y, 0, d.x), Vector3.UP, Vector3(d.x, 0, d.y)), Vector3(q["at"].x * look.metre, 0.4, q["at"].y * look.metre) + Vector3(d.x, 0, d.y) * look.body_high * bulk * look.metre * 0.2)


func _add(id: int, kind: String, at: Vector2) -> void:
	var node := Node3D.new()
	var model: Node3D = (MODELS[kind] as PackedScene).instantiate()
	model.name = "Model"
	node.add_child(model)
	var mat := RaidBoardParts.skin(look.body_high * bulk * look.metre, ORDER, true)
	for m: ShaderMaterial in [mat, mat.next_pass]:
		m.set_shader_parameter(&"whole", 1.0)
	var rest := {}
	for part: MeshInstance3D in model.get_children():
		part.material_override = mat
		rest[part.name] = part.position
	if _beam == null:
		_beam = _flat([[Vector2(0, 0), Vector2(0.5, 0)], [Vector2(-0.5, 1), Vector2(0, 1)], [Vector2(0.5, 1), Vector2(1, 1)]], TORCH * look.metre)
		_pool = _flat([[Vector2(-0.5, -0.5), Vector2(0, 0)], [Vector2(0.5, -0.5), Vector2(1, 0)], [Vector2(0.5, 0.5), Vector2(1, 1)], [Vector2(-0.5, -0.5), Vector2(0, 0)], [Vector2(0.5, 0.5), Vector2(1, 1)], [Vector2(-0.5, 0.5), Vector2(0, 1)]], Vector2.ONE)
	node.add_child(_on_street("Beam", _beam, BEAM, ORDER - 1))
	var pool := _on_street("Pool", _pool, POOL, ORDER - 1)
	(pool.material_override as ShaderMaterial).set_shader_parameter(&"color", look.pool_color)
	(pool.material_override as ShaderMaterial).set_shader_parameter(&"strength", look.pool_strength)
	node.add_child(pool)
	add_child(node)
	_bodies[id] = node
	_states[id] = RaidBoardPoses.rest().merged({"at": at, "yaw": AT_REST * (1.0 if id % 2 == 0 else -1.0), "mat": mat, "rest": rest})


func _on_street(called: String, mesh: Mesh, shader: Shader, order: int) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.render_priority = order
	node.name = called
	node.mesh = mesh
	node.material_override = mat
	node.top_level = true
	node.visible = false
	return node


## Triangles flat on the street from `corners` ([place, uv] each), `size` big.
func _flat(corners: Array, size: Vector2) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q: Array in corners:
		st.set_uv(q[1])
		st.add_vertex(Vector3(q[0].x * size.x, 0, q[0].y * size.y))
	return st.commit()
