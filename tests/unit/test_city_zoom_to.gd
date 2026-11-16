extends GutTest
## Campaign B zoom to an exact building (designer 2026-11-16: "we zoom to those exact building. Nothing faked"):
## CityZoomTo ends on the lot's own street facing its frontage, is deterministic for a city seed, crosses the zoom bands
## in order, and stages nothing (no layers on the target: no CityZoomRun, no infill; no picked run). Solace only.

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


func test_the_pose_is_on_the_lots_own_street_facing_its_frontage() -> void:
	for s: int in SEEDS:
		var m: CityModel = _models[s]
		var l := _lot(s)
		var f := CityZoomTo.frontage(m, l)
		assert_true(bool(f["ok"]))
		var streets := CityZoomTo.street_lots(m)
		assert_true(streets.has(f["street_lot"]), "seed %d: the camera's lot in front of the face is a real street lot" % s)
		var fp: Rect2i = f["footprint"]
		assert_true(fp.has_point(l), "the footprint is the lot's own building")
		var cam := CityZoomTo.street_pose_for_lot(_cfg, m, l)
		assert_not_null(cam)
		var look: Vector2i = f["look"]
		var fw := cam.forward()
		var fl := Vector2(fw.x, fw.z).normalized()
		assert_almost_eq(fl.dot(Vector2(look)), 1.0, 0.001, "seed %d: the camera looks straight at the face" % s)
		# the eye stands on the street side of the face, the building ahead of it
		var eye_lot := CityIsoCamera.world_to_lot(_cfg, cam.eye())
		var front: Vector2 = f["front"]
		assert_lt((eye_lot - front).dot(Vector2(look)), 0.0, "the eye is in front of the face, on the street side")
		var aim := front + Vector2(look) * 0.5
		assert_true(fp.has_point(Vector2i(floori(aim.x), floori(aim.y))), "half a lot past the face is the building itself")
		assert_almost_eq(cam.eye().y, maxf(m.ground_at(eye_lot), m.ground_at(front)) + _cfg.zr_eye_bu, 0.01, "the eye stands zr_eye_bu over the street (never under the frontage ground)")
		assert_gte(cam.eye().y, m.ground_at(front) + _cfg.zr_eye_bu - 0.01, "the frontage base is not above the eye")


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
