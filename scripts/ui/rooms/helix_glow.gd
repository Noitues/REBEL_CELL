class_name HelixGlow
extends MeshInstance3D
## The lit haze round THE GENOME CORE while a run climbs it: the Core's own light between and behind its towers, and the town's over the horizon
## (`shaders/world/helix_glow.gdshader`). `HelixRouteRig` puts it into the World and takes it away again. View only.

const SHADER := preload("res://shaders/world/helix_glow.gdshader")
const SIDES := 96

var _mat := ShaderMaterial.new()
var _core: GenomeCore
var _metre := 0.1


func _init(core: GenomeCore, metre: float) -> void:
	name = "HelixGlow"
	_core = core
	_metre = metre
	var look := numbers()
	var drum := CylinderMesh.new()
	drum.top_radius = float(look["round"]) * metre
	drum.bottom_radius = drum.top_radius
	drum.height = float(look["high"]) * metre
	drum.radial_segments = SIDES
	drum.cap_top = false
	drum.cap_bottom = false
	mesh = drum
	position = core.position + Vector3.UP * drum.height * 0.5
	_mat.shader = SHADER
	_mat.set_shader_parameter(&"town_light", RoomMaterial.rgb(look["town"]))
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	look_from(core.position)


static func numbers() -> Dictionary:
	return HelixRouteData.helix()["glow"]


## The eye stands at `eye` (world units): the Core's light hangs at its height, as strong as its powers burn.
func look_from(eye: Vector3) -> void:
	var look := numbers()
	_mat.set_shader_parameter(&"at", Vector3(_core.position.x, clampf(eye.y, 0.0, _core.top() * _metre), _core.position.z))
	_mat.set_shader_parameter(&"look", Vector4(float(look["core"]) * lerpf(float(look["dead"]), 1.0, _core.strength()), float(look["horizon"]),
		float(look["town_high"]) * _metre, float(look["halo"]) * _metre))
