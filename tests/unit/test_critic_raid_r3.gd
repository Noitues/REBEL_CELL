extends GutTest
## Critic r3 raid (blind judge raid_ig2 on raid_03: the city a "murky, near-black purple mush", the target "just a red
## ring", THEN / END . HQ rings thin): the raid grade's light pools (warm on the stop fought, cool on the later stops
## still in the plan), the grade shader's new uniforms neutral by default (the city map keeps its look), the target
## stop's slot diamonds grown to a readable size within a cap, and the grease-pencil rings in the hero width over a drop
## shadow.

const GRADE := preload("res://shaders/city/city_map_grade.gdshader")


func _st(states: Array, on: Array) -> Array[Dictionary]:
	var roles: Array = [RaidStopMarks.TARGET, RaidStopMarks.THEN, RaidStopMarks.END]
	var out: Array[Dictionary] = []
	for i in states.size():
		out.append({"i": i, "id": "S%d" % i, "role": roles[mini(i, roles.size() - 1)], "state": states[i],
			"hq": i == states.size() - 1, "on": on[i]})
	return out


func test_the_stop_fought_takes_the_warm_pool_and_the_later_stops_the_cool_ones() -> void:
	var l: Dictionary = RaidStopMarks.grade_lights(_st([RaidStopMarks.CUR, RaidStopMarks.NEXT, RaidStopMarks.HQ_END], [true, true, true]))
	assert_eq(int(l["focus"]), 0, "the TARGET being fought is the warm pool")
	assert_eq(l["pools"], [1, 2], "THEN and END . HQ are cool pools, in route order")
	l = RaidStopMarks.grade_lights(_st([RaidStopMarks.FELL, RaidStopMarks.CUR, RaidStopMarks.HQ_END], [true, true, false]))
	assert_eq(int(l["focus"]), 1, "past a fallen stop the next one is fought")
	assert_eq(l["pools"], [], "a fallen stop is not lit; an off-board stop is not lit")
	l = RaidStopMarks.grade_lights(_st([RaidStopMarks.CUR, RaidStopMarks.NEXT, RaidStopMarks.HQ_END], [false, true, true]))
	assert_eq(int(l["focus"]), -1, "an off-board stop fought lights nothing")
	l = RaidStopMarks.grade_lights(_st([RaidStopMarks.HELD, RaidStopMarks.CALLED_OFF, RaidStopMarks.HQ_END], [true, true, true]))
	assert_eq(int(l["focus"]), -1, "nothing is fought after a hold")
	assert_eq(l["pools"], [2], "only our HQ end is still in the plan")


func test_the_grade_shaders_new_uniforms_leave_the_city_map_untouched() -> void:
	# read from the shader's source: the headless renderer keeps no uniform defaults
	var code: String = GRADE.code
	for decl in ["uniform float exposure = 1.0;", "uniform float focus_k = 0.0;", "uniform float pool_k = 0.0;", "uniform int pool_count = 0;"]:
		assert_true(code.contains(decl), "neutral by default: %s" % decl)


func test_the_raid_grade_lifts_the_city_into_the_mid_tones_with_lit_pools() -> void:
	var look: RaidLook = RaidLook.shared()
	assert_gt(look.raid_grade_exposure, 1.0, "the night city is exposed up")
	assert_gt(look.raid_grade_focus_k, 0.0, "the stop fought is lit")
	assert_gt(look.raid_grade_pool_k, 0.0, "the later stops are lit")
	assert_gt(look.raid_grade_focus_k, look.raid_grade_pool_k, "the stop fought is the brightest light")
	assert_eq(look.raid_grade_focus_tint, Palette.CRT_AMBER, "a warm token")
	assert_eq(look.raid_grade_pool_tint, Palette.NIGHT_LIGHT_COOL, "a cool world-light token, not the net's cyan")
	assert_gt(look.raid_grade_off_value, 0.5, "the rest dimmed, still readable as places")


func test_a_slot_diamond_grows_to_the_minimum_within_its_cap() -> void:
	var poly := PackedVector2Array([Vector2(0, -2), Vector2(4, 0), Vector2(0, 2), Vector2(-4, 0)])
	var grown: PackedVector2Array = BRaidBoard.slot_poly(poly, Vector2.ZERO, 3.0, 6.0, 1.4)
	assert_almost_eq(grown[1].x, 4.0 * 1.4, 0.001, "a tiny cell grows only up to the cap")
	grown = BRaidBoard.slot_poly(poly, Vector2.ZERO, 3.0, 3.6, 1.4)
	assert_almost_eq(grown[1].x, 4.0 * 1.2, 0.001, "to the minimum when under the cap")
	grown = BRaidBoard.slot_poly(poly, Vector2(10, 10), 12.0, 6.0, 1.4)
	assert_eq(grown, poly, "a cell already past the minimum keeps its size")


func test_pencil_rings_are_hero_width_over_a_drop_shadow() -> void:
	var look: RaidLook = RaidLook.shared()
	assert_true(look.pencil_ring_hero, "the rings take the kit's hero width")
	assert_gt(look.pencil_ring_halo_px, 0.0, "the drop shadow is wider than the wax")
	assert_gt(look.pencil_ring_halo_alpha, 0.5, "and dark enough to hold on the busy city")
	var l: RaidStopMarksLayer = autofree(RaidStopMarksLayer.new())
	l.board = Rect2(0, 0, 800, 600)
	l.pencil_rings_on = true
	var st: Array[Dictionary] = _st([RaidStopMarks.CUR, RaidStopMarks.NEXT, RaidStopMarks.HQ_END], [true, true, true])
	for i in st.size():
		var c := Vector2(200 + i * 150, 300)
		st[i].merge({"c": c, "anchor": c, "r_px": 20.0, "parts": []})
	l.stops = st
	var rings: Array[Dictionary] = l.pencil_rings()
	assert_eq(rings.size(), 3)
	for rg in rings:
		assert_true(bool(rg["hero"]), "%s in the hero width" % String(rg["key"]))


func test_the_plan_step_frames_tighter_than_the_other_steps() -> void:
	var look: RaidLook = RaidLook.shared()
	var cfg: CityConfig = CityView3D.CONFIG
	assert_true(look.plan_frame_on)
	assert_lt(look.plan_frame_margin_bu, cfg.raid_fit_margin, "a smaller margin than the whole-route frame")
	assert_lt(look.plan_frame_margin_share, cfg.raid_fit_margin_share, "a smaller safe share than the whole-route frame")
	assert_lt(look.plan_frame_min_ortho, cfg.raid_fit_min, "and it may zoom past the whole-route clamp")


func test_the_target_ring_grows_round_its_slot_diamonds() -> void:
	var c := Vector2(100, 100)
	var box := Rect2(70, 85, 60, 30)
	var r: Vector2 = RaidStopMarksLayer.enclose(c, Vector2(20, 10), box, 4.0)
	for q in [box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)]:
		var d: Vector2 = (Vector2(q) - c) / (r - Vector2(4, 4))
		assert_true(d.length() <= 1.0001, "corner %s inside the ring's inner edge" % q)
	assert_almost_eq((r.x - 4.0) / (r.y - 4.0), 16.0 / 6.0, 0.001, "the ring keeps its shape")
	assert_eq(RaidStopMarksLayer.enclose(c, Vector2(80, 80), box, 4.0), Vector2(80, 80), "a ring already round the box keeps its size")
