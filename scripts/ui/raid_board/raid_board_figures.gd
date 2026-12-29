class_name RaidBoardFigures
extends Node3D
## The units as models, for when the camera is close. Each is built round its own map symbol: the light it wears IS the
## symbol (the bike's two wheels are the 8, a trooper's shield the disc, a scout's cape the triangle, a truck's ram the
## square, a commander's mantle the star), so nothing has to be learned twice. View only: the marks say who stands where.

const BODY := preload("res://shaders/raid_board/raid_body.gdshader")
const INK := preload("res://shaders/raid_board/raid_body_ink.gdshader")
const BEAM := preload("res://shaders/raid_board/raid_beam.gdshader")
## A model is drawn this far (world units) towards the camera: the roofs before it do not hide it.
const IN_FRONT := 60.0
## How much of a model the foam hides (share of its height).
const SUNK := 0.16
const ORDER := 6
## How far a model leans back to the camera (0 upright, 1 flat to it); its light leans the rest.
const LEAN := 0.5
const TORCH := Vector2(95, 210)

var look: RaidBoardLookData
## The camera's basis: models face it.
var facing := Basis.IDENTITY
var _bodies: Dictionary = {}  # unit id -> MeshInstance3D
var _meshes: Dictionary = {}
var _beam: ArrayMesh
var _t := 0.0


func _init(p_look: RaidBoardLookData) -> void:
	look = p_look
	name = "Figures"


func clear() -> void:
	for b: Node in _bodies.values():
		b.queue_free()
	_bodies.clear()


## Shows `units` (id -> {unit, at: city metres, tint}) at `near` (0 = symbols on the map, 1 = models).
func place(units: Dictionary, near: float, delta: float) -> void:
	if not Settings.reduce_effects:
		_t += delta
	visible = near > 0.01
	if not visible:
		return
	for id: int in _bodies.keys():
		if not units.has(id):
			(_bodies[id] as Node).queue_free()
			_bodies.erase(id)
	var upright := Basis(facing.x, Vector3.UP, facing.x.cross(Vector3.UP))
	var stand := Basis(upright.get_rotation_quaternion().slerp(facing.get_rotation_quaternion(), LEAN))
	for id: int in units:
		var q: Dictionary = units[id]
		var u: Dictionary = q["unit"]
		if not _bodies.has(id):
			_bodies[id] = _make(u["kind"])
			add_child(_bodies[id])
		var b: MeshInstance3D = _bodies[id]
		var rock := sin(_t * 6.0 + id * 1.9) * 0.07 if int(u["hold"]) > 0 else 0.0
		b.basis = (stand * Basis(Vector3.BACK, rock)).scaled(Vector3.ONE * maxf(near, 0.01))
		b.position = Vector3(q["at"].x, 0, q["at"].y) * look.metre + facing.z * IN_FRONT
		var mat: ShaderMaterial = b.material_override
		mat.set_shader_parameter(&"sign_color", q["tint"])
		mat.set_shader_parameter(&"fire_color", look.fire)
		mat.set_shader_parameter(&"hot", 1.0 if u["by"] == "FIRE" and int(u["hold"]) > 0 else 0.0)
		mat.set_shader_parameter(&"dim", look.dark_body if u["dark"] else 1.0)
		for m: ShaderMaterial in [mat, mat.next_pass]:
			m.set_shader_parameter(&"sunk", look.body_high * look.metre * SUNK if u["by"] == "FOAM" and int(u["hold"]) > 0 else -100.0)
		_torch(b, q, near)


## In a BLACKOUT they go by torchlight: a beam on the street, the way they look.
func _torch(b: MeshInstance3D, q: Dictionary, near: float) -> void:
	var beam: MeshInstance3D = b.get_child(0)
	beam.visible = q["unit"]["dark"] and q["look"] != Vector2.ZERO and near > 0.5
	if beam.visible:
		var d: Vector2 = (q["look"] as Vector2).rotated(sin(_t * 1.7 + int(q["unit"]["id"])) * 0.22)
		beam.global_transform = Transform3D(Basis(Vector3(-d.y, 0, d.x), Vector3.UP, Vector3(d.x, 0, d.y)), Vector3(q["at"].x * look.metre, 0.4, q["at"].y * look.metre))


func _make(kind: String) -> MeshInstance3D:
	if not _meshes.has(kind):
		_meshes[kind] = _build(kind)
	var node := MeshInstance3D.new()
	node.mesh = _meshes[kind]
	node.material_override = RaidBoardParts.skin(look.body_high * look.metre, ORDER)
	if _beam == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for q: Array in [[Vector2(0, 0), 0.5], [Vector2(-0.5, 1), 0.0], [Vector2(0.5, 1), 1.0]]:
			st.set_uv(Vector2(q[1], q[0].y))
			st.add_vertex(Vector3(q[0].x * TORCH.x, 0, q[0].y * TORCH.y) * look.metre)
		_beam = st.commit()
	var beam := MeshInstance3D.new()
	var mat := ShaderMaterial.new()
	mat.shader = BEAM
	mat.render_priority = ORDER - 1
	beam.mesh = _beam
	beam.material_override = mat
	beam.top_level = true
	beam.visible = false
	node.add_child(beam)
	return node


func _build(kind: String) -> ArrayMesh:
	var p := RaidBoardParts.new(look.body_high * look.metre)
	var lean := -deg_to_rad(look.pitch_deg) * (1.0 - LEAN)
	var suit := look.body_color
	var dark := suit.darkened(0.45)
	var trim := suit.lightened(0.25)
	var visor := Color(look.body_lamp, RaidBoardParts.LAMP)
	match kind:
		"BIKE":
			# side on: its two lit wheels are the 8
			p.sign("BIKE", 0.42, Vector3(0, 0.3, 0.12), lean, dark)
			p.box(Vector3(0, 0.34, 0.02), Vector3(0.34, 0.2, 0.2), suit)
			p.box(Vector3(-0.02, 0.56, 0), Vector3(0.62, 0.1, 0.2), trim, Vector3(0, 0, -0.08))
			p.box(Vector3(0.36, 0.66, 0), Vector3(0.07, 0.26, 0.26), suit, Vector3(0, 0, 0.45))
			p.box(Vector3(0.46, 0.56, 0.06), Vector3(0.1, 0.09, 0.14), visor)
			p.box(Vector3(-0.08, 0.76, 0), Vector3(0.24, 0.36, 0.24), suit.lightened(0.1), Vector3(0, 0, -0.5))
			p.box(Vector3(0.14, 0.76, 0.12), Vector3(0.34, 0.08, 0.08), dark, Vector3(0, 0, -0.25))
			p.box(Vector3(0.1, 1.0, 0), Vector3(0.25, 0.23, 0.26), trim)
			p.box(Vector3(0.16, 0.99, 0.12), Vector3(0.17, 0.08, 0.06), visor)
		"TRUCK":
			# head on: the ram it drives into walls is the square
			p.box(Vector3(0, 0.62, -0.5), Vector3(1.0, 0.78, 0.8), suit.darkened(0.15))
			p.box(Vector3(0, 0.82, 0.0), Vector3(0.86, 0.34, 0.4), suit)
			p.box(Vector3(0, 0.86, 0.2), Vector3(0.7, 0.16, 0.04), visor)
			for x: float in [-0.5, 0.5]:
				p.box(Vector3(x, 0.14, 0.0), Vector3(0.18, 0.28, 0.34), dark)
			for x: float in [-0.3, 0.3]:
				p.box(Vector3(x, 1.06, -0.1), Vector3(0.22, 0.09, 0.12), Color(look.enemy, RaidBoardParts.LAMP))
			p.sign("TRUCK", 0.36, Vector3(0, 0.38, 0.34), lean, trim.darkened(0.1))
		"SCOUT":
			# a hooded cape, its lit hem the triangle
			for x: float in [-0.12, 0.12]:
				p.box(Vector3(x, 0.1, 0), Vector3(0.14, 0.24, 0.16), dark)
			p.sign("SCOUT", 0.42, Vector3(0, 0.42, 0.14), lean, suit)
			p.box(Vector3(0, 0.95, 0), Vector3(0.28, 0.26, 0.28), trim)
			p.box(Vector3(0, 0.95, 0.15), Vector3(0.22, 0.09, 0.08), visor)
			p.box(Vector3(0.2, 1.12, -0.1), Vector3(0.04, 0.6, 0.04), trim)
			p.box(Vector3(0.2, 1.44, -0.1), Vector3(0.09, 0.09, 0.09), Color(look.enemy, RaidBoardParts.LAMP))
		"COMMANDER":
			# the voice of the raid: a mantle cut as the star, a mast at each shoulder
			for x: float in [-0.14, 0.14]:
				p.box(Vector3(x, 0.12, 0), Vector3(0.17, 0.3, 0.2), dark)
			p.box(Vector3(0, 0.5, 0), Vector3(0.5, 0.52, 0.26), suit)
			for x: float in [-0.34, 0.34]:
				p.box(Vector3(x, 0.98, -0.12), Vector3(0.05, 0.7, 0.05), trim)
				p.box(Vector3(x, 1.34, -0.1), Vector3(0.18, 0.12, 0.1), trim)
				p.box(Vector3(x, 1.34, -0.03), Vector3(0.1, 0.06, 0.05), visor)
			p.sign("COMMANDER", 0.4, Vector3(0, 0.5, 0.24), lean, dark)
			p.box(Vector3(0, 1.04, 0), Vector3(0.3, 0.26, 0.3), trim)
			p.box(Vector3(0, 1.03, 0.16), Vector3(0.25, 0.08, 0.06), visor)
			p.box(Vector3(0, 1.2, 0.03), Vector3(0.42, 0.1, 0.4), dark)
		_:
			# behind a round riot shield, its lit rim the disc
			for x: float in [-0.13, 0.13]:
				p.box(Vector3(x, 0.15, 0), Vector3(0.18, 0.32, 0.2), dark)
			p.box(Vector3(0, 0.52, 0), Vector3(0.46, 0.4, 0.28), suit)
			for x: float in [-0.32, 0.32]:
				p.box(Vector3(x, 0.72, 0), Vector3(0.2, 0.18, 0.28), trim)
			p.sign("TROOPER", 0.31, Vector3(0, 0.44, 0.24), lean, dark)
			p.box(Vector3(0, 0.96, 0), Vector3(0.32, 0.28, 0.32), trim)
			p.box(Vector3(0, 0.95, 0.17), Vector3(0.27, 0.09, 0.06), visor)
	return p.commit()
