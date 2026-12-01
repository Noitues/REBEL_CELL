extends GutTest
## SY13 (prototype V58b, campaign lever siteShield; ENGINE_ORDER section Q): the sites are a shield. With siteShield 1 every
## unit that breached the core of a falling site goes on to the next stop (v57, siteShield 0: the routeLeakCarry share);
## the planning banner says how many go on and to where, and that count is what the move on carries (preview == result);
## the six corp-side numbers read their v57 value under siteShield 0. Numbers come from the levers, never from the test.

const FIX := "res://tests/fixtures/b_raid_v51/routes.json"

var K: RaidContent = null
var fx: Dictionary = {}


var _route_rule0: Variant = null


func before_all() -> void:
	K = RaidContent.shared()
	fx = JSON.parse_string(FileAccess.get_file_as_string(FIX))
	TakeoverFightConfig.proto_replay = true
	_route_rule0 = TakeoverContent.shared().levers.get("routeRule")


func after_all() -> void:
	TakeoverFightConfig.proto_replay = false
	TakeoverContent.shared().levers["routeRule"] = _route_rule0  # restore the shared lever (was set to 0, not its default 1: broke later scripts in a shard)


func _breachers(rev: Variant) -> int:
	if not rev is Dictionary:
		return 0
	return ((rev as Dictionary)["units"] as Array).filter(func(u: Dictionary) -> bool: return bool(u["breach"])).size()


func test_leak_share_is_everyone_under_the_shield_and_the_lever_share_without() -> void:
	assert_eq(RaidRoute.leak_pct(1, 30), 100, "siteShield 1: all breachers go on whatever routeLeakCarry says")
	assert_eq(RaidRoute.leak_pct(1, 0), 100)
	assert_eq(RaidRoute.leak_pct(0, 30), 30, "siteShield 0: the v57 share")
	assert_eq(RaidRoute.leak_pct(0, 0), 0)


func test_carried_units_count_every_breacher_under_the_shield_and_the_share_without() -> void:
	var n: int = 0
	var more: int = 0
	for t in fx["nexts"]:
		var pre: Dictionary = t["pre"]
		if pre["rs"] == null:
			continue
		var s: BRaidState = BRaidState.from_page(pre["rs"], K.cfg, K)
		var rev: Variant = {"units": pre["rev"]} if pre["rev"] is Array else null
		var evacd: bool = bool(pre["evacd"])
		var alive: int = (s.d["corp"] as Array).size()
		var b: int = 0 if evacd else _breachers(rev)
		var all: Array = RaidRoute.carried_units(s, rev, RaidRoute.leak_pct(1, 30), evacd)
		var share: Array = RaidRoute.carried_units(s, rev, RaidRoute.leak_pct(0, 30), evacd)
		assert_eq(all.size(), alive + b, "%s: shield 1 carries the units alive and every breacher" % t["label"])
		assert_eq(share.size(), alive + ProtoNum.js_round(float(b * 30) / 100.0), "%s: shield 0 carries the routeLeakCarry share" % t["label"])
		if all.size() > share.size():
			more += 1
		n += 1
	assert_gt(n, 2, "the route goldens move fallen stops on")
	gut.p("shield carries compared on %d transitions, %d carry more units" % [n, more])


func _started(seed: int = 2) -> BCampaignSession:
	var g: BCampaignSession = BCampaignSession.new_campaign(seed)
	g.move("op:%s" % g.cr.op_classes[0])
	g.move("op:%s" % g.cr.op_classes[1])
	g.move("start")
	return g


func _planning(shield: int) -> BCampaignSession:
	TakeoverContent.shared().levers["routeRule"] = 1
	var g := _started()
	var t1: Dictionary = {}
	var t2: Dictionary = {}
	for x in g.c.sites:
		if int(x["col"]) == 1 and int(x["row"]) == g.c.our_row:
			t1 = x
		if int(x["col"]) == 2 and int(x["row"]) == g.c.our_row:
			t2 = x
	for s in [t1, t2]:
		s["state"] = "claimed"
		g.c.claim_seq += 1
		s["claimedAt"] = g.c.claim_seq
		s["assets"] = {}
	g.stn()
	g.c.stn_at[g.c.crew[0].id] = String(t2["id"])
	g.c.stn_launches[String(t2["id"])] = 1
	g.apply_levers({"siteShield": shield})
	g.raid.begin_raid(g.K.lv(g.cr.heat_mark_levers[0]))
	assert_true(bool(g.move("deploy")["ok"]), "deploy at the target")
	return g


func test_the_banner_names_the_units_and_the_next_stop_and_equals_what_moves_on() -> void:
	var g := _planning(1)
	assert_eq(g.c.screen, BCampaignState.SCREEN_RAID, "the planning screen")
	var b: Dictionary = g.raid.route_banner()
	assert_true(b.has("shield"), "siteShield 1: the banner has the line")
	var sh: Dictionary = b["shield"]
	assert_eq(String(sh["next"]), String(g.c.rctx["stops"][1]), "the next stop of the route")
	# nothing has been played: a fall now would carry the units alive (none unflanked) and every wave not yet played
	var s: BRaidState = g.c.rs
	var carried: Array = RaidRoute.carried_units(s, null, RaidRoute.leak_pct(g.cc.site_shield, g.K.lv("routeLeakCarry")), false)
	var flank: int = carried.filter(func(u: Dictionary) -> bool: return g.RK.units[String(u["k"])].flank).size()
	var result: int = carried.size() - flank + RaidRoute.wave_units(RaidRoute.waves_left(s, int(s.d["round"])))
	assert_eq(int(sh["units"]), result, "preview == what the move on carries")
	assert_gt(int(sh["units"]), 0)
	var words: String = BWords.route_banner(b)
	assert_true(words.contains("If this site falls: up to %d unit" % int(sh["units"])), "the banner line: %s" % words)
	var g0 := _planning(0)
	assert_false(g0.raid.route_banner().has("shield"), "siteShield 0: no line (v57)")


func test_the_six_numbers_read_their_v57_value_under_siteshield_0() -> void:
	var cc: BCampaignConfigData = (load(BCampaignSession.CC_PATH) as BCampaignConfigData).duplicate() as BCampaignConfigData
	var want_on: Dictionary = {"site_raid_hp50": 100, "site_raid_wave_pct50": 90, "site_raid_hp75": 170, "site_raid_wave_pct75": 100, "site_raid_hp100": 460, "site_raid_rounds100": 5}
	cc.site_shield = 1
	for f in want_on:
		assert_eq(RaidSiteBuilder.site_num(cc, f), int(want_on[f]), "%s at siteShield 1 is the config's" % f)
	cc.site_shield = 0
	for f in RaidSiteBuilder.SHIELD_OFF:
		assert_eq(RaidSiteBuilder.site_num(cc, f), int(RaidSiteBuilder.SHIELD_OFF[f]), "%s at siteShield 0 is the v57 value" % f)
	assert_eq(RaidSiteBuilder.site_num(cc, "site_raid_hp25"), cc.site_raid_hp25, "an unmoved number is the config's")
	assert_eq(RaidSiteBuilder.levers(cc, load("res://content/config/b_raid_config.tres") as BRaidConfigData, cc.heat_purge, 1)["ROUNDS"], cc.site_raid_rounds, "v57: the Heat 100 raid plays siteRaidRounds")
	cc.site_shield = 1
	assert_eq(RaidSiteBuilder.levers(cc, load("res://content/config/b_raid_config.tres") as BRaidConfigData, cc.heat_purge, 1)["ROUNDS"], cc.site_raid_rounds100, "V58b: the Heat 100 raid plays siteRaidRounds100")
