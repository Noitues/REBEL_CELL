class_name RaidBoardHideout
extends Node3D
## What burns where a raid ends: our shed on its lot, with fire in its windows, and the mast on it that gives way and falls. Only a
## picture: no rule knows of it.

const SHED := preload("res://assets/raid/props/shed.glb")
const MAST := preload("res://assets/raid/props/mast.glb")
## When the mast gives way (seconds after the fire is lit), and how long it falls.
const GIVES := 1.5
const FALLS := 0.7
## How far over it ends (radians), and where on the roof it stands (shares of the shed's height).
const LEANS := 1.15
const FOOT := Vector3(0.45, 1.0, 0.1)

var _mast: MeshInstance3D
var _age := 0.0


## Builds it: the shed `high` and the mast `mast_high` (world units), drawn at `order`, before its flames; the mast at
## `mast_order`, black against the smoke.
func build(look: RaidBoardLookData, high: float, mast_high: float, order: int, mast_order: int) -> void:
	var shed := _part(SHED, high, look, order)
	shed.scale = Vector3.ONE * high
	_mast = _part(MAST, mast_high, look, mast_order)
	_mast.scale = Vector3.ONE * mast_high
	_mast.position = FOOT * high


func _part(scene: PackedScene, high: float, look: RaidBoardLookData, order: int) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = RaidBoardDebris.mesh_of(scene)
	var skin := RaidBoardParts.skin(high, order, true)
	skin.set_shader_parameter(&"wear", 1.0)
	skin.set_shader_parameter(&"stain", look.rust)
	node.material_override = skin
	add_child(node)
	return node


func _process(delta: float) -> void:
	if _mast == null:
		return
	_age += delta
	var fallen := clampf((_age - GIVES) / FALLS, 0.0, 1.0)
	_mast.rotation.z = LEANS * fallen * fallen * fallen
