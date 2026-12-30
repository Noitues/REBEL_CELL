extends Node3D
## Tries how the ring of the four-wedge fight STANDS in the room of the run: grey-box, no look (group_fight.md, board 1).
## User args: --out=<folder> writes stills of the turn (FightTake) and quits, with --stands also of the three grey-box stagings and moments; --film plays the turn once in real time and quits.
## The look is a placeholder: FightLook and FightParts. a = the door in the back wall, b = the table on the
## floor, c = between us and the window we came in by. Every staging runs its camera from the window (0) to the rest pose (1).

const R := 1.75 ## outer radius of the ring (metres)
const PAINT_WALL := Color(0.36, 0.42, 0.44)
const PAINT_DARK := Color(0.2, 0.23, 0.27)
const PAINT_FLOOR := Color(0.3, 0.32, 0.35)
const PAINT_PALE := Color(0.68, 0.7, 0.66)
const W := 5.2 ## half the room's width, its height, the window's z and the back wall's
const H := 4.9
const Z_WIN := 9.0
## Per staging: where the ring is (origin), how it leans (degrees about x), its turn (about y), and the camera at rest: place, target, view.
const STANDS := {
	"a": {"at": Vector3(0, 2.15, 0.25), "lean": 0.0, "turn": 0.0, "eye": Vector3(0, 1.635, 8.4), "look": Vector3(0, 1.635, 0), "fov": 37.4},
	"b": {"at": Vector3(0, 1.15, 3.4), "lean": -48.0, "turn": 0.0, "eye": Vector3(0, 4.55, 7.9), "look": Vector3(0, 0.95, 3.3), "fov": 42.0},
	"c": {"at": Vector3(0, 2.15, 7.2), "lean": -3.0, "turn": 180.0, "eye": Vector3(0, 2.3, 0.35), "look": Vector3(0, 1.95, 7.2), "fov": 40.0},
}

## The moments of staging a (board 3): name, the camera's share of its way in, how far the leaves have parted, how far the ring has swung
## open, how many of the twelve are ours (-1: six and six by turns).
const MOMENTS: Array = [["start_1", 0.72, 0.0, 0.0, -1], ["start_2", 0.88, 0.45, 0.0, -1], ["start_3", 1.0, 1.0, 0.0, -1],
	["won_1", 1.0, 1.0, 0.0, 12], ["won_2", 1.0, 1.0, 0.45, 12], ["won_3", 1.0, 1.0, 1.0, 12], ["won_4", 0.25, 1.0, 1.0, 12],
	["lost_1", 1.0, 1.0, 0.0, 0]]

## The moments of the turn that become panels of its board: name, second of the take (FightTake).
const TURN_STILLS: Array = [["turn_01", "own", 0.3], ["turn_02", "own", 1.5], ["turn_03", "own", 2.6], ["turn_04", "own", 3.35]]
const RECORD := "solace_elite" ## the fight and the turn that is played
const RECORD_TURN := 3

var _face: ViewportTexture
var _ring: FightFace
var _screen: FightScreen
var _leaves := 1.0
var _open := 0.0
var _cam: Camera3D
var _skin: ShaderMaterial
var _t := -1.0
var _take: FightTake


func _ready() -> void:
	var out := ""
	var film := false
	var stands := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		film = film or a == "--film"
		stands = stands or a == "--stands"
	_take = FightTake.new(FightRecord.new(RECORD, RECORD_TURN))
	_report()
	_stage()
	if film:
		add_child(_room("a"))
		_pose("a", 1.0)
		_t = 0.0
		return
	var rest := _take.at(0.3)
	_ring.show_it = rest
	for key: String in (STANDS if stands else {}):
		var room := _room(key)
		add_child(room)
		for step: float in [0.0, 0.55, 1.0]:
			_pose(key, step)
			await _shot(out, "stand_%s_%d" % [key, int(step * 100.0)])
		room.queue_free()
		await get_tree().process_frame
	for m: Array in (MOMENTS if stands else []):
		_leaves = m[2]
		_open = m[3]
		_ring.show_it = _all(rest, m[4])
		_screen.show_it = _ring.show_it
		_screen.shown = 0.0
		_screen.needles = 0.0
		_screen.visible = false
		var room := _room("a")
		add_child(room)
		_pose("a", m[1])
		await _shot(out, m[0])
		room.queue_free()
		await get_tree().process_frame
	_leaves = 1.0
	_open = 0.0
	_screen.visible = true
	_screen.shown = 1.0
	_screen.needles = 1.0
	add_child(_room("a"))
	_pose("a", 1.0)
	for m: Array in TURN_STILLS:
		_show(m[2])
		await _shot(out, m[0])
	var zero := _take.send + FightTake.PRESS
	_show(_take.send + 0.1)
	await _shot(out, "turn_05")
	for k in range(_take.rec.acts.size()):  # each action near its end
		_show(zero + lerpf(_take.starts[k], _take.starts[k + 1], 0.85))
		await _shot(out, "act_%02d" % (k + 1))
	var after := zero + _take.acting_s()
	for m: Array in [["after_1", 0.15], ["after_2", FightTake.REST + FightTake.TURN * 0.45], ["after_3", FightTake.REST + FightTake.TURN + 0.06], ["after_4", FightTake.REST + FightTake.TURN + 0.45]]:
		_show(after + m[1])
		await _shot(out, m[0])
	if out != "":
		get_tree().quit()


## Prints how long every recorded turn takes with FightTake's numbers.
func _report() -> void:
	for file: String in ["solace_router", "solace_elite", "solace_server_rack", "solace_lost", "solace_boss"]:
		for n in range(1, 5):
			if file == "solace_lost" and n == 4:
				continue
			var take := FightTake.new(FightRecord.new(file, n))
			print("TAKE %s %d: %d events, acting %.2f s, press to press %.2f s" % [file, n, take.rec.acts.size(), take.acting_s(), take.turn_s()])
	var beats := PackedStringArray()
	for k in range(_take.rec.acts.size()):
		var e := _take.rec.acts[k]
		beats.append("%s:%s:%s:%.3f" % [e["side"], _take.rec.wedges[e["from"]]["kind"] if int(e["from"]) >= 0 else e["type"], e["from"], _take.starts[k + 1] - _take.starts[k]])
	print("BEATS ", ",".join(beats))


func _process(delta: float) -> void:
	if _t < 0.0:
		return
	_show(_t)
	_t += delta
	if _t > _take.total():
		get_tree().quit()


func _show(t: float) -> void:
	var now := _take.at(t)
	_ring.show_it = now
	_screen.show_it = now


func _shot(out: String, file: String) -> void:
	await _settle()
	if out != "":
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, file])


## `rest` with all twelve on one side: 12 ours, 0 theirs, -1 as it is.
func _all(rest: Dictionary, ours: int) -> Dictionary:
	if ours < 0:
		return rest
	var d := rest.duplicate(true)
	for w: Dictionary in d["wedges"]:
		w["us"] = ours == 12
		w["plan"] = false
		w["threat"] = 0.0
		w["statuses"] = {}
	d["ours"] = ours
	return d


## Camera, ink, the ring's live face and the glass.
func _stage() -> void:
	_cam = Camera3D.new()
	add_child(_cam)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.02, 0.025, 0.05)
	env.environment.glow_enabled = true
	add_child(env)
	var ink := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	ink.mesh = quad
	ink.extra_cull_margin = 1000.0
	var ink_mat := ShaderMaterial.new()
	ink_mat.shader = load("res://tools/fight_lab/fight_room_ink.gdshader")
	ink_mat.render_priority = 100
	ink.material_override = ink_mat
	add_child(ink)
	var port := SubViewport.new()
	port.size = Vector2i(1000, 1000)
	port.transparent_bg = true
	port.msaa_2d = Viewport.MSAA_4X
	port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_ring = FightFace.new()
	port.add_child(_ring)
	add_child(port)
	_face = port.get_texture()
	var glass := CanvasLayer.new()
	_screen = FightScreen.new()
	glass.add_child(_screen)
	add_child(glass)


func _settle() -> void:
	for i in range(3):
		await RenderingServer.frame_post_draw


## The camera a share `k` of the way from the window we come in by to its place at rest.
func _pose(key: String, k: float) -> void:
	var s: Dictionary = STANDS[key]
	var from := Vector3(1.2, 2.4, Z_WIN + 3.5)
	var e := k * k * (3.0 - 2.0 * k)
	var eye: Vector3 = from.lerp(s["eye"], e)
	var look := Vector3(0, 2.0, 0).lerp(s["look"], e)
	if key == "c":  # it goes round the ring and turns
		eye = from.lerp(Vector3(-3.6, 2.4, 3.6), minf(e * 2.0, 1.0)).lerp(s["eye"], maxf(e * 2.0 - 1.0, 0.0))
	_cam.fov = lerpf(46.0, s["fov"], e)
	_cam.position = eye
	_cam.look_at(look)


func _room(key: String) -> Node3D:
	var s: Dictionary = STANDS[key]
	var kit := FightRoomKit.new()
	var root := Node3D.new()
	# floor, ceiling, side walls, the back wall
	kit.face(Vector3(-W, 0, Z_WIN), Vector3(W, 0, Z_WIN), Vector3(W, 0, 0), Vector3(-W, 0, 0), PAINT_FLOOR, 9, 9, 0.12)
	kit.face(Vector3(-W, H, 0), Vector3(W, H, 0), Vector3(W, H, Z_WIN), Vector3(-W, H, Z_WIN), PAINT_DARK, 6, 6)
	kit.face(Vector3(-W, 0, Z_WIN), Vector3(-W, 0, 0), Vector3(-W, H, 0), Vector3(-W, H, Z_WIN), PAINT_WALL, 8, 5)
	kit.face(Vector3(W, 0, 0), Vector3(W, 0, Z_WIN), Vector3(W, H, Z_WIN), Vector3(W, H, 0), PAINT_WALL, 8, 5)
	if key != "a":
		kit.face(Vector3(-W, 0, 0), Vector3(W, 0, 0), Vector3(W, H, 0), Vector3(-W, H, 0), PAINT_WALL, 10, 5)
	else:
		_door_wall(kit)
	# the window we came in by: sill, posts, lintel; outside it the house over the street
	kit.box(Vector3(0, 0.35, Z_WIN), Vector3(W * 2.0, 0.7, 0.3), PAINT_DARK)
	kit.box(Vector3(0, H - 0.25, Z_WIN), Vector3(W * 2.0, 0.5, 0.3), PAINT_DARK)
	for x: float in [-W, W]:
		kit.box(Vector3(x, H * 0.5, Z_WIN), Vector3(0.7, H, 0.4), PAINT_DARK)
	kit.box(Vector3(0, 6, Z_WIN + 16), Vector3(40, 24, 1), PAINT_DARK)
	for i in range(40):
		var lit := (i * 7) % 5 == 0
		kit.box(Vector3(-14.0 + 3.1 * (i % 10), -1.0 + 2.6 * int(i / 10.0), Z_WIN + 15.4), Vector3(1.3, 1.1, 0.1),
			Color(0.95, 0.75, 0.4, FightRoomKit.LAMP) if lit else Color(0.12, 0.15, 0.2))
	# racks along the walls, ducts, a tube of light on each side
	for z: float in [1.2, 2.6, 4.0]:
		for x: float in [-1.0, 1.0]:
			kit.box(Vector3(x * (W - 0.55), 1.3, z), Vector3(0.9, 2.6, 1.0), PAINT_DARK)
			for y in range(5):
				kit.box(Vector3(x * (W - 1.01), 0.5 + 0.45 * y, z + 0.2 * ((y * 3) % 3 - 1)), Vector3(0.05, 0.05, 0.22), Color(0.6, 0.85, 0.8, FightRoomKit.LAMP))
	for x: float in [-3.3, 3.3]:
		kit.pipe(PackedVector3Array([Vector3(x, H - 0.4, 0), Vector3(x, H - 0.4, Z_WIN)]), 0.45, PAINT_PALE, 7)
	_put_ring(key, kit, s, root)
	var body := MeshInstance3D.new()
	body.mesh = kit.commit()
	_skin = ShaderMaterial.new()
	_skin.shader = load("res://tools/fight_lab/fight_room_surface.gdshader")
	var at: Vector3 = s["at"]
	var front := Basis.from_euler(Vector3(deg_to_rad(s["lean"]), deg_to_rad(s["turn"]), 0)) * Vector3.BACK
	_skin.set_shader_parameter("lamps", [Vector4(0, 3.4, -1.3, 4.5 * minf(1.0, _open * 2.0) + 0.01), Vector4(at.x + front.x * 2.0, at.y + front.y * 2.0, at.z + front.z * 2.0, 6.0), Vector4(-3.8, 4.2, 3.0, 5.0),
		Vector4(3.8, 4.2, 5.5, 5.0), Vector4(0, 5, Z_WIN + 9.0, 16.0)])
	_skin.set_shader_parameter("lamp_color", [Vector4(1.0, 0.8, 0.5, 1.3), Vector4(1.0, 0.95, 0.85, 0.55), Vector4(0.5, 0.8, 0.85, 0.5), Vector4(0.5, 0.8, 0.85, 0.4), Vector4(0.8, 0.5, 0.7, 0.4)])
	body.material_override = _skin
	root.add_child(body)
	return root


## The back wall of staging a: a round hole behind the ring, a store lit from inside in it, and the two leaves of C1 before it.
func _door_wall(kit: FightRoomKit) -> void:
	var at: Vector3 = STANDS["a"]["at"]
	var r := R * 0.99
	kit.face(Vector3(-W, 0, 0), Vector3(-r, 0, 0), Vector3(-r, H, 0), Vector3(-W, H, 0), PAINT_WALL, 5, 5)
	kit.face(Vector3(r, 0, 0), Vector3(W, 0, 0), Vector3(W, H, 0), Vector3(r, H, 0), PAINT_WALL, 5, 5)
	kit.face(Vector3(-r, 0, 0), Vector3(r, 0, 0), Vector3(r, at.y - r, 0), Vector3(-r, at.y - r, 0), PAINT_WALL, 4, 1)
	kit.face(Vector3(-r, at.y + r, 0), Vector3(r, at.y + r, 0), Vector3(r, H, 0), Vector3(-r, H, 0), PAINT_WALL, 4, 2)
	kit.ring(Transform3D(Basis.IDENTITY, Vector3(at.x, at.y, 0.0)), r, R * 1.45, -0.1, 0.06, PAINT_DARK)
	var y := at.y - r
	kit.face(Vector3(-r, y, 0), Vector3(r, y, 0), Vector3(r, y, -3), Vector3(-r, y, -3), PAINT_FLOOR, 4, 4)
	kit.face(Vector3(-r, y, -3), Vector3(r, y, -3), Vector3(r, at.y + r, -3), Vector3(-r, at.y + r, -3), PAINT_PALE, 4, 4)
	kit.face(Vector3(-r, y, 0), Vector3(-r, y, -3), Vector3(-r, at.y + r, -3), Vector3(-r, at.y + r, 0), PAINT_WALL, 3, 3)
	kit.face(Vector3(r, y, -3), Vector3(r, y, 0), Vector3(r, at.y + r, 0), Vector3(r, at.y + r, -3), PAINT_WALL, 3, 3)
	kit.box(Vector3(0, at.y + r - 0.1, -1.6), Vector3(1.8, 0.08, 0.2), Color(1.0, 0.85, 0.55, FightRoomKit.LAMP))
	for i in range(3):  # what there is to take: three things on three stands, to choose from
		kit.box(Vector3(-1.05 + 1.05 * i, y + 0.45, -1.5), Vector3(0.6, 0.9, 0.6), PAINT_DARK)
		kit.box(Vector3(-1.05 + 1.05 * i, y + 1.3, -1.5), Vector3(0.62, 0.8, 0.08), Color(0.9, 0.85, 0.7))
	if _leaves < 1.0:
		for x: float in [-1.0, 1.0]:
			var in_at := Vector3(x * (R * 0.62 + _leaves * R * 1.3), 2.3, 0.62)
			kit.box(in_at, Vector3(R * 1.24, 4.5, 0.16), PAINT_WALL)
			for k in range(4):
				kit.box(in_at + Vector3(0, -1.7 + 1.1 * k, 0.1), Vector3(R * 1.1, 0.12, 0.06), PAINT_DARK)


func _put_ring(key: String, kit: FightRoomKit, s: Dictionary, root: Node3D) -> void:
	var put := Transform3D(Basis.from_euler(Vector3(deg_to_rad(s["lean"]), deg_to_rad(s["turn"]), 0)), s["at"])
	if _open > 0.0:  # it is a door: it swings on its left hinge
		var hinge := put.origin + Vector3(-R * 1.15, 0, 0)
		put = Transform3D(Basis.IDENTITY, hinge) * Transform3D(Basis(Vector3.UP, -_open * 1.85), Vector3.ZERO) * Transform3D(put.basis, put.origin - hinge)
	kit.ring(put, R * 0.98, R * 1.09, -0.3, 0.14, PAINT_PALE)
	kit.ring(put, 0.0, R * 0.98, -0.3, -0.02, PAINT_DARK)
	for i in range(3):  # the needles are part of the frame: they stand, the wheel turns
		var a := deg_to_rad(90.0 - 120.0 * i)
		kit.box(put * Vector3(cos(a) * R * 1.13, sin(a) * R * 1.13, 0.0), Vector3(0.5, 0.2, 0.2), PAINT_DARK, put.basis * Basis(Vector3.BACK, a - PI / 2.0))
	var at: Vector3 = s["at"]
	if key == "a":
		for x: float in [-1.0, 1.0]:  # hinges and bolts: it is a door
			kit.box(Vector3(x * R * 1.2, at.y, 0.12), Vector3(0.5, 1.1, 0.24), PAINT_DARK)
	elif key == "b":
		kit.box(Vector3(at.x, 0.2, at.z - 0.2), Vector3(1.5, 0.4, 1.3), PAINT_DARK)
	else:
		for x: float in [-1.0, 1.0]:
			kit.box(Vector3(x * R * 1.12, at.y * 0.5, at.z), Vector3(0.22, at.y, 0.3), PAINT_DARK)
	for i in range(5):  # its cables
		var x := -1.4 + 0.7 * i
		var from := put * Vector3(x, -sqrt(maxf(0.1, R * R - x * x)), -0.15)
		kit.pipe(FightRoomKit.bow(from, Vector3(x * 1.3, 0.05, from.z + 0.5), Vector3(x * 1.9, 0.05, from.z + 3.0 * (1.0 if key != "c" else -1.0))), 0.09, PAINT_DARK)
	# the face lies on it
	var face := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * R * 2.0 * 0.98
	face.mesh = quad
	face.transform = put * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.03))
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = _face
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	face.material_override = mat
	root.add_child(face)
