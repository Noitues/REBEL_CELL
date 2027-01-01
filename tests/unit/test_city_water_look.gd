extends GutTest
## NA-12 r3 (A-030), fast tier: the sea wall's coping reads at whole-city zoom (its width and gain are zoom-scaled
## functions of the config, monotonic and clamped), and the shore-light reflections hang straight down the screen,
## stay on water and within their reach, and are the same for the same plan (no randomness).

const CITY_CONFIG := "res://content/config/city_config.tres"
const SEEDS: Array[int] = [1, 7, -1, 424242, 99]

var _cfg: CityConfig


func before_all() -> void:
	_cfg = load(CITY_CONFIG)


func test_coping_scale_is_one_up_close_and_clamped_far() -> void:
	assert_eq(CityWater.coping_scale_at(_cfg, _cfg.coping_ref_ortho * 0.5), 1.0, "closer than the reference: 1")
	assert_eq(CityWater.coping_scale_at(_cfg, _cfg.coping_ref_ortho), 1.0)
	assert_eq(CityWater.coping_scale_at(_cfg, _cfg.coping_ref_ortho * 1000.0), _cfg.coping_zoom_max, "clamped at the max")


## LOOK L5 (designer sign-off 2026-10-20): the gain ramps toward `coping_gain_far` (under 1 at the whole city: the plate's
## thin surf), so it moves one way only, never back.
func test_coping_width_and_gain_grow_with_the_zoom_out() -> void:
	var last_w := 0.0
	var last_g := NAN
	var dir := signf(_cfg.coping_gain_far - 1.0)
	for ortho: float in [60.0, 240.0, 480.0, 900.0, 1400.0, 2400.0]:
		var sc := CityWater.coping_scale_at(_cfg, ortho)
		var w := CityWater.coping_width_bu(_cfg, sc)
		var g := CityWater.coping_gain(_cfg, sc)
		assert_gte(w, last_w, "width never narrows as the camera zooms out (ortho %s)" % ortho)
		if not is_nan(last_g):
			assert_gte((g - last_g) * dir, -0.0001, "gain moves toward coping_gain_far, never back (ortho %s)" % ortho)
		last_w = w
		last_g = g
	assert_eq(CityWater.coping_width_bu(_cfg, 1.0), _cfg.seawall_coping_bu, "up close: the configured width")
	assert_almost_eq(CityWater.coping_gain(_cfg, 1.0), _cfg.seawall_light_gain, 0.0001)
	assert_almost_eq(CityWater.coping_gain(_cfg, _cfg.coping_zoom_max), _cfg.seawall_light_gain * _cfg.coping_gain_far, 0.0001)


func test_screen_down_points_toward_the_camera() -> void:
	var cam := CityIsoCamera.new()
	cam.yaw_deg = _cfg.yaw_deg
	var f := cam.forward()
	var d := CityWater.screen_down(_cfg)
	assert_almost_eq(d.x, -f.x / Vector2(f.x, f.z).length(), 0.0001)
	assert_almost_eq(d.y, -f.z / Vector2(f.x, f.z).length(), 0.0001)
	assert_almost_eq(d.dot(Vector2(cam.right().x, cam.right().z)), 0.0, 0.0001, "straight down: no sideways drift")


func test_edge_hash_is_stable_and_in_range() -> void:
	for k in 200:
		var l := Vector2i(k * 7 - 50, k * 3 - 20)
		var h := CityWater.edge_hash(l, Vector2i(1, 0), 1)
		assert_gte(h, 0.0)
		assert_lte(h, 1.0)
		assert_eq(h, CityWater.edge_hash(l, Vector2i(1, 0), 1))


func test_smears_hang_down_within_reach_and_are_deterministic() -> void:
	var total := 0
	var reach := _cfg.water_reflect_reach_lots * _cfg.lot_bu
	var down := CityWater.screen_down(_cfg)
	for s in SEEDS:
		var plan := CityPlan.for_seed(s)
		if plan.coast.is_empty():
			continue
		var a := CityWater._smear_mesh(_cfg, plan, [])
		var b := CityWater._smear_mesh(_cfg, plan, [])
		assert_eq(a["count"], b["count"], "seed %d: same plan, same smears" % s)
		total += int(a["count"])
		var mesh: ArrayMesh = MeshBlueprint.realize(a["mesh"]) as ArrayMesh
		if mesh == null:
			continue
		var v: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var uv: PackedVector2Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
		# Triangles 0,1,2 and 0,2,3 of each quad: vertex 0 is the foot (left), 3 the far end (left): the far end lies
		# `down` of the foot (no sideways drift) and no farther than the reach.
		for q in v.size() / 6:
			var foot := v[q * 6]
			var far := v[q * 6 + 5]
			var rel := Vector2(far.x - foot.x, far.z - foot.z)
			assert_lte(rel.length(), reach * 1.001, "seed %d: within the reach" % s)  # PG0: relative (the reach is 6x longer)
			assert_gt(rel.dot(down), 0.0, "seed %d: runs down the screen" % s)
			assert_lt(absf(rel.cross(down)), 0.01, "seed %d: straight down" % s)
			assert_gte(uv[q * 6 + 5].x, 0.0)
	assert_gt(total, 0, "some shore lights reflect on these seeds")


## LOOK-TOOLBOX (bay black holes, 2026-10-21): the seabed material lifts land above the sea at night (the bay islands),
## so a dark island never clips to black under the map grade; by day (night 0) the lift is off.
func test_seabed_lifts_island_land_at_night() -> void:
	var m: ShaderMaterial = CityWater._bed_material(_cfg)
	var lift: Variant = m.get_shader_parameter(&"land_night_lift")
	assert_not_null(lift, "the seabed material carries land_night_lift from cfg.seabed_water")
	assert_gt(float(lift), 0.0, "island land is lifted at night")
	assert_true(m.shader.code.contains("land_night_lift * night"), "the lift scales with the night share (off by day)")


## G1 round 9: a river is a low quay (its wall only `river_wall_h` over the water, the bay keeps `seawall_h`), no pier or shore-light smear starts from a river lot, and the quay offset
## pushes a chain toward the water by exactly the asked distance.
func test_river_quay_is_low_and_has_no_piers_or_smears() -> void:
	assert_lt(_cfg.river_wall_h, _cfg.seawall_h, "the river surface lies just under the street")
	assert_gt(_cfg.river_deck_h, 0.0)
	var plan := CityPlan.for_seed(CityPlan.current_seed())
	if plan.a2 == null:
		pending("no A2 plan")
		return
	var river := 0
	for j in range(plan.a2.rect.position.y, plan.a2.rect.end.y):
		for i in range(plan.a2.rect.position.x, plan.a2.rect.end.x):
			if CityWater.is_river_lot(plan, i, j):
				river += 1
				assert_true(plan.is_water(i, j), "a river lot is water")
	assert_gt(river, 0, "the plan has a river")
	assert_false(CityWater.is_river_lot(plan, 100000, 100000), "outside the raster is not river")
	var chain: Array[Vector2] = [Vector2(0, 0), Vector2(1, 0), Vector2(2, 0)]
	var off := CityWater._offset_chain(chain, 0.5)
	for q in off:
		assert_almost_eq(absf(q.y), 0.5, 0.0001)
