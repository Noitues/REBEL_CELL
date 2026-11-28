extends GutTest
## FX1a (ART-FX1): the combat effects kit (FxKit). Every event fits its step's budget (the psa1_* / card_slap_ring
## seconds, at any speed, and a shorter budget the caller gives) and its tier's caps (length, hit-stop, shake,
## debris); the same seed plans and shakes the same, another seed differs; the hit-stop holds the body clock;
## headless gives no player (the end state at once); one skip completes a player and puts the shaken node back.

const EVENTS: Array[StringName] = [FxKit.ATTACK, FxKit.HIT, FxKit.SHIELD, FxKit.SHATTER, FxKit.CARD_PLAY]
const STEPS := 60
const EPS := 0.0001


func after_each() -> void:
	Motion.force_live = false
	Motion.set_speed(1.0)


func _ctx(seed: int) -> Dictionary:
	return {"seed": seed, "at": Vector2(400, 300), "from": Vector2(300, 260)}


func test_every_event_is_configured() -> void:
	for id in EVENTS:
		var e: FxEventData = FxKit.config().event(id)
		assert_not_null(e, String(id))
		assert_not_null(FxKit.config().tier(e.tier), "%s tier %s" % [id, e.tier])
		assert_true(Motion.has(e.budget_motion), "%s budget %s" % [id, e.budget_motion])
		for d in e.effects:
			assert_has(FxDrawKit.KINDS, d.kind, "%s effect kind" % id)


func test_step_budget_held() -> void:
	for speed in [1.0, 2.0, 4.0]:
		Motion.set_speed(speed)
		for id in EVENTS:
			var p: Dictionary = FxKit.plan(id, _ctx(3))
			var budget: float = FxKit.budget_s(id)
			assert_gt(budget, 0.0, String(id))
			assert_true(float(p["total"]) <= budget + EPS, "%s %.3f <= %.3f at x%.1f" % [id, p["total"], budget, speed])
	Motion.set_speed(1.0)
	# the SEND IT playback squeezed a step (psa1_budget): the effect squeezes with it
	for id in EVENTS:
		var p2: Dictionary = FxKit.plan(id, {"seed": 3, "budget": 0.12})
		assert_true(float(p2["total"]) <= 0.12 + EPS, "%s squeezed" % id)


func test_natural_timings_fit_without_squeeze() -> void:
	# at x1 each event's own numbers already fit its step (the config is tuned to the budget, not cut by it)
	for id in EVENTS:
		var p: Dictionary = FxKit.plan(id, _ctx(1))
		assert_almost_eq(float(p["k"]), 1.0, EPS, String(id))


func test_tier_caps() -> void:
	for id in EVENTS:
		var e: FxEventData = FxKit.config().event(id)
		var tier: FxTierData = FxKit.config().tier(e.tier)
		var p: Dictionary = FxKit.plan(id, _ctx(2))
		assert_true(float(p["total"]) * 1000.0 <= tier.length_cap_ms() + EPS, "%s length" % id)
		assert_true(float(p["h"]) * 1000.0 <= tier.hitstop_cap_ms() + EPS, "%s hit-stop" % id)
		assert_true(float(p["shake"]) <= tier.shake_cap_px() + EPS, "%s shake" % id)
		for f in p["fx"]:
			assert_true(int(f["count"]) <= tier.debris_max, "%s debris" % id)
		# the shake is gone by the tier's settle time
		var tail: float = float(p["a"]) + tier.shake_settle_ms / 1000.0
		assert_eq(FxKit.shake_at(p, tail + EPS), Vector2.ZERO, "%s shake settles" % id)


func test_tiers_are_vfx_tiers() -> void:
	# FX1b.1: one source of caps: Whisper T1, Beat T2, Punch T3, Moment T4; shake / hit-stop from VfxTier (approved table)
	var want: Dictionary = {&"fx_whisper": VfxTier.T1, &"fx_beat": VfxTier.T2, &"fx_punch": VfxTier.T3, &"fx_moment": VfxTier.T4}
	for id in want:
		var tier: FxTierData = FxKit.config().tier(id)
		assert_not_null(tier, String(id))
		assert_eq(tier.vfx_tier, int(want[id]), String(id))
		assert_eq(tier.shake_cap_px(), VfxTier.MAX_SHAKE_PX[tier.vfx_tier], "%s shake from VfxTier" % id)
		assert_eq(tier.hitstop_cap_ms(), VfxTier.MAX_HIT_STOP_MS[tier.vfx_tier], "%s hit-stop from VfxTier" % id)
		assert_eq(tier.screen_wide(), tier.vfx_tier == VfxTier.T4, "%s screen-wide only at T4" % id)
		assert_almost_eq(tier.drawn_fps, 12.0, EPS, "%s drawn on twos" % id)
	assert_eq(VfxTier.MAX_SHAKE_PX[VfxTier.T3], 8.0, "Punch 4-8 px")
	assert_eq(VfxTier.MAX_HIT_STOP_MS[VfxTier.T3], 80.0, "Punch 50-80 ms")
	assert_eq(VfxTier.MAX_SHAKE_PX[VfxTier.T4], 14.0, "Moment 10-14 px")
	assert_eq(VfxTier.MAX_HIT_STOP_MS[VfxTier.T4], 120.0, "Moment up to 120 ms")
	assert_eq(VfxTier.MAX_HIT_STOP_MS[VfxTier.T2], 0.0, "a Beat never stops time")
	assert_eq(VfxTier.clamp_hit_stop(VfxTier.T3, 99), 4, "80 ms is 4 frames at 60 fps")


func test_drawn_on_twos_then_still() -> void:
	# FX1b.1: a drawn stroke steps at 12 fps while it is laid; the plan carries no boil (a drawn line never moves)
	var p: Dictionary = FxKit.plan(FxKit.HIT, _ctx(9))
	assert_false(p.has("boil_px"), "no boil")
	for f in p["fx"]:
		if not (StringName(f["kind"]) in FxDrawKit.DRAWN):
			continue
		var t0: float = float(f["t0"])
		var a0: Array = FxKit.drawn_u(p, f, t0 + 0.001)
		var a1: Array = FxKit.drawn_u(p, f, t0 + 1.0 / 12.0 - 0.002)
		var a2: Array = FxKit.drawn_u(p, f, t0 + 1.0 / 12.0 + 0.002)
		assert_eq(a0, a1, "%s holds inside a drawn frame" % f["kind"])
		assert_ne(a0[0], a2[0], "%s steps on the next" % f["kind"])


func test_attack_has_no_motion_line() -> void:
	# FX1b.2 (designer): the attack drops the line showing the movement; the wedge slam and its small impact effects stay
	var e: FxEventData = FxKit.config().event(FxKit.ATTACK)
	var kinds: Array[StringName] = []
	for d in e.effects:
		kinds.append(d.kind)
		assert_ne(d.anchor, &"path", "nothing drawn along the strike's path")
	assert_does_not_have(kinds, &"pen_slash", "no speed line")
	assert_has(kinds, &"lunge", "the wedge slams")
	for k in [&"poly_flash", &"spray_burst", &"bits_shatter"]:
		assert_has(kinds, k, "impact effect %s" % k)


func test_effects_end_inside_the_event() -> void:
	for id in EVENTS:
		var p: Dictionary = FxKit.plan(id, _ctx(4))
		var body_end: float = float(p["a"]) + float(p["i"]) + float(p["s"])
		for f in p["fx"]:
			var end: float = body_end if int(f["clock"]) == FxEffectData.Clock.BODY else float(p["total"])
			assert_true(float(f["t0"]) + float(f["dur"]) <= end + EPS, "%s %s ends inside" % [id, f["kind"]])
			assert_gt(float(f["dur"]), 0.0, "%s %s has time" % [id, f["kind"]])


func test_same_seed_same_show() -> void:
	for id in EVENTS:
		var a: Dictionary = FxKit.plan(id, _ctx(11))
		var b: Dictionary = FxKit.plan(id, _ctx(11))
		var c: Dictionary = FxKit.plan(id, _ctx(12))
		assert_eq(a["seed"], b["seed"], String(id))
		assert_ne(a["seed"], c["seed"], String(id))
		var same := true
		var differs := false
		for n in STEPS:
			var t: float = float(a["total"]) * n / STEPS
			same = same and FxKit.shake_at(a, t) == FxKit.shake_at(b, t)
			differs = differs or FxKit.shake_at(a, t) != FxKit.shake_at(c, t)
			for k in a["fx"].size():
				same = same and FxKit.drawn_u(a, a["fx"][k], t) == FxKit.drawn_u(b, b["fx"][k], t)
		assert_true(same, "%s replays" % id)
		if float(a["shake"]) > 0.0:
			assert_true(differs, "%s another seed shakes otherwise" % id)


func test_hitstop_holds_the_body() -> void:
	var p: Dictionary = FxKit.plan(FxKit.ATTACK, _ctx(5))
	var a: float = p["a"]
	var hh: float = p["h"]
	assert_gt(hh, 0.0)
	assert_true(FxKit.in_hitstop(p, a + hh * 0.5))
	assert_almost_eq(FxKit.body_t(p, a + hh * 0.2), a, EPS)
	assert_almost_eq(FxKit.body_t(p, a + hh * 0.9), a, EPS)
	assert_almost_eq(FxKit.body_offset(p, a + hh * 0.5), float(p["reach"]), 0.01, "held at the contact")
	assert_almost_eq(FxKit.body_offset(p, 0.0), 0.0, 0.01, "starts home")
	assert_almost_eq(FxKit.body_offset(p, float(p["total"])), 0.0, 0.01, "ends home")
	assert_lt(FxKit.body_offset(p, a * 0.5), 0.0, "winds back first")


func test_headless_plays_nothing() -> void:
	Motion.force_live = false
	var host := Control.new()
	add_child_autofree(host)
	assert_null(FxKit.play(FxKit.HIT, _ctx(1), host), "end state at once")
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
	var fp: FxPlayer = FxKit.play(FxKit.ATTACK, ctx, host)
	assert_not_null(fp)
	fp.seek(float(fp.plan["a"]) + 0.01)
	assert_ne(shaken.position, Vector2(10, 20), "shaking after the contact")
	assert_true(fp.motion_running())
	watch_signals(fp)
	MotionSkip.complete_all(host)
	assert_false(fp.motion_running(), "one skip ends it")
	assert_signal_emitted(fp, "finished")
	assert_eq(shaken.position, Vector2(10, 20), "the shaken node is home")


func test_draws_every_frame() -> void:
	Motion.force_live = true
	var host := Control.new()
	host.size = Vector2(800, 600)
	add_child_autofree(host)
	for id in EVENTS:
		var ctx: Dictionary = _ctx(8)
		ctx["poly"] = PackedVector2Array([Vector2(380, 280), Vector2(420, 280), Vector2(420, 320), Vector2(380, 320)])
		ctx["src_poly"] = PackedVector2Array([Vector2(280, 240), Vector2(320, 240), Vector2(320, 280), Vector2(280, 280)])
		ctx["size"] = Vector2(60, 30)
		ctx["label"] = "X"
		var fp: FxPlayer = FxKit.play(id, ctx, host)
		assert_not_null(fp, String(id))
		fp.set_process(false)
		for n in 6:
			fp.seek(fp.total() * n / 5.0)
			await get_tree().process_frame
		fp.complete_motion()
	assert_true(true)
