extends GutTest
## FX2-C holo_glitch: three options (A scan wipe, B block corruption, C wireframe projection), stepped (holo), seeded,
## in the take budget at every speed, held to the Punch tier, skippable, nothing headless.

const EPS := 0.0001
const WEDGE := [Vector2(380, 260), Vector2(440, 250), Vector2(450, 330), Vector2(370, 330)]


func after_each() -> void:
	Motion.force_live = false
	Motion.set_speed(1.0)
	HoloGlitch.use_config(null)


func _ctx(seed: int) -> Dictionary:
	return {"seed": seed, "at": Vector2(410, 295), "from": Vector2(640, 280), "poly": PackedVector2Array(WEDGE),
		"poly_color": Color(1, 0.55, 0.1), "was_color": Color(0.8, 1, 0)}


func test_three_options_configured() -> void:
	var cfg: FxFamilyOptions = HoloGlitch.config()
	assert_eq(cfg.events.size(), HoloGlitch.VARIANTS.size())
	for v in HoloGlitch.VARIANTS:
		var e: FxEventData = cfg.event_for(v)
		assert_not_null(e, String(v))
		assert_eq(e.budget_motion, &"psa1_take")
		assert_not_null(FxKit.config().tier(e.tier))
		for d in e.effects:
			assert_true(d.kind in FxDrawKit.KINDS or d.kind in HoloGlitch.KINDS, "%s kind %s" % [v, d.kind])


func test_budget_and_tier_held() -> void:
	for speed in [1.0, 2.0, 4.0]:
		Motion.set_speed(speed)
		for v in HoloGlitch.VARIANTS:
			var p: Dictionary = HoloGlitch.plan(_ctx(3), v)
			assert_true(float(p["end"]) <= Motion.seconds(&"psa1_take") + EPS, "%s at x%.1f" % [v, speed])
	Motion.set_speed(1.0)
	for v in HoloGlitch.VARIANTS:
		var tier: FxTierData = FxKit.config().tier(HoloGlitch.config().event_for(v).tier)
		var p: Dictionary = HoloGlitch.plan(_ctx(3), v)
		assert_true(float(p["h"]) * 1000.0 <= tier.hitstop_cap_ms() + EPS, "%s hit-stop" % v)
		assert_true(float(p["shake"]) <= tier.shake_cap_px() + EPS, "%s shake" % v)
		for f in p["fx"]:
			assert_true(int(f["count"]) <= tier.debris_max, "%s debris" % v)


func test_holo_moves_in_steps() -> void:
	var p: Dictionary = HoloGlitch.plan(_ctx(3), &"A")
	var sf: float = float(p["drawn_fps"]) * HoloGlitch.STEP_MUL
	assert_gt(sf, 0.0)
	assert_eq(HoloGlitch.step_t(p, 0.5 / sf), 0.0, "inside a step it holds")
	assert_almost_eq(HoloGlitch.step_t(p, 1.2 / sf), 1.0 / sf, EPS)
	assert_eq(HoloGlitch.scan_front(p, 0.0), 0.0)
	assert_eq(HoloGlitch.scan_front(p, float(p["total"])), 1.0, "the scan has swept the whole wedge")


func test_blocks_cover_the_wedge_and_all_flip_by_the_contact() -> void:
	var poly := PackedVector2Array(WEDGE)
	var p: Dictionary = HoloGlitch.plan(_ctx(3), &"B")
	var cells: Array = HoloGlitch.blocks(poly, 9.0)
	assert_gt(cells.size(), 20)
	for k in cells.size():
		var tf: float = HoloGlitch.flip_time(p, 3, k, cells[k][1], Vector2.LEFT, 300.0, 460.0)
		assert_true(tf <= float(p["a"]) + EPS, "block %d flips by the contact" % k)
	assert_eq(HoloGlitch.flip_time(p, 3, 4, Vector2(400, 300), Vector2.LEFT, 300.0, 460.0),
		HoloGlitch.flip_time(p, 3, 4, Vector2(400, 300), Vector2.LEFT, 300.0, 460.0), "seeded")


func test_overlay_hands_over_to_the_real_wedge() -> void:
	for v in HoloGlitch.VARIANTS:
		var p: Dictionary = HoloGlitch.plan(_ctx(3), v)
		var d: FxEffectData = HoloGlitch.config().event_for(v).effects[0]
		assert_eq(HoloGlitch.hold_alpha(d, p, 0.0), 1.0)
		assert_almost_eq(HoloGlitch.hold_alpha(d, p, float(p["total"])), 0.0, EPS, "%s gone at its end" % v)


func test_headless_plays_nothing() -> void:
	var host := Control.new()
	add_child_autofree(host)
	for v in HoloGlitch.VARIANTS:
		assert_null(HoloGlitch.play(_ctx(1), host, false, v))
	assert_eq(host.get_child_count(), 0)


func test_skip_and_draw_every_option() -> void:
	Motion.force_live = true
	var host := Control.new()
	host.size = Vector2(800, 600)
	add_child_autofree(host)
	for v in HoloGlitch.VARIANTS:
		var fp: FxPlayer = HoloGlitch.play(_ctx(8), host, false, v)
		assert_not_null(fp, String(v))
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
	var fp: FxPlayer = HoloGlitch.play(ctx, host, false, &"C")
	assert_not_null(fp)
	fp.seek(float(fp.plan["a"]) + 0.01)
	assert_true(fp.motion_running())
	watch_signals(fp)
	MotionSkip.complete_all(host)
	assert_false(fp.motion_running(), "one skip ends it")
	assert_signal_emitted(fp, "finished")
	assert_eq(shaken.position, Vector2(10, 20), "the shaken node is home")
