extends GutTest
## Critic r5 raid (blind judge raid_ig4: the city "dark, noisy, low-contrast", the r4 calm read as murk; "a yellow eye
## spotlight beam ... cuts across the target"; "the stop rings float over the noise"): the grade lifts and calms by
## colour more than by value, the plan step hides the landmarks' beams, and the pencil rings lie on their stop's ground
## lot (its inscribed ellipse in perspective) with the HQ heart at the lot's centre.


func _st(states: Array) -> Array[Dictionary]:
	var roles: Array = [RaidStopMarks.TARGET, RaidStopMarks.THEN, RaidStopMarks.END]
	var out: Array[Dictionary] = []
	for i in states.size():
		var c := Vector2(200 + i * 200, 300)
		# a lot seen in iso: a diamond 80 px wide, 40 px tall round (c.x, c.y + 10), the mark floats 10 px over it
		var g := PackedVector2Array([c + Vector2(0, -10), c + Vector2(40, 10), c + Vector2(0, 30), c + Vector2(-40, 10)])
		out.append({"i": i, "id": "S%d" % i, "role": roles[mini(i, 2)], "state": states[i], "hq": i == states.size() - 1,
			"on": true, "c": c, "anchor": c, "r_px": 20.0, "parts": [], "ground": g})
	return out


func test_the_grade_lifts_and_calms_by_colour_more_than_by_value() -> void:
	var look: RaidLook = RaidLook.shared()
	assert_gt(look.raid_grade_exposure, 1.8, "more exposure than r4")
	assert_lt(look.raid_grade_gamma, 0.7, "mid-tones lifted past r4")
	assert_gt(look.raid_grade_off_value, 0.55, "off the route the city keeps more value than r4")
	assert_lt(look.raid_grade_off_sat, 0.4, "and loses more colour than r4")
	assert_gt(1.0 - look.raid_grade_off_sat, 1.0 - look.raid_grade_off_value, "desaturated more than darkened")
	assert_lt(look.raid_grade_vignette_k, 0.5, "a softer vignette than r4")


func test_the_plan_step_hides_the_landmark_beams() -> void:
	assert_true(RaidLook.shared().plan_hide_landmark_beams)
	assert_true(CityView3D.CONFIG.landmark_footprint_skip.has("beam"), "the beams are the meshes named beam")


func test_ground_axes_are_the_lots_half_edges() -> void:
	var g := PackedVector2Array([Vector2(0, -10), Vector2(40, 10), Vector2(0, 30), Vector2(-40, 10)])
	var ax: Array[Vector2] = RaidStopMarksLayer.ground_axes(g)
	assert_eq(ax[0], Vector2(0, 10), "the lot's centre")
	assert_eq(ax[1], Vector2(20, 10), "half the first edge pair")
	assert_eq(ax[2], Vector2(-20, 10), "half the second edge pair")


func test_ring_k_holds_the_box() -> void:
	var c := Vector2.ZERO
	var a := Vector2(20, 10)
	var b := Vector2(-20, 10)
	var box := Rect2(-30, -5, 60, 10)
	var k: float = RaidStopMarksLayer.ring_k(c, a, b, box, 0.0)
	var inv: Transform2D = Transform2D(a * k, b * k, c).affine_inverse()
	for q in [box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)]:
		assert_true((inv * Vector2(q)).length() <= 1.0001, "corner %s inside" % q)


func test_pencil_rings_lie_on_the_ground_lot_and_the_heart_sits_inside() -> void:
	var l: RaidStopMarksLayer = autofree(RaidStopMarksLayer.new())
	l.board = Rect2(0, 0, 900, 600)
	l.pencil_rings_on = true
	l.stops = _st([RaidStopMarks.CUR, RaidStopMarks.NEXT, RaidStopMarks.HQ_END])
	var rings: Array[Dictionary] = l.pencil_rings()
	assert_eq(rings.size(), 3)
	for i in rings.size():
		var ax: Array[Vector2] = RaidStopMarksLayer.ground_axes(l.stops[i]["ground"])
		assert_eq(Vector2(rings[i]["c"]), ax[0], "%s centred on its ground lot, not on the floating mark" % rings[i]["key"])
		var bb := Rect2(ax[0], Vector2.ZERO)
		for q: Vector2 in rings[i]["pts"]:
			bb = bb.expand(q)
		assert_gt(bb.size.x / bb.size.y, 1.6, "%s squashed by the camera pitch like its lot" % rings[i]["key"])
	assert_eq(RaidStopMarksLayer.ground_centre(l.stops[2]), Vector2(600, 310), "the HQ heart at the lot's centre, inside its ring")


func test_plan_quiet_is_on_only_in_the_plan_step() -> void:
	var look: RaidLook = RaidLook.shared()
	assert_true(look.plan_quiet_on)
	assert_eq(look.plan_quiet(BRaidView.STEP_PLAN), look.plan_quiet_k, "plan: quiet")
	for st in [BRaidView.STEP_BRIEF, BRaidView.STEP_PLAYBACK, BRaidView.STEP_AFTER]:
		assert_eq(look.plan_quiet(st), 1.0, "%s: untouched" % st)


func test_quiet_is_set_on_the_building_material_and_put_back() -> void:
	# a stub of the buildings' shared material: the real shader, no GPU
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/city/city_building.gdshader")
	assert_true(m.shader.code.contains("uniform float quiet = 1.0;"), "the shader's quiet is neutral by default")
	assert_eq(CityView3D.quiet_of(m), 1.0, "unset: untouched")
	var look: RaidLook = RaidLook.shared()
	CityView3D.apply_quiet(m, look.plan_quiet(BRaidView.STEP_PLAN))
	assert_eq(CityView3D.quiet_of(m), look.plan_quiet_k, "the plan step sets it")
	CityView3D.apply_quiet(m, look.plan_quiet(BRaidView.STEP_PLAYBACK))
	assert_eq(CityView3D.quiet_of(m), 1.0, "the next step puts it back")
	CityView3D.apply_quiet(null, 0.5)
	assert_eq(CityView3D.quiet_of(null), 1.0, "no material: nothing")


func test_the_off_route_glitter_knee_is_neutral_on_the_city_map() -> void:
	var code: String = (load("res://shaders/city/city_map_grade.gdshader") as Shader).code
	assert_true(code.contains("uniform float off_hi_k = 0.0;"), "no knee by default")
	assert_gt(RaidLook.shared().raid_grade_off_hi_k, 0.0, "the raid compresses the far lit windows")


## Critic r5 (the off-route window density): the grade's thin pass is inert on the city map (k 0 by default) and on
## in the raid, keeping only a sparse share of the far windows.
func test_the_off_route_thin_pass_is_neutral_on_the_city_map_and_sparse_in_the_raid() -> void:
	var code: String = (load("res://shaders/city/city_map_grade.gdshader") as Shader).code
	assert_true(code.contains("uniform float off_thin_k = 0.0;"), "no thinning by default")
	var look: RaidLook = RaidLook.shared()
	assert_gt(look.raid_grade_off_thin_k, 0.0, "the raid thins the far lit windows")
	assert_lte(look.raid_grade_off_thin_k, 1.0)
	assert_gt(look.raid_grade_off_thin_keep, 0.0, "some windows stay: the blocks read as lived in")
	assert_lt(look.raid_grade_off_thin_keep, 0.5, "the kept windows are sparse")
	assert_gt(look.raid_grade_off_thin_px, 0.0)
	assert_gt(look.raid_grade_off_thin_cell, 0.0)


## Critic r5 (quiet): the signs / storefront / lamp / roof-board quads (city_neon, city_zoom_layer) take the facade
## quiet too: neutral by default, set by set_building_quiet in the plan step and put back after (no GPU: a stub quad
## under a bare CityView3D).
func test_quiet_reaches_the_emissive_quads_and_is_put_back() -> void:
	for path in CityView3D.QUIET_SHADERS:
		assert_true((load(path) as Shader).code.contains("uniform float quiet = 1.0;"), "%s: neutral by default" % path)
	var cv := CityView3D.new()
	var mats: Array[ShaderMaterial] = []
	for path in CityView3D.QUIET_SHADERS:
		var q := MeshInstance3D.new()
		var m := ShaderMaterial.new()
		m.shader = load(path)
		q.material_override = m
		cv.add_child(q)
		mats.append(m)
	var other := MeshInstance3D.new()
	var om := ShaderMaterial.new()
	# RF1: a spatial stand-in; city_map_grade is a canvas_item shader (since ptn2 it hands TEXTURE to a helper), which errors on a 3D mesh
	var other_shader := Shader.new()
	other_shader.code = "shader_type spatial; void fragment() { ALBEDO = vec3(1.0); }"
	om.shader = other_shader
	other.material_override = om
	cv.add_child(other)
	var look: RaidLook = RaidLook.shared()
	cv.set_building_quiet(look.plan_quiet(BRaidView.STEP_PLAN))
	for m in mats:
		assert_eq(CityView3D.quiet_of(m), look.plan_quiet_k, "the plan step quiets the quad")
	assert_eq(om.get_shader_parameter(&"quiet"), null, "other shaders are left alone")
	cv.set_building_quiet(look.plan_quiet(BRaidView.STEP_PLAYBACK))
	for m in mats:
		assert_eq(CityView3D.quiet_of(m), 1.0, "the next step puts it back")
	cv.free()
