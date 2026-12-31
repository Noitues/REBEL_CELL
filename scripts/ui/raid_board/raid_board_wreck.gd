class_name RaidBoardWreck
extends Node3D
## A truck with a container on its bonnet: the cab is pressed down, its front wheels stand out. Its lamps and its sign go down in steps, then they are dead for good. It stays with the
## container that bars its street. On the map the bar says it all, so there it is not seen. View only.

const TRUCK := preload("res://assets/raid/units/truck.glb")
## So far behind the middle of the container the truck's middle is (own heights): its cab is under it.
const BEHIND := 1.0
## Its cab begins between these places along it (own heights, the front is 0.8), is this high still, and its wheels stand out so far.
const CAB := Vector2(-0.05, 0.3)
const PRESSED := 0.4
## Its sign goes out so many seconds after the blow; before that it dims in so many steps, by so much.
const DIES_AFTER := 1.9
const STEPS := 4.0
const DIMS := 0.6
const SPLAY := 0.13
const WEAR := 0.9
## It is there while the things of the raid are smaller than this share of their size on the map.
const SMALL := 0.6

## What a mesh says of how its own channels are kept: a copy has to say the same.
const CUSTOM := (Mesh.ARRAY_FORMAT_CUSTOM_MASK << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_FORMAT_CUSTOM_MASK << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT) \
		| (Mesh.ARRAY_FORMAT_CUSTOM_MASK << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT) | (Mesh.ARRAY_FORMAT_CUSTOM_MASK << Mesh.ARRAY_FORMAT_CUSTOM3_SHIFT)

static var _mesh: ArrayMesh
var look: RaidBoardLookData
var _mat: ShaderMaterial


func _init(p_look: RaidBoardLookData) -> void:
	look = p_look
	name = "Wreck"
	if _mesh == null:
		_mesh = _pressed()
	var node := MeshInstance3D.new()
	node.mesh = _mesh
	var mat := RaidBoardParts.skin(look.body_high * look.metre, RaidBoardProps.ORDER, true)
	mat.set_shader_parameter(&"wear", WEAR)
	mat.set_shader_parameter(&"stain", look.rust)
	mat.set_shader_parameter(&"sign_color", Palette.VINYL_INK)
	node.material_override = mat
	_mat = mat
	add_child(node)


## It stands at `at` (world) with its nose along `way`, at `bulk` of its size; `there`: the container is on it.
func stand(at: Vector3, way: Vector2, bulk: float, there: bool) -> void:
	visible = there and bulk < SMALL
	var nose := Vector3(way.x, 0.0, way.y)
	transform = Transform3D(Basis(Vector3.UP.cross(nose), Vector3.UP, nose).scaled(Vector3.ONE * look.body_high * bulk * look.metre), at)


## It has been under the container for `seconds`: how much of its lamps and its sign is still on.
func dying(seconds: float) -> void:
	var on := seconds < DIES_AFTER and not Settings.reduce_motion and not Settings.reduce_effects
	_mat.set_shader_parameter(&"sign_color", look.enemy.darkened(DIMS * floorf(STEPS * maxf(0.0, seconds) / DIES_AFTER) / STEPS) if on else Palette.VINYL_INK)
	_mat.set_shader_parameter(&"blink", 1.0 if on else 0.0)


## The truck's parts in one mesh, with its front pressed down.
static func _pressed() -> ArrayMesh:
	var out := ArrayMesh.new()
	var root := TRUCK.instantiate()
	for part in root.get_children():
		var it := part as MeshInstance3D
		if it == null:
			continue
		for i in it.mesh.get_surface_count():
			var arrays := it.mesh.surface_get_arrays(i)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for n in points.size():
				var p := it.transform * points[n]
				var front := smoothstep(CAB.x, CAB.y, p.z)
				points[n] = Vector3(p.x + signf(it.position.x) * SPLAY * front, p.y * lerpf(1.0, PRESSED, front), p.z)
			arrays[Mesh.ARRAY_VERTEX] = points
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, (it.mesh as ArrayMesh).surface_get_format(i) & CUSTOM)
	root.free()
	return out
