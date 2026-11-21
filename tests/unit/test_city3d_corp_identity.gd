extends GutTest
## PROCGEN slice 9 (S9.1): the corporation identity table. Solace has an entry (palette, sign family, detail vocab, porthole
## rows) that validates; its buildings take the table's pale green-grey palette; every other corporation has no entry and keeps
## today's colour; the porthole uniforms reach the kit material.

const CONFIG := preload("res://content/config/city_config.tres")


func test_solace_entry_validates() -> void:
	var d := CityCorpIdentity.of(&"solace")
	assert_not_null(d)
	assert_eq(d.validate(), PackedStringArray())
	assert_eq(d.id, CorpIdentityData.id_for(&"solace"))
	assert_true(CityCorpIdentity.has_detail(&"solace", &"porthole_rows"))


func test_other_corps_have_no_entry() -> void:
	for c in [&"halcyon", &"meridian", &"orbital", &"aurelian", &"", &"rebel_cell"]:
		assert_null(CityCorpIdentity.of(c), String(c))
		assert_true(CityCorpIdentity.palette(c).is_empty())


func test_solace_palette_is_pale_green_grey() -> void:
	var cfg: CityConfig = CONFIG
	var pal := CityCorpIdentity.palette(&"solace")
	for k in 6:
		var c := CityMeshKit.base_color(cfg, {"key": k, "terr": &"solace"})
		var base: Color = pal[k % pal.size()]
		assert_almost_eq(c.g / maxf(base.g, 1e-4), c.r / maxf(base.r, 1e-4), 0.001, "jitter is a value factor only")
		assert_true(c.g > c.r and c.g > c.b * 0.99, "green leads")
		assert_true(c.get_luminance() > 0.45, "pale")
	var h := CityMeshKit.base_color(cfg, {"key": 3, "terr": &"halcyon"})
	assert_true(h.b > h.g, "halcyon keeps its violet district colour")


func test_kit_material_carries_portholes() -> void:
	var m := ShaderMaterial.new()
	CitySolaceKit.apply_material(m, CONFIG, 1.0)
	var d := CityCorpIdentity.of(&"solace")
	assert_eq(m.get_shader_parameter(&"kit_porthole"), d.porthole_pitch)
	assert_gt(d.porthole_pitch.x, 0.0)


func test_landmark_occupancy_and_crown_holo() -> void:
	var look := load("res://assets/city/landmarks/landmark_look.tres") as LandmarkLook
	var m := LandmarkMaterials.make("lm_win", look, &"solace", false)
	assert_lt(float(m.get_shader_parameter("occ_share")), 1.0, "solace lights a share of floor bands")
	var o := LandmarkMaterials.make("lm_win", look, &"halcyon", false)
	assert_eq(float(o.get_shader_parameter("occ_share")), 1.0, "other corps unchanged")
	var h := CityCrownHolo.build(look.crown_holo_by_corp.get(&"solace", {}), Vector3(1, 50, 2))
	assert_not_null(h)
	assert_gt(h.position.y, 50.0)
	assert_null(CityCrownHolo.build(look.crown_holo_by_corp.get(&"halcyon", {}), Vector3.ZERO))
	h.free()


func test_grade_keep_reaches_the_shaders() -> void:
	var d := CityCorpIdentity.of(&"solace")
	assert_gt(d.grade_keep, 0.0, "solace keeps its palette through the grade")
	var m := ShaderMaterial.new()
	CitySolaceKit.apply_material(m, CONFIG, 1.0)
	assert_eq(float(m.get_shader_parameter(&"kit_grade_tag")), d.grade_tag, "the kit writes the identity tag")
	assert_lt(d.grade_tag, 1.0, "distinct from the plain building tag")
	var post := ShaderMaterial.new()
	CityGradeLook.apply(post, 2, CONFIG)
	assert_eq(post.get_shader_parameter(&"g1_corp_keep"), Vector2(d.grade_tag, d.grade_keep), "the post reads tag and share")


func test_grade_keep_neutralises_ramp_tint_uniform() -> void:
	var m := ShaderMaterial.new()
	CitySolaceKit.apply_material(m, CONFIG, 1.0)
	assert_eq(float(m.get_shader_parameter(&"kit_grade_keep")), CityCorpIdentity.of(&"solace").grade_keep, "the building shader drops the toon-ramp tint by grade_keep for Solace territory")
