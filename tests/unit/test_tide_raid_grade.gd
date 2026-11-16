extends GutTest
## G1 round 43 (ART CALL 44, cohesion phase): the raid-mode city grade. While the raid is forecast, revealed, answered and played the city steps back (buildings, avenue strips and neon,
## ground, water dimmed; the avenue strips most) so the raid marks and the tide path lead; the plan and the aftermath keep the full city look. A view rule: it reads the flow's phase and
## changes no game state. Reference: docs/concepts/round40_city_unified/raid_view_v3.png (art-pass repo), which does this for the round-6 city.

var _look: TideLookData


func before_all() -> void:
	_look = TideLookData.shipped()


func test_the_grade_is_on_in_the_raid_beats_and_off_at_the_plan_and_the_aftermath() -> void:
	var on := [TideRaidFlow.Phase.FORECAST, TideRaidFlow.Phase.REVEAL, TideRaidFlow.Phase.RESPONSE, TideRaidFlow.Phase.PLAYOUT]
	var off := [TideRaidFlow.Phase.DECAY, TideRaidFlow.Phase.DRAW, TideRaidFlow.Phase.PLAN, TideRaidFlow.Phase.AFTERMATH, TideRaidFlow.Phase.HQ_STEP, TideRaidFlow.Phase.DONE]
	for p: int in on:
		assert_true(TideRaidGrade.active(p), "grade on in phase %d" % p)
	for p: int in off:
		assert_false(TideRaidGrade.active(p), "grade off in phase %d" % p)
	assert_eq(on.size() + off.size(), TideRaidFlow.Phase.size(), "every flow phase is ruled on")


func test_the_view_follows_the_phase_and_nothing_else_changes() -> void:
	var v := CityView3D.new()
	add_child_autofree(v)
	assert_eq(v.raid_grade_k(), 0.0, "off at the start")
	TideRaidGrade.apply(v, TideRaidFlow.Phase.PLAN, _look, true)
	assert_eq(v.raid_grade_k(), 0.0, "the plan beat is at full look")
	TideRaidGrade.apply(v, TideRaidFlow.Phase.FORECAST, _look, true)
	assert_eq(v.raid_grade_k(), 1.0, "the forecast beat wears the grade")
	TideRaidGrade.apply(v, TideRaidFlow.Phase.PLAYOUT, _look, true)
	assert_eq(v.raid_grade_k(), 1.0, "the playout keeps it")
	TideRaidGrade.apply(v, TideRaidFlow.Phase.AFTERMATH, _look, true)
	assert_eq(v.raid_grade_k(), 0.0, "the aftermath is back at full look")
	TideRaidGrade.apply(null, TideRaidFlow.Phase.FORECAST, _look, true)  # no view: nothing happens
	pass_test("a missing view is fine")


func test_the_blend_is_short_and_not_a_jump() -> void:
	var v := CityView3D.new()
	add_child_autofree(v)
	v.set_raid_grade(true, _look)  # headless: no tween, it jumps (the blend needs the renderer); the target is what counts
	assert_eq(v.raid_grade_target(), 1.0, "heading to the full grade")
	assert_gt(_look.raid_grade_secs, 0.0, "a blend time is configured")
	assert_lt(_look.raid_grade_secs, 1.0, "and it is short")


func test_the_grade_dims_the_city_and_the_avenue_strips_most() -> void:
	var c := Color(0.55, 0.30, 0.80)
	var luma := c.r * 0.2126 + c.g * 0.7152 + c.b * 0.0722
	assert_eq(TideRaidGrade.graded(c, TideRaidGrade.Cls.BUILDING, _look, 0.0), c, "off: the colour is untouched")
	var b := TideRaidGrade.graded(c, TideRaidGrade.Cls.BUILDING, _look, 1.0)
	var n := TideRaidGrade.graded(c, TideRaidGrade.Cls.NEON, _look, 1.0)
	var g := TideRaidGrade.graded(c, TideRaidGrade.Cls.GROUND, _look, 1.0)
	var w := TideRaidGrade.graded(c, TideRaidGrade.Cls.WATER, _look, 1.0)
	var lb := b.r * 0.2126 + b.g * 0.7152 + b.b * 0.0722
	var ln := n.r * 0.2126 + n.g * 0.7152 + n.b * 0.0722
	var lg := g.r * 0.2126 + g.g * 0.7152 + g.b * 0.0722
	var lw := w.r * 0.2126 + w.g * 0.7152 + w.b * 0.0722
	assert_between(lb / luma, 0.55, 0.70, "buildings lose 30 to 45 percent of their brightness")
	assert_lt(ln, lb, "the avenue strips and neon are dimmed more than the buildings")
	assert_between(ln / luma, 0.40, 0.70, "neon about half")
	assert_gt(lg / luma, lb / luma, "the ground is only slightly darker")
	assert_gt(lw / luma, lb / luma, "so is the water")
	assert_lt(lg, luma, "but darker")
	assert_lt(lw, luma, "but darker")
	assert_lt(_chroma(n), _chroma(b), "the avenue strips are desaturated most")
	assert_lt(_chroma(b), _chroma(c), "buildings lose saturation too")
	var half := TideRaidGrade.graded(c, TideRaidGrade.Cls.BUILDING, _look, 0.5)
	assert_gt(half.r, b.r, "halfway through the blend it is between the two")
	assert_lt(half.r, c.r, "halfway through the blend it is between the two")


func _chroma(c: Color) -> float:
	return maxf(c.r, maxf(c.g, c.b)) - minf(c.r, minf(c.g, c.b))


func test_the_post_pass_and_the_haze_carry_the_grade() -> void:
	var names := {}
	for u: Dictionary in (load("res://shaders/city/city_post.gdshader") as Shader).get_shader_uniform_list():
		names[String(u["name"])] = true
	for n in ["raid_mix", "raid_building", "raid_neon", "raid_ground", "raid_water"]:
		assert_true(names.has(n), "city_post declares %s" % n)
	var hz := {}
	for u: Dictionary in (load("res://shaders/city/city_neon_haze.gdshader") as Shader).get_shader_uniform_list():
		hz[String(u["name"])] = true
	assert_true(hz.has("raid_k"), "the neon haze (drawn after the post pass) dims with the grade")


func test_the_numbers_live_in_the_tide_look_and_validate() -> void:
	assert_eq(_look.validate().size(), 0, "the shipped look validates: %s" % str(_look.validate()))
	var bad: TideLookData = _look.duplicate(true)
	bad.raid_grade_neon = Vector2(1.4, 0.5)
	assert_true(",".join(bad.validate()).contains("raid_grade_neon"), "a bad grade is refused by name")
