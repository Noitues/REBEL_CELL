extends RefCounted
## FX3-A (ART-FX3): the checks every batch-A family shares, run by its test on the family's script (FxStickerSlap,
## FxStampThunk, FxPeelAway, FxRefuse: the same static API). Each takes the GutTest to assert on.

const EPS := 0.0001


## Every event of `names` is configured (no more, no fewer), the default is in the list, tier and budget exist, the
## kinds are the family's or the kit's.
static func configured(t: GutTest, fam: Script, names: Array[StringName]) -> void:
	var cfg: FxFamilyOptions = fam.call("config")
	t.assert_eq(cfg.options.size(), names.size(), "event count")
	t.assert_eq(cfg.variant, &"default", "winner is the default")
	for n in names:
		var e: FxEventData = fam.call("lang").event(fam.call("event_id", n))
		t.assert_not_null(e, String(n))
		if e == null:
			continue
		t.assert_not_null(fam.call("lang").tier(e.tier), "%s tier" % n)
		t.assert_true(Motion.has(e.budget_motion), "%s budget" % n)
		for d in e.effects:
			t.assert_true(d.kind in fam.get("KINDS") or d.kind in FxDrawKit.KINDS, "%s kind %s" % [n, d.kind])


## Every event fits its budget, its tier's length, hit-stop, shake and debris caps at any speed and when squeezed.
static func caps(t: GutTest, fam: Script, names: Array[StringName], ctx: Dictionary) -> void:
	for speed in [1.0, 2.0, 4.0]:
		Motion.set_speed(speed)
		for n in names:
			var e: FxEventData = fam.call("lang").event(fam.call("event_id", n))
			var tier: FxTierData = fam.call("lang").tier(e.tier)
			var p: Dictionary = fam.call("plan", ctx, n)
			t.assert_false(p.is_empty(), String(n))
			t.assert_true(float(p["end"]) <= Motion.seconds(e.budget_motion) + EPS, "%s budget x%.0f" % [n, speed])
			t.assert_true(float(p["total"]) * 1000.0 <= tier.length_cap_ms() + EPS, "%s length" % n)
			t.assert_true(float(p["h"]) * 1000.0 <= tier.hitstop_cap_ms() + EPS, "%s hit-stop" % n)
			t.assert_true(float(p["shake"]) <= tier.shake_cap_px() + EPS, "%s shake" % n)
			for f in p["fx"]:
				t.assert_true(int(f["count"]) <= tier.debris_max, "%s debris" % n)
	Motion.set_speed(1.0)
	for n in names:
		var c: Dictionary = ctx.duplicate()
		c["budget"] = 0.12
		t.assert_true(float(fam.call("plan", c, n)["end"]) <= 0.12 + EPS, "%s squeezed" % n)


## The same seed plans the same; another seed plans differently.
static func seeded(t: GutTest, fam: Script, names: Array[StringName], ctx: Dictionary) -> void:
	var c2: Dictionary = ctx.duplicate()
	c2["seed"] = int(ctx["seed"]) + 1
	for n in names:
		t.assert_eq(fam.call("plan", ctx, n), fam.call("plan", ctx, n), "%s plan" % n)
		t.assert_ne(int(fam.call("plan", ctx, n)["seed"]), int(fam.call("plan", c2, n)["seed"]), "%s seed" % n)


## Headless plays nothing.
static func headless(t: GutTest, fam: Script, names: Array[StringName], ctx: Dictionary) -> void:
	var host := Control.new()
	t.add_child_autofree(host)
	for n in names:
		t.assert_null(fam.call("play", ctx, host, false, n), String(n))
	t.assert_eq(host.get_child_count(), 0)


## A skip ends a running player at once and puts a shaken node home.
static func skip(t: GutTest, fam: Script, name: StringName, ctx: Dictionary) -> void:
	Motion.force_live = true
	var host := Control.new()
	t.add_child_autofree(host)
	var shaken := Node2D.new()
	shaken.position = Vector2(10, 20)
	host.add_child(shaken)
	var c: Dictionary = ctx.duplicate()
	c["shake"] = shaken
	var fp: FxPlayer = fam.call("play", c, host, false, name)
	t.assert_not_null(fp)
	fp.seek(fp.total() * 0.3)
	t.assert_true(fp.motion_running())
	t.watch_signals(fp)
	MotionSkip.complete_all(host)
	t.assert_false(fp.motion_running(), "one skip ends it")
	t.assert_signal_emitted(fp, "finished")
	t.assert_eq(shaken.position, Vector2(10, 20), "home")


## Every event draws on every one of eight frames through its life (no error), and ends.
static func draws(t: GutTest, fam: Script, names: Array[StringName], ctx: Dictionary) -> void:
	Motion.force_live = true
	var host := Control.new()
	host.size = Vector2(800, 600)
	t.add_child_autofree(host)
	for n in names:
		var fp: FxPlayer = fam.call("play", ctx, host, false, n)
		t.assert_not_null(fp, String(n))
		fp.set_process(false)
		for k in 8:
			fp.seek(fp.total() * k / 7.0)
			await t.get_tree().process_frame
		fp.complete_motion()
	t.assert_true(true)
