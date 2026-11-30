extends GutTest
## Slice S7 campaign rules (BCampaignSession): Heat marks queue a raid once, a raid waits for the street end, reach
## and remote runs, pins and restation prices, the advance choice, the recruit price, the workshop. Each refusal says
## why (PORT_SPEC 13.2). Numbers come from the levers, never from the test.


func before_all() -> void:
	BCampaignSession.roster_rule_override = 0  # PV2: these rules are the page's rosterRule 0 start (two classes picked, a recruit pool)


func after_all() -> void:
	BCampaignSession.roster_rule_override = -1


func _started() -> BCampaignSession:
	var g: BCampaignSession = BCampaignSession.new_campaign(2)
	assert_true(bool(g.move("op:%s" % g.cr.op_classes[0])["ok"]))
	assert_true(bool(g.move("op:%s" % g.cr.op_classes[1])["ok"]))
	assert_true(bool(g.move("start")["ok"]))
	return g


func _tier1(g: BCampaignSession) -> Dictionary:
	for s in g.c.sites:
		if int(s["tier"]) == 1:
			return s
	return {}


func test_a_heat_mark_queues_its_raid_once() -> void:
	var g := _started()
	var t1: int = g.K.lv(g.cr.heat_mark_levers[0])
	g.heat_add(t1)
	assert_eq(g.c.raid_q, [t1] as Array[int], "crossing the first mark queues it")
	assert_eq(g.c.screen, BCampaignState.SCREEN_MAP)
	g.c.heat = 0
	g.heat_add(t1)
	assert_eq(g.c.raid_q.size(), 1, "a mark fires once per campaign")
	assert_true(g.maybe_raid(), "on the map the queued raid starts")
	assert_eq(g.c.screen, BCampaignState.SCREEN_BRIEF)


func test_a_raid_waits_for_the_street_end() -> void:
	var g := _started()
	var s: Dictionary = _tier1(g)
	assert_true(bool(g.move("site:%s@%d" % [s["id"], g.c.crew[0].id])["ok"]))
	g.heat_add(g.K.lv(g.cr.heat_mark_levers[0]))
	assert_false(g.maybe_raid(), "raidWaitStreet: no raid inside a street")
	assert_eq(g.c.screen, BCampaignState.SCREEN_NETRUN)
	g.to_city(false)
	assert_eq(g.c.screen, BCampaignState.SCREEN_BRIEF, "it fires when the street ends")


func test_reach_local_remote_and_refused() -> void:
	var g := _started()
	var o: BOperativeState = g.c.crew[0]
	var t1: Dictionary = _tier1(g)
	assert_false(bool(g.reach_info(o, t1)["remote"]), "HQ is next to every tier 1 site")
	var t2: Dictionary = {}
	for s in g.c.sites:
		if int(s["chain"]) == int(t1["chain"]) and int(s["tier"]) == 2:
			t2 = s
	var why: Dictionary = g.site_why(String(t2["id"]), o.id)
	assert_eq(String(why.get("why", "")), BCampaignSession.WHY_LOCKED, "a locked site says so")
	t1["state"] = "claimed"
	t2["state"] = "open"
	var ri: Dictionary = g.reach_info(o, t2)
	assert_eq(g.K.lv("remoteReach"), 1, "v45 default: remoteReach 1 (option c)")
	assert_false(bool(ri["ok"]), "remoteReach 1: from HQ through a claimed neighbor is refused")
	assert_eq(String(ri.get("why", "")), BCampaignSession.WHY_REACH)
	assert_eq(String(ri.get("rule", "")), "remote_reach")
	assert_true(BWords.why(ri).contains(String(t2["id"])), "the refusal is worded (BWords) and names the site")
	# remoteReach 0 (the v44 reach, through the lever): from HQ through a claimed neighbor is a remote run.
	g.K.levers["remoteReach"] = 0
	ri = g.reach_info(o, t2)
	g.K.levers["remoteReach"] = 1
	assert_true(bool(ri["ok"]) and bool(ri["remote"]), "remoteReach 0: from HQ through a claimed neighbor: remote")
	assert_eq(int(ri["heat"]), g.K.lv("remoteHeat"))
	g.c.stn_at[o.id] = String(t1["id"])
	assert_false(bool(g.reach_info(o, t2)["remote"]), "from the neighbor's tap: local")
	var far: Dictionary = {}
	for s in g.c.sites:
		if int(s["tier"]) == 1 and int(s["chain"]) != int(t1["chain"]) and absi(int(s["chain"]) - int(t1["chain"])) > 1:
			far = s
	assert_eq(String(g.reach_info(o, far).get("why", "")), BCampaignSession.WHY_REACH, "a site not next to the tap is out of reach")


func test_pins_and_restation_prices() -> void:
	var g := _started()
	var a: BOperativeState = g.c.crew[0]
	var b: BOperativeState = g.c.crew[1]
	var s: Dictionary = _tier1(g)
	s["state"] = "claimed"
	g.c.stn_last = a.id
	var pr: int = g.K.lv("pinRule")
	if pr == 2 or pr == 3:
		var r: Dictionary = g.station_move("%d@%s:heat" % [a.id, s["id"]])
		assert_false(bool(r["ok"]))
		assert_eq(String(r.get("pin", "")), "last_runner", "the last runner is pinned")
	if not g.move_free():
		var c0: int = g.restation_credits()
		g.c.credits = c0 + 100
		assert_true(bool(g.station_move("%d@%s:cr" % [b.id, s["id"]])["ok"]))
		assert_eq(g.c.credits, 100, "the credit price is paid")
		assert_eq(g.restation_credits(), c0 + g.K.lv("restationStep"), "each paid move raises the next price")
		var h0: int = g.c.heat
		assert_true(bool(g.station_move("%d@HQ:heat" % b.id)["ok"]))
		assert_eq(g.c.heat, h0 + g.K.lv("restationHeat"), "the Heat price raises Heat")
	var bad: Dictionary = g.station_move("%d@HQ:heat" % b.id)
	assert_false(bool(bad["ok"]), "no move to the station one stands at")


func test_advance_after_a_won_street() -> void:
	var g := _started()
	var o: BOperativeState = g.c.crew[0]
	var s: Dictionary = _tier1(g)
	s["state"] = "claimed"
	g.c.adv = {"op": o.id, "site": s["id"]}
	assert_eq(String(g.move("site:%s@%d" % [s["id"], o.id]).get("why", "")), BCampaignSession.WHY_ADVANCE, "the advance is decided first")
	assert_true(bool(g.move("advance:yes")["ok"]))
	assert_eq(g.c.station_of(o.id), String(s["id"]), "advance: the runner moves into the site")
	g.c.adv = {"op": o.id, "site": s["id"]}
	g.c.stn_at[o.id] = BCampaignState.HQ
	assert_true(bool(g.move("advance:no")["ok"]))
	assert_eq(g.c.station_of(o.id), BCampaignState.HQ, "stay: the station is kept")


func test_recruit_free_while_short_and_refused_without_credits() -> void:
	var g := _started()
	assert_eq(g.recruit_cost(), 0 if g.K.lv("recruitFreeShort") != 0 else g.K.lv("recruitCost"))
	var k: String = g.c.rcand[0].cls
	assert_true(bool(g.move("recruit:" + k)["ok"]))
	assert_eq(g.c.crew.size(), 3)
	assert_true(g.c.ops.has(k))
	assert_eq(String(g.move("recruit:" + k).get("why", "")), BCampaignSession.WHY_NOT_OFFERED, "a class in the cell is not offered again")


func test_workshop_refusals_say_why() -> void:
	var g := _started()
	assert_eq(String(g.move("ws:repair").get("rule", "")), "hq_full", "HQ at full integrity")
	g.c.credits = 0
	assert_eq(String(g.move("ws:inv").get("why", "")), BCampaignSession.WHY_CREDITS)
	g.c.credits = g.K.lv("buyInv")
	assert_true(bool(g.move("ws:inv")["ok"]))
	assert_eq(g.c.credits, 0)
