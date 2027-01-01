class_name RaidBoardFoam
extends Node3D
## Riot foam that has burst: ONE body that lies over the streets it covers, a net whose height its shader gives (raid_foam_body.gdshader), with
## single bubbles at its edge and spray before its front. View only. `RaidBoardEffects` makes it, moves it on and burns it.

const BODY := preload("res://shaders/raid_board/raid_foam_body.gdshader")
const DROP := preload("res://shaders/raid_board/raid_foam_drop.gdshader")
const HEAPS := "res://assets/raid/foam/heaps.png"  # read when it is drawn: a fresh checkout reads scripts before pictures
## Metres between the knots of the net.
const KNOT := 2.4
## It reaches so far past its width at most (times that): the edge is torn, and wider on the map.
const REACH := 2.1
## So many things may have gone through it.
const WAYS := 6
## Of a street's every point: so many bubbles at the edge, and of spray.
const AT_EDGE := 5
const SPRAY := 6
## Where the bubbles lie, past the middle (shares of its width), and how big they and the drops are (metres, least and most).
const EDGE := Vector2(1.0, 1.5)
const BUBBLE := Vector2(0.45, 1.5)
const SPRAY_BIG := Vector2(0.35, 1.25)

static var _ball: SphereMesh

var look: RaidBoardLookData
## Its paint: body, bubbles.
var mats: Array[ShaderMaterial] = []
var _shape: RaidBoardFoamShape
var _body := MeshInstance3D.new()
var _drops := MultiMesh.new()
var _ways: Dictionary = {}  # key -> [from, to, wide], city metres


## Foam that burst at `from` over the points `road` (city metres); `takes` tells the seconds until it is so many metres out. `shape`: all that has been
## worked out already.
func _init(p_look: RaidBoardLookData, from: Vector2, road: PackedVector2Array, takes: Callable, shape: RaidBoardFoamShape = null) -> void:
	look = p_look
	name = "Foam"
	_shape = shape
	if _shape == null:
		_shape = RaidBoardFoamShape.new(look, from, road, takes)
		_shape.make()
	for shader: Shader in [BODY, DROP]:
		var mat := ShaderMaterial.new()
		mat.shader = shader
		mat.render_priority = RaidBoardEffects.OVER
		mats.append(mat)
	_body.material_override = mats[0]
	add_child(_body)
	_sprinkle()
	_lay(_shape.arrays())
	mats[0].set_shader_parameter(&"heaps", load(HEAPS))
	tell(&"tone", look.foam_body)
	tell(&"metre", look.metre)
	tell(&"wide", look.foam_wide)
	tell(&"burst", Vector3(from.x, from.y, look.foam_crown_wide) * look.metre)
	tell(&"crown", look.foam_crown * look.metre)
	tell(&"shut", look.foam_shut + Vector2.ONE * look.hit_hold)
	tell(&"hollow", look.foam_hollow)
	tell(&"knee", look.foam_knee)
	tell(&"glow_far", look.fire_glow)


## Sets `key` of all its paint.
func tell(key: StringName, value: Variant) -> void:
	for m in mats:
		m.set_shader_parameter(key, value)


## Fire that began at `from` runs through it; `takes` tells the seconds it needs so many metres.
func burn(from: Vector2, takes: Callable) -> void:
	var far := func(p: Vector2) -> float: return takes.call(p.distance_to(from))
	_lay(_shape.laid(far))
	for i in _shape.spots.size():
		var was := _drops.get_instance_custom_data(i)
		_drops.set_instance_custom_data(i, Color(was.r, was.g, far.call(_shape.spots[i]), was.a))


## The last of it burns so many metres from `from`.
func farthest(from: Vector2) -> float:
	var out := 0.0
	for k in _shape.knots:
		out = maxf(out, Vector2(k.x, k.y).distance_to(from))
	return out


## Something goes through it from `from` to `to`, `wide` across (city metres): the street is bare there, between lips of foam. The same `key` again moves it.
func carve(key: StringName, from: Vector2, to: Vector2, wide: float) -> void:
	if not _ways.has(key) and _ways.size() >= WAYS:
		_ways.erase(_ways.keys()[0])  # the oldest closes
	_ways[key] = [from, to, wide]
	_cut()


## Whether one of those ways is where city point `p` is, or within `near` metres of it.
func bare_at(p: Vector2, near: float = 0.0) -> bool:
	return _ways.values().any(func(w: Array) -> bool: return Geometry2D.get_closest_point_to_segment(p, w[0], w[1]).distance_to(p) < float(w[2]) * 0.5 + near)


## Takes a way through it back.
func carve_none(key: StringName) -> void:
	if _ways.erase(key):
		_cut()


func _cut() -> void:
	var lines := PackedVector4Array()
	var wide := PackedFloat32Array()
	for w: Array in _ways.values():
		lines.append(Vector4(w[0].x, w[0].y, w[1].x, w[1].y) * look.metre)
		wide.append(float(w[2]) * 0.5 * look.metre)
	lines.resize(WAYS)
	wide.resize(WAYS)
	tell(&"ways", lines)
	tell(&"way_wide", wide)


## Puts the net there as `arrays` has it.
func _lay(arrays: Array) -> void:
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_body.mesh = mesh
	_body.custom_aabb = AABB(Vector3.ONE * -2000.0, Vector3.ONE * 4000.0)


func _sprinkle() -> void:
	_drops.transform_format = MultiMesh.TRANSFORM_3D
	_drops.use_custom_data = true
	_drops.mesh = ball()
	GlLight.fill(_drops, _shape.spots.size())
	for i in _shape.spots.size():
		_drops.set_instance_transform(i, _shape.places[i])
		_drops.set_instance_custom_data(i, _shape.told[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = _drops
	node.material_override = mats[1]
	node.custom_aabb = AABB(Vector3.ONE * -2000.0, Vector3.ONE * 4000.0)
	add_child(node)


## A bubble, 1 across.
static func ball() -> SphereMesh:
	if _ball == null:
		_ball = SphereMesh.new()
		_ball.radial_segments = 12
		_ball.rings = 6
	return _ball

