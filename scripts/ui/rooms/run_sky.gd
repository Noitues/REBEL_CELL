class_name RunSky
extends Node3D
## The air over the city behind a run's street: cars in lanes over the roofs and holo signs that stand over them, so that the picture of the whole run has a
## living sky. Real things in the World at their own distance; they hang there while the run's page does. Numbers: `world.sky` of `street_route.tres`. View only.

const CARS := preload("res://shaders/city_view/sky_cars.gdshader")
const HOLO := preload("res://shaders/world/world_holo.gdshader")
const SEED := 4021
## How many pictures a holo sign can show (`world_holo.gdshader`).
const PICTURES := 3

var _cars := ShaderMaterial.new()
var _holo := ShaderMaterial.new()
var _look: Dictionary = {}


## Behind the street `plan`, `metre` world units a metre.
func _init(plan: WorldStreetPlan, metre: float) -> void:
	name = "RunSky"
	_look = StreetRouteConfigData.shipped().world["sky"]
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var mid := (float(plan.columns[0]["u"]) + float(plan.columns[-1]["u"])) * 0.5 if not plan.columns.is_empty() else 0.0
	_lanes(plan, metre, mid, rng)
	_signs(plan, metre, mid, rng)
	show_at(0.0)


## How much of the whole run is in the picture (0 to 1): from the street they are weaker.
func show_at(share: float) -> void:
	var power := lerpf(float(_look["power"][0]), float(_look["power"][1]), share)
	_cars.set_shader_parameter(&"power", power)
	_holo.set_shader_parameter(&"power", power)


func _lanes(plan: WorldStreetPlan, metre: float, mid: float, rng: RandomNumberGenerator) -> void:
	_cars.shader = CARS
	_cars.set_shader_parameter(&"thick", float(_look["car"][1]) * metre)
	var streak := QuadMesh.new()
	streak.size = Vector2.ONE
	var cars := MultiMesh.new()
	cars.transform_format = MultiMesh.TRANSFORM_3D
	cars.use_colors = true
	cars.use_custom_data = true
	cars.mesh = streak
	var lanes: Array = _look["lanes"]  # each: metres behind the street, metres up, metres a second (below 0: to the left)
	var each := int(_look["cars"])
	var half := float(_look["reach"])
	cars.instance_count = lanes.size() * each
	for l in lanes.size():
		var way := signf(float(lanes[l][2]))
		var from := _at(plan, mid - half * way, float(lanes[l][0]), float(lanes[l][1])) * metre
		var lane := _at(plan, mid + half * way, float(lanes[l][0]), float(lanes[l][1])) * metre - from
		var at := Transform3D(Basis(lane, Vector3.UP, lane.cross(Vector3.UP).normalized()), from)
		var color := RoomMaterial.rgb(_look["tail" if way > 0.0 else "head"]) * float(_look["car_light"])
		for i in each:
			var n := l * each + i
			cars.set_instance_transform(n, at)
			cars.set_instance_color(n, color)
			cars.set_instance_custom_data(n, Color((i + rng.randf_range(0.1, 0.9)) / each, absf(float(lanes[l][2])) / (half * 2.0), float(_look["car"][0]) / (half * 2.0)))
	var node := MultiMeshInstance3D.new()
	node.name = "Lanes"
	node.multimesh = cars
	node.material_override = _cars
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3.ONE * -400.0, Vector3.ONE * 800.0)
	add_child(node)


func _signs(plan: WorldStreetPlan, metre: float, mid: float, rng: RandomNumberGenerator) -> void:
	_holo.shader = HOLO
	for s: Array in _look["signs"]:  # each: metres along from the run's middle, behind the street, up; wide, high; its picture; its colour
		var quad := QuadMesh.new()
		quad.size = Vector2(float(s[3]), float(s[4])) * metre
		var node := MeshInstance3D.new()
		node.name = "Holo%d" % get_child_count()
		node.mesh = quad
		node.material_override = _holo
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var x := (_at(plan, 10.0, 0.0, 0.0) - _at(plan, 0.0, 0.0, 0.0)).normalized()
		node.transform = Transform3D(Basis(x, Vector3.UP, x.cross(Vector3.UP)), _at(plan, mid + float(s[0]), float(s[1]), float(s[2])) * metre)
		node.set_instance_shader_parameter(&"tone", RoomMaterial.rgb(s[6]))
		node.set_instance_shader_parameter(&"shows", Vector3(posmod(int(s[5]), PICTURES), rng.randf(), float(s[3]) / float(s[4])))
		add_child(node)


## The place `u` metres along the street, `behind` its fronts and `up` (metres).
static func _at(plan: WorldStreetPlan, u: float, behind: float, up: float) -> Vector3:
	var p := plan.point(u, behind)
	return Vector3(p.x, up, p.y)
