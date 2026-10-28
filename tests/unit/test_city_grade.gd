extends GutTest
## G1 (tier fast): the raid city grade. The config maps every g1_* uniform the post declares, the levels follow the quality tier, the material class tags
## (street, water, park, building) are disjoint bands, the baked maps (district warmth, light spill, lamp lattice) have the sizes the shader assumes, the lamp lattice
## keeps the plates 28 % of lamps on, the 2D finish exists only at the top tier, and the hero facades / signs set is complete and keyed to its city seed.

const INC := "res://shaders/city/city_grade.gdshaderinc"
const POST := "res://shaders/city/city_post.gdshader"
## Campaign seed 7's city (CityPlan.current_seed()), the one the plates were picked in.
const PLATE_SEED := 5046707608688524560


func _declared(text: String, name: String) -> bool:
	var rx := RegEx.new()
	rx.compile("uniform\\s+[A-Za-z0-9]+\\s+" + name + "\\b")
	if rx.search(text) != null:
		return true
	var rx2 := RegEx.new()
	rx2.compile("uniform\\s+[A-Za-z0-9]+\\s+" + name + "\\[")
	return rx2.search(text) != null


func test_every_uniform_the_config_sets_is_declared_in_the_shader() -> void:
	var cfg := CityGradeLook.config()
	assert_not_null(cfg)
	var text := FileAccess.get_file_as_string(INC)
	assert_ne(text, "")
	var u := cfg.uniforms(2)
	for k: StringName in u:
		assert_true(_declared(text, String(k)), "city_grade.gdshaderinc declares no uniform %s" % k)
	assert_true(FileAccess.get_file_as_string(POST).contains("city_grade.gdshaderinc"), "city_post includes the grade")


func test_levels_follow_the_quality_tier() -> void:
	var cfg := CityGradeConfig.new()
	assert_eq(cfg.level_for(0), 1)
	assert_eq(cfg.level_for(1), 2)
	assert_eq(cfg.level_for(2), 3)
	assert_eq(cfg.level_for(9), 3, "a tier past the table takes the last level")
	cfg.enabled = false
	assert_eq(cfg.level_for(2), 0, "off = the old post")


func test_class_tags_are_disjoint_bands() -> void:
	var c := CityGradeLook.config()
	assert_lt(c.street_class_max, c.water_class_rough - c.water_class_tol, "street class under the water band")
	assert_lt(c.water_class_rough + c.water_class_tol, c.park_class_rough, "water band under the park tag")
	assert_lt(c.park_class_rough, 0.5, "every tag stays under the building class (ink and see-through read 0.5)")
	assert_lt(CityParkKit.TREE_TAG_ALPHA, 0.99, "the tree vertex alpha selects the tag")
	assert_eq(CityGradeLook.water_class(), c.water_class_rough)


func test_baked_maps_have_the_sizes_the_shader_assumes() -> void:
	var c := CityGradeLook.config()
	assert_not_null(c.warm_map)
	assert_eq(c.warm_map.get_size(), Vector2(960, 540))
	assert_not_null(c.spill_map)
	assert_eq(c.spill_map.get_size(), Vector2(1920, 1080))
	assert_not_null(c.lamp_map)
	assert_eq(c.lamp_map.get_size(), Vector2(256, 256), "one texel per lamp cell, index -128..127")
	var img := c.lamp_map.get_image()
	var on := 0
	for y in 256:
		for x in 256:
			if img.get_pixel(x, y).b > 0.5:
				on += 1
	assert_almost_eq(float(on) / 65536.0, 0.28, 0.02, "the plates lamp share")


func test_uniforms_are_deterministic() -> void:
	var a := CityGradeLook.config().uniforms(2)
	var b := CityGradeLook.config().uniforms(2)
	assert_eq(a.size(), b.size())
	for k: StringName in a:
		assert_eq(a[k], b[k], str(k))


func test_finish_runs_in_2d_only_at_the_top_tier() -> void:
	assert_null(CityGradeLook.finish_material(0))
	assert_null(CityGradeLook.finish_material(1))
	var m := CityGradeLook.finish_material(2)
	assert_not_null(m)
	assert_eq(m.get_shader_parameter(&"ref_height"), CityGradeLook.config().ref_height)


func test_facade_set_is_complete_and_keyed_to_its_seed() -> void:
	var fs := CityFacadeLook.facade_set()
	assert_not_null(fs)
	assert_eq(fs.seed, PLATE_SEED)
	assert_eq(fs.heroes.size(), 8, "eight hero towers")
	assert_eq(fs.signs.size(), 15, "fifteen wordless signs")
	var hero_signs := 0
	for w in fs.heroes + fs.signs:
		assert_gt(float(w["u1"]) - float(w["u0"]), 1.0)
		assert_gt(float(w["v1"]) - float(w["v0"]), 5.0)
		assert_true(int(w["kind"]) == 0 or int(w["kind"]) == 1)
	for w in fs.signs:
		if bool(w["hero"]):
			hero_signs += 1
		assert_true(float(w["uc"]) - float(w["sw"]) * 0.5 >= float(w["u0"]) - 0.01, "the sign sits inside its wall")
		assert_true(float(w["uc"]) + float(w["sw"]) * 0.5 <= float(w["u1"]) + 0.01)
		assert_true(int(w["typ"]) >= 0 and int(w["typ"]) <= 3)
	assert_eq(hero_signs, 1, "one hero facade breathes warm")


func test_facades_build_only_for_their_seed_and_when_graded() -> void:
	assert_null(CityFacadeLook.build(PLATE_SEED + 1, 2), "another city seed has no facades")
	var root := CityFacadeLook.build(PLATE_SEED, 2)
	assert_not_null(root)
	assert_eq(root.get_child_count(), 23)
	var mi := root.get_child(0) as MeshInstance3D
	assert_not_null(mi.material_override)
	assert_eq(mi.layers, 1 << (CityView3D.WORLD_LAYER - 1))
	root.free()


func test_ambient_model_is_the_default_and_is_seed_free() -> void:
	var c := CityGradeLook.config()
	assert_false(c.use_fitted_maps, "the generated ambient is the default; the fitted plate maps are the A/B toggle")
	var u := c.uniforms(2)
	assert_eq(u[&"g1_baked"], 0.0)
	for k in [&"g1_amb_up", &"g1_amb_wall", &"g1_amb_up_w", &"g1_amb_wall_w", &"g1_amb_water", &"g1_amb_sky"]:
		var v: Vector3 = u[k]
		assert_true(v.x >= 0.0 and v.y >= 0.0 and v.z >= 0.0, "%s is a light, not a shadow" % k)
	var up: Vector3 = u[&"g1_amb_up"]
	var wall: Vector3 = u[&"g1_amb_wall"]
	assert_gt(up.z, wall.z, "up-facing surfaces take more sky than walls")
	# The ambient reads only the world: no plate-frame or seed-bound input in its uniforms.
	var text := FileAccess.get_file_as_string("res://shaders/city/city_grade.gdshaderinc")
	var a := text.find("vec3 g1_ambient(")
	var b := text.find("vec3 g1_light_col(")
	assert_gt(a, 0)
	var body := text.substr(a, b - a)
	for bad in ["g1_plate_uv", "g1_spill_tex", "g1_warm_tex", "g1_hero", "g1_beacon", "g1_cone"]:
		assert_false(body.contains(bad), "the ambient must not read %s" % bad)


func test_plate_lights_follow_the_facade_seed() -> void:
	var fs := CityFacadeLook.facade_set()
	assert_not_null(CityFacadeLook.build(fs.seed, 2))
	assert_null(CityFacadeLook.build(fs.seed + 1, 2))


func test_graded_buildings_are_opaque_and_toggle_back() -> void:
	assert_true(CityGradeLook.opaque_buildings(2), "no roads through the buildings under the grade")
	assert_false(CityGradeLook.opaque_buildings(2) and CityGradeConfig.new().see_through_buildings)
	var c := CityGradeConfig.new()
	c.see_through_buildings = true
	CityGradeLook.use(c)
	assert_false(CityGradeLook.opaque_buildings(2), "the A/B toggle brings the old see-through back")
	CityGradeLook.use(load(CityGradeLook.CONFIG_PATH) as CityGradeConfig)


func test_sky_visibility_reads_only_the_height_field() -> void:
	var u := CityGradeLook.config().uniforms(2)
	assert_true(u.has(&"g1_skyvis") and u.has(&"g1_skyvis_b"))
	var text := FileAccess.get_file_as_string("res://shaders/city/city_grade.gdshaderinc")
	var a := text.find("float g1_sky_vis(")
	var b := text.find("vec3 g1_light_col(")
	var body := text.substr(a, b - a)
	assert_true(body.contains("g1_height_tex"))
	for bad in ["g1_plate_uv", "g1_spill_tex", "g1_warm_tex", "screen_tex"]:
		assert_false(body.contains(bad), "sky visibility must not read %s" % bad)


func test_shore_smoothing_keeps_land_and_only_moves_the_beach() -> void:
	var cfg := CityConfig.new()
	assert_true(cfg.shore_smooth_on)
	var plan := CityPlan.for_seed(CityPlan.current_seed())
	var t := plan.terrain
	if t == null:
		pending("no terrain for this seed")
		return
	var r := cfg.city_rect
	var moved := 0
	for y in range(r.position.y, r.end.y, 3):
		for x in range(r.position.x, r.end.x, 3):
			var h := t.height_at(x, y)
			var s := CityMeshKit.shore_h(cfg, t, x, y)
			if h >= cfg.shore_beach_bu:
				assert_eq(s, h, "terrain above the beach is untouched")
			elif absf(s - h) > 0.001:
				moved += 1
			if h >= 0.0:
				assert_gte(s, 0.0 if h >= 0.0 else -1.0, "real land is never sunk under the sea plane")
	assert_gt(moved, 0, "the beach corners are smoothed")
