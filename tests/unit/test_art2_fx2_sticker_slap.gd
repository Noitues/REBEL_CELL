extends GutTest
## FX2-A (ART-FX2) sticker_slap: the three options are configured (the family's kinds or the kit's), fit their budget
## and tier caps (length, hit-stop, shake, debris) at any speed and when squeezed, plan and pose the same for the same
## seed and differ by seed; headless plays nothing (the end state at once); a skip ends a player and puts the shaken
## node home; every option draws through its life.

const EPS := 0.0001


func after_each() -> void:
	Motion.force_live = false
	Motion.set_speed(1.0)


func _ctx(seed: int) -> Dictionary:
	return {"seed": seed, "at": Vector2(400, 300), "size": Vector2(66, 30), "label": "BLOCK", "poly_color": Palette.CELL_ACID}


func test_options_configured() -> void:
	assert_eq(FxStickerSlap.config().options.size(), FxStickerSlap.VARIANTS.size())
	assert_has(FxStickerSlap.VARIANTS, FxStickerSlap.config().variant)
	for v in FxStickerSlap.VARIANTS:
		var e: FxEventData = FxStickerSlap.lang().event(FxStickerSlap.event_id(v))
		assert_not_null(e, String(v))
		assert_not_null(FxStickerSlap.lang().tier(e.tier), "%s tier" % v)
		assert_true(Motion.has(e.budget_motion), "%s budget" % v)
		for d in e.effects:
			assert_true(d.kind in FxStickerSlap.KINDS or d.kind in FxDrawKit.KINDS, "%s kind %s" % [v, d.kind])


func test_budget_and_tier_caps() -> void:
	for speed in [1.0, 2.0, 4.0]:
		Motion.set_speed(speed)
		for v in FxStickerSlap.VARIANTS:
			var e: FxEventData = FxStickerSlap.lang().event(FxStickerSlap.event_id(v))
			var tier: FxTierData = FxStickerSlap.lang().tier(e.tier)
			var p: Dictionary = FxStickerSlap.plan(_ctx(3), v)
			assert_false(p.is_empty(), String(v))
			assert_true(float(p["end"]) <= Motion.seconds(e.budget_motion) + EPS, "%s budget x%.0f" % [v, speed])
			assert_true(float(p["total"]) * 1000.0 <= tier.length_cap_ms() + EPS, "%s length" % v)
			assert_true(float(p["h"]) * 1000.0 <= tier.hitstop_cap_ms() + EPS, "%s hit-stop" % v)
			assert_true(float(p["shake"]) <= tier.shake_cap_px() + EPS, "%s shake" % v)
			for f in p["fx"]:
				assert_true(int(f["count"]) <= tier.debris_max, "%s debris" % v)
	Motion.set_speed(1.0)
	for v in FxStickerSlap.VARIANTS:
		var c: Dictionary = _ctx(3)
		c["budget"] = 0.12
		assert_true(float(FxStickerSlap.plan(c, v)["end"]) <= 0.12 + EPS, "%s squeezed" % v)


func test_same_seed_same_show() -> void:
	for v in FxStickerSlap.VARIANTS:
		var p1: Dictionary = FxStickerSlap.plan(_ctx(5), v)
		var p2: Dictionary = FxStickerSlap.plan(_ctx(5), v)
		assert_eq(p1, p2, "%s plan" % v)
		assert_ne(int(p1["seed"]), int(FxStickerSlap.plan(_ctx(6), v)["seed"]), "%s seed" % v)
		var body: Dictionary = p1["fx"][0]
		for n in 8:
			var t: float = float(p1["total"]) * n / 7.0
			assert_eq(FxStickerSlap.body(p1, body, t, _ctx(5)), FxStickerSlap.body(p2, body, t, _ctx(5)), "%s pose %d" % [v, n])
	var d: FxEffectData = FxStickerSlap.lang().event(&"sticker_slap_c").effects[2]
	assert_eq(FxStickerSlap.flecks(d, 0.5, 9, 6, _ctx(9)), FxStickerSlap.flecks(d, 0.5, 9, 6, _ctx(9)))
	assert_ne(FxStickerSlap.flecks(d, 0.5, 9, 6, _ctx(9)), FxStickerSlap.flecks(d, 0.5, 10, 6, _ctx(10)))
	var b: FxEffectData = FxStickerSlap.lang().event(&"sticker_slap_b").effects[1]
	assert_eq(FxStickerSlap.bubbles(b, 0.3, 4, 4, Vector2(66, 30)), FxStickerSlap.bubbles(b, 0.3, 4, 4, Vector2(66, 30)))


func test_lands_where_it_is_aimed() -> void:
	# every option ends with the sticker flat at ctx.at, at its size, at its rest tilt (the board's sticker under it)
	for v in FxStickerSlap.VARIANTS:
		var p: Dictionary = FxStickerSlap.plan(_ctx(7), v)
		var pose: Dictionary = FxStickerSlap.body(p, p["fx"][0], float(p["total"]), _ctx(7))
		assert_almost_eq(Vector2(pose["pos"]).distance_to(Vector2(400, 300)), 0.0, 0.5, "%s at" % v)
		assert_almost_eq(float(pose["lift"]), 0.0, EPS, "%s down" % v)
		assert_almost_eq(float(pose["laid"]), 1.0, EPS, "%s laid" % v)


func test_headless_plays_nothing() -> void:
	var host := Control.new()
	add_child_autofree(host)
	for v in FxStickerSlap.VARIANTS:
		assert_null(FxStickerSlap.play(_ctx(1), host, false, v), String(v))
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
	var fp: FxPlayer = FxStickerSlap.play(ctx, host, false, &"A")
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
	for v in FxStickerSlap.VARIANTS:
		var fp: FxPlayer = FxStickerSlap.play(_ctx(8), host, false, v)
		assert_not_null(fp, String(v))
		fp.set_process(false)
		for n in 8:
			fp.seek(fp.total() * n / 7.0)
			await get_tree().process_frame
		fp.complete_motion()
	assert_true(true)
