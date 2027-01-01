extends GutTest
## LOD lab selection (tools/look_parity/lod_lab_plan.gd): the real instances the sheets look at are a pure function of the city model; poses force their band.

const LabPlan := preload("res://tools/look_parity/lod_lab_plan.gd")
var PART: Rect2i
var _cfg: CityConfig
var _model: CityModel


func before_all() -> void:
	_cfg = load("res://content/config/city_config.tres") as CityConfig
	PART = _cfg.city_rect
	_model = CityModel.build(_cfg, 7, PART)


func test_targets_are_deterministic_and_found() -> void:
	var a := LabPlan.targets(_cfg, _model)
	var b := LabPlan.targets(_cfg, _model)
	print("LODPLAN targets: ", a.keys())
	for k: String in a:
		print("LODPLAN ", k, " ", a[k])
	assert_eq(str(a), str(b), "same model, same targets")
	for k in ["tower", "mid", "roof", "sign", "road", "park", "water"]:
		assert_true(a.has(k), "target %s found" % k)


func test_every_element_has_a_unique_id_and_a_known_lab_kind() -> void:
	var seen := {}
	for el: Dictionary in LabPlan.elements():
		assert_false(seen.has(el["id"]), "unique id %s" % el["id"])
		seen[el["id"]] = true
		assert_true(String(el["lab"]) in ["building", "lamp", "real", "fog"])


func test_poses_land_in_their_band() -> void:
	var t := LabPlan.targets(_cfg, _model)
	for el: Dictionary in LabPlan.elements():
		if not t.has(String(el["target"])):
			continue
		for b in 4:
			for lab in [false, true]:
				var p := LabPlan.pose(_cfg, t, el, b, lab)
				var cam: CityIsoCamera = p["cam"]
				assert_eq(CityZoomRules.band_of(_cfg, CityZoomLayers.focus_ppb(cam)), b, "%s band %d" % [el["id"], b])
				var r: Rect2 = p["box"]
				assert_true(r.size.x > 0.0 and r.size.y > 0.0)


func test_lab_prism_is_a_nine_bu_square_on_the_wall_plane() -> void:
	var pr := {"poly": PackedVector2Array([Vector2(5, 5), Vector2(9, 5), Vector2(9, 11), Vector2(5, 11)]), "y0": 3.0, "h": 40.0, "key": 4}
	var q := LabPlan.lab_prism(pr, 20.0)
	assert_eq(q["y0"], 0.0)
	assert_eq(q["h"], 20.0)
	var poly: PackedVector2Array = q["poly"]
	assert_eq(poly[2], Vector2(LabPlan.LAB_W, 0.0))
	assert_eq(pr["h"], 40.0, "the source prism is untouched")
