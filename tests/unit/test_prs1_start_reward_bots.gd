extends GutTest
## PRS1 (CY3, HQ9; designer 2026-11-24 answers 5C and 6B): the start offers three operative + implant pairs and keeps one; recruiting
## is gone from the map and is a seeded reward on the netrun-complete page (preview == result for the price and the effect, the same
## seed offers the same, the raid queue waits for the page); raid bots fill the empty crew places for one raid and are never kept.
## The golden / non-city campaign keeps the page's start (test_campaign_golden).

const SEED: int = 2

var _maker: Callable = Callable()


func before_all() -> void:
	_maker = BCitySource.maker()


func after_each() -> void:
	BCampaignSession.dev_allowed = false


func _city() -> BCampaignSession:
	return BCampaignSession.new_campaign(SEED, null, null, _maker)


## A started city campaign driven by the jump pilot until the netrun-complete page opens (null when it never does).
func _to_reward(seed: int = SEED) -> BCampaignSession:
	BJumpDriver.enable()
	var g: BCampaignSession = BCampaignSession.new_campaign(seed, null, null, _maker)
	var d := BJumpDriver.new()
	d.gs = g
	for i in 200:
		if g.c.screen == BCampaignState.SCREEN_NRWARD:
			return g
		var m: String = d.next_move(BJumpDriver.HQ_READY)
		if m == "" or not bool(g.move(m)["ok"]):
			return null
	return null


func test_the_start_offers_three_distinct_pairs_and_the_golden_start_is_unchanged() -> void:
	var g := _city()
	assert_true(g.paired())
	var n: int = g.sc.start_offer_n
	assert_eq(g.c.cand.size(), n)
	assert_eq(g.c.cand_imp.size(), n, "one implant per operative")
	var cls: Dictionary = {}
	var imp: Dictionary = {}
	for i in n:
		cls[g.c.cand[i].cls] = true
		imp[g.c.cand_imp[i]] = true
	assert_eq(cls.size(), n, "distinct classes")
	assert_eq(imp.size(), n, "distinct implants")
	assert_eq(g.pick_n(), g.sc.start_pick_n)
	BCampaignSession.roster_rule_override = 0  # PV2: a non-city campaign plays the paired rules under the live rosterRule 1
	var plain := BCampaignSession.new_campaign(SEED)
	assert_false(plain.paired(), "a non-city campaign under rosterRule 0 is the page's start")
	assert_eq(plain.c.cand.size(), plain.cr.op_classes.size())
	assert_eq(plain.pick_n(), BCampaignSession.PICK_N)
	assert_true(plain.c.cand_imp.is_empty())
	BCampaignSession.roster_rule_override = -1


## The start pick golden: the pairs (class, callsign, traits, starter weapons, implant) four seeds offer. A change to the roll order, the
## pools or the streams moves it; re-record it (and say why in DECISIONS) when that is meant.
## RF1 re-pin (was 1ca632dd...): SY16 (6819e6e5c) added the PILOTLIGHT implant to the pool the start offers draw from, a meant sync change (DECISIONS RF1).
## FWB34 re-pin (was bbe9e456...): the shipped start is four-wedge, so the start implants draw from the pool with the nine fw_only implants (a meant change).
## Batch 30 re-pin (was 6875b9b7...): an implant without a rule in the four-wedge fight (REGULATOR) is not offered any more (DECISIONS 2026-12-31).
const GOLDEN_START_MD5 := "77ae7051d73d607cce5e0b73fa371433"


func _start_line(seed: int) -> String:
	var g := BCampaignSession.new_campaign(seed, null, null, _maker)
	var parts: PackedStringArray = PackedStringArray()
	for i in g.c.cand.size():
		var o: BOperativeState = g.c.cand[i]
		parts.append("%s/%s/%s/%s/%s" % [o.cls, o.cs, ",".join(o.traits), ",".join(o.starters), g.c.cand_imp[i]])
	return "%d: %s" % [seed, " | ".join(parts)]


func test_the_start_pick_golden() -> void:
	var lines: PackedStringArray = PackedStringArray()
	for sd in [1, 2, 3, 4]:
		lines.append(_start_line(sd))
	var text: String = "\n".join(lines)
	gut.p(text)
	assert_eq(text.md5_text(), GOLDEN_START_MD5, "the start pick golden (re-record on a meant change)")


func test_the_start_is_seeded() -> void:
	var a := _city()
	var b := _city()
	for i in a.c.cand.size():
		assert_eq(b.c.cand[i].cls, a.c.cand[i].cls)
		assert_eq(b.c.cand[i].cs, a.c.cand[i].cs)
		assert_eq(b.c.cand_imp[i], a.c.cand_imp[i])


func test_picking_one_pair_starts_with_its_operative_and_implant() -> void:
	var g := _city()
	var offered: String = g.c.cand[1].cls
	var imp: String = g.c.cand_imp[1]
	var missing: String = ""
	for k in g.cr.op_classes:
		if g._cand_index(k) < 0:
			missing = k
	assert_false(bool(g.move("start")["ok"]), "nothing picked yet")
	if missing != "":
		assert_eq(String(g.move("op:" + missing)["why"]), BCampaignSession.WHY_NOT_OFFERED, "only an offered operative can be picked")
	assert_true(bool(g.move("op:" + offered)["ok"]))
	var other: String = g.c.cand[0].cls
	assert_false(bool(g.move("op:" + other)["ok"]), "one pair only")
	assert_true(bool(g.move("start")["ok"]))
	assert_eq(g.c.crew.size(), 1)
	assert_eq(g.c.crew[0].cls, offered)
	assert_true(g.c.imps.has(imp), "the paired implant joins the cell")
	assert_eq(g.c.imps.size(), 1)
	assert_eq(g.c.screen, BCampaignState.SCREEN_MAP)
	assert_false(g.c.rcand_on, "no recruit pool on the map")
	var r: Dictionary = g.move("recruit:" + String(g.cr.op_classes[0]))
	assert_false(bool(r["ok"]), "recruiting is not a map move any more")


func test_a_claimed_netrun_ends_on_the_reward_page_and_the_offer_is_seeded() -> void:
	var g := _to_reward()
	assert_not_null(g, "the pilot reaches the netrun-complete page")
	if g == null:
		return
	assert_false(g.c.nr.is_empty())
	assert_lte(g.c.nr.size(), g.sc.reward_offer_n)
	var kinds: Dictionary = {}
	for e in g.c.nr:
		assert_false(kinds.has(e["kind"]), "one entry per pool")
		kinds[e["kind"]] = true
		assert_true(g.sc.reward_pools.has(e["kind"]))
	assert_false(bool(g.move("site:A1@%d" % g.c.crew[0].id)["ok"]), "the map waits behind the page")
	var again := _to_reward()
	assert_eq(JSON.stringify(_ids(again.c.nr)), JSON.stringify(_ids(g.c.nr)), "the same seed offers the same")


func _ids(nr: Array) -> Array:
	var out: Array = []
	for e in nr:
		out.append([e["kind"], e["id"], e["price"]])
	return out


func test_taking_an_offer_costs_its_price_and_does_its_effect() -> void:
	var g := _to_reward()
	assert_not_null(g)
	if g == null:
		return
	g.c.credits = 5000
	g.old_raid_out = false
	var seen: Dictionary = {}
	for pool in g.sc.reward_pools:
		var e: Dictionary = g._nr_entry(String(pool))
		if e.is_empty():
			continue
		seen[pool] = true
		var gs: BCampaignSession = _to_reward()
		gs.old_raid_out = false  # weapons and what the workshop sold for them are paid in a campaign of the old raid only
		gs.c.credits = 5000
		gs.c.nr = [gs._nr_entry(String(pool))]
		var e2: Dictionary = gs.c.nr[0]
		var crew0: int = gs.c.crew.size()
		var imps0: int = gs.c.imps.size()
		var up0: int = gs.c.imp_up.size()
		var cr0: int = gs.c.credits
		var raids0: int = gs.c.raid_q.size()
		var r: Dictionary = gs.move("nr:take:0")
		assert_true(bool(r["ok"]), "%s: %s" % [pool, str(r)])
		assert_eq(cr0 - gs.c.credits, int(e2["price"]), "%s: the preview price is what is paid" % pool)
		match String(pool):
			"op":
				assert_eq(gs.c.crew.size(), crew0 + 1)
				assert_eq(gs.c.crew[-1].cls, String(e2["id"]))
			"imp":
				assert_eq(gs.c.imps.size(), imps0 + 1)
				assert_true(gs.c.imps.has(String(e2["id"])))
			"impup":
				assert_eq(gs.c.imp_up.size(), up0 + 1)
			"wpn":
				assert_eq(String((gs.c.up["order"] as Dictionary)["k"]), String(e2["id"]))
			"upg":
				assert_gt(int(gs.c.up["buys"]["slot"]) + int(gs.c.up["buys"]["inv"]) + int(gs.c.up["buys"]["depot"]) + int(gs.c.up["buys"]["vault"]) + int(gs.c.up["buys"]["repair"]), 0)
		assert_true(gs.c.screen != BCampaignState.SCREEN_NRWARD, "%s: the page is settled" % pool)
		assert_true(gs.c.nr.is_empty())
		assert_gte(raids0, 0)
	assert_true(seen.has("imp"), "a new implant is offerable")
	assert_true(seen.has("wpn"), "a weapon is offerable")


func test_an_unaffordable_offer_is_refused_and_skip_settles() -> void:
	var g := _to_reward()
	assert_not_null(g)
	if g == null:
		return
	g.c.nr = [{"kind": "imp", "id": "x", "price": g.c.credits + 1}]
	var r: Dictionary = g.move("nr:take:0")
	assert_false(bool(r["ok"]))
	assert_eq(String(r["why"]), BCampaignSession.WHY_CREDITS)
	assert_eq(g.c.screen, BCampaignState.SCREEN_NRWARD, "a refused take leaves the page open")
	assert_true(bool(g.move("nr:skip")["ok"]))
	assert_eq(g.c.screen, BCampaignState.SCREEN_MAP)


func test_the_raid_waits_for_the_reward_page() -> void:
	var g := _to_reward()
	assert_not_null(g)
	if g == null:
		return
	g.c.raid_q.append(g.K.lv(g.cr.heat_mark_levers[0]))
	assert_eq(g.c.screen, BCampaignState.SCREEN_NRWARD)
	assert_true(bool(g.move("nr:skip")["ok"]))
	if not g.c.adv.is_empty():
		assert_eq(g.c.screen, BCampaignState.SCREEN_MAP, "the advance choice comes before the raid")
		assert_true(bool(g.move("advance:no")["ok"]))
	assert_eq(g.c.screen, BCampaignState.SCREEN_BRIEF, "the queued raid starts when the page and the advance choice are settled")


func test_raid_bots_fill_empty_places_for_one_raid_and_are_never_kept() -> void:
	var d := BJumpDriver.new()
	var g: BCampaignSession = d.run(BJumpDriver.RAID_INCOMING, _maker)
	assert_not_null(g, d.failure)
	if g == null:
		return
	var want: int = mini(g.sc.bot_count, g.active_max() - g.active_crew().size())
	var bots: Array = g.raid.bot_records()
	assert_eq(bots.size(), want, "bots fill the empty places, at most bot_count")
	assert_gt(want, 0, "the jump start has empty places")
	for b in bots:
		assert_true(bool(b["bot"]))
		assert_eq(int(b["lv"]), g.sc.bot_level)
		assert_eq(Array(b["starters"]), Array(g.sc.bot_weapons))
	var preview: BRaidState = g.raid.brief_preview()
	var in_raid: int = 0
	for o in preview.d["ops"]:
		if bool(o.get("bot", false)):
			in_raid += 1
	assert_eq(in_raid, want, "the briefing's raid shows the bots")
	var crew_cs: Array = []
	for o in g.c.crew:
		crew_cs.append(o.cs)
	assert_true(bool(g.move("deploy:0")["ok"]))
	var s: BRaidState = g.c.rs
	assert_gte((s.d["ops"] as Array).size(), want, "the raid state holds the bots")
	s.d["result"] = {"outcome": "held", "core": 8, "coreMax": 8, "killed": 5, "leaked": 0, "front": 3, "rounds": 3}
	assert_true(bool(g.move("continue")["ok"]))
	var after_cs: Array = []
	for o in g.c.crew:
		after_cs.append(o.cs)
	assert_eq(after_cs, crew_cs, "the crew is unchanged: a bot is never kept")
	for o in g.c.crew:
		assert_false(o.cs.begins_with(g.sc.bot_prefix))


func test_full_crew_gets_no_bots_and_golden_campaigns_none() -> void:
	var plain := BCampaignSession.new_campaign(SEED)
	assert_true(plain.raid.bot_records().is_empty(), "a non-city campaign has no bots")
	var g := _city()
	g.sc = g.sc.duplicate(true)
	g.sc.bot_count = 0
	assert_true(g.raid.bot_records().is_empty(), "bot_count 0 = no bots")


func test_bot_level_star_adds_level_minus_one_weapon_stars_capped_and_lever_off_is_old() -> void:
	var d := BJumpDriver.new()
	var g: BCampaignSession = d.run(BJumpDriver.RAID_INCOMING, _maker)
	assert_not_null(g, d.failure)
	if g == null:
		return
	assert_eq(g.apply_levers({"botWeaponStar": 1, "botLevel": 1, "botLevelStar": 1}), PackedStringArray())
	for b in g.raid.bot_records():
		for st in b["sst"]:
			assert_eq(int(st), 1, "bot level 1 adds no star")
	g.apply_levers({"botLevel": 3})
	for b in g.raid.bot_records():
		for st in b["sst"]:
			assert_eq(int(st), 3, "level 3 adds 2 stars")
	g.apply_levers({"botLevel": 9})
	for b in g.raid.bot_records():
		for st in b["sst"]:
			assert_eq(int(st), g.raid.rl("sellStarCap"), "the star stops at the cap (3)")
	g.apply_levers({"botLevelStar": 0})
	for b in g.raid.bot_records():
		for st in b["sst"]:
			assert_eq(int(st), 1, "lever 0 = v55: the level changes nothing")
