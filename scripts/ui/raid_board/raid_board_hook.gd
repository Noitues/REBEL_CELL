class_name RaidBoardHook
extends Node3D
## What a container hangs on before it is let go (CRUSH, ROADBLOCK FOR GOOD): a cable from above the picture, its hook, and four slings to the corners of
## the lid. When the container falls the hook is pulled up and is gone. View only.

## All in metres of the city: how thick cable and slings are, how high the hook hangs over the lid, its size, how long the cable is.
const CABLE := 1.1
const SLING := 0.6
const OVER := 8.0
const HOOK := 3.4
const LONG := 260.0
## The slings go to so much of the lid's length and width.
const LID := 0.44
## It is gone so many seconds after it let go, and is so high up then.
const GONE := 0.45
const PULLED := 90.0

var _metre := 1.0
var _parts: Array[MeshInstance3D] = []  # cable, hook, four slings


func _init(look: RaidBoardLookData) -> void:
	name = "Hook"
	_metre = look.metre
	visible = false
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = look.asphalt.darkened(0.5)
	mat.render_priority = RaidBoardProps.ORDER
	var yellow := mat.duplicate() as StandardMaterial3D
	yellow.albedo_color = look.jam
	for i in 6:
		var part := MeshInstance3D.new()
		part.mesh = BoxMesh.new()
		part.material_override = yellow if i == 1 else mat
		add_child(part)
		_parts.append(part)


## It holds a lid whose middle is at `lid` (world), `along` and `across` = half of its length and of its width (world). `since` = seconds since it let go,
## less than 0 while it holds.
func hold(lid: Vector3, along: Vector3, across: Vector3, since: float) -> void:
	visible = since < GONE
	if not visible:
		return
	var up := pow(maxf(0.0, since) / GONE, 1.5) * PULLED
	var hook := lid + Vector3.UP * (OVER + up) * _metre
	_span(_parts[0], hook, hook + Vector3.UP * LONG * _metre, CABLE)
	_span(_parts[1], hook - Vector3.UP * HOOK * 0.5 * _metre, hook + Vector3.UP * HOOK * 0.5 * _metre, HOOK)
	for i in 4:
		var corner := (along * (1.0 if i < 2 else -1.0) + across * (1.0 if i % 2 == 0 else -1.0)) * LID * 2.0
		_span(_parts[2 + i], hook, lid + corner if since < 0.0 else hook + corner * 0.25 + Vector3.DOWN * OVER * 0.8 * _metre, SLING)


## `part` is a bar `thick` metres thick from `a` to `b` (world).
func _span(part: MeshInstance3D, a: Vector3, b: Vector3, thick: float) -> void:
	var up := b - a
	var side := up.cross(Vector3.RIGHT if absf(up.normalized().x) < 0.9 else Vector3.BACK).normalized()
	part.transform = Transform3D(Basis(side * thick * _metre, up, side.cross(up.normalized()) * thick * _metre), (a + b) * 0.5)
