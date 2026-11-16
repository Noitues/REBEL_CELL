extends GutTest
## Campaign B zoom to an exact building (designer 2026-11-16: "we zoom to those exact building. Nothing faked"):
## CityZoomTo ends IN the lot's own street looking down it at its frontage row, is deterministic for a city seed, crosses the zoom bands
## in order adding the frontage dress per band with no pop, keeps the frontage row out of the melt, lands its dress on the real
## prisms, reads the B street light from config, and stages nothing (no layers on the target: no CityZoomRun, no infill; no
## picked run; no widened road). Solace only.

const SEEDS: Array[int] = [7, 11]

var _cfg: CityConfig = null
var _models: Dictionary = {}


func before_all() -> void:
	_cfg = CityView3D.CONFIG
	for s: int in SEEDS:
		_models[s] = CityModel.shared(_cfg, s)


func _lot(s: int) -> Vector2i:
	return CityZoomTo.lot_by_hq(_cfg, _models[s], _cfg.zr_b_street_hq, Vector2i(-99999, -99999))


func test_the_street_hq_is_solace() -> void:
	assert_eq(_cfg.zr_b_street_hq, &"solace")


func test_a_building_next_to_the_solace_hq_is_found_per_seed() -> void:
	for s: int in SEEDS:
		var m: CityModel = _models[s]
		var l := _lot(s)
		assert_ne(l, Vector2i(-99999, -99999), "seed %d: a lot next to the Solace HQ" % s)
		assert_gte(CityZoomTo.prism_at(m, l), 0, "seed %d: a building stands there" % s)


func test_the_pose_stands_in_the_lots_own_street_looking_down_it_at_the_frontage() -> void:
	for s: int in SEEDS:
		var m: CityModel = _models[s]
		var l := _lot(s)
		var f := CityZoomTo.frontage(m, l)
		assert_true(bool(f["ok"]))
		var streets := CityZoomTo.street_lots(m)
		assert_true(streets.has(f["street_lot"]), "seed %d: the lot in front of the face is a real street lot" % s)
		var fp: Rect2i = f["footprint"]
		assert_true(fp.has_point(l), "the footprint is the lot's own building")
		var cam := CityZoomTo.street_pose_for_lot(_cfg, m, l)
		assert_not_null(cam)
		var eye_lot := CityIsoCamera.world_to_lot(_cfg, cam.eye())
		assert_true(streets.has(Vector2i(floori(eye_lot.x), floori(eye_lot.y))), "seed %d: the eye stands on a real street lot (nothing relocated)" % s)
		var look: Vector2i = f["look"]
		var front: Vector2 = f["front"]
		assert_lt((eye_lot - front).dot(Vector2(look)), 0.0, "the eye is in front of the face, on the street side")
		var fw := cam.forward()
		var fl := Vector2(fw.x, fw.z).normalized()
		assert_gt(fl.dot(Vector2(look)), cos(deg_to_rad(_cfg.zr_to_yaw_max_deg)) - 0.001, "seed %d: the look is at most zr_to_yaw_max_deg off the face's normal" % s)
		assert_lt(fl.dot(Vector2(look)), 0.999, "seed %d: it looks down the street (the neighbours' frontages in frame), not square at one face" % s)
		# the optical axis meets the face line on the target's own frontage (aim zr_to_aim_ahead_lots past the lot)
		var to_face := (front - eye_lot).dot(Vector2(look)) / fl.dot(Vector2(look))
		var hit := eye_lot + fl * to_face
		var t := Vector2(-look.y, look.x)
		assert_almost_eq(absf((hit - front).dot(t)), _cfg.zr_to_aim_ahead_lots, 0.01, "the aim is on the target's face line")
		assert_almost_eq(cam.eye().y, maxf(m.ground_at(eye_lot), m.ground_at(front)) + _cfg.zr_eye_bu, 0.01, "the eye stands zr_eye_bu over the street (never under the frontage ground)")
		assert_almost_eq(cam.pitch_deg, 0.0, 0.001, "level look: verticals stay vertical")
		assert_almost_eq(cam.shift_y, _cfg.zr_to_horizon - 0.5, 0.0001, "the horizon at zr_to_horizon: the road shows below it")


func test_the_streets_two_walls_are_kept_out_of_the_melt() -> void:
	for s: int in SEEDS:
		var m: CityModel = _models[s]
		var l := _lot(s)
		var hosts := CityZoomTo.host_keys(_cfg, m, l)
		assert_true(hosts.has(int(m.prisms[CityZoomTo.prism_at(m, l)]["key"])), "seed %d: the target building is a host" % s)
		assert_gt(hosts.size(), 1, "seed %d: and its neighbours" % s)
		var f := CityZoomTo.frontage(m, l)
		var n: Vector2i = f["face"]
		var t := Vector2i(-n.y, n.x)
		var rows: Array[Vector2i] = [(f["street_lot"] as Vector2i) - n, (f["street_lot"] as Vector2i) + n * CityZoomTo.street_depth(_cfg, m, f)]
		var opp := CityZoomTo.prism_at(m, rows[1])
		if opp >= 0:
			assert_true(hosts.has(int(m.prisms[opp]["key"])), "seed %d: the opposite wall is a host (the camera stands in the street)" % s)
		var far := CityZoomTo.prism_at(m, (f["street_lot"] as Vector2i) - n * ((f["footprint"] as Rect2i).size.x + (f["footprint"] as Rect2i).size.y + 2))
		if far >= 0 and not (m.prisms[far]["cell"] as Rect2i).intersects(f["footprint"]):
			var near_row := false
			for k in range(-_cfg.zr_to_row_lots, _cfg.zr_to_row_lots + 1):
				near_row = near_row or (m.prisms[far]["cell"] as Rect2i).has_point(rows[0] + t * k)
			assert_true(near_row or not hosts.has(int(m.prisms[far]["key"])), "seed %d: a building behind the target's block is not a host" % s)


func test_detail_is_added_by_band_monotonic_without_a_pop() -> void:
	for s: int in SEEDS:
		var fin := CityZoomTo.street_pose_for_lot(_cfg, _models[s], _lot(s))
		var start := CityZoomTo.city_pose(_cfg, fin)
		var prev := -1.0
		var by_band := {}
		var step_max := 0.0
		for i in 241:
			var ppb := CityZoomLayers.focus_ppb(CityZoomTo.cam_at(_cfg, start, fin, float(i) / 240.0))
			var d := CityZoomTo.detail_at(_cfg, ppb)
			assert_gte(d, prev - 0.0001, "detail never falls (step %d)" % i)
			if prev >= 0.0:
				step_max = maxf(step_max, d - prev)
			prev = d
			var b := CityZoomRules.band_of(_cfg, ppb)
			by_band[b] = maxf(float(by_band.get(b, 0.0)), d)
		assert_eq(float(by_band.get(0, 0.0)), 0.0, "seed %d: the City band is the r43 pixels (no dress)" % s)
		assert_lt(float(by_band.get(2, 0.0)), float(by_band.get(3, 0.0)), "the Street band carries more than the Near band")
		assert_gt(float(by_band.get(3, 0.0)), 3.0, "the street lands with shopfronts, signs, props and the wet road in")
		assert_lt(step_max, 0.5, "seed %d: no class pops in (largest step %.2f over 1/240 of the path)" % [s, step_max])
	assert_eq(CityZoomTo.detail_at(_cfg, _cfg.zr_band_edges.y), 0.0, "nothing is already in where the dress starts building")


func test_the_dress_lands_on_the_real_frontage() -> void:
	var s: int = SEEDS[0]
	var m: CityModel = _models[s]
	var l := _lot(s)
	var fin := CityZoomTo.street_pose_for_lot(_cfg, m, l)
	var ppb := CityZoomLayers.focus_ppb(fin)
	var quads := CityStreetPlan.plan(_cfg, m.prisms, CityZoomPlan.street_set(m.streets, m.plazas), m.ground_at, CityZoomDress.rect_for(_cfg, fin), ppb, fin)
	var target := CityZoomTo.prism_at(m, l)
	var own := 0
	for q: Dictionary in quads:
		assert_lt(int(q["own"]), m.prisms.size(), "every dress quad belongs to a real prism (no view-only building)")
		if int(q["own"]) == target:
			own += 1
	assert_gt(own, 0, "the target building gets its shopfront dress")


func test_the_b_street_light_is_config_and_tuned() -> void:
	var light: Dictionary = _cfg.zr_b_street_light
	for k: Variant in light:
		assert_true(_cfg.get_property_list().any(func(p: Dictionary) -> bool: return String(p["name"]) == String(k)), "%s is a CityConfig key" % k)
	assert_eq(int(light.get("zr_stage_rows", -1)), 0, "no widened road: the camera stands in the real street")
	var st := CityZoomStreet.new()
	st._cfg = _cfg
	st.light = light
	for k: Variant in light:
		assert_eq(st._lv(StringName(String(k))), light[k], "the street look reads the B value of %s" % k)
	assert_eq(st._lv(&"zr_fog_pow"), _cfg.zr_fog_pow, "keys it does not set stay the config's")
	var sky: Color = st._lv(&"zr_sky_zenith")
	assert_gt(sky.b, sky.r, "a cool sky over the warm shop row")
	st.free()


func test_deterministic_for_a_seed() -> void:
	var s: int = SEEDS[0]
	var a := CityZoomTo.street_pose_for_lot(_cfg, _models[s], _lot(s))
	var again := CityModel.shared(_cfg, s)
	var b := CityZoomTo.street_pose_for_lot(_cfg, again, CityZoomTo.lot_by_hq(_cfg, again, _cfg.zr_b_street_hq))
	assert_eq(a.eye(), b.eye())
	assert_eq(a.target, b.target)
	assert_eq(CityZoomTo.lots_by_hq(_cfg, _models[s], &"solace", 4), CityZoomTo.lots_by_hq(_cfg, again, &"solace", 4))


func test_bands_rise_monotonically_from_city_to_street() -> void:
	for s: int in SEEDS:
		var fin := CityZoomTo.street_pose_for_lot(_cfg, _models[s], _lot(s))
		var start := CityZoomTo.city_pose(_cfg, fin)
		var b := CityZoomTo.bands(_cfg, start, fin, 61)
		assert_eq(b[0], 0, "starts in the City band")
		assert_eq(b[b.size() - 1], CityZoomRules.band_of(_cfg, CityZoomLayers.focus_ppb(fin)), "ends in the street pose's band")
		assert_gte(b[b.size() - 1], 3, "lands in the Street band or closer")
		var prev := -1.0
		for i in 61:
			var ppb := CityZoomLayers.focus_ppb(CityZoomTo.cam_at(_cfg, start, fin, float(i) / 60.0))
			assert_gte(ppb, prev - 0.0001, "focus ppb never falls (step %d)" % i)
			prev = ppb
		for i in range(1, b.size()):
			assert_gte(b[i], b[i - 1], "bands never step back")


func test_the_path_lands_exactly_on_the_street_pose_and_has_no_lens_jump() -> void:
	var s: int = SEEDS[0]
	var fin := CityZoomTo.street_pose_for_lot(_cfg, _models[s], _lot(s))
	var start := CityZoomTo.city_pose(_cfg, fin)
	var end := CityZoomTo.cam_at(_cfg, start, fin, 1.0)
	assert_almost_eq(end.eye().distance_to(fin.eye()), 0.0, 0.01)
	assert_almost_eq(end.fov_deg, fin.fov_deg, 0.001)
	var a := CityZoomTo.cam_at(_cfg, start, fin, _cfg.zr_to_push_share - 0.001)
	var b := CityZoomTo.cam_at(_cfg, start, fin, _cfg.zr_to_push_share + 0.001)
	assert_almost_eq(a.fov_deg, b.fov_deg, 0.05, "push to dolly: the lens does not jump")
	assert_almost_eq(CityZoomLayers.focus_ppb(a), CityZoomLayers.focus_ppb(b), 0.1, "nor the scale")


func test_no_staging_the_target_has_no_layers_and_the_street_view_picks_no_run() -> void:
	var s: int = SEEDS[0]
	var t := CityZoomTo.target_for_lot(_cfg, _models[s], _lot(s))
	assert_eq(t.layers, 0, "no layers: CityZoomStreet.set_target would build no CityZoomRun, so no infill")
	var bt := BStreetStage.target_on_lot(_cfg, 8, _models[s], _lot(s), BStreetStage.target_for(_cfg, 8))
	assert_eq(bt.layers, 0)
	assert_eq(CityZoomTo.footprint(_models[s], BStreetStage.building_lot(bt, 3.5, 8)), CityZoomTo.footprint(_models[s], _lot(s)), "the middle of the street faces the lot's own building")
	var src := FileAccess.get_file_as_string("res://scripts/ui/b/b_street_view.gd")
	for word in ["picked_target", "anchor_lot", "zr_b_street_anchor_hq", "CityZoomSegment", "set_target", "meridian"]:
		assert_false(src.contains(word), "the street view does not use %s" % word)
	assert_false(_cfg.get_property_list().any(func(p: Dictionary) -> bool: return String(p["name"]) == "zr_b_street_anchor_hq"), "the withdrawn anchor key is not in the config")


func test_the_run_lands_at_once_with_no_animation() -> void:
	# headless: Motion.seconds_live is 0, so the zoom ends on the street pose in the same call
	var r := CityZoomToRun.new()
	add_child_autofree(r)
	assert_false(r.motion_running())
	assert_true(r.is_in_group(MotionSkip.GROUP), "registered with MotionSkip")
