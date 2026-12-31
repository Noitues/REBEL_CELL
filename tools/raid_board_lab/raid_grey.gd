extends Control
## Blocking of the raid's combos in grey: who stands where, what touches what, before any effect. Two pictures each, just before the name and with it;
## the real machines and the real camera angle, no city, no dust, no light. All lengths are heights of a machine; x = to the right in the picture,
## y = towards the camera.
##   tools/cloud/render.sh <x.avi> 12 res://tools/raid_board_lab/raid_grey.tscn -- --out=<dir> [--only=WIPEOUT,SPILL]

const ORDER: Array[String] = ["CRUSH", "ROADBLOCK_FOR_GOOD", "WIPEOUT", "SPILL", "BLIND_PANIC", "MUTINY", "MARKET_DAY"]
const ROAD := 0.2
const STEEL := 0.5
const PALE := 0.95
const WOOD := 0.62
const FOAM := 0.8

var _look: RaidBoardLookData = RaidBoardView.LOOK
var _figures: RaidBoardFigures
var _things: Node3D
var _eye := Camera3D.new()
var _high := 1.0
var _units: Dictionary = {}
var _wheels: Dictionary = {}  # unit id -> [part, basis]: bent


func _ready() -> void:
	var out := ""
	var only := PackedStringArray()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		elif a.begins_with("--only="):
			only = a.trim_prefix("--only=").split(",")
	_high = _look.body_high * _look.low_bulk * _look.metre
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.16, 0.16, 0.16)
	_eye.environment = env
	_eye.projection = Camera3D.PROJECTION_ORTHOGONAL
	_eye.keep_aspect = Camera3D.KEEP_WIDTH
	_eye.far = 1000.0
	add_child(_eye)
	for word in ORDER:
		if not only.is_empty() and not only.has(word):
			continue
		for right: bool in [false, true]:
			_clear()
			call("_" + word.to_lower(), right)
			for i in 40:
				_figures.place(_units, 1.0, 0.05)
			_grey()
			for i in 3:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%02d%s_grey_%s.png" % [out, ORDER.find(word) + 1, "b" if right else "a", word.to_lower()])
	print("MOCK DONE")
	get_tree().quit()


func _clear() -> void:
	if _things != null:
		_things.free()
		_figures.free()
	_units.clear()
	_wheels.clear()
	_things = Node3D.new()
	add_child(_things)
	_figures = RaidBoardFigures.new(_look)
	_figures.low = 1.0
	_figures.bulk = _look.low_bulk
	add_child(_figures)


## The camera sees `wide` heights across and looks at `at`; turned by `turn` degrees more than usual.
func _camera(wide: float, at: Vector2, turn: float = 0.0) -> void:
	_eye.size = wide * _high
	_eye.rotation = Vector3(-deg_to_rad(_look.low_pitch), deg_to_rad(_look.yaw_deg + _look.low_turn - 90.0 + turn), 0.0)
	_figures.facing = _eye.basis
	_eye.position = _world(at) + _eye.basis.z * 300.0


func _right() -> Vector3:
	return Vector3(_eye.basis.x.x, 0.0, _eye.basis.x.z)


## The place (x, y) on the street, `up` over it, in the world.
func _world(p: Vector2, up: float = 0.0) -> Vector3:
	return (_right() * p.x + _right().rotated(Vector3.UP, -PI * 0.5) * p.y + Vector3.UP * up) * _high


func _city(p: Vector2) -> Vector2:
	var w := _world(p) / _look.metre
	return Vector2(w.x, w.z)


## Machine `id` of `kind` at `p`, looks along `way`, stands as `more` says (does, pose, place).
func _unit(id: int, kind: String, p: Vector2, way: Vector2, more: Dictionary = {}) -> void:
	_units[id] = {"unit": {"id": id, "kind": kind, "hold": 0, "by": "", "dark": false, "back": 0}, "at": _city(p), "tint": _look.enemy, "look": (_city(way) as Vector2).normalized()}.merged(more)


func _thing(mesh: Mesh, at: Transform3D, tone: float) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.transform = at
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/raid_board/raid_grey.gdshader")
	mat.set_shader_parameter(&"tone", tone)
	node.material_override = mat
	_things.add_child(node)
	return node


## A box `size` with its middle at `p`, `up` over the street; `turn`: about the picture's right, up, and towards us.
func _box(p: Vector2, up: float, size: Vector3, tone: float, turn: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size * _high
	return _thing(mesh, Transform3D(_basis() * Basis.from_euler(turn), _world(p, up)), tone)


func _basis() -> Basis:
	var x := _right()
	return Basis(x, Vector3.UP, x.cross(Vector3.UP))


## A bar from one place to another.
func _bar(a: Vector2, up_a: float, b: Vector2, up_b: float, thick: float, tone: float) -> void:
	var from := _world(a, up_a)
	var to := _world(b, up_b)
	var mesh := BoxMesh.new()
	mesh.size = Vector3(thick * _high, thick * _high, from.distance_to(to))
	_thing(mesh, Transform3D(Basis.looking_at((to - from).normalized(), Vector3.UP if absf((to - from).normalized().y) < 0.95 else Vector3.RIGHT), (from + to) * 0.5), tone)


## The street: a flat strip through `p` along `way`.
func _street(p: Vector2, way: Vector2, wide: float, tone: float = ROAD, long: float = 30.0, up: float = -0.02) -> void:
	_box(p, up, Vector3(long, 0.01, wide), tone, Vector3(0.0, -way.angle(), 0.0))


func _lump(p: Vector2, up: float, size: float, tone: float, i: int) -> void:
	_thing(RaidBoardDebris.mesh_of(RaidBoardDebris.LUMPS[i % 3]), Transform3D(Basis.from_euler(Vector3(i, i * 1.7, i * 0.6)).scaled(Vector3.ONE * size * _high), _world(p, up)), tone)


## The container with its middle at `p`, `up` over the street.
func _container(p: Vector2, up: float, turn: Vector3) -> void:
	var size := _look.box_size.y * _look.low_bulk * _look.metre
	_thing(RaidBoardDebris.mesh_of(RaidBoardBoxes.BOX), Transform3D(_basis() * Basis.from_euler(turn), _world(p, up)).scaled_local(Vector3.ONE * size) * Transform3D(Basis.IDENTITY, Vector3(0.0, -0.5, 0.0)), STEEL)


## A big plate of armour on the road or in the air.
func _plate(p: Vector2, up: float, turn: Vector3, size: float = 0.32) -> void:
	_box(p, up, Vector3(size, 0.05, size * 0.8), PALE, turn)


func _grey() -> void:
	for id: int in _units:
		var model: Node3D = _figures._bodies[id].get_node("Model")
		(_figures._bodies[id].get_node("Pool") as Node3D).visible = false
		for part: MeshInstance3D in model.get_children():
			var mat := ShaderMaterial.new()
			mat.shader = preload("res://shaders/raid_board/raid_grey.gdshader")
			mat.set_shader_parameter(&"tone", PALE)
			mat.set_shader_parameter(&"sign_color", _look.enemy)
			part.material_override = mat
			for q: Array in _wheels.get(id, []):
				if part.name == q[0]:
					part.transform = Transform3D((q[1] as Basis) * part.transform.basis, part.transform.origin + (q[2] as Vector3))


# --- the pictures --------------------------------------------------------------------------

func _wipeout(right: bool) -> void:
	_camera(4.5, Vector2(0.0, 0.05))
	var way := Vector2(-0.84, 0.54).normalized()  # from the back right to the front left
	var over := way.orthogonal()
	_street(Vector2.ZERO, way, 30.0, FOAM * 0.8)
	var from := -way * 1.7
	var at := way * (0.25 if not right else 0.75)
	_street((from + at) * 0.5, way, 0.85, 0.12, from.distance_to(at) + 0.5, 0.0)
	for i in 26:
		var s := i / 25.0
		for side: float in [-1.0, 1.0]:
			if (i * 7 + int(side)) % 5 != 0:  # torn, not a wall
				_lump(from.lerp(at, s) + over * side * (0.5 + 0.1 * RaidBoardEffects.luck(i)), 0.0, 0.12 + 0.13 * RaidBoardEffects.luck(i + 40), FOAM, i)
	for i in 14:  # what it pushes before it
		var a := (i / 13.0 - 0.5) * 2.4
		_lump(at + way.rotated(a) * (0.95 if not right else 0.88), 0.05 + 0.1 * RaidBoardEffects.luck(i), (0.3 if not right else 0.2) * lerpf(0.7, 1.2, RaidBoardEffects.luck(i + 3)), FOAM, i)
	var lies := Transform3D(Basis(Vector3.UP, 0.75 if not right else 1.25) * Basis(Vector3.BACK, 1.05 if not right else 1.3), Vector3(0.0, 0.3 if not right else 0.24, 0.0))
	_unit(0, "BIKE", at, way, {"place": lies * Transform3D(Basis.IDENTITY, -RaidBoardTumble.MIDDLE)})
	_wheels[0] = [["wheel0", Basis(Vector3.UP, 0.65) if right else Basis.IDENTITY, Vector3.ZERO]]
	if right:
		_plate(at - way * 0.75 + over * 0.15, 0.05, Vector3(0.1, 0.5, 0.1))


func _spill(right: bool) -> void:
	_camera(4.6, Vector2(0.1, 0.05))
	var way := Vector2(-0.78, 0.62).normalized()
	_street(Vector2.ZERO, way, 3.0)
	_street(-way * 1.3, way, 0.9, 0.3, 2.6, 0.0)  # the wet
	_street(-way * 1.0, way, 0.12, 0.1, 2.4, 0.01)  # the skid
	var stall := way * 0.95
	var over := way.orthogonal()
	var turn := -over.angle()
	var gives := 0.0 if not right else 0.16
	_box(stall + way * gives, 0.28, Vector3(1.35, 0.5, 0.42), WOOD * 0.7, Vector3(0.0, turn, 0.0))
	for x: float in [-0.6, 0.6]:  # the far posts stand
		_bar(stall + over * x + way * 0.42, 0.0, stall + over * x + way * (0.42 + gives * 2.0), 1.15, 0.06, WOOD)
	var hit := stall + over * 0.8 - way * 0.42  # the post it strikes: the one towards us
	var free := stall - over * 0.68 - way * 0.42
	_bar(free, 0.0, free + way * gives, 1.0, 0.06, WOOD)
	_bar(hit, 0.0, hit + way * 0.05, 0.4, 0.1, PALE)
	if right:
		_bar(hit + way * 0.45 + over * 0.05, 0.1, hit + way * 1.1 + over * 0.3, 0.06, 0.1, PALE)
	else:
		_bar(hit + way * 0.1, 0.46, hit + way * 0.42 - over * 0.1, 1.05, 0.1, PALE)
	_box(stall + way * (0.02 + gives), 1.12 if not right else 0.95, Vector3(1.3, 0.05, 0.95), 0.7, Vector3(0.0, turn, 0.0) + (Vector3(-0.12, 0.0, -0.1) if not right else Vector3(-0.34, 0.0, -0.36)))
	var at := hit - way * 0.42 + over * 0.12
	var lies := Transform3D(Basis(Vector3.UP, 1.25) * Basis(Vector3.BACK, 1.2 if not right else 1.36), Vector3(0.0, 0.26, 0.0))
	_unit(0, "BIKE", at - way * (0.12 if not right else 0.0), way, {"place": lies * Transform3D(Basis.IDENTITY, -RaidBoardTumble.MIDDLE)})
	for i in 3:
		var c := stall + over * (0.5 - i * 0.3) + way * (0.62 + (0.35 + 0.25 * i if right else 0.0))
		_box(c, 0.14, Vector3(0.28, 0.24, 0.24), WOOD, Vector3(0.0 if not right else 0.7 * i, turn + i, 0.0))


func _crush(right: bool) -> void:
	_camera(4.2, Vector2(0.1, -0.5))
	_street(Vector2.ZERO, Vector2(1.0, 0.35), 3.0)
	_box(Vector2(0.3, -0.05), 0.0, Vector3(1.9, 0.01, 1.1), 0.08, Vector3(0.0, 0.1, 0.0))  # its shadow
	var down := 0.18 if not right else 0.4
	_unit(0, "COMMANDER", Vector2(-0.55, 0.15), Vector2(-0.3, 1.0), {"pose": {"hip": Vector3(0.0, -down, 0.0), "turn": Vector3(0.1, 0.0, -0.1 if not right else -0.3)}})
	_unit(1, "TROOPER", Vector2(0.72, 0.3), Vector2(0.1, 1.0), {"pose": {"hip": Vector3(0.0, -down - 0.12, 0.05 if not right else 0.22), "turn": Vector3(0.6 if not right else 1.1, 0.0, 0.0), "head": Vector3(-0.5, 0.0, 0.0), "free": 1.0}})
	if right:
		_container(Vector2(0.44, 0.14), 0.56, Vector3(0.36, -0.05, -0.12))
		_plate(Vector2(-1.25, 0.85), 0.05, Vector3(0.1, 0.4, 0.0), 0.4)
	else:
		_container(Vector2(0.42, -0.02), 1.28, Vector3(0.22, -0.05, -0.66))


func _roadblock_for_good(right: bool) -> void:
	_camera(4.8, Vector2(0.25, 0.0))
	var way := Vector2(0.9, 0.42).normalized()
	_street(Vector2.ZERO, way, 2.6)
	var box := way * 1.02
	var turn := -way.orthogonal().angle()
	for side: float in [-0.5, 0.0, 0.5]:  # it was pushed: scrapes where it stood
		_street(box + way * -0.05 + way.orthogonal() * side, way, 0.05, 0.55, 0.5, 0.0)
	_container(box + way * (0.1 if not right else 0.22), 0.31, Vector3(0.0, turn + (0.05 if not right else 0.16), 0.0))
	var pitch := 0.4 if not right else 0.02
	var nose := Vector3(0.0, 0.155, 0.5)
	_unit(0, "TRUCK", Vector2.ZERO - way * 0.12, way, {"place": Transform3D(Basis.IDENTITY, nose) * Transform3D(Basis(Vector3.RIGHT, pitch), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -nose), "pose": {"gun": Vector3(0.7, 0.0, 0.0)}})
	var bonnet := way * 0.42
	for i in 2:  # the bonnet stands folded, before the windscreen
		_box(bonnet + way * 0.14 * i, 0.66 + 0.02 * i, Vector3(0.24, 0.05, 0.62), PALE, Vector3(0.0, -way.angle(), 0.95 if i == 0 else -0.95))
	for i in 8:  # bits burst out to both sides of the nose
		var side := 1.0 if i % 2 == 0 else -1.0
		_box(way * (0.62 - 0.05 * i) + way.orthogonal() * side * (0.55 + 0.11 * i), 0.05 if right else 0.2 + 0.05 * (i % 4), Vector3(0.13, 0.05, 0.1), PALE, Vector3(i, i * 2.0, 0.4))


func _mutiny(right: bool) -> void:
	_camera(4.6, Vector2(0.05, -0.1), 20.0)
	_street(Vector2.ZERO, Vector2(1.0, 0.1), 3.0)
	_unit(0, "TROOPER", Vector2(-1.35, 0.1), Vector2(1.0, 0.12), {"aims": 1.0})
	var back := 0.0 if not right else 0.35
	_unit(1, "COMMANDER", Vector2(1.0 + back, 0.05), Vector2(-1.0, 0.5), {"pose": {"turn": Vector3(-0.12 if not right else -0.38, 0.0, 0.0), "hip": Vector3(0.0, 0.0 if not right else -0.08, 0.0)}})
	_bar(Vector2(-0.72, 0.28), 0.6, Vector2(0.25 + back, 0.22), 0.66, 0.035, 1.0)
	if not right:
		var turn := Vector3(0.0, 0.95, 0.0)
		for q: Array in [[Vector2(0.3, 0.2), 0.95, 0.5, 0.36], [Vector2(0.2, 0.36), 0.5, 0.26, 0.5], [Vector2(0.42, 0.04), 0.5, 0.26, 0.5]]:
			_box(q[0], q[1], Vector3(0.04, q[3], q[2]), 1.0, turn)
		_box(Vector2(0.55, 0.42), 1.25, Vector3(0.04, 0.2, 0.2), 1.0, Vector3(0.6, 0.3, -0.5))  # the first piece is out
	else:
		for i in 7:
			_box(Vector2(0.55 + 0.16 * i, 0.45 + 0.12 * (i % 3) - 0.9 * (i % 2)), 0.9 - 0.12 * i if i < 4 else 0.04, Vector3(0.26, 0.04, 0.2), 0.85, Vector3(i, i * 1.3, 0.8 * i))
		for y: float in [-0.35, 0.35]:
			_street(Vector2(1.15, 0.05 + y), Vector2.RIGHT, 0.06, 0.5, 0.5, 0.0)


func _market_day(right: bool) -> void:
	_camera(4.8, Vector2(0.05, -0.25))
	_street(Vector2.ZERO, Vector2(1.0, 0.3), 3.4)
	var sinks := 0.0 if not right else 1.0
	_unit(0, "COMMANDER", Vector2(-0.05, 0.0), Vector2(-0.15, 1.0), {"pose": {"hip": Vector3(0.1 * sinks, -0.05 - 0.33 * sinks, 0.0), "turn": Vector3(0.05 + 0.1 * sinks, 0.0, 0.1 + 0.42 * sinks)}})
	for q: Array in [[Vector2(1.12, 0.3), -0.12, 0.45 - 1.1 * sinks, true], [Vector2(-1.55 + 0.25 * sinks, -0.35), 0.35, 0.25, false], [Vector2(0.55, -1.15 + 0.15 * sinks), 1.3, 0.2, false]]:
		var p: Vector2 = q[0]
		var turn := Vector3(0.0, q[1], q[2])
		var up := 0.42 + (0.12 if q[3] else 0.03)
		_box(p, up, Vector3(0.7, 0.32, 0.46), WOOD, turn)
		var put := Basis.from_euler(turn)
		for x: float in [-0.24, 0.24]:
			for z: float in [-0.26, 0.26]:
				var w := put * Vector3(x, -0.24, z)
				_box(p + Vector2(w.x, w.z), up + w.y, Vector3(0.24, 0.24, 0.05), 0.35, turn)
		var top := put * Vector3(0.0, 0.42, 0.0)
		_box(p + Vector2(top.x, top.z), up + top.y, Vector3(0.8, 0.05, 0.56), PALE, turn)
	for q: Array in [[Vector2(-1.5, 1.0), Vector2(-0.42, 0.2)], [Vector2(1.5, 1.05), Vector2(0.36, 0.25)], [Vector2(2.0, -0.7), Vector2(0.4, -0.1)]]:  # from the ground, over its back
		_bar(q[0], 0.0, q[1], 0.86 - 0.3 * sinks, 0.05, 0.12)
		_box(q[0], 0.04, Vector3(0.18, 0.1, 0.18), 0.4)
	_bar(Vector2(-0.42, 0.2), 0.88 - 0.32 * sinks, Vector2(0.36, 0.25), 0.9 - 0.3 * sinks, 0.05, 0.12)


func _blind_panic(right: bool) -> void:
	_camera(5.4, Vector2(0.1, -0.55), 15.0)
	_street(Vector2.ZERO, Vector2(1.0, 0.1), 3.2, 0.12)
	_unit(0, "TROOPER", Vector2(-1.5, 0.25), Vector2(1.0, 0.0), {"aims": 1.0})
	_unit(1, "TROOPER", Vector2(0.75 + (0.2 if right else 0.0), 0.2), Vector2(1.0, 0.3), {"pose": {"hip": Vector3(0.0, -0.05 if not right else -0.24, 0.08 if not right else 0.24), "turn": Vector3(0.1 if not right else 0.72, 0.0, 0.0), "free": 1.0, "hand": Vector3(0.4, 1.0 if right else 0.7, 0.5)}})
	_unit(2, "TROOPER", Vector2(0.1, -1.25), Vector2(-1.0, 0.1), {"aims": 1.0})
	_bar(Vector2(-0.85, 0.4), 0.6, Vector2(0.55, 0.22) if not right else Vector2(0.15, 0.32), 0.78 if not right else 0.66, 0.035, 1.0)
	_beam(Vector2(1.1, 0.3), Vector2(1.0, 0.35))
	_beam(Vector2(-0.35, -1.3), Vector2(-1.0, -0.12))
	_bar(Vector2(-0.45, -1.22), 0.78, Vector2(-2.6, -1.4), 0.9, 0.03, 1.0)
	if right:
		_plate(Vector2(0.35, 0.75), 0.25, Vector3(0.6, 0.4, 0.5))
	_box(Vector2(0.95, -0.95), 0.35, Vector3(0.42, 0.42, 0.05), 0.7, Vector3(-0.2, 0.3, 0.0))  # our sign, behind the line


## A torch: a pale patch on the road, the wrong way.
func _beam(from: Vector2, way: Vector2) -> void:
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for p: Vector2 in [from, from + way.normalized().rotated(0.24) * 2.2, from + way.normalized().rotated(-0.24) * 2.2]:
		mesh.surface_add_vertex(_world(p, -0.01))
	mesh.surface_end()
	_thing(mesh, Transform3D.IDENTITY, 0.45)
