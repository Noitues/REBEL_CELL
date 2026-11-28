extends GutTest
## FX2-C wheel_ratchet: three options (A ratchet click, B freewheel and catch, C wind-up and fling), each a turn curve
## that starts at 0 and ends exactly on the slot, in the spin budget at every speed, held to the Beat tier, seeded,
## skippable, nothing headless.

const EPS := 0.0001


func after_each() -> void:
	Motion.force_live = false
	Motion.set_speed(1.0)
	WheelRatchet.use_config(null)


func _ctx(seed: int, amt: int = 3) -> Dictionary:
	return {"seed": seed, "center": Vector2(640, 280), "r_out": 222.0, "amt": amt}


func test_three_options_configured() -> void:
	var cfg: FxFamilyOptions = WheelRatchet.config()
	assert_eq(cfg.events.size(), WheelRatchet.VARIANTS.size())
	for v in WheelRatchet.VARIANTS:
		var e: FxEventData = cfg.event_for(v)
		assert_not_null(e, String(v))
		assert_eq(e.budget_motion, &"psa1_spin")
		assert_eq(e.tier, &"fx_beat")
		for d in e.effects:
			assert_true(d.kind in FxDrawKit.KINDS or d.kind in WheelRatchet.KINDS, "%s kind %s" % [v, d.kind])


func test_budget_and_tier_held() -> void:
	for speed in [1.0, 2.0, 4.0]:
		Motion.set_speed(speed)
		for v in WheelRatchet.VARIANTS:
			var p: Dictionary = WheelRatchet.plan(_ctx(3), v)
			assert_true(float(p["end"]) <= Motion.seconds(&"psa1_spin") + EPS, "%s at x%.1f" % [v, speed])
	Motion.set_speed(1.0)
	for v in WheelRatchet.VARIANTS:
		var tier: FxTierData = FxKit.config().tier(&"fx_beat")
		var p: Dictionary = WheelRatchet.plan(_ctx(3), v)
		assert_true(float(p["shake"]) <= tier.shake_cap_px() + EPS, "%s shake" % v)
		assert_eq(float(p["h"]), 0.0, "%s a Beat has no hit-stop" % v)


func test_curve_starts_at_rest_and_lands_on_the_slot() -> void:
	for v in WheelRatchet.VARIANTS:
		for amt in [1, 3, -2]:
			var p: Dictionary = WheelRatchet.plan(_ctx(3, amt), v)
			assert_almost_eq(WheelRatchet.spin_off(p, 0.0, amt), 0.0, 0.01, "%s %d starts still" % [v, amt])
			assert_eq(WheelRatchet.spin_off(p, float(p["total"]), amt), float(amt), "%s %d lands" % [v, amt])
			assert_almost_eq(WheelRatchet.spin_off(p, float(p["total"]) - 0.001, amt), float(amt), 0.06, "%s %d no jump at the end" % [v, amt])
			assert_eq(WheelRatchet.ticks(p, amt).size(), absi(amt), "%s %d one tick per slot" % [v, amt])


func test_options_differ_in_shape() -> void:
	var amt := 3
	var pa: Dictionary = WheelRatchet.plan(_ctx(3), &"A")
	var pb: Dictionary = WheelRatchet.plan(_ctx(3), &"B")
	var pc: Dictionary = WheelRatchet.plan(_ctx(3), &"C")
	var max_b := 0.0
	var min_c := 0.0
	for n in 100:
		max_b = maxf(max_b, WheelRatchet.spin_off(pb, float(pb["total"]) * n / 100.0, amt))
		min_c = minf(min_c, WheelRatchet.spin_off(pc, float(pc["total"]) * n / 100.0, amt))
		assert_true(WheelRatchet.spin_off(pc, float(pc["total"]) * n / 100.0, amt) <= amt + EPS, "C never overshoots")
	assert_gt(max_b, float(amt) + 0.1, "B coasts past and is caught")
	assert_lt(min_c, -0.1, "C winds back first")
	# A steps: within a slot's window it stops before the next tooth
	var win: float = (float(pa["a"]) + float(pa["i"])) / 3.0
	assert_almost_eq(WheelRatchet.spin_off(pa, win * 0.95, amt), 1.0, 0.01, "A rests on the first tooth")


func test_headless_plays_nothing() -> void:
	var host := Control.new()
	add_child_autofree(host)
	for v in WheelRatchet.VARIANTS:
		assert_null(WheelRatchet.play(_ctx(1), host, false, v))
	assert_eq(host.get_child_count(), 0)


func test_skip_and_draw_turns_the_wheel() -> void:
	Motion.force_live = true
	var host := Control.new()
	host.size = Vector2(1280, 720)
	add_child_autofree(host)
	for v in WheelRatchet.VARIANTS:
		var seen: Array[float] = []
		var ctx: Dictionary = _ctx(8)
		ctx["turn"] = func(off: float) -> void: seen.append(off)
		var fp: FxPlayer = WheelRatchet.play(ctx, host, false, v)
		assert_not_null(fp, String(v))
		fp.set_process(false)
		for n in 6:
			fp.seek(fp.total() * n / 6.0)
			await get_tree().process_frame
			await get_tree().process_frame
		assert_gt(seen.size(), 0, "%s turns the wheel" % v)
		fp.complete_motion()


func test_one_skip_ends_it() -> void:
	Motion.force_live = true
	var host := Control.new()
	add_child_autofree(host)
	var shaken := Node2D.new()
	shaken.position = Vector2(10, 20)
	host.add_child(shaken)
	var ctx: Dictionary = _ctx(6)
	ctx["shake"] = shaken
	var fp: FxPlayer = WheelRatchet.play(ctx, host, false, &"B")
	assert_not_null(fp)
	fp.seek(float(fp.plan["a"]) + 0.01)
	assert_true(fp.motion_running())
	watch_signals(fp)
	MotionSkip.complete_all(host)
	assert_false(fp.motion_running(), "one skip ends it")
	assert_signal_emitted(fp, "finished")
	assert_eq(shaken.position, Vector2(10, 20), "the shaken node is home")
