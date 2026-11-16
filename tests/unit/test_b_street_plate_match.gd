extends GutTest
## S8f plate match (art/street-plate-match), RC1b: the Campaign B netrun street city is dressed as art's plates: the zoom
## rules without the round-1 per-zoom layers, the city's motion / night look, the netrun band held, the network hidden and
## the 2D finish. The staged run (a run picked near Meridian) is withdrawn (designer 2026-11-16 "No staged streets"): the
## view sets no target, the city stays the real city.

const STREET_VIEW := preload("res://scripts/ui/b/b_street_view.gd")

var cfg: CityConfig = null
var model: CityModel = null
var part: Rect2i = Rect2i()


func before_all() -> void:
	cfg = CityView3D.CONFIG
	var hq: Vector2i = Vector2i(CityPlan.for_seed(cfg.city_seed).hq_of(cfg.zr_b_street_anchor_hq))
	part = Rect2i(hq - Vector2i(20, 20), Vector2i(44, 44))
	model = CityModel.build(cfg, cfg.city_seed, part)


func test_street_city_is_dressed_as_the_plates() -> void:
	var city := CityView3D.new()
	city.size = Vector2i(1920, 1080)
	city.use_model(model)
	add_child_autofree(city)
	var tex := TextureRect.new()
	add_child_autofree(tex)
	city.set_zoom_layers(true)
	STREET_VIEW.stage_city(city, tex)
	assert_true(city.zoom_rules_on, "zoom rules on")
	assert_false(city.zoom_layers_on, "the round-1 per-zoom layers off, as on the plates")
	assert_null(city.zoom_layers, "no per-zoom dressing node")
	assert_eq(city.band_lock, CityLod.Band.NETRUN, "the netrun band held")
	assert_false(city.layer(&"network").visible, "network decal hidden")
	assert_not_null(city.find_child("CityMotion", false, false), "the city's motion / night look drives the view")
	var fin: ShaderMaterial = city.finish_material()
	if fin == null:
		assert_null(tex.material, "no finish at this tier")
	else:
		assert_eq((tex.material as ShaderMaterial).shader, fin.shader, "the picture takes the G1 2D finish")
	assert_eq(city.finish_2d, tex.material != null, "the post leaves the finish to the picture")
