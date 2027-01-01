extends GutTest
## SY28 (prototype G1 + G1b, lever wheel2): the wheel2 rules in TalentWheel2: the wheel shape, offers on the raid stream (seeded replay),
## placements and sheets, the signature numbers (core, EXTRA MAG, LONG ARM, CROSS-TRAINED half strength), the raid effect ids, the
## fight numbers cfg.g1 (page g1NetCfg), the fight "active from talents" list and HAGGLER on the street.


func _op(cls: String, core: String = "", seg: Dictionary = {}) -> Dictionary:
	var w: Dictionary = TalentWheel2.empty()
	w["core"] = core
	for c in seg:
		(w["seg"] as Array)[int(c)] = String(seg[c])
	var tal: Array = [core] if core != "" else []
	for c in seg:
		tal.append(String(seg[c]))
	return {"id": 1, "cs": "T-1", "cls": cls, "lv": 2, "xp": 0, "traits": [], "tal": tal, "offers": [], "wheel": w}


func _state(seed: int, sheet_full: int = 0) -> BRaidState:
	var s := BRaidState.new()
	s.lv = RaidContent.shared().cfg
	s.d = {"rng": seed, "ops": [], "result": null}
	s.sheet_full = sheet_full
	return s


func test_wheel_shape_and_signature_pools() -> void:
	var w: Dictionary = TalentWheel2.empty()
	assert_eq((w["seg"] as Array).size(), 9)
	assert_true(TalentWheel2.is_w2(w))
	assert_eq(TalentWheel2.pool_for(_op("SAPPER"), "SIGNATURE"), ["CQB", "SHRAPNEL", "W_WRECK"])
	assert_eq(TalentWheel2.pool_for(_op("FIXER"), "SIGNATURE"), ["HAGGLE", "OVERSEER", "W_FOREMAN"])
	var majors: Array = TalentWheel2.pool("SAPPER", "MAJOR")
	assert_false(majors.has("CT_CQB"), "a class is never offered the CROSS-TRAINED flavor of its own signature")
	assert_true(majors.has("CT_STATIC"))
	assert_eq(TalentWheel2.pool("SAPPER", "MINOR").size(), 18)


func test_roll_offers_signatures_then_sheets_and_replays_by_seed() -> void:
	var o: Dictionary = _op("HACKER")
	var a: Array = TalentWheel2.roll(_state(77), o)
	assert_eq(a, TalentWheel2.roll(_state(77), o), "same seed, same offer")
	assert_eq(a.size(), 3)
	for e in a:
		assert_true(bool(e["core"]) and ["STATIC", "SWARMTAC", "W_GHOST"].has(String(e["k"])))
	TalentWheel2.pick(o, a[0], "")
	var b: Array = TalentWheel2.roll(_state(78), o)
	assert_eq(b.size(), 3)
	var ks: Dictionary = {}
	for e in b:
		assert_eq(TalentWheel2.kind_of(String(e["k"])), "MAJOR")
		assert_eq((e["m"] as Array).size(), 2)
		assert_ne(String(e["m"][0]), String(e["m"][1]), "two distinct MINORs on a sheet")
		ks[String(e["k"])] = true
	assert_eq(ks.size(), 3, "the MAJORs of one offer differ")


func test_placement_sheets_and_replacement() -> void:
	var o: Dictionary = _op("GUNNER", "VETHANDS")
	var e: Dictionary = {"k": "AP", "m": ["DMG", "SKEET"], "ring": 0}
	assert_eq(TalentWheel2.placement(o["wheel"], ""), [0, 3, 4])
	assert_eq(TalentWheel2.placement(o["wheel"], "258"), [2, 5, 8])
	assert_eq(TalentWheel2.placement(o["wheel"], "358"), [], "the MAJOR goes in 0-2")
	assert_eq(TalentWheel2.placement(o["wheel"], "255"), [], "cells differ")
	assert_eq(TalentWheel2.why_pick(o, e, "258", 0), "")
	TalentWheel2.pick(o, e, "258")
	assert_eq(o["wheel"]["seg"][2], "AP")
	assert_true((o["tal"] as Array).has("SKEET"))
	assert_eq(TalentWheel2.why_pick(o, {"k": "HEAD", "m": ["DMG", "TANK"], "ring": 0}, "258", 0), TalentWheel.WHY_TAKEN)
	# a full wheel: no free placement; with stickers replaceable every choice is listed and a pick replaces
	var full: Dictionary = _op("GUNNER", "VETHANDS", {0: "AP", 1: "HEAD", 2: "PIERCE", 3: "DMG", 4: "DMG", 5: "SKEET", 6: "TANK", 7: "STAR", 8: "W_EDGE"})
	assert_eq(TalentWheel2.places(full["wheel"], 0), [])
	assert_eq(TalentWheel2.places(full["wheel"], 1).size(), 3 * 15)
	assert_eq(TalentWheel2.target(full, 0), null)
	assert_eq(TalentWheel2.target(full, 1), 0, "sheetFull: a full wheel still gets a sheet")
	TalentWheel2.pick(full, {"k": "QUICK", "m": ["SIGNAL", "W_FUSE"], "ring": 0}, "034")
	assert_false((full["tal"] as Array).has("AP"), "the replaced sticker leaves the talents")
	assert_eq((full["tal"] as Array).count("DMG"), 0)


func test_signature_numbers_core_minors_and_cross_trained() -> void:
	var o: Dictionary = _op("SAPPER", "CQB", {0: "CT_STATIC", 3: "SHOT", 4: "SHOT", 5: "REACH"})
	assert_eq(TalentWheel2.sig_n(o, "CQB", "netrun"), 4, "base 2 + two EXTRA MAG")
	assert_eq(TalentWheel2.sig_r(o, "CQB", "netrun"), 2, "base 1 + LONG ARM")
	assert_eq(TalentWheel2.sig_n(o, "STATIC", "netrun"), 1, "CROSS-TRAINED: ceil(2 / 2), EXTRA MAG feeds only the core")
	assert_eq(TalentWheel2.sig_r(o, "STATIC", "netrun"), 0, "STATIC has no netrun reach")
	assert_eq(TalentWheel2.sig_r(o, "STATIC", "raid"), 0, "base raid reach 0, LONG ARM not added to a CROSS-TRAINED signature")
	var sh: Dictionary = _op("HACKER", "STATIC", {0: "CT_SHRAPNEL"})
	assert_eq(TalentWheel2.sig_n(sh, "SHRAPNEL", "netrun"), 0, "half of 0 stays 0")
	assert_eq(TalentWheel2.sig_n(sh, "SHRAPNEL", "raid"), 1)
	var sw: Dictionary = _op("HACKER", "SWARMTAC")
	assert_eq(TalentWheel2.sig_n(sw, "SWARMTAC", "netrun"), 1)
	assert_eq(TalentWheel2.sig_n(_op("SAPPER", "CQB", {0: "CT_SWARMTAC"}), "SWARMTAC", "netrun"), 1, "half strength is at least 1")
	assert_eq(TalentWheel2.sig_n(o, "W_WRECK", "netrun"), 0, "not held")


func test_raid_effect_ids() -> void:
	var o: Dictionary = _op("SAPPER", "CQB", {0: "CT_STATIC", 1: "BANK", 2: "SCOPE", 3: "SHOT", 4: "REACH", 5: "W_TRACER", 6: "DMG"})
	assert_eq(TalentWheel2.fx(o["wheel"]), ["CQB", "H:STATIC", "REACH", "G_N", "G_R", "G_MARK", "DMG"])


func test_fight_numbers_and_active_list() -> void:
	var o: Dictionary = _op("GUNNER", "W_DEADSHOT", {0: "EXEC", 1: "SCOPE", 2: "HOLSTER", 3: "STAR", 4: "W_RIG", 5: "SKEET", 6: "SHOT"})
	var deck: Array = [{"k": "JUNK", "id": 1}, {"k": "SPIKE", "id": 3}, {"k": "HIJACK", "id": 2}]
	var g: Dictionary = TalentWheel2.net_cfg(o, deck, {"JUNK": true})
	assert_eq(int(g["thr"]), 4, "DEADSHOT 2 + EXTRA MAG = 3 with EXECUTIONER: max + 1")
	assert_eq(int(g["tr"]), 1)
	assert_eq(String(g["holster"]), "HIJACK", "the first counted payload by id")
	o["holster"] = "SPIKE"
	assert_eq(String(TalentWheel2.net_cfg(o, deck, {"JUNK": true})["holster"]), "SPIKE")
	assert_false(g.has("tags"), "DEADSHOT hits nothing in a netrun: STAR POWER has no tag to leave")
	assert_eq(int(g["skeet"]), 2)
	assert_eq(TalentWheel2.cfg_adds(o), {"fix_start": 0, "guard_hits": 0, "plating": 1})
	var ids: Array = TalentWheel2.fight_list(o, deck, {"JUNK": true}).map(func(e: Dictionary) -> String: return String(e["id"]))
	assert_eq(ids, ["W_DEADSHOT", "EXEC", "SCOPE", "HOLSTER", "W_RIG", "SKEET", "SHOT"], "STAR under a core that hits nothing is not listed")
	var wr: Dictionary = _op("HACKER", "STATIC", {0: "CT_W_WRECK"})
	assert_eq(int(TalentWheel2.net_cfg(wr)["wr"]), 1)
	assert_false(TalentWheel2.fight_list(wr).any(func(e: Dictionary) -> bool: return String(e["id"]) == "CT_W_WRECK"),
		"WRECKER at half (once) does nothing and is not listed")
	assert_eq(TalentWheel2.net_cfg(_op("HACKER")), {}, "an empty wheel builds no cfg.g1")
	assert_eq(TalentWheel2.net_cfg({"wheel": TalentWheel.empty()}), {}, "an old wheel builds no cfg.g1")


func test_haggler_on_the_street() -> void:
	assert_eq(TalentWheel2.hag_off(_op("FIXER", "HAGGLE", {3: "SHOT"})), 3)
	assert_eq(TalentWheel2.hag_off(_op("SAPPER", "CQB", {0: "CT_HAGGLE"})), 1)
	assert_eq(TalentWheel2.hag_off(_op("SAPPER", "CQB")), 0)


func test_haggler_prices_only_in_a_wheel2_street_run() -> void:
	var c := BCampaignState.new()
	var o := BOperativeState.new()
	o.id = 1
	o.cls = "FIXER"
	o.wheel = _op("FIXER", "HAGGLE", {3: "SHOT"})["wheel"]
	c.crew.append(o)
	assert_eq(PriceRules.hag(c, 10), 10, "wheel2 0: no discount")
	c.w2 = 1
	assert_eq(PriceRules.hag(c, 10), 10, "no street run open: no discount")
	c.street = StreetState.new()
	c.street.op = 1
	assert_eq(PriceRules.hag(c, 10), 7, "HAGGLER 2 + 1 EXTRA MAG off the price")
	assert_eq(PriceRules.hag(c, 2), 0, "never below 0")


func _w2_state(seed: int, w2: int) -> BRaidState:
	var s := _state(seed)
	s.lv = RaidContent.shared().cfg.duplicate()
	s.lv.wheel_rule = 1
	s.lv.wheel2 = w2
	return s


func test_a_wheel2_raid_level_up_adopts_and_rolls_the_wheel2_wheel() -> void:
	var RK: RaidContent = RaidContent.shared()
	var s := _w2_state(4242, 1)
	var o: Dictionary = {"id": 1, "cs": "T-1", "cls": "FIXER", "lv": 2, "xp": 0, "traits": [], "tal": [], "offers": []}
	var off: Array = RaidRolls.roll_offer(s, RK, o)
	assert_true(TalentWheel2.is_w2(o.get("wheel")), "the wheel is adopted as a wheel2 wheel")
	assert_false(off.is_empty(), "an empty core is offered signatures")
	for e in off:
		assert_eq(TalentWheel2.kind_of(String(e["k"])), TalentWheel2.KIND_SIGNATURE, "signature offer %s" % str(e))
	o["offers"] = [off]
	s.d["ops"] = [o]
	var r: Dictionary = RaidPlan.pick_talent(s, RK, 1, 0, false)
	assert_true(bool(r["ok"]), "talent:1@0 places the signature: %s" % str(r))
	assert_eq(String(o["wheel"]["core"]), String(off[0]["k"]), "on the core")
	assert_eq(String(TalentWheel.fx_ids(o, RK)[0]), String(off[0]["k"]), "the raid reads the wheel2 effect ids, core first")
	var o0: Dictionary = {"id": 1, "cs": "T-1", "cls": "FIXER", "lv": 2, "xp": 0, "traits": [], "tal": [], "offers": []}
	RaidRolls.roll_offer(_w2_state(4242, 0), RK, o0)
	assert_false(TalentWheel2.is_w2(o0.get("wheel")), "wheel2 0: the v54 wheel")
