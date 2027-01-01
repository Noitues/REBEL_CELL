class_name RaidBoardAfterShot
extends Node3D
## What is left of a shot once it is over: the muzzle glows on, small, and a thin thread of smoke hangs on its way. Both go slowly and never flash. View only.

const ORDER := 13
const POINTS := 22
## How old the star of the muzzle looks as it begins and as it is gone.
const AGE := Vector2(0.1, 1.0)
## The thread wavers so far aside and is so wide at its ends (shares of a machine's height), and it is so dense.
const WAVERS := 0.035
const WIDE := Vector2(0.018, 0.05)
const DENSE := 0.55

var _look: RaidBoardLookData
var _star := MeshInstance3D.new()
var _smoke := MeshInstance3D.new()
var _t := INF


func _init(look: RaidBoardLookData) -> void:
	_look = look
	name = "AfterShot"
	visible = false
	_star.mesh = PlaneMesh.new()
	(_star.mesh as PlaneMesh).size = Vector2.ONE
	var light := ShaderMaterial.new()
	light.shader = RaidBoardGunfire.STAR
	light.render_priority = ORDER + 1
	light.set_shader_parameter(&"tone", look.shot_color)
	_star.material_override = light
	add_child(_star)
	var grey := StandardMaterial3D.new()
	grey.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	grey.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	grey.cull_mode = BaseMaterial3D.CULL_DISABLED
	grey.vertex_color_use_as_albedo = true
	grey.render_priority = ORDER
	_smoke.material_override = grey
	add_child(_smoke)


func clear() -> void:
	_t = INF
	visible = false
	_smoke.mesh = null


## The shot from world point `from` to `to` is over; a machine is `high` world units tall, the camera stands as `facing` says. Without `to` no smoke hangs on its way.
func begin(from: Vector3, high: float, facing: Basis, to: Vector3 = Vector3.INF) -> void:
	if Settings.reduce_effects:
		return
	_t = 0.0
	visible = true
	glows(from, high, facing)
	if to == Vector3.INF:
		return
	var across := (to - from).cross(facing.z).normalized()
	var points := PackedVector3Array()
	var tones := PackedColorArray()
	for i in POINTS:
		var s := i / float(POINTS - 1)
		var at := from.lerp(to, s) + (across * sin(s * 17.0 + 1.0) * WAVERS * sin(PI * s) + Vector3.UP * 0.5 * WAVERS * sin(s * 7.0)) * high
		var half := across * high * lerpf(WIDE.x, WIDE.y, RaidBoardEffects.luck(i)) * 0.5
		points.append_array([at - half, at + half])
		var tone := Color(_look.dust_color.lightened(0.35), DENSE * smoothstep(0.0, 0.08, s) * lerpf(1.0, 0.7, s))
		tones.append_array([tone, tone])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_COLOR] = tones
	var strip := ArrayMesh.new()
	strip.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLE_STRIP, arrays)
	_smoke.mesh = strip


## Whether anything of it is still there.
func on() -> bool:
	return _t < INF


## The muzzle is at world point `at` now.
func glows(at: Vector3, high: float, facing: Basis) -> void:
	_star.transform = Transform3D(Basis(facing.x, facing.z, -facing.y).scaled(Vector3.ONE * high * _look.number(&"AFTER_GLOW")), at + facing.z * high * 0.05)


func advance(delta: float) -> void:
	if _t == INF:
		return
	_t += delta
	var gone := clampf(_t / _look.number(&"AFTER_LASTS"), 0.0, 1.0)
	(_star.material_override as ShaderMaterial).set_shader_parameter(&"age", lerpf(AGE.x, AGE.y, gone))
	(_smoke.material_override as StandardMaterial3D).albedo_color = Color(Palette.NO_TINT, 1.0 - gone * gone)
	if gone >= 1.0:
		clear()
