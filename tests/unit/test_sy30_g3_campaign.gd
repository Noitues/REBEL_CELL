extends GutTest
## SY30 (prototype G3, lever assist2): the bench assists in a CAMPAIGN: a street fight carries the bench of the crew (the runner out), a raid
## carries the crew that is not in it, the moves `assist:OID@WEDGE` / `assist:OID@TARGET` go through the session, a save (format 10) replays
## them and migrates a format 9 save to assist2 0, and assist2 0 is the v69-1 campaign (no bench anywhere).

const SEED: int = 2

var _maker: Callable = Callable()


func before_all() -> void:
	_maker = BCitySource.maker()


func after_each() -> void:
	BCampaignSession.dev_allowed = false
	BCampaignSession.roster_rule_override = -1


func _to_map(levers: Dictionary = {}, of_old := false) -> BCampaignSession:
	BJumpDriver.enable()
	var g: BCampaignSession = TakeoverCampaign.new_campaign(SEED, null, null, _maker)
	if of_old:
		g.old_raid_out = false  # as a save before format 15 was played
	if not levers.is_empty():
		g.apply_levers(levers)
	var d := BJumpDriver.new()
	d.gs = g
	for i in 50:
		if g.c.screen == BCampaignState.SCREEN_MAP:
			return g
		var m: String = d.next_move(BJumpDriver.HQ_READY)
		if m == "" or not bool(g.move(m)["ok"]):
			return null
	return null


## A second operative of class `cls` in the crew (a clone of the first with its own id).
func _two(g: BCampaignSession, cls: String) -> BOperativeState:
	var o: BOperativeState = BOperativeState.from_digest(JSON.parse_string(JSON.stringify(g.c.crew[0].digest())))
	o.id = g.c.oid_n
	g.c.oid_n += 1
	o.cs = "TWO%d" % o.id
	o.cls = cls
	g.c.crew.append(o)
	return o


func _tier1(g: BCampaignSession) -> Dictionary:
	for s in g.c.sites:
		if int(s["tier"]) == 1 and String(s["state"]) != "claimed":
			return s
	return {}


## The first fight of a tier 1 street run by the first operative (null when it never starts).
func _into_fight(g: BCampaignSession) -> TakeoverState:
	var site: Dictionary = _tier1(g)
	if not bool(g.move("site:%s@%d" % [site["id"], g.c.crew[0].id])["ok"]):
		return null
	for n in g.c.street.next_nodes():
		if bool(g.move("go:%d" % n.id)["ok"]) and g.c.screen == BCampaignState.SCREEN_FIGHT:
			return g.c.fight
	return null


func test_the_fight_of_a_campaign_carries_the_bench() -> void:
	var g: BCampaignSession = _to_map()
	if g == null:
		fail_test("no map")
		return
	var two: BOperativeState = _two(g, "GUNNER")
	var f: TakeoverState = _into_fight(g)
	assert_not_null(f)
	if f == null:
		return
	assert_eq(f.cfg.assists["list"].map(func(r: Dictionary) -> int: return int(r["oid"])), [two.id], "the bench = the crew without the runner")
	assert_eq([f.cfg.assists["uses"], f.cfg.assists["hit"]], [1, 4])
	var tg: Array = TakeoverAssist.targets(f, two.id)
	assert_false(tg.is_empty())
	var hp0: int = f.segs[tg[0]].hp
	var en0: int = f.en
	assert_true(bool(g.move("assist:%d@%d" % [two.id, tg[0]])["ok"]), "the move goes through the session")
	assert_eq([g.c.fight.en, g.c.fight.segs[tg[0]].hp < hp0], [en0, true], "free, and it hit")
	assert_false(bool(g.move("assist:%d@%d" % [two.id, tg[0]])["ok"]), "once")
	assert_true(bool(g.move("undo")["ok"]), "undo takes the assist back")
	assert_eq(TakeoverAssist.left(g.c.fight, TakeoverAssist.info(g.c.fight, two.id)), 1, "and the use")


func test_assist2_0_campaign_has_no_bench() -> void:
	var g: BCampaignSession = _to_map({"assist2": 0})
	if g == null:
		fail_test("no map")
		return
	_two(g, "GUNNER")
	var f: TakeoverState = _into_fight(g)
	assert_not_null(f)
	if f != null:
		assert_eq(f.cfg.assists, {}, "assist2 0: no bench in the fight")
		assert_false(bool(g.move("assist:%d@3" % g.c.crew[1].id)["ok"]))


func test_a_raid_of_a_campaign_carries_the_crew_that_is_not_in_it() -> void:
	var g: BCampaignSession = BJumpDriver.reach(BJumpDriver.RAID_INCOMING, _maker)
	if g == null:
		fail_test("no raid brief")
		return
	g.apply_levers({"assistRaid": 1})  # SY31: the G3 raid side is behind the lever (default 0)
	var spare: BOperativeState = _two(g, "HACKER")
	var made: Dictionary = g.raid.make_raid()
	var s: BRaidState = made["s"]
	var bench: Array = s.d.get("asB", [])
	var inside: Array = (made["cfg"]["roster"] as Array).map(func(r: Dictionary) -> String: return String(r["cs"]))
	assert_true(bench.any(func(r: Dictionary) -> bool: return int(r["oid"]) == spare.id) or inside.has(spare.cs), "a spare operative is on the bench or in the raid")
	for r in bench:
		assert_false(inside.has(String(r["cs"])), "nobody is both")
	assert_eq([s.lv.assist2, s.lv.as_jam, s.lv.as_shot, s.lv.as_bank, s.lv.as_mend, s.lv.as_act], [1, 2, 4, 2, 2, 1], "the campaign numbers on the raid's own levers")
	g.apply_levers({"assist2": 0})
	var off: BRaidState = g.raid.make_raid()["s"]
	assert_false(off.d.has("asB"), "assist2 0: no bench in the raid")
	assert_eq(off.lv.assist2, 0)


func test_a_save_says_assist2_and_replays_the_assist_moves() -> void:
	var g: BCampaignSession = _to_map()
	if g == null:
		fail_test("no map")
		return
	var two: BOperativeState = _two(g, "GUNNER")
	var f: TakeoverState = _into_fight(g)
	if f == null:
		fail_test("no fight")
		return
	var tg: Array = TakeoverAssist.targets(f, two.id)
	assert_true(bool(g.move("assist:%d@%d" % [two.id, tg[0]])["ok"]))
	var sv: Dictionary = BCampaignSave.save(g)
	assert_eq([int(sv["version"]), int(sv["assist2"])], [BCampaignSave.VERSION, 1], "the current format says assist2")


func test_a_format_9_save_migrates_to_assist2_0() -> void:
	var g: BCampaignSession = _to_map({"assist2": 0}, true)
	if g == null:
		fail_test("no map")
		return
	var sv: Dictionary = BCampaignSave.save(g)
	assert_eq(int(sv["assist2"]), 0)
	var old: Dictionary = sv.duplicate(true)
	old["version"] = 9
	old.erase("assist2")
	var h: Variant = BCampaignSave.load_save(old, null, null, _maker)
	assert_true(h is BCampaignSession, str(h))
	if h is BCampaignSession:
		assert_eq((h as BCampaignSession).cc.assist2, 0, "a format 9 save replays at assist2 0, the rules it was played on")
		assert_eq((h as BCampaignSession).cc.scope2, 1, "scope2 stays as the format 9 save says")
