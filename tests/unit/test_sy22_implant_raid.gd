extends GutTest
## SY22 (prototype C4, page v64-1, master lever implantRaid) as G2 left it (SY29, lever scope2): the 18 raid halves are gone from the export
## (an implant is netrun-only and belongs to one operative: test_sy29_g2), but the raid engine's `imx` path (a half = one existing raid
## talent effect, or imxPct percent damage) stays as scaffolding and still reads exactly like the talent. The old prices are `price_base`
## (+ c4PriceAdd while implantRaid, c4Price at scope2 0). Nothing draws from a stream.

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


func test_no_implant_row_carries_a_raid_half_at_g2() -> void:
	var K: TakeoverContent = TakeoverContent.shared()
	assert_eq(_halves().size(), 0, "G2: no raid half in the data")
	assert_eq(K.implants.size(), 54)
	for id in K.implants:
		var d: BImplantData = K.implants[id] as BImplantData
		assert_eq(d.scope, "NETRUN", id)
		assert_eq(d.carrier, "ONE_OPERATIVE", id)
		assert_eq(d.applies_to, PackedStringArray(["NETRUN"]), id)
		assert_true(d.raid_half.is_empty() and d.raid_hook.is_empty() and d.text_full == "", id)
		assert_gt(d.price_credits_old, 0, "%s: the pre-G2 price" % id)
		assert_true(d.price_base > 0 and d.price_base <= d.price_credits_old, id)


func test_each_raid_half_is_the_existing_talent_effect_through_the_one_path() -> void:
	var base: Dictionary = _calc(_state(), [], [])
	for tok in ["W_SANDBAG", "W_PATCH", "W_SPIKE", "W_ACID", "W_FUSE", "W_TRACER", "W_TILL", "W_RELAY", "W_RIG"]:
		var as_half: Dictionary = _calc(_state(), [tok], [])
		var as_talent: Dictionary = _calc(_state(), [], [tok])
		assert_eq(as_half, as_talent, "the half %s reads exactly like the talent" % tok)
		var o: Dictionary = {"tal": ["X"], "imx": [tok, "IMPCT"]}
		assert_eq(TalentWheel.fx_ids(o, RaidContent.shared()), ["X", tok], "%s: fx_ids appends the effect, never the percent token" % tok)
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
	var old: Dictionary = {"scope2": 0, "implPrice2": 0}
	var k0: TakeoverContent = K.with_levers(old)
	assert_eq(d.price_base + K.lv("c4PriceAdd"), d.price_credits_old, "the pre-G2 price of a C4 implant holds the add")
	assert_eq(plain.price_base, plain.price_credits_old, "an implant with no add: the pre-G2 price is the old price")
	assert_eq(PriceRules.implant_price("PLATED", k0), d.price_credits_old, "scope2 0, implantRaid 1, c4Price 1: the pre-G2 price")
	assert_eq(PriceRules.implant_price("PLATED", K.with_levers({"scope2": 0, "implPrice2": 0, "c4Price": 0})), d.price_base, "c4Price 0: the old price")
	assert_eq(PriceRules.implant_price("PLATED", K.with_levers({"scope2": 0, "implPrice2": 0, "implantRaid": 0})), d.price_base, "implantRaid 0: the old price")
	assert_eq(PriceRules.implant_price("PLATED", K.with_levers({"scope2": 0, "implPrice2": 0, "c4PriceAdd": 7})), d.price_base + 7, "c4PriceAdd moves it")
	assert_eq(PriceRules.implant_price("FILTER", K.with_levers({"scope2": 0, "implPrice2": 0, "implantRaid": 0})), plain.price_base, "an implant with no add never changes price")
	assert_eq(PriceRules.implant_price("FILTER", k0), plain.price_base)
	assert_eq(PriceRules.implant_price("PLATED", K.with_levers({"implPrice2": 0})), d.price_base, "scope2 1, implPrice2 0: the old price, no raid add")


func test_tooltip_text_is_the_netrun_text() -> void:
	var K: TakeoverContent = TakeoverContent.shared()
	var d: BImplantData = K.implants["PLATED"] as BImplantData
	assert_eq(BImplantRaid.shown_text(d, K), TextDb.t(d, "text"), "no half is on: the netrun text")
	assert_eq(BImplantRaid.shown_text(d, K.with_levers({"scope2": 0})), TextDb.t(d, "text"), "scope2 0 with no half in the data: the netrun text")


func test_roster_has_no_implant_fields() -> void:
	for lv in [{"implantRaid": 1}, {"implantRaid": 1, "scope2": 0}]:
		var g: BCampaignSession = _to_map(lv)
		if g == null:
			fail_test("no map")
			return
		g.c.imps = PackedStringArray(["PLATED", "FILTER", "AUTOLOADER", "NEURAL"])
		for r in g.raid.raid_crew():
			assert_false(r.has("imx") or r.has("imxI"), "no implant has a raid half: the roster is the talent roster (%s)" % str(lv))


func test_session_lever_moves_the_price_the_shop_reads() -> void:
	var g: BCampaignSession = _to_map({"scope2": 0, "implPrice2": 0, "implantRaid": 0})
	if g == null:
		fail_test("no map")
		return
	var d: BImplantData = g.K.implants["PLATED"] as BImplantData
	assert_eq(PriceRules.implant_price("PLATED", g.K), d.price_base, "a session at implantRaid 0 prices the old way")
	g.apply_levers({"implantRaid": 1})
	assert_eq(PriceRules.implant_price("PLATED", g.K), d.price_credits_old, "implantRaid 1 at scope2 0: the pre-G2 price with the add")
