extends GutTest
## FX3-C holo_glitch: the final option (A, the scan wipe, with B's blocks) is the default with its fixes (the sweep,
## blocks and shreds done by clean_t, the clean end state held after it), every game event configured in its budget
## at every speed and held to its tier, stepped (holo), seeded, skippable, nothing headless.

const EPS := 0.0001
const WEDGE := [Vector2(380, 260), Vector2(440, 250), Vector2(450, 330), Vector2(370, 330)]


func after_each() -> void:
	Motion.force_live = false
	Motion.set_speed(1.0)
	HoloGlitch.use_config(null)


func _ctx(seed: int) -> Dictionary:
	return {"seed": seed, "at": Vector2(410, 295), "from": Vector2(640, 280), "poly": PackedVector2Array(WEDGE),
		"poly_color": Color(1, 0.55, 0.1), "was_color": Color(0.8, 1, 0)}


func test_default_is_the_winner_with_every_event() -> void:
	var cfg: FxFamilyData = HoloGlitch.config()
	assert_eq(cfg.variant, &"A")
	assert_eq(cfg.event_names(), HoloGlitch.EVENTS)
	for ev in HoloGlitch.EVENTS:
		var e: FxEventData = cfg.event_for(ev)
		assert_not_null(e, String(ev))
		assert_eq(e.effects.size(), 2 if ev == &"take_corp" else 1, String(ev))  # FX5-2: take_corp carries holo_bits
		assert_eq(e.effects[0].kind, &"holo_scan", String(ev))


func test_every_event_in_budget_and_tier() -> void:
	for speed in [1.0, 2.0, 4.0]:
		Motion.set_speed(speed)
		for ev in HoloGlitch.EVENTS:
			var e: FxEventData = HoloGlitch.config().event_for(ev)
			var p: Dictionary = HoloGlitch.plan(ev, _ctx(3))
			assert_false(p.is_empty(), String(ev))
			assert_true(float(p["end"]) <= Motion.seconds(e.budget_motion) + EPS, "%s at x%.1f" % [ev, speed])
	Motion.set_speed(1.0)
	for ev in HoloGlitch.EVENTS:
		var tier: FxTierData = FxKit.config().tier(HoloGlitch.config().event_for(ev).tier)
		var p: Dictionary = HoloGlitch.plan(ev, _ctx(3))
		assert_true(float(p["total"]) * 1000.0 <= tier.length_cap_ms() + EPS, "%s length" % ev)
		assert_true(float(p["h"]) * 1000.0 <= tier.hitstop_cap_ms() + EPS, "%s hit-stop" % ev)
		assert_true(float(p["shake"]) <= tier.shake_cap_px() + EPS, "%s shake" % ev)
		for f in p["fx"]:
			assert_true(int(f["count"]) <= tier.debris_max, "%s debris" % ev)


func test_holo_moves_in_steps() -> void:
	var p: Dictionary = HoloGlitch.plan(&"take_corp", _ctx(3))
	var sf: float = float(p["drawn_fps"]) * HoloGlitch.STEP_MUL
	assert_gt(sf, 0.0)
	assert_eq(HoloGlitch.step_t(p, 0.5 / sf), 0.0, "inside a step it holds")
	assert_almost_eq(HoloGlitch.step_t(p, 1.2 / sf), 1.0 / sf, EPS)


func test_clean_end_state_held_last_100_ms_of_the_take() -> void:
	var p: Dictionary = HoloGlitch.plan(&"take_corp", _ctx(3))
	var d: FxEffectData = HoloGlitch.config().event_for(&"take_corp").effects[0]
	var ct: float = HoloGlitch.clean_t(d, p)
	assert_almost_eq(float(p["total"]) - ct, 0.1, 0.005, "the last 100 ms are clean")
	assert_eq(HoloGlitch.scan_front(d, p, 0.0), 0.0)
	assert_eq(HoloGlitch.scan_front(d, p, ct), 1.0, "the scan has swept the whole piece by clean_t")
	for born in [0.0, ct * 0.5, ct * 0.9]:
		assert_true(HoloGlitch.shred_life(d, p, born, ct) >= 1.0, "shreds gone by clean_t")
	for ev in HoloGlitch.EVENTS:
		var pe: Dictionary = HoloGlitch.plan(ev, _ctx(3))
		var de: FxEffectData = HoloGlitch.config().event_for(ev).effects[0]
		assert_true(HoloGlitch.clean_t(de, pe) < float(pe["total"]), "%s holds a clean end" % ev)


func test_seeded_and_corp_coloured() -> void:
	for ev in HoloGlitch.EVENTS:
		assert_eq(HoloGlitch.plan(ev, _ctx(5)), HoloGlitch.plan(ev, _ctx(5)), String(ev))
	var d: FxEffectData = HoloGlitch.config().event_for(&"take_corp").effects[0]
	var g: Color = HoloGlitch.glow(d, _ctx(3))
	assert_true(g.r > g.g and g.r > g.b, "the corp's colour, not our acid")


func test_headless_plays_nothing() -> void:
	var host := Control.new()
	add_child_autofree(host)
	for ev in HoloGlitch.EVENTS:
		assert_null(HoloGlitch.play(ev, _ctx(1), host))
	assert_eq(host.get_child_count(), 0)


func test_skip_and_draw_every_event() -> void:
	Motion.force_live = true
	var host := Control.new()
	host.size = Vector2(800, 600)
	add_child_autofree(host)
	for ev in HoloGlitch.EVENTS:
		for reveal in [false, true]:
			var ctx: Dictionary = _ctx(8)
			ctx["reveal"] = reveal
			var fp: FxPlayer = HoloGlitch.play(ev, ctx, host)
			assert_not_null(fp, String(ev))
			fp.set_process(false)
			for n in 8:
				fp.seek(fp.total() * n / 8.0)
				await get_tree().process_frame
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
	var fp: FxPlayer = HoloGlitch.play(&"take_corp", ctx, host)
	assert_not_null(fp)
	fp.seek(float(fp.plan["a"]) + 0.01)
	assert_true(fp.motion_running())
	watch_signals(fp)
	MotionSkip.complete_all(host)
	assert_false(fp.motion_running(), "one skip ends it")
	assert_signal_emitted(fp, "finished")
	assert_eq(shaken.position, Vector2(10, 20), "the shaken node is home")
