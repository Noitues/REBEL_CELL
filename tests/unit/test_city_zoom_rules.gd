extends GutTest
## ART zoom rules (art/netrun-zoom round 1, docs ZOOM_RULES.md): band selection and hysteresis, the occluder classification, determinism of the street dressing per element id, the camera,
## and the off-by-default / City-band identity gates. All pure maths: no rendering.

var _cfg: CityConfig


func before_all() -> void:
	_cfg = load("res://content/config/city_config.tres") as CityConfig


func _prism(key: int, centre: Vector2, h: float = 30.0, half: float = 2.6) -> Dictionary:
	var poly := PackedVector2Array([centre + Vector2(-half, -half), centre + Vector2(half, -half), centre + Vector2(half, half), centre + Vector2(-half, half)])
	var cell := Rect2i(Vector2i(floori(centre.x / 6.0), floori(centre.y / 6.0)), Vector2i.ONE)
	return {"poly": poly, "y0": 0.0, "h": h, "taper": 1.0, "centre": centre, "cell": cell, "key": key, "hq": false}


# --- bands and hysteresis -------------------------------------------------------------------------

func test_band_of_follows_the_edges() -> void:
	assert_eq(CityZoomRules.band_of(_cfg, 4.9), CityZoomRules.Band.CITY, "the r43 plan frame is the City band")
	assert_eq(CityZoomRules.band_of(_cfg, 8.0), CityZoomRules.Band.DISTRICT)
	assert_eq(CityZoomRules.band_of(_cfg, 14.6), CityZoomRules.Band.DISTRICT, "stage 3 is District")
	assert_eq(CityZoomRules.band_of(_cfg, 16.0), CityZoomRules.Band.NEAR)
	assert_eq(CityZoomRules.band_of(_cfg, 38.0), CityZoomRules.Band.STREET, "the final camera is fully in Street")
	assert_eq(CityZoomRules.band_of(_cfg, 60.0), CityZoomRules.Band.CLOSE)


func test_hysteresis_holds_on_the_way_out_and_dwell_gates_changes() -> void:
	var b := CityZoomRules.band_next(_cfg, CityZoomRules.Band.DISTRICT, 16.5)
	assert_eq(b, CityZoomRules.Band.NEAR, "rises at the edge")
	assert_eq(CityZoomRules.band_next(_cfg, b, 15.0), CityZoomRules.Band.NEAR, "15 is inside the -12% hold of the 16 edge")
	assert_eq(CityZoomRules.band_next(_cfg, b, 14.0), CityZoomRules.Band.DISTRICT, "falls below 16 x 0.88")
	var hover: int = CityZoomRules.Band.DISTRICT
	var flips := 0
	for ppb: float in [15.9, 16.1, 15.9, 16.1, 15.5, 16.2, 15.4]:
		var nb := CityZoomRules.band_next(_cfg, hover, ppb)
		if nb != hover:
			flips += 1
			hover = nb
	assert_eq(flips, 1, "a camera hovering on an edge changes band once")
	assert_false(CityZoomRules.dwell_ok(_cfg, 0.2))
	assert_true(CityZoomRules.dwell_ok(_cfg, 0.5))


func test_band_weights_sum_to_one_and_fades_are_monotone() -> void:
	var last := -1.0
	for i in 200:
		var ppb := 1.0 + float(i) * 0.4
		var s := 0.0
		for b in CityZoomRules.BAND_COUNT:
			s += CityZoomRules.weight(_cfg, b, ppb)
		assert_almost_eq(s, 1.0, 0.0001, "weights sum to 1 at %.1f" % ppb)
		var a := CityZoomRules.above(_cfg, 2, ppb)
		assert_gte(a, last - 0.00001, "the Near-street fade only rises with ppb")
		last = a
	var z := CityZoomRules.zone(_cfg, 1)
	assert_almost_eq(z.y / z.x, 1.5, 0.001, "the cross-fade zone is a ratio of 1.5")


# --- the camera -----------------------------------------------------------------------------------

func test_street_camera_has_the_specced_framing() -> void:
	var cam := CityZoomRules.street_cam(_cfg, Vector3(100.0, 3.0, 50.0), Vector2(0.0, 1.0))
	assert_almost_eq(CityZoomRules.fov_v_of(cam.fov_deg), 40.0, 0.01, "vertical fov 40")
	assert_almost_eq(cam.eye().y, 3.0 + _cfg.zr_eye_bu, 0.001, "the eye is 2 BU (4 m) over the frontage ground")
	assert_almost_eq(cam.shift_y, 0.24, 0.001, "the horizon sits at 0.74")
	assert_almost_eq(cam.near_bu, 0.25, 0.001, "near plane 0.25 BU")
	assert_almost_eq(CityZoomLayers.focus_ppb(cam), _cfg.zr_ppb_target, 0.05, "the far frontage has the target ppb")
	var p := cam.project(Vector3(100.0, cam.eye().y, 50.0))
	assert_almost_eq(p.y / 1080.0, 0.74, 0.002, "a point at eye height projects onto the horizon line")
	assert_almost_eq(cam.pitch_deg, 0.0, 0.0001, "frontal: pitch 0 and the lens shift does the framing")


func test_dolly_ppb_never_falls_and_ends_on_the_street_camera() -> void:
	var fin := CityZoomRules.street_cam(_cfg, Vector3(0.0, 0.0, 0.0), Vector2(0.0, 1.0))
	var a := CityIsoCamera.new()
	a.ortho = 1920.0 / 14.6
	a.target = Vector3(10.0, 0.0, -30.0)
	var last := 0.0
	for i in 21:
		var c := CityZoomRules.dolly_cam(_cfg, a, fin, float(i) / 20.0)
		var ppb := CityZoomLayers.focus_ppb(c)
		assert_gte(ppb, last - 0.0001, "the focus ppb never falls on the way in")
		last = ppb
	var e := CityZoomRules.dolly_cam(_cfg, a, fin, 1.0)
	assert_almost_eq(e.fov_deg, fin.fov_deg, 0.001)
	assert_almost_eq(e.shift_y, fin.shift_y, 0.0001)
	assert_almost_eq(e.pitch_deg, 0.0, 0.001)
	var s := CityZoomRules.dolly_cam(_cfg, a, fin, 0.0)
	assert_almost_eq(CityZoomLayers.focus_ppb(s), 14.6, 0.01, "it starts at the district scale")


func test_pixel_constant_ink_and_min_pixel_rule() -> void:
	assert_almost_eq(CityZoomRules.ink_px(_cfg, 5.0), 2.0, 0.001, "City: 2 px")
	assert_almost_eq(CityZoomRules.ink_px(_cfg, 38.0), 1.4, 0.001, "Street: 1.4 px")
	assert_eq(CityZoomRules.above(_cfg, 0, 4.9), 0.0, "the old ink formula is untouched at the plan frame")
	assert_almost_eq(CityZoomRules.min_px_size(0.25, 3.0, 5.0), 0.6, 0.001, "a lamp head at City ppb 5 is plan readable")
	assert_almost_eq(CityZoomRules.min_px_size(0.25, 3.0, 28.0), 0.25, 0.001, "and its real size at the street")
	assert_lt(CityZoomRules.fog_at(_cfg, 25.0), CityZoomRules.fog_at(_cfg, 100.0), "fog rises with distance")
	assert_lte(CityZoomRules.fog_at(_cfg, 5000.0), _cfg.zr_fog_max + 0.0001, "and clamps")


# --- occluders ------------------------------------------------------------------------------------

func _scene() -> Array[Dictionary]:
	# Eye at the origin looking +Z; the far frontage at z = 40: the frontage row, one in the sight corridor, one too close, one behind, one beside.
	var p: Array[Dictionary] = []
	p.append(_prism(11, Vector2(0.0, 43.0)))
	p.append(_prism(12, Vector2(12.0, 44.0)))
	p.append(_prism(13, Vector2(0.0, 22.0)))
	p.append(_prism(14, Vector2(0.0, 6.0), 20.0))
	p.append(_prism(15, Vector2(0.0, 80.0)))
	p.append(_prism(16, Vector2(16.0, 25.0)))
	return p


func _classify(prisms: Array[Dictionary]) -> Dictionary:
	return CityZoomOcclude.classify(_cfg, prisms, Vector3(0.0, 2.0, 0.0), Vector2(0.0, 1.0), Vector3(0.0, 0.0, 40.0), {}, 65.8)


func test_classification_hides_the_corridor_and_keeps_the_frontage() -> void:
	var cl := _classify(_scene())
	assert_eq(int(cl[0]["treat"]), CityZoomOcclude.Treat.KEEP, "the far frontage stays")
	assert_eq(int(cl[0]["cls"]), CityZoomOcclude.Cls.FAR)
	assert_eq(int(cl[2]["treat"]), CityZoomOcclude.Treat.HIDE, "a building in the sight corridor is hidden")
	assert_eq(int(cl[3]["treat"]), CityZoomOcclude.Treat.HIDE, "anything within 12 BU of the eye is hidden")
	assert_false(cl.has(4), "the backdrop is never altered")


func test_classification_is_deterministic_and_order_independent() -> void:
	var a := _classify(_scene())
	var b := _classify(_scene())
	assert_eq(a.keys(), b.keys(), "same prisms, same result")
	var fwd := _scene()
	var rev := _scene()
	rev.reverse()
	var c := _classify(rev)
	var keyed_a := {}
	for n: int in a:
		keyed_a[fwd[n]["key"]] = a[n]["treat"]
	var keyed_c := {}
	for n: int in c:
		keyed_c[rev[n]["key"]] = c[n]["treat"]
	assert_eq(keyed_a, keyed_c, "the treatment of a building does not depend on the order it is listed in")


func test_hosts_are_never_touched_and_melt_is_a_ramp() -> void:
	var cl := CityZoomOcclude.classify(_cfg, _scene(), Vector3(0.0, 2.0, 0.0), Vector2(0.0, 1.0), Vector3(0.0, 0.0, 40.0), {13: true}, 65.8)
	assert_eq(int(cl[2]["treat"]), CityZoomOcclude.Treat.KEEP, "a host in the corridor stays")
	assert_eq(CityZoomOcclude.amount(_cfg, 12.0), 0.0, "nothing melts below the ramp")
	assert_eq(CityZoomOcclude.amount(_cfg, 30.0), 1.0)
	assert_lt(CityZoomOcclude.amount(_cfg, 20.0), 1.0)
	var pr := _scene()[2]
	assert_eq(CityZoomOcclude.packed_w(_cfg, pr, CityZoomOcclude.Treat.KEEP, 1.0), 0.0, "keep = the packed state 0")
	var fl := NetrunInstancePack.unpack(CityZoomOcclude.packed_w(_cfg, pr, CityZoomOcclude.Treat.FLATTEN, 1.0))
	assert_almost_eq(float(fl["cut_frac"]), 1.0 - _cfg.zr_podium_bu / 30.0, 0.01, "a flattened building is cut to the podium")
	var hd := NetrunInstancePack.unpack(CityZoomOcclude.packed_w(_cfg, pr, CityZoomOcclude.Treat.HIDE, 1.0))
	assert_almost_eq(float(hd["dissolve"]), 1.0, 0.07, "a hidden one is fully dissolved")


func test_lens_clutter_is_suppressed_near_the_lens() -> void:
	var cam := CityZoomRules.street_cam(_cfg, Vector3(0.0, 0.0, 40.0), Vector2(0.0, 1.0))
	var e := cam.eye()
	assert_true(CityZoomOcclude.lens_suppress(_cfg, cam, e + Vector3(1.0, -1.0, 4.0), Vector2(0.2, 3.5)), "nothing within 12 m (6 BU) of the lens")
	assert_false(CityZoomOcclude.lens_suppress(_cfg, cam, e + Vector3(20.0, -1.9, 30.0), Vector2(0.2, 3.5)), "a far lamp off to the side stays")
	assert_true(CityZoomOcclude.in_push_zone(_cfg, cam, e + Vector3(0.5, -1.9, 15.0), 20.0), "a lamp in the middle of the frame is pushed aside")


# --- determinism of the street dressing -----------------------------------------------------------

func _row() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in 6:
		var w := CityIsoCamera.lot_to_world(_cfg, Vector2(float(i) + 0.5, 0.5))
		var p := _prism(100 + i, Vector2(w.x, w.z), 20.0, _cfg.lot_bu * 0.43)
		p["cell"] = Rect2i(Vector2i(i, 0), Vector2i.ONE)
		out.append(p)
	return out


func _streets() -> Dictionary:
	var s := {}
	for x in range(-2, 12):
		s[Vector2i(x, 1)] = true
	return s


func _quads(prisms: Array[Dictionary], rect: Rect2) -> Array[Dictionary]:
	return CityStreetPlan.plan(_cfg, prisms, _streets(), func(_l: Vector2) -> float: return 0.0, rect, 38.0, null, {})


func test_street_dressing_is_deterministic_and_independent_of_the_rect() -> void:
	var big := Rect2(-2000.0, -2000.0, 4000.0, 4000.0)
	var all := _quads(_row(), big)
	var again := _quads(_row(), big)
	assert_eq(all.size(), again.size(), "the same prisms give the same quads")
	assert_gt(all.size(), 100, "a row of buildings gets a storefront band")
	for i in mini(all.size(), 400):
		assert_eq((all[i]["pts"] as Array)[0], (again[i]["pts"] as Array)[0], "quad %d is the same" % i)
	var first: Array[Dictionary] = [_row()[0]]
	var one := _quads(first, big)
	var w0 := CityIsoCamera.lot_to_world(_cfg, Vector2(0.0, 0.0))
	var narrow := _quads(_row(), Rect2(w0.x - 1.0, w0.z - 10.0, _cfg.lot_bu + 1.0, 40.0))
	assert_eq(narrow.size(), one.size(), "a rect only selects: the first building alone gives what it gives in any rect holding only it")


func test_element_ids_drive_the_text_signs_and_bays() -> void:
	assert_eq(CityStreetPlan.fascia_text(77, 1, 2), CityStreetPlan.fascia_text(77, 1, 2), "the same ids, the same sign text")
	var names := {}
	for k in 60:
		names[CityStreetPlan.fascia_text(k * 31, 0, 0)] = true
	assert_gt(names.size(), 8, "the text varies with the building")
	var w1 := CityStreetPlan.bay_widths(_cfg, 5, 0, 18.0)
	var w2 := CityStreetPlan.bay_widths(_cfg, 5, 0, 18.0)
	assert_eq(w1, w2)
	var sum := 0.0
	for w in w1:
		sum += w
	assert_almost_eq(sum, 18.0, 0.001, "the bays fill the wall: a continuous band")
	for w in w1:
		assert_gte(w, _cfg.zr_bay_w.x * 0.6 - 0.001)


func test_neon_share_is_one_in_three_and_text_fits() -> void:
	var n := 0
	for k in 3000:
		if CityStreetPlan.is_neon(_cfg, k * 7919 + 13):
			n += 1
	assert_almost_eq(float(n) / 3000.0, _cfg.zr_neon_share, 0.04, "neon share 0.34 +- 0.04")
	var rects := CityStreetPlan.text_rects("SOLACE", 0.09, 0.0, 0.0)
	assert_gt(rects.size(), 12, "six letters draw as glyph runs")
	var wmax := 0.0
	for r in rects:
		wmax = maxf(wmax, r.y)
	assert_lte(wmax, CityStreetPlan.text_width("SOLACE", 0.09) + 0.001)


func test_lab_entry_builds_an_element_at_a_band() -> void:
	assert_true(CityStreetPlan.build_for_band(&"storefront", CityZoomRules.Band.CITY, 5, _cfg).is_empty(), "no storefront at City")
	assert_false(CityStreetPlan.build_for_band(&"storefront", CityZoomRules.Band.STREET, 5, _cfg).is_empty())
	assert_false(CityStreetPlan.build_for_band(&"lamp", CityZoomRules.Band.NEAR, 5, _cfg).is_empty())
	var a := CityStreetPlan.build_for_band(&"text", CityZoomRules.Band.STREET, 9, _cfg)
	var b := CityStreetPlan.build_for_band(&"text", CityZoomRules.Band.STREET, 9, _cfg)
	assert_eq(a.size(), b.size(), "the same seed, the same element")


func test_road_lot_data_is_a_function_of_the_street_set() -> void:
	var s := {}
	for x in range(0, 10):
		s[Vector2i(x, 0)] = true
		s[Vector2i(x, 1)] = true
		s[Vector2i(x, 2)] = true
	var a := CityZoomRoad.lot_info(s, Vector2i(4, 1))
	assert_eq(int(a["axis"]), 0, "a long row runs along X")
	assert_eq(int(a["w"]), 3, "three lots across: a boulevard")
	assert_eq(int(a["off"]), 1)
	assert_eq(CityZoomRoad.lot_info(s, Vector2i(4, 1)), a, "deterministic")


# --- off by default, City band identity -----------------------------------------------------------

func test_the_rules_are_off_by_default_everywhere() -> void:
	assert_false(CityConfig.new().zoom_rules_on, "the script default is off")
	assert_false(_cfg.zoom_rules_on, "the shipped city config is off")
	var v := CityView3D.new()
	add_child_autofree(v)
	assert_false(v.zoom_rules_on, "a new view has the rules off")
	assert_null(v.zoom_street, "and no node")
	assert_true(v.zr_hidden.is_empty() and v.zr_flat.is_empty(), "nothing hidden")
	var zr: Variant = v.building_material().get_shader_parameter(&"zr_on")
	assert_true(zr == null or float(zr) == 0.0, "the building shader switch is 0")


func test_the_city_band_is_untouched() -> void:
	var cam := CityIsoCamera.new()
	cam.ortho = 394.6
	assert_false(CityZoomRules.active_for(_cfg, cam), "an ortho camera is never ruled")
	var cfg_on := _cfg.duplicate() as CityConfig
	cfg_on.zoom_rules_on = true
	assert_false(CityZoomRules.active_for(cfg_on, cam), "even with the switch on, the plan frame is not")
	var p := CityIsoCamera.new()
	p.fov_deg = 40.0
	p.ortho = 394.6
	assert_false(CityZoomRules.active_for(cfg_on, p), "a perspective camera at the City scale is not")
	assert_eq(CityZoomOcclude.amount(_cfg, 4.9), 0.0, "nothing is hidden or flattened at the City scale")
	assert_eq(CityZoomRules.sky_k(_cfg, 4.9, 0.0), 0.0, "no sky")
	assert_eq(CityZoomRules.fade(_cfg.zr_fade_road, 4.9), 0.0, "no wet road")
	assert_eq(CityZoomRules.fade(_cfg.zr_fade_store, 4.9), 0.0, "no storefront band")
	assert_eq(CityZoomRules.band_of(_cfg, CityZoomLayers.focus_ppb(cam)), CityZoomRules.Band.CITY)
	var base := CityIsoCamera.new()
	base.ortho = 197.0
	assert_eq(base.shift_y, 0.0, "the lens shift is 0 unless set")
	assert_eq(base.copy().near_bu, 0.0)
	var q := base.project(Vector3(10.0, 0.0, 10.0))
	var sh := base.copy()
	sh.shift_y = 0.24
	assert_eq(sh.project(Vector3(10.0, 0.0, 10.0)), q, "the lens shift does not touch an orthographic camera")
