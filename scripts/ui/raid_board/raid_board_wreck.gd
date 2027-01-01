class_name RaidBoardWreck
extends Node3D
## A truck that drove into a container: its tail goes up, its bonnet folds before the windscreen, and its tail comes down hard. Its lamps and its sign go down in steps, then they are dead for good. It stays with the
## container that bars its street. On the map the bar says it all, so there it is not seen. View only.

const TRUCK := preload("res://assets/raid/units/truck.glb")
## So far behind the middle of the container the truck's middle is (own heights): its nose is in its side.
const BEHIND := 1.02
## Its bonnet lies between these places along it (own heights); folded it is so long still, its fold stands so high, and it is so much wider.
const BONNET := Vector2(0.3, 0.82)
const SHORT := 0.42
const FOLD := 0.55
const SPLAY := 0.16
## Only what lies this high folds up (own heights): not its wheels.
const TIN := 0.3
## In so many steps it folds.
const FOLDS := 5
## Seconds after the container is down: it drives in, its tail is up, it lets go, it is down again; how far it still had to go, how high its tail goes
## (radians), about its front axle (own heights: up, along), and how much it springs when it is down again.
const RAMS := 0.12
const REARS := 0.36
const DROPS := 0.6
const CRASHES := 0.72
const RUN := 0.34
const TAIL := 0.42
## Its tail stays up so much of that: its nose is under the container.
const STAYS := 0.45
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
	while not fold_next():
		pass
	_node.mesh = _meshes[FOLDS - 1]
	var mat := RaidBoardParts.skin(look.body_high * look.metre, RaidBoardProps.ORDER, true)
	mat.set_shader_parameter(&"wear", WEAR)
	mat.set_shader_parameter(&"stain", look.rust)
	mat.set_shader_parameter(&"sign_color", Palette.VINYL_INK)
	_node.material_override = mat
	_mat = mat
	add_child(_node)


## Makes the next step in which a bonnet folds: all trucks share them. True when all are there.
static func fold_next() -> bool:
	if _meshes.size() < FOLDS:
		_meshes.append(_folded(_meshes.size() / float(FOLDS - 1)))
	return _meshes.size() == FOLDS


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


## How far (0 to 1) its bonnet is folded `seconds` after the container is down: a first crease as it drives in, the rest as its tail comes down.
static func folded(seconds: float) -> float:
	return 0.25 * smoothstep(RAMS, RAMS + 0.08, seconds) + 0.75 * smoothstep(DROPS, CRASHES, seconds)


## How high (radians) its tail stands then.
static func tail(seconds: float) -> float:
	var up := smoothstep(RAMS, REARS, seconds)
	var down := clampf((seconds - DROPS) / (CRASHES - DROPS), 0.0, 1.0)
	var springs := sin(PI * clampf((seconds - CRASHES) / 0.16, 0.0, 1.0)) * SPRINGS
	return TAIL * up * (1.0 - (1.0 - STAYS) * down * down) + springs


## How far (own heights) it pushes the container then.
static func pushes(seconds: float) -> float:
	return 0.1 * smoothstep(RAMS, RAMS + 0.14, seconds) + 0.12 * smoothstep(DROPS, CRASHES, seconds)


## It drives into the container, which is down since `seconds`.
func rams(seconds: float) -> void:
	_node.mesh = _meshes[roundi(folded(seconds) * (FOLDS - 1))]
	var to := Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, pushes(seconds) - RUN * (1.0 - clampf(seconds / RAMS, 0.0, 1.0))))
	_node.transform = to * Transform3D(Basis.IDENTITY, AXLE) * Transform3D(Basis(Vector3.RIGHT, tail(seconds)), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -AXLE)


## The truck's parts in one mesh, its bonnet folded by `share` (0 to 1).
static func _folded(share: float) -> ArrayMesh:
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
				var fold := 1.0 - absf(on * 2.0 - 1.0)
				var tin := smoothstep(TIN, TIN + 0.16, p.y)
				p.z = minf(p.z, BONNET.x) + maxf(0.0, p.z - BONNET.x) * lerpf(1.0, SHORT, share)
				points[n] = Vector3(p.x * (1.0 + SPLAY * share * fold), p.y + (FOLD * fold * tin - 0.2 * on * on * tin) * share, p.z)
			arrays[Mesh.ARRAY_VERTEX] = points
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, (it.mesh as ArrayMesh).surface_get_format(i) & CUSTOM)
	root.free()
	return out
