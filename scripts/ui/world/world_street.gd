class_name WorldStreet
extends Node3D
## The street of one run in the World: the houses round it, their fronts, the wet road. It is built in pieces, a few milliseconds of a frame at a time
## (`work`), while the player still reads; `finish` builds what is left at once.

const ROAD := preload("res://shaders/world/world_road.gdshader")
## The road's mesh: metres along it either way, and across it from the far walls to the near side.
const LONG := 900.0
const ACROSS := Vector2(16, -420)

var site: int
## Which of the streets that share this place, and what the run has where, as it was asked for.
var stretch := 0
var kinds: Dictionary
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
## The near houses round it.
var houses: Node3D
var _look: WorldLookData
var _metre := 0.1
var _done := false
var _kept := {}  # boards that shine on their own


func _init(p_site: int, p_plan: WorldStreetPlan, art_seed: int, house: ShaderMaterial, look: WorldLookData, metre: float, p_kinds: Dictionary = {}) -> void:
	kinds = p_kinds
	name = "Street"
	site = p_site
	plan = p_plan
	_house = house
	_look = look
	_metre = metre
	_middle = plan.point((plan.from_u + plan.to_u) * 0.5, 0.0)
	CityMeshes.of_session().prepare_spot(_middle, look.run_long * 0.5 + look.run_rim)
	fronts.begin(plan, art_seed, look, kinds)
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


## The front that room `id` ("r<step>_<lane>") is in: {uid, left, right (metres of the city, at its foot), high (metres), along, out (the way it looks)}.
func front_of(id: String) -> Dictionary:
	var h := plan.house_of(id)
	if h.is_empty():
		return {}
	var v := float(h["v"]) - WorldStreetPlan.SKIN
	var half := float(h["wide"]) * 0.5
	return {"uid": h["uid"], "left": plan.point(float(h["u"]) - half, v), "right": plan.point(float(h["u"]) + half, v), "high": float(h["high"]), "along": plan.along, "out": -plan.far}


## The boards that hang here and say `word` (a corporation's name), the nearest to room `id` first: see WorldStreetBuilder.signs.
func signs_with(word: String, id: String) -> Array[Dictionary]:
	var u := float(plan.house_of(id).get("u", 0.0))
	var out: Array[Dictionary] = fronts.signs.filter(func(s: Dictionary) -> bool: return word.to_upper() in String(s["words"]))
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var da := absf(float(a["u"]) - u)
		var db := absf(float(b["u"]) - u)
		return da < db if da != db else String(a["id"]) < String(b["id"]))
	return out


## The front of room `id` alone: `dark` (0 to 1) its lights are out, and the lamps before it with what they throw, `ours` (0 to 1) our own light has climbed it, in four steps from the door.
func set_front_light(id: String, dark: float, ours: float) -> void:
	var h := plan.house_of(id)
	if h.is_empty():
		return
	for m: ShaderMaterial in mats:
		m.set_shader_parameter(&"street_fall", Vector3(h["u"], float(h["wide"]) * 0.5 + _look.fall_reach, dark))
	var kept: Array[Node] = []
	for s: Dictionary in fronts.signs:
		if s["uid"] == h["uid"] and s["id"] in _kept:
			kept.append_array(_boards(s))
	fronts.on_house(h["uid"], &"dark", dark, kept)
	fronts.on_house(h["uid"], &"ours", floorf(clampf(ours, 0.0, 1.0) * 4.0) * 0.25 * (float(h["high"]) + 2.0), kept)


## One lamp on the front of room `id`, `up` metres high, that shines on it in hard steps whatever is dark; black: none.
func set_front_lamp(id: String, color: Color, up: float) -> void:
	var h := plan.house_of(id)
	if h.is_empty():
		return
	for m: ShaderMaterial in mats:
		m.set_shader_parameter(&"front_lamp", Vector4(h["u"], float(h["wide"]) * 0.5, up, _look.lamp_reach))
		m.set_shader_parameter(&"front_lamp_light", color)


## Board `id` (WorldStreetBuilder.signs) shines whatever goes dark round it: `out` 0 full, 1 out. Below 0 it is one of the others again.
func keep_sign(id: String, out: float) -> void:
	for s: Dictionary in fronts.signs:
		if s["id"] == id:
			if out < 0.0:
				_kept.erase(id)
			else:
				_kept[id] = true
			for n: GeometryInstance3D in _boards(s):
				n.set_instance_shader_parameter(&"dark", 0.0 if out < 0.0 else (-1.0 if out == 0.0 else out))


func _boards(s: Dictionary) -> Array[Node]:
	var n: Node = s["node"]
	var out: Array[Node] = [n]
	var wet := n.get_parent().get_node_or_null("Wet_" + n.name)
	if wet != null:
		out.append(wet)
	return out


## Builds all that is left now.
func finish() -> void:
	if not _done:
		fronts.raise()
		_join()


func _join() -> void:
	near = CityMeshes.of_session().borrow_spot(_middle)
	houses = near.stand("Houses", _house)
	add_child(houses)
	add_child(fronts.root)
	mats.append_array(fronts.mats.all)
	var wet := ShaderMaterial.new()
	wet.shader = ROAD
	mats.append(wet)
	fronts.also(wet)
	wet.set_shader_parameter(&"wall_light", fronts.thrown)
	wet.set_shader_parameter(&"shop_throw", _look.shop_throw)
	wet.set_shader_parameter(&"shop_reach", _look.shop_reach)
	wet.set_shader_parameter(&"car_long", _look.car_long)
	road.name = "Wet"
	road.mesh = _ground()
	road.material_override = wet
	add_child(road)
	World.outdoors(self)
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
