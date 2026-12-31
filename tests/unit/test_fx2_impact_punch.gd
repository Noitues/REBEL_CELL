extends GutTest
## FX3-C impact_punch: the final option (A, the FX1b slam) is the default with its fixes (a hard-edged ink burst, not a
## soft glow, off the number; the pink wash gone by ~400 ms), every game event configured in its budget at every speed
## and held to its tier, seeded, skippable, nothing headless.

const EPS := 0.0001
const WEDGE := [Vector2(380, 260), Vector2(440, 250), Vector2(450, 330), Vector2(370, 330)]
const SRC := [Vector2(560, 250), Vector2(620, 250), Vector2(620, 320), Vector2(560, 320)]


func after_each() -> void:
	Motion.force_live = false
	Motion.set_speed(1.0)
	ImpactPunch.use_config(null)


func _ctx(seed: int) -> Dictionary:
	return {"seed": seed, "at": Vector2(410, 295), "from": Vector2(590, 285), "poly": PackedVector2Array(WEDGE),
		"src_poly": PackedVector2Array(SRC), "src_color": Color(1, 0.55, 0.1)}


func test_default_is_the_winner_with_every_event() -> void:
	var cfg: FxFamilyData = ImpactPunch.config()
	assert_eq(cfg.variant, &"A")
	assert_eq(cfg.event_names(), ImpactPunch.EVENTS)
	for ev in ImpactPunch.EVENTS:
		var e: FxEventData = cfg.event_for(ev)
		assert_not_null(e, String(ev))
		var burst: int = 0
		for d in e.effects:
			assert_true(d.kind in FxDrawKit.KINDS or d.kind in ImpactPunch.KINDS, "%s kind %s" % [ev, d.kind])
			assert_ne(d.kind, &"glow_pop", "%s: the burst is hard-edged ink, not a soft glow" % ev)
			if d.kind == &"ink_burst":
				burst += 1
				assert_eq(d.fade_share, 0.0, "%s: the burst is cut off whole" % ev)
		assert_eq(burst, 1, String(ev))
	assert_eq(cfg.event_for(&"attack").effects[0].kind, &"orbit_ram", "FX5 #1: the wedge swings round the wheel and rams")


func test_every_event_in_budget_and_tier() -> void:
	for speed in [1.0, 2.0, 4.0]:
		Motion.set_speed(speed)
		for ev in ImpactPunch.EVENTS:
			var e: FxEventData = ImpactPunch.config().event_for(ev)
			var p: Dictionary = ImpactPunch.plan(ev, _ctx(3))
			assert_false(p.is_empty(), String(ev))
			assert_true(float(p["end"]) <= Motion.seconds(e.budget_motion) + EPS, "%s at x%.1f" % [ev, speed])
	Motion.set_speed(1.0)
	for ev in ImpactPunch.EVENTS:
		var tier: FxTierData = FxKit.config().tier(ImpactPunch.config().event_for(ev).tier)
		var p: Dictionary = ImpactPunch.plan(ev, _ctx(3))
		assert_true(float(p["total"]) * 1000.0 <= tier.length_cap_ms() + EPS, "%s length" % ev)
		assert_true(float(p["h"]) * 1000.0 <= tier.hitstop_cap_ms() + EPS, "%s hit-stop" % ev)
		assert_true(float(p["shake"]) <= tier.shake_cap_px() + EPS, "%s shake" % ev)
		for f in p["fx"]:
			assert_true(int(f["count"]) <= tier.debris_max, "%s debris" % ev)


func test_pink_wash_gone_by_400_ms() -> void:
	for ev in ImpactPunch.EVENTS:
		var p: Dictionary = ImpactPunch.plan(ev, _ctx(3))
		for f in p["fx"]:
			if StringName(f["kind"]) == &"poly_flash":
				var end: float = float(f["t0"]) + float(f["dur"])
				assert_true(end <= 0.4 + EPS, "%s wash ends %.3f" % [ev, end])


func test_burst_sits_off_the_number_and_is_seeded() -> void:
	var d: FxEffectData = ImpactPunch.config().event_for(&"attack").effects[2]
	var ctx: Dictionary = _ctx(3)
	var at: Vector2 = ctx["at"]
	var b: Vector2 = ImpactPunch.burst_at(d, ctx, 3)
	assert_true(b.distance_to(at) >= d.spread_px * 0.5, "off the target's middle")
	assert_true(b.distance_to(ctx["from"]) < at.distance_to(ctx["from"]), "on the near side of the contact")
	assert_eq(ImpactPunch.burst_points(3, at, 10.0), ImpactPunch.burst_points(3, at, 10.0))
	assert_ne(ImpactPunch.burst_points(3, at, 10.0), ImpactPunch.burst_points(4, at, 10.0))
	assert_almost_eq(ImpactPunch.burst_scale(1.0), 1.0, EPS)
	for ev in ImpactPunch.EVENTS:
		assert_eq(ImpactPunch.plan(ev, _ctx(5)), ImpactPunch.plan(ev, _ctx(5)), String(ev))


func test_headless_plays_nothing() -> void:
	var host := Control.new()
	add_child_autofree(host)
	for ev in ImpactPunch.EVENTS:
		assert_null(ImpactPunch.play(ev, _ctx(1), host))
	assert_eq(host.get_child_count(), 0)


func test_skip_and_draw_every_event() -> void:
	Motion.force_live = true
	var host := Control.new()
	host.size = Vector2(800, 600)
	add_child_autofree(host)
	for ev in ImpactPunch.EVENTS:
		var fp: FxPlayer = ImpactPunch.play(ev, _ctx(8), host)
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
	var fp: FxPlayer = ImpactPunch.play(&"attack", ctx, host)
	assert_not_null(fp)
	fp.seek(float(fp.plan["a"]) + 0.01)
	assert_true(fp.motion_running())
	watch_signals(fp)
	MotionSkip.complete_all(host)
	assert_false(fp.motion_running(), "one skip ends it")
	assert_signal_emitted(fp, "finished")
	assert_eq(shaken.position, Vector2(10, 20), "the shaken node is home")


func test_fx5_burst_on_the_number() -> void:
	var ctx: Dictionary = _ctx(3)
	ctx["num_at"] = Vector2(ctx["at"]) + Vector2(4, -30)
	var c: Dictionary = ImpactPunch.on_number(ctx)
	assert_eq(c["at"], ctx["num_at"])
	for k in [2]:
		var d: FxEffectData = ImpactPunch.config().event_for(&"attack").effects[k]
		assert_eq(ImpactPunch.burst_at(d, c, 3), ctx["num_at"], "FX5 #81: the burst sits on the number")


func test_fx5_orbit_ram_swings_round_the_hub_into_the_target() -> void:
	var hub := Vector2(640, 280)
	var ctx: Dictionary = {"seed": 3, "center": hub, "src_poly": _wedge(hub, -90.0), "poly": _wedge(hub, 30.0)}
	var p: Dictionary = ImpactPunch.plan(&"attack", ctx)
	var contact: float = float(p["a"]) + float(p["h"]) * 0.5
	var at_contact: float = ImpactPunch.ram_angle(p, contact, ctx)
	assert_almost_eq(at_contact, deg_to_rad(120.0 - 30.0 * (1.0 - ImpactPunch.RAM_INTO)), 0.02, "swings the short way, rams in")
	assert_almost_eq(ImpactPunch.ram_angle(p, float(p["total"]), ctx), 0.0, 0.01, "home at the end")
	assert_almost_eq(ImpactPunch.ram_lift(p, contact), 1.0, 0.001, "lifted through the swing")
	assert_almost_eq(ImpactPunch.ram_lift(p, float(p["total"])), 0.0, 0.01, "set down at the end")


func _wedge(hub: Vector2, deg: float) -> PackedVector2Array:
	var w := PackedVector2Array()
	for a in [-15.0, 15.0]:
		w.append(hub + Vector2.from_angle(deg_to_rad(deg + a)) * 80.0)
	for a in [15.0, -15.0]:
		w.append(hub + Vector2.from_angle(deg_to_rad(deg + a)) * 222.0)
	return w
