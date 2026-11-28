extends GutTest
## FX2-A (ART-FX2) peel_away: the three options are configured (the family's kinds or the kit's), fit their budget
## and tier caps (length, hit-stop, shake, debris) at any speed and when squeezed, plan and pose the same for the same
## seed and differ by seed; headless plays nothing (the end state at once); a skip ends a player and puts the shaken
## node home; every option draws through its life.

const EPS := 0.0001


func after_each() -> void:
	Motion.force_live = false
	Motion.set_speed(1.0)


func _ctx(seed: int) -> Dictionary:
	return {"seed": seed, "at": Vector2(400, 300), "size": Vector2(66, 30), "label": "GUARD", "to": Vector2(640, 200), "poly_color": Palette.CELL_ACID}


func test_options_configured() -> void:
	assert_eq(FxPeelAway.config().options.size(), FxPeelAway.VARIANTS.size())
	assert_has(FxPeelAway.VARIANTS, FxPeelAway.config().variant)
	for v in FxPeelAway.VARIANTS:
		var e: FxEventData = FxPeelAway.lang().event(FxPeelAway.event_id(v))
		assert_not_null(e, String(v))
		assert_not_null(FxPeelAway.lang().tier(e.tier), "%s tier" % v)
		assert_true(Motion.has(e.budget_motion), "%s budget" % v)
		for d in e.effects:
			assert_true(d.kind in FxPeelAway.KINDS or d.kind in FxDrawKit.KINDS, "%s kind %s" % [v, d.kind])


func test_budget_and_tier_caps() -> void:
	for speed in [1.0, 2.0, 4.0]:
		Motion.set_speed(speed)
		for v in FxPeelAway.VARIANTS:
			var e: FxEventData = FxPeelAway.lang().event(FxPeelAway.event_id(v))
			var tier: FxTierData = FxPeelAway.lang().tier(e.tier)
			var p: Dictionary = FxPeelAway.plan(_ctx(3), v)
			assert_false(p.is_empty(), String(v))
			assert_true(float(p["end"]) <= Motion.seconds(e.budget_motion) + EPS, "%s budget x%.0f" % [v, speed])
			assert_true(float(p["total"]) * 1000.0 <= tier.length_cap_ms() + EPS, "%s length" % v)
			assert_true(float(p["h"]) * 1000.0 <= tier.hitstop_cap_ms() + EPS, "%s hit-stop" % v)
			assert_true(float(p["shake"]) <= tier.shake_cap_px() + EPS, "%s shake" % v)
			for f in p["fx"]:
				assert_true(int(f["count"]) <= tier.debris_max, "%s debris" % v)
	Motion.set_speed(1.0)
	for v in FxPeelAway.VARIANTS:
		var c: Dictionary = _ctx(3)
		c["budget"] = 0.12
		assert_true(float(FxPeelAway.plan(c, v)["end"]) <= 0.12 + EPS, "%s squeezed" % v)


func test_same_seed_same_show() -> void:
	for v in FxPeelAway.VARIANTS:
		var p1: Dictionary = FxPeelAway.plan(_ctx(5), v)
		assert_eq(p1, FxPeelAway.plan(_ctx(5), v), "%s plan" % v)
		assert_ne(int(p1["seed"]), int(FxPeelAway.plan(_ctx(6), v)["seed"]), "%s seed" % v)
	var a: Dictionary = FxPeelAway.plan(_ctx(5), &"A")
	var d: FxEffectData = a["fx"][0]["data"]
	for n in 6:
		var t: float = float(a["total"]) * n / 5.0
		assert_eq(FxPeelAway.flick_pose(d, a, t, _ctx(5)), FxPeelAway.flick_pose(d, a, t, _ctx(5)), "pose %d" % n)
	var b: FxEffectData = FxPeelAway.lang().event(&"peel_away_b").effects[1]
	assert_eq(FxPeelAway.fibres(b, 0.5, 3, 8, _ctx(3)), FxPeelAway.fibres(b, 0.5, 3, 8, _ctx(3)))
	assert_ne(FxPeelAway.fibres(b, 0.5, 3, 8, _ctx(3)), FxPeelAway.fibres(b, 0.5, 4, 8, _ctx(4)))


func test_flick_leaves_for_its_destination() -> void:
	var p: Dictionary = FxPeelAway.plan(_ctx(2), &"A")
	var d: FxEffectData = p["fx"][0]["data"]
	var end: Dictionary = FxPeelAway.flick_pose(d, p, float(p["total"]), _ctx(2))
	assert_almost_eq(Vector2(end["pos"]).distance_to(Vector2(640, 200)), 0.0, 0.5, "at the destination")
	assert_almost_eq(float(end["alpha"]), 0.0, EPS, "gone")
	var none: Dictionary = _ctx(2)
	none.erase("to")
	assert_almost_eq(FxPeelAway.dest(d, none, 3).distance_to(Vector2(400, 300)), d.spread_px, 0.01, "spread_px away")


func test_headless_plays_nothing() -> void:
	var host := Control.new()
	add_child_autofree(host)
	for v in FxPeelAway.VARIANTS:
		assert_null(FxPeelAway.play(_ctx(1), host, false, v), String(v))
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
	var fp: FxPlayer = FxPeelAway.play(ctx, host, false, &"A")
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
	for v in FxPeelAway.VARIANTS:
		var fp: FxPlayer = FxPeelAway.play(_ctx(8), host, false, v)
		assert_not_null(fp, String(v))
		fp.set_process(false)
		for n in 8:
			fp.seek(fp.total() * n / 7.0)
			await get_tree().process_frame
		fp.complete_motion()
	assert_true(true)
