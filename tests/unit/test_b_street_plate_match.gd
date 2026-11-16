extends GutTest
## S8f plate match (art/street-plate-match): the Campaign B netrun street is staged and dressed as art's staged-run plates
## (tools/look_parity/nr_zoom.gd --zr --run=L --anchor=hq:meridian): the run is picked near the configured HQ
## (CityConfig.zr_b_street_anchor_hq) at the picked run's own length, and the street city runs the zoom rules without the
## round-1 per-zoom layers, with the city's motion / night look, the netrun band held, the network hidden and the 2D finish.

const STREET_VIEW := preload("res://scripts/ui/b/b_street_view.gd")

var cfg: CityConfig = null
var model: CityModel = null
var part: Rect2i = Rect2i()


func before_all() -> void:
	cfg = CityView3D.CONFIG
	var hq: Vector2i = Vector2i(CityPlan.for_seed(cfg.city_seed).hq_of(cfg.zr_b_street_anchor_hq))
	part = Rect2i(hq - Vector2i(20, 20), Vector2i(44, 44))
	model = CityModel.build(cfg, cfg.city_seed, part)


func test_the_plates_anchor_hq_is_configured() -> void:
	assert_eq(cfg.zr_b_street_anchor_hq, &"meridian", "the plates anchor at Meridian (nr_zoom --anchor=hq:meridian)")


func test_anchor_is_the_hq_centre_else_the_default_target() -> void:
	var t: CityZoomTarget = BStreetStage.target_for(cfg, 8)
	assert_true(model.hqs.has(cfg.zr_b_street_anchor_hq), "the part holds the anchor HQ")
	assert_eq(BStreetStage.anchor_lot(cfg, t, model), (model.hqs[cfg.zr_b_street_anchor_hq] as Rect2i).get_center())
	var bare := CityModel.new()
	assert_eq(BStreetStage.anchor_lot(cfg, t, bare), Vector2i(roundi(t.centre.x), roundi(t.centre.y)), "no such HQ: the default")


func test_picked_run_is_near_the_anchor_at_the_runs_own_length() -> void:
	for depth in [8, 10]:
		var t: CityZoomTarget = BStreetStage.picked_target(cfg, depth, model, {})
		var a: Vector2i = BStreetStage.anchor_lot(cfg, t, model)
		assert_lte(absf(t.centre.x - a.x), cfg.zr_segment_search_lots + 1.0, "x near the anchor (%d layers)" % depth)
		assert_lte(absf(t.centre.y - a.y), cfg.zr_segment_search_lots + 1.0, "y near the anchor (%d layers)" % depth)
		assert_eq(t.layers, depth, "staged as one run of the street's layers")
		assert_almost_eq(t.half_len_lots, CityZoomTarget.half_len_for(cfg, depth), 0.001, "the picked run's length (layers + margins)")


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
