extends GutTest
## PERF2 (tier full): the second optimization pass's rules. The prefetched (worker) city model is the model the main thread
## builds; the feature arrays made on a worker give the meshes `build` gives, and `built` keeps one per plan; the facade image
## prefetched on a worker is the one facade_image makes; the network box holds every site of a campaign; the detail rect cuts;
## the merged arrays keep every vertex and offset the indices; the baked picture's cover region keeps the view's aspect.

const CITY_CONFIG := preload("res://content/config/city_config.tres")
const SEED := 7


func _prism_sig(m: CityModel) -> Array:
	var out: Array = []
	for pr: Dictionary in m.prisms:
		out.append([int(pr["key"]), pr["cell"], snappedf(float(pr["y0"]), 0.0001), snappedf(float(pr["h"]), 0.0001), pr["chunk"]])
	return out


func test_prefetched_model_is_the_built_model() -> void:
	var cfg: CityConfig = CityView3D.CONFIG
	var cs := 424242
	var main := CityModel.build(cfg, cs)
	CityView3D.prefetch_model(cfg, cs, false)
	assert_true(CityView3D.model_job_running(cfg, cs), "a worker build runs")
	var m := CityView3D.join_model(cfg, cs)
	assert_not_null(m, "joined")
	assert_false(CityView3D.model_job_running(cfg, cs), "the job is done")
	assert_eq(CityModel.shared_if_built(cfg, cs), m, "kept as the shared model")
	assert_eq(m.prisms.size(), main.prisms.size(), "same prisms")
	assert_eq(_prism_sig(m), _prism_sig(main), "same prisms, in order")
	assert_eq(m.ruled_parts, main.ruled_parts, "same layout rules")


func _arrays_of(parts: Dictionary) -> Dictionary:
	var out := {}
	for k: String in parts:
		var mesh: ArrayMesh = parts[k]["mesh"]
		out[k] = [] if mesh == null else mesh.surface_get_arrays(0)
	return out


func test_feature_arrays_on_a_worker_are_the_feature_meshes() -> void:
	var plan := CityPlan.for_seed(SEED)
	var direct := CityA2Features.build(CITY_CONFIG, plan)
	CityA2Features._built.clear()
	CityA2Features.prefetch(CITY_CONFIG, plan)
	var kept := CityA2Features.built(CITY_CONFIG, plan)
	assert_eq(_arrays_of(kept["parts"]), _arrays_of(direct["parts"]), "worker arrays = the meshes")
	assert_eq(kept["hidden"], direct["hidden"])
	assert_eq(kept["gates"], direct["gates"])
	assert_eq(CityA2Features.built(CITY_CONFIG, plan), kept, "one build per plan")


func test_prefetched_facade_image_is_the_facade_image() -> void:
	var m := CityModel.build(CITY_CONFIG, SEED)
	var want := FacadeRules.pack(FacadeRules.specs(CITY_CONFIG, m))
	CityView3D._facade_cache.clear()
	var c: CityConfig = CITY_CONFIG.duplicate()  # a copy: the loaded config is never changed
	c.fr_on = true  # the prefetch only runs with the rules path on
	CityView3D.prefetch_facade(c, m)
	assert_eq(CityView3D._facade_jobs.size(), 1, "a worker job")
	var got := CityView3D.facade_image(c, m)
	assert_eq(got.get_data(), want.get_data(), "same spec image")


func test_network_box_holds_every_site() -> void:
	var gs := BCampaignSession.new_campaign(SEED, null, null, BCitySource.maker())
	var cm: BCityMap = gs.city
	assert_not_null(cm, "a city campaign")
	var box := cm.network_box()
	assert_true(box.size.x > 0 and box.size.y > 0, "a box")
	for s in gs.c.sites:
		var p: Dictionary = cm.site_place(String(s["id"]))
		if not p.is_empty():
			assert_true(box.encloses(p["cell"]), "site %s inside" % String(s["id"]))
	assert_true(box.encloses(cm.home_rect), "our HQ inside")
	assert_true(box.encloses(cm.corp_rect), "the corp HQ inside")
	var d := BView.detail_rect_of(gs)
	assert_eq(d, box.grow(CityView3D.CONFIG.detail_margin_lots), "the margin")


func test_detail_rect_cuts() -> void:
	var r := Rect2i(0, 0, 10, 10)
	assert_true(CityView3D.in_detail(Rect2i(), Rect2i(500, 500, 1, 1)), "no rect: everywhere")
	assert_true(CityView3D.in_detail(r, Rect2i(9, 9, 3, 3)), "overlapping cell")
	assert_false(CityView3D.in_detail(r, Rect2i(10, 0, 2, 2)), "outside cell")
	assert_eq(CityView3D.dress_rect(Rect2i(-5, -5, 30, 30), Rect2i()), Rect2i(-5, -5, 30, 30))
	assert_eq(CityView3D.dress_rect(Rect2i(-5, -5, 30, 30), Rect2i(20, 20, 20, 20)), Rect2i(20, 20, 5, 5))
	var sts: Array[Dictionary] = [{"lot": Vector2i(1, 1)}, {"lot": Vector2i(11, 1)}, {"lot": Vector2i(9, 9)}]
	var kept := CityView3D.streets_in(sts, r)
	assert_eq(kept.size(), 2)
	assert_eq(kept[1]["lot"], Vector2i(9, 9), "in order")


func _quad_arrays(x: float, indexed: bool) -> Array:
	var a: Array = []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(x, 0, 0), Vector3(x + 1, 0, 0), Vector3(x + 1, 0, 1), Vector3(x, 0, 1)])
	a[Mesh.ARRAY_COLOR] = PackedColorArray([Color.RED, Color.RED, Color.BLUE, Color.BLUE])
	if indexed:
		a[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	return a


func test_concat_arrays_keeps_every_vertex() -> void:
	var c := CityMeshKit.concat_arrays([_quad_arrays(0, true), _quad_arrays(5, true)])
	assert_eq((c[Mesh.ARRAY_VERTEX] as PackedVector3Array).size(), 8)
	assert_eq(c[Mesh.ARRAY_INDEX], PackedInt32Array([0, 1, 2, 0, 2, 3, 4, 5, 6, 4, 6, 7]), "indices offset")
	assert_eq((c[Mesh.ARRAY_VERTEX] as PackedVector3Array)[4], Vector3(5, 0, 0))
	assert_eq(CityMeshKit.concat_arrays([_quad_arrays(0, true), _quad_arrays(5, false)]), [], "mixed index arrays: no merge")


func test_cover_region_keeps_the_view_aspect() -> void:
	assert_eq(BlurredCityBackdrop.cover_region(Vector2(1920, 1080), Vector2(1280, 720)), Rect2(0, 0, 1920, 1080), "same aspect: all")
	var r := BlurredCityBackdrop.cover_region(Vector2(1920, 1080), Vector2(1000, 1000))
	assert_eq(r, Rect2(420, 0, 1080, 1080), "square view: the centre square")
	var t := BlurredCityBackdrop.cover_region(Vector2(1920, 1080), Vector2(2560, 1080))
	assert_almost_eq(t.size.x / t.size.y, 2560.0 / 1080.0, 0.001, "wide view: the aspect")
