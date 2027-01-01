class_name RaidBoardDeadLamp
extends Node3D
## The street lamp over a BLIND PANIC: it is dead, its head has come off and hangs by its wire. View only, no clock of its own: `swing` says how it
## hangs. Its post has lost its upper half, so that all of it is in the picture. Lengths are own heights of a machine; x = the way its arm goes.

const POST := Vector3(0.08, 0.98, 0.08)
const ARM := Vector3(0.42, 0.06, 0.06)
const WIRE := Vector3(0.025, 0.26, 0.025)
const HEAD := Vector3(0.34, 0.12, 0.2)
const FOOT := Vector3(0.24, 0.1, 0.24)
## The head hangs by one end of it (radians), and swings so far (radians), so often a second.
const HANGS := 1.05
const SWINGS := 0.12
const BEATS := 0.4

var _wire := Node3D.new()


func _init(look: RaidBoardLookData) -> void:
	var mat := RaidBoardParts.skin(look.body_high * look.low_bulk * look.metre, RaidBoardProps.ORDER, true)
	var iron := look.rust.lerp(look.pavement, 0.6)
	var stands := RaidBoardParts.new(1.0)
	stands.box(Vector3.UP * POST.y * 0.5, POST, iron)
	stands.box(Vector3.UP * FOOT.y * 0.5, FOOT, iron.darkened(0.2))
	stands.box(Vector3(ARM.x * 0.5, POST.y, 0.0), ARM, iron)
	_piece(self, stands, mat)
	var hangs := RaidBoardParts.new(1.0)
	hangs.box(Vector3.DOWN * WIRE.y * 0.5, WIRE, iron.darkened(0.4))
	hangs.box(Vector3.DOWN * (WIRE.y + HEAD.x * 0.4), HEAD, iron.lightened(0.25), Vector3(0.0, 0.0, HANGS))
	_wire.position = Vector3(ARM.x, POST.y, 0.0)
	add_child(_wire)
	_piece(_wire, hangs, mat)


## It hangs as it does `t` seconds after it came loose.
func swing(t: float) -> void:
	_wire.rotation.z = SWINGS * (0.0 if Settings.reduce_motion else sin(TAU * BEATS * t))


func _piece(under: Node3D, parts: RaidBoardParts, mat: ShaderMaterial) -> void:
	var node := MeshInstance3D.new()
	node.mesh = parts.commit()
	node.material_override = mat
	under.add_child(node)
