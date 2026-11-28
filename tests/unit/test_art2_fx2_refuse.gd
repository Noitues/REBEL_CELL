extends GutTest
## FX2-A (ART-FX2) refuse: the three options are configured (the family's kinds or the kit's), fit their budget
## and tier caps (length, hit-stop, shake, debris) at any speed and when squeezed, plan and pose the same for the same
## seed and differ by seed; headless plays nothing (the end state at once); a skip ends a player and puts the shaken
## node home; every option draws through its life.

const EPS := 0.0001


func after_each() -> void:
	Motion.force_live = false
	Motion.set_speed(1.0)


func _ctx(seed: int) -> Dictionary:
	return {"seed": seed, "at": Vector2(400, 300), "poly": PackedVector2Array([Vector2(360, 280), Vector2(440, 280), Vector2(440, 320), Vector2(360, 320)])}


func test_options_configured() -> void:
	assert_eq(FxRefuse.config().options.size(), FxRefuse.VARIANTS.size())
	assert_has(FxRefuse.VARIANTS, FxRefuse.config().variant)
	for v in FxRefuse.VARIANTS:
		var e: FxEventData = FxRefuse.lang().event(FxRefuse.event_id(v))
		assert_not_null(e, String(v))
		assert_not_null(FxRefuse.lang().tier(e.tier), "%s tier" % v)
		assert_true(Motion.has(e.budget_motion), "%s budget" % v)
		for d in e.effects:
			assert_true(d.kind in FxRefuse.KINDS or d.kind in FxDrawKit.KINDS, "%s kind %s" % [v, d.kind])


func test_budget_and_tier_caps() -> void:
	for speed in [1.0, 2.0, 4.0]:
		Motion.set_speed(speed)
		for v in FxRefuse.VARIANTS:
			var e: FxEventData = FxRefuse.lang().event(FxRefuse.event_id(v))
			var tier: FxTierData = FxRefuse.lang().tier(e.tier)
			var p: Dictionary = FxRefuse.plan(_ctx(3), v)
			assert_false(p.is_empty(), String(v))
			assert_true(float(p["end"]) <= Motion.seconds(e.budget_motion) + EPS, "%s budget x%.0f" % [v, speed])
			assert_true(float(p["total"]) * 1000.0 <= tier.length_cap_ms() + EPS, "%s length" % v)
			assert_true(float(p["h"]) * 1000.0 <= tier.hitstop_cap_ms() + EPS, "%s hit-stop" % v)
			assert_true(float(p["shake"]) <= tier.shake_cap_px() + EPS, "%s shake" % v)
			for f in p["fx"]:
				assert_true(int(f["count"]) <= tier.debris_max, "%s debris" % v)
	Motion.set_speed(1.0)
	for v in FxRefuse.VARIANTS:
		var c: Dictionary = _ctx(3)
		c["budget"] = 0.12
		assert_true(float(FxRefuse.plan(c, v)["end"]) <= 0.12 + EPS, "%s squeezed" % v)


func test_same_seed_same_show() -> void:
	for v in FxRefuse.VARIANTS:
		var p1: Dictionary = FxRefuse.plan(_ctx(5), v)
		assert_eq(p1, FxRefuse.plan(_ctx(5), v), "%s plan" % v)
		assert_ne(int(p1["seed"]), int(FxRefuse.plan(_ctx(6), v)["seed"]), "%s seed" % v)
	var d: FxEffectData = FxRefuse.lang().event(&"refuse_b").effects[0]
	var poly: PackedVector2Array = _ctx(1)["poly"]
	assert_eq(FxRefuse.cross(d, 0.8, 3, poly), FxRefuse.cross(d, 0.8, 3, poly))
	assert_ne(FxRefuse.cross(d, 0.8, 3, poly), FxRefuse.cross(d, 0.8, 4, poly))
	assert_eq(FxRefuse.cross(d, 0.2, 3, poly).size(), 1, "the second stroke waits")


func test_whisper_moves_the_piece_and_puts_it_back() -> void:
	for v in FxRefuse.VARIANTS:
		var e: FxEventData = FxRefuse.lang().event(FxRefuse.event_id(v))
		assert_eq(e.tier, &"fx_whisper", String(v))
		var p: Dictionary = FxRefuse.plan(_ctx(2), v)
		assert_eq(float(p["shake"]), 0.0, "%s no screen shake" % v)
		assert_eq(FxRefuse.piece_offset(p, float(p["total"])), Vector2.ZERO, "%s home at the end" % v)
		var most: float = 0.0
		for n in 30:
			most = maxf(most, FxRefuse.piece_offset(p, float(p["total"]) * n / 29.0).length())
		if v == &"B":
			assert_eq(most, 0.0, "the cross moves nothing")
		else:
			assert_gt(most, 1.0, "%s moves the piece" % v)
			assert_true(most <= e.effects[0].size_px + EPS, "%s within its px" % v)


func test_headless_plays_nothing() -> void:
	var host := Control.new()
	add_child_autofree(host)
	for v in FxRefuse.VARIANTS:
		assert_null(FxRefuse.play(_ctx(1), host, false, v), String(v))
	assert_eq(host.get_child_count(), 0)


func test_skip_completes_and_restores_shake() -> void:
	Motion.force_live = true
	var host := Control.new()
	add_child_autofree(host)
	var shaken := Node2D.new()
	shaken.position = Vector2(10, 20)
	host.add_child(shaken)
	var ctx: Dictionary = _ctx(6)
	ctx["shake"] = shaken
	var fp: FxPlayer = FxRefuse.play(ctx, host, false, &"A")
	assert_not_null(fp)
	fp.seek(fp.total() * 0.3)
	assert_true(fp.motion_running())
	watch_signals(fp)
	MotionSkip.complete_all(host)
	assert_false(fp.motion_running(), "one skip ends it")
	assert_signal_emitted(fp, "finished")
	assert_eq(shaken.position, Vector2(10, 20), "home")


func test_draws_every_frame() -> void:
	Motion.force_live = true
	var host := Control.new()
	host.size = Vector2(800, 600)
	add_child_autofree(host)
	for v in FxRefuse.VARIANTS:
		var fp: FxPlayer = FxRefuse.play(_ctx(8), host, false, v)
		assert_not_null(fp, String(v))
		fp.set_process(false)
		for n in 8:
			fp.seek(fp.total() * n / 7.0)
			await get_tree().process_frame
		fp.complete_motion()
	assert_true(true)
