extends GutTest
## FX3-C glass_shatter: the final option (A, the FX1b split) is the default with its fixes (crack a frame sooner,
## halves gone by fade_share of the split, tiny bits dead by the end), every game event configured in its budget at
## every speed and held to its tier, seeded, skippable, nothing headless.

const EPS := 0.0001
const WEDGE := [Vector2(380, 260), Vector2(440, 250), Vector2(450, 330), Vector2(370, 330)]


func after_each() -> void:
	Motion.force_live = false
	Motion.set_speed(1.0)
	GlassShatter.use_config(null)


func _ctx(seed: int, holo: bool = false) -> Dictionary:
	return {"seed": seed, "at": Vector2(410, 295), "from": Vector2(640, 280), "poly": PackedVector2Array(WEDGE),
		"holo": holo, "poly_color": Color(1, 0.55, 0.1)}


func test_default_is_the_winner_with_every_event() -> void:
	var cfg: FxFamilyOptions = GlassShatter.config()
	assert_eq(cfg.variant, &"A")
	assert_eq(cfg.event_names(), GlassShatter.EVENTS)
	assert_eq(cfg.event_for(&""), cfg.event_for(GlassShatter.EVENTS[0]))
	for ev in GlassShatter.EVENTS:
		var e: FxEventData = cfg.event_for(ev)
		assert_not_null(e, String(ev))
		assert_not_null(FxKit.config().tier(e.tier), String(ev))
		var own: int = 0
		for d in e.effects:
			assert_true(d.kind in FxDrawKit.KINDS or d.kind in GlassShatter.KINDS, "%s kind %s" % [ev, d.kind])
			own += 1 if d.kind == &"glass_split" else 0
		assert_eq(own, 1, "%s splits once" % ev)


func test_every_event_in_budget_and_tier() -> void:
	for speed in [1.0, 2.0, 4.0]:
		Motion.set_speed(speed)
		for ev in GlassShatter.EVENTS:
			var e: FxEventData = GlassShatter.config().event_for(ev)
			var p: Dictionary = GlassShatter.plan(ev, _ctx(3))
			assert_false(p.is_empty(), String(ev))
			assert_true(float(p["end"]) <= Motion.seconds(e.budget_motion) + EPS, "%s at x%.1f" % [ev, speed])
	Motion.set_speed(1.0)
	for ev in GlassShatter.EVENTS:
		var tier: FxTierData = FxKit.config().tier(GlassShatter.config().event_for(ev).tier)
		var p: Dictionary = GlassShatter.plan(ev, _ctx(3))
		assert_true(float(p["total"]) * 1000.0 <= tier.length_cap_ms() + EPS, "%s length" % ev)
		assert_true(float(p["h"]) * 1000.0 <= tier.hitstop_cap_ms() + EPS, "%s hit-stop" % ev)
		assert_true(float(p["shake"]) <= tier.shake_cap_px() + EPS, "%s shake" % ev)
		for f in p["fx"]:
			assert_true(int(f["count"]) <= tier.debris_max, "%s debris" % ev)


func test_seeded() -> void:
	for ev in GlassShatter.EVENTS:
		assert_eq(GlassShatter.plan(ev, _ctx(5)), GlassShatter.plan(ev, _ctx(5)), String(ev))
	assert_ne(GlassShatter.bit_life(5, 3, 0.5, 0.5), GlassShatter.bit_life(6, 3, 0.5, 0.5), "a new seed, a fresh look")


func test_fixes_crack_sooner_halves_gone_bits_dead() -> void:
	var p: Dictionary = GlassShatter.plan(&"shatter_plank", _ctx(3))
	var d: FxEffectData = GlassShatter.config().event_for(&"shatter_plank").effects[0]
	var a: float = p["a"]
	assert_true(GlassShatter.crack_on(p, a - 0.001), "the crack shows before the contact")
	assert_false(GlassShatter.crack_on(p, 0.0))
	assert_almost_eq(GlassShatter.cover_alpha(d, p, a), 1.0, EPS, "whole at the contact")
	var rest: float = float(p["total"]) - a - float(p["h"])
	var gone: float = a + float(p["h"]) + rest * d.fade_share
	assert_almost_eq(GlassShatter.cover_alpha(d, p, gone), 0.0, EPS, "the halves are gone")
	assert_true(gone - a <= 0.18, "halves gone by ~170 ms after the contact (%.3f)" % (gone - a))
	assert_true(d.size_px <= 2.5, "tiny bits")
	for k in d.count:
		for near in [0.0, 0.5, 1.0]:
			assert_true(GlassShatter.bit_life(3, k, near, 1.0) >= 1.0, "bit %d dead by the end" % k)


func test_headless_plays_nothing() -> void:
	var host := Control.new()
	add_child_autofree(host)
	for ev in GlassShatter.EVENTS:
		assert_null(GlassShatter.play(ev, _ctx(1), host))
	assert_eq(host.get_child_count(), 0)


func test_skip_and_draw_every_event() -> void:
	Motion.force_live = true
	var host := Control.new()
	host.size = Vector2(800, 600)
	add_child_autofree(host)
	for ev in GlassShatter.EVENTS:
		for holo in [false, true]:
			var fp: FxPlayer = GlassShatter.play(ev, _ctx(8, holo), host)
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
	var fp: FxPlayer = GlassShatter.play(&"shatter_wall", ctx, host)
	assert_not_null(fp)
	fp.seek(float(fp.plan["a"]) + 0.01)
	assert_true(fp.motion_running())
	watch_signals(fp)
	MotionSkip.complete_all(host)
	assert_false(fp.motion_running(), "one skip ends it")
	assert_signal_emitted(fp, "finished")
	assert_eq(shaken.position, Vector2(10, 20), "the shaken node is home")
