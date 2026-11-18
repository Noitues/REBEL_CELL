extends GutTest
## Critic r4 raid (blind judge raid_ig3: the city "busy and similar in value all over", the target to be the focal point
## with "a TARGET A3 label naming the stop" and the lane unit counts at the stop, "a cleaner ring, not a hand-drawn
## scribble"): the grade's route corridor, glow and vignette (neutral on the city map), the corridor polyline from the
## legs still to come, the plan step's stop names, the lane chips set out from the board, and the one-loop ring.

const GRADE := preload("res://shaders/city/city_map_grade.gdshader")


func _st(states: Array, on: Array) -> Array[Dictionary]:
	var roles: Array = [RaidStopMarks.TARGET, RaidStopMarks.THEN, RaidStopMarks.END]
	var out: Array[Dictionary] = []
	for i in states.size():
		var c := Vector2(200 + i * 150, 300)
		out.append({"i": i, "id": ["A3", "C1", RaidRoute.HQ][mini(i, 2)], "role": roles[mini(i, roles.size() - 1)], "state": states[i],
			"hq": i == states.size() - 1, "on": on[i], "c": c, "anchor": c, "r_px": 20.0, "parts": []})
	return out


func test_the_corridor_and_vignette_are_neutral_on_the_city_map() -> void:
	var code: String = GRADE.code
	for decl in ["uniform int route_count = 0;", "uniform float glow_k = 0.0;", "uniform float vignette_k = 0.0;"]:
		assert_true(code.contains(decl), "neutral by default: %s" % decl)


func test_the_raid_grade_calms_the_city_off_the_route() -> void:
	var look: RaidLook = RaidLook.shared()
	assert_lt(look.raid_grade_off_value, 0.75, "off the route the city is pulled down further than r3")
	assert_lt(look.raid_grade_off_sat, 0.65, "and desaturated further")
	assert_gt(look.raid_grade_corridor_r + look.raid_grade_corridor_soft, 0.0, "the route corridor stays lit")
	assert_gt(look.raid_grade_glow_k, 0.0, "a glow under the route")
	assert_lt(look.raid_grade_glow_k, 0.3, "a subtle one")
	assert_gt(look.raid_grade_vignette_k, 0.0, "a soft vignette")


func test_the_corridor_follows_only_the_route_still_to_come() -> void:
	var legs: Array = [
		{"pts": PackedVector2Array([Vector2(0, 0), Vector2(10, 0)]), "style": RaidStopMarks.STYLE_PASSED},
		{"pts": PackedVector2Array([Vector2(10, 0), Vector2(20, 5), Vector2(30, 10)]), "style": RaidStopMarks.STYLE_APPROACH},
		{"pts": PackedVector2Array([Vector2(30, 10), Vector2(40, 20)]), "style": RaidStopMarks.STYLE_APPROACH},
		{"pts": PackedVector2Array([Vector2(40, 20), Vector2(50, 50)]), "style": RaidStopMarks.STYLE_OFF},
	]
	var r: PackedVector2Array = RaidLookSkin.route_corridor(legs, 64)
	assert_eq(r, PackedVector2Array([Vector2(10, 0), Vector2(20, 5), Vector2(30, 10), Vector2(40, 20)]), "approach legs joined, no repeat")
	var long := PackedVector2Array()
	for i in 200:
		long.append(Vector2(i, 0))
	var thin: PackedVector2Array = RaidLookSkin.route_corridor([{"pts": long, "style": RaidStopMarks.STYLE_APPROACH}], 64)
	assert_eq(thin.size(), 64, "thinned to the shader's array")
	assert_eq(thin[0], long[0], "the first point kept")
	assert_eq(thin[63], long[199], "the last point kept")


func test_the_plan_step_names_the_target_and_the_next_stop() -> void:
	var l: RaidStopMarksLayer = autofree(RaidStopMarksLayer.new())
	var st: Array[Dictionary] = _st([RaidStopMarks.CUR, RaidStopMarks.NEXT, RaidStopMarks.HQ_END], [true, true, true])
	l.name_stops = true
	assert_eq(l.label_word(st[0]), tr("TARGET") + " A3", "TARGET A3")
	assert_eq(l.label_word(st[1]), tr("THEN") + " C1", "THEN C1")
	assert_eq(l.label_word(st[2]), tr("END . HQ"), "our HQ keeps END . HQ")
	l.name_stops = false
	assert_eq(l.label_word(st[0]), tr("TARGET"), "other steps keep the role word")


func test_a_lane_chip_sits_out_from_the_board_past_its_entry() -> void:
	var l: RaidStopMarksLayer = autofree(RaidStopMarksLayer.new())
	var ln: Dictionary = {"at": Vector2(100, 100), "out": Vector2(-1, 0), "letter": "A", "units": [{"k": "a", "n": 8}, {"k": "b", "n": 1}]}
	var r: Rect2 = l.lane_chip_rect(ln)
	assert_almost_eq(r.end.x, 100.0 - RaidLook.shared().lane_chip_out_px, 0.01, "its near edge out from the entry")
	assert_almost_eq(r.get_center().y, 100.0, 0.01, "level with the entry")
	assert_gt(r.size.x, l.lane_chip_size({"at": Vector2.ZERO, "out": Vector2.UP, "letter": "A", "units": [{"k": "a", "n": 8}]}).x,
		"one more kind, a wider chip")


func test_the_ring_is_one_confident_loop() -> void:
	var look: RaidLook = RaidLook.shared()
	assert_lt(look.pencil_ring_turns, PencilShapes.loop_turns(), "fewer turns than the kit's hand loop")
	assert_lt(look.pencil_ring_tail, 0.11, "a shorter tail than the kit's")
	var l: RaidStopMarksLayer = autofree(RaidStopMarksLayer.new())
	l.board = Rect2(0, 0, 800, 600)
	l.pencil_rings_on = true
	l.stops = _st([RaidStopMarks.CUR, RaidStopMarks.NEXT, RaidStopMarks.HQ_END], [true, true, true])
	for rg in l.pencil_rings():
		assert_gt((rg["pts"] as PackedVector2Array).size(), 2, "%s carries its loop" % rg["key"])
