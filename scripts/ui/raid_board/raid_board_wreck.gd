class_name RaidBoardWreck
extends Node3D
## A truck with a container on its bonnet: the bonnet is crushed flat, its front wheels are pushed out, its tail goes up and stays up. Its lamps and its sign
## go down in steps, then they are dead for good. It stays with the container that bars its street. On the map the bar says it all, so there it is not seen. View only.

const TRUCK := preload("res://assets/raid/units/truck.glb")
## So far behind the middle of the container the truck's middle is (own heights): all of its bonnet is under it.
const BEHIND := 0.72
## Its bonnet lies between these places along it (own heights); crushed it is so long still, and so much wider.
const BONNET := Vector2(0.3, 0.82)
const SHORT := 0.9
const SPLAY := 0.16
## The container lies on it tilted so far (radians), its far edge on the road; so much of the tin stays under it at the least (own heights).
const LEANS := 0.4
const LEAST := 0.07
## In so many steps it gives way.
const FOLDS := 5
## Seconds after the container strikes it: its tail is up, it comes half down, it is crushed; how high its tail goes (radians), about its front axle (own
## heights: up, along), and how much it springs when it is down again.
const REARS := 0.16
const DROPS := 0.26
const CRASHES := 0.42
const TAIL := 0.42
## Its tail stays up so much of that.
const STAYS := 0.55
const AXLE := Vector3(0.0, 0.155, 0.5)
const SPRINGS := 0.05
## Its sign goes out so many seconds after the blow; before that it dims in so many steps, by so much.
const DIES_AFTER := 1.9
const STEPS := 4.0
const DIMS := 0.6
const WEAR := 0.9
## It is there while the things of the raid are smaller than this share of their size on the map.
const SMALL := 0.6

## What a mesh says of how its own channels are kept: a copy has to say the same.
const CUSTOM := (Mesh.ARRAY_FORMAT_CUSTOM_MASK << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_FORMAT_CUSTOM_MASK << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT) \
		| (Mesh.ARRAY_FORMAT_CUSTOM_MASK << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT) | (Mesh.ARRAY_FORMAT_CUSTOM_MASK << Mesh.ARRAY_FORMAT_CUSTOM3_SHIFT)

static var _meshes: Array[ArrayMesh] = []
var look: RaidBoardLookData
var _mat: ShaderMaterial
var _node := MeshInstance3D.new()


func _init(p_look: RaidBoardLookData) -> void:
	look = p_look
	name = "Wreck"
	if _meshes.is_empty():
		for i in FOLDS:
			_meshes.append(_folded(look, i / float(FOLDS - 1)))
	_node.mesh = _meshes[FOLDS - 1]
	var mat := RaidBoardParts.skin(look.body_high * look.metre, RaidBoardProps.ORDER, true)
	mat.set_shader_parameter(&"wear", WEAR)
	mat.set_shader_parameter(&"stain", look.rust)
	mat.set_shader_parameter(&"sign_color", Palette.VINYL_INK)
	_node.material_override = mat
	_mat = mat
	add_child(_node)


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


## How far (0 to 1) its bonnet is crushed `seconds` after the container struck it: most of it at once.
static func folded(seconds: float) -> float:
	return 0.7 * smoothstep(0.0, 0.06, seconds) + 0.3 * smoothstep(DROPS, CRASHES, seconds)


## How high (radians) its tail stands then.
static func tail(seconds: float) -> float:
	var up := smoothstep(0.0, REARS, seconds)
	var down := clampf((seconds - DROPS) / (CRASHES - DROPS), 0.0, 1.0)
	var springs := sin(PI * clampf((seconds - CRASHES) / 0.16, 0.0, 1.0)) * SPRINGS
	return TAIL * up * (1.0 - (1.0 - STAYS) * down * down) + springs


## How far (radians) the container is tilted then, its near edge on the bonnet.
static func tilts(seconds: float) -> float:
	return LEANS * (smoothstep(0.0, 0.05, seconds) + 0.35 * smoothstep(0.0, 0.05, seconds) * (1.0 - smoothstep(0.05, CRASHES, seconds)))


## The container is on it since `seconds`.
func gives(seconds: float) -> void:
	_node.mesh = _meshes[roundi(folded(seconds) * (FOLDS - 1))]
	_node.transform = Transform3D(Basis.IDENTITY, AXLE) * Transform3D(Basis(Vector3.RIGHT, tail(seconds)), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -AXLE)


## The truck's parts in one mesh, its bonnet crushed by `share` (0 to 1).
static func _folded(look: RaidBoardLookData, share: float) -> ArrayMesh:
	var out := ArrayMesh.new()
	var root := TRUCK.instantiate()
	for part in root.get_children():
		var it := part as MeshInstance3D
		if it == null:
			continue
		for i in it.mesh.get_surface_count():
			var arrays := it.mesh.surface_get_arrays(i)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var wheel := String(it.name).begins_with("wheel")
			for n in points.size():
				var p := it.transform * points[n]
				var on := clampf((p.z - BONNET.x) / (BONNET.y - BONNET.x), 0.0, 1.0)
				if wheel:  # it stands out, whole
					points[n] = p + Vector3(signf(it.position.x) * SPLAY * 0.5, 0.0, -0.1) * share * float(it.position.z > BONNET.x * 0.5)
					continue
				var deep := look.box_size.z / look.body_high
				var under := maxf(LEAST, (BEHIND + deep * 0.5 - p.z) * tan(LEANS) - 0.02)  # the container is over it there
				var torn := 0.05 * sin(p.x * 23.0 + p.z * 17.0)  # not one flat sheet
				p.z = minf(p.z, BONNET.x) + maxf(0.0, p.z - BONNET.x) * lerpf(1.0, SHORT, share)
				points[n] = Vector3(p.x * (1.0 + SPLAY * share * on), lerpf(p.y, minf(p.y, under + torn), share * smoothstep(0.0, 0.25, on)), p.z)
			arrays[Mesh.ARRAY_VERTEX] = points
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, (it.mesh as ArrayMesh).surface_get_format(i) & CUSTOM)
	root.free()
	return out
