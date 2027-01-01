extends GutTest
## FX3-C wheel_ratchet: the final option (A, the per-slot hop) is the default with its fixes (a hard-edged tick per
## slot, the last slot exactly on the pawl by 300 ms with no overshoot, C's thunk on the landing only), every game
## event configured in its budget at every speed and held to its tier, seeded, skippable, nothing headless.

const EPS := 0.0001


func after_each() -> void:
	Motion.force_live = false
	Motion.set_speed(1.0)
	WheelRatchet.use_config(null)


func _ctx(seed: int, amt: int = 3) -> Dictionary:
	return {"seed": seed, "center": Vector2(640, 280), "r_out": 222.0, "amt": amt}


func test_default_is_the_winner_with_every_event() -> void:
	var cfg: FxFamilyData = WheelRatchet.config()
	assert_eq(cfg.variant, &"A")
	assert_eq(cfg.event_names(), WheelRatchet.EVENTS)
	for ev in WheelRatchet.EVENTS:
		var e: FxEventData = cfg.event_for(ev)
		assert_not_null(e, String(ev))
		assert_eq(e.effects[0].kind, &"double_fire" if ev == &"double_activation" else &"ratchet_click", String(ev))
		var thunks: int = 0
		for d in e.effects:
			assert_true(d.kind in FxDrawKit.KINDS or d.kind in WheelRatchet.KINDS, "%s kind %s" % [ev, d.kind])
			if d.kind == &"ink_stamp":
				thunks += 1
				assert_eq(d.phase, FxEffectData.Phase.SETTLE, "%s: the thunk is on the landing" % ev)
		assert_eq(thunks, 0, "%s: the thunk is the ratchet's own, on the landing" % ev)
	for ev in [&"spin", &"spin2", &"nudge"]:
		assert_gt(cfg.event_for(ev).effects[0].spread_px, 0.0, "%s thunks on the landing" % ev)


func test_every_event_in_budget_and_tier() -> void:
	for speed in [1.0, 2.0, 4.0]:
		Motion.set_speed(speed)
		for ev in WheelRatchet.EVENTS:
			var e: FxEventData = WheelRatchet.config().event_for(ev)
			var p: Dictionary = WheelRatchet.plan(ev, _ctx(3))
			assert_false(p.is_empty(), String(ev))
			assert_true(float(p["end"]) <= Motion.seconds(e.budget_motion) + EPS, "%s at x%.1f" % [ev, speed])
	Motion.set_speed(1.0)
	for ev in WheelRatchet.EVENTS:
		var tier: FxTierData = FxKit.config().tier(WheelRatchet.config().event_for(ev).tier)
		var p: Dictionary = WheelRatchet.plan(ev, _ctx(3))
		assert_true(float(p["total"]) * 1000.0 <= tier.length_cap_ms() + EPS, "%s length" % ev)
		assert_true(float(p["h"]) * 1000.0 <= tier.hitstop_cap_ms() + EPS, "%s hit-stop" % ev)
		assert_true(float(p["shake"]) <= tier.shake_cap_px() + EPS, "%s shake" % ev)


func test_lands_exactly_on_the_pawl_by_300_ms_without_overshoot() -> void:
	for ev in [&"spin", &"spin2", &"nudge"]:
		for amt in [1, 3, -2]:
			var p: Dictionary = WheelRatchet.plan(ev, _ctx(3, amt))
			var land: float = WheelRatchet.land_t(p)
			assert_true(land <= 0.3 + EPS, "%s lands by 300 ms (%.3f)" % [ev, land])
			assert_eq(WheelRatchet.spin_off(p, 0.0, amt), 0.0, "%s starts on its slot" % ev)
			var prev: float = 0.0
			for s in 61:
				var t: float = float(p["total"]) * s / 60.0
				var off: float = WheelRatchet.spin_off(p, t, amt)
				assert_true(absf(off) <= absf(amt) + EPS, "%s never past the slot" % ev)
				assert_true(absf(off) + EPS >= absf(prev), "%s never winds back" % ev)
				prev = off
				if t >= land:
					assert_eq(off, float(amt), "%s on the slot from the landing" % ev)


func test_a_tick_per_slot_and_pulses() -> void:
	var p: Dictionary = WheelRatchet.plan(&"spin", _ctx(3, 4))
	assert_eq(WheelRatchet.ticks(p, 4.0).size(), 4, "one tick per slot")
	var q: Dictionary = WheelRatchet.plan(&"double_activation", _ctx(3, 0))
	assert_eq(WheelRatchet.ticks(q, 0.0, 2).size(), 2, "a double activation ticks twice")
	assert_eq(WheelRatchet.spin_off(q, 0.05, 0.0), 0.0, "and turns nothing")
	for ev in WheelRatchet.EVENTS:
		assert_eq(WheelRatchet.plan(ev, _ctx(5)), WheelRatchet.plan(ev, _ctx(5)), String(ev))


func test_headless_plays_nothing() -> void:
	var host := Control.new()
	add_child_autofree(host)
	for ev in WheelRatchet.EVENTS:
		assert_null(WheelRatchet.play(ev, _ctx(1), host))
	assert_eq(host.get_child_count(), 0)


func test_skip_draw_and_turn_every_event() -> void:
	Motion.force_live = true
	var host := Control.new()
	host.size = Vector2(800, 600)
	add_child_autofree(host)
	var seen: Array[float] = []
	for ev in WheelRatchet.EVENTS:
		var ctx: Dictionary = _ctx(8, 0 if ev == &"double_activation" else 2)
		ctx["pulses"] = 2
		ctx["turn"] = func(off: float) -> void: seen.append(off)
		var fp: FxPlayer = WheelRatchet.play(ev, ctx, host)
		assert_not_null(fp, String(ev))
		fp.set_process(false)
		for n in 8:
			fp.seek(fp.total() * n / 8.0)
			await get_tree().process_frame
		fp.complete_motion()
	assert_false(seen.is_empty(), "the wheel was turned to the curve")


func test_one_skip_ends_it() -> void:
	Motion.force_live = true
	var host := Control.new()
	add_child_autofree(host)
	var shaken := Node2D.new()
	shaken.position = Vector2(10, 20)
	host.add_child(shaken)
	var ctx: Dictionary = _ctx(6)
	ctx["shake"] = shaken
	var fp: FxPlayer = WheelRatchet.play(&"spin", ctx, host)
	assert_not_null(fp)
	fp.seek(0.05)
	assert_true(fp.motion_running())
	watch_signals(fp)
	MotionSkip.complete_all(host)
	assert_false(fp.motion_running(), "one skip ends it")
	assert_signal_emitted(fp, "finished")
	assert_eq(shaken.position, Vector2(10, 20), "the shaken node is home")


func test_fx5_double_activation_fires_twice_with_x2_on_the_second() -> void:
	var e: FxEventData = WheelRatchet.config().event_for(&"double_activation")
	assert_eq(e.effects[0].kind, &"double_fire", "FX5 #98: the wedge fires, not the pawl")
	assert_eq(WheelRatchet.pulses_at(0.05).size(), 1)
	assert_eq(int(WheelRatchet.pulses_at(0.05)[0][0]), 0, "the first pulse at the start")
	assert_eq(int(WheelRatchet.pulses_at(WheelRatchet.FIRE_2 + 0.01).back()[0]), 1, "the second pulse")
	assert_true(WheelRatchet.FIRE_2 >= WheelRatchet.FIRE_LIFE, "two visibly separate pulses")
