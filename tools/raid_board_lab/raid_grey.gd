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
			get_viewport().get_texture().get_image().save_png("%s/%02d%s.png" % [out, ORDER.find(word) + 1, "b" if right else "a"])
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
	_camera(4.4, Vector2(-0.05, 0.0))
	var way := Vector2(-0.9, 0.44).normalized()  # from the back right to the front left
	var over := way.orthogonal()
	var deep := 0.3
	var from := -way * 3.4
	var at := way * (0.15 if not right else 0.7)
	var half := 0.62
	for side: float in [-1.0, 1.0]:  # the foam to both sides, as deep as a wheel, cut clean where the bike came through
		var mid := over * side * (half + 3.0)
		_box(mid, deep * 0.5, Vector3(30.0, deep, 6.0), FOAM, Vector3(0.0, -way.angle(), 0.0))
		for i in 30:
			var s := i / 29.0
			_dome(from.lerp(at + way * 0.5, s) + over * side * (half + 0.07 + 0.08 * RaidBoardEffects.luck(i + 9)), deep - 0.05, 0.13 + 0.1 * RaidBoardEffects.luck(i + 40), FOAM)
	_box(at + way * (0.75 + 6.0), deep * 0.5, Vector3(12.0, deep, half * 2.2), FOAM, Vector3(0.0, -way.angle(), 0.0))  # and before it
	_street(Vector2.ZERO, way, half * 2.0, 0.1, 30.0, 0.0)
	for i in 5:  # the lane marks of the road lie bare in it
		_street(-way * (0.9 + 0.62 * i), way, 0.07, 0.6, 0.34, 0.01)
	for i in 22:  # froth it pushes before it and throws to both sides
		var a := (RaidBoardEffects.luck(i) - 0.5) * 2.6
		var far := (0.72 + 0.3 * RaidBoardEffects.luck(i + 5))
		_dome(at + way.rotated(a) * far, deep * (0.6 + (1.3 if not right else 0.35) * RaidBoardEffects.luck(i + 17)), 0.12 + 0.14 * RaidBoardEffects.luck(i + 3), FOAM)
	var lies := Transform3D(Basis(Vector3.UP, 0.35 if not right else 0.6) * Basis(Vector3.BACK, 0.85 if not right else 1.25) * Basis(Vector3.RIGHT, 0.22 if not right else 0.1), Vector3(0.0, 0.34 if not right else 0.28, 0.0))
	_unit(0, "BIKE", at, way, {"place": lies * Transform3D(Basis.IDENTITY, -RaidBoardTumble.MIDDLE)})
	_wheels[0] = [["wheel0", Basis(Vector3.UP, 0.3 if not right else 0.8), Vector3.ZERO]]


func _spill(right: bool) -> void:
	_camera(4.5, Vector2(-0.42, -0.1))
	var way := Vector2(-0.94, 0.34).normalized()
	var over := way.orthogonal()  # away from us
	_street(Vector2.ZERO, way, 3.0)
	_street(-way * 1.6, way, 0.8, 0.34, 2.6, 0.0)  # the wet
	var turn := -over.angle()
	var hit := way * 0.42  # the near post stands here: the wheel is in it
	var stall := hit + way * 0.45 + over * -0.62
	var gives := 0.0 if not right else 0.3
	var post := func(foot: Vector2, top: Vector2, high: float) -> void: _bar(foot, 0.0, top, high, 0.08, WOOD)
	_box(stall + way * gives, 0.26, Vector3(1.2, 0.5, 0.5), WOOD * 0.75, Vector3(0.0, turn, 0.0 if not right else 0.0))
	for i in 5:  # wares on the counter
		_dome(stall + over * (0.44 - 0.22 * i) + way * gives, 0.56, 0.09, PALE)
	var far_a := stall - over * 0.6 - way * 0.42
	var far_b := stall - over * 0.6 + way * 0.42
	var near_b := stall + over * 0.6 + way * 0.42
	for p: Vector2 in [far_a, far_b, near_b]:
		post.call(p, p + way * gives * 1.6, 1.25 - gives * 0.3)
	if not right:  # it breaks over the wheel
		_bar(hit, 0.0, hit + way * 0.1, 0.34, 0.11, PALE)
		_bar(hit + way * 0.12, 0.36, hit + way * -0.02, 1.2, 0.11, PALE)
	else:
		_bar(hit, 0.0, hit + way * 0.14, 0.26, 0.11, PALE)
		_bar(hit + way * 0.75 + over * 0.45, 0.05, hit + way * 1.5 + over * 0.6, 0.06, 0.09, WOOD)
	for i in 6:  # a striped awning; the corner without its post hangs
		var s := (i + 0.5) / 6.0
		var sags := 0.0 if not right else 0.5 * s * s
		_box(stall + over * lerpf(-0.75, 0.75, s) + way * (gives * 1.6 - 0.02), 1.3 - gives * 0.3 - sags, Vector3(0.26, 0.05, 1.15), PALE if i % 2 == 0 else 0.45, Vector3(0.0, turn, 0.0 if not right else -0.7 * s))
	var lies := Transform3D(Basis(Vector3.UP, 0.0 if not right else 0.5) * Basis(Vector3.BACK, 0.8 if not right else 1.32), Vector3(0.0, 0.32 if not right else 0.26, 0.0))
	_unit(0, "BIKE", hit - way * (0.68 if not right else 0.02) + over * (0.02 if not right else -0.02), way, {"place": lies * Transform3D(Basis.IDENTITY, -RaidBoardTumble.MIDDLE)})
	_wheels[0] = [["wheel0", Basis(Vector3.UP, 0.25 if not right else 0.7), Vector3.ZERO]]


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
	_camera(4.7, Vector2(0.15, -0.2))
	_street(Vector2.ZERO, Vector2(1.0, 0.3), 3.4)
	var sinks := 0.0 if not right else 1.0
	_unit(0, "COMMANDER", Vector2(-0.35, 0.0), Vector2(-0.1, 1.0), {"pose": {"hip": Vector3(0.12 * sinks, -0.04 - 0.36 * sinks, 0.0), "turn": Vector3(0.05 + 0.1 * sinks, 0.0, 0.06 + 0.48 * sinks)}})
	var foot := Vector2(-0.02 + 0.02 * sinks, 0.5)  # its leg on that side
	_cart(Vector2(1.35 + 0.25 * sinks, 0.25), Vector3(0.0, 0.25, 0.0 if not right else -0.5), 0.0 if not right else 0.12)
	_cart(Vector2(-1.75, -0.75), Vector3(0.0, 0.5, 0.0), 0.0)
	var from := Vector2(1.02 + 0.32 * sinks, 0.42)
	for i in 3:  # round the leg, turn upon turn
		for k in 8:
			var a := TAU * k / 8.0
			var b := TAU * (k + 1) / 8.0
			_bar(foot + Vector2(cos(a), sin(a) * 0.8) * 0.13, 0.2 + 0.07 * i, foot + Vector2(cos(b), sin(b) * 0.8) * 0.13, 0.2 + 0.07 * (i + k / 8.0), 0.05, 0.08)
	_bar(foot + Vector2(0.13, 0.0), 0.3, from, 0.34, 0.05, 0.08)
	for i in 4:  # its bulbs
		var p := (foot + Vector2(0.13, 0.0)).lerp(from, (i + 0.6) / 4.4)
		_dome(p, 0.26, 0.05, PALE)


## A market cart: two big wheels, a counter with wares, a striped awning on four posts, a handle.
func _cart(p: Vector2, turn: Vector3, up: float) -> void:
	var put := Transform3D(_basis() * Basis.from_euler(turn), _world(p, up))
	var add := func(at: Vector3, size: Vector3, tone: float, own: Vector3 = Vector3.ZERO) -> void:
		var mesh := BoxMesh.new()
		mesh.size = size * _high
		_thing(mesh, put * Transform3D(Basis.from_euler(own), at * _high), tone)
	add.call(Vector3(0.0, 0.32, 0.0), Vector3(0.78, 0.26, 0.44), WOOD)
	for z: float in [-0.26, 0.26]:
		var wheel := CylinderMesh.new()
		wheel.top_radius = 0.2 * _high
		wheel.bottom_radius = 0.2 * _high
		wheel.height = 0.05 * _high
		wheel.radial_segments = 10
		_thing(wheel, put * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.12, 0.2, z) * _high), 0.35)
		add.call(Vector3(0.58, 0.36, z * 0.8), Vector3(0.42, 0.04, 0.04), WOOD)
		for x: float in [-0.36, 0.36]:
			add.call(Vector3(x, 0.62, z * 0.8), Vector3(0.035, 0.46, 0.035), WOOD)
	for i in 6:
		add.call(Vector3(-0.375 + 0.15 * i, 0.87, 0.0), Vector3(0.15, 0.04, 0.6), PALE if i % 2 == 0 else 0.45)
	for i in 8:
		add.call(Vector3(-0.28 + 0.18 * (i % 4), 0.49, -0.1 + 0.2 * (i / 4)), Vector3(0.11, 0.1, 0.11), PALE, Vector3(0.0, i, 0.0))


func _blind_panic(right: bool) -> void:
	_camera(4.7, Vector2(0.0, -0.35), 15.0)
	_street(Vector2.ZERO, Vector2(1.0, 0.1), 3.6, 0.12)
	_unit(0, "TROOPER", Vector2(-1.3, 0.3), Vector2(1.0, 0.0), {"aims": true})
	_unit(1, "TROOPER", Vector2(1.05 + (0.2 if right else 0.0), 0.3), Vector2(-1.0, 0.75), {"pose": {"hip": Vector3(0.0, -0.04 if not right else -0.22, 0.0 if not right else -0.2), "turn": Vector3(0.0 if not right else -0.45, 0.0, 0.0 if not right else 0.2)}})
	_beam(Vector2(-0.75, 0.05), Vector2(1.0, -0.62), 0.7)
	_beam(Vector2(0.75, 0.2), Vector2(-1.0, -0.55), 0.7)
	_bar(Vector2(-0.63, 0.42), 0.6, Vector2(0.88 if not right else 1.02, 0.36), 0.8 if not right else 0.66, 0.035, 1.0)
	for i in 5:  # where it strikes
		var a := PI * 0.5 + PI * i / 4.0
		var at := Vector2(0.86 if not right else 1.0, 0.36)
		_bar(at, 0.8 if not right else 0.66, at + Vector2(cos(a) * 0.24, 0.0), (0.8 if not right else 0.66) + sin(a) * 0.24, 0.03, 1.0)
	if right:
		_plate(Vector2(1.75, 0.8), 0.05, Vector3(0.1, 0.4, 0.0))
	# the street lamp over them is dead: its head hangs by its wire
	_bar(Vector2(-0.35, -0.95), 0.0, Vector2(-0.35, -0.95), 1.35, 0.08, 0.5)
	_bar(Vector2(-0.35, -0.95), 1.35, Vector2(0.2, -0.9), 1.4, 0.06, 0.5)
	_bar(Vector2(0.2, -0.9), 1.4, Vector2(0.24, -0.9), 1.0, 0.025, 0.7)
	_box(Vector2(0.26, -0.9), 0.92, Vector3(0.36, 0.1, 0.16), 0.42, Vector3(0.0, 0.0, 1.0))


## A torch: a pale strip of light on the road.
func _beam(from: Vector2, way: Vector2, tone: float) -> void:
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var a := from + way.normalized().rotated(0.13) * 2.5
	var b := from + way.normalized().rotated(-0.13) * 2.5
	var side := way.normalized().orthogonal() * 0.08
	for p: Vector2 in [from - side, a, b, from - side, b, from + side]:
		mesh.surface_add_vertex(_world(p, 0.01))
	mesh.surface_end()
	_thing(mesh, Transform3D.IDENTITY, tone)


## A round head of foam, or a bulb.
func _dome(p: Vector2, up: float, r: float, tone: float) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = r * _high
	mesh.height = r * 1.7 * _high
	mesh.radial_segments = 10
	mesh.rings = 5
	_thing(mesh, Transform3D(_basis(), _world(p, up)), tone)
