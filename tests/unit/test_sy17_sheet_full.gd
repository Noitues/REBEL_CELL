extends GutTest
## SY17 (prototype V59b, ENGINE_ORDER section U; designer 2026-11-30 "GLITCH kept, sheets offered on a full wheel"). Lever sheetFull: a
## sticker sheet is offered when its ring, or the whole wheel, is full (ring (lv + k) % 3 for the first k with no waiting offer, no draw
## picks it; the offer draws on the raid stream with the same calls as an empty-ring offer; at 0 no stream moves). The sheet is placed over
## occupied segments (the old stickers leave for good) or discarded with `talent:OID@skip` (legal only for a ring without an empty
## segment; the whole offer goes). The lever is live only with stickerFixed (legacy sessions pin both at 0). Also: junkGlitch is 1 in the
## game again and the turn-1 exemption of t2Ctr / t2Pro (fight, row 4) is the SY16 test's business.

var K: RaidContent = null


func before_all() -> void:
	K = RaidContent.shared()


func _cfg() -> BTalentWheelConfigData:
	return BTalentWheelConfigData.shipped()


## A level-5 gunner with the core and every ring segment filled with MINORs the class can hold.
func _full_rec(lv: int) -> Dictionary:
	var o: Dictionary = {"id": 1, "cs": "T-1", "cls": "GUNNER", "lv": lv, "xp": 0, "traits": [], "tal": [], "offers": [], "wheel": TalentWheel.empty()}
	var ids: Array = []
	for id in K.talents:
		var key: String = String(id)
		var t: BTalentData = K.talents[id]
		if TalentWheel.tier_of(key, K) == BTalentData.TIER_MINOR and (t.class_id == "" or t.class_id == "GUNNER"):
			ids.append(key)
	IdSort.sort_ids(ids)
	var w: Dictionary = o["wheel"]
	for i in (w["seg"] as Array).size():
		(w["seg"] as Array)[i] = ids[i]
		(o["tal"] as Array).append(ids[i])
	w["core"] = "DMG"
	(o["tal"] as Array).append("DMG")
	return o


func _state(seed: int, sheet_full: int) -> BRaidState:
	var s := BRaidState.new()
	s.lv = K.cfg
	s.sheet_full = sheet_full
	s.gap1129 = 1
	s.d = {"rng": seed, "ops": [], "wpns": [], "result": null}
	return s


func test_target_rotates_with_the_level_and_skips_a_waiting_ring() -> void:
	var rings: int = _cfg().ring_counts.size()
	assert_null(TalentWheel.target(_full_rec(5)), "sheetFull 0: a full wheel offers nothing")
	var seen: Dictionary = {}
	for lv in [2, 3, 4]:
		var o: Dictionary = _full_rec(lv)
		var r: Variant = TalentWheel.target(o, 1)
		assert_eq(int(r), lv % rings, "ring (lv + 0) %% %d" % rings)
		seen[int(r)] = true
		(o["offers"] as Array).append([{"k": "AP", "m": [], "ring": int(r)}])
		assert_eq(int(TalentWheel.target(o, 1)), (lv + 1) % rings, "the first k whose ring has no waiting offer")
	assert_eq(seen.size(), 3, "the ring rotates with the level")


func test_an_empty_ring_is_still_offered_first() -> void:
	var o: Dictionary = _full_rec(5)
	for i in _cfg().ring_counts[1]:
		(o["wheel"]["seg"] as Array)[TalentWheel.cell(1, i)] = ""
	assert_eq(int(TalentWheel.target(o, 1)), 1, "a fully empty ring wins over the rotation")
	assert_eq(int(TalentWheel.target(o, 0)), 1, "and at sheetFull 0 it is the old rule")


func test_the_offer_draws_like_an_empty_ring_offer_and_at_0_moves_no_stream() -> void:
	var o: Dictionary = _full_rec(3)
	var off0: Array = TalentWheel.roll(_state(7, 0), K, o)
	assert_true(off0.is_empty(), "sheetFull 0: nothing offered")
	var s0: BRaidState = _state(7, 0)
	TalentWheel.roll(s0, K, o)
	assert_eq(int(s0.d["rng"]), 7, "sheetFull 0: no stream draw")
	var s1: BRaidState = _state(7, 1)
	var off: Array = TalentWheel.roll(s1, K, o)
	assert_eq(off.size(), _cfg().offer_n, "a full wheel offers offer_n sheets")
	for e in off:
		assert_eq(int(e["ring"]), 3 % _cfg().ring_counts.size(), "every sheet is for the rotated ring")
		assert_eq((e["m"] as Array).size(), _cfg().ring_counts[int(e["ring"])] - 1)
	assert_ne(int(s1.d["rng"]), 7, "the raid stream moved")
	assert_eq(str(TalentWheel.roll(_state(7, 1), K, o)), str(off), "same stream, same offer")
	# the same calls as an empty-ring offer for that ring: a wheel with only that ring empty draws the identical sheets
	var twin: Dictionary = _full_rec(3)
	var ring: int = int(off[0]["ring"])
	for i in _cfg().ring_counts[ring]:
		(twin["wheel"]["seg"] as Array)[TalentWheel.cell(ring, i)] = ""
	var st: BRaidState = _state(7, 0)
	var same: Array = TalentWheel.roll(st, K, twin)
	assert_eq(str(same.map(func(e: Dictionary) -> String: return String(e["k"]))), str(off.map(func(e: Dictionary) -> String: return String(e["k"]))), "same MAJORs")
	assert_eq(int(st.d["rng"]), int(s1.d["rng"]), "the same number of draws")


func test_discard_is_legal_only_for_a_sheet_of_a_full_ring() -> void:
	var o: Dictionary = _full_rec(3)
	assert_false(TalentWheel.why_skip(o, 1).is_empty(), "no offer, nothing to discard")
	(o["offers"] as Array).append(TalentWheel.roll(_state(7, 1), K, o))
	assert_true(TalentWheel.why_skip(o, 1).is_empty(), "a sheet for a full ring may go")
	assert_false(TalentWheel.why_skip(o, 0).is_empty(), "not at sheetFull 0")
	var ring: int = int(o["offers"][0][0]["ring"])
	(o["wheel"]["seg"] as Array)[TalentWheel.cell(ring, 0)] = ""
	assert_false(TalentWheel.why_skip(o, 1).is_empty(), "a ring with room must be placed")
	var sig: Dictionary = _full_rec(3)
	(sig["offers"] as Array).append([{"k": "DMG", "core": true}])
	assert_false(TalentWheel.why_skip(sig, 1).is_empty(), "a signature is never discarded")


func test_place_replaces_and_discard_leaves_the_wheel_alone() -> void:
	var o: Dictionary = _full_rec(2)
	var off: Array = TalentWheel.roll(_state(11, 1), K, o)
	(o["offers"] as Array).append(off)
	var before: Dictionary = (o["wheel"] as Dictionary).duplicate(true)
	var tal: Array = (o["tal"] as Array).duplicate()
	TalentWheel.skip(o)
	assert_true((o["offers"] as Array).is_empty(), "the whole offer went")
	assert_eq(o["wheel"], before, "the wheel is untouched")
	assert_eq(o["tal"], tal, "nothing is paid or refunded")
	(o["offers"] as Array).append(off)
	var e: Dictionary = off[0]
	assert_true(TalentWheel.why_pick(o, e, "").is_empty(), "a sheet names occupied segments")
	var olds: Array = []
	for c in TalentWheel.placement(e, ""):
		olds.append(TalentWheel.at(o["wheel"], int(c)))
	TalentWheel.pick(o, e, "")
	for old in olds:
		if not TalentWheel.stickers(e).has(old):
			assert_false((o["tal"] as Array).has(old), "the replaced sticker %s left for good" % old)
	assert_eq((o["tal"] as Array).size(), tal.size(), "the owned list still matches the wheel")


func test_the_raid_move_skips_and_the_lever_is_live_only_with_sticker_fixed() -> void:
	var s: BRaidState = _state(5, 1)
	var o: Dictionary = _full_rec(3)
	s.d["ops"] = [o]
	(o["offers"] as Array).append(TalentWheel.roll(s, K, o))
	var r: Dictionary = RaidPlan.move(s, K, "talent", "1@skip")
	assert_true(bool(r.get("ok", false)), "talent:1@skip %s" % [r])
	assert_true((o["offers"] as Array).is_empty())
	assert_false(bool(RaidPlan.move(s, K, "talent", "1@skip").get("ok", false)), "nothing left to discard")
	var s0: BRaidState = _state(5, 0)
	var o0: Dictionary = _full_rec(3)
	s0.d["ops"] = [o0]
	(o0["offers"] as Array).append(TalentWheel.roll(_state(5, 1), K, o0))
	assert_false(bool(RaidPlan.move(s0, K, "talent", "1@skip").get("ok", false)), "refused at sheetFull 0")
	var cc := BCampaignConfigData.new()
	cc.sheet_full = 1
	cc.sticker_fixed = 0
	assert_eq(TalentWheel.sheet_full_of(cc), 0, "needs stickerFixed")
	cc.sticker_fixed = 1
	assert_eq(TalentWheel.sheet_full_of(cc), 1)
	assert_eq(s.clone().sheet_full, 1, "a forecast clone keeps the lever")


func test_game_defaults_and_legacy_pins() -> void:
	var g: BCampaignSession = BCampaignSession.new_campaign(2)
	assert_eq(g.cc.sheet_full, 1, "sheetFull 1 is the export's default")
	assert_eq(g.cc.junk_glitch, 1, "junkGlitch 1 is the export's default (GLITCH is back)")
	assert_eq(g.c.junk_glitch, 1, "the session hands its fights junkGlitch 1")
	TakeoverFightConfig.proto_replay = true
	var legacy: BCampaignSession = BCampaignSession.new_campaign(2)
	TakeoverFightConfig.proto_replay = false
	assert_eq(legacy.cc.sheet_full, 0, "a legacy-golden session pins sheetFull 0")
	assert_eq(TalentWheel.sheet_full_of(legacy.cc), 0)
	assert_eq(TakeoverContent.shared().lv("junkGlitch"), 1)


# ------------------------------------------------------------------------------------------------ the tier 2 opening (item 5 of section U)

const INPUTS := "res://tests/fixtures/b_golden_fights/inputs.json"


func _t2_fight(k: TakeoverContent) -> TakeoverState:
	var rows: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string(INPUTS)) as Dictionary)["fights"]
	var keys: Array = rows.keys()
	keys.sort()
	var q := TakeoverFightRequest.from_fixture(rows[keys[0]])
	q.row = 4
	q.node_type = "fight"
	TakeoverResolver.register()
	return TakeoverSetup.new_fight(TakeoverSetup.fight_config(q, k), q.seed, q.deck, k)


func _hps(s: TakeoverState) -> Array:
	var out: Array = [s.rhp]
	for g in s.segs:
		out.append(g.hp)
	return out


func test_turn_one_does_not_play_t2ctr_and_t2pro_and_they_come_back_after() -> void:
	var on: TakeoverContent = TakeoverContent.shared().with_levers({"gap1130": 1})
	var zero: TakeoverContent = on.with_levers({"t2Ctr": 0, "t2Pro": 0})
	var a: TakeoverState = _t2_fight(on)
	var b: TakeoverState = _t2_fight(zero)
	assert_eq(a.cfg.t2_open_ctr, on.lv("t2Ctr"), "the fight carries what turn 1 skips")
	assert_eq(a.cfg.t2_open_pro, on.lv("t2Pro"))
	assert_eq(b.cfg.t2_open_ctr + b.cfg.t2_open_pro, 0, "nothing to skip at 0")
	assert_true(a.cfg.to_page_dict().has("t2Open"), "the page's cfg.t2Open")
	var counter: int = a.cfg.counter
	var turret: int = int(a.cfg.pro["turret"])
	var a1: TakeoverState = a.copy()
	var b1: TakeoverState = b.copy()
	TakeoverResolver.end_turn(a1, on)
	TakeoverResolver.end_turn(b1, zero)
	assert_eq(_hps(a1), _hps(b1), "turn 1 of the t2 levers = turn 1 without them")
	assert_eq(a.cfg.counter, counter, "the counter is restored")
	assert_eq(int(a.cfg.pro["turret"]), turret, "and the protocol damage")
	var old: TakeoverState = _t2_fight(TakeoverContent.shared().with_levers({"gap1130": 0}))
	assert_eq(old.cfg.t2_open_ctr + old.cfg.t2_open_pro, 0, "gap1130 0: no t2Open")
	var a2: TakeoverState = a.copy()
	var b2: TakeoverState = b.copy()
	a2.turn = 2
	b2.turn = 2
	TakeoverResolver.end_turn(a2, on)
	TakeoverResolver.end_turn(b2, zero)
	assert_true(a2.rhp <= b2.rhp, "turn 2 plays t2Ctr / t2Pro (%d vs %d)" % [a2.rhp, b2.rhp])
	var p: TakeoverState = a.copy()
	var r: TakeoverState = a.copy()
	TakeoverResolver.end_turn(p, on)
	TakeoverResolver.end_turn(r, on)
	assert_eq(_hps(p), _hps(r), "the same turn twice: a seeded replay matches")
