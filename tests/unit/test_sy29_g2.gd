extends GutTest
## SY29 (prototype G2, page v69-1, master lever scope2, second lever implPrice2): the twelve cell doctrines are CAMPAIGN rules only (nothing
## reaches a fight cfg, a raid roster or a raid lever, except the preview-only wave preview), an implant is carried by one operative and is
## active when that operative runs the street, implants cost implPriceLo to implPriceHi (24 to 36), SUPPLY LINES opens a payload page at a netrun start. scope2 0 = the
## v68-3 rules (the C1 + C3 faces, the LEAK combo, the SCORCHED EARTH bank, no carriers, the old prices).

const SEED: int = 2
const GHOST := "b_cell_doctrine_ghost"
const OPEN := "b_cell_doctrine_open_source"
const LEAK := "b_cell_doctrine_leak"
const HARD := "b_cell_doctrine_hardline"
const ENTR := "b_cell_doctrine_entrench"
const SCORCH := "b_cell_doctrine_scorched"
const SUPPLY := "b_cell_doctrine_supply_lines"
const EARLY := "b_cell_doctrine_early_warning"
const DEEP := "b_cell_doctrine_deep_bench"
const SAFE := "b_cell_doctrine_safehouse"
const BLACK := "b_cell_doctrine_black_budget"
const DISC := "b_cell_doctrine_discipline"
const ALL: Array[String] = [OPEN, LEAK, EARLY, DISC, SCORCH, SUPPLY, DEEP, SAFE, BLACK, HARD, ENTR, GHOST]

var _maker: Callable = Callable()


func before_all() -> void:
	_maker = BCitySource.maker()


func after_each() -> void:
	BCampaignSession.dev_allowed = false
	BCampaignSession.roster_rule_override = -1


## A city campaign driven by the jump pilot to the map (null when it never gets there).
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


## A second operative in the crew (a clone of the first with its own id) so a carrier can differ from the runner.
func _two(g: BCampaignSession) -> void:
	if g.c.crew.size() < 2:
		var o: BOperativeState = BOperativeState.from_digest(JSON.parse_string(JSON.stringify(g.c.crew[0].digest())))
		o.id = g.c.oid_n
		g.c.oid_n += 1
		o.cs = "TWO"
		g.c.crew.append(o)


## Puts the stickers `ids` on wedges 0.. (no wedge cracked) and recomputes the effects.
func _place(g: BCampaignSession, ids: Array) -> void:
	g.c.doc = {}
	g.c.root_dmg = [] as Array[int]
	g.c.hq_hp = g.c.hq_max
	for i in ids.size():
		g.c.doc[i] = ids[i]
	g.cell.refresh()


func _tier1(g: BCampaignSession) -> Dictionary:
	for s in g.c.sites:
		if int(s["tier"]) == 1 and String(s["state"]) != "claimed":
			return s
	return {}


# ---------------------------------------------------------------- the lever and the data

func test_the_levers_and_the_twelve_stickers() -> void:
	var g: BCampaignSession = _to_map()
	if g == null:
		fail_test("no map")
		return
	assert_eq(g.cc.scope2, 1)
	assert_eq(g.cc.impl_price2, 1)
	assert_eq([g.cc.impl_price_lo, g.cc.impl_price_hi, g.cc.black_budget_off, g.cc.deep_bench_add, g.cc.safehouse_add, g.cc.early_warn_rounds], [24, 36, 2, 1, 1, 1])  # implPriceLo / Hi 24 / 36: designer "a bit cheaper" (game-v2 a9f790849)
	assert_eq(g.K.lv("scope2"), 1, "the content levers follow (scope2 reaches the shop prices and the fight)")
	for id in ALL:
		assert_true(g.cell.offered(id), "%s is offered at scope2 1" % id)
		assert_true(g.cell.combo_parts(BCellDoctrine.doc_of(id)).is_empty(), "%s: no combo" % id)
	var old: BCampaignSession = _to_map({"scope2": 0, "implPrice2": 0})
	assert_eq(old.K.lv("scope2"), 0)
	var offered: int = 0
	for id in BCellDoctrine.ids():
		if old.cell.offered(id):
			offered += 1
	assert_eq(offered, 7, "scope2 0: the seven stickers of v68-3")
	assert_eq(old.cell.combo_parts(BCellDoctrine.doc_of(LEAK)).size(), 2, "scope2 0: LEAK is the GHOST + OPEN SOURCE combo again")


func test_every_sticker_adds_one_campaign_key_and_nothing_reaches_a_fight_or_a_raid() -> void:
	var g: BCampaignSession = _to_map()
	if g == null:
		fail_test("no map")
		return
	_place(g, [])
	var op: BOperativeState = g.c.crew[0]
	var base_lv: String = JSON.stringify(g.raid.ws_lv())
	var base_crew: String = JSON.stringify(g.raid.raid_crew())
	for id in ALL:
		_place(g, [id])
		for k in g.c.doc_fx.keys():
			var ks: String = String(k)
			assert_true(ks.begins_with("d:") or ["reward_cards", "route_preview", "bench_xp_pct"].has(ks), "%s: key %s is a campaign key" % [id, ks])
		assert_eq(g.c.doc_fx.size(), 1, "%s: one key" % id)
		assert_eq(JSON.stringify(g.raid.ws_lv()), base_lv, "%s: the raid levers are unchanged" % id)
		assert_eq(JSON.stringify(g.raid.raid_crew()), base_crew, "%s: the raid roster is unchanged" % id)
		var q: TakeoverFightRequest = StreetSession.street_request(g.c, g.K, op, StreetNodeState.T_FIGHT, 1, "bunker", "", 10, 10, 1)
		assert_eq(q.ghost, 0, "%s: no corp wedge starts ours" % id)
	_place(g, ALL)
	assert_eq(JSON.stringify(g.raid.raid_crew()), base_crew, "all twelve at once: the raid roster is unchanged")
	assert_eq(g.c.doc_combos.size(), 0, "no combo at scope2 1")
	# scope2 0 reads the C1 + C3 faces again
	g.apply_levers({"scope2": 0})
	_place(g, [HARD])
	assert_true(g.c.doc_fx.has("lever:devBarHp"), "scope2 0: HARDLINE raises the barricade lever")
	_place(g, [SCORCH])
	assert_eq(g.c.doc_fx, {"scorch": 1}, "scope2 0: SCORCHED EARTH is the v61 bank")


func test_a_cracked_wedge_switches_a_sticker_off() -> void:
	var g: BCampaignSession = _to_map()
	if g == null:
		fail_test("no map")
		return
	_place(g, [DEEP])
	assert_true(g.c.doc_on(BCellDoctrine.PID_DEEP_BENCH))
	g.c.hq_hp = g.c.hq_max - 1
	g.c.root_dmg = [0] as Array[int]
	g.cell.refresh()
	assert_false(g.c.doc_on(BCellDoctrine.PID_DEEP_BENCH), "a cracked wedge adds nothing")


# ---------------------------------------------------------------- the twelve rules

func test_leak_shows_the_next_raid_one_step_earlier() -> void:
	var g: BCampaignSession = _to_map()
	if g == null:
		fail_test("no map")
		return
	_place(g, [])
	assert_true(g.cell.leak_route().is_empty(), "no LEAK: nothing shown")
	_place(g, [LEAK])
	g.c.raid_q = [] as Array[int]
	var mark: Dictionary = g.raid.next_thr()
	assert_false(mark.is_empty())
	var lk: Dictionary = g.cell.leak_route()
	assert_false(bool(lk["queued"]))
	assert_true(bool(lk.get("early", false)), "the route of the raid at the next unfired mark")
	assert_eq(int(lk["mark"]), int(mark["mark"]))
	assert_eq(JSON.stringify(lk["route"]), JSON.stringify(g.raid.route_for(int(mark["mark"]))), "preview == the route the raid will take")
	g.c.raid_q = [int(mark["mark"])] as Array[int]
	var q: Dictionary = g.cell.leak_route()
	assert_true(bool(q["queued"]) and not q.has("early"), "a queued raid shows as before")
	# scope2 0: the combo of GHOST + OPEN SOURCE on touching wedges
	g.apply_levers({"scope2": 0})
	_place(g, [GHOST, OPEN])
	assert_eq(g.c.doc_combos.size(), 1, "scope2 0: GHOST + OPEN SOURCE make the LEAK combo")
	assert_gte(g.cell.fx("route_preview"), 1)
	g.apply_levers({"scope2": 1})
	_place(g, [GHOST, OPEN])
	assert_eq(g.c.doc_combos.size(), 0, "scope2 1: no combo")


func test_early_warning_shows_the_wave_preview_one_round_further() -> void:
	var g: BCampaignSession = _to_map()
	if g == null:
		fail_test("no map")
		return
	_place(g, [])
	assert_eq(g.raid.wave_pre(), 0)
	_place(g, [EARLY])
	assert_eq(g.raid.wave_pre(), 1)
	var K: RaidContent = RaidContent.shared()
	var cases: Array = BRaidState.normalize((JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/b_raid/crafted.json")) as Dictionary)["cases"])
	var s: BRaidState = BRaidState.from_page(cases[0]["start"], K.cfg, K)
	var a: int = RaidSetup.peek_last_round(s, K)
	assert_eq(RaidSetup.peek_last_round(s, K, g.raid.wave_pre()), mini(s.lv.rounds, a + 1), "one more round, never past the last")


func test_deep_bench_and_safehouse_move_the_caps_only() -> void:
	var g: BCampaignSession = _to_map()
	if g == null:
		fail_test("no map")
		return
	_place(g, [])
	var r0: int = g.roster_cap()
	var a0: int = g.active_max()
	var lv0: String = JSON.stringify(g.raid.ws_lv())
	_place(g, [DEEP])
	assert_eq([g.roster_cap(), g.active_max()], [r0 + 1, a0])
	_place(g, [SAFE])
	assert_eq([g.roster_cap(), g.active_max()], [r0, a0 + 1])
	assert_eq(JSON.stringify(g.raid.ws_lv()), lv0, "no raid lever and no slot is added")
	g.apply_levers({"scope2": 0})
	_place(g, [DEEP, SAFE])
	assert_eq([g.roster_cap(), g.active_max()], [r0, a0], "scope2 0: nothing")


func test_black_budget_and_hardline_price_the_hq_actions_and_the_listed_price_is_the_charge() -> void:
	var g: BCampaignSession = _to_map()
	if g == null:
		fail_test("no map")
		return
	g.old_raid_out = false  # a campaign of the old raid: only it sells `inv`
	_place(g, [])
	var base: Dictionary = {"inv": g.K.lv("buyInv"), "dev": g.K.lv("buyDevStar"), "depot": g.K.lv("buyDepot"), "vault": g.K.lv("buyVault"), "repair": g.K.lv("repairCost")}
	for w in base:
		assert_eq(g.ws_cost(w), int(base[w]), "no doctrine: %s" % w)
	_place(g, [BLACK])
	var off: int = g.cc.black_budget_off
	for w in base:
		assert_eq(g.ws_cost(w), maxi(1, int(base[w]) - off), "BLACK BUDGET: %s" % w)
	assert_eq(g.shop_hq_cost(), g.K.lv("shopHqCost"), "the safehouse shop is not an HQ action")
	assert_eq(g.ws_order_cost(1), g.ws_order_cost(1, true) + off, "the raid shop's order price is unchanged, the workshop's is not")
	assert_eq(g.ws_slot_cost(), g.K.lv("buySlot") - off)
	# preview == result: the buy spends exactly the listed price
	g.c.credits = 500
	var c0: int = g.c.credits
	assert_true(g.ws_why("inv", "").is_empty())
	assert_true(bool(g.move("ws:inv")["ok"]))
	assert_eq(c0 - g.c.credits, g.ws_cost("inv") + 0, "the charge is the listed price (the first buy: the price read before the move)")
	# HARDLINE halves a /root repair, rounded up, after BLACK BUDGET
	g.apply_levers({"blackBudgetOff": 3})
	_place(g, [HARD])
	assert_eq(g.ws_cost("repair"), int(ceil(float(base["repair"]) / 2.0)))
	assert_eq(g.shop_hq_cost(), int(ceil(float(g.K.lv("shopHqCost")) / 2.0)))
	assert_eq(g.ws_cost("inv"), int(base["inv"]), "other buys unchanged")
	_place(g, [HARD, BLACK])
	assert_eq(g.ws_cost("repair"), int(ceil(float(maxi(1, int(base["repair"]) - 3)) / 2.0)), "both: less, then half")
	g.apply_levers({"blackBudgetOff": 99})
	for w in base:
		assert_eq(g.ws_cost(w), 1 if w != "repair" else 1, "never below 1 (%s)" % w)
	g.apply_levers({"scope2": 0})
	for w in base:
		assert_eq(g.ws_cost(w), int(base[w]), "scope2 0: no discount (%s)" % w)


func test_a_repair_spends_the_listed_halved_price() -> void:
	var g: BCampaignSession = _to_map()
	if g == null:
		fail_test("no map")
		return
	g.c.hq_hp = g.c.hq_max - 2
	g.cell.sync()
	var w: int = 0
	while g.c.root_dmg.has(w):
		w += 1
	g.c.doc = {w: HARD}
	g.cell.refresh()
	assert_true(g.c.doc_on(BCellDoctrine.PID_HARDLINE))
	g.c.credits = 100
	var want: int = g.ws_cost("repair")
	assert_eq(want, int(ceil(float(g.K.lv("repairCost")) / 2.0)))
	assert_true(g.ws_why("repair", "").is_empty())
	var c0: int = g.c.credits
	assert_true(bool(g.move("ws:repair")["ok"]))
	assert_eq(c0 - g.c.credits, want)


func test_entrench_makes_a_restation_free_and_scorched_earth_keeps_a_cell_on_a_taken_site() -> void:
	var g: BCampaignSession = _to_map()
	if g == null:
		fail_test("no map")
		return
	g.stn()
	_place(g, [])
	assert_eq(g.move_free(), g.K.lv("pinRule") == 0 or g.K.lv("pinRule") == 2)
	var before: bool = g.move_free()
	_place(g, [ENTR])
	assert_true(g.move_free(), "ENTRENCH: the move is free")
	g.apply_levers({"scope2": 0})
	_place(g, [ENTR])
	assert_eq(g.move_free(), before, "scope2 0: no change")
	g.apply_levers({"scope2": 1})
	# SCORCHED EARTH
	var s: Dictionary = _tier1(g)
	var op: BOperativeState = g.c.crew[0]
	s["state"] = "claimed"
	g.c.stn_at[op.id] = s["id"]
	var target: Dictionary = {}
	for id in g.nbr_ids(String(s["id"])):
		var t: Dictionary = g.c.site(String(id))
		if not t.is_empty() and String(t["id"]) != String(s["id"]):
			target = t
			break
	assert_false(target.is_empty())
	_place(g, [])
	assert_true(bool(g.reach_info(op, target)["ok"]), "a claimed site launches next to itself")
	s["state"] = "taken"
	var ri: Dictionary = g.reach_info(op, target)
	assert_false(bool(ri["ok"]), "a disabled (taken) site launches nothing without the doctrine")
	g.raid.stn_fallback()
	assert_eq(g.c.station_of(op.id), BCampaignState.HQ, "and the cell falls back to HQ")
	g.c.stn_at[op.id] = s["id"]
	_place(g, [SCORCH])
	assert_true(bool(g.reach_info(op, target)["ok"]), "SCORCHED EARTH: the netrun starts from the disabled site")
	assert_false(bool(g.reach_info(op, target)["remote"]))
	g.raid.stn_fallback()
	assert_eq(g.c.station_of(op.id), String(s["id"]), "SCORCHED EARTH: the cell is not pulled back to HQ")
	assert_eq(g.cell.fx("scorch"), 0, "the old scorch bank is not there at scope2 1")
	g.c.hq_hp = g.c.hq_max - 1
	g.c.root_dmg = [0] as Array[int]
	g.cell.refresh()
	assert_false(bool(g.reach_info(op, target)["ok"]), "a cracked wedge switches it off")


func test_ghost_protocol_makes_the_first_netrun_after_a_raid_free_of_heat() -> void:
	var g: BCampaignSession = _to_map()
	if g == null:
		fail_test("no map")
		return
	_place(g, [GHOST])
	var site: Dictionary = _tier1(g)
	assert_eq([g.c.ghost_arm, g.c.ghost_live], [0, 0], "no raid yet")
	assert_eq(g.clear_heat(site), g.K.lv("heatWin"), "outside the netrun the old numbers")
	g.cell.after_raid(false, false, false, {})
	assert_eq(g.c.ghost_arm, 1, "any raid arms it")
	assert_true(g.c.ghost_go())
	assert_eq(g.clear_heat(site), g.K.lv("heatWin"), "armed is not live: the preview is the old number")
	assert_true(bool(g.move("site:%s@%d" % [site["id"], g.c.crew[0].id])["ok"]))
	assert_eq([g.c.ghost_arm, g.c.ghost_live], [0, 1], "the launch uses it up")
	assert_true(g.c.ghost_on())
	assert_eq(g.clear_heat(site), 0, "inside it: no Heat for completing (preview == result: the same function)")
	assert_eq(g.ss.elite_heat(), 0)
	assert_eq(g.ss.death_heat(g.c.street), 0)
	g.to_city(true)
	assert_eq(g.c.ghost_live, 0, "back in the city: not live")
	assert_false(g.c.ghost_go(), "only one netrun")
	assert_eq(g.clear_heat(site), g.K.lv("heatWin"))
	# scope2 0: no arming
	g.apply_levers({"scope2": 0})
	g.cell.after_raid(false, false, false, {})
	assert_eq(g.c.ghost_arm, 0, "scope2 0: a raid arms nothing")


func test_supply_lines_opens_a_payload_page_before_the_first_node() -> void:
	var g: BCampaignSession = _to_map()
	if g == null:
		fail_test("no map")
		return
	_place(g, [])
	var site: Dictionary = _tier1(g)
	var op: BOperativeState = g.c.crew[0]
	assert_true(bool(g.move("site:%s@%d" % [site["id"], op.id])["ok"]))
	assert_eq(g.c.screen, BCampaignState.SCREEN_NETRUN, "no SUPPLY LINES: the street opens at once")
	g.to_city(true)
	_place(g, [SUPPLY])
	var d0: int = op.fw_cards.size()
	assert_true(bool(g.move("site:%s@%d" % [site["id"], op.id])["ok"]))
	assert_eq(g.c.screen, BCampaignState.SCREEN_REWARD)
	var o: StreetOfferState = g.c.offer
	assert_true(o.supply and o.cards.size() == 3 and o.for_op == op.id and o.imp_taken and not o.card_taken)
	assert_true(bool(o.digest().get("supply", false)), "the digest says it is a supply page")
	var again: BCampaignSession = _to_map()
	_place(again, [SUPPLY])
	assert_true(bool(again.move("site:%s@%d" % [site["id"], again.c.crew[0].id])["ok"]))
	assert_eq(Array(again.c.offer.cards), Array(o.cards), "the offer is seeded: the same campaign offers the same")
	# reroll, then take a card: it joins the deck and the street map opens
	g.c.credits = 100
	var cr0: int = g.c.credits
	assert_true(bool(g.move("reroll")["ok"]))
	assert_lt(g.c.credits, cr0, "a reroll costs credits")
	var k: String = g.c.offer.cards[0]
	assert_true(bool(g.move("card:%s" % k)["ok"]))
	assert_eq(g.c.screen, BCampaignState.SCREEN_NETRUN)
	assert_null(g.c.offer)
	assert_eq(op.fw_cards.size(), d0 + 1)
	# skipping is legal; OPEN SOURCE adds a card
	g.to_city(true)
	_place(g, [SUPPLY, OPEN])
	assert_true(bool(g.move("site:%s@%d" % [site["id"], op.id])["ok"]))
	assert_eq(g.c.offer.cards.size(), 4, "SUPPLY LINES + OPEN SOURCE: four cards")
	assert_true(bool(g.move("card:skip")["ok"]))
	assert_eq(g.c.screen, BCampaignState.SCREEN_NETRUN)
	assert_eq(op.fw_cards.size(), d0 + 1, "a skip adds nothing")


# ---------------------------------------------------------------- implants: carriers and prices

func test_an_implant_goes_to_the_runner_else_the_operative_with_the_fewest() -> void:
	var g: BCampaignSession = _to_map()
	if g == null:
		fail_test("no map")
		return
	_two(g)
	var a: BOperativeState = g.c.crew[0]
	var b: BOperativeState = g.c.crew[1]
	g.c.imps = PackedStringArray()
	g.c.imp_own = {}
	assert_null(g.c.street)
	g.give_imp("PLATED")
	g.give_imp("SNARE")
	var lo: int = mini(a.id, b.id)
	assert_eq(int(g.c.imp_own["PLATED"]), lo, "outside a netrun: the operative with the fewest (the lowest id on a tie)")
	assert_ne(int(g.c.imp_own["SNARE"]), lo, "the second goes to the other operative")
	var site: Dictionary = _tier1(g)
	assert_true(bool(g.move("site:%s@%d" % [site["id"], b.id])["ok"]))
	g.give_imp("NEURAL")
	assert_eq(int(g.c.imp_own["NEURAL"]), b.id, "inside a netrun the runner carries what it earns")


func test_a_street_fight_brings_only_the_runners_implants_and_a_lost_carrier_passes_on() -> void:
	var g: BCampaignSession = _to_map()
	if g == null:
		fail_test("no map")
		return
	_two(g)
	var a: BOperativeState = g.c.crew[0]
	var b: BOperativeState = g.c.crew[1]
	g.c.imps = PackedStringArray(["PLATED", "SNARE", "NEURAL"])
	g.c.imp_own = {"PLATED": a.id, "SNARE": b.id, "NEURAL": a.id}
	var qa: TakeoverFightRequest = StreetSession.street_request(g.c, g.K, a, StreetNodeState.T_FIGHT, 1, "bunker", "", 10, 10, 1)
	var qb: TakeoverFightRequest = StreetSession.street_request(g.c, g.K, b, StreetNodeState.T_FIGHT, 1, "bunker", "", 10, 10, 1)
	assert_eq(Array(qa.imps), ["PLATED", "NEURAL"], "operative A runs with the implants A carries")
	assert_eq(Array(qb.imps), ["SNARE"], "operative B with its own")
	assert_eq(qa.imps.size() + qb.imps.size(), g.c.imps.size(), "every implant is active for exactly one runner")
	# a lost carrier's implants pass to the lowest id
	var lowest: BOperativeState = a if a.id < b.id else b
	var other: BOperativeState = b if lowest == a else a
	g.c.crew.erase(other)
	var q: TakeoverFightRequest = StreetSession.street_request(g.c, g.K, lowest, StreetNodeState.T_FIGHT, 1, "bunker", "", 10, 10, 1)
	assert_eq(q.imps.size(), 3, "the lost carrier's implants pass to the lowest id")
	# scope2 0: the whole cell brings them (no carrier rule)
	var old: BCampaignSession = _to_map({"scope2": 0, "implPrice2": 0})
	_two(old)
	old.c.imps = PackedStringArray(["PLATED", "SNARE", "NEURAL"])
	old.c.imp_own = {"PLATED": old.c.crew[0].id, "SNARE": old.c.crew[1].id, "NEURAL": old.c.crew[0].id}
	var qo: TakeoverFightRequest = StreetSession.street_request(old.c, old.K, old.c.crew[1], StreetNodeState.T_FIGHT, 1, "bunker", "", 10, 10, 1)
	assert_eq(qo.imps.size(), 3, "scope2 0: every implant is brought by every runner")


func test_implants_cost_lo_to_hi_by_the_old_value_order_through_one_rule() -> void:
	var K: TakeoverContent = TakeoverContent.shared()
	var rows: Array = []
	for k in K.implants:
		if (K.implants[k] as BImplantData).fw_only:  # FWB34: the nine four-wedge implants carry the flat placeholder price, no G2 table row
			continue
		rows.append([(K.implants[k] as BImplantData).price_base, String(k)])
	rows.sort_custom(func(x: Array, y: Array) -> bool: return int(x[0]) < int(y[0]) or (int(x[0]) == int(y[0]) and String(x[1]) < String(y[1])))
	assert_eq(rows.size(), 54)
	var last: int = 0
	for i in rows.size():
		var p: int = PriceRules.implant_price(String(rows[i][1]), K)
		assert_gte(p, last, "monotone in the old value order")
		last = p
		if i == 0:
			assert_eq(p, int(K.lever("implPriceLo")))
		if i == rows.size() - 1:
			assert_eq(p, int(K.lever("implPriceHi")))
		assert_eq(p, (K.implants[String(rows[i][1])] as BImplantData).price_credits, "the shipped price_credits is the table value")
	var k2: TakeoverContent = K.with_levers({"implPriceLo": 10, "implPriceHi": 20})
	assert_eq(PriceRules.implant_price(String(rows[0][1]), k2), 10)
	assert_eq(PriceRules.implant_price(String(rows[53][1]), k2), 20)
	var k0: TakeoverContent = K.with_levers({"implPrice2": 0})
	for r in rows:
		assert_eq(PriceRules.implant_price(String(r[1]), k0), int(r[0]), "implPrice2 0: the old price (no raid add)")
	var kk: TakeoverContent = K.with_levers({"scope2": 0, "implPrice2": 0})
	for r in rows:
		assert_eq(PriceRules.implant_price(String(r[1]), kk), int(r[0]), "scope2 0: the price before C4")


# ---------------------------------------------------------------- a save replays it

func test_a_save_replays_the_doctrine_carriers_and_prices_at_scope2_1() -> void:
	var g: BCampaignSession = _to_map()
	if g == null:
		fail_test("no map")
		return
	var d0 := BJumpDriver.new()
	d0.gs = g
	for i in 300:
		if g.c.screen == BCampaignState.SCREEN_NRWARD:
			break
		var m: String = d0.next_move(BJumpDriver.HQ_READY)
		if m == "" or not bool(g.move(m)["ok"]):
			break
	assert_eq(g.c.screen, BCampaignState.SCREEN_NRWARD)
	assert_eq(g.c.doc_offer.size(), 3)
	assert_true(bool(g.move("doc:pick:0@11")["ok"]))
	var sv: Dictionary = BCampaignSave.save(g)
	assert_eq(int(sv["scope2"]), 1)
	var h: Variant = BCampaignSave.load_save(sv, null, null, _maker)
	assert_true(h is BCampaignSession, str(h))
	if not h is BCampaignSession:
		return
	var c2: BCampaignState = (h as BCampaignSession).c
	assert_eq(c2.doc, g.c.doc)
	assert_eq(c2.doc_fx, g.c.doc_fx)
	assert_eq(c2.imp_own, g.c.imp_own, "the carriers replay from the inputs")
	assert_eq(c2.ghost_arm, g.c.ghost_arm)
