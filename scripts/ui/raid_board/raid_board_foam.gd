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

var look: RaidBoardLookData
## Its paint: body, bubbles.
var mats: Array[ShaderMaterial] = []
var _from := Vector2.ZERO  # where it burst
var _knots := PackedVector3Array()  # city metres x, y and how far each is from the middle of its street
var _faces := PackedInt32Array()
var _body := MeshInstance3D.new()
var _drops := MultiMesh.new()
var _spots := PackedVector2Array()  # of the drops, city metres
var _ways: Dictionary = {}  # key -> [from, to, wide], city metres


## Foam that burst at `from` over the points `road` (city metres); `takes` tells the seconds until it is so many metres out.
func _init(p_look: RaidBoardLookData, from: Vector2, road: PackedVector2Array, takes: Callable) -> void:
	look = p_look
	name = "Foam"
	_from = from
	_net(road)
	for shader: Shader in [BODY, DROP]:
		var mat := ShaderMaterial.new()
		mat.shader = shader
		mat.render_priority = RaidBoardEffects.OVER
		mats.append(mat)
	_body.material_override = mats[0]
	add_child(_body)
	_sprinkle(road, takes)
	_lay(takes, Callable())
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
func burn(from: Vector2, p_foam: Callable, takes: Callable) -> void:
	var far := func(p: Vector2) -> float: return takes.call(p.distance_to(from))
	_lay(p_foam, far)
	for i in _spots.size():
		var was := _drops.get_instance_custom_data(i)
		_drops.set_instance_custom_data(i, Color(was.r, was.g, far.call(_spots[i]), was.a))


## The last of it burns so many metres from `from`.
func farthest(from: Vector2) -> float:
	var out := 0.0
	for k in _knots:
		out = maxf(out, Vector2(k.x, k.y).distance_to(from))
	return out


## Something goes through it from `from` to `to`, `wide` across (city metres): the street is bare there, between lips of foam. The same `key` again moves it.
func carve(key: StringName, from: Vector2, to: Vector2, wide: float) -> void:
	if not _ways.has(key) and _ways.size() >= WAYS:
		_ways.erase(_ways.keys()[0])  # the oldest closes
	_ways[key] = [from, to, wide]
	_cut()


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


## The net: knots so near to the street that foam can lie on them, and how far each is from its middle.
func _net(road: PackedVector2Array) -> void:
	var reach := look.foam_wide * REACH
	var box := Rect2(road[0], Vector2.ZERO)
	for p in road:
		box = box.expand(p)
	box = box.grow(reach)
	var size := Vector2i((box.size / KNOT).ceil()) + Vector2i.ONE
	var far := PackedFloat32Array()
	far.resize(size.x * size.y)
	far.fill(INF)
	for i in road.size():
		var a := road[i]
		var b := road[i + 1] if i + 1 < road.size() and road[i + 1].distance_to(a) < look.foam_step * 1.6 else a
		var near := Rect2(a, Vector2.ZERO).expand(b).grow(reach)
		var low := Vector2i(((near.position - box.position) / KNOT).floor()).max(Vector2i.ZERO)
		var high := Vector2i(((near.end - box.position) / KNOT).ceil()).min(size - Vector2i.ONE)
		for y in range(low.y, high.y + 1):
			for x in range(low.x, high.x + 1):
				var p := box.position + Vector2(x, y) * KNOT
				var n := y * size.x + x
				far[n] = minf(far[n], p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)))
	var index := PackedInt32Array()
	index.resize(far.size())
	for n in far.size():
		index[n] = _knots.size() if far[n] <= reach else -1
		if far[n] <= reach:
			var p := box.position + Vector2(n % size.x, n / size.x) * KNOT
			_knots.append(Vector3(p.x, p.y, far[n]))
	for y in size.y - 1:
		for x in size.x - 1:
			var n := y * size.x + x
			var four := [index[n], index[n + 1], index[n + size.x], index[n + size.x + 1]]
			if not four.has(-1):
				_faces.append_array([four[0], four[1], four[2], four[1], four[3], four[2]])


## Writes the net with when foam comes to each knot and, once it burns, when fire does.
func _lay(foam: Callable, fire: Callable) -> void:
	var at := PackedVector3Array()
	var uv := PackedVector2Array()
	var when := PackedVector2Array()
	for k in _knots:
		var p := Vector2(k.x, k.y)
		var out := p.distance_to(_from)
		at.append(Vector3(p.x, 0.0, p.y) * look.metre)
		uv.append(Vector2(k.z, out))
		when.append(Vector2(foam.call(out), fire.call(p) if fire.is_valid() else 0.0))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = at
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = when
	arrays[Mesh.ARRAY_INDEX] = _faces
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_body.mesh = mesh
	_body.custom_aabb = AABB(Vector3.ONE * -2000.0, Vector3.ONE * 4000.0)


## Single bubbles beyond its edge, and the drops that fly before its front.
func _sprinkle(road: PackedVector2Array, takes: Callable) -> void:
	_drops.transform_format = MultiMesh.TRANSFORM_3D
	_drops.use_custom_data = true
	_drops.mesh = ball()
	var each := AT_EDGE + SPRAY
	GlLight.fill(_drops, road.size() * each)
	for i in road.size() * each:
		var on := road[i / each]
		var spray := i % each >= AT_EDGE
		var next := road[mini(i / each + 1, road.size() - 1)] - road[maxi(i / each - 1, 0)]
		var out := next.normalized().orthogonal() * (1.0 if _luck(i + 83) < 0.5 else -1.0)
		var p := on + out * look.foam_wide * (_luck(i + 53) * 1.1 if spray else lerpf(EDGE.x, EDGE.y, _luck(i + 53))) + next.normalized() * (_luck(i + 11) - 0.5) * look.foam_step
		var big := lerpf(SPRAY_BIG.x, SPRAY_BIG.y, _luck(i + 37)) if spray else lerpf(BUBBLE.x, BUBBLE.y, pow(_luck(i + 37), 2.0))
		_spots.append(p)
		_drops.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * big * 2.0 * look.metre), Vector3(p.x, look.foam_wide * 0.4 if spray else big * 0.6, p.y) * look.metre))
		_drops.set_instance_custom_data(i, Color(takes.call(p.distance_to(_from)), _luck(i + 5), 0.0, 2.0 if spray else 1.0))
	var node := MultiMeshInstance3D.new()
	node.multimesh = _drops
	node.material_override = mats[1]
	node.custom_aabb = AABB(Vector3.ONE * -2000.0, Vector3.ONE * 4000.0)
	add_child(node)


## A bubble, 1 across.
static func ball() -> SphereMesh:
	var out := SphereMesh.new()
	out.radial_segments = 12
	out.rings = 6
	return out


static func _luck(n: int) -> float:
	return RaidBoardEffects.luck(n)
