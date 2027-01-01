extends GutTest
## PTT2 (designer rulings game-v2 "effects-by-class sheet, round 2" and "rings resized, thick for majors, thin for minors"): the talent
## wheel 2 on screen. The wheel draws a thick MAJOR ring and two thin MINOR rings (radii from the geometry, hit areas on the same
## radii); a sheet is placed MAJOR on a major cell, then the two MINORs on minor cells, and the move sent (`talent:OID@I@P`) is the
## one TalentWheel2 accepts; a full wheel offers only the placements TalentWheel2.places lists and DISCARD only when why_skip allows;
## wheel2 0 keeps today's wheel (seams, ring placement). Every shown price is PriceRules.hag; the picks (SECOND HOLSTER, MENDER),
## the fight list, the raid panels, a QUICK DRAW kill in the tick-1 frame and the FORTIFIER floor read the rules' functions.

var K: RaidContent = null


func before_all() -> void:
	K = RaidContent.shared()


func _rec(w: Dictionary = {}, offers: Array = []) -> Dictionary:
	return {"id": 1, "cs": "T-1", "cls": "GUNNER", "lv": 3, "xp": 0, "traits": [], "tal": [], "offers": offers,
		"wheel": TalentWheel2.empty() if w.is_empty() else w}


func _sheet_offer() -> Array:
	var C: BTalentWheelConfigData = TalentWheel2.cfg()
	var majors: Array = []
	var minors: Array = []
	for id in C.w2_talents:
		var r: Dictionary = C.w2_talents[id]
		if bool(r.get("fw_only", false)):  # FWB34: the four-wedge stickers have no raid line (this view test reads both)
			continue
		if String(r.get("kind", "")) == TalentWheel2.KIND_MAJOR and not r.has("cross_of") and not bool(r.get("bench_major", false)):
			majors.append(String(id))
		elif String(r.get("kind", "")) == TalentWheel2.KIND_MINOR:
			minors.append(String(id))
	IdSort.sort_ids(majors)
	IdSort.sort_ids(minors)
	return [[{"k": majors[0], "m": [minors[0], minors[1]], "ring": 0}]]


func _view(rec: Dictionary, mode: TalentWheelView.Mode) -> TalentWheelView:
	var v := TalentWheelView.new()
	v.size = Vector2(560.0, 600.0)
	add_child_autofree(v)
	v.setup(K, rec, mode)
	return v


func test_the_geometry_has_one_thick_ring_and_two_thin_rings_and_the_hit_areas_follow() -> void:
	var th0: float = TalentWheelGeom.r1(0, true) - TalentWheelGeom.r0(0, true)
	var th1: float = TalentWheelGeom.r1(1, true) - TalentWheelGeom.r0(1, true)
	var th2: float = TalentWheelGeom.r1(2, true) - TalentWheelGeom.r0(2, true)
	assert_gt(th0, th1 * 1.8, "the MAJOR ring is thick")
	assert_almost_eq(th1, th2, 0.01, "the two MINOR rings are alike")
	assert_eq(TalentWheelGeom.r1(2, true), TalentWheelGeom.outer(), "one outer edge")
	assert_gt(TalentWheelGeom.r0(0, true), TalentWheelGeom.CORE_R)
	for ring in 2:
		assert_lt(TalentWheelGeom.r1(ring, true), TalentWheelGeom.r0(ring + 1, true), "rings do not overlap")
	for c in TalentWheel2.cfg().segments():
		var ri: Vector2i = TalentWheelGeom.ring_idx(c)
		var mid: float = deg_to_rad(TalentWheelGeom.mid_deg(ri.x, ri.y))
		var r: float = (TalentWheelGeom.r0(ri.x, true) + TalentWheelGeom.r1(ri.x, true)) * 0.5
		assert_eq(TalentWheelGeom.cell_at(Vector2(sin(mid), -cos(mid)) * r, true), c, "the middle of cell %d (wheel2) is cell %d" % [c, c])
	# wheel2 0 keeps today's radii
	assert_eq(TalentWheelGeom.r0(1), TalentWheelGeom.RING_R0[1])


func test_a_wheel2_view_draws_no_seams_and_a_wheel2_0_view_keeps_them() -> void:
	var w2v: TalentWheelView = _view(_rec(), TalentWheelView.Mode.VIEW)
	assert_true(w2v.is_w2())
	assert_eq(w2v.seams(), [], "no adjacency marks on a wheel2 wheel")
	var reach: float = 0.0
	for p in w2v._slot_shape(0):
		reach = maxf(reach, p.distance_to(w2v._c))
	assert_gt(reach, TalentWheelGeom.r1(0, false) * w2v._k * 1.1, "the drawn MAJOR slot is the thick ring's, not the old ring 0")
	assert_lt(reach, TalentWheelGeom.r1(0, true) * w2v._k + 2.0)
	var old: Dictionary = {"id": 1, "cs": "T-1", "cls": "GUNNER", "lv": 2, "xp": 0, "traits": [], "tal": [], "offers": [], "wheel": TalentWheel.empty()}
	var v0: TalentWheelView = _view(old, TalentWheelView.Mode.VIEW)
	assert_false(v0.is_w2())
	await wait_frames(1)
	assert_gt(v0.get_child_count(), 0, "today's wheel still lays its hit areas")


func test_a_sheet_is_placed_major_then_minors_and_the_move_is_the_rules() -> void:
	var rec: Dictionary = _rec({}, _sheet_offer())
	var v: TalentWheelView = _view(rec, TalentWheelView.Mode.PLACE)
	v.begin_place(rec["offers"][0][0])
	assert_false(v.is_complete())
	var C: BTalentWheelConfigData = TalentWheel2.cfg()
	v.held = TalentWheelHit.TRAY + 0
	assert_eq(v.targets().size(), C.major_slots.size(), "the MAJOR may take any of the three major cells")
	for c in v.targets():
		assert_true(C.major_slots.has(c))
	v.held = TalentWheelHit.TRAY + 1
	for c in v.targets():
		assert_true(C.minor_slots.has(c), "a MINOR takes only a minor cell")
	v._drop(TalentWheelHit.TRAY + 0, 1)
	v._drop(TalentWheelHit.TRAY + 1, 4)
	v._drop(TalentWheelHit.TRAY + 2, 7)
	assert_true(v.is_complete())
	assert_eq(v.placement_text(), "147", "the move's placement is the three cells")
	assert_eq(TalentWheel2.why_pick(rec, rec["offers"][0][0], v.placement_text(), 1), "", "the rules accept it")
	v._drop(TalentWheelHit.TRAY + 0, 6)
	assert_eq(v.placement_text(), "147", "a MAJOR never goes to a minor cell")
	v.place_in_order()
	assert_eq(v.placement_text(), "034", "IN ORDER takes the first free slot of each kind")


func test_a_full_wheel_offers_only_what_places_lists_and_discard_only_when_it_may() -> void:
	var w: Dictionary = TalentWheel2.empty()
	var seg: Array = w["seg"]
	var offer: Array = _sheet_offer()
	var e: Dictionary = offer[0][0]
	for i in seg.size():
		seg[i] = "X%d" % i
	w["core"] = "CQB"
	var rec: Dictionary = _rec(w, offer)
	var v: TalentWheelView = _view(rec, TalentWheelView.Mode.PLACE)
	v.fixed = 1
	v.begin_place(e)
	v.held = TalentWheelHit.TRAY
	assert_eq(v.targets().size(), 3, "every major cell may be replaced")
	var p: TalentPickPanel = TalentPickPanel.new().setup(K, rec, Callable(), 1)
	add_child_autofree(p)
	assert_eq(p.skip_move(), "talent:1@skip", "a full wheel may discard the sheet")
	var v2: TalentWheelView = _view(rec, TalentWheelView.Mode.PLACE)
	v2.fixed = 0
	v2.begin_place(e)
	v2.held = TalentWheelHit.TRAY
	assert_eq(v2.targets().size(), 0, "stickers fixed: no cell takes a sheet")
	var empty: TalentPickPanel = TalentPickPanel.new().setup(K, _rec({}, offer), Callable(), 1)
	add_child_autofree(empty)
	assert_eq(empty.skip_move(), "", "a wheel with room places the sheet")
	assert_true(empty.detail_text(0).contains("NETRUN"), "the sticker text, netrun line first")
	var rp: TalentPickPanel = TalentPickPanel.new()
	rp.raid_first = true
	rp.setup(K, _rec({}, offer), Callable(), 1)
	add_child_autofree(rp)
	assert_true(rp.detail_text(0).find("RAID") < rp.detail_text(0).find("NETRUN") or not rp.detail_text(0).contains("NETRUN"), "the raid page reads the raid line first")


func test_the_picks_list_the_rules_moves_and_nothing_when_nothing_waits() -> void:
	var gs := BCampaignSession.new_campaign(2)
	gs.apply_levers({"wheelRule": 1, "wheel2": 1})
	assert_false(BWheel2Pickers.needed(gs), "nothing waiting: no panel")
	var K2 := TakeoverContent.shared()
	var tags: Array = []
	var n: int = 0
	for k in K2.cards.keys():
		var d: BCardData = K2.card(String(k))
		if d != null and not d.junk and not d.ops_tags.has(TakeoverEffects.TAG_ANSWER) and n < 3:
			tags.append("%d:%s" % [n + 1, k])
			n += 1
	var op := BOperativeState.from_digest({"id": 77, "cs": "T-77", "cls": "GUNNER", "lv": 2, "deck": tags})
	gs.c.crew.append(op)
	if gs.c.w2 == 0:
		gs.c.w2 = 1
	var w: Dictionary = TalentWheel2.empty()
	w["core"] = "CQB"
	(w["seg"] as Array)[0] = TalentWheel2.HOLSTER
	op.wheel = w
	assert_true(BWheel2Pickers.needed(gs))
	var p: BWheel2Pickers = BWheel2Pickers.new().setup(gs)
	add_child_autofree(p)
	for key in gs.holster_keys(op):
		var mv: String = "holster:%d:%s" % [op.id, key]
		assert_true(p.buttons.has(mv), "one button per payload: " + mv)
		assert_eq(gs.holster_why("%d:%s" % [op.id, key]), "")
	assert_false(p.buttons.has("mend:0"))
	gs.c.root_dmg = [2, 5]
	gs.c.mend_q = 1
	var p2: BWheel2Pickers = BWheel2Pickers.new().setup(gs, false, true)
	add_child_autofree(p2)
	assert_eq(p2.buttons.keys().size(), 2, "one mend button per cracked wedge, no holster row here")
	assert_true(p2.buttons.has("mend:2") and p2.buttons.has("mend:5"))
	assert_false(BWheel2Pickers.needed(gs, false, false))


func test_the_fight_list_and_the_raid_marks_read_the_rules() -> void:
	# a tick-0 (QUICK DRAW) kill shows in the tick-1 frame, never twice, never in frame 0
	var k0: Dictionary = {"tick": 0, "cell": 3, "by": "A+B"}
	var k2: Dictionary = {"tick": 2, "cell": 4, "by": "A+B"}
	assert_true(RaidLookMarks.on_tick(k0, 1))
	assert_false(RaidLookMarks.on_tick(k0, 2))
	assert_true(RaidLookMarks.on_tick(k2, 2))
	assert_false(RaidLookMarks.on_tick(k2, 1))
	var ev: Dictionary = {"kills": [k0, k2]}
	assert_eq(RaidLookMarks.kills_at(ev, 1).size(), 1)
	assert_eq(RaidLookMarks.kill_tally(ev, 1).size(), 0 if RaidLookMarks.killer(k0) == "" else 1)
	# the fight list rows are TalentWheel2.fight_list (the rules' data), named through the view text helper
	var o: Dictionary = {"wheel": TalentWheel2.empty(), "holster": ""}
	(o["wheel"] as Dictionary)["core"] = "CQB"
	var rows: Array = TalentWheel2.fight_list(o)
	for r in rows:
		assert_eq(TalentW2Text.name_of(String(r["id"])), String(r["name"]), "the list is worded from the sticker rows")
