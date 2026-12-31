extends GutTest
## SY31 (prototype G4, levers assistRaid and implFree2): the bench assists are netrun-only (no raid bench, no raid lever, the raid text of the
## three bench majors without the assist clause), a netrun pays at most two free implants (one from the first event / stash, one from the final
## boss; a boss whose clear pays a doctrine pick pays no implant; elites and mid racks pay cards only), the legacy pins hold both levers at the
## goldens' values, and a save (format 11) says both and migrates a format 10 save to assistRaid 1 / implFree2 0.

const Gen := preload("res://tests/unit/test_street_generator.gd")
const FIX := "res://tests/fixtures/b_street/streets_seed3.json"
const SEED: int = 2

var _maker: Callable = Callable()
var _snap: Dictionary = {}


func before_all() -> void:
	_maker = BCitySource.maker()
	_snap = ((Gen.read_json(FIX) as Dictionary)["streets"] as Array)[0]["start"]


func after_each() -> void:
	BCampaignSession.dev_allowed = false
	BCampaignSession.roster_rule_override = -1


func _street(free2: int) -> StreetSession:
	var K: TakeoverContent = TakeoverContent.shared().with_levers({"implFree2": free2})
	var c: BCampaignState = BCampaignState.from_snapshot(_snap)
	var ss := StreetSession.make(c, K)
	var d := StreetState.new()
	d.d_st = int(_snap["district"]["st"])
	d.d_seed = int(_snap["district"]["seed"])
	d.name = String(_snap["district"]["name"])
	ss.start(d, int(_snap["runner"]), StreetSession.gen_options(_snap, K))
	return ss


func _node(type: String, layer: int) -> StreetNodeState:
	var n := StreetNodeState.new()
	n.type = type
	n.layer = layer
	return n


func _pair() -> PackedStringArray:
	return PackedStringArray(["A", "B"])


func _to_map() -> BCampaignSession:
	BJumpDriver.enable()
	var g: BCampaignSession = BCampaignSession.new_campaign(SEED, null, null, _maker)
	var d := BJumpDriver.new()
	d.gs = g
	for i in 50:
		if g.c.screen == BCampaignState.SCREEN_MAP:
			return g
		var m: String = d.next_move(BJumpDriver.HQ_READY)
		if m == "" or not bool(g.move(m)["ok"]):
			return null
	return null


func test_levers_default_and_legacy_pins() -> void:
	var cc: BCampaignConfigData = load(BCampaignSession.CC_PATH) as BCampaignConfigData
	assert_eq([cc.assist_raid, cc.impl_free2], [0, 1], "G4 defaults: assistRaid 0, implFree2 1")
	assert_eq([int(TakeoverContent.LEGACY_V56["assistRaid"]), int(TakeoverContent.LEGACY_V56["implFree2"])], [0, 0], "the goldens' env: implFree2 0, assistRaid 0")


func test_event_implant_is_free_once_per_netrun() -> void:
	var ss: StreetSession = _street(1)
	assert_eq(ss.free_imp_event("CHIP"), "CHIP", "the first offer that shows an implant keeps it")
	assert_eq(ss.free_imp_event("OTHER"), "", "a later one drops it")
	assert_eq(ss.free_imp_event(""), "", "an empty roll stays empty")
	var off: StreetSession = _street(0)
	assert_eq([off.free_imp_event("A"), off.free_imp_event("B")], ["A", "B"], "implFree2 0: every offer keeps its implant (v70-1)")


func test_fight_rewards_pay_cards_only_except_the_final_boss_once() -> void:
	var ss: StreetSession = _street(1)
	var depth: int = ss.c.street.depth
	assert_eq(ss.free_imps_fight(_node(StreetNodeState.T_ELITE, 1), _pair()).size(), 0, "an elite pays cards only")
	assert_eq(ss.free_imps_fight(_node(StreetNodeState.T_RACK, depth - 1), _pair()).size(), 0, "a mid rack pays cards only")
	assert_eq(ss.free_imps_fight(_node(StreetNodeState.T_RACK, depth), _pair()).size(), 2, "the final rack offers its pair")
	assert_eq(ss.free_imps_fight(_node(StreetNodeState.T_RACK, depth), _pair()).size(), 0, "once per netrun")
	var off: StreetSession = _street(0)
	assert_eq(off.free_imps_fight(_node(StreetNodeState.T_ELITE, 1), _pair()).size(), 2, "implFree2 0: an elite pays its pair")
	assert_eq(off.free_imps_fight(_node(StreetNodeState.T_RACK, depth), _pair()).size(), 2)


func test_the_boss_that_pays_a_doctrine_pays_no_implant() -> void:
	var g: BCampaignSession = _to_map()
	if g == null:
		fail_test("no map")
		return
	var site: Dictionary = {}
	for s in g.c.sites:
		if int(s["tier"]) == 1 and String(s["state"]) != "claimed":
			site = s
			break
	assert_true(bool(g.move("site:%s@%d" % [site["id"], g.c.crew[0].id])["ok"]))
	var ss: StreetSession = g.ss
	assert_not_null(ss.cell, "the session hands the cell rules to the street")
	var boss := _node(StreetNodeState.T_RACK, g.c.street.depth)
	assert_true(ss.boss_pays_doctrine(), "the first tier 1 site: the clear queues a doctrine pick")
	assert_eq(ss.free_imps_fight(boss, _pair()).size(), 0, "so the boss pays the pick and no implant")
	assert_eq(g.c.street.fi_b, 0, "and the boss slot is not spent")
	site["state"] = "claimed"
	g.c.doc_ms.append("tier:1")
	assert_false(ss.boss_pays_doctrine(), "a later tier 1 site pays the implant pair")
	assert_eq(ss.free_imps_fight(boss, _pair()).size(), 2)


func test_assist_raid_0_has_no_raid_bench_and_1_is_g3() -> void:
	var g: BCampaignSession = BJumpDriver.reach(BJumpDriver.RAID_INCOMING, _maker)
	if g == null:
		fail_test("no raid brief")
		return
	var spare: BOperativeState = BOperativeState.from_digest(JSON.parse_string(JSON.stringify(g.c.crew[0].digest())))
	spare.id = g.c.oid_n
	g.c.oid_n += 1
	spare.cs = "TWO%d" % spare.id
	spare.cls = "HACKER"
	g.c.crew.append(spare)
	assert_eq(g.cc.assist_raid, 0, "shipped default")
	var off: BRaidState = g.raid.make_raid()["s"]
	assert_false(off.d.has("asB"), "assistRaid 0: no bench in the raid")
	assert_eq(off.lv.assist2, 0, "no raid lever, so no assist move, no rider and no BANKER discount")
	assert_eq(RaidAssist.price_off(off), 0)
	g.apply_levers({"assistRaid": 1})
	var on: BRaidState = g.raid.make_raid()["s"]
	assert_eq(on.lv.assist2, 1, "assistRaid 1: the G3 raid side as built")


func test_a_save_says_both_levers_and_a_format_10_save_migrates() -> void:
	BJumpDriver.enable()
	var g: BCampaignSession = BCampaignSession.new_campaign(SEED, null, null, _maker)
	g.old_raid_out = false  # as a save before format 15 was played
	var sv: Dictionary = BCampaignSave.save(g)
	assert_eq([int(sv["version"]), int(sv["assistRaid"]), int(sv["implFree2"])], [BCampaignSave.VERSION, 0, 1], "the current format says assistRaid and implFree2")
	var old: Dictionary = sv.duplicate(true)
	old["version"] = 10
	old.erase("assistRaid")
	old.erase("implFree2")
	var h: Variant = BCampaignSave.load_save(old, null, null, _maker)
	assert_true(h is BCampaignSession, str(h))
	if h is BCampaignSession:
		assert_eq([(h as BCampaignSession).cc.assist_raid, (h as BCampaignSession).cc.impl_free2], [1, 0], "a format 10 save replays at assistRaid 1 / implFree2 0, the v70-1 rules")
