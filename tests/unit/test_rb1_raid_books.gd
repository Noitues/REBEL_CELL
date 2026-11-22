extends GutTest
## RB1 (art's new-player critique of the compact raid, fixture seed 3 since G5R (seed 2 lost its middle stop when DENSE5 changed the street network), stops C2 > C1 > HQ): the raid's bookkeeping says one
## thing everywhere. The record's `sitesLost` lists every fallen stop, `credKeptRaid` is what the whole raid brought home
## (HUD after minus HUD before), `hq_hit_for` is the capped HQ damage a leak count costs, `round_plan` is the one round
## counter (total = the stop's planned rounds, not the waves list), `stop_fates` marks each stop fell / held / cur / next.

var _saved_rule: int = 0


func before_each() -> void:
	_saved_rule = TakeoverContent.shared().levers["routeRule"]
	TakeoverContent.shared().levers["routeRule"] = 1


func after_each() -> void:
	TakeoverContent.shared().levers["routeRule"] = _saved_rule


func _raid() -> BCampaignSession:
	var g: BCampaignSession = BCampaignSession.new_campaign(3, null, null, BCitySource.maker())
	g.city.cfg = g.city.cfg.duplicate()
	g.city.cfg.raid_compact = true
	g.move("op:%s" % g.cr.op_classes[0])
	g.move("op:%s" % g.cr.op_classes[1])
	g.move("start")
	var t2: Dictionary = {}
	for x in g.c.sites:
		if int(x["row"]) == g.c.our_row and (int(x["col"]) == 1 or int(x["col"]) == 2):
			x["state"] = "claimed"
			g.c.claim_seq += 1
			x["claimedAt"] = g.c.claim_seq
			x["assets"] = {}
			if int(x["col"]) == 2:
				t2 = x
	g.stn()
	g.c.stn_at[g.c.crew[0].id] = String(t2["id"])
	g.c.stn_launches[String(t2["id"])] = 1
	g.raid.begin_raid(g.K.lv(g.cr.heat_mark_levers[0]))
	return g


## Plays to the aftermath with no placements, checking the live counters at each stop. Returns the per-stop fates seen.
func _play(g: BCampaignSession, seen: Array) -> void:
	var guard: int = 0
	while g.c.screen != BCampaignState.SCREEN_AFTER and guard < 30:
		guard += 1
		if g.c.screen == BCampaignState.SCREEN_BRIEF:
			assert_true(bool(g.move("deploy")["ok"]), "deploy")
			var rp: Dictionary = g.raid.round_plan()
			assert_eq(int(rp["total"]), g.c.rs.lv.rounds, "the counter's total is the stop's planned rounds")
			assert_eq(int(rp["round"]), 1, "a fresh stop starts at round 1")
			if int(g.c.rctx["stopIdx"]) > 0:
				assert_eq(int(rp["total"]), int(g.c.rctx["carry"]["rounds"]) if g.c.rctx["carry"] is Dictionary else int(rp["total"]), "a later stop plans the carried rounds")
			seen.append(g.raid.stop_fates())
		elif g.c.screen == BCampaignState.SCREEN_RAID:
			if g.c.rs.d.get("result") == null:
				assert_true(bool(g.move("round")["ok"]), "round")
				var rp2: Dictionary = g.raid.round_plan()
				assert_lte(int(rp2["round"]), int(rp2["total"]), "the shown round never passes the total")
			else:
				var rp3: Dictionary = g.raid.round_plan()
				assert_lte(int(rp3["played"]), int(rp3["total"]), "a stop plays at most its planned rounds (it can end early)")
				assert_true(bool(g.move("continue")["ok"]), "continue")
		else:
			break


func test_the_records_agree_with_each_other_and_with_the_hud() -> void:
	var g: BCampaignSession = _raid()
	var cr_before: int = g.c.credits
	var hq0: int = g.c.hq_hp
	var seen: Array = []
	_play(g, seen)
	assert_eq(g.c.screen, BCampaignState.SCREEN_AFTER, "the raid ended")
	var a: Dictionary = g.c.after
	# 1. every fallen stop is a lost site
	assert_true((a["fell"] as Array).size() >= 2, "two stops fell on the way")
	for id in a["fell"]:
		assert_true((a["sitesLost"] as Array).has(id), "%s is in sitesLost" % id)
		assert_true(BRaidFacts.lost_sites(a).has(id), "the facts rows read it")
	var row: Array = []
	for r in BRaidFacts.rows(a, g.c.crew):
		if String(r[0]) == "SITES LOST":
			row = r
	assert_false(row.is_empty() or String(row[1]) == "none", "the AAR row lists the fallen sites")
	# 2. the HQ damage is the capped hit, applied once; the leak count is its raw cause
	assert_eq(hq0 - g.c.hq_hp, int(a["hqDmg"]), "HQ lost what the record says")
	assert_eq(g.raid.hq_hit_for(int(a["leaked"])), int(a["hqDmg"]), "hq_hit_for(leaked) is the record's damage")
	assert_lte(int(a["hqDmg"]), int(a["hqRaw"]), "the cap never raises the hit")
	# 3. the credits the raid brought home are the HUD's gain
	assert_eq(int(a["credKeptRaid"]), g.c.credits - cr_before, "credKeptRaid is the HUD's gain over the raid (nothing brought, no slot cost)")
	assert_gte(int(a["credKeptRaid"]), int(a["credKept"]), "never below the last stop's own")
	assert_eq(BRaidFacts.credits_kept(a), int(a["credKeptRaid"]), "the AAR row reads it")
	# 5. every stop of the record carries its own core pool
	for st in a["stops"]:
		assert_true(st.has("core") and st.has("coreMax"), "stop %s has core / coreMax" % st["id"])


func test_the_stop_fates_mark_fell_held_cur_next() -> void:
	var g: BCampaignSession = _raid()
	var f0: Array = g.raid.stop_fates()
	assert_eq(f0.map(func(x: Dictionary) -> String: return String(x["fate"])), ["cur", "next", "next"], "stop 1 is current")
	var seen: Array = []
	_play(g, seen)
	var f1: Array = seen[1]
	assert_eq(String(f1[0]["fate"]), "fell", "stop 1 fell")
	assert_eq(String(f1[1]["fate"]), "cur", "stop 2 is current")
	assert_eq(String(f1[2]["fate"]), "next", "the HQ is next")
	var after: Array = g.raid.stop_fates(g.c.after)
	var recs: Array = g.c.after["stops"]
	assert_eq(after.size(), recs.size(), "one fate per played stop")
	for i in after.size():
		assert_eq(String(after[i]["fate"]), "fell" if int(recs[i]["lost"]) != 0 else "held", "stop %d fate matches the record" % i)


func test_a_stop_won_on_the_last_round_but_contested_still_fell() -> void:
	# C1 of seed 3: the round is won (outcome won, core 7/8) yet the front stands on the unguarded target: it FELL
	var g: BCampaignSession = _raid()
	var seen: Array = []
	_play(g, seen)
	var c1: Dictionary = g.c.after["stops"][1]
	assert_eq(int(c1["lost"]), 1, "C1 is recorded as lost")
	assert_true((g.c.after["fell"] as Array).has("C1"), "and listed in fell")
