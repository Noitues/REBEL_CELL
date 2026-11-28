extends GutTest
## FX2-C glass_shatter: three options (A = FX1b's approved look, B shear, C star), each deterministic from its seed, in the
## shatter budget at every speed, held to its tier, skippable, nothing under reduce effects / headless.

const STEPS := 40
const EPS := 0.0001
const WEDGE := [Vector2(380, 260), Vector2(440, 250), Vector2(450, 330), Vector2(370, 330)]


func after_each() -> void:
	Motion.force_live = false
	Motion.set_speed(1.0)
	GlassShatter.use_config(null)


func _ctx(seed: int, holo: bool = true) -> Dictionary:
	return {"seed": seed, "at": Vector2(410, 295), "from": Vector2(410, 240), "poly": PackedVector2Array(WEDGE),
		"holo": holo, "poly_color": Color(1, 0.5, 0.1)}


func test_three_options_configured() -> void:
	var cfg: FxFamilyOptions = GlassShatter.config()
	assert_eq(cfg.events.size(), GlassShatter.VARIANTS.size())
	for v in GlassShatter.VARIANTS:
		var e: FxEventData = cfg.event_for(v)
		assert_not_null(e, String(v))
		assert_not_null(FxKit.config().tier(e.tier), "%s tier" % v)
		assert_eq(e.budget_motion, &"psa1_shatter", "%s budget" % v)
		for d in e.effects:
			assert_true(d.kind in FxDrawKit.KINDS or d.kind in GlassShatter.KINDS, "%s kind %s" % [v, d.kind])


func test_option_a_is_the_fx1b_look() -> void:
	var a: FxEventData = GlassShatter.config().event_for(&"A")
	var fx1b: FxEventData = FxKit.config().event(FxKit.SHATTER)
	assert_eq(a.natural_s(), fx1b.natural_s())
	assert_eq(a.effects[0].kind, &"glass_shatter")
	assert_eq(a.effects[0].count, fx1b.effects[0].count)
	assert_eq(a.hitstop_ms, fx1b.hitstop_ms)


func test_budget_and_tier_held() -> void:
	for speed in [1.0, 2.0, 4.0]:
		Motion.set_speed(speed)
		for v in GlassShatter.VARIANTS:
			var p: Dictionary = GlassShatter.plan(_ctx(3), v)
			var budget: float = FxKit.budget_s(&"fx_shatter")
			assert_false(p.is_empty(), String(v))
			assert_true(float(p["end"]) <= budget + EPS, "%s %.3f <= %.3f at x%.1f" % [v, p["end"], budget, speed])
	Motion.set_speed(1.0)
	for v in GlassShatter.VARIANTS:
		var e: FxEventData = GlassShatter.config().event_for(v)
		var tier: FxTierData = FxKit.config().tier(e.tier)
		var p: Dictionary = GlassShatter.plan(_ctx(3), v)
		assert_true(float(p["h"]) * 1000.0 <= tier.hitstop_cap_ms() + EPS, "%s hit-stop" % v)
		assert_true(float(p["shake"]) <= tier.shake_cap_px() + EPS, "%s shake" % v)
		for f in p["fx"]:
			assert_true(int(f["count"]) <= tier.debris_max, "%s debris" % v)
		var sq: Dictionary = GlassShatter.plan({"seed": 3, "budget": 0.12, "poly": PackedVector2Array(WEDGE)}, v)
		assert_true(float(sq["total"]) <= 0.12 + EPS, "%s squeezed" % v)


func test_same_seed_same_show() -> void:
	for v in GlassShatter.VARIANTS:
		var a: Dictionary = GlassShatter.plan(_ctx(11), v)
		var b: Dictionary = GlassShatter.plan(_ctx(11), v)
		var c: Dictionary = GlassShatter.plan(_ctx(12), v)
		assert_eq(a["seed"], b["seed"], String(v))
		assert_ne(a["seed"], c["seed"], String(v))
		for n in STEPS:
			var t: float = float(a["total"]) * n / STEPS
			assert_eq(FxKit.shake_at(a, t), FxKit.shake_at(b, t), "%s shake replays" % v)
	var cut := Vector2.RIGHT
	assert_eq(GlassShatter.star_rays(5, cut, 6), GlassShatter.star_rays(5, cut, 6), "rays replay")
	assert_ne(GlassShatter.star_rays(5, cut, 6), GlassShatter.star_rays(6, cut, 6), "another seed, other rays")


func _area(polys: Array) -> float:
	var s: float = 0.0
	for poly in polys:
		var tri: PackedInt32Array = Geometry2D.triangulate_polygon(poly)
		for k in range(0, tri.size(), 3):
			s += absf((poly[tri[k + 1]] - poly[tri[k]]).cross(poly[tri[k + 2]] - poly[tri[k]])) * 0.5
	return s


func test_star_shards_cover_the_whole_wedge() -> void:
	var poly := PackedVector2Array(WEDGE)
	var rays: Array[Vector2] = GlassShatter.star_rays(9, Vector2.RIGHT, 6)
	var shards: Array = GlassShatter.star_shards(poly, Vector2(410, 295), rays, 120.0)
	assert_gt(shards.size(), 3, "it bursts into several shards")
	var pieces: Array = []
	for sh in shards:
		pieces.append_array(sh[0])
	assert_almost_eq(_area(pieces), _area([poly]), 1.0, "the shards are the whole wedge")


func test_shear_halves_slide_opposite_ways() -> void:
	var d: FxEffectData = GlassShatter.config().event_for(&"B").effects[0]
	var a: Vector2 = GlassShatter.shear_xf(d, 0, Vector2.RIGHT, Vector2.DOWN, 0.6, true).origin
	var b: Vector2 = GlassShatter.shear_xf(d, 1, Vector2.RIGHT, Vector2.DOWN, 0.6, true).origin
	assert_lt(a.dot(b), 0.0, "the halves part along the crack")
	assert_eq(GlassShatter.shear_xf(d, 0, Vector2.RIGHT, Vector2.DOWN, 0.0, true).origin, Vector2.ZERO, "still at the crack")


func test_headless_plays_nothing() -> void:
	Motion.force_live = false
	var host := Control.new()
	add_child_autofree(host)
	for v in GlassShatter.VARIANTS:
		assert_null(GlassShatter.play(_ctx(1), host, false, v), "%s end state at once" % v)
	assert_eq(host.get_child_count(), 0)


func test_draws_every_option() -> void:
	Motion.force_live = true
	var host := Control.new()
	host.size = Vector2(800, 600)
	add_child_autofree(host)
	for v in GlassShatter.VARIANTS:
		for holo in [true, false]:
			var fp: FxPlayer = GlassShatter.play(_ctx(8, holo), host, false, v)
			assert_not_null(fp, String(v))
			assert_eq(fp.plan["variant"], v)
			fp.set_process(false)
			for n in 6:
				fp.seek(fp.total() * n / 5.0)
				await get_tree().process_frame
			fp.complete_motion()
	assert_true(true)


func test_one_skip_ends_it() -> void:
	Motion.force_live = true
	var host := Control.new()
	add_child_autofree(host)
	var fp: FxPlayer = GlassShatter.play(_ctx(8), host, false, &"C")
	assert_not_null(fp)
	fp.seek(fp.total() * 0.5)
	assert_true(fp.motion_running())
	watch_signals(fp)
	MotionSkip.complete_all(host)
	assert_false(fp.motion_running(), "one skip ends it")
	assert_signal_emitted(fp, "finished")
