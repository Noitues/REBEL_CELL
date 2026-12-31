class_name RaidBoardTrails
extends Node3D
## Ribbons that things draw behind them, for when the camera is down in the street: flat in the picture, one hard-edged colour, wide at the head and run
## out to a point. Whoever draws one says every frame where it runs; no clock in here.

const ORDER := 8

## Whether they are seen through whatever stands or lies on them.
var over := false
## Whether what lies on the street stays under them (what stands before them still hides them).
var on_street := false
var _ribbons: Dictionary = {}  # key -> MeshInstance3D


func _init() -> void:
	name = "Trails"


func clear() -> void:
	for node: Node in _ribbons.values():
		node.queue_free()
	_ribbons.clear()


## Whether ribbon `key` is in the picture.
func has(key: String) -> bool:
	return _ribbons.has(key)


## Ribbon `key` runs through `points` (world places, the head first), `wide` world units at its head, in `tone`, seen by a camera that looks along
## `eye`; `above` = how many others it lies on. Fewer than two points: it is gone.
func draw(key: String, points: PackedVector3Array, wide: float, tone: Color, eye: Vector3, above: int = 0) -> void:
	var node: MeshInstance3D = _ribbons.get(key)
	if points.size() < 2 or Settings.reduce_motion or Settings.reduce_effects:
		if node != null:
			node.queue_free()
			_ribbons.erase(key)
		return
	if node == null:
		node = MeshInstance3D.new()
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.albedo_color = tone
		mat.render_priority = ORDER + above
		if over or on_street:
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.no_depth_test = over
		node.material_override = mat
		add_child(node)
		_ribbons[key] = node
	(node.material_override as StandardMaterial3D).albedo_color = tone
	node.mesh = strip(points, wide, eye)


## The ribbon through `points` as a strip of triangles that faces `eye`.
static func strip(points: PackedVector3Array, wide: float, eye: Vector3) -> ArrayMesh:
	var v := PackedVector3Array()
	for i in points.size():
		var along := points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]
		var side := along.cross(eye).normalized() * wide * 0.5 * (1.0 - float(i) / (points.size() - 1))
		v.append(points[i] + side)
		v.append(points[i] - side)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLE_STRIP, a)
	return out
