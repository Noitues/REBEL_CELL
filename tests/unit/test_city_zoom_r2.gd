extends GutTest
## ART zoom rules round 2 (art/netrun-zoom): frontage scoring (CityZoomFrame), the tower fade gate, the real-scale fascia text, the hero cap, the corp-colour car lights and the ground mist.
## Pure maths and quad lists only: no rendering.

var _cfg: CityConfig


func before_all() -> void:
	_cfg = load("res://content/config/city_config.tres") as CityConfig


## A synthetic city: a row of lots at y 0 (the frontage, heights `row_h`), towers `tower_h` in rows 1..3 behind, everything else open road.
func _scene(row_h: float, tower_h: float, x0: int = -6, x1: int = 6) -> Array:
	var occ := {}
	var road := {}
	for y in range(-12, 8):
		for x in range(x0 - 4, x1 + 5):
			road[Vector2i(x, y)] = true
	for x in range(x0, x1 + 1):
		occ[Vector2i(x, 0)] = row_h
		road.erase(Vector2i(x, 0))
		for y in range(1, 4):
			occ[Vector2i(x, y)] = tower_h if (x + y) % 2 == 0 else row_h
			road.erase(Vector2i(x, y))
	return [occ, road]


# --- frontage scoring ------------------------------------------------------------------------------

func test_a_midrise_row_beats_a_canyon_of_towers() -> void:
	var good := _scene(_cfg.zr_frame_h_bu, _cfg.zr_frame_tower_bu + 10.0)
	var bad := _scene(45.0, 45.0)
	var front := Vector2(0.0, 0.5)  # the frontage line at the lot boundary y = 0.. looking S (+y)
	front = Vector2(0.5, 0.0)
	var sg := CityZoomFrame.score(_cfg, good[0], good[1], front, Vector2i(0, 1))
	var sb := CityZoomFrame.score(_cfg, bad[0], bad[1], front, Vector2i(0, 1))
	assert_false(bool(sg["gated"]), "the ideal frame is not gated")
	assert_gt(float(sg["score"]), float(sb["score"]) + 0.1, "33 m mid-rises with towers behind beat a 90 m canyon")
	assert_gt(float(sg["row"]), 0.9, "a row at the target height scores its row term fully")
	assert_lt(float(sb["row"]), 0.05, "a 90 m row scores no row term")


func test_the_eye_lot_must_be_open_and_the_wedge_clear() -> void:
	var sc: Array = _scene(_cfg.zr_frame_h_bu, 30.0)
	var occ: Dictionary = sc[0]
	var road: Dictionary = sc[1]
	var front := Vector2(0.5, 0.0)
	var d := CityZoomFrame.eye_lots(_cfg)
	var eye := CityZoomFrame.cell_at(front, Vector2i(0, 1), -d, 0.0)
	occ[eye] = 20.0
	var s1 := CityZoomFrame.score(_cfg, occ, road, front, Vector2i(0, 1))
	assert_true(bool(s1["gated"]), "a prism on the eye lot gates the frame out")
	assert_eq(float(s1["score"]), 0.0)
	occ.erase(eye)
	for x in range(-3, 4):
		for y in range(-4, 0):
			occ[Vector2i(x, y)] = 20.0
	var s2 := CityZoomFrame.score(_cfg, occ, road, front, Vector2i(0, 1))
	assert_true(bool(s2["gated"]), "a block in the wedge between the eye and the facade gates it out")


func test_a_slope_gates_the_frame_and_a_wide_road_scores_wide() -> void:
	var sc: Array = _scene(_cfg.zr_frame_h_bu, 30.0)
	var front := Vector2(0.5, 0.0)
	assert_true(bool(CityZoomFrame.score(_cfg, sc[0], sc[1], front, Vector2i(0, 1), _cfg.zr_frame_flat_bu + 0.5)["gated"]), "a slope between the eye and the frontage gates")
	var wide := CityZoomFrame.score(_cfg, sc[0], sc[1], front, Vector2i(0, 1))
	assert_gt(int(wide["wide_lots"]), 12, "the street in front of the row crosses the whole frame")
	assert_eq(float(wide["wide"]), 1.0)
	# a narrow cross street: blocks 2 lots either side of the centre in the row in front of the facade
	var occ: Dictionary = (sc[0] as Dictionary).duplicate()
	var road: Dictionary = (sc[1] as Dictionary).duplicate()
	for x in [-2, 2]:
		occ[Vector2i(x, -1)] = 20.0
		road.erase(Vector2i(x, -1))
	var narrow := CityZoomFrame.score(_cfg, occ, road, front, Vector2i(0, 1))
	assert_eq(int(narrow["wide_lots"]), 3, "one open lot each side of the centre")
	assert_lt(float(narrow["wide"]), float(wide["wide"]))


func test_a_canyon_along_the_view_axis_is_not_a_frontage() -> void:
	# an avenue running along the look axis: buildings at x = -2 and +2 all the way, open in the middle
	var occ := {}
	var road := {}
	for y in range(-12, 8):
		for x in range(-8, 9):
			if absi(x) >= 2:
				occ[Vector2i(x, y)] = 18.0
			else:
				road[Vector2i(x, y)] = true
	var front := Vector2(0.5, 0.0)
	var sc := CityZoomFrame.score(_cfg, occ, road, front, Vector2i(0, 1))
	assert_true(bool(sc["gated"]), "walls beside the lens gate a canyon out")
	assert_eq(float(sc["score"]), 0.0)


func test_best_is_deterministic_and_finds_the_good_frame() -> void:
	var sc := _scene(_cfg.zr_frame_h_bu, 30.0)
	var ground := func(_l: Vector2) -> float: return 0.0
	var area := Rect2i(-8, -10, 16, 14)
	var a := CityZoomFrame.best(_cfg, sc[0], sc[1], area, ground, 6)
	var b := CityZoomFrame.best(_cfg, sc[0], sc[1], area, ground, 6)
	assert_gt(a.size(), 0)
	assert_eq(a.size(), b.size())
	for i in a.size():
		assert_eq(a[i]["front"], b[i]["front"], "same scan, same order")
		assert_eq(a[i]["look"], b[i]["look"])
	assert_eq(int(a[0]["look"]), 1, "the best frame looks +y (S) at the mid-rise row")
	for i in range(1, a.size()):
		assert_true(float(a[i - 1]["score"]) >= float(a[i]["score"]), "sorted by score")


func test_occupancy_covers_multi_lot_prisms_with_their_tallest_roof() -> void:
	var prisms: Array = [{"cell": Rect2i(2, 3, 2, 2), "h": 10.0}, {"cell": Rect2i(3, 3, 1, 1), "h": 30.0}]
	var occ := CityZoomFrame.occupancy(prisms)
	assert_eq(occ.size(), 4)
	assert_eq(float(occ[Vector2i(2, 3)]), 10.0)
	assert_eq(float(occ[Vector2i(3, 3)]), 30.0)


# --- tower fade ------------------------------------------------------------------------------------

func test_bodies_under_35_m_are_never_faded() -> void:
	var h35 := _cfg.zr_tfade_h_bu.x  # 17.5 BU = 35 m
	assert_eq(_cfg.zr_tfade_h_bu.x * 2.0, 35.0, "the gate is 35 m")
	for d: float in [10.0, 40.0, 100.0, 300.0]:
		assert_eq(CityZoomRules.tower_fade(_cfg, h35 - 1.0, h35 - 1.0, d), 0.0, "a mid-rise stays itself at %.0f BU" % d)
	assert_eq(CityZoomRules.tower_fade(_cfg, 5.0, 16.5, 40.0), 0.0, "the 33 m frontage row at the frame distance is untouched")


func test_tall_towers_fade_with_height_and_distance() -> void:
	var last := -1.0
	for z: float in [10.0, 18.0, 25.0, 32.0, 40.0, 60.0]:
		var f := CityZoomRules.tower_fade(_cfg, z, 60.0, 20.0)
		assert_true(f >= last, "monotone with height")
		last = f
	assert_almost_eq(CityZoomRules.tower_fade(_cfg, 60.0, 60.0, 20.0), _cfg.zr_tfade_k, 0.001, "the top of a tall tower reaches the largest share")
	last = -1.0
	for d: float in [10.0, 40.0, 80.0, 140.0, 200.0]:
		var f2 := CityZoomRules.tower_fade(_cfg, 4.0, 60.0, d)
		assert_true(f2 >= last, "monotone with distance")
		last = f2
	assert_gt(CityZoomRules.tower_fade(_cfg, 4.0, 60.0, 200.0), 0.5, "a far tower is a fogged silhouette down to its foot")
	assert_eq(CityZoomRules.tower_fade(_cfg, 4.0, 16.0, 200.0), 0.0, "a far mid-rise is not a tower")
	assert_eq(CityZoomRules.tower_fade(_cfg, 60.0, 60.0, 20.0, 0.0), 0.0, "the facade gate (City band) turns it off")


func test_windows_thin_out_but_the_crown_keeps_its_light() -> void:
	var tf := CityZoomRules.tower_fade(_cfg, 50.0, 60.0, 100.0)
	assert_lt(CityZoomRules.tower_lit(_cfg, tf, 20.0), 0.6, "the shaft's windows dim")
	assert_eq(CityZoomRules.tower_lit(_cfg, tf, _cfg.zr_tfade_crown_bu - 0.5), 1.0, "crown accents stay lit")
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/city/city_building.gdshader") as Shader
	CityZoomStreet.apply_building_uniforms(mat, _cfg, true)
	assert_eq((mat.get_shader_parameter(&"zr_tf") as Vector4).w, 1.0)
	CityZoomStreet.apply_building_uniforms(mat, _cfg, false)
	assert_eq(float(mat.get_shader_parameter(&"zr_on")), 0.0, "off: every zr uniform is the default")


# --- text at real scale ----------------------------------------------------------------------------

func test_fascia_letters_are_04_to_06_metres() -> void:
	for key in 200:
		var cell := CityStreetPlan.fascia_cell(_cfg, key * 31 + 5, key % 4, key % 7)
		var letter_m := cell * 5.0 * 2.0
		assert_between(letter_m, 0.4 - 0.001, 0.6 + 0.001, "letter height of key %d" % key)


func test_wall_text_quads_are_one_row_of_real_letters() -> void:
	var out := CityStreetPlan.build_for_band(&"storefront", CityZoomRules.Band.STREET, 1234, _cfg)
	var n := 0
	var biggest := 0.0
	for q: Dictionary in out:
		if int(q["cls"]) != CityStreetPlan.TEXT_CLS:
			continue
		var lo := INF
		var hi := -INF
		for p: Vector3 in q["pts"]:
			lo = minf(lo, p.y)
			hi = maxf(hi, p.y)
		if lo > 4.0:
			continue  # the upper tiers (blade, panel, roof) have their own sizes
		n += 1
		biggest = maxf(biggest, hi - lo)
	assert_gt(n, 0, "the wall has fascia text")
	assert_lt(biggest, _cfg.zr_text_h_bu.y, "one glyph run of the fascia is never taller than a letter (0.6 m)")


func test_text_never_overruns_its_bay() -> void:
	var cell := CityStreetPlan.fascia_cell(_cfg, 7, 0, 0)
	assert_lt(CityStreetPlan.text_width("SOLACE RX", cell), 9.0 * 4.0 * cell, "9 letters of 0.5 m stay within a few metres")
	assert_lt(CityStreetPlan.text_width("HOTEL", cell), _cfg.zr_bay_w.y, "a 5 letter name fits the widest bay with room to spare")


func test_unreadable_text_falls_back_to_a_bar() -> void:
	var bar := CityStreetPlan._text_or_bar("TEA", 0.05, 0.0, 0.0, 0.5, true)
	assert_eq(bar.size(), 1, "one glyph bar")
	var txt := CityStreetPlan._text_or_bar("TEA", 0.05, 0.0, 0.0, 0.5, false)
	assert_gt(txt.size(), 3)


# --- hero cap --------------------------------------------------------------------------------------

func test_hero_cap_is_six_percent() -> void:
	assert_almost_eq(_cfg.zr_hero_cap, 0.06, 0.0001, "docs 2.1.5: one hero per frame, at most 6 % of the frame")


func test_hero_filter_keeps_one_screen_under_the_cap_and_scales_the_rest() -> void:
	var items: Array[Dictionary] = []
	for i in 6:
		items.append({"area": 0.009 * float(i + 1), "id": i})
	items.append({"area": 0.2, "id": 99})
	var keep := CityZoomHero.pick(_cfg, items)
	assert_eq(keep.size(), 1, "one hero")
	assert_eq(int(keep[0]), 5, "the biggest screen under the cap (6 %)")
	var over: Array[Dictionary] = [{"area": 0.3, "id": 1}, {"area": 0.5, "id": 2}]
	assert_eq(CityZoomHero.pick(_cfg, over).size(), 0, "when every screen is over the cap none stays")
	assert_lt(CityZoomHero.scale_to_cap(_cfg, 0.3), 1.0)
	assert_almost_eq(CityZoomHero.scale_to_cap(_cfg, 0.03), 1.0, 0.0001)
	assert_almost_eq(CityZoomHero.scale_to_cap(_cfg, 0.24) * CityZoomHero.scale_to_cap(_cfg, 0.24) * 0.24, _cfg.zr_hero_cap, 0.0001, "area scales by the square of the linear scale")


func test_hero_size_limits_a_tower_tall_panel() -> void:
	assert_true(CityZoomHero.size_ok(_cfg, Vector2(7.0, 3.5)), "a 14 x 7 m billboard may be the hero")
	assert_false(CityZoomHero.size_ok(_cfg, Vector2(24.0, 5.5)), "a 48 m tall slab is not a billboard")
	var q := {"pts": [Vector3(0, 0, 0), Vector3(5, 0, 0), Vector3(5, 20, 0), Vector3(0, 20, 0)]}
	var sz := CityZoomStreet.quad_size(q)
	assert_eq(sz, Vector2(20.0, 5.0), "long side first")
	assert_false(CityZoomHero.size_ok(_cfg, sz), "the round-1 panel (5 x 20 BU) is dropped")


func test_plaza_lots_are_the_open_wedge_in_front_of_the_frontage() -> void:
	var occ := {Vector2i(0, 3): 10.0, Vector2i(9, 0): 10.0}
	var eye := Vector2(0.5, 8.5)
	var look := Vector2(0.0, -1.0)
	var p := CityZoomFrame.plaza_lots(_cfg, eye, look, occ, 6.5)
	assert_true(p.has(Vector2i(0, 5)), "the lot ahead of the lens is plaza")
	assert_false(p.has(Vector2i(0, 3)), "a standing prism is not")
	assert_false(p.has(Vector2i(9, 0)), "a lot beyond the reach is not")
	assert_false(p.has(Vector2i(0, 12)), "nothing behind the eye")
	assert_true(p.has(Vector2i(3, 2)), "the wedge widens with the frame at depth")
	assert_false(p.has(Vector2i(8, 6)), "a lot far outside the frame is not")
	var q := CityZoomFrame.plaza_lots(_cfg, eye, look, occ, 6.5)
	assert_eq(p.size(), q.size(), "deterministic")


func test_the_mirror_renders_every_frame_while_the_camera_moves_and_rarely_when_still() -> void:
	assert_eq(CityZoomRoad.reflect_mode(_cfg, 0, 7), SubViewport.UPDATE_ALWAYS, "moving")
	assert_eq(CityZoomRoad.reflect_mode(_cfg, 12, 7), SubViewport.UPDATE_ALWAYS, "just stopped: 12 frames of grace")
	assert_eq(CityZoomRoad.reflect_mode(_cfg, 20, 7), SubViewport.UPDATE_DISABLED, "still: held")
	assert_eq(CityZoomRoad.reflect_mode(_cfg, 20, _cfg.zr_refl_idle_frames * 4), SubViewport.UPDATE_ONCE, "still: refreshed on the idle beat")
	assert_gt(_cfg.zr_refl_far_k, 1.0, "the mirror reaches past the frontage")


# --- cars and mist ---------------------------------------------------------------------------------

func test_car_lights_follow_the_corp_colour_rule() -> void:
	var corp := Color(1.0, 0.55, 0.10)
	var head := CityZoomRoad.car_head(_cfg, corp)
	assert_almost_eq(head.v, 0.55, 0.01, "head = the corp hue at V 0.55 (round 4)")
	assert_almost_eq(head.h, corp.h, 0.01)
	var tail := CityZoomRoad.car_tail(_cfg, corp)
	assert_almost_eq(tail.v, 0.38, 0.01, "tail = the corp hue at V 0.38")
	assert_almost_eq(tail.h, corp.h, 0.01, "both lights keep the corp hue")
	assert_gt(_cfg.zr_car_gain, 1.0, "the head is drawn at a higher gain")


func test_car_streaks_are_deterministic_corp_coloured_and_capped() -> void:
	var street := {}
	for x in range(-6, 7):
		street[Vector2i(x, 0)] = true
		street[Vector2i(x, 1)] = true
	var corps: Array[StringName] = [&"solace", &"halcyon"]
	var hq_at := {&"solace": Vector2(-20.0, 0.0), &"halcyon": Vector2(30.0, 0.0)}
	var ground := func(_l: Vector2) -> float: return 0.0
	var a := CityZoomRoad.streaks_for(_cfg, street, ground, Vector2.ZERO, 200.0, corps, hq_at, 7, 38.0)
	var b := CityZoomRoad.streaks_for(_cfg, street, ground, Vector2.ZERO, 200.0, corps, hq_at, 7, 38.0)
	assert_gt(a.size(), 8, "streaks exist")
	assert_lte(a.size(), _cfg.zr_car_count * 2, "capped")
	assert_eq(a.size(), b.size())
	for i in a.size():
		assert_eq(a[i]["cols"], b[i]["cols"], "same cars every build")
	for q: Dictionary in a:
		for p: Vector3 in q["pts"]:
			assert_between(p.y, 0.25, 0.55, "lights at car height")


func test_streaks_keep_a_minimum_pixel_thickness() -> void:
	var street := {Vector2i(0, 0): true, Vector2i(1, 0): true, Vector2i(2, 0): true}
	var ground := func(_l: Vector2) -> float: return 0.0
	for ppb: float in [10.0, 38.0, 90.0]:
		var qs := CityZoomRoad.streaks_for(_cfg, street, ground, Vector2.ZERO, 500.0, [], {}, 3, ppb)
		assert_gt(qs.size(), 0)
		var p: Array = qs[0]["pts"]
		var w := ((p[0] as Vector3) - (p[3] as Vector3)).length()
		assert_true(w * ppb >= 2.4, "at least 2.5 px thick at ppb %.0f (%.2f px)" % [ppb, w * ppb])


func test_mist_card_is_a_low_additive_gradient() -> void:
	var m := CityZoomSky.mist_card(_cfg, Vector3(0, 0.05, 40.0), Vector2(1, 0), 40.0, 1.0)
	var arr := m.surface_get_arrays(0)
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var cols: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	var top := 0.0
	var bright_foot := false
	for i in verts.size():
		top = maxf(top, verts[i].y)
		if verts[i].y < 0.1 and cols[i].r > 0.02:
			bright_foot = true
		if verts[i].y > 1.0:
			assert_eq(cols[i].r, 0.0, "black at the top (additive: invisible)")
	assert_almost_eq(top, _cfg.zr_mist_h_bu + 0.05, 0.01, "the mist is zr_mist_h_bu high")
	assert_true(bright_foot, "lit at the foot")


# --- deterministic capture ---------------------------------------------------------------------------

func test_freeze_is_off_by_default() -> void:
	assert_false(_cfg.zr_freeze)
	assert_false(_cfg.zoom_rules_on)
