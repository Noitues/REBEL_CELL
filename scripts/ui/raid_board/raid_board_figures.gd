class_name RaidBoardFigures
extends Node3D
## The units as models, for when the camera is close: Halcyon's machines, each built round its own map symbol. The light
## it wears IS the symbol (the belt round the bike's wheels is the 8, a trooper's shield the disc, the three-legged
## scout's deck the triangle, the truck's ram the square, the commander's five-legged platform the star), so nothing has
## to be learned twice. Built by tools/art_pipeline/raid/build_raid_units.py, 1 high. View only: the marks say who stands
## where.

const BODY := preload("res://shaders/raid_board/raid_body.gdshader")
const INK := preload("res://shaders/raid_board/raid_body_ink.gdshader")
const BEAM := preload("res://shaders/raid_board/raid_beam.gdshader")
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
## How far a model leans back to the camera (0 upright, 1 flat to it); its light leans the rest.
const LEAN := 0.5
const TORCH := Vector2(95, 210)

var look: RaidBoardLookData
## The camera's basis: models face it.
var facing := Basis.IDENTITY
var _bodies: Dictionary = {}  # unit id -> MeshInstance3D
var _meshes: Dictionary = {}  # kind -> Mesh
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
		b.basis = (stand * Basis(Vector3.BACK, rock)).scaled(Vector3.ONE * maxf(near, 0.01) * look.body_high * look.metre)
		b.position = Vector3(q["at"].x, 0, q["at"].y) * look.metre + facing.z * IN_FRONT
		var mat: ShaderMaterial = b.material_override
		mat.set_shader_parameter(&"sign_color", q["tint"])
		mat.set_shader_parameter(&"fire_color", look.fire)
		mat.set_shader_parameter(&"hot", 1.0 if u["by"] == "FIRE" and int(u["hold"]) > 0 else 0.0)
		mat.set_shader_parameter(&"dim", look.dark_body if u["dark"] else 1.0)
		for m: ShaderMaterial in [mat, mat.next_pass]:
			m.set_shader_parameter(&"sunk", SUNK if u["by"] == "FOAM" and int(u["hold"]) > 0 else -100.0)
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
		_meshes[kind] = model(kind)
	var node := MeshInstance3D.new()
	node.mesh = _meshes[kind]
	node.material_override = RaidBoardParts.skin(1.0, ORDER)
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


## The mesh of a unit of `kind`, 1 high.
func model(kind: String) -> Mesh:
	var scene: Node = (MODELS[kind] as PackedScene).instantiate()
	var part: MeshInstance3D = scene.find_children("*", "MeshInstance3D", true, false)[0]
	var mesh := part.mesh
	scene.free()
	return mesh
