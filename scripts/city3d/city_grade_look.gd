class_name CityGradeLook
extends RefCounted
## G1: applies the raid city grade (CityGradeConfig, content/config/city_grade.tres) to the city post material. A view; the rules never see it.

const CONFIG_PATH := "res://content/config/city_grade.tres"
const FINISH := preload("res://shaders/city/city_finish.gdshader")

static var _cfg: CityGradeConfig = null


## The shared grade config (loaded once; read-only).
static func config() -> CityGradeConfig:
	if _cfg == null:
		_cfg = load(CONFIG_PATH) as CityGradeConfig
	return _cfg


## Replaces the shared config (tools and tests: the parity tuner loads a tuned copy). Call before any view is built.
static func use(cfg: CityGradeConfig) -> void:
	_cfg = cfg


## True when the grade runs for city quality tier `tier`.
static func active(tier: int) -> bool:
	return config().level_for(tier) > 0


## Sets every g1_* uniform of `post` for quality tier `tier`.
static func apply(post: ShaderMaterial, tier: int, city: CityConfig) -> void:
	var u := config().uniforms(tier)
	for k: StringName in u:
		post.set_shader_parameter(k, u[k])
	var v := city.map_veil.srgb_to_linear()
	post.set_shader_parameter(&"g1_corp_keep", corp_keep())
	post.set_shader_parameter(&"g1_veil", Vector4(v.r, v.g, v.b, city.map_veil_alpha * config().veil_k))


## S9b: (roughness tag, kept share) of the Solace identity's palette through the grade; (0, 0) when the identity keeps nothing.
static func corp_keep() -> Vector2:
	var ident := CityCorpIdentity.of(&"solace")
	if ident == null or ident.grade_keep <= 0.0:
		return Vector2.ZERO
	return Vector2(ident.grade_tag, ident.grade_keep)


## The ROUGHNESS value the water and the land past the city write so the post can tell them from the street (all are "not a building", under 0.5); 0 when the grade is off.
static func water_class() -> float:
	return config().water_class_rough if config().enabled else 0.0


## The same tag for the outer land (id class OUTER, which the plates grade as deep water).
static func outer_class() -> float:
	return water_class()


## The 2D finish material (tilt-shift, vignette, fringe, scanlines, grain) for a view at city quality tier `tier`, or null when the grade is off or lite (the 3D post then
## finishes itself). The host draws the 3D view texture through it and tells the view (CityView3D.set_finish_2d).
static func finish_material(tier: int) -> ShaderMaterial:
	var c := config()
	if c.level_for(tier) < c.finish_level:
		return null
	var m := ShaderMaterial.new()
	m.shader = FINISH
	var u := c.uniforms(tier)
	m.set_shader_parameter(&"tilt", u[&"g1_tilt"])
	m.set_shader_parameter(&"finish_a", u[&"g1_finish_a"])
	m.set_shader_parameter(&"finish_b", u[&"g1_finish_b"])
	m.set_shader_parameter(&"ref_height", u[&"g1_ref_height"])
	return m


## The tag the lawns and tree clumps write (the ground shader shared with the street): not a building, not the street, not the land past the city; 0 when the grade is off.
static func park_class() -> float:
	return config().park_class_rough if config().enabled else 0.0


## True when the graded city draws its buildings opaque (no see-through ground pass); `see_through_buildings` is the A/B toggle back to the old look.
static func opaque_buildings(tier: int) -> bool:
	return config().level_for(tier) > 0 and not config().see_through_buildings


## The tag the river's seabed writes (distinct from the bay's water class and from the street); 0 when the grade is off.
static func river_class() -> float:
	return config().river_class_rough if config().enabled else 0.0


## The shore-light reflection smears under the grade: gain and reach multipliers (1 when the grade is off): soft, longer, dimmer streaks, never bright bars.
static func smear_gain_k() -> float:
	return config().smear_gain_k if config().enabled else 1.0


static func smear_reach_k() -> float:
	return config().smear_reach_k if config().enabled else 1.0
