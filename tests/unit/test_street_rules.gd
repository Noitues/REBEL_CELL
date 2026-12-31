extends GutTest
## Slice S5 rules: the unique roll (33 / 66 / 100 % by the data, one draw then a shuffle on the same stream, the
## dominant build first), every price rule (rising per operative, flat per rarity, implants by value, uniques cost),
## refusals say why, a buy for the only eligible operative needs no choice, the safety net once, operative loss is
## permanent, run health carries over the street, maskTypes on / off, ties by id.

const Gen := preload("res://tests/unit/test_street_generator.gd")
const FIX := "res://tests/fixtures/b_street/streets_seed3.json"

var K: TakeoverContent = null
var snap: Dictionary = {}


func before_all() -> void:
	K = TakeoverContent.shared()
	snap = ((Gen.read_json(FIX) as Dictionary)["streets"] as Array)[0]["start"]


## A campaign at the first street of seed 3 (two operatives), the street started for the runner.
func _street() -> StreetSession:
	var c: BCampaignState = BCampaignState.from_snapshot(snap)
	var ss := StreetSession.make(c, K)
	var d := StreetState.new()
	d.d_st = int(snap["district"]["st"])
	d.d_seed = int(snap["district"]["seed"])
	d.name = String(snap["district"]["name"])
	ss.start(d, int(snap["runner"]), StreetSession.gen_options(snap, K))
	return ss


func test_unique_chance_is_the_data_rule() -> void:
	assert_eq([K.lv("uniquePct1"), K.lv("uniquePct2"), K.lv("uniquePct3")], [33, 66, 100], "the shipped unique chances")
	assert_eq(RewardRules.unique_pct(0, K), K.lv("uniquePct1"))
	assert_eq(RewardRules.unique_pct(1, K), K.lv("uniquePct2"))
	assert_eq(RewardRules.unique_pct(2, K), K.lv("uniquePct3"))
	assert_eq(RewardRules.unique_pct(5, K), K.lv("uniquePct3"), "the third and later visits use the third chance")


func test_unique_roll_hits_by_the_one_draw_and_offers_the_dominant_build_first() -> void:
	var hits: int = 0
	for seed in range(1, 61):
		var c: BCampaignState = BCampaignState.from_snapshot(snap)
		c.seed = seed
		var op: BOperativeState = c.crew[0]
		var roll: int = ProtoNum.js_floor(ProtoRng.from_state(ProtoRng.unique_roll_seed(seed, 0)).next_float() * 100.0)
		var r: Dictionary = RewardRules.unique_roll(c, op, "site", K)
		assert_eq(not r.is_empty(), roll < K.lv("uniquePct1"), "seed %d: hit iff roll < chance" % seed)
		assert_eq(c.uq_sites.size(), 1, "every visit counts")
		if not r.is_empty():
			hits += 1
			assert_eq((r["opts"] as Array).size(), K.lv("uniqueOffer"))
			assert_eq(int(r["idx"]), 1)
	assert_between(hits, 8, 32, "about a third of 60 first visits hit")
	# The third visit always hits (100 %) unless a unique was found already.
	var c3: BCampaignState = BCampaignState.from_snapshot(snap)
	c3.uq_sites = PackedStringArray(["a", "b"])
	assert_false(RewardRules.unique_roll(c3, c3.crew[0], "c", K).is_empty())
	c3.uq_sites = PackedStringArray(["a", "b"])
	c3.uq_found = "x"
	assert_true(RewardRules.unique_roll(c3, c3.crew[0], "c", K).is_empty(), "one unique per campaign")
	# Score: a deck dominated by one build gets that build's unique first.
	var c4: BCampaignState = BCampaignState.from_snapshot(snap)
	c4.uq_sites = PackedStringArray(["a", "b"])
	var op4: BOperativeState = c4.crew[0]
	var bid: String = ""
	for k in K.rules.card_order:
		if K.card(k).unique and String(K.card(k).unique_def["class"]) == op4.cls and K.builds.has(String(K.card(k).unique_def["build"])):
			bid = String(K.card(k).unique_def["build"])
			break
	var bcards: Array = Array((K.builds[bid] as BBuildData).cards).filter(func(k: String) -> bool: return K.card(k).rarity != RewardRules.RARITY_START and K.builds.keys().all(func(o: Variant) -> bool: return String(o) == bid or not (K.builds[o] as BBuildData).cards.has(k)))
	assert_gt(bcards.size(), 0, "cards only build %s uses" % bid)
	for i in 10:
		op4.deck.append(TakeoverCardState.make(900 + i, bcards[i % bcards.size()], 0))
	var r4: Dictionary = RewardRules.unique_roll(c4, op4, "c", K)
	assert_eq(String(K.card(String(r4["opts"][0])).unique_def["build"]), bid, "the dominant build's unique leads")


func test_prices_rise_per_operative_and_cards_are_flat() -> void:
	var c: BCampaignState = BCampaignState.from_snapshot(snap)
	var a: BOperativeState = c.crew[0]
	var b: BOperativeState = c.crew[1]
	var r0: int = PriceRules.remove_price(a, K)
	assert_eq(r0, K.lv("shopRemove"))
	a.bump_use(BOperativeState.USE_REMOVE)
	assert_eq(PriceRules.remove_price(a, K), r0 + K.lv("removeStep"), "removal rises with that operative's removals")
	assert_eq(PriceRules.remove_price(b, K), r0, "another operative's price is its own")
	var card := TakeoverCardState.make(1, a.deck[0].k, 0)
	var u1: int = PriceRules.upgrade_price(card, a, K)
	assert_eq(u1, K.lv("shopUpgrade"))
	PriceRules.bump_up(card, a)
	assert_eq(PriceRules.upgrade_price(card, a, K), u1 + K.lv("upgStep"))
	card.up = 1
	assert_eq(PriceRules.upgrade_price(card, a, K), K.lv("shopUpgrade") + K.lv("upg2Add"), "++ has its own base")
	assert_eq(PriceRules.transform_price(a, K), K.lv("transformPrice"))
	a.bump_use(BOperativeState.USE_TRANSFORM)
	assert_eq(PriceRules.transform_price(a, K), K.lv("transformPrice") + K.lv("transformStep"))
	for r in RewardRules.RARITY_LETTER.keys():
		for k in K.rules.neutral_cards:
			if K.card(k).rarity == r:
				assert_eq(PriceRules.card_price(k, K), K.lv("priceCard%s" % RewardRules.RARITY_LETTER[r]), "flat per rarity: %s" % k)
	assert_eq(PriceRules.reroll_price(2, K), K.lv("rerollBase") + 2 * K.lv("rerollStep"))
	assert_eq(PriceRules.patch_price(1, K), K.lv("patchCost") + K.lv("patchStep"))


func test_implants_are_priced_by_value_and_never_rise() -> void:
	var c: BCampaignState = BCampaignState.from_snapshot(snap)
	var prices: Dictionary = {}
	for k in K.rules.implant_order:
		prices[k] = PriceRules.implant_price(k, K)
		assert_eq(prices[k], (K.implants[k] as BImplantData).price_credits)
	var distinct: Dictionary = {}
	for v in prices.values():
		distinct[v] = true
	assert_gt(distinct.size(), 2, "implants are priced one by one")
	c.imps = PackedStringArray(K.rules.implant_order.slice(0, 5))
	for k in K.rules.implant_order:
		assert_eq(PriceRules.implant_price(k, K), prices[k], "an implant's price does not rise")
	var up0: int = PriceRules.implant_up_price(c, K)
	c.imp_up.append(c.imps[0])
	assert_eq(PriceRules.implant_up_price(c, K), up0 + K.lv("impUpStep"), "the implant upgrade rises per implant upgraded")


func test_uniques_cost() -> void:
	var junk_n: int = 0
	var maxhp_n: int = 0
	var c: BCampaignState = BCampaignState.from_snapshot(snap)
	var ss := StreetSession.make(c, K)
	var o: BOperativeState = c.crew[0]
	var base: int = ss.run_max_hp(o)
	for k in K.rules.card_order:
		var d: BCardData = K.card(k)
		if not d.unique:
			continue
		var cost: Dictionary = d.unique_def["cost"]
		if String(cost["k"]) == RewardRules.UQ_COST_JUNK:
			junk_n += 1
			assert_eq(RewardRules.unique_junk(k, K).size(), int(cost["n"]), "%s adds its junk" % k)
		if String(cost["k"]) == StreetSession.UQ_COST_MAXHP:
			maxhp_n += 1
			o.deck.append(TakeoverCardState.make(999, k, 0))
			assert_eq(ss.run_max_hp(o), base - int(cost["n"]), "%s lowers the run's max health" % k)
			o.deck.pop_back()
	assert_gt(junk_n, 0)
	assert_gt(maxhp_n, 0)


func test_refused_shop_moves_say_why() -> void:
	var ss: StreetSession = _street()
	var c: BCampaignState = ss.c
	c.offer = StreetOfferState.new()
	c.offer.kind = StreetOfferState.K_SHOP
	c.offer.buy = PackedStringArray([K.rules.neutral_cards[0]])
	c.screen = BCampaignState.SCREEN_SAFE
	c.credits = 0
	var r: Dictionary = ss.move("buy:" + K.rules.neutral_cards[0])
	assert_false(r["ok"])
	assert_eq(r["why"], StreetSession.WHY_CREDITS)
	assert_eq(r["price"], PriceRules.card_price(K.rules.neutral_cards[0], K))
	assert_eq(r["have"], 0)
	assert_eq(ss.move("buy:" + K.rules.neutral_cards[1])["why"], StreetSession.WHY_NOT_OFFERED)
	assert_eq(ss.move("remove:99999")["why"], StreetSession.WHY_NO_CARD)
	assert_eq(ss.move("patch")["why"], StreetSession.WHY_FULL)
	assert_eq(ss.move("fly")["why"], StreetSession.WHY_UNKNOWN)
	c.offer.free_ok = true
	var n0: int = ss.runner().deck.size()
	assert_true(ss.move("buy:" + K.rules.neutral_cards[0])["ok"], "the free card action of a first tier-1 visit")
	assert_eq(ss.runner().deck.size(), n0 + 1)


func test_a_buy_for_the_only_eligible_operative_needs_no_choice() -> void:
	var c: BCampaignState = BCampaignState.from_snapshot(snap)
	var a: BOperativeState = c.crew[0]
	var only: String = ""
	for k in (K.classes[a.cls] as BClassData).class_pool:
		var shared := false
		for o in c.crew:
			if o != a and (K.classes[o.cls] as BClassData).class_pool.has(k):
				shared = true
		if not shared and not K.rules.neutral_cards.has(k):
			only = k
			break
	var t: Dictionary = PriceRules.buy_target(c, only, 0, K)
	assert_eq(t.get("op"), a, "the only eligible operative gets the card")
	var t2: Dictionary = PriceRules.buy_target(c, K.rules.neutral_cards[0], 0, K)
	assert_eq(t2["why"], "choose_operative", "two eligible operatives: the refusal names the choice")
	assert_eq((t2["ops"] as Array).size(), c.crew.size())
	assert_eq(PriceRules.buy_target(c, K.rules.neutral_cards[0], c.crew[1].id, K).get("op"), c.crew[1])


func _lose_fight(ss: StreetSession) -> void:
	var n: StreetNodeState = ss.c.street.next_nodes()[0]
	assert_true(ss.enter_node(n)["ok"])
	if not n.is_fight():
		ss.c.street.cur = n.id
		ss.start_fight(n)
	ss.c.fight.outcome = "lost"
	ss.c.fight.rhp = 0
	assert_true(ss.move("continue")["ok"])


func test_safety_net_once_then_the_operative_is_lost_for_good() -> void:
	var ss: StreetSession = _street()
	var c: BCampaignState = ss.c
	var op: BOperativeState = ss.runner()
	var deck0: Array = op.deck_tags()
	op.deck.append(TakeoverCardState.make(777, K.rules.neutral_cards[0], 0))
	c.street.unb_credits = 9
	_lose_fight(ss)
	assert_false(c.safety_net, "the net is used")
	assert_eq(op.deck_tags(), deck0, "the deck of the last bank comes back")
	assert_eq(c.street.unb_credits, 0, "unbanked loot is gone")
	assert_true(c.offer.saved)
	assert_true(ss.move("continue")["ok"])
	assert_eq(ss.over, StreetSession.OVER_DEAD)
	# The next lost street: no net, the operative is gone for good.
	var d := StreetState.new()
	d.d_st = 1
	d.d_seed = 5
	ss.start(d, op.id, StreetGenerator.options())
	var crew_n: int = c.crew.size()
	_lose_fight(ss)
	assert_null(c.op(op.id), "the operative left the crew")
	assert_true(c.lost_ops.has(op.cs))
	assert_eq(c.crew.size(), crew_n - 1)


func test_run_health_carries_over_the_street() -> void:
	var ss: StreetSession = _street()
	var c: BCampaignState = ss.c
	assert_eq(c.street.hp, c.street.max_hp)
	assert_eq(c.street.max_hp, ss.run_max_hp(ss.runner()), "run health = runHp<class> + runHpPerLv x (lv - 1)")
	var n: StreetNodeState = c.street.next_nodes()[0]
	ss.enter_node(n)
	c.fight.outcome = "won"
	c.fight.rhp = c.street.max_hp - 7
	ss.move("continue")
	assert_eq(c.street.hp, c.street.max_hp - 7, "the fight's end health is the street's")
	ss.move("card:skip")
	if c.screen == BCampaignState.SCREEN_REWARD:
		ss.move("imp:skip")
	var n2: StreetNodeState = c.street.next_nodes()[0]
	if n2.is_fight():
		assert_eq(ss.fight_request(n2).rhp0, c.street.max_hp - 7, "the next fight starts at that health (no refill)")


## Wins the first node of the street with a raid queued, then takes the reward: the screen after the node.
func _node_with_a_queued_raid() -> String:
	var ss: StreetSession = _street()
	var c: BCampaignState = ss.c
	var n: StreetNodeState = c.street.next_nodes()[0]
	assert_true(ss.enter_node(n)["ok"])
	if not n.is_fight():
		c.street.cur = n.id
		ss.start_fight(n)
	c.fight.outcome = "won"
	c.fight.rhp = c.street.max_hp
	assert_true(ss.move("continue")["ok"])
	c.raid_q.append(0)
	ss.move("card:skip")
	if c.screen == BCampaignState.SCREEN_REWARD:
		ss.move("imp:skip")
	assert_eq(ss.over, "", "the street goes on")
	assert_eq(c.raid_q.size(), 1, "the raid stays queued either way")
	return c.screen


func test_a_raid_never_starts_inside_a_street() -> void:
	# v39 (designer 2026-11-15, lever raidWaitStreet): the queued raid waits for the street end; 0 = the v38 interlude.
	var keep: Variant = K.levers["raidWaitStreet"]
	assert_eq(int(keep), 1, "the shipped rule: raids wait")
	assert_eq(_node_with_a_queued_raid(), BCampaignState.SCREEN_NETRUN, "the next node, no raid briefing")
	K.levers["raidWaitStreet"] = 0
	assert_eq(_node_with_a_queued_raid(), BCampaignState.SCREEN_BRIEF, "v38: the raid briefing between two nodes")
	K.levers["raidWaitStreet"] = keep


func test_mask_types_hides_the_wheel() -> void:
	var ss: StreetSession = _street()
	var n: StreetNodeState = ss.c.street.next_nodes()[0]
	var keep: Variant = K.levers["maskTypes"]
	K.levers["maskTypes"] = 0
	assert_eq(StreetSession.shown_wheel(n, K), n.arch)
	K.levers["maskTypes"] = 1
	assert_eq(StreetSession.shown_wheel(n, K), "", "masked until the fight opens")
	K.levers["maskTypes"] = keep


func test_dominant_builds_break_ties_by_id() -> void:
	var ids: Array = K.builds.keys()
	ids.sort()
	var a: BBuildData = K.builds[ids[1]]
	var b: BBuildData = K.builds[ids[0]]
	var deck: Array[TakeoverCardState] = []
	var i: int = 0
	for k in a.cards:
		if K.card(k).rarity != RewardRules.RARITY_START and not b.cards.has(k) and i < 3:
			deck.append(TakeoverCardState.make(i, k, 0))
			i += 1
	var j: int = 0
	for k in b.cards:
		if K.card(k).rarity != RewardRules.RARITY_START and not a.cards.has(k) and j < 3:
			deck.append(TakeoverCardState.make(10 + j, k, 0))
			j += 1
	var dom: PackedStringArray = RewardRules.dom_builds(deck, K)
	assert_eq(dom[0], String(ids[0]), "equal counts: the lower build id first")
