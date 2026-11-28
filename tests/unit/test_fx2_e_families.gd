extends GutTest
## FX2-E (ART-FX1 FX2): the batch E effect families panel_drop, notebook_open and moment_outcome. Every option is
## configured, fits its budget at any speed and its tier's caps (length, hit-stop, shake, debris); the same seed poses
## the same and another seed differs; the notebook slides up, parks and flips (close is the same backwards); the
## Moment is once per screen; headless gives no player; one skip puts the real piece and the shaken node back.

const EPS := 0.0001
const STEPS := 48


func after_each() -> void:
	Motion.force_live = false
	Motion.set_speed(1.0)


func _sets() -> Dictionary:
	return {&"panel_drop": [FxPanelDrop.options(), 1], &"notebook_open": [FxNotebookOpen.options(), FxNotebookOpen.BEATS],
		&"moment_outcome": [FxMomentOutcome.options(), 1]}


func test_every_option_is_configured() -> void:
	var sets: Dictionary = _sets()
	for fam in sets:
		var s: FxFamilyOptions = sets[fam][0]
		assert_not_null(s, String(fam))
		assert_eq(s.family, fam)
		assert_has(FxFamilyOptions.VARIANTS, s.variant)
		assert_eq(s.options.size(), FxFamilyOptions.VARIANTS.size(), String(fam))
		for v in FxFamilyOptions.VARIANTS:
			var o: FxEventData = s.option(v)
			assert_not_null(o, "%s %s" % [fam, v])
			var tr_: FxTierData = FxKit.config().tier(o.tier)
			assert_not_null(tr_, "%s %s tier" % [fam, v])
			assert_true(Motion.has(o.budget_motion), "%s %s budget %s" % [fam, v, o.budget_motion])
			for d in o.effects:
				assert_true(d.count <= tr_.debris_max, "%s %s %s debris %d <= %d" % [fam, v, d.kind, d.count, tr_.debris_max])
	# only the Moment may cover the screen
	assert_true(FxKit.config().tier(FxMomentOutcome.options().option(&"A").tier).screen_wide())
	assert_false(FxKit.config().tier(FxPanelDrop.options().option(&"A").tier).screen_wide())


func test_budget_and_caps_held_at_every_speed() -> void:
	var sets: Dictionary = _sets()
	for speed in [1.0, 2.0, 4.0]:
		Motion.set_speed(speed)
		for fam in sets:
			var s: FxFamilyOptions = sets[fam][0]
			var beats: int = sets[fam][1]
			for v in FxFamilyOptions.VARIANTS:
				var o: FxEventData = s.option(v)
				var tr_: FxTierData = FxKit.config().tier(o.tier)
				var tl: Dictionary = FxFamilyPlayer.timeline(o, -1.0, beats)
				var total: float = float(tl[&"total"])
				assert_gt(total, 0.0, "%s %s" % [fam, v])
				assert_true(total <= Motion.seconds(o.budget_motion) + EPS, "%s %s %.3f in budget at x%.1f" % [fam, v, total, speed])
				assert_true(total <= tr_.length_cap_ms() * beats / FxKit.MS + EPS, "%s %s tier length" % [fam, v])
				assert_true(float(tl[&"hit"]) <= tr_.hitstop_cap_ms() / FxKit.MS + EPS, "%s %s hit-stop" % [fam, v])
				var sum: float = 0.0
				for ph in FxFamilyPlayer.PHASES:
					sum += float(tl[ph])
				assert_almost_eq(sum, total, EPS)
	# a shorter budget the caller gives squeezes it
	Motion.set_speed(1.0)
	var tl2: Dictionary = FxFamilyPlayer.timeline(FxPanelDrop.options().option(&"A"), 0.1)
	assert_almost_eq(float(tl2[&"total"]), 0.1, EPS)


func test_shakes_held_to_the_tier() -> void:
	for v in FxFamilyOptions.VARIANTS:
		var o: FxEventData = FxMomentOutcome.options().option(v)
		var tr_: FxTierData = FxKit.config().tier(o.tier)
		var tl: Dictionary = FxFamilyPlayer.timeline(o)
		var peak: float = 0.0
		for k in STEPS + 1:
			var at: float = float(tl[&"total"]) * k / STEPS
			peak = maxf(peak, FxMomentOutcome.shake_for(o, tl, 4, at).length())
			assert_eq(FxMomentOutcome.shake_for(o, tl, 4, at), FxMomentOutcome.shake_for(o, tl, 4, at))
		assert_true(peak <= tr_.shake_cap_px() * sqrt(2.0) + EPS, "moment %s shake %.2f" % [v, peak])
		assert_eq(FxMomentOutcome.shake_for(o, tl, 4, 0.0), Vector2.ZERO, "no shake before the contact")
		for kind in FxMomentOutcome.debris(o):
			assert_true(int(FxMomentOutcome.debris(o)[kind]) <= tr_.debris_max)
	var b: FxEventData = FxPanelDrop.options().option(&"B")
	var tlb: Dictionary = FxFamilyPlayer.timeline(b)
	for k in STEPS + 1:
		var p: Dictionary = FxPanelDrop.pose(b, &"B", 2, tlb, float(tlb[&"total"]) * k / STEPS * 0.999, Vector2(300, 100), 1.0)
		if float(k) / STEPS > 0.7:
			assert_true(absf((p["off"] as Vector2).x) <= FxKit.config().tier(b.tier).shake_cap_px() + EPS)


func test_panel_drop_seeded_and_lands_at_rest() -> void:
	var sz := Vector2(320, 120)
	for v in FxFamilyOptions.VARIANTS:
		var o: FxEventData = FxPanelDrop.options().option(v)
		var tl: Dictionary = FxFamilyPlayer.timeline(o)
		var total: float = float(tl[&"total"])
		var mid: float = total * 0.5
		assert_eq(FxPanelDrop.pose(o, v, 7, tl, mid, sz), FxPanelDrop.pose(o, v, 7, tl, mid, sz), "%s same seed" % v)
		var end: Dictionary = FxPanelDrop.pose(o, v, 7, tl, total, sz)
		assert_eq(end["off"], Vector2.ZERO, "%s at rest" % v)
		assert_eq(float(end["rot"]), 0.0)
		var start: Dictionary = FxPanelDrop.pose(o, v, 7, tl, 0.0, sz, 1.0)
		assert_ne(start["off"], Vector2.ZERO, "%s comes from somewhere" % v)
	# another seed, another tilt (A) and swing (C)
	for v in [&"A", &"C"]:
		var o2: FxEventData = FxPanelDrop.options().option(v)
		var tl3: Dictionary = FxFamilyPlayer.timeline(o2)
		var at: float = float(tl3[&"total"]) * 0.6
		var differs: bool = false
		for sd in range(1, 8):
			if FxPanelDrop.pose(o2, v, sd, tl3, at, sz) != FxPanelDrop.pose(o2, v, 0, tl3, at, sz):
				differs = true
		assert_true(differs, "%s varies by seed" % v)
	assert_eq(FxPanelDrop.side_of({"side": -3}), -1.0)
	assert_eq(FxPanelDrop.side_of({"seed": 5}), FxPanelDrop.side_of({"seed": 5}))


func test_notebook_slides_parks_flips_and_closes_backwards() -> void:
	var park := Rect2(370, 510, 540, 576)
	var spread := Rect2(100, 72, 1080, 576)
	var half := Rect2(640, 72, 540, 576)
	for v in FxFamilyOptions.VARIANTS:
		var o: FxEventData = FxNotebookOpen.options().option(v)
		var tl: Dictionary = FxFamilyPlayer.timeline(o, -1.0, FxNotebookOpen.BEATS)
		var total: float = float(tl[&"total"])
		var p0: Dictionary = FxNotebookOpen.pose(o, v, tl, 0.0, park, spread)
		assert_eq(p0["book"], park, "%s starts parked" % v)
		assert_eq(float(p0["angle"]), 0.0)
		# the slide: straight up, by reach_px
		var slid: Dictionary = FxNotebookOpen.pose(o, v, tl, float(tl[&"ant"]) + EPS, park, spread)
		assert_almost_eq((slid["book"] as Rect2).position.y, park.position.y - o.reach_px, 0.5, "%s slid up" % v)
		assert_eq((slid["book"] as Rect2).position.x, park.position.x)
		assert_eq(float(slid["angle"]), 0.0, "%s parked, still closed" % v)
		var pe: Dictionary = FxNotebookOpen.pose(o, v, tl, total, park, spread)
		if v == &"B":
			assert_eq((pe["book"] as Rect2).get_center(), spread.get_center(), "B: one page, centred")
			assert_almost_eq(float(pe["angle"]), TAU, EPS)
		else:
			assert_eq(pe["book"], half, "%s: the splay's right-hand page" % v)
			assert_almost_eq(float(pe["angle"]), PI, EPS)
		# close = open backwards
		for k in STEPS + 1:
			var at: float = total * k / STEPS
			assert_eq(FxNotebookOpen.pose(o, v, tl, at, park, spread, true), FxNotebookOpen.pose(o, v, tl, total - at, park, spread))
		var angle_ok: bool = true
		for k in STEPS + 1:
			var a: float = float(FxNotebookOpen.pose(o, v, tl, total * k / STEPS, park, spread)["angle"])
			angle_ok = angle_ok and a >= -EPS and a <= TAU + EPS
		assert_true(angle_ok, "%s cover angle in range" % v)


func test_headless_gives_no_player() -> void:
	var host: Control = add_child_autofree(Control.new())
	var tgt: Control = Control.new()
	host.add_child(tgt)
	assert_null(FxPanelDrop.play(host, {"target": tgt}))
	assert_null(FxNotebookOpen.play(host, {"cover": PlaceholderTexture2D.new()}))
	assert_null(FxMomentOutcome.play(host, {"word": "HELD"}))
	assert_true(FxMomentOutcome.played_on(host), "the screen had its Moment (its end state)")


func test_moment_once_per_screen() -> void:
	Motion.force_live = true
	var host: Control = add_child_autofree(Control.new())
	host.size = Vector2(1280, 720)
	var p: FxMomentOutcome = FxMomentOutcome.play(host, {"word": "HELD", "seed": 1})
	assert_not_null(p)
	assert_null(FxMomentOutcome.play(host, {"word": "LOST", "seed": 2}), "a second Moment on the same screen is refused")
	p.complete_motion()
	FxMomentOutcome.clear_screen(host)
	var p2: FxMomentOutcome = FxMomentOutcome.play(host, {"word": "LOST", "seed": 2}, &"C")
	assert_not_null(p2, "a new screen may have its Moment")
	p2.complete_motion()


func test_skip_puts_the_piece_and_the_shake_home() -> void:
	Motion.force_live = true
	var host: Control = add_child_autofree(Control.new())
	host.size = Vector2(1280, 720)
	var tgt := Control.new()
	tgt.size = Vector2(300, 100)
	tgt.position = Vector2(200, 300)
	tgt.rotation_degrees = 2.0
	host.add_child(tgt)
	for v in FxFamilyOptions.VARIANTS:
		var p: FxPanelDrop = FxPanelDrop.play(host, {"target": tgt, "seed": 3, "side": 1}, v)
		assert_not_null(p, String(v))
		p.seek(0.0)
		assert_ne(tgt.position, Vector2(200, 300), "%s moved off its rest" % v)
		assert_true(p.motion_running())
		p.complete_motion()
		assert_eq(tgt.position, Vector2(200, 300), "%s back at rest" % v)
		assert_almost_eq(tgt.rotation_degrees, 2.0, EPS)
		assert_eq(tgt.scale, Vector2.ONE)
		assert_eq(tgt.pivot_offset, Vector2.ZERO)
	var shaken := Control.new()
	shaken.position = Vector2(5, 6)
	host.add_child(shaken)
	var m: FxMomentOutcome = FxMomentOutcome.play(host, {"word": "HELD", "seed": 4, "shake": shaken}, &"A")
	m.seek(float(m.times[&"ant"]) + float(m.times[&"hit"]) * 0.5)
	assert_ne(shaken.position, Vector2(5, 6), "the Moment shakes the screen")
	m.complete_motion()
	assert_eq(shaken.position, Vector2(5, 6), "the shaken node goes home")
	var nb: FxNotebookOpen = FxNotebookOpen.play(host, {"cover": PlaceholderTexture2D.new(), "park": Rect2(0, 600, 200, 300),
		"spread": Rect2(0, 0, 400, 300)}, &"C")
	assert_not_null(nb)
	assert_true(nb.motion_running())
	nb.complete_motion()
	assert_false(nb.motion_running())
