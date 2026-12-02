extends GutTest
## SY12 (prototype V57, master lever gap1129): the 1129 gap content. The ENTRENCH doctrine sticker (raid lever dugDmg +10), the wheel
## minors TILL (kill pay), PATCH KIT (barricade mend) and RIG (suppression armor) are tagged new_1129 and offered only while gap1129 is
## 1; an aimed /root repair (`ws:repair:W`, `shop:hq:W`) is refused at gap1129 1 with aimRepair 0 and legal at gap1129 0 (v56).

const FIX := "res://tests/fixtures/b_campaign/raid_plan.json"
const ENTRENCH := "b_cell_doctrine_entrench"
const NEW_TALENTS: Array[String] = ["W_TILL", "W_PATCH", "W_RIG"]

var K: RaidContent = null
var fix: Dictionary = {}
var _maker: Callable = Callable()


func before_all() -> void:
	K = RaidContent.shared()
	fix = BRaidState.normalize(JSON.parse_string(FileAccess.get_file_as_string(FIX)))
	_maker = BCitySource.maker()


## A plan-phase raid state of the fixture with at least one placed operative (null when the fixture holds none).
func _plan_state() -> BRaidState:
	for st in fix["states"]:
		var s := BRaidState.from_page(st["state"], K.cfg, K)
		if String(s.d.get("phase", "")) != "plan" or s.d.get("result") != null:
			continue
		for o in s.d["ops"]:
			if o.get("spot") != null and (o.get("offers", []) as Array).is_empty():
				return s
	return null


func _placed(s: BRaidState) -> Dictionary:
	for x in s.d["ops"]:
		if x.get("spot") != null:
			return x
	return {}


func _calc(s: BRaidState, o: Dictionary) -> Dictionary:
	var A := RaidActs.make(s, K)
	var F: Array = A.fielded()
	return A.op_calc(o, F, A.team_of(F))


func test_the_new_content_carries_the_flag_and_the_old_does_not() -> void:
	var d: BCellDoctrineData = BCellDoctrine.doc_of(ENTRENCH)
	assert_not_null(d, "ENTRENCH is imported")
	assert_true(d.new_1129)
	assert_eq(d.effect, BCellDoctrineData.FX_STATION_FREE, "SY29 (G2): ENTRENCH is the free restation rule")
	# its V57 dugDmg face is the kept RAID face of the pre-G2 rows (scope2 0)
	assert_eq(String(d.effects_old[1]["lever"]), "dugDmg")
	assert_eq(int(d.effects_old[1]["amount"]), 10)
	var n_old: int = 0
	for id in BCellDoctrine.ids():
		if id != ENTRENCH and not BCellDoctrine.doc_of(id).new_1129:
			n_old += 1
	assert_eq(n_old, BCellDoctrine.ids().size() - 1, "only ENTRENCH is new")
	for id in NEW_TALENTS:
		assert_true((K.talents[id] as BTalentData).new_1129, id)
		assert_eq((K.talents[id] as BTalentData).tier, BTalentData.TIER_MINOR, id)
	assert_false((K.talents["W_EDGE"] as BTalentData).new_1129)


func test_rig_adds_suppression_armor_and_till_adds_kill_pay_per_act() -> void:
	var s: BRaidState = _plan_state()
	assert_not_null(s, "a plan-phase fixture state")
	if s == null:
		return
	var o: Dictionary = _placed(s)
	var base: Dictionary = _calc(s, o)
	var pay0: Array = []
	for a in base["list"]:
		pay0.append(int(a.get("pay", 0)))
	var tal: Array = (o["tal"] as Array).duplicate()
	o["tal"] = tal + ["W_RIG", "W_TILL", "W_TILL"]
	var after: Dictionary = _calc(s, o)
	assert_eq(int(after["armor"]) - int(base["armor"]), 1, "RIG: +1 armor")
	for i in (after["list"] as Array).size():
		assert_eq(int(after["list"][i].get("pay", 0)) - pay0[i], 2, "TILL twice: +2 credits on every act")
	o["tal"] = tal


func test_patch_kit_mends_and_the_forecast_equals_the_round() -> void:
	var s: BRaidState = _plan_state()
	if s == null:
		return
	var o: Dictionary = _placed(s)
	o["tal"] = (o["tal"] as Array) + ["W_PATCH"]
	var A := RaidActs.make(s, K)
	var ops: Array = RaidActs._ops(K.talents["W_PATCH"])
	assert_eq(A._sum_ops(ops, "wall_mend", o, null), 1, "one PATCH KIT = mend 1")
	var fc: Variant = RaidRoundResolver.forecast(s, K)
	var ev: Variant = RaidRoundResolver.resolve(s.clone(), K)
	assert_eq(RaidDigest.canon(fc), RaidDigest.canon(ev), "preview == result")
	assert_eq(RaidDigest.canon(RaidRoundResolver.resolve(s.clone(), K)), RaidDigest.canon(ev), "a seeded replay matches")


func _rng_state(seed: int, gap: bool) -> BRaidState:
	var s := BRaidState.new()
	s.lv = K.cfg
	s.d = {"rng": seed, "ops": [], "result": null}
	if gap:
		s.gap1129 = 1
	return s


func _offered_new(gap: bool) -> int:
	var n: int = 0
	var o: Dictionary = {"id": 1, "cs": "T-1", "cls": "BREACHER", "lv": 2, "xp": 0, "traits": [], "tal": [], "offers": [], "wheel": TalentWheel.empty()}
	o["wheel"]["core"] = "W_EDGE"  # a filled core: the next level-up offers sheets for ring 0
	for seed in range(1, 41):
		var oo: Dictionary = o.duplicate(true)
		for sheet in TalentWheel.roll(_rng_state(seed, gap), K, oo):
			for m in sheet.get("m", []):
				if NEW_TALENTS.has(String(m)):
					n += 1
	return n


func test_the_new_minors_are_offered_only_with_gap1129() -> void:
	assert_eq(_offered_new(false), 0, "gap1129 0 (and a raid with no campaign): never offered")
	assert_gt(_offered_new(true), 0, "gap1129 1: the minors enter the pool")


func _session(levers: Dictionary) -> BCampaignSession:
	var g: BCampaignSession = BCampaignSession.new_campaign(2, null, null, _maker)
	assert_eq(g.apply_levers(levers).size(), 0, "levers applied")
	return g


func test_doctrine_offers_entrench_only_with_gap1129() -> void:
	var on: BCampaignSession = _session({"gap1129": 1})
	assert_true(on.cell.offered(ENTRENCH))
	var off: BCampaignSession = _session({"gap1129": 0})
	assert_false(off.cell.offered(ENTRENCH))
	assert_true(off.cell.offered("b_cell_doctrine_hardline"))
	var pick: PackedStringArray = off.cell.roll_offer()
	assert_false(pick.has(ENTRENCH), "v56: never in a pick")


func test_entrench_raises_the_dug_damage_lever_of_the_raid() -> void:
	var g: BCampaignSession = _session({"gap1129": 1, "scope2": 0})  # SY29: the raid lever is the scope2 0 rule
	g.c.doc[0] = ENTRENCH
	g.cell.refresh()
	assert_eq(g.cell.fx("lever:dugDmg"), 10)
	var lv: Dictionary = g.raid.ws_lv()
	assert_eq(int(lv["dugDmg"]), g.raid.rl("dugDmg") + 10, "the raid reads dugDmg +10")
	g.c.doc.erase(0)
	g.cell.refresh()
	assert_false(g.raid.ws_lv().has("dugDmg"), "a removed sticker gives nothing")


func test_an_aimed_repair_is_refused_unless_aim_is_on() -> void:
	var off: BCampaignSession = _session({"gap1129": 1, "aimRepair": 0})  # PK1: the city game defaults aimRepair to 1
	assert_false(off.cell.aim_on(), "gap1129 1, aimRepair 0")
	off.c.root_dmg = [2, 3] as Array[int]
	assert_false(off.cell.repair_why("2").is_empty(), "aimed repair refused")
	assert_true(off.cell.repair_why("").is_empty(), "the unaimed repair stays")
	assert_eq(off.cell.repair_preview("3", 1), [2] as Array[int], "no aim: the lowest cracked wedge first")
	var v56: BCampaignSession = _session({"gap1129": 0})
	assert_true(v56.cell.aim_on())
	v56.c.root_dmg = [2, 3] as Array[int]
	assert_true(v56.cell.repair_why("3").is_empty())
	assert_eq(v56.cell.repair_preview("3", 1), [3] as Array[int], "v56: the wedge the player picked")
	var back: BCampaignSession = _session({"gap1129": 1, "aimRepair": 1})
	assert_true(back.cell.aim_on(), "aimRepair 1 brings the aim back")


## Tier 3a / 3b fights (rows 5 / 6) carry t3aHp / t3bHp more corp integrity under gap1129; row 4 and the other node types do not; gap1129 0 is v56.
func test_tier_three_fights_gain_corp_integrity_only_under_gap1129() -> void:
	var C := TakeoverContent.shared()
	var q := TakeoverFightRequest.new()
	q.arch = String(C.wheels.keys()[0])
	var keep: Variant = C.levers["gap1129"]
	var keep30: Variant = C.levers["gap1130"]  # RF1: this is the V57 rule (gap1129 alone); the V59 netrun targets (gap1130) have their own tests
	C.levers["gap1130"] = 0
	var hp: Callable = func(row: int, type: String) -> int:
		q.row = row
		q.node_type = type
		return TakeoverSetup.fight_config(q, C).hp_bonus
	C.levers["gap1129"] = 0
	var v56_4: int = hp.call(4, "fight")
	var v56_5: int = hp.call(5, "fight")
	var v56_6: int = hp.call(6, "fight")
	C.levers["gap1129"] = 1
	var f := C.fight_config
	assert_eq(hp.call(4, "fight"), v56_4, "row 4 unchanged")
	assert_eq(int(hp.call(5, "fight")) - v56_5, C.lv("t3aHp"), "row 5: +t3aHp (the V57 lever values at gap1130 0: 5 / 6; the live config carries the V59 5 / 5)")
	assert_eq(int(hp.call(6, "fight")) - v56_6, C.lv("t3bHp"), "row 6: +t3bHp")
	assert_eq(hp.call(5, "elite"), TakeoverSetup.fight_config(_q_of(q, 5, "elite"), C).hp_bonus)
	C.levers["gap1129"] = keep
	C.levers["gap1130"] = keep30
	assert_gt(f.t3a_hp, 0)


func _q_of(q: TakeoverFightRequest, row: int, type: String) -> TakeoverFightRequest:
	q.row = row
	q.node_type = type
	return q
