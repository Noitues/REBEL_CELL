extends GutTest
## SY22 (prototype C4, page v64-1, master lever implantRaid): 18 of the 54 implants carry a raid half, one existing raid effect (a raid
## talent effect id, or imxPct percent damage through the DUG IN fraction carry). The carrier rule is HELD: the half applies cell-wide
## to every real operative fielded. implantRaid 0 = SY21 exactly (old prices, netrun text, no roster fields). Nothing draws from a stream.

const SEED: int = 2
const RAID_FIX := "res://tests/fixtures/b_raid/crafted.json"

var _maker: Callable = Callable()


func before_all() -> void:
	_maker = BCitySource.maker()


func after_each() -> void:
	BCampaignSession.dev_allowed = false
	BCampaignSession.roster_rule_override = -1


func _to_map(levers: Dictionary = {}) -> BCampaignSession:
	BJumpDriver.enable()
	var g: BCampaignSession = BCampaignSession.new_campaign(SEED, null, null, _maker)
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


func _halves() -> Array:
	var K: TakeoverContent = TakeoverContent.shared()
	var out: Array = []
	for id in K.implants:
		if BImplantRaid.has_half(K.implants[id] as BImplantData):
			out.append(String(id))
	IdSort.sort_ids(out)
	return out


func _state() -> BRaidState:
	var K: RaidContent = RaidContent.shared()
	var cases: Array = BRaidState.normalize((JSON.parse_string(FileAccess.get_file_as_string(RAID_FIX)) as Dictionary)["cases"])
	return BRaidState.from_page(cases[0]["start"], K.cfg, K)


func _calc(s: BRaidState, imx: Array, tal_add: Array) -> Dictionary:
	var A := RaidActs.make(s, RaidContent.shared())
	var F: Array = A.fielded()
	var o: Dictionary = F[0]
	o["imx"] = imx
	o["tal"] = Array(o.get("tal", [])) + tal_add
	return A.op_calc(o, F, A.team_of(F))


func test_eighteen_implants_carry_a_half_over_the_percent_and_nine_talent_kinds() -> void:
	var ids: Array = _halves()
	assert_eq(ids.size(), 18)
	var kinds: Dictionary = {}
	var K: TakeoverContent = TakeoverContent.shared()
	for id in ids:
		var d: BImplantData = K.implants[id] as BImplantData
		kinds[BImplantRaid.token(d)] = true
		assert_eq(d.scope, "BOTH")
		assert_true(d.applies_to.has("NETRUN") and d.applies_to.has("RAID"))
		assert_eq(d.price_credits, d.price_credits_old + K.lv("c4PriceAdd"), "%s: price_credits is the new price" % id)
		assert_true(d.text_full.contains("Raid:"), "%s: text_full adds the raid line" % id)
	var want: Array = ["IMPCT", "W_ACID", "W_FUSE", "W_PATCH", "W_RELAY", "W_RIG", "W_SANDBAG", "W_SPIKE", "W_TILL", "W_TRACER"]
	var got: Array = kinds.keys()
	got.sort()
	assert_eq(got, want)


func test_each_raid_half_is_the_existing_talent_effect_through_the_one_path() -> void:
	var K: TakeoverContent = TakeoverContent.shared()
	var base: Dictionary = _calc(_state(), [], [])
	for id in _halves():
		var tok: String = BImplantRaid.token(K.implants[id] as BImplantData)
		if tok == BImplantRaid.TOKEN_PERCENT:
			continue
		var as_half: Dictionary = _calc(_state(), [tok], [])
		var as_talent: Dictionary = _calc(_state(), [], [tok])
		assert_eq(as_half, as_talent, "%s: the half of %s reads exactly like the talent" % [id, tok])
		var o: Dictionary = {"tal": ["X"], "imx": [tok, "IMPCT"]}
		assert_eq(TalentWheel.fx_ids(o, RaidContent.shared()), ["X", tok], "%s: fx_ids appends the effect, never the percent token" % id)
	assert_ne(_calc(_state(), ["W_RELAY"], []), base, "the reach half changes the calculation")
	assert_ne(_calc(_state(), ["W_RIG"], []), base, "the armor half changes the calculation")


func test_percent_half_is_imx_pct_per_half_and_lands_through_the_carry() -> void:
	var imx_pct: int = RaidContent.shared().cfg.imx_pct
	assert_eq(imx_pct, 15)
	var hp: Array = []
	for n in [0, 2]:
		var s: BRaidState = _state()
		var A := RaidActs.make(s, RaidContent.shared())
		var F: Array = A.fielded()
		var seen: bool = false
		for o in F:
			var imx: Array = []
			for i in n:
				imx.append(BImplantRaid.TOKEN_PERCENT)
			o["imx"] = imx
			for act in (A.op_calc(o, F, A.team_of(F))["list"] as Array):
				if n == 0:
					assert_false(act.has("impP"), "no half: no impP on the act")
				elif act.has("impP"):
					assert_eq(int(act["impP"]), 2 * imx_pct, "two halves stack")
					seen = true
		if n > 0:
			assert_true(seen)
		RaidRoundResolver.resolve(s, RaidContent.shared())
		var sum: int = 0
		for u in s.d["corp"]:
			sum += int(u["hp"])
		hp.append(sum)
	assert_lte(int(hp[1]), int(hp[0]), "the percent half never raises a unit's hp")
	var s2: BRaidState = _state()
	s2.lv = s2.lv.duplicate() as BRaidConfigData
	s2.lv.imx_pct = 40
	var A2 := RaidActs.make(s2, RaidContent.shared())
	var F2: Array = A2.fielded()
	F2[0]["imx"] = [BImplantRaid.TOKEN_PERCENT]
	for act in (A2.op_calc(F2[0], F2, A2.team_of(F2))["list"] as Array):
		if act.has("impP"):
			assert_eq(int(act["impP"]), 40, "the imxPct lever sizes the half")


func test_price_switch_at_both_lever_values() -> void:
	var K: TakeoverContent = TakeoverContent.shared()
	var d: BImplantData = K.implants["PLATED"] as BImplantData
	var plain: BImplantData = K.implants["FILTER"] as BImplantData
	assert_false(BImplantRaid.has_half(plain))
	assert_eq(PriceRules.implant_price("PLATED", K), d.price_credits, "implantRaid 1, c4Price 1: the new price")
	assert_eq(PriceRules.implant_price("PLATED", K.with_levers({"c4Price": 0})), d.price_credits_old, "c4Price 0: the old price")
	assert_eq(PriceRules.implant_price("PLATED", K.with_levers({"implantRaid": 0})), d.price_credits_old, "implantRaid 0: the old price")
	assert_eq(PriceRules.implant_price("PLATED", K.with_levers({"c4PriceAdd": 7})), d.price_credits_old + 7, "c4PriceAdd moves it")
	assert_eq(PriceRules.implant_price("FILTER", K.with_levers({"implantRaid": 0})), plain.price_credits, "an implant with no half never changes price")
	assert_eq(PriceRules.implant_price("FILTER", K), plain.price_credits)


func test_tooltip_text_switches_with_the_lever() -> void:
	var K: TakeoverContent = TakeoverContent.shared()
	var d: BImplantData = K.implants["PLATED"] as BImplantData
	assert_eq(BImplantRaid.shown_text(d, K), TextDb.t(d, "text_full"))
	assert_true(d.text_full.contains("Raid:"))
	assert_eq(BImplantRaid.shown_text(d, K.with_levers({"implantRaid": 0})), TextDb.t(d, "text"), "implantRaid 0: the netrun text")
	var plain: BImplantData = K.implants["FILTER"] as BImplantData
	assert_eq(BImplantRaid.shown_text(plain, K), TextDb.t(plain, "text"))


func test_roster_carries_the_halves_cell_wide_and_only_at_lever_one() -> void:
	var on: BCampaignSession = _to_map({"implantRaid": 1})
	var off: BCampaignSession = _to_map({"implantRaid": 0})
	if on == null or off == null:
		fail_test("no map")
		return
	for g in [on, off]:
		g.c.imps = PackedStringArray(["PLATED", "FILTER", "AUTOLOADER", "NEURAL"])
	var crew: Array = on.raid.raid_crew()
	assert_gt(crew.size(), 0)
	for r in crew:
		if bool(r.get("bot", false)):
			assert_false(r.has("imx"), "a raid bot carries no implants")
			continue
		assert_eq(r["imxI"], ["AUTOLOADER", "NEURAL", "PLATED"], "implant ids sorted, FILTER has no half (cell-wide: every fielded operative)")
		assert_eq(r["imx"], ["IMPCT", "W_RELAY", "W_SANDBAG"])
	for r in off.raid.raid_crew():
		assert_false(r.has("imx") or r.has("imxI"), "implantRaid 0: the roster is SY21's")


func test_session_lever_moves_the_price_the_shop_reads() -> void:
	var g: BCampaignSession = _to_map({"implantRaid": 0})
	if g == null:
		fail_test("no map")
		return
	var d: BImplantData = g.K.implants["PLATED"] as BImplantData
	assert_eq(PriceRules.implant_price("PLATED", g.K), d.price_credits_old, "a session at implantRaid 0 prices the old way")
	g.apply_levers({"implantRaid": 1})
	assert_eq(PriceRules.implant_price("PLATED", g.K), d.price_credits)
