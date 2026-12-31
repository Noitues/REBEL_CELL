extends GutTest
## Slice S7 part 2 campaign raid rules (BCampaignRaid; raids PROVISIONAL): a mark below the PURGE opens a site raid on
## the busiest claimed site, the PURGE recalls everyone to HQ (nobody evacuates), slot kinds cost credits, deploy brings
## at most the room left, evacuation loses the site without a fight, the aftermath keeps the merged drafted weapons
## (plus one with PACK RAT), caps the HQ damage, offers relics once, sends an operative whose site fell back to HQ, and
## HQ integrity 0 loses the campaign. Numbers come from the levers, never from the test.

## SY6b: these are the v46 site-raid rules, i.e. routeRule 0 (v47 routes: test_raid_route); the lever is restored after.
var _route_rule: int = 1


func before_each() -> void:
	_route_rule = TakeoverContent.shared().lv("routeRule")
	TakeoverContent.shared().levers["routeRule"] = 0


func after_each() -> void:
	TakeoverContent.shared().levers["routeRule"] = _route_rule


func _started() -> BCampaignSession:
	var g: BCampaignSession = BCampaignSession.new_campaign(2)
	g.move("op:%s" % g.cr.op_classes[0])
	g.move("op:%s" % g.cr.op_classes[1])
	g.move("start")
	return g


## A started campaign with its first tier-1 site claimed and the first operative stationed there (one launch).
func _with_claim() -> Array:
	var g := _started()
	var s: Dictionary = {}
	for x in g.c.sites:
		if int(x["tier"]) == 1:
			s = x
			break
	s["state"] = "claimed"
	g.c.claim_seq += 1
	s["claimedAt"] = g.c.claim_seq
	s["assets"] = {}
	var o: BOperativeState = g.c.crew[0]
	g.c.stn_at[o.id] = String(s["id"])
	g.c.stn_launches[String(s["id"])] = 1
	return [g, s, o]


func test_a_mark_below_the_purge_opens_a_site_raid_on_the_busiest_site() -> void:
	var a := _with_claim()
	var g: BCampaignSession = a[0]
	g.raid.begin_raid(g.K.lv(g.cr.heat_mark_levers[0]))
	assert_eq(g.c.screen, BCampaignState.SCREEN_BRIEF)
	assert_true(bool(g.c.rctx["route"]["small"]), "a site raid")
	assert_eq(String(g.c.rctx["sr"]["target"]), String(a[1]["id"]), "the site with the most launches")
	assert_eq(String(g.c.rctx["sr"]["why"]), RaidSiteBuilder.WHY_LAUNCHES)


func test_the_purge_recalls_everyone_and_nobody_evacuates() -> void:
	var a := _with_claim()
	var g: BCampaignSession = a[0]
	g.raid.begin_raid(g.K.lv("heatPurge"))
	assert_true(bool(g.c.rctx["purge"]), "the last mark is the PURGE")
	assert_true(bool(g.c.rctx["route"].get("recall", false)), "purgeRecall: the PURGE is a road raid on HQ")
	var R: Dictionary = g.raid.roster_of()
	for o in g.c.crew:
		assert_eq(String(R["where"][str(o.id)]["kind"]), BCampaignRaid.KIND_RECALL, "%s is recalled" % o.cs)
	var w: Dictionary = g.move("evac:%d" % (a[2] as BOperativeState).id)
	assert_false(bool(w["ok"]))
	assert_eq(String(w.get("rule", "")), "recall", "the PURGE refuses evacuation with the reason")


func test_slot_kinds_cost_credits_and_deploy_brings_at_most_the_room() -> void:
	var a := _with_claim()
	var g: BCampaignSession = a[0]
	g.raid.begin_raid(g.K.lv(g.cr.heat_mark_levers[0]))
	var sl: Dictionary = g.c.rctx["slots"][0]
	var other: String = ""
	for k in g.cr.slot_kinds:
		if k != String(sl["own"]):
			other = k
			break
	assert_false(bool(g.move("slot:%s@%s" % [sl["id"], sl["kind"]])["ok"]), "the same kind again is refused")
	g.c.credits = 0
	var free: int = g.RK.lever(g.RK.cfg, "slotFree")
	var r: Dictionary = g.move("slot:%s@%s" % [sl["id"], other])
	assert_eq(bool(r["ok"]), free > 0, "a slot off its own kind is free only within slotFree")
	g.c.credits = 5
	var room: int = g.c.credits - g.raid.slot_cost_total()
	var d: Dictionary = g.move("deploy:%d" % (room + 1))
	assert_false(bool(d["ok"]), "more than the room is refused")
	assert_eq(int(d["most"]), room, "the refusal names the most")
	assert_true(bool(g.move("deploy:%d" % room)["ok"]))
	assert_eq(g.c.screen, BCampaignState.SCREEN_RAID)
	assert_eq(g.c.credits, 0, "the slot cost and the credits brought left the campaign")


func test_evacuation_loses_the_site_without_a_fight() -> void:
	var a := _with_claim()
	var g: BCampaignSession = a[0]
	var s: Dictionary = a[1]
	var o: BOperativeState = a[2]
	g.raid.begin_raid(g.K.lv(g.cr.heat_mark_levers[0]))
	var h0: int = g.c.hq_hp
	assert_true(bool(g.move("evac:%d" % o.id)["ok"]))
	assert_eq(String(s["state"]), "taken", "the site is lost")
	assert_true(bool(s["retook"]), "the easier reclaim")
	assert_eq(g.c.station_of(o.id), BCampaignState.HQ, "the operative is at HQ")
	assert_eq(g.c.screen, BCampaignState.SCREEN_AFTER, "a site raid ends at once")
	assert_eq(String(g.c.after["grade"]), BCampaignRaid.GRADE_OVERRUN)
	assert_eq(g.c.hq_hp, h0, "a site raid never damages HQ")
	assert_eq(int(g.c.stn_n["evac"]), 1)


## A raid state at its result (no round played), for the aftermath rules.
func _ended(g: BCampaignSession, result: Dictionary) -> void:
	var s := BRaidState.new()
	s.lv = g.RK.cfg
	s.d = {"result": result, "fight": g.cr.raid_tiers[g.cr.raid_tiers.size() - 1], "doctrine": RaidSetup.DEFAULT_DOCTRINE, "ops": [], "wpns": [],
		"contested": {}, "credits": 0}
	g.c.rs = s
	g.c.rcfg = {}
	g.c.rstat = {"kills": {}, "syn": {}, "procs": {}}
	g.c.screen = BCampaignState.SCREEN_RAID


func test_hq_damage_is_capped_and_hq_zero_loses_the_campaign() -> void:
	var g := _started()
	g.raid.begin_raid(g.K.lv("heatPurge"))
	var cap: int = RaidSiteBuilder.hq_cap(g.c.hq_max, g.cc)
	var res: Dictionary = {"outcome": "lost", "core": 0, "coreMax": 8, "killed": 0, "leaked": 9, "front": 24, "rounds": 3}
	_ended(g, res)
	var raw0: int = RaidSiteBuilder.hq_hit_raw(res, "", String(g.c.rs.d["fight"]), g.cc)
	assert_gt(raw0, 0, "a road raid that reached the HQ damages it")
	g.c.hq_hp = mini(raw0, cap)
	assert_true(bool(g.move("continue")["ok"]))
	var raw: int = int(g.c.after["hqRaw"])
	assert_eq(int(g.c.after["hqDmg"]), mini(raw, cap), "one raid takes at most the cap")
	assert_eq(String(g.c.after["grade"]), BCampaignRaid.GRADE_OVERRUN)
	assert_true((g.c.after["relics"] as Array).is_empty(), "an overrun raid offers no relic")
	if g.c.hq_hp == 0:
		assert_true(bool(g.move("continue")["ok"]))
		assert_eq(g.c.screen, BCampaignState.SCREEN_END)
		assert_eq(g.c.result, "lost")
		assert_eq(g.c.end_kind, "hq", "HQ integrity 0 loses the campaign")
	else:
		fail_test("the HQ at the cap must fall to a reached raid (cap %d, damage %d)" % [cap, int(g.c.after["hqDmg"])])


func test_a_held_raid_offers_relics_once_and_stations_fall_back() -> void:
	var a := _with_claim()
	var g: BCampaignSession = a[0]
	var s: Dictionary = a[1]
	var o: BOperativeState = a[2]
	g.raid.begin_raid(g.K.lv(g.cr.heat_mark_levers[0]))
	s["state"] = "taken"
	_ended(g, {"outcome": "held", "core": 8, "coreMax": 8, "killed": 5, "leaked": 0, "front": 3, "rounds": 3})
	assert_true(bool(g.move("continue")["ok"]))
	assert_eq(g.c.station_of(o.id), BCampaignState.HQ, "a station whose site fell goes back to HQ")
	assert_eq(int(g.c.stn_n["fallback"]), 1)
	assert_eq(g.c.stn_regroup.size(), g.c.crew.size(), "everyone may regroup after a raid")
	var rel: Array = g.c.after["relics"]
	assert_eq(rel.size(), mini(g.K.lv("relicOffer"), g.cr.relic_order.size()), "relicOffer relics are offered")
	assert_false(bool(g.move("relic:not_a_relic")["ok"]), "only an offered relic")
	assert_true(bool(g.move("relic:%s" % rel[0])["ok"]))
	assert_true(g.c.kit.has(rel[0]))
	assert_false(bool(g.move("relic:%s" % rel[-1])["ok"]), "one relic per aftermath")
	assert_true(bool(g.move("continue")["ok"]))
	assert_eq(g.c.screen, BCampaignState.SCREEN_MAP)
	assert_true(g.c.rctx.is_empty(), "the raid context is gone")


func test_the_aftermath_keeps_merged_drafted_weapons_and_pack_rat_one_more() -> void:
	var g := _started()
	var s := BRaidState.new()
	s.lv = g.RK.cfg
	var k: String = g.RK.raid_rules().weapon_order[0]
	s.d = {"wpns": [{"id": 1, "k": k, "st": 1, "hold": 7}, {"id": 2, "k": k, "st": 2, "hold": 7}, {"id": 3, "k": k, "st": 1, "hold": 7, "own": 7},
		{"id": 4, "k": k, "st": 3, "hold": null}], "ops": [], "noTraits": false, "tOnly": null}
	var o: Dictionary = {"id": 7, "cs": "X", "cls": g.cr.op_classes[0], "lv": 1, "traits": [], "tal": []}
	var kept: Array = g.raid.kept_of(s, o)
	assert_eq(kept.size(), mini(1, s.lv.keep_slots), "the merged drafted weapon it holds (not the starter, not the inventory)")
	var pack: String = ""
	for t in g.RK.raid_rules().talent_order:
		if RaidActs._rule_in(RaidActs._ops(g.RK.talents.get(t)), BCampaignRaid.RULE_KEEP_EXTRA):
			pack = t
	assert_ne(pack, "", "a talent carries the keep-extra rule")
	o["tal"] = [pack]
	var kept2: Array = g.raid.kept_of(s, o)
	assert_eq(kept2.size(), kept.size() + 1, "PACK RAT keeps one more drafted weapon of any star")
	assert_eq(int(kept2[-1]["st"]), 1)


func test_a_workshop_order_is_delivered_at_the_next_deploy() -> void:
	var a := _with_claim()
	var g: BCampaignSession = a[0]
	var k: String = ""
	for wk in g.RK.raid_rules().weapon_order:
		if not (g.RK.weapons[wk] as BWeaponData).rare:
			k = wk
			break
	var st: int = mini(2, g.K.lv("orderStarMax"))
	g.c.credits = g.ws_order_cost(st) + 1
	assert_false(bool(g.move("ws:order:%s:%d" % [k, g.K.lv("orderStarMax") + 1])["ok"]), "above the top order star is refused")
	assert_true(bool(g.move("ws:order:%s:%d" % [k, st])["ok"]), "an order")
	assert_eq(g.c.credits, 1, "the order is paid")
	var w: Dictionary = g.move("ws:order:%s:1" % k)
	assert_false(bool(w["ok"]))
	assert_eq(String(w["rule"]), "order_waiting", "one order at a time")
	g.raid.begin_raid(g.K.lv(g.cr.heat_mark_levers[0]))
	assert_true(bool(g.move("deploy:0")["ok"]))
	var got: Array = (g.c.rs.d["wpns"] as Array).filter(func(x: Dictionary) -> bool: return String(x["k"]) == k and int(x["st"]) == st and x.get("own") == null)
	if st > 1:
		assert_eq(got.size(), 1, "a starred order waits in the inventory")
	else:
		assert_true((g.c.rs.d["shop"] as Array).has(k), "a star-1 order is in the first shop")
	assert_true((g.c.up["order"] as Dictionary).is_empty(), "the order is used up")
