extends GutTest
## FX2-B (ART-FX2): the batch-B effect families (pen_draw_on, code_bits, number_pop, press_in), three options each.
## Every option of every event is configured, fits its step's budget at any speed and its tier's caps (length,
## hit-stop, shake, debris, also counted on the drawn frames); the same seed shows the same, another seed differs;
## drawn marks step on twos and hold still once drawn; headless plays nothing; one skip completes a player and puts
## the shaken and pressed nodes back; a played card's sticker lands on its target and its bits land inside it.

var families: Array[Script] = [FxFamPenDrawOn, FxFamCodeBits, FxFamNumberPop, FxFamPressIn]
const SAMPLES := 24
const EPS := 0.0001
const POLY := [Vector2(400, 200), Vector2(470, 210), Vector2(460, 290), Vector2(410, 285)]


func after_each() -> void:
	Motion.force_live = false
	Motion.set_speed(1.0)


func _ctx(seed: int) -> Dictionary:
	return {"seed": seed, "at": Vector2(430, 250), "from": Vector2(300, 420), "to": Vector2(430, 250), "poly": PackedVector2Array(POLY),
		"size": Vector2(64, 46), "from_text": "12", "to_text": "9", "delta": "-3"}


func _opt(fam: Script, event: StringName, v: StringName) -> FxEventData:
	return fam.call("option", event, v)


func _plan(fam: Script, event: StringName, v: StringName, ctx: Dictionary) -> Dictionary:
	return fam.call("plan", event, ctx, v)


func _frame(fam: Script, p: Dictionary, t: float, ctx: Dictionary) -> Array:
	return fam.call("frame", p, t, ctx)


func _each(cb: Callable) -> void:
	for fam in families:
		for event in _k(fam, "EVENTS"):
			for v in _k(fam, "VARIANTS"):
				cb.call(fam, StringName(event), StringName(v))


func test_every_option_is_configured() -> void:
	_each(func(fam: Script, event: StringName, v: StringName) -> void:
		var e: FxEventData = _opt(fam, event, v)
		assert_not_null(e, "%s %s %s" % [_k(fam, "FAMILY"), event, v])
		if e == null:
			return
		assert_not_null(FxKit.config().tier(e.tier), "%s tier" % e.id)
		assert_true(Motion.has(e.budget_motion), "%s budget %s" % [e.id, e.budget_motion])
		assert_false(e.effects.is_empty(), "%s effects" % e.id)
		var p: Dictionary = _plan(fam, event, v, _ctx(1))
		assert_false(p.is_empty(), "%s plans" % e.id)
		# something shows mid-way: drawn primitives, or (press_in) the real control pressed
		var tm: float = float(p["total"]) * 0.6
		var shows: bool = not _frame(fam, p, tm, _ctx(1)).is_empty()
		if fam == FxFamPressIn:
			shows = shows or FxFamPressIn.pose(p, float(p["a"]), {})["scale"] != Vector2.ONE or FxFamPressIn.pose(p, float(p["a"]), {})["offset"] != Vector2.ZERO
		assert_true(shows, "%s shows mid-way" % e.id))
	for fam in families:
		assert_has(_k(fam, "VARIANTS"), fam.call("data").get("variant"), "%s variant chosen" % _k(fam, "FAMILY"))


func test_budget_held_at_every_speed() -> void:
	for speed in [1.0, 2.0, 4.0]:
		Motion.set_speed(speed)
		_each(func(fam: Script, event: StringName, v: StringName) -> void:
			var e: FxEventData = _opt(fam, event, v)
			var p: Dictionary = _plan(fam, event, v, _ctx(3))
			var budget: float = Motion.seconds(e.budget_motion)
			assert_true(float(p["total"]) <= budget + EPS, "%s %.3f <= %.3f at x%.1f" % [e.id, p["total"], budget, speed]))
	Motion.set_speed(1.0)
	_each(func(fam: Script, event: StringName, v: StringName) -> void:
		var p: Dictionary = _plan(fam, event, v, {"seed": 3, "budget": 0.05})
		assert_true(float(p["total"]) <= 0.05 + EPS, "%s squeezed" % p["id"])
		# at x1 the option's own numbers fit (tuned to the budget and the tier, not cut by them)
		var p1: Dictionary = _plan(fam, event, v, _ctx(1))
		assert_almost_eq(float(p1["k"]), 1.0, EPS, "%s natural fit" % p1["id"]))


func test_tier_caps_and_debris_on_every_frame() -> void:
	_each(func(fam: Script, event: StringName, v: StringName) -> void:
		var e: FxEventData = _opt(fam, event, v)
		var tier: FxTierData = FxKit.config().tier(e.tier)
		var ctx: Dictionary = _ctx(2)
		var p: Dictionary = _plan(fam, event, v, ctx)
		assert_true(float(p["total"]) * 1000.0 <= tier.length_cap_ms() + EPS, "%s length" % e.id)
		assert_true(float(p["h"]) * 1000.0 <= tier.hitstop_cap_ms() + EPS, "%s hit-stop" % e.id)
		assert_true(float(p["shake"]) <= tier.shake_cap_px() + EPS, "%s shake" % e.id)
		var most: int = 0
		for k in SAMPLES + 1:
			most = maxi(most, FxFamPrims.debris_n(_frame(fam, p, float(p["end"]) * k / SAMPLES, ctx)))
		assert_true(most <= tier.debris_max, "%s debris %d <= %d" % [e.id, most, tier.debris_max]))


func test_same_seed_same_show_other_seed_differs() -> void:
	_each(func(fam: Script, event: StringName, v: StringName) -> void:
		var p1: Dictionary = _plan(fam, event, v, _ctx(5))
		var p2: Dictionary = _plan(fam, event, v, _ctx(5))
		var p3: Dictionary = _plan(fam, event, v, _ctx(6))
		var differs: bool = false
		var seeded: bool = false
		for k in SAMPLES:
			var t: float = float(p1["end"]) * (k + 0.5) / SAMPLES
			var a: String = str(_frame(fam, p1, t, _ctx(5)))
			assert_eq(a, str(_frame(fam, p2, t, _ctx(5))), "%s same seed at %.3f" % [p1["id"], t])
			if a != str(_frame(fam, p3, t, _ctx(6))):
				differs = true
			if fam != FxFamPressIn or FxFamPrims.debris_n(_frame(fam, p1, t, _ctx(5))) > 0:
				seeded = true
		# a press with nothing thrown (a Whisper chip) is a machine: the same every time
		if seeded:
			assert_true(differs, "%s another seed differs" % p1["id"]))


func test_drawn_marks_step_on_twos_and_hold_still() -> void:
	for event in FxFamPenDrawOn.EVENTS:
		for v in FxFamPenDrawOn.VARIANTS:
			var ctx: Dictionary = _ctx(4)
			var p: Dictionary = FxFamPenDrawOn.plan(event, ctx, v)
			var f: Dictionary = p["fx"][0]
			var fps: float = float(p["drawn_fps"])
			assert_gt(fps, 0.0, String(p["id"]))
			# two times inside one drawn frame show the same line
			var t0: float = float(f["t0"]) + 0.2 / fps
			assert_eq(str(FxFamPenDrawOn.frame(p, t0, ctx)), str(FxFamPenDrawOn.frame(p, t0 + 0.5 / fps, ctx)), "%s on twos" % p["id"])
			# drawn, it holds still (no boil): the end and long after are the same mark
			var end: Array = FxFamPenDrawOn.frame(p, float(p["end"]), ctx)
			assert_false(end.is_empty(), "%s holds a mark" % p["id"])
			assert_eq(str(end), str(FxFamPenDrawOn.frame(p, float(p["end"]) + 1.0, ctx)), "%s holds still" % p["id"])


func test_card_play_slaps_on_the_target_and_bits_land_inside_it() -> void:
	# designer 2026-11-28: the sticker is carried to the target wedge and slapped down ON it, then dissolves there
	for v in FxFamCodeBits.VARIANTS:
		var e: FxEventData = FxFamCodeBits.option(&"card_play", v)
		var slap: FxEffectData = null
		for d in e.effects:
			if d.kind == &"sticker_slap":
				slap = d
		assert_not_null(slap, "%s slaps the sticker" % e.id)
		if slap != null:
			assert_eq(slap.anchor, &"at", "%s slaps at the target" % e.id)
		var ctx: Dictionary = _ctx(8)
		var p: Dictionary = FxFamCodeBits.plan(&"card_play", ctx, v)
		var bits: Dictionary = {}
		for f in p["fx"]:
			if f["kind"] != &"sticker_slap":
				bits = f
		# the bits start after the sticker has landed (the contact) and their sources sit on it
		assert_true(float(bits["t0"]) >= float(p["a"]) - EPS, "%s bits after the slap" % e.id)
		for k in int(bits["count"]):
			var dst: Vector2 = FxFamCodeBits.dest(int(bits["seed"]), k, bits["data"], ctx)
			assert_true(Geometry2D.is_point_in_polygon(dst, PackedVector2Array(POLY)), "%s bit %d lands in the wedge" % [e.id, k])


func test_press_pose_rests_outside_the_plan() -> void:
	for event in FxFamPressIn.EVENTS:
		for v in FxFamPressIn.VARIANTS:
			var p: Dictionary = FxFamPressIn.plan(event, _ctx(1), v)
			for t in [0.0, float(p["total"]), float(p["total"]) + 0.3]:
				var ps: Dictionary = FxFamPressIn.pose(p, t, {})
				assert_eq(ps["offset"], Vector2.ZERO, "%s offset at %.2f" % [p["id"], t])
				assert_eq(ps["scale"], Vector2.ONE, "%s scale at %.2f" % [p["id"], t])
			var mid: Dictionary = FxFamPressIn.pose(p, float(p["a"]) + float(p["h"]) * 0.5, {})
			assert_true((mid["offset"] as Vector2) != Vector2.ZERO or (mid["scale"] as Vector2) != Vector2.ONE, "%s presses" % p["id"])


func test_headless_plays_nothing() -> void:
	var host := Control.new()
	add_child_autofree(host)
	assert_null(FxFamPenDrawOn.play(&"route", _ctx(1), host), "headless: the end state at once")
	assert_null(FxFamPressIn.play(&"send_it", _ctx(1), host), "headless: no press motion")


func test_skip_completes_and_puts_nodes_back() -> void:
	Motion.force_live = true
	var host := Control.new()
	add_child_autofree(host)
	var shaken := Control.new()
	shaken.position = Vector2(5, 7)
	host.add_child(shaken)
	var btn := Control.new()
	btn.position = Vector2(100, 200)
	btn.size = Vector2(80, 40)
	host.add_child(btn)
	var ctx: Dictionary = _ctx(1)
	ctx["shake"] = shaken
	ctx["press"] = btn
	var fp: FxPlayer = FxFamPressIn.play(&"send_it", ctx, host, &"A")
	assert_not_null(fp)
	fp.seek(float(fp.plan["a"]) + 0.01)
	assert_true(fp.motion_running())
	assert_ne(btn.scale, Vector2.ONE, "pressed mid-way")
	fp.complete_motion()
	assert_false(fp.motion_running())
	assert_eq(shaken.position, Vector2(5, 7), "shake home")
	assert_eq(btn.position, Vector2(100, 200), "press home")
	assert_eq(btn.scale, Vector2.ONE, "press scale home")


func _k(fam: Script, name: String) -> Variant:
	return fam.get_script_constant_map()[name]


# ---- FX3-B: the winners are the defaults, every event is configured, the listed fixes hold ----

const EVENTS_B := {
	"pen_draw_on": ["route", "threat_route", "ring", "outline", "x_mark", "strike", "chain_link", "reach_hatch", "legal_cells", "frame_select", "ink_over_pencil", "retaken"],
	"code_bits": ["card_play", "gain_ram", "take_us", "reward_bits", "room_bits", "credits_flight", "dissolve"],
	"number_pop": ["credits_count", "charge_tick", "hud_tag", "heat_rail", "raid_hit", "counter"],
	"press_in": ["send_it", "deploy", "verb", "chip", "continue", "menu_chip"],
}


func test_the_winner_is_the_default_and_every_event_is_there() -> void:
	for fam in families:
		var name: String = _k(fam, "FAMILY")
		assert_eq(_k(fam, "VARIANTS"), [&"A"], "%s keeps only the winner" % name)
		assert_eq(fam.call("data").get("variant"), &"A", "%s default" % name)
		var ev: Array = []
		for e in _k(fam, "EVENTS"):
			ev.append(String(e))
		assert_eq(ev, EVENTS_B[name], "%s events" % name)
		assert_eq((fam.call("data").get("events") as Array).size(), ev.size(), "%s: nothing but the winner's events in the config" % name)


func test_number_reads_by_130_ms_and_the_whole_is_short() -> void:
	for event in FxFamNumberPop.STAMP_EVENTS:
		var ctx: Dictionary = _ctx(2)
		var p: Dictionary = FxFamNumberPop.plan(event, ctx)
		assert_true(float(p["total"]) <= 0.3 + EPS, "%s whole <= 300 ms" % event)
		var t: float = FxFamNumberPop.NUMBER_READ_MS / 1000.0
		var main: Dictionary = {}
		for pr in FxFamNumberPop.frame(p, t, ctx):
			if pr["k"] == &"text" and pr["s"] == "9" and Color(pr["c"]).a >= 0.999:
				main = pr
		assert_false(main.is_empty(), "%s: the new number is whole by 130 ms" % event)
		if not main.is_empty():
			assert_true(absf(float(main["sc"]) - 1.0) <= 0.13, "%s: at its own size by 130 ms (%.2f)" % [event, main["sc"]])
		# the change is drawn big (its own size is more than half the number's)
		var mid: Array = FxFamNumberPop.frame(p, float(p["a"]) + 0.02, ctx)
		var delta_sc: float = 0.0
		for pr in mid:
			if pr["k"] == &"text" and pr["s"] == "-3":
				delta_sc = float(pr["sc"])
		assert_true(delta_sc >= 0.8, "%s: the change reads big" % event)
		# the old number lingers as a ghost after the contact
		var ghost: bool = false
		for pr in mid:
			if pr["k"] == &"text" and pr["s"] == "12" and Color(pr["c"]).a > 0.0 and Color(pr["c"]).a < 0.5:
				ghost = true
		assert_true(ghost, "%s: ghost of the old number" % event)


func test_card_play_sticker_holds_on_the_target_and_bits_run_in_the_overlap() -> void:
	var ctx: Dictionary = _ctx(8)
	var p: Dictionary = FxFamCodeBits.plan(&"card_play", ctx)
	var slap: Dictionary = {}
	var bits: Dictionary = {}
	for f in p["fx"]:
		if f["kind"] == &"sticker_slap":
			slap = f
		else:
			bits = f
	assert_almost_eq(float(slap["t0"]) + float(slap["dur"]), float(p["total"]), EPS, "the sticker holds through the whole play")
	assert_almost_eq(float(bits["t0"]), float(p["total"]), EPS, "the bits start as the play ends")
	assert_true(float(bits["t0"]) + float(bits["dur"]) <= float(p["end"]) + EPS, "the bits end inside the overlap")
	assert_almost_eq(float(p["end"]) - float(p["total"]), 0.135, 0.002, "the overlap is 135 ms")
	assert_lt(int(bits["count"]), 20, "fewer than 20 bits")
	# FX5 (#57 / #58): the bits are glyphs in the owner's colour on nothing, one small size: no boxes, no circles
	var seen: Dictionary = {}
	var shapes: int = 0
	var off_colour: int = 0
	for k in 12:
		var t: float = float(bits["t0"]) + float(bits["dur"]) * (k + 0.5) / 12.0
		for pr in FxFamCodeBits.frame(p, t, ctx):
			if pr["k"] == &"text" and pr["s"] in ["0", "1"]:
				seen[int(pr["px"])] = true
				var c: Color = pr["c"]
				if not Color(c, 1.0).is_equal_approx(Color(Palette.CELL_ACID, 1.0)):
					off_colour += 1
			if pr["k"] in [&"rect", &"circle"]:
				shapes += 1
	assert_eq(seen.size(), 1, "all glyphs one size")
	assert_eq(shapes, 0, "no boxes or circles")
	assert_eq(off_colour, 0, "glyphs in the owner's colour")
	var d: FxEffectData = bits["data"]
	assert_true(d.size_px <= 18.0, "small glyphs")


func test_fx5_send_it_peels_top_right_flies_to_the_core_and_presses_throw_nothing() -> void:
	var ctx: Dictionary = _ctx(3)
	ctx["at"] = Vector2(300, 300)
	ctx["size"] = Vector2(90, 40)
	ctx["core"] = Vector2(640, 280)
	var p: Dictionary = FxFamPressIn.plan(&"send_it", ctx)
	var wind: float = float(p["a"]) * (1.0 - float(p["strike"]))
	var peel: Array = FxFamPressIn.frame(p, wind * 0.99, ctx)
	assert_gt(peel.size(), 0, "the corner is peeled up before it lifts off")
	var corner := Vector2(345, 280)
	for pr in peel:
		for q in pr["pts"]:
			assert_true(Vector2(q).x >= 300.0 and Vector2(q).y <= 300.0, "FX5 #71: the peel is at the top-right corner")
	var contact: Dictionary = FxFamPressIn.pose(p, float(p["a"]) + float(p["h"]) * 0.5, ctx)
	assert_almost_eq(Vector2(contact["offset"]).distance_to(Vector2(340, -20)), 0.0, 0.5, "slapped on the core")
	assert_eq(FxFamPressIn.frame(p, float(p["a"]) + float(p["h"]) + float(p["i"]) * 0.5, ctx).size(), 0,
		"no outline, shadow, peel or ticks at the slap")
	for event in FxFamPressIn.EVENTS:
		var pc: Dictionary = FxFamPressIn.plan(event, _ctx(3))
		for k in SAMPLES + 1:
			assert_eq(FxFamPressIn.frame(pc, float(pc["end"]) * k / SAMPLES, _ctx(3)).size(), 0,
				"FX5 #73: %s: speed and a stop, nothing thrown" % event)


func test_pen_marks_have_grain_and_the_x_has_two_strokes() -> void:
	var ctx: Dictionary = _ctx(4)
	ctx["path"] = PackedVector2Array([Vector2(100, 100), Vector2(220, 130), Vector2(340, 100), Vector2(460, 150)])
	var p: Dictionary = FxFamPenDrawOn.plan(&"route", ctx)
	var held: Array = FxFamPenDrawOn.frame(p, float(p["end"]), ctx)
	var alphas: Dictionary = {}
	for pr in held:
		if pr["k"] == &"line":
			alphas[snappedf(Color(pr["c"]).a, 0.01)] = true
	assert_gt(alphas.size(), 2, "dry patches: the wax does not cover evenly")
	var segs: int = 0
	var full: PackedVector2Array = FxFamPenDrawOn.strokes(p["fx"][0], ctx)[0]
	for pr in held:
		if pr["k"] == &"line" and (pr["pts"] as PackedVector2Array).size() == 2 and float(pr["w"]) > 4.0:
			segs += 1
	assert_lt(segs, full.size() * 2, "broken coverage: some of the line is skipped")
	var x: Dictionary = FxFamPenDrawOn.plan(&"x_mark", ctx)
	assert_eq(FxFamPenDrawOn.strokes(x["fx"][0], ctx).size(), 2, "an X is two strokes")
	var ring: Dictionary = FxFamPenDrawOn.plan(&"ring", ctx)
	var ring_line: PackedVector2Array = FxFamPenDrawOn.strokes(ring["fx"][0], ctx)[0]
	var plain: PackedVector2Array = FxFamPenDrawOn.ring_line(ring["fx"][0], PackedVector2Array(POLY), ctx["at"], 0.0, 0.0, 2.4)
	assert_gt(ring_line.size(), plain.size(), "the ring overshoots its start while it draws on")
	var held_line: PackedVector2Array = FxFamPenDrawOn.strokes(ring["fx"][0], ctx, true)[0]
	assert_lt(held_line.size(), ring_line.size(), "FX4: the overshoot tail is hidden once the mark holds (VERDICTS)")
	var th: Dictionary = FxFamPenDrawOn.plan(&"threat_route", ctx)
	assert_gt(FxFamPenDrawOn.strokes(th["fx"][0], ctx).size(), 1, "the threat route is dashed")


func test_fx5_ring_is_an_oval_and_wheel_routes_run_radially() -> void:
	var hub := Vector2(640, 280)
	var wedge := PackedVector2Array()
	for a in [-105.0, -75.0]:
		wedge.append(hub + Vector2.from_angle(deg_to_rad(a)) * 80.0)
	for a in [-75.0, -105.0]:
		wedge.append(hub + Vector2.from_angle(deg_to_rad(a)) * 222.0)
	var ctx: Dictionary = {"seed": 3, "poly": wedge, "center": hub, "at": hub + Vector2(0, -151)}
	for ev in [&"ring", &"retaken"]:
		var p: Dictionary = FxFamPenDrawOn.plan(ev, ctx)
		var line: PackedVector2Array = FxFamPenDrawOn.strokes(p["fx"][0], ctx, true)[0]
		var inside: int = 0
		for k in 20:
			var q: Vector2 = FxDrawKit.point_in(wedge, FxKit.h(9, k), FxKit.h(9, k, 1), FxKit.h(9, k, 2))
			if Geometry2D.is_point_in_polygon(q, line):
				inside += 1
		assert_gt(inside, 14, "FX5 #48: %s holds most of the wedge" % ev)
	assert_true(FxFamPenDrawOn.option(&"retaken").effects[0].color.is_equal_approx(Palette.GAIN), "FX5 #9: green pen")
	var rctx: Dictionary = {"seed": 2, "center": hub, "at": hub + Vector2(0, -222), "r_in": 80.0}
	var route: PackedVector2Array = FxFamPenDrawOn.route_line({"seed": 2}, rctx)
	for q in route:
		assert_almost_eq(q.x, hub.x, 0.01, "FX5 #46: the route runs along the spoke")
	assert_almost_eq(route[0].distance_to(hub), 80.0, 0.01)
