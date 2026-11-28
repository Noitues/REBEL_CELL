extends GutTest
## FX2-C impact_punch: three options (A = FX1b's approved attack, B crunch, C splat), deterministic from the seed, in the
## attack budget at every speed, held to the Punch tier, no motion line, skippable, nothing headless.

const STEPS := 40
const EPS := 0.0001
const SRC := [Vector2(280, 240), Vector2(320, 240), Vector2(320, 280), Vector2(280, 280)]
const TGT := [Vector2(380, 280), Vector2(420, 280), Vector2(420, 320), Vector2(380, 320)]


func after_each() -> void:
	Motion.force_live = false
	Motion.set_speed(1.0)
	ImpactPunch.use_config(null)


func _ctx(seed: int) -> Dictionary:
	return {"seed": seed, "at": Vector2(400, 300), "from": Vector2(300, 260), "poly": PackedVector2Array(TGT),
		"src_poly": PackedVector2Array(SRC), "src_color": Color(1, 0.5, 0.1)}


func test_three_options_configured() -> void:
	var cfg: FxFamilyOptions = ImpactPunch.config()
	assert_eq(cfg.events.size(), ImpactPunch.VARIANTS.size())
	for v in ImpactPunch.VARIANTS:
		var e: FxEventData = cfg.event_for(v)
		assert_not_null(e, String(v))
		assert_eq(e.budget_motion, &"psa1_attack")
		assert_not_null(FxKit.config().tier(e.tier))
		for d in e.effects:
			assert_true(d.kind in FxDrawKit.KINDS or d.kind in ImpactPunch.KINDS, "%s kind %s" % [v, d.kind])
			assert_ne(d.kind, &"pen_slash", "%s: no motion line (designer FX1b)" % v)


func test_option_a_is_the_fx1b_attack() -> void:
	var a: FxEventData = ImpactPunch.config().event_for(&"A")
	var fx1b: FxEventData = FxKit.config().event(FxKit.ATTACK)
	assert_eq(a.natural_s(), fx1b.natural_s())
	assert_eq(a.effects.size(), fx1b.effects.size())
	for k in a.effects.size():
		assert_eq(a.effects[k].kind, fx1b.effects[k].kind)
		assert_eq(a.effects[k].count, fx1b.effects[k].count)


func test_budget_and_tier_held() -> void:
	for speed in [1.0, 2.0, 4.0]:
		Motion.set_speed(speed)
		for v in ImpactPunch.VARIANTS:
			var p: Dictionary = ImpactPunch.plan(_ctx(3), v)
			assert_true(float(p["end"]) <= FxKit.budget_s(FxKit.ATTACK) + EPS, "%s at x%.1f" % [v, speed])
	Motion.set_speed(1.0)
	for v in ImpactPunch.VARIANTS:
		var tier: FxTierData = FxKit.config().tier(ImpactPunch.config().event_for(v).tier)
		var p: Dictionary = ImpactPunch.plan(_ctx(3), v)
		assert_true(float(p["h"]) * 1000.0 <= tier.hitstop_cap_ms() + EPS, "%s hit-stop" % v)
		assert_true(float(p["shake"]) <= tier.shake_cap_px() + EPS, "%s shake" % v)
		for f in p["fx"]:
			assert_true(int(f["count"]) <= tier.debris_max, "%s debris" % v)


func test_options_differ_in_timing_shape() -> void:
	var b: FxEventData = ImpactPunch.config().event_for(&"B")
	var c: FxEventData = ImpactPunch.config().event_for(&"C")
	assert_gt(b.anticipation_ms, c.anticipation_ms * 2.0, "B winds up, C jabs")
	assert_gt(b.hitstop_ms, c.hitstop_ms, "B holds the hit longest")


func test_same_seed_same_show() -> void:
	for v in ImpactPunch.VARIANTS:
		var a: Dictionary = ImpactPunch.plan(_ctx(11), v)
		var b: Dictionary = ImpactPunch.plan(_ctx(11), v)
		var c: Dictionary = ImpactPunch.plan(_ctx(12), v)
		assert_eq(a["seed"], b["seed"])
		assert_ne(a["seed"], c["seed"])
		var differs := false
		for n in STEPS:
			var t: float = float(a["total"]) * n / STEPS
			assert_eq(FxKit.shake_at(a, t), FxKit.shake_at(b, t), "%s replays" % v)
			differs = differs or FxKit.shake_at(a, t) != FxKit.shake_at(c, t)
		assert_true(differs, "%s another seed shakes otherwise" % v)
	assert_eq(ImpactPunch.star_points(4, Vector2.ZERO, 30.0), ImpactPunch.star_points(4, Vector2.ZERO, 30.0))
	assert_ne(ImpactPunch.splat_points(4, Vector2.ZERO, Vector2.RIGHT, 20.0), ImpactPunch.splat_points(5, Vector2.ZERO, Vector2.RIGHT, 20.0))


func test_headless_plays_nothing() -> void:
	var host := Control.new()
	add_child_autofree(host)
	for v in ImpactPunch.VARIANTS:
		assert_null(ImpactPunch.play(_ctx(1), host, false, v))
	assert_eq(host.get_child_count(), 0)


func test_skip_restores_shake_and_draws() -> void:
	Motion.force_live = true
	var host := Control.new()
	host.size = Vector2(800, 600)
	add_child_autofree(host)
	for v in ImpactPunch.VARIANTS:
		var shaken := Node2D.new()
		shaken.position = Vector2(10, 20)
		host.add_child(shaken)
		var ctx: Dictionary = _ctx(6)
		ctx["shake"] = shaken
		var fp: FxPlayer = ImpactPunch.play(ctx, host, false, v)
		assert_not_null(fp, String(v))
		fp.set_process(false)
		for n in 5:
			fp.seek(fp.total() * n / 5.0)
			await get_tree().process_frame
		fp.seek(float(fp.plan["a"]) + 0.01)
		assert_ne(shaken.position, Vector2(10, 20), "%s shakes after the contact" % v)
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
	var fp: FxPlayer = ImpactPunch.play(ctx, host, false, &"B")
	assert_not_null(fp)
	fp.seek(float(fp.plan["a"]) + 0.01)
	assert_true(fp.motion_running())
	watch_signals(fp)
	MotionSkip.complete_all(host)
	assert_false(fp.motion_running(), "one skip ends it")
	assert_signal_emitted(fp, "finished")
	assert_eq(shaken.position, Vector2(10, 20), "the shaken node is home")
