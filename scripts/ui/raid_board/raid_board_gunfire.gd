class_name RaidBoardGunfire
extends Node3D
## Shots on the raid board: a star of light at the muzzle, tracers that run from it, and the light both throw on the street, the walls and whoever
## stands there. The light holds as long as they shoot and does not go off between shots: it never flashes. It hurts nobody: that is for the rules. View only.

const STAR := preload("res://shaders/raid_board/raid_flash.gdshader")
## Before the machines and the dust.
const ORDER := 14
## A tracer: its core and the light round it (world units across), how bright each is.
const THICK: Array[float] = [0.09, 0.3]
const BRIGHT: Array[float] = [2.6, 0.6]
## Tracers that fly far are so many streaks, each so long a share of the way, and run it so often a second.
const STREAKS := 3
const STREAK_LONG := 0.13
const STREAK_FAST := 1.3
## The star wavers so much, slowly (share, beats a second).
const WAVERS := 0.1
## The star where it strikes is so far before it (shares of its size), clear of the armour.
const BEFORE := 0.9
const BEATS := 2.2
## How old (0 to 1) the star looks at full light, and how old when it is going.
const STAR_AGE := Vector2(0.06, 0.75)

var look: RaidBoardLookData
var _shooters: Dictionary = {}  # key -> {from, to: world points, left: seconds, t, big, star: MeshInstance3D, bolts: Array of [core, light]}
var _facing := Basis.IDENTITY


## The shot stands as it is: a name stands on it.
var still := false


func _init(p_look: RaidBoardLookData) -> void:
	look = p_look
	name = "Gunfire"


func clear() -> void:
	for key: int in _shooters.keys():
		_drop(key)


## Shooter `key` shoots from world point `from` at `to` for `seconds` from now; called again while it does, it goes on from there. `big`: how large its
## star is (world units); `facing`: the camera's basis; `streaks`: tracers that fly, not one line of them; `ends`: how large the star is where it strikes (0: none).
func shoot(key: int, from: Vector3, to: Vector3, seconds: float, big: float, facing: Basis, streaks: bool = false, ends: float = 0.0) -> void:
	_facing = facing
	if not _shooters.has(key):
		_shooters[key] = {"t": 0.0, "star": _star(), "end": _star() if ends > 0.0 else null, "bolts": [], "streaks": streaks}
		for i in (STREAKS if streaks else 1) * 2:
			_shooters[key]["bolts"].append(_bolt(i % 2))
	(_shooters[key] as Dictionary).merge({"from": from, "to": to, "left": seconds, "big": big, "ends": ends}, true)
	_show(_shooters[key])


## Whether anybody shoots now.
func on() -> bool:
	return not _shooters.is_empty()


## The lights it throws now: world x, z, how far each reaches (world units), how strong it is.
func lights() -> PackedVector4Array:
	var out := PackedVector4Array()
	for q: Dictionary in _shooters.values():
		var strong := look.number(&"SHOT_LIGHT") * _strength(q)
		var from: Vector3 = q["from"]
		var to: Vector3 = q["to"]
		out.append(Vector4(from.x, from.z, look.number(&"SHOT_REACH") * look.metre, strong))
		if q["end"] != null:  # one light from the one to the other
			out.append(Vector4((from.x + to.x) * 0.5, (from.z + to.z) * 0.5, look.number(&"SHOT_REACH") * look.metre * 0.8, strong))
		if to.y < look.number(&"SHOT_LOW") * look.metre:  # one into the air lights nothing where it ends
			out.append(Vector4(to.x, to.z, look.number(&"SHOT_REACH") * look.metre * 0.8, strong))
	return out


func advance(delta: float) -> void:
	for key: int in _shooters.keys():
		var q: Dictionary = _shooters[key]
		q["t"] = float(q["t"]) + delta * (look.peak_pace if still else 1.0)
		q["left"] = float(q["left"]) - delta
		if float(q["left"]) <= 0.0:
			_drop(key)
		else:
			_show(q)


## How bright shooter `q` is: at once, and it goes in its last moments.
func _strength(q: Dictionary) -> float:
	var wave := 1.0 if Settings.reduce_effects else 1.0 - WAVERS * (0.5 + 0.5 * sin(TAU * BEATS * float(q["t"])))
	return wave * smoothstep(0.0, look.number(&"SHOT_FADES"), float(q["left"]))


func _show(q: Dictionary) -> void:
	var strong := _strength(q)
	var from: Vector3 = q["from"]
	var way := (q["to"] as Vector3) - from
	var star: MeshInstance3D = q["star"]
	star.transform = Transform3D(Basis(_facing.x, _facing.z, -_facing.y).scaled(Vector3.ONE * float(q["big"])), from)  # its card lies flat: it is turned to the camera
	(star.material_override as ShaderMaterial).set_shader_parameter(&"age", lerpf(STAR_AGE.y, STAR_AGE.x, strong))
	if q["end"] != null:  # it burns brightest where it strikes, before the armour
		var end: MeshInstance3D = q["end"]
		end.transform = Transform3D(Basis(_facing.x, _facing.z, -_facing.y).scaled(Vector3.ONE * float(q["ends"])), (q["to"] as Vector3) + _facing.z * float(q["ends"]) * BEFORE)
		(end.material_override as ShaderMaterial).set_shader_parameter(&"age", lerpf(STAR_AGE.y, STAR_AGE.x, strong))
	var across := way.cross(_facing.z).normalized()
	var streaks: bool = q["streaks"]
	for n in (q["bolts"] as Array).size():
		var i := n % 2
		var at := fposmod(float(q["t"]) * STREAK_FAST + float(n / 2) / STREAKS, 1.0) if streaks else 0.5
		var long := way * (STREAK_LONG if streaks else 1.0)
		var shines := strong * (1.0 - at if streaks else 1.0)
		var bolt: MeshInstance3D = q["bolts"][n]
		bolt.visible = across.length_squared() > 0.5
		bolt.transform = Transform3D(Basis(across * THICK[i], long, across.cross(way.normalized())), from + way * at)
		(bolt.material_override as StandardMaterial3D).albedo_color = look.shot_color * Color(BRIGHT[i] * shines, BRIGHT[i] * shines, BRIGHT[i] * shines)


func _star() -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = PlaneMesh.new()
	(node.mesh as PlaneMesh).size = Vector2.ONE
	var mat := ShaderMaterial.new()
	mat.shader = STAR
	mat.render_priority = ORDER
	mat.set_shader_parameter(&"tone", look.shot_color)
	node.material_override = mat
	add_child(node)
	return node


func _bolt(i: int) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = QuadMesh.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.render_priority = ORDER - i
	node.material_override = mat
	add_child(node)
	return node


func _drop(key: int) -> void:
	var q: Dictionary = _shooters[key]
	(q["star"] as Node).queue_free()
	if q["end"] != null:
		(q["end"] as Node).queue_free()
	for bolt: Node in q["bolts"]:
		bolt.queue_free()
	_shooters.erase(key)
