class_name WorldCore
extends Node3D
## Their HQ in the World: THE GENOME CORE (Solace's compound) at the size the city has room for, on a plinth over its cleared ground. It says what
## `CityViewTower` says: which powers of their boss are on, from the foot up, and whether its gate is open.

const MODEL := "res://assets/city/hq_compounds/solace/solace_compound.glb"
const SHADER := preload("res://shaders/world/world_core.gdshader")
const KINDS := {"hq_sx_neon": 1, "hq_sx_win": 2, "hq_sx_office": 2, "hq_sx_metal": 3, "hq_sx_glass": 3}
## The plinth: how much wider than the helix, and how high (metres).
const PLINTH := Vector2(1.12, 14.0)

var _mats: Array[ShaderMaterial] = []


func _init(wide: float, metre: float) -> void:
	name = "Core"
	var helix := (load(MODEL) as PackedScene).instantiate() as Node3D
	var box := AABB()
	for m: MeshInstance3D in helix.find_children("*", "MeshInstance3D", true, false):
		box = m.get_aabb() if box.size == Vector3.ZERO else box.merge(m.get_aabb())
	var k := wide * metre / maxf(box.size.x, box.size.z)
	helix.scale = Vector3.ONE * k
	var up := PLINTH.y * metre
	helix.position.y = up - box.position.y * k
	add_child(helix)
	for m: MeshInstance3D in helix.find_children("*", "MeshInstance3D", true, false):
		for s in m.mesh.get_surface_count():
			var from := m.mesh.surface_get_material(s)
			m.set_surface_override_material(s, _material(KINDS.get(from.resource_name if from != null else "", 0), up, box.size.y * k))
	var plinth := MeshInstance3D.new()
	var slab := BoxMesh.new()
	slab.size = Vector3(wide * PLINTH.x, PLINTH.y, wide * PLINTH.x) * metre
	plinth.mesh = slab
	plinth.position.y = up * 0.5
	plinth.material_override = _material(3, up, box.size.y * k)
	add_child(plinth)
	show_state([true, true, true, true, true], 0.0)


## Which fifths are lit, from the foot up, and how far the gate is open (0 to 1).
func show_state(bars: Array[bool], gate: float) -> void:
	var lit := PackedFloat32Array()
	for i in CityViewTower.BARS:
		lit.append(1.0 if i < bars.size() and bars[i] else 0.0)
	for m in _mats:
		m.set_shader_parameter(&"bars", lit)
		m.set_shader_parameter(&"gate", gate)


## Its materials, for the numbers the whole World shares.
func materials() -> Array[ShaderMaterial]:
	return _mats


func _material(kind: int, foot: float, high: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter(&"kind", kind)
	m.set_shader_parameter(&"foot", foot)
	m.set_shader_parameter(&"high", high)
	_mats.append(m)
	return m
