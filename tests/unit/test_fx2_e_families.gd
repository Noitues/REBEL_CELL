extends GutTest
## FX3-E (ART-FX1): the finalized batch E families panel_drop, notebook_open and moment_outcome. The default is the
## winner and every event is configured, fits its budget at any speed and its tier's caps (length, hit-stop, shake,
## debris); the same seed poses the same and another seed differs; the notebook slides up, parks and flips (close is the
## same backwards); the Moment is once per screen; glass panels get no drop; headless gives no player; one skip puts the
## real piece and the shaken node back.

const EPS := 0.0001
const STEPS := 48
## Marks that sit on the piece (shadow, tape, the owner's colour) are not debris.
const MARKS: Array[StringName] = [&"shadow", &"tape", &"slide", &"unfold", &"pop", &"twos", &"flicker", &"glass", &"park", &"spine", &"owner", &"soak"]
const PANEL_EVENTS: Array[StringName] = [&"toast_note", &"hq_result_toast", &"menu_toggle", &"menu_open", &"map_door", &"work_order_unfold",
	&"rows_rise_in", &"map_beacon_pop", &"sign_warmup", &"glass_panel"]
const BOOK_EVENTS: Array[StringName] = [&"roster", &"slap_stack", &"archive_door", &"page_turn", &"archive_tab", &"sheet_back", &"table"]
const MOMENT_EVENTS: Array[StringName] = [&"combat_loss", &"raid_held", &"raid_lost", &"level_up", &"campaign_end"]


func after_each() -> void:
	Motion.force_live = false
	Motion.set_speed(1.0)


func _sets() -> Dictionary:
	return {&"panel_drop": FxPanelDrop.options(), &"notebook_open": FxNotebookOpen.options(), &"moment_outcome": FxMomentOutcome.options()}


func _beats(o: FxEventData) -> int:
	return FxNotebookOpen.beats_of(o) if o.budget_motion == &"page_flip" else 1


func test_default_is_the_winner_and_every_event_is_configured() -> void:
	var want: Dictionary = {&"panel_drop": PANEL_EVENTS, &"notebook_open": BOOK_EVENTS, &"moment_outcome": MOMENT_EVENTS}
	var sets: Dictionary = _sets()
	for fam in sets:
		var s: FxFamilyData = sets[fam]
		assert_not_null(s, String(fam))
		assert_eq(s.family, fam)
		assert_eq(s.variant, &"A", "%s: the winner is the default" % fam)
		assert_eq(s.event_names().slice(1), want[fam], "%s events (after the default)" % fam)
		var all: Array = [s.event_for()]
		for id in s.event_ids():
			all.append(s.event_or_default(id))
			assert_eq(s.event_or_default(id).id, id, "by full id")
		assert_eq(s.event_or_default(&"nope"), s.event_for(), "an unlisted event plays the default")
		for o in all:
			var tr_: FxTierData = FxKit.config().tier(o.tier)
			assert_not_null(tr_, "%s %s tier" % [fam, o.id])
			assert_true(Motion.has(o.budget_motion), "%s %s budget %s" % [fam, o.id, o.budget_motion])
			for d in o.effects:
				if not MARKS.has(d.kind):
					assert_true(d.count <= tr_.debris_max, "%s %s %s debris %d <= %d" % [fam, o.id, d.kind, d.count, tr_.debris_max])
	# only the Moment may cover the screen
	for id in MOMENT_EVENTS:
		assert_true(FxKit.config().tier(FxMomentOutcome.options().event_or_default(id).tier).screen_wide(), String(id))
	for id in PANEL_EVENTS:
		assert_false(FxKit.config().tier(FxPanelDrop.options().event_or_default(id).tier).screen_wide(), String(id))


func test_budget_and_caps_held_at_every_speed() -> void:
	var sets: Dictionary = _sets()
	for speed in [1.0, 2.0, 4.0]:
		Motion.set_speed(speed)
		for fam in sets:
			var s: FxFamilyData = sets[fam]
			for o in s.events.duplicate():
				var tr_: FxTierData = FxKit.config().tier(o.tier)
				var tl: Dictionary = FxFamPrims.timeline(o, -1.0, _beats(o))
				var total: float = float(tl[&"total"])
				assert_gt(total, 0.0, "%s %s" % [fam, o.id])
				assert_true(total <= Motion.seconds(o.budget_motion) + EPS, "%s %s %.3f in budget at x%.1f" % [fam, o.id, total, speed])
				assert_true(total <= tr_.length_cap_ms() * _beats(o) / FxKit.MS + EPS, "%s %s tier length" % [fam, o.id])
				assert_true(float(tl[&"hit"]) <= tr_.hitstop_cap_ms() / FxKit.MS + EPS, "%s %s hit-stop" % [fam, o.id])
				var sum: float = 0.0
				for ph in FxFamPrims.PHASES:
					sum += float(tl[ph])
				assert_almost_eq(sum, total, EPS)
	Motion.set_speed(1.0)
	# the outcome Moments are clear after 1.0 s (the map shows again), the campaign end inside the tier's 1.2 s
	for id in [&"combat_loss", &"raid_held", &"raid_lost"]:
		var o: FxEventData = FxMomentOutcome.options().event_or_default(id)
		assert_true(float(FxFamPrims.timeline(o)[&"total"]) <= 1.0 + EPS, "%s clear after 1.0 s" % id)
	var tl2: Dictionary = FxFamPrims.timeline(FxPanelDrop.options().event_or_default(&"map_door"), 0.1)
	assert_almost_eq(float(tl2[&"total"]), 0.1, EPS)


func test_moment_shakes_held_to_the_tier() -> void:
	for id in MOMENT_EVENTS:
		var o: FxEventData = FxMomentOutcome.options().event_or_default(id)
		var tr_: FxTierData = FxKit.config().tier(o.tier)
		var tl: Dictionary = FxFamPrims.timeline(o)
		var peak: float = 0.0
		for k in STEPS + 1:
			var at: float = float(tl[&"total"]) * k / STEPS
			peak = maxf(peak, FxMomentOutcome.shake_for(o, tl, 4, at).length())
			assert_eq(FxMomentOutcome.shake_for(o, tl, 4, at), FxMomentOutcome.shake_for(o, tl, 4, at))
		assert_true(peak <= tr_.shake_cap_px() * sqrt(2.0) + EPS, "moment %s shake %.2f" % [id, peak])
		assert_eq(FxMomentOutcome.shake_for(o, tl, 4, 0.0), Vector2.ZERO, "no shake before the contact")
		for kind in FxMomentOutcome.debris(o):
			assert_true(int(FxMomentOutcome.debris(o)[kind]) <= tr_.debris_max)


func test_moment_owner_colour() -> void:
	var o: FxEventData = FxMomentOutcome.options().event_or_default(&"combat_loss")
	var c: Color = FxMomentOutcome.color_of(o)
	assert_true(c.is_equal_approx(Palette.CELL_PINK), "the loss is magenta")
	# FX5 round 2: the outcome reads at a glance: held green, lost red (the designer's exception to "no new red")
	var want: Dictionary = {&"raid_held": Palette.GAIN, &"raid_lost": Palette.HARM}
	for ev in [&"raid_held", &"raid_lost"]:
		var ro: FxEventData = FxMomentOutcome.options().event_or_default(ev)
		assert_true(FxMomentOutcome.color_of(ro).is_equal_approx(want[ev]), "FX5 round 2: green held, red lost")
		assert_not_null(FxFamilyData.part(ro, &"holo"), "FX5: the corp's holo print")
		assert_null(FxFamilyData.part(ro, &"drip"), "FX5: no spray-paint drips")
	assert_eq(FxMomentOutcome.color_of(o, {"color": Color.RED}), Color.RED, "a corp's colour wins")


func test_panel_drop_seeded_and_lands_at_rest() -> void:
	var sz := Vector2(320, 120)
	for id in PANEL_EVENTS:
		if id == &"glass_panel":
			continue
		var o: FxEventData = FxPanelDrop.options().event_or_default(id)
		var tl: Dictionary = FxFamPrims.timeline(o)
		var total: float = float(tl[&"total"])
		var mid: float = total * 0.5
		assert_eq(FxPanelDrop.pose(o, 7, tl, mid, sz), FxPanelDrop.pose(o, 7, tl, mid, sz), "%s same seed" % id)
		var end: Dictionary = FxPanelDrop.pose(o, 7, tl, total, sz)
		assert_eq(end["off"], Vector2.ZERO, "%s at rest" % id)
		assert_eq(float(end["rot"]), 0.0)
		assert_eq(end["scale"], Vector2.ONE)
		assert_eq(float(end["alpha"]), 1.0)
		var start: Dictionary = FxPanelDrop.pose(o, 7, tl, 0.0, sz, 1.0)
		var moved: bool = start["off"] != Vector2.ZERO or start["scale"] != Vector2.ONE or float(start["alpha"]) < 1.0
		assert_true(moved, "%s comes from somewhere" % id)
	# the tape drop's tilt is seeded
	var od: FxEventData = FxPanelDrop.options().event_or_default(&"map_door")
	var tl3: Dictionary = FxFamPrims.timeline(od)
	var at: float = float(tl3[&"total"]) * 0.6
	var differs: bool = false
	for sd in range(1, 8):
		if FxPanelDrop.pose(od, sd, tl3, at, sz) != FxPanelDrop.pose(od, 0, tl3, at, sz):
			differs = true
	assert_true(differs, "the tape drop varies by seed")
	assert_eq(FxPanelDrop.side_of({"side": -3}), -1.0)
	assert_eq(FxPanelDrop.side_of({"seed": 5}), FxPanelDrop.side_of({"seed": 5}))
	# the row rise moves on the tier's drawn frames (a few distinct positions), the slide stays level
	var rr: FxEventData = FxPanelDrop.options().event_or_default(&"rows_rise_in")
	var tlr: Dictionary = FxFamPrims.timeline(rr)
	var seen: Dictionary = {}
	var t0: float = FxFamPrims.phase_start(tlr, 2)
	for k in STEPS:
		seen[FxPanelDrop.pose(rr, 1, tlr, t0 + float(tlr[&"imp"]) * k / STEPS, sz)["off"]] = true
	assert_true(seen.size() <= 12, "rows rise on twos (%d positions)" % seen.size())
	var mo: FxEventData = FxPanelDrop.options().event_or_default(&"menu_open")
	var tlm: Dictionary = FxFamPrims.timeline(mo)
	assert_eq((FxPanelDrop.pose(mo, 1, tlm, 0.0, sz, -1.0)["off"] as Vector2).y, 0.0, "menu_open slides in level")


func test_glass_panels_get_no_drop() -> void:
	Motion.force_live = true
	var host: Control = add_child_autofree(Control.new())
	var tgt := Control.new()
	tgt.size = Vector2(300, 100)
	host.add_child(tgt)
	assert_null(FxPanelDrop.play(host, {"target": tgt}, &"glass_panel"), "the glass event keeps glass_panel_enter")
	assert_null(FxPanelDrop.play(host, {"target": tgt, "surface": &"glass"}, &"map_door"), "a glass surface gets no tape")
	var p: FxPanelDrop = FxPanelDrop.play(host, {"target": tgt, "surface": &"kraft"}, &"map_door")
	assert_not_null(p, "a kraft slip does")
	p.complete_motion()


func test_notebook_slides_parks_flips_and_closes_backwards() -> void:
	var park := Rect2(370, 510, 540, 576)
	var spread := Rect2(100, 72, 1080, 576)
	var half := Rect2(640, 72, 540, 576)
	for id in [&"roster", &"slap_stack", &"archive_door"]:
		var o: FxEventData = FxNotebookOpen.options().event_or_default(id)
		assert_eq(FxNotebookOpen.beats_of(o), 2)
		var tl: Dictionary = FxFamPrims.timeline(o, -1.0, 2)
		var total: float = float(tl[&"total"])
		var p0: Dictionary = FxNotebookOpen.pose(o, tl, 0.0, park, spread)
		assert_eq(p0["book"], park, "%s starts parked" % id)
		assert_eq(float(p0["angle"]), 0.0)
		# the slide: straight up, by reach_px
		var slid: Dictionary = FxNotebookOpen.pose(o, tl, float(tl[&"ant"]) + EPS, park, spread)
		assert_almost_eq((slid["book"] as Rect2).position.y, park.position.y - o.reach_px, 0.5, "%s slid up" % id)
		assert_eq((slid["book"] as Rect2).position.x, park.position.x)
		assert_eq(float(slid["angle"]), 0.0, "%s parked, still closed" % id)
		# the park holds (60 ms of the flip) before the cover moves
		var held: Dictionary = FxNotebookOpen.pose(o, tl, float(tl[&"ant"]) + 0.03, park, spread)
		assert_eq(float(held["angle"]), 0.0, "%s parked for its hold" % id)
		var pe: Dictionary = FxNotebookOpen.pose(o, tl, total, park, spread)
		assert_eq(pe["book"], half, "%s: the splay's right-hand page" % id)
		assert_almost_eq(float(pe["angle"]), PI, EPS)
	for id in [&"roster", &"slap_stack", &"archive_door"]:
		var o2: FxEventData = FxNotebookOpen.options().event_or_default(id)
		var tl2: Dictionary = FxFamPrims.timeline(o2, -1.0, FxNotebookOpen.beats_of(o2))
		var total2: float = float(tl2[&"total"])
		# close = open backwards
		for k in STEPS + 1:
			var at: float = total2 * k / STEPS
			assert_eq(FxNotebookOpen.pose(o2, tl2, at, park, spread, true), FxNotebookOpen.pose(o2, tl2, total2 - at, park, spread))
		var angle_ok: bool = true
		var spine_seen: bool = false
		for k in STEPS + 1:
			var ps: Dictionary = FxNotebookOpen.pose(o2, tl2, total2 * k / STEPS, park, spread)
			angle_ok = angle_ok and float(ps["angle"]) >= -EPS and float(ps["angle"]) <= PI + EPS
			spine_seen = spine_seen or float(ps["spine"]) > 0.0
		assert_true(angle_ok, "%s cover angle in range" % id)
		assert_true(spine_seen, "%s holds the spine's shadow before the spread lights" % id)
	# a page turn has no slide
	var pt: FxEventData = FxNotebookOpen.options().event_or_default(&"page_turn")
	assert_eq(FxNotebookOpen.beats_of(pt), 1)
	assert_eq(float(FxFamPrims.timeline(pt, -1.0, 1)[&"ant"]), 0.0)
	# the landing settles once, and the spine flecks show only there
	var o3: FxEventData = FxNotebookOpen.options().event_or_default(&"roster")
	var tl3: Dictionary = FxFamPrims.timeline(o3, -1.0, 2)
	var mid_set: float = FxFamPrims.phase_start(tl3, 3) + float(tl3[&"set"]) * 0.5
	var ps2: Dictionary = FxNotebookOpen.pose(o3, tl3, mid_set, park, spread)
	assert_gt((ps2["book"] as Rect2).position.y, half.position.y, "the landing sinks a little")
	assert_gt(float(ps2["fleck"]), 0.0)
	assert_eq(float(FxNotebookOpen.pose(o3, tl3, FxFamPrims.phase_start(tl3, 2) + 0.01, park, spread)["fleck"]), 0.0)


## FX5-3 (notes #126-#128): the page turns LEFT and RIGHT on the splayed spread: the sheet starts lying on the page it
## turns (right of the spine for a left turn), lifts and bends (its free edge leading, then trailing), and lands flat on
## the other page; a right turn is the left one mirrored; no turn has a slide or flecks.
func test_page_turns_left_and_right() -> void:
	var w: float = 520.0
	var gap: float = 8.0
	for id in [&"page_turn", &"archive_tab", &"sheet_back"]:
		var o: FxEventData = FxNotebookOpen.options().event_or_default(id)
		assert_true(FxNotebookOpen.is_turn(o), "%s is a page turn" % id)
		assert_eq(FxNotebookOpen.beats_of(o), 1)
		assert_null(FxFamilyData.part(o, &"fleck"), "%s: no flecks (no paper reaction)" % id)
		var tl: Dictionary = FxFamPrims.timeline(o, -1.0, 1)
		var total: float = float(tl[&"total"])
		assert_eq(float(tl[&"ant"]), 0.0, "%s has no slide" % id)
		for dir in [-1, 1]:
			var side: float = -float(dir)
			var t0: Dictionary = FxNotebookOpen.turn(o, tl, 0.0, gap, w, dir)
			var t1: Dictionary = FxNotebookOpen.turn(o, tl, total, gap, w, dir)
			for row in (t0["nodes"] as Array):
				var r: PackedVector3Array = row
				assert_almost_eq(r[0].x, side * gap, EPS, "%s %d starts at the spine" % [id, dir])
				assert_almost_eq(r[r.size() - 1].x, side * (gap + w), 0.01, "%s %d starts flat on its page" % [id, dir])
				assert_almost_eq(r[r.size() - 1].z, 0.0, 0.01)
			for row in (t1["nodes"] as Array):
				var r: PackedVector3Array = row
				assert_almost_eq(r[r.size() - 1].x, -side * (gap + w), 0.01, "%s %d lands flat on the other page" % [id, dir])
				assert_almost_eq(r[r.size() - 1].z, 0.0, 0.01)
			# the middle of the turn: up off the page, over the spine's line
			var mid: Dictionary = FxNotebookOpen.turn(o, tl, float(tl[&"imp"]) * 0.5, gap, w, dir)
			var mr: PackedVector3Array = (mid["nodes"] as Array)[FxNotebookOpen.TURN_ROWS / 2]
			assert_gt(mr[mr.size() - 1].z, w * 0.5, "%s %d stands up mid-turn" % [id, dir])
			# lifting: the free edge leads the spine (bent); falling: it trails
			var e_up: Dictionary = FxNotebookOpen.turn(o, tl, float(tl[&"imp"]) * 0.3, gap, w, dir)
			var e_dn: Dictionary = FxNotebookOpen.turn(o, tl, float(tl[&"imp"]) * 0.75, gap, w, dir)
			var au: PackedFloat32Array = (e_up["angles"] as Array)[FxNotebookOpen.TURN_ROWS / 2]
			var ad: PackedFloat32Array = (e_dn["angles"] as Array)[FxNotebookOpen.TURN_ROWS / 2]
			assert_gt(au[au.size() - 1], au[0], "%s %d: the free edge leads while it lifts" % [id, dir])
			assert_lt(ad[ad.size() - 1], ad[0], "%s %d: the free edge trails while it falls" % [id, dir])
			# the corner the hand takes (bottom) leads the top
			var top_a: float = ((e_up["angles"] as Array)[0] as PackedFloat32Array)[FxNotebookOpen.TURN_COLS]
			var bot_a: float = ((e_up["angles"] as Array)[FxNotebookOpen.TURN_ROWS] as PackedFloat32Array)[FxNotebookOpen.TURN_COLS]
			assert_gt(bot_a, top_a, "%s %d: the bottom corner leads" % [id, dir])
		# right = left mirrored, at every step
		for k in STEPS + 1:
			var at: float = total * k / STEPS
			var l: Array = FxNotebookOpen.turn(o, tl, at, gap, w, -1)["nodes"]
			var rr: Array = FxNotebookOpen.turn(o, tl, at, gap, w, 1)["nodes"]
			var same: bool = true
			for i in l.size():
				for j in (l[i] as PackedVector3Array).size():
					var a: Vector3 = (l[i] as PackedVector3Array)[j]
					var b: Vector3 = (rr[i] as PackedVector3Array)[j]
					same = same and is_equal_approx(a.x, -b.x) and is_equal_approx(a.z, b.z)
			assert_true(same, "%s: the right turn mirrors the left at %.3f s" % [id, at])
	# pages of two widths: the sheet leaves its own page and lands exactly on the other
	var pt2: FxEventData = FxNotebookOpen.options().event_or_default(&"page_turn")
	var tl2: Dictionary = FxFamPrims.timeline(pt2, -1.0, 1)
	var a0: PackedVector3Array = (FxNotebookOpen.turn(pt2, tl2, 0.0, gap, w, -1, w - 60.0, gap + 4.0)["nodes"] as Array)[0]
	var a1: PackedVector3Array = (FxNotebookOpen.turn(pt2, tl2, float(tl2[&"total"]), gap, w, -1, w - 60.0, gap + 4.0)["nodes"] as Array)[0]
	assert_almost_eq(a0[a0.size() - 1].x, gap + w, 0.01)
	assert_almost_eq(a1[0].x, -(gap + 4.0), 0.01)
	assert_almost_eq(a1[a1.size() - 1].x, -(gap + 4.0 + w - 60.0), 0.01)
	# the books still open with their slide
	assert_false(FxNotebookOpen.is_turn(FxNotebookOpen.options().event_or_default(&"roster")))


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
	var p: FxMomentOutcome = FxMomentOutcome.play(host, {"word": "HELD", "seed": 1}, &"raid_held")
	assert_not_null(p)
	assert_null(FxMomentOutcome.play(host, {"word": "LOST", "seed": 2}), "a second Moment on the same screen is refused")
	p.complete_motion()
	FxMomentOutcome.clear_screen(host)
	var p2: FxMomentOutcome = FxMomentOutcome.play(host, {"word": "LOST", "seed": 2}, &"raid_lost")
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
	for id in PANEL_EVENTS:
		if id == &"glass_panel":
			continue
		var p: FxPanelDrop = FxPanelDrop.play(host, {"target": tgt, "seed": 3, "side": 1}, id)
		assert_not_null(p, String(id))
		p.seek(0.0)
		assert_true(p.motion_running())
		p.complete_motion()
		assert_eq(tgt.position, Vector2(200, 300), "%s back at rest" % id)
		assert_almost_eq(tgt.rotation_degrees, 2.0, EPS)
		assert_eq(tgt.scale, Vector2.ONE)
		assert_eq(tgt.pivot_offset, Vector2.ZERO)
		assert_eq(tgt.modulate.a, 1.0)
	var shaken := Control.new()
	shaken.position = Vector2(5, 6)
	host.add_child(shaken)
	var m: FxMomentOutcome = FxMomentOutcome.play(host, {"word": "HELD", "seed": 4, "shake": shaken}, &"raid_held")
	m.seek(float(m.times[&"ant"]) + float(m.times[&"hit"]) * 0.5)
	assert_ne(shaken.position, Vector2(5, 6), "the Moment shakes the screen")
	m.complete_motion()
	assert_eq(shaken.position, Vector2(5, 6), "the shaken node goes home")
	var nb: FxNotebookOpen = FxNotebookOpen.play(host, {"cover": PlaceholderTexture2D.new(), "park": Rect2(0, 600, 200, 300),
		"spread": Rect2(0, 0, 400, 300)}, &"roster")
	assert_not_null(nb)
	assert_true(nb.motion_running())
	nb.complete_motion()
	assert_false(nb.motion_running())
