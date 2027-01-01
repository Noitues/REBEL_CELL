class_name SkyCars
extends MultiMeshInstance3D
## Cars in lanes over the roofs, so that the city goes on living behind their file (H6). They run on the shader's clock: an open panel and reduce effects
## stop them. Who puts them into the World takes them away again. View only.

const SEED := 6107
const SHADER := preload("res://shaders/city_view/sky_cars.gdshader")
## The part of the city the far stand sees (metres: x, z), and the lanes' heights.
const OVER := Rect2(-4300, -2300, 5000, 4500)
const HIGH := Vector2(170, 330)

var _mat := ShaderMaterial.new()


## Lanes both ways across the city, `metre` world units a metre, their cars in `colors`; `share` of the look's cars drive.
func _init(look: HqEdgeLookData, colors: Array[Color], metre: float, share := 1.0) -> void:
	name = "SkyCars"
	_mat.shader = SHADER
	_mat.set_shader_parameter(&"thick", look.car.y * metre)
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var streak := QuadMesh.new()
	streak.size = Vector2.ONE
	var cars := MultiMesh.new()
	cars.transform_format = MultiMesh.TRANSFORM_3D
	cars.use_colors = true
	cars.use_custom_data = true
	cars.mesh = streak
	var each := roundi(look.lane_cars * share)
	cars.instance_count = look.lanes * each
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	for l in look.lanes:
		var along := l % 2 == 0
		var there := l % 4 < 2
		var side := (l / 2 + rng.randf_range(0.2, 0.8)) / (look.lanes * 0.5)
		var from := Vector3(OVER.position.x, rng.randf_range(HIGH.x, HIGH.y), OVER.position.y)
		var lane := Vector3(OVER.size.x, 0, 0) if along else Vector3(0, 0, OVER.size.y)
		from += Vector3(0, 0, OVER.size.y * side) if along else Vector3(OVER.size.x * side, 0, 0)
		if not there:
			from += lane
			lane = -lane
		var long := lane.length()
		var speed := rng.randf_range(look.car_speed.x, look.car_speed.y) / long
		var color := colors[l % colors.size()].srgb_to_linear() * look.car_light
		var at := Transform3D(Basis(lane * metre, Vector3.UP, lane.cross(Vector3.UP).normalized()), from * metre)
		for i in each:
			var n := l * each + i
			cars.set_instance_transform(n, at)
			cars.set_instance_color(n, color)
			cars.set_instance_custom_data(n, Color((i + rng.randf_range(0.1, 0.9)) / each, speed, look.car.x / long))
	multimesh = cars
	custom_aabb = AABB(Vector3(OVER.position.x, 0, OVER.position.y) * metre, Vector3(OVER.size.x, HIGH.y * 2.0, OVER.size.y) * metre)
	seek(0.0)


## Their light, 0 to 1.
func seek(power: float) -> void:
	_mat.set_shader_parameter(&"power", power)
	visible = power > 0.0
