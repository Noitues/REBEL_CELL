class_name WorldStreet
extends Node3D
## The street of one run in the World: the houses round it, their fronts, the wet road. It is built in pieces, a few milliseconds of a frame at a time
## (`work`), while the player still reads; `finish` builds what is left at once.

const ROAD := preload("res://shaders/world/world_road.gdshader")
## The road's mesh: metres along it either way, and across it from the far walls to the near side.
const LONG := 900.0
const ACROSS := Vector2(16, -420)

var site: int
var plan: WorldStreetPlan
var fronts := WorldStreetBuilder.new()
## Everything that needs the numbers the World shares.
var mats: Array[ShaderMaterial] = []
var near: CityNear
var road := MeshInstance3D.new()
## The longest piece built in one go so far (milliseconds): what a frame may stumble over.
var longest := 0.0
var _middle := Vector2.ZERO
var _house: ShaderMaterial
var _look: WorldLookData
var _metre := 0.1
var _done := false


func _init(p_site: int, p_plan: WorldStreetPlan, art_seed: int, house: ShaderMaterial, look: WorldLookData, metre: float) -> void:
	name = "Street"
	site = p_site
	plan = p_plan
	_house = house
	_look = look
	_metre = metre
	_middle = plan.point((plan.from_u + plan.to_u) * 0.5, 0.0)
	CityMeshes.of_session().prepare_spot(_middle, look.run_long * 0.5 + look.run_rim)
	fronts.begin(plan, art_seed, look.run_steps)
	visible = false


func is_done() -> bool:
	return _done


## Where the run's middle is (metres).
func middle() -> Vector2:
	return _middle


## Builds for about `ms` milliseconds; true when all stands.
func work(ms: float) -> bool:
	if _done:
		return true
	var start := Time.get_ticks_usec()
	var built := false
	if fronts.waits():
		return false
	while not built and Time.get_ticks_usec() - start < ms * 1000.0:
		var t := Time.get_ticks_usec()
		built = fronts.work()
		longest = maxf(longest, (Time.get_ticks_usec() - t) / 1000.0)
	if built and CityMeshes.of_session().is_spot_ready(_middle):
		_join()
	return _done


## Builds all that is left now.
func finish() -> void:
	if not _done:
		fronts.raise()
		_join()


func _join() -> void:
	near = CityMeshes.of_session().borrow_spot(_middle)
	var node := MeshInstance3D.new()
	node.name = "Houses"
	node.mesh = near.houses
	node.material_override = _house
	add_child(node)
	add_child(fronts.root)
	mats.append_array(fronts.mats.all)
	var wet := ShaderMaterial.new()
	wet.shader = ROAD
	mats.append(wet)
	road.name = "Wet"
	road.mesh = _ground()
	road.material_override = wet
	add_child(road)
	_done = true


func _ground() -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	var p := PackedVector3Array()
	var uv := PackedVector2Array()
	for k: Vector2 in [Vector2(-1, 0), Vector2(1, 0), Vector2(1, 1), Vector2(-1, 0), Vector2(1, 1), Vector2(-1, 1)]:
		var q := Vector2(k.x * LONG, lerpf(ACROSS.x, ACROSS.y, k.y))
		var c := plan.point(q.x, q.y) * _metre
		p.append(Vector3(c.x, 0.02, c.y))
		uv.append(q)
	a[Mesh.ARRAY_VERTEX] = p
	a[Mesh.ARRAY_TEX_UV] = uv
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return mesh


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		fronts.stop()
		if not _done:
			fronts.root.free()
			road.free()
