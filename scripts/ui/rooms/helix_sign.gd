class_name HelixSign
extends Node3D
## One of Solace's neon signs on THE GENOME CORE while a run climbs it: its name from top to bottom on a dark plate that hangs at the inner side of a strand.
## View only.

const FONT := preload("res://assets/fonts/Anton-Regular.ttf")
const TEXT := "SOLACE"


var _lit := 1.0
var _letters: Array[Label3D] = []
var _rim: StandardMaterial3D


## The sign beside window `at` (metres: x along it, y up, z out of it), on its side `side` (-1 left, 1 right), its middle `up` metres higher.
static func beside(at: Transform3D, side: float, up: float, metre: float) -> HelixSign:
	var look: Dictionary = HelixRouteData.helix()["sign"]
	var out := HelixSign.new()
	out.name = "Sign"
	out.transform = Transform3D(at.basis * metre, (at.origin + at.basis.x * side * float(look["off"]) + Vector3.UP * up + at.basis.z * float(look["out"])) * metre)
	out._build(look)
	return out


func _build(look: Dictionary) -> void:
	var wide := float(look["wide"])  # metres
	var each := float(look["letter"])
	var high := each * TEXT.length() + wide * 0.35
	var light := RoomMaterial.rgb(look["light"])
	_rim = _plate(Vector2(wide + 0.9, high + 0.9), -0.2, light * float(look["rim"]))
	_plate(Vector2(wide, high), 0.0, RoomMaterial.rgb(look["plate"]))
	for i in TEXT.length():
		var l := Label3D.new()
		l.text = TEXT[i]
		l.font = FONT
		l.font_size = int(look["px"])
		l.pixel_size = each / 150.0
		l.outline_size = 0
		l.shaded = false
		l.modulate = light * float(look["gain"])
		l.position = Vector3(0.0, each * (TEXT.length() * 0.5 - 0.5 - i), 0.3)
		add_child(l)
		_letters.append(l)


## It has `share` of its light: as much as the length of the Core it hangs on.
func set_lit(share: float) -> void:
	if share == _lit:
		return
	_lit = share
	var look: Dictionary = HelixRouteData.helix()["sign"]
	var light := RoomMaterial.rgb(look["light"]) * lerpf(float(look["dead"]), 1.0, share)
	_rim.albedo_color = Color(light * float(look["rim"]), 1.0)
	for l in _letters:
		l.modulate = Color(light * float(look["gain"]), 1.0)


func _plate(size: Vector2, z: float, colour: Color) -> StandardMaterial3D:
	var m := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = size
	m.mesh = quad
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.disable_fog = true
	mat.albedo_color = colour
	m.material_override = mat
	m.position.z = z
	add_child(m)
	return mat
