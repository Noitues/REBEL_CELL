class_name WorldShutters
extends RefCounted
## The roll shutters before the bays of a run's street: down before every room the run cannot go to now, half of them a hand's breadth open on a lit slit;
## they roll up where the run can go or has been. They hang in the houses' own holders and go with `clear`.

const SHUTTER := preload("res://shaders/world/world_shutter.gdshader")

var _nodes: Dictionary = {}  # bay -> [mesh, its reflection]
var _up: Dictionary = {}
var _goal: Dictionary = {}
var _slit: Dictionary = {}
## Seconds until each may come down for the first time: they fall one after another along the street as it comes into sight.
var _wait: Dictionary = {}
var _mat := ShaderMaterial.new()


## Hangs one before every bay of `street`, rolled up; `kinds`: bay -> the kind of its room, for the colour of the slit.
func _init(street: WorldStreet, kinds: Dictionary) -> void:
	var look: Dictionary = StreetRouteConfigData.shipped().world
	_mat.shader = SHUTTER
	_mat.set_shader_parameter(&"street_at", street.mats[0].get_shader_parameter(&"street_at"))  # the World told it before they hung
	street.mats.append(_mat)
	street.fronts.also(_mat)
	var ids: Array = street.fronts.rooms.keys()
	IdSort.sort_ids(ids)
	for i in ids.size():
		var bay: MeshInstance3D = street.fronts.rooms[ids[i]]
		var box := bay.mesh.get_aabb()
		var quad := QuadMesh.new()
		quad.size = Vector2(box.size.x, box.size.y)
		var node := MeshInstance3D.new()
		node.name = "Shutter_" + String(ids[i])
		node.mesh = quad
		node.material_override = _mat
		node.position = Vector3(box.get_center().x, box.get_center().y, box.end.z - float(look["shutter_in"]))
		var twin := node.duplicate() as MeshInstance3D
		twin.custom_aabb = AABB(Vector3(-500, -60, -500), Vector3(1000, 120, 1000))
		var luck := WorldStreetPlan.luck(i)
		var ajar := i % 2 == 0
		var c := RoomMaterial.color_of(String(kinds.get(ids[i], "terminal")), false)
		c.a = 1.0 if ajar else 0.0
		for n: MeshInstance3D in [node, twin]:
			bay.get_parent().add_child(n)
			n.set_instance_shader_parameter(&"wide", quad.size)
			n.set_instance_shader_parameter(&"luck", luck)
			n.set_instance_shader_parameter(&"inside", c)
		twin.set_instance_shader_parameter(&"mirror", 1.0)
		_nodes[ids[i]] = [node, twin]
		_slit[ids[i]] = lerpf(float(look["slit"][0]), float(look["slit"][1]), luck) if ajar else 0.0
		_goal[ids[i]] = _slit[ids[i]]
		_wait[ids[i]] = i * float(look["shutter_each"])
		_hang(ids[i], 1.0)


## The room behind bay `id` can be seen from now on, or not any more.
func open(id: String, on: bool) -> void:
	_goal[id] = 1.0 if on else float(_slit.get(id, 0.0))


## Rolls them on by `delta` seconds; `at_once` without motion.
func roll(delta: float, at_once: bool) -> void:
	for id: String in _goal:
		var late := maxf(0.0, delta - float(_wait[id]))
		_wait[id] = 0.0 if at_once else maxf(0.0, float(_wait[id]) - delta)
		if _up[id] != _goal[id] and (at_once or late > 0.0):
			_hang(id, _goal[id] if at_once else move_toward(_up[id], _goal[id], late / float(StreetRouteConfigData.shipped().world["shutter_s"])))


## How far the one before bay `id` is up (0 to 1).
func up_of(id: String) -> float:
	return float(_up.get(id, 0.0))


func _hang(id: String, up: float) -> void:
	_up[id] = up
	for n: MeshInstance3D in _nodes[id]:
		n.visible = up < 1.0
		n.set_instance_shader_parameter(&"up", up)


## Takes them down.
func clear() -> void:
	for pair: Array in _nodes.values():
		for n: Variant in pair:
			if is_instance_valid(n):
				(n as Node).queue_free()
	_nodes.clear()
	_wait.clear()
	_goal.clear()
