class_name RaidHouseFire
extends Node3D
## The house at the site burns: flames out of its windows, smoke off its roof. Its place is the city's (world units), as flames and smoke
## face the camera; `grow` runs from nothing (0) to all of it (1), and it needs nothing else to be told.

const FLAME := preload("res://shaders/raid_board/raid_flame.gdshader")
const PLUME := preload("res://shaders/raid_board/raid_plume.gdshader")
const LOOK: RaidEndLookData = preload("res://content/config/raid_end_look.tres")
## What the flame shader takes as down in the street.
const NEAR := 0.6
## How far its fire has run when all of it burns (the shaders' metres), and how far before the wall a flame is drawn (world units).
const ALL := 620.0
const BEFORE := 0.35
## The smoke starts with the fire, not after it.
const AT_ONCE := 0.0
const SMOKE_OVER := 4
const FLAME_OVER := 5

var _mats: Array[ShaderMaterial] = []


## Lights the windows `windows` ([[middle, half size, order], ...], metres) of a house of size `size` that stands at `place`.
func build(windows: Array, size: Vector3, place: Transform3D) -> void:
	name = "Fire"
	top_level = true
	global_transform = Transform3D.IDENTITY
	var metre := place.basis.get_scale().x
	var lit: Array = []
	for i in windows.size():
		if RaidBoardEffects.luck(i * 3 + 1) < LOOK.flame_some:
			lit.append(windows[i])
	var card := QuadMesh.new()
	card.size = Vector2.ONE
	card.center_offset = Vector3(0, 0.5, 0)
	var flames := _swarm("Flames", card, FLAME, lit.size(), FLAME_OVER)
	for i in lit.size():
		var half: Vector2 = lit[i][1]
		var tall := lerpf(0.75, 1.25, RaidBoardEffects.luck(i * 5 + 2))
		var foot := place * ((lit[i][0] as Vector3) - Vector3.UP * half.y * 0.9)
		flames.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(half.x * 2.0 * LOOK.flame_size.x, half.y * 2.0 * LOOK.flame_size.y * tall, 1.0) * metre), foot))
		flames.set_instance_custom_data(i, Color(float(lit[i][2]) * 60.0, RaidBoardEffects.luck(i + 40), BEFORE))
	var puff := QuadMesh.new()
	puff.size = Vector2.ONE
	var smoke := _swarm("Smoke", puff, PLUME, LOOK.smoke_clouds, SMOKE_OVER)
	for i in LOOK.smoke_clouds:
		var on := Vector3((RaidBoardEffects.luck(i + 3) - 0.5) * size.x * 0.5, size.y, -size.z * (0.3 + 0.4 * RaidBoardEffects.luck(i + 9)))
		smoke.set_instance_transform(i, Transform3D(Basis.IDENTITY, place * on))
		smoke.set_instance_custom_data(i, Color(AT_ONCE, RaidBoardEffects.luck(i + 17), float(i) / LOOK.smoke_clouds, LOOK.smoke_high * metre))
	_mats[1].set_shader_parameter(&"tone", LOOK.smoke_tone)
	grow(0.0)


## How much of it burns (0 to 1).
func grow(share: float) -> void:
	visible = share > 0.0
	for m in _mats:
		m.set_shader_parameter(&"front", ALL * share)


## Its materials: they hear of blackouts and the camera as the city's do.
func materials() -> Array[ShaderMaterial]:
	return _mats


func _swarm(called: String, mesh: Mesh, shader: Shader, count: int, over: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = count
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.render_priority = over
	mat.set_shader_parameter(&"bulk", NEAR)
	_mats.append(mat)
	var node := MultiMeshInstance3D.new()
	node.name = called
	node.multimesh = mm
	node.material_override = mat
	node.custom_aabb = AABB(Vector3.ONE * -2000.0, Vector3.ONE * 4000.0)
	add_child(node)
	return mm
