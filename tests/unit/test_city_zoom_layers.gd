extends GutTest
## ART per-zoom layers (art/netrun-zoom): the gating rules of the view-only detail layers. Off by default (nothing in an existing view changes); a building's dressing is a pure hash of its
## prism key (deterministic, independent of the camera rect); the neon share is selective (about 1 in 3); each class fades in by screen scale; no layer geometry below the build threshold.

var _cfg: CityConfig


func before_all() -> void:
	_cfg = load("res://content/config/city_config.tres") as CityConfig


## A one-lot prism at lot `cell` (square footprint a little under the lot), tall enough for a roof sign.
func _prism(key: int, cell: Vector2i, h: float = 40.0) -> Dictionary:
	var c := CityIsoCamera.lot_to_world(_cfg, Vector2(cell) + Vector2(0.5, 0.5))
	var hs := _cfg.lot_bu * 0.43
	var poly := PackedVector2Array([Vector2(c.x - hs, c.z - hs), Vector2(c.x + hs, c.z - hs), Vector2(c.x + hs, c.z + hs), Vector2(c.x - hs, c.z + hs)])
	return {"poly": poly, "y0": 0.0, "h": h, "taper": 1.0, "centre": Vector2(c.x, c.z), "cell": Rect2i(cell, Vector2i.ONE), "key": key, "hq": false}


func _streets_around(cell: Vector2i) -> Dictionary:
	var s := {}
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		s[cell + d] = true
	return s


func _everywhere() -> Rect2:
	return Rect2(-2000.0, -2000.0, 4000.0, 4000.0)


func test_the_switch_is_off_by_default_everywhere() -> void:
	assert_false(CityConfig.new().zoom_layers_on, "the script default is off")
	assert_false(_cfg.zoom_layers_on, "the shipped city config is off")
	var v := CityView3D.new()
	add_child_autofree(v)
	assert_false(v.zoom_layers_on, "a new view has the layers off")
	assert_null(v.zoom_layers, "and no dressing node")
	var zl: Variant = v.building_material().get_shader_parameter(&"zl_on")
	assert_true(zl == null or float(zl) == 0.0, "the building shader's switch is 0")


func test_the_view_switch_drives_the_shader_uniform_and_nothing_else() -> void:
	var v := CityView3D.new()
	add_child_autofree(v)
	v.set_zoom_layers(true)
	assert_eq(float(v.building_material().get_shader_parameter(&"zl_on")), 1.0, "on: the shader switch is 1")
	assert_eq(v.building_material().get_shader_parameter(&"zl_win_ppb"), _cfg.zl_win_ppb, "the window fade comes from the config")
	v.set_zoom_layers(false)
	assert_eq(float(v.building_material().get_shader_parameter(&"zl_on")), 0.0, "off again: the shader switch is 0")
	assert_null(v.zoom_layers, "no node without a model")


func test_a_building_is_dressed_the_same_whatever_the_rect() -> void:
	var prisms: Array[Dictionary] = []
	for i in 12:
		prisms.append(_prism(1000 + i * 37, Vector2i(i * 2, 0)))
	var streets := {}
	for i in 12:
		var cell := Vector2i(i * 2, 0)
		streets.merge(_streets_around(cell))
	var g := func(_l: Vector2) -> float: return 0.0
	var all := CityZoomPlan.plan(_cfg, prisms, streets, g, _everywhere(), _everywhere())
	var again := CityZoomPlan.plan(_cfg, prisms, streets, g, _everywhere(), _everywhere())
	assert_gt(all.size(), 100, "the street-facing buildings are dressed")
	assert_eq(all.size(), again.size(), "the same input gives the same quad count")
	for i in all.size():
		assert_eq((all[i]["pts"] as Array)[0], (again[i]["pts"] as Array)[0], "quad %d is identical" % i)
	# A rect that holds only building 5: its quads are exactly the full plan's quads of that owner.
	var c5: Vector2 = prisms[5]["centre"]
	var small := Rect2(c5 - Vector2(2.0, 2.0), Vector2(4.0, 4.0))
	var part := CityZoomPlan.plan(_cfg, prisms, streets, g, small, small)
	var want := all.filter(func(q: Dictionary) -> bool: return int(q["own"]) == 5)
	assert_eq(part.size(), want.size(), "a small rect gives the same quads for the building it holds")
	for i in want.size():
		assert_eq((part[i]["pts"] as Array)[2], (want[i]["pts"] as Array)[2], "owner 5 quad %d is the same" % i)
	for q: Dictionary in part:
		assert_eq(int(q["own"]), 5, "nothing else is dressed")


func test_nothing_is_dressed_outside_the_rects_or_off_the_street() -> void:
	var prisms: Array[Dictionary] = [_prism(4242, Vector2i(3, 3))]
	var g := func(_l: Vector2) -> float: return 0.0
	assert_eq(CityZoomPlan.plan(_cfg, prisms, _streets_around(Vector2i(3, 3)), g, Rect2(), Rect2()).size(), 0, "no rect, no quads")
	assert_eq(CityZoomPlan.plan(_cfg, prisms, {}, g, _everywhere(), _everywhere()).size(), 0, "no street beside it: no shop front, sign or strip, and the roof sign needs a wall too")
	var walls := CityZoomPlan.street_walls(_cfg, prisms[0], {Vector2i(4, 3): true})
	assert_eq(walls.size(), 1, "one street lot, one street wall")
	assert_eq(walls[0]["n"], Vector2(1.0, 0.0), "the wall faces +x")


func test_the_far_classes_and_the_near_classes_follow_their_own_rects() -> void:
	var prisms: Array[Dictionary] = []
	for i in 30:
		prisms.append(_prism(7000 + i * 13, Vector2i(i * 2, 0)))
	var streets := {}
	for p in prisms:
		streets.merge(_streets_around((p["cell"] as Rect2i).position))
	var g := func(_l: Vector2) -> float: return 0.0
	var far_only := CityZoomPlan.plan(_cfg, prisms, streets, g, _everywhere(), Rect2())
	var with_near := CityZoomPlan.plan(_cfg, prisms, streets, g, _everywhere(), _everywhere())
	assert_gt(with_near.size(), far_only.size(), "the near rect adds quads")
	for q: Dictionary in far_only:
		var cls := int(q["cls"])
		assert_true(cls == CityZoomPlan.Cls.STRIP or cls == CityZoomPlan.Cls.ROOF, "outside the near rect only the strip and roof signs are built (class %d)" % cls)


func test_neon_is_selective_about_one_in_three_and_deterministic() -> void:
	var n := 0
	var total := 3000
	for k in total:
		var a := CityZoomPlan.is_neon(_cfg, 500 + k * 7)
		assert_eq(a, CityZoomPlan.is_neon(_cfg, 500 + k * 7), "the same key gives the same answer")
		if a:
			n += 1
	var share := float(n) / float(total)
	assert_almost_eq(share, _cfg.zl_neon_share, 0.04, "the neon share is the configured one (%.3f)" % share)
	assert_lt(share, 0.4, "never most of the street")


func test_a_dark_building_gets_unlit_signs_and_a_neon_one_lit_frames() -> void:
	var lit_key := -1
	var dark_key := -1
	for k in 400:
		if CityZoomPlan.is_neon(_cfg, 100 + k) and lit_key < 0:
			lit_key = 100 + k
		if not CityZoomPlan.is_neon(_cfg, 100 + k) and dark_key < 0:
			dark_key = 100 + k
	var g := func(_l: Vector2) -> float: return 0.0
	var peak := {}
	for key in [lit_key, dark_key]:
		var prisms: Array[Dictionary] = [_prism(key, Vector2i(3, 3))]
		var best := 0.0
		for q: Dictionary in CityZoomPlan.plan(_cfg, prisms, _streets_around(Vector2i(3, 3)), g, _everywhere(), _everywhere()):
			if int(q["cls"]) == CityZoomPlan.Cls.ROOF or int(q["cls"]) == CityZoomPlan.Cls.BLADE:
				for c: Color in q["cols"]:
					best = maxf(best, maxf(c.r, maxf(c.g, c.b)))
		peak[key] = best
	if peak[dark_key] > 0.0:
		assert_lt(float(peak[dark_key]), 1.0, "roof and blade signs of a non-neon building stay dim")
	if peak[lit_key] > 0.0:
		assert_gt(float(peak[lit_key]), 1.5, "the neon building's signs are lit")


func test_each_class_fades_in_by_screen_scale() -> void:
	var f := CityZoomPlan.fades(_cfg)
	assert_eq(f.size(), CityZoomPlan.CLASS_COUNT, "a fade for every class slot")
	for cls in [CityZoomPlan.Cls.ROOF, CityZoomPlan.Cls.STORE, CityZoomPlan.Cls.BLADE, CityZoomPlan.Cls.PROPS, CityZoomPlan.Cls.WET, CityZoomPlan.Cls.HAZE]:
		var v: Vector4 = f[cls]
		assert_eq(CityZoomPlan.fade_at(v, v.x * 0.5), 0.0, "class %d is off below its in-scale" % cls)
		assert_eq(CityZoomPlan.fade_at(v, v.y * 2.0), 1.0, "class %d is on above its in-scale" % cls)
		var a := CityZoomPlan.fade_at(v, lerpf(v.x, v.y, 0.3))
		var b := CityZoomPlan.fade_at(v, lerpf(v.x, v.y, 0.7))
		assert_lt(a, b, "class %d rises with the scale" % cls)
	var strip: Vector4 = f[CityZoomPlan.Cls.STRIP]
	assert_eq(CityZoomPlan.fade_at(strip, (strip.y + strip.z) * 0.5), 1.0, "the district strip is full between its two fades")
	assert_eq(CityZoomPlan.fade_at(strip, strip.w * 2.0), 0.0, "and gives way to the shop bays up close")
	assert_lt(_cfg.zl_fade_store.x, _cfg.zl_fade_strip.w, "the bays begin before the strip is gone")


func test_no_geometry_is_built_below_the_build_scale() -> void:
	var plan_cam := CityIsoCamera.new()
	plan_cam.ortho = 394.0
	plan_cam.viewport = Vector2(1920, 1080)
	var r := CityZoomLayers.rects_for(_cfg, plan_cam)
	assert_false((r[0] as Rect2).has_area(), "the plan frame (5 px per BU) builds nothing")
	assert_eq(CityZoomLayers.tier_of(_cfg, plan_cam), 0, "tier 0")
	var d := plan_cam.copy()
	d.ortho = 131.0
	assert_eq(CityZoomLayers.tier_of(_cfg, d), 2, "the district frame (15 px per BU) builds the near classes too")
	var d2 := plan_cam.copy()
	d2.ortho = 197.0
	assert_eq(CityZoomLayers.tier_of(_cfg, d2), 1, "the x2 frame builds the far classes only")
	var street := CityIsoCamera.new()
	street.viewport = Vector2(1920, 1080)
	street.fov_deg = 62.0
	street.ortho = 48.0
	street.yaw_deg = -90.0
	street.pitch_deg = 10.0
	assert_eq(CityZoomLayers.tier_of(_cfg, street), 2, "a street camera builds everything")
	var e := street.eye()
	var rs := CityZoomLayers.rects_for(_cfg, street)
	assert_true((rs[1] as Rect2).has_point(Vector2(e.x, e.z)), "the near rect holds the eye")
