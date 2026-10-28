class_name CityGradeLook
extends RefCounted
## G1: applies the raid city grade (CityGradeConfig, content/config/city_grade.tres) to the city post material. A view; the rules never see it.

const CONFIG_PATH := "res://content/config/city_grade.tres"

static var _cfg: CityGradeConfig = null


## The shared grade config (loaded once; read-only).
static func config() -> CityGradeConfig:
	if _cfg == null:
		_cfg = load(CONFIG_PATH) as CityGradeConfig
	return _cfg


## True when the grade runs for city quality tier `tier`.
static func active(tier: int) -> bool:
	return config().level_for(tier) > 0


## Sets every g1_* uniform of `post` for quality tier `tier`.
static func apply(post: ShaderMaterial, tier: int, city: CityConfig) -> void:
	var u := config().uniforms(tier)
	for k: StringName in u:
		post.set_shader_parameter(k, u[k])
	var v := city.map_veil.srgb_to_linear()
	post.set_shader_parameter(&"g1_veil", Vector4(v.r, v.g, v.b, city.map_veil_alpha))


## The ROUGHNESS value the water and the land past the city write so the post can tell them from the street (all are "not a building", under 0.5); 0 when the grade is off.
static func water_class() -> float:
	return config().water_class_rough if config().enabled else 0.0


## The same tag for the outer land (id class OUTER, which the plates grade as deep water).
static func outer_class() -> float:
	return water_class()
