extends GutTest
## A-208 city look (art, the designer-approved keyframe): `city_look.tres` holds the recipe's facade, grime, ramp and window numbers
## (pinned here against RECIPE "A-208" / look208.json), the rules (`CityLook208`) give the wealth bands distinct looks, and
## `CityLookApply.pack` fills every uniform of `city_look208.gdshaderinc` in the shader's layout.

var _look: CityLookConfigData


func before_all() -> void:
	_look = load(CityLookConfigData.CONFIG_PATH)


func test_config_validates_and_bad_is_refused() -> void:
	assert_eq(_look.validate(), PackedStringArray(), "city_look.tres is valid")
	var bad: CityLookConfigData = _look.duplicate()
	bad.family_by_type = {}
	assert_false(bad.validate().is_empty(), "a type without a facade family is refused")
	var bad2: CityLookConfigData = _look.duplicate()
	bad2.curtain_k = Vector2(1.0, 0.5)
	assert_false(bad2.validate().is_empty(), "a reversed range is refused")


func test_recipe_values_are_pinned() -> void:
	assert_eq(_look.glass_swatches.size(), 3)
	assert_eq(_look.concrete_swatches.size(), 4)
	assert_eq(_look.brick_swatches.size(), 4)
	assert_eq(_look.panel_swatches.size(), 7)
	assert_eq(_look.metal_swatches.size(), 3)
	# fill4: glass warmed to plum (the recipe's 0.16, 0.22, 0.34 read navy at the tower poses), concrete to tan.
	assert_true(_look.glass_swatches[0].is_equal_approx(Color(0.30, 0.22, 0.33)), "glass swatch 0")
	assert_true(_look.concrete_swatches[0].is_equal_approx(Color(0.50, 0.44, 0.41)), "concrete swatch 0")
	assert_true(_look.panel_swatches[3].is_equal_approx(Color(0.52, 0.34, 0.46)), "dusty pink panel")
	assert_eq(_look.family_by_type[&"corp_tower"], [&"glass"])
	assert_eq(_look.family_by_type[&"walkup"], [&"brick", &"panel", &"concrete"])
	assert_almost_eq(_look.glass_min_wealth, 0.55, 1e-6)
	assert_almost_eq(_look.corp_tint, 0.18, 1e-6)
	assert_almost_eq(_look.terr_tint, 0.12, 1e-6)
	assert_almost_eq(_look.corp_wealth, 0.8, 1e-6)
	assert_almost_eq(_look.grime_age, 0.01, 1e-6)  # RF1 re-pin: WIP look1 e40d37720 (designer 2026-11-23, title-plate look: clean city, grime nearly off)
	assert_almost_eq(_look.splash_dark, 0.45, 1e-6)
	assert_almost_eq(_look.streak_per_10m, 1.4, 1e-6)
	assert_almost_eq(_look.crown_dark, 0.18, 1e-6)
	assert_almost_eq(_look.patch_share, 0.14, 1e-6)
	assert_eq(Array(_look.patch_land), [&"informal", &"residential_low", &"mixed"])
	# fill3 (art): the ramp leans mauve-violet against the game's cool district grade (the keyframe's ramp208 is neutral; DECISIONS).
	assert_true(_look.ramp_shadow.is_equal_approx(Color(0.12, 0.09, 0.145)), "look1 ramp shadow (RF1 re-pin, e40d37720)")
	assert_true(_look.ramp_mid.is_equal_approx(Color(0.235, 0.208, 0.298)), "look1 ramp mid")
	assert_true(_look.ramp_lit.is_equal_approx(Color(0.39, 0.333, 0.455)), "look1 ramp lit")
	assert_almost_eq(_look.albedo_glow, 0.0, 1e-6)  # RF1 re-pin: look1 e40d37720
	assert_almost_eq(_look.floor_reroll, 0.30, 1e-6)
	assert_almost_eq(_look.crest_red_share, 0.20, 1e-6)
	assert_eq(_look.curtain_k, Vector2(0.55, 1.0))
	assert_eq(_look.win_emit, Vector2(0.95, 1.7))
	assert_almost_eq(float(_look.lit_base[&"corp_tower"]), 0.35, 1e-6)  # fill4: 0.55 -> 0.35 (fill3 read as grey static)
	# The wealth weights are the recipe's (build's formula, A-208 section 1).
	assert_almost_eq(_look.w_land, 0.55, 1e-6)
	assert_almost_eq(_look.w_hq, 0.25, 1e-6)
	assert_almost_eq(_look.d_hq_max_m, 1200.0, 1e-6)


func test_no_red_swatch() -> void:
	# No new red (A-208 section 3: every brick hue is 22-30 degrees; nothing in the red band h < 20 or > 345 with s > 0.35).
	for fam: StringName in CityLookConfigData.FAMILIES:
		for c: Color in _look.swatches_of(fam):
			var h := c.h * 360.0
			assert_false((h < 20.0 or h > 345.0) and c.s > 0.35, "%s swatch %s is not red" % [fam, c])
	for k: Variant in _look.win_families:
		var w: Color = _look.win_families[k]
		assert_false((w.h * 360.0 < 20.0 or w.h * 360.0 > 345.0) and w.s > 0.35, "window family %s is not red" % k)


func test_wealth_bands_look_distinct() -> void:
	# The same office slab and draws, poor vs rich: concrete vs glass, tar vs clean roof, grime and facet roughness apart.
	var poor := CityLook208.of(_look, &"office_slab", 0.2, 0.3, 0.1, 0.5)
	var rich := CityLook208.of(_look, &"office_slab", 0.9, 0.9, 0.1, 0.5)
	assert_eq(poor["family"], &"concrete", "glass drops to concrete below glass_min_wealth")
	assert_eq(rich["family"], &"glass", "the rich keep the curtain wall")
	assert_true((rich["roof"] as Color).is_equal_approx(_look.roof_clean), "a rich roof is clean")
	assert_false((poor["roof"] as Color).is_equal_approx(_look.roof_clean), "a poor roof is tar")
	assert_gte(float(poor["grime"]), float(rich["grime"]), "poor is never cleaner than rich (look1: grime nearly off, RF1 re-pin)")
	assert_lt(float(rich["grime"]), 0.05, "rich and new reads clean")
	assert_gte(float(poor["jitter"]), float(rich["jitter"]), "facets are never smoother on the rich (look1 facet_jitter 0, RF1 re-pin)")
	var dc := (poor["facade"] as Color)
	var dr := (rich["facade"] as Color)
	assert_gt(Vector3(dc.r - dr.r, dc.g - dr.g, dc.b - dr.b).length(), 0.1, "the facade colours differ")
	# Across the bands, the mean grime falls monotonically with wealth.
	var last := 2.0
	for w: float in [0.1, 0.3, 0.5, 0.7, 0.9]:
		var g := CityLook208.grime(_look, w, 0.4)
		assert_lte(g, last, "grime never rises with wealth (%.1f)" % w)
		last = g


func test_window_mix_and_lit_share() -> void:
	var old_mix := CityLook208.window_mix(_look, &"walkup", 0.0)
	var new_mix := CityLook208.window_mix(_look, &"walkup", 1.0)
	assert_almost_eq(float(old_mix[&"warm"]), 0.70, 1e-6)
	assert_almost_eq(float(new_mix[&"warm"]), 0.50, 1e-6)
	var s := 0.0
	for k: Variant in CityLook208.window_mix(_look, &"walkup", 0.5):
		s += float(CityLook208.window_mix(_look, &"walkup", 0.5)[k])
	assert_almost_eq(s, 1.0, 1e-5, "a lerped mix still sums to 1")
	assert_almost_eq(CityLook208.lit_share(_look, &"walkup", 0.0), minf(0.5 * 1.15, _look.lit_max), 1e-6, "lit_base x age_k, capped at lit_max (look1 0.25, RF1 re-pin)")
	assert_almost_eq(CityLook208.lit_share(_look, &"corp_tower", 1.0), minf(0.35 * 1.1, _look.lit_max), 1e-6)


func test_pack_fills_the_shader_layout() -> void:
	var u := CityLookApply.pack(_look, 1.667)
	assert_eq(u[&"lk_on"], 1.0)
	assert_eq((u[&"lk_sw"] as Array).size(), CityLookApply.MAX_SWATCHES)
	assert_eq((u[&"lk_fam"] as Array).size(), CityLookConfigData.FAMILIES.size())
	assert_eq((u[&"lk_type_fam"] as Array).size(), CityBuildingsConfigData.TYPES.size())
	assert_eq((u[&"lk_mix_old"] as PackedFloat32Array).size(), CityBuildingsConfigData.TYPES.size() * CityLookApply.MIX_STRIDE)
	assert_eq((u[&"lk_patch_lu"] as PackedFloat32Array).size(), CityZonesConfigData.LAND_USES.size())
	assert_eq(u[&"lk_win_n"], _look.win_families.size())
	assert_almost_eq(float(u[&"lk_bu_per_m"]), 1.0 / 1.667, 1e-6)
	# Panel swatches start after glass 3 + concrete 4 + brick 4.
	assert_eq(u[&"lk_fam"][3], Vector2(11, 7))
	var ti := CityBuildingsConfigData.TYPES.find(&"walkup")
	assert_eq(u[&"lk_type_fam"][ti], Vector4(3, 2, 3, 1), "walkup: brick, panel, concrete")
	assert_almost_eq(float(u[&"lk_crest"]), 0.2, 1e-6)


func test_look_off_packs_the_shader_identity() -> void:
	# Off = only lk_on 0; every other lk_* keeps the include's declared default, which is the city as before A-208.
	var off: CityLookConfigData = _look.duplicate()
	off.look_on = false
	assert_eq(CityLookApply.pack(off, 1.667), {&"lk_on": 0.0}, "look off sets only the switch")
	CityLookApply.lab_off = true
	assert_eq(CityLookApply.pack(_look, 1.667), {&"lk_on": 0.0}, "the lab switch packs the same identity")
	CityLookApply.lab_off = false
	var inc := FileAccess.get_file_as_string("res://shaders/city/city_look208.gdshaderinc")
	assert_true(inc.contains("uniform float lk_on = 0.0;"), "the include's default is off")
	assert_true(inc.contains("uniform float lk_crest = 0.8;"), "the crest default is the pre-A-208 red share")
	assert_true(inc.contains("uniform vec2 lk_curtain = vec2(1.0);") and inc.contains("uniform vec2 lk_win_emit = vec2(1.0);"),
		"window gains default to 1")


func test_fill2_window_grid_and_landmark_ramp() -> void:
	# A-208 section 5 bays: res 1.4 x 1.5 m on 3.3 m; fill4: office / corp panes 3.0 / 3.6 m wide on 3.6 / 4.2 m; office / corp unlit panes are dark glass.
	assert_eq(_look.win_grid_m[&"res"], Vector4(3.3, 3.2, 1.4, 1.5))
	assert_eq(_look.win_grid_m[&"office"], Vector4(3.6, 3.2, 3.0, 1.9))
	assert_eq(_look.win_grid_m[&"corp"], Vector4(4.2, 3.2, 3.6, 1.9))
	assert_eq(Array(_look.win_dark_groups), [&"office", &"corp"])
	var u := CityLookApply.pack(_look, 1.667)
	var walk := CityBuildingsConfigData.TYPES.find(&"walkup")
	var corp := CityBuildingsConfigData.TYPES.find(&"corp_tower")
	assert_eq(u[&"lk_win_grid"][walk], Vector4(3.3, 3.2, 1.4, 1.5), "a walkup uses the res grid")
	assert_eq(u[&"lk_win_grid"][corp], Vector4(4.2, 3.2, 3.6, 1.9), "a corp tower uses the corp panes")
	assert_eq(u[&"lk_win_dark"][walk], 0.0)
	assert_eq(u[&"lk_win_dark"][corp], 1.0)
	# The Cell district takes the look's night ramp; another landmark keeps its own; the look off keeps every landmark's own.
	assert_eq(CityLookApply.landmark_ramp(_look, &"rebel_cell"), [_look.ramp_shadow, _look.ramp_mid, _look.ramp_lit] as Array[Color])
	assert_true(CityLookApply.landmark_ramp(_look, &"halcyon").is_empty())
	CityLookApply.lab_off = true
	assert_true(CityLookApply.landmark_ramp(_look, &"rebel_cell").is_empty(), "look off keeps the landmark's ramp")
	CityLookApply.lab_off = false
	var bad: CityLookConfigData = _look.duplicate()
	bad.win_grid_m = {}
	assert_false(bad.validate().is_empty(), "a window group without a grid is refused")


func test_fill3_body_keep_and_window_factor() -> void:
	# fill3 / fill4: 60 % of the game's own per-building hue is kept under the swatch; the look's window emission is halved.
	assert_almost_eq(_look.body_keep, 0.65, 1e-6)  # RF1 re-pin: COV1+COV2 723ce4535 (0.4 at look1)
	assert_almost_eq(_look.win_emit_k, 0.3, 1e-6)  # RF1 re-pin: look1 e40d37720
	var u := CityLookApply.pack(_look, 1.667)
	assert_almost_eq(float(u[&"lk_body_keep"]), 0.65, 1e-6)
	assert_almost_eq(float(u[&"lk_win_k"]), 0.3, 1e-6)
	var off := CityLookConfigData.new()
	assert_almost_eq(off.body_keep, 0.0, 1e-6, "default keeps none of the body (fill2 picture)")
	assert_almost_eq(off.win_emit_k, 1.0, 1e-6, "default window factor is identity")
	var bad: CityLookConfigData = _look.duplicate()
	bad.body_keep = 1.5
	assert_false(bad.validate().is_empty(), "body_keep above 1 is refused")
