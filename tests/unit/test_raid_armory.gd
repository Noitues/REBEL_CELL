extends GutTest
## Slice SY4d (prototype v44, raids PROVISIONAL): the raid shop is the Armory in round 1 and the Resupply from round 2
## (resupplyOffers offers, weapon / device / mod in turn, no reroll unless resupplyReroll, the round-3 rare offer kept
## by resupplyAuction); every station sells a city armory between raids (seeded per station, raid count and campaign,
## fixed until the next raid resolves, campaign credits, no reroll): a weapon into the operative's locker (equipped if a
## slot is free, else a spare up to lockerMax), a device into the station's stock (siteStockMax), which arrives in that
## station's raid inventory, leaves at deploy and comes back unplaced; at raid end the site's unequipped drafted weapons
## go to the defender's locker. armoryRule 0 = v43. The page probes (tests/fixtures/b_campaign/armory.json,
## tools/proto_web/export/armory_fixture.js) are compared over the three campaign goldens. Numbers come from the
## levers, the content and the page, never from the test.

const Golden := preload("res://tests/unit/test_campaign_golden.gd")
const FIX := "res://tests/fixtures/b_campaign/armory.json"
const CAMP_LEVERS: Array[String] = ["armoryRule", "armoryCityOffers", "armoryCityDevices", "lockerMax", "siteStockMax", "lockerRule"]

var _saved: Dictionary = {}


func before_each() -> void:
	var K: TakeoverContent = TakeoverContent.shared()
	_saved = {}
	for k in CAMP_LEVERS:
		_saved[k] = K.levers[k]


func after_each() -> void:
	var K: TakeoverContent = TakeoverContent.shared()
	for k in _saved:
		K.levers[k] = _saved[k]


func _started() -> BCampaignSession:
	var g: BCampaignSession = BCampaignSession.new_campaign(2)
	g.move("op:%s" % g.cr.op_classes[0])
	g.move("op:%s" % g.cr.op_classes[1])
	g.move("start")
	return g


## The PURGE raid deployed (no credits brought): its opening raid state.
func _raid(g: BCampaignSession) -> BRaidState:
	g.raid.begin_raid(g.K.lv("heatPurge"))
	g.raid.deploy(0)
	return g.c.rs


func _shops(s: BRaidState) -> Array:
	return [(s.d.get("shop", []) as Array).duplicate(), (s.d.get("dshop", []) as Array).duplicate(), (s.d.get("mshop", []) as Array).duplicate()]


func test_the_v44_levers_are_data() -> void:
	var cc: BCampaignConfigData = load(BCampaignSession.CC_PATH)
	assert_eq(cc.armory_rule, 1, "armoryRule 1 (v44)")
	assert_eq(cc.armory_city_offers, 3, "armoryCityOffers 3")
	assert_eq(cc.armory_city_devices, 2, "armoryCityDevices 2")
	assert_eq(cc.locker_max, 2, "lockerMax 2")
	assert_eq(cc.site_stock_max, 3, "siteStockMax 3")
	var rc: BRaidConfigData = RaidContent.shared().cfg
	assert_eq(rc.armory_rule, 0, "the raid's own armoryRule is 0 (the campaign sets it)")
	assert_eq(rc.resupply_offers, 2, "resupplyOffers 2")
	assert_eq(rc.resupply_reroll, 0, "resupplyReroll 0")
	assert_eq(rc.resupply_auction, 1, "resupplyAuction 1")


func test_round_1_is_the_armory_then_the_resupply() -> void:
	var g := _started()
	var s := _raid(g)
	assert_eq(s.lv.armory_rule, 1, "the campaign's armoryRule reaches the raid")
	assert_false(RaidRolls.is_resupply(s), "round 1 is the Armory")
	assert_eq((s.d["shop"] as Array).size(), s.lv.shop, "the Armory has the full weapon shop")
	assert_eq((s.d["dshop"] as Array).size(), s.lv.shop_devices, "and the full device shop")
	var a: BRaidState = s.clone()
	var b: BRaidState = s.clone()
	RaidRoundResolver.resolve(a, g.RK)
	RaidRoundResolver.resolve(b, g.RK)
	assert_eq(_shops(a), _shops(b), "the seeded Resupply roll replays the same")
	if a.d.get("result") != null:
		return
	assert_true(RaidRolls.is_resupply(a), "round 2 is the Resupply")
	var n: int = a.lv.resupply_offers
	var want: Array[int] = [0, 0, 0]
	for i in n:
		want[i % 3] += 1
	assert_eq([(a.d["shop"] as Array).size(), (a.d["dshop"] as Array).size(), (a.d["mshop"] as Array).size()], want,
		"resupplyOffers in turn weapon, device, mod")
	a.d["freeRR"] = 3
	var why: Dictionary = RaidPlan.why_reroll(a)
	assert_eq(String(why.get("why", "")), RaidPlan.WHY_RESUPPLY, "no reroll in the Resupply, free rerolls included")
	assert_false(bool(RaidPlan.reroll(a, g.RK).get("ok", false)), "the reroll move is refused")
	a.lv.resupply_reroll = 1
	assert_true(RaidPlan.why_reroll(a).is_empty(), "resupplyReroll 1: the Resupply rerolls")


func test_armory_rule_0_keeps_the_full_shop_every_round() -> void:
	var g := _started()
	g.K.levers["armoryRule"] = 0
	var s := _raid(g)
	assert_eq(s.lv.armory_rule, 0, "armoryRule 0 reaches the raid")
	var a: BRaidState = s.clone()
	RaidRoundResolver.resolve(a, g.RK)
	if a.d.get("result") != null:
		return
	assert_false(RaidRolls.is_resupply(a), "no Resupply under armoryRule 0")
	assert_eq((a.d["shop"] as Array).size(), a.lv.shop, "v43: the full shop rolls again")
	assert_eq((a.d["dshop"] as Array).size(), a.lv.shop_devices, "with every device offer")


func test_the_rare_offer_follows_resupply_auction() -> void:
	var g := _started()
	var s := _raid(g)
	for keep in [1, 0]:
		var a: BRaidState = s.clone()
		a.lv.auction = 2
		a.lv.resupply_auction = keep
		RaidRoundResolver.resolve(a, g.RK)
		if a.d.get("result") != null:
			continue
		assert_eq(a.d.get("auction") != null, keep == 1, "resupplyAuction %d: the rare offer %s" % [keep, "stays" if keep == 1 else "is removed"])


func test_the_city_armory_sells_into_the_locker_and_the_stock() -> void:
	var g := _started()
	var A: BCampaignArmory = g.armory
	var sts: Array = A.stations()
	assert_false(sts.is_empty(), "a station with an operative has an armory")
	var st: String = sts[0]["id"]
	var o: BOperativeState = sts[0]["ops"][0]
	var of: Dictionary = A.offers(st)
	assert_eq(A.offers(st), of, "the offers are fixed on reopen")
	assert_eq((of["w"] as Array).size(), g.K.lv("armoryCityOffers"), "armoryCityOffers weapons")
	assert_eq((of["d"] as Array).size(), g.K.lv("armoryCityDevices"), "armoryCityDevices devices")
	g.c.credits = 200
	var c0: int = g.c.credits
	var k0: int = o.keep.size()
	assert_true(bool(g.move("arm:w:%s:0@%d" % [st, o.id])["ok"]), "a weapon buy")
	assert_eq(g.c.credits, c0 - int(of["wp"][0]), "paid with campaign credits")
	assert_eq(o.keep.size(), k0 + 1, "into the operative's locker")
	assert_eq(int(o.keep[-1]["eq"]), 1, "equipped (a slot is free)")
	var again: Dictionary = g.move("arm:w:%s:0@%d" % [st, o.id])
	assert_eq(String(again.get("rule", "")), "sold", "the offer is sold")
	assert_true(bool(g.move("arm:d:%s:0" % st)["ok"]), "a device buy")
	assert_eq(A.stock_of(st), [of["d"][0]], "into the station's stock")
	g.c.site_stock[st] = []
	for i in g.K.lv("siteStockMax"):
		g.c.site_stock[st].append(of["d"][1])
	assert_eq(String(g.move("arm:d:%s:1" % st).get("rule", "")), "stock_full", "siteStockMax caps the stock")
	for i in 4:
		o.keep.append({"k": of["w"][1], "st": 1, "mod": null, "lk": 1, "eq": 1})
	for i in g.K.lv("lockerMax"):
		o.keep.append({"k": of["w"][1], "st": 1, "mod": null, "lk": 1, "eq": 0})
	assert_eq(String(g.move("arm:w:%s:1@%d" % [st, o.id]).get("rule", "")), "locker_full", "lockerMax caps the spares")
	g.c.raids.append({})
	assert_true(A.sold_of(st)["w"].is_empty(), "a resolved raid clears the sold offers")
	assert_ne(A.offers(st)["w"], of["w"], "and rolls new offers (seed per raid count)")


func test_the_armory_is_closed_off_the_map_and_under_rule_0() -> void:
	var g := _started()
	var st: String = g.armory.stations()[0]["id"]
	g.c.screen = BCampaignState.SCREEN_BRIEF
	assert_eq(String(g.armory.why("d", st, 0, -1).get("rule", "")), "closed", "the armory opens on the map only")
	g.c.screen = BCampaignState.SCREEN_MAP
	g.K.levers["armoryRule"] = 0
	assert_eq(String(g.armory.why("d", st, 0, -1).get("rule", "")), "off", "armoryRule 0: no city armory")
	assert_true(g.armory.stations().is_empty(), "and no station lists one")


func test_the_stock_goes_to_the_raid_and_comes_back() -> void:
	var g := _started()
	g.c.credits = 200
	assert_true(bool(g.move("arm:d:HQ:0")["ok"]), "a device into the HQ stock")
	var dk: String = String(g.armory.stock_of("HQ")[0])
	var preview: BRaidState = (func() -> BRaidState:
		g.raid.begin_raid(g.K.lv("heatPurge"))
		return g.raid.brief_preview()).call()
	var s: BRaidState = (func() -> BRaidState:
		g.raid.deploy(0)
		return g.c.rs).call()
	var stock: Array = (s.d["dinv"] as Array).filter(func(d: Dictionary) -> bool: return String(d.get("src", "")) == BCampaignArmory.SRC_STOCK)
	assert_eq(stock.size(), 1, "the stock device is in the raid inventory")
	assert_eq(String(stock[0]["k"]), dk, "the bought device")
	assert_eq(BRaidState.normalize(preview.to_page()), BRaidState.normalize(s.to_page()), "the briefing's preview equals the deployed raid")
	assert_eq(g.armory.stock_of("HQ"), [], "it leaves the stock at deploy")
	g.armory.stock_back(s)
	assert_eq(g.armory.stock_of("HQ"), [dk], "an unplaced stock device comes back at raid end")


func test_raid_end_spares_go_to_the_defender_locker() -> void:
	var g := _started()
	var o: BOperativeState = g.c.crew[0]
	var plain: Array = []
	for wk in g.RK.raid_rules().weapon_order:
		if not (g.RK.weapons[wk] as BWeaponData).rare:
			plain.append(wk)
	var s := BRaidState.new()
	s.lv = g.RK.cfg
	s.d = {"ops": [{"id": 3, "cs": g.c.crew[1].cs}, {"id": 7, "cs": o.cs, "stn": {"kind": "site"}}],
		"wpns": [{"id": 1, "k": plain[0], "st": 1, "hold": null}, {"id": 2, "k": plain[1], "st": 3, "hold": null},
			{"id": 3, "k": plain[0], "st": 2, "hold": null}, {"id": 4, "k": plain[1], "st": 3, "hold": null, "cy": 1},
			{"id": 5, "k": plain[0], "st": 2, "hold": null, "own": 7}], "dinv": []}
	var taken: Dictionary = {}
	g.armory.keep_after(s, taken)
	var got: Array = o.keep.map(func(e: Dictionary) -> Array: return [e["k"], int(e["st"]), int(e["eq"])])
	assert_eq(got, [[plain[1], 3, 0], [plain[0], 2, 0]], "the site defender gets the best unequipped drafted weapons, lockerMax of them (not the starter, not the shared one)")
	assert_true(taken.has(2) and taken.has(3) and not taken.has(4), "they no longer go to the shared inventory")
	g.K.levers["armoryRule"] = 0
	o.keep = []
	g.armory.keep_after(s, {})
	assert_true(o.keep.is_empty(), "armoryRule 0: nothing extra is kept")


func test_a_format_2_save_is_refused() -> void:
	var w: Dictionary = BCampaignSave.why_not({"kind": BCampaignSave.KIND, "version": 2, "seed": 2, "inputs": []})
	assert_eq(String(w.get("why", "")), BCampaignSave.WHY_OLD, "a v43 save (format 2) is refused with the reason")
	assert_gte(BCampaignSave.VERSION, 3, "the v44 format (RC1 city mode: 4)")


# ---------------------------------------------------------------- the page probes

var _fx: Dictionary = {}


func _cmp(port: Variant, page: Variant, path: String) -> String:
	return RaidDigest.first_diff(BRaidState.normalize(port), BRaidState.normalize(page), path)


func _snap(gs: BCampaignSession) -> Dictionary:
	var keep: Dictionary = {}
	for o in gs.c.crew:
		keep[str(o.id)] = o.keep.duplicate(true)
	return {"credits": gs.c.credits, "keep": keep, "siteStock": gs.c.site_stock.duplicate(true), "armSold": gs.c.arm_sold.duplicate(true)}


func _restore(gs: BCampaignSession, sn: Dictionary) -> void:
	gs.c.credits = int(sn["credits"])
	for o in gs.c.crew:
		o.keep = (sn["keep"][str(o.id)] as Array).duplicate(true)
	gs.c.site_stock = (sn["siteStock"] as Dictionary).duplicate(true)
	gs.c.arm_sold = (sn["armSold"] as Dictionary).duplicate(true)


func _map_probe(gs: BCampaignSession, p: Dictionary) -> String:
	var A: BCampaignArmory = gs.armory
	var sts: Array = []
	for S in A.stations():
		var of: Dictionary = A.offers(String(S["id"]))
		sts.append({"id": S["id"], "ops": (S["ops"] as Array).map(func(o: BOperativeState) -> int: return o.id), "w": of["w"], "d": of["d"],
			"wp": of["wp"], "dp": of["dp"], "sold": of["sold"]})
	var d: String = _cmp(sts, p["stations"], "stations")
	if d != "":
		return d
	var sn: Dictionary = _snap(gs)
	for ci in (p["cases"] as Array).size():
		var k: Dictionary = p["cases"][ci]
		var cf: Variant = k.get("craft")
		if cf is Dictionary:
			gs.c.credits += int(cf.get("credits", 0))
			if cf.get("stock") is Dictionary:
				gs.c.site_stock[String(cf["stock"]["st"])] = (cf["stock"]["k"] as Array).duplicate()
			for key in ["spares", "equipped"]:
				if cf.get(key) is Dictionary:
					var o: BOperativeState = gs.c.op(int(cf[key]["op"]))
					for j in int(cf[key]["n"]):
						o.keep.append({"k": cf[key]["k"], "st": 1, "mod": null, "lk": 1, "eq": 1 if key == "equipped" else 0})
		for j in (k["moves"] as Array).size():
			var m: String = k["moves"][j]
			var r: Dictionary = gs.armory.move(m.substr(4))
			var want: Dictionary = k["res"][j]
			if bool(r["ok"]) != bool(want["ok"]):
				_restore(gs, sn)
				return "case %d %s: ok %s, page %s (%s / %s)" % [ci, m, r["ok"], want["ok"], r.get("text", ""), want["why"]]
			if not bool(r["ok"]) and String(r.get("text", "")) != String(want["why"]):
				_restore(gs, sn)
				return "case %d %s: refusal \"%s\", page \"%s\"" % [ci, m, r.get("text", ""), want["why"]]
		d = _cmp(_snap(gs), k["after"], "case %d %s" % [ci, str(k["moves"])])
		_restore(gs, sn)
		if d != "":
			return d
		_fx["cases"] = int(_fx.get("cases", 0)) + 1
	return ""


func _shop_probe(gs: BCampaignSession, p: Dictionary) -> String:
	var s: BRaidState = gs.c.rs
	if s == null:
		return "no raid state for a shop probe"
	var au: Variant = s.d.get("auction")
	var port: Dictionary = {"round": s.d["round"], "phase": s.d["phase"], "shop": s.d.get("shop"), "dshop": s.d.get("dshop"), "mshop": s.d.get("mshop"),
		"auction": (au as Dictionary).get("wpn") if au is Dictionary else null, "resupply": RaidRolls.is_resupply(s),
		"canReroll": RaidPlan.why_reroll(s).is_empty(), "freeRR": int(s.d.get("freeRR", 0)), "credits": s.d["credits"]}
	var page: Dictionary = p.duplicate()
	page.erase("at")
	page.erase("why")
	_fx["shops"] = int(_fx.get("shops", 0)) + 1
	if bool(p["resupply"]):
		_fx["resupply"] = int(_fx.get("resupply", 0)) + 1
	return _cmp(port, page, "shop round %d" % int(p["round"]))


func test_the_page_probes_match_over_the_campaign_goldens() -> void:
	var fx: Dictionary = Golden.Gen.read_json(FIX)
	var report: Array[String] = []
	var bad: int = 0
	_fx = {}
	for f in fx["files"]:
		var maps: Dictionary = {}
		for p in f["maps"]:
			maps[int(p["at"])] = p
		var shops: Dictionary = {}
		for p in f["shops"]:
			shops[int(p["at"])] = p
		var hook := func(i: int, gs: BCampaignSession) -> String:
			if maps.has(i):
				_fx["maps"] = int(_fx.get("maps", 0)) + 1
				var d: String = _map_probe(gs, maps[i])
				if d != "":
					return d
			if shops.has(i):
				return _shop_probe(gs, shops[i])
			return ""
		var r: Dictionary = Golden.replay(String(f["file"]), [], -1, hook)
		report.append("%s: %d moves%s" % [f["file"], int(r["moves"]), "" if String(r["diff"]) == "" else "; FIRST DIFF " + String(r["diff"])])
		if String(r["diff"]) != "":
			bad += 1
	report.append("probes: %s" % str(_fx))
	gut.p("\n".join(report))
	assert_eq(bad, 0, "\n".join(report))
	assert_gt(int(_fx.get("cases", 0)), 20, "armory cases compared")
	assert_gt(int(_fx.get("resupply", 0)), 3, "Resupply shops compared")


func before_all() -> void:
	TakeoverFightConfig.proto_replay = true  # PTB1 CB28: the golden moves were recorded under the prototype draw rule


func after_all() -> void:
	TakeoverFightConfig.proto_replay = false
