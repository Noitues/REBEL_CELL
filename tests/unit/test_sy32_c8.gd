extends GutTest
## SY32 (prototype C8, levers rarity5Rule, eventData, eventNew): one offer table for payload rewards (per card 1 rarity draw + 1 card draw on the
## campaign stream, then the shuffle; an empty rarity falls lower, then upward; UNIQUE only in rich class slots, once a campaign), events as data
## (pick by weight, one eligible row = no draw, closed verb set, preview == result, ev: moves), the legacy pins, the bot and the save (format 13).

const Gen := preload("res://tests/unit/test_street_generator.gd")
const FIX := "res://tests/fixtures/b_street/streets_seed3.json"
const SEED: int = 2

var _snap: Dictionary = {}


func before_all() -> void:
	_snap = ((Gen.read_json(FIX) as Dictionary)["streets"] as Array)[0]["start"]


func after_each() -> void:
	BCampaignSession.dev_allowed = false


func _street(levers: Dictionary = {}) -> StreetSession:
	var K: TakeoverContent = TakeoverContent.shared().with_levers(levers)
	var c: BCampaignState = BCampaignState.from_snapshot(_snap)
	var ss := StreetSession.make(c, K)
	var d := StreetState.new()
	d.d_st = int(_snap["district"]["st"])
	d.d_seed = int(_snap["district"]["seed"])
	d.name = String(_snap["district"]["name"])
	ss.start(d, int(_snap["runner"]), StreetSession.gen_options(_snap, K))
	return ss


## A street on the event screen at data event `ev_id` (the pick is not drawn: the offer is set up directly).
func _at_event(ev_id: String, levers: Dictionary = {}) -> StreetSession:
	var ss: StreetSession = _street(levers)
	var o := StreetOfferState.new()
	o.kind = StreetOfferState.K_EVENT
	o.ev = ev_id
	o.ev_new = ev_id != EventRules.EV_STASH
	ss.c.offer = o
	ss.c.screen = BCampaignState.SCREEN_EVENT
	return ss


func _node(type: String, layer: int) -> StreetNodeState:
	var n := StreetNodeState.new()
	n.type = type
	n.layer = layer
	return n


func _row(type: String, tier: String, pc: Array) -> BOfferRowData:
	var r := BOfferRowData.new()
	r.id = StringName("b_offer_row_t")
	r.proto_id = "%s_%s" % [type, tier]
	r.type = type
	r.tier = tier
	r.common = pc[0]
	r.uncommon = pc[1]
	r.rare = pc[2]
	r.epic = pc[3]
	r.unique = pc[4]
	return r


## A content copy whose offer table holds `rows` (the shipped table is never changed).
func _with_rows(K: TakeoverContent, rows: Array) -> TakeoverContent:
	var k2: TakeoverContent = K.with_levers({})
	k2.offer_rows = {}
	for r in rows:
		k2.offer_rows[(r as BOfferRowData).proto_id] = r
	return k2


func test_levers_defaults_and_legacy_pins() -> void:
	var cc: BCampaignConfigData = load(BCampaignSession.CC_PATH) as BCampaignConfigData
	assert_eq([cc.rarity5_rule, cc.event_data, cc.event_new, cc.epic_retag], [1, 1, 1, 0], "C8 defaults: rarity5Rule 1, eventData 1, eventNew 1, epicRetag 0")
	assert_eq([int(TakeoverContent.LEGACY_V56["rarity5Rule"]), int(TakeoverContent.LEGACY_V56["eventData"])], [0, 0], "the goldens' env: rarity5Rule 0, eventData 0")
	TakeoverContent.pin_legacy_levers(true)
	assert_eq([TakeoverContent.shared().lv("rarity5Rule"), TakeoverContent.shared().lv("eventData")], [0, 0], "pinned legacy levers read 0")
	TakeoverContent.pin_legacy_levers(false)
	assert_eq(TakeoverContent.shared().lv("rarity5Rule"), 1, "and are restored")


func test_the_shipped_table_has_every_row_and_rolls_rarity_by_percent() -> void:
	var K: TakeoverContent = TakeoverContent.shared()
	assert_eq(K.offer_rows.size(), 20, "20 offer rows")
	var row: BOfferRowData = K.offer_rows["rack_final_3"]
	assert_eq(RewardRules.roll_rarity(row, 0.0), "common")
	assert_eq(row.percents(), PackedInt32Array([32, 40, 13, 0, 15]), "the tier 3 final rack carries the UNIQUE share (page numbers)")
	assert_eq(RewardRules.roll_rarity(row, 0.319999), "common", "just under the common share")
	assert_eq(RewardRules.roll_rarity(row, 0.32), "uncommon", "the boundary goes to the next rarity")
	assert_eq(RewardRules.roll_rarity(row, 0.71), "uncommon", "common + uncommon = 72")
	assert_eq(RewardRules.roll_rarity(row, 0.72), "rare")
	assert_eq(RewardRules.roll_rarity(row, 0.85), "unique", "an empty epic share is skipped")
	assert_eq(RewardRules.roll_rarity(row, 0.999999), "unique")
	# a type with no row at a tier uses its normal row; HQ and tier 4 read HQ
	assert_eq(RewardRules.offer_row(K, {"type": "supply", "tier": "HQ"}).proto_id, "normal_HQ", "supply has no HQ row")
	assert_eq(RewardRules.offer_row(K, {"type": "elite", "tier": 4}).proto_id, "elite_HQ", "tier 4 reads HQ")
	assert_eq(RewardRules.offer_row(K, {"type": "patrol", "tier": 2}).proto_id, "patrol_2")
	for r in K.offer_rows.values():
		assert_true((r as BOfferRowData).validate().is_empty(), "%s is valid" % (r as BOfferRowData).proto_id)


func test_offer_ctx_by_node_type() -> void:
	var ss: StreetSession = _street()
	var s: StreetState = ss.c.street
	s.patrol = false
	var K: TakeoverContent = ss.K
	assert_eq(RewardRules.offer_ctx(ss.c, _node(StreetNodeState.T_FIGHT, 1), K)["type"], "normal")
	assert_eq(RewardRules.offer_ctx(ss.c, _node(StreetNodeState.T_ELITE, 1), K)["type"], "elite")
	assert_eq(RewardRules.offer_ctx(ss.c, _node(StreetNodeState.T_RACK, s.depth), K)["type"], "rack_final")
	assert_eq(RewardRules.offer_ctx(ss.c, _node(StreetNodeState.T_RACK, s.depth - 1), K)["type"], "rack_mid")
	s.patrol = true
	assert_eq(RewardRules.offer_ctx(ss.c, _node(StreetNodeState.T_FIGHT, 1), K)["type"], "patrol")
	assert_eq(RewardRules.offer_ctx(ss.c, _node(StreetNodeState.T_FIGHT, 1), K)["tier"], clampi(s.d_st, 1, 3))
	s.site_id = BCampaignState.HQ
	assert_eq(RewardRules.offer_ctx(ss.c, _node(StreetNodeState.T_ELITE, 1), K)["tier"], "HQ", "the HQ street reads the HQ tier")
	var off: StreetSession = _street({"rarity5Rule": 0})
	assert_true(RewardRules.offer_ctx(off.c, _node(StreetNodeState.T_FIGHT, 1), off.K).is_empty(), "rarity5Rule 0: no context")


func test_three_card_offer_costs_eight_draws_and_replays() -> void:
	var a: StreetSession = _street()
	var op: BOperativeState = a.runner()
	var ctx: Dictionary = {"type": "elite", "tier": 1}
	var offer: PackedStringArray = RewardRules.roll_offer(a.c, PackedStringArray([op.cls]), 3, true, a.K.lv("rewardClass"), a.K, ctx)
	assert_eq(offer.size(), 3, "three cards")
	var seen: Dictionary = {}
	for k in offer:
		assert_false(seen.has(k), "no duplicate")
		seen[k] = true
	var r := ProtoRng.from_state(int(_snap["rng"]))
	for i in 8:
		r.next_u32()  # 3 x (rarity + card) + the 2-draw shuffle of 3
	assert_eq(a.c.rng.get_state(), r.get_state(), "3 cards = 8 draws on the campaign stream (page: checked)")
	var b: StreetSession = _street()
	var again: PackedStringArray = RewardRules.roll_offer(b.c, PackedStringArray([op.cls]), 3, true, b.K.lv("rewardClass"), b.K, ctx)
	assert_eq(again, offer, "same seed, same offer (seeded replay)")
	# rarity5Rule 0 ignores the context: the old weighted draw
	var old: StreetSession = _street({"rarity5Rule": 0})
	var o0: PackedStringArray = RewardRules.roll_offer(old.c, PackedStringArray([op.cls]), 3, true, old.K.lv("rewardClass"), old.K, ctx)
	var plain: StreetSession = _street({"rarity5Rule": 0})
	assert_eq(o0, RewardRules.roll_offer(plain.c, PackedStringArray([op.cls]), 3, true, plain.K.lv("rewardClass"), plain.K), "lever 0: the context changes nothing")


func test_an_empty_rarity_falls_lower_then_upward() -> void:
	var ss: StreetSession = _street()
	var op: BOperativeState = ss.runner()
	var k_rare: TakeoverContent = _with_rows(ss.K, [_row("normal", "1", [0, 0, 100, 0, 0])])
	var offer: PackedStringArray = RewardRules.roll_offer(ss.c, PackedStringArray([op.cls]), 3, true, ss.K.lv("rewardClass"), k_rare, {"type": "normal", "tier": 1})
	assert_eq(offer.size(), 3, "a rare-only table still fills three slots (the neutral pool has no rare: it falls lower)")
	for k in offer:
		assert_true(ss.K.card(k).rarity in ["rare", "uncommon", "common"], "an offered card has a table rarity")
	var k_epic: TakeoverContent = _with_rows(ss.K, [_row("normal", "1", [0, 0, 0, 100, 0])])
	var s2: StreetSession = _street()
	var up: PackedStringArray = RewardRules.roll_offer(s2.c, PackedStringArray([op.cls]), 3, true, s2.K.lv("rewardClass"), k_epic, {"type": "normal", "tier": 1})
	assert_eq(up.size(), 3, "no epic card exists: every slot falls to a lower rarity")


func test_unique_only_rich_class_slots_once_per_campaign() -> void:
	var ss: StreetSession = _street()
	var op: BOperativeState = ss.runner()
	var all_unique: TakeoverContent = _with_rows(ss.K, [_row("rack_final", "3", [0, 0, 0, 0, 100])])
	var ctx: Dictionary = {"type": "rack_final", "tier": 3}
	var rich: PackedStringArray = RewardRules.roll_offer(ss.c, PackedStringArray([op.cls]), 3, true, ss.K.lv("rewardClass"), all_unique, ctx)
	var n_uq: int = 0
	for k in rich:
		if ss.K.card(k).unique:
			n_uq += 1
			assert_eq(String(ss.K.card(k).unique_def.get("class", "")), op.cls, "a unique of the runner's class")
	assert_eq(n_uq, ss.K.lv("uniquePerCampaign"), "at most uniquePerCampaign (1) unique in one offer, even at 100 percent")
	var s2: StreetSession = _street()
	var plain: PackedStringArray = RewardRules.roll_offer(s2.c, PackedStringArray([op.cls]), 3, false, s2.K.lv("rewardClass"), all_unique, ctx)
	for k in plain:
		assert_false(s2.K.card(k).unique, "a not rich offer never shows a unique")
	var s3: StreetSession = _street()
	s3.c.uq_found = "X"
	var found: PackedStringArray = RewardRules.roll_offer(s3.c, PackedStringArray([op.cls]), 3, true, s3.K.lv("rewardClass"), all_unique, ctx)
	for k in found:
		assert_false(s3.K.card(k).unique, "once the campaign's unique is found none is offered")


func test_taking_a_unique_from_the_table_adds_its_cost_and_marks_it_found() -> void:
	var ss: StreetSession = _street()
	var uq: String = ""
	for k in ss.K.rules.card_order:
		if ss.K.card(k).unique and String(ss.K.card(k).unique_def.get("class", "")) == ss.runner().cls:
			uq = k
			break
	assert_ne(uq, "", "the runner's class has a unique")
	var o := StreetOfferState.new()
	o.kind = StreetOfferState.K_REWARD
	o.for_op = ss.runner().id
	o.for_cls = ss.runner().cls
	o.cards = PackedStringArray([uq])
	o.imp_taken = true
	ss.c.offer = o
	ss.c.screen = BCampaignState.SCREEN_REWARD
	var n0: int = ss.runner().deck.size()
	var junk: PackedStringArray = RewardRules.unique_junk(uq, ss.K)
	var r: Dictionary = ss.move("card:%s" % uq)
	assert_true(bool(r["ok"]), str(r))
	assert_eq(ss.runner().deck.size(), n0 + 1 + junk.size(), "the card and its junk cost join the deck")
	assert_eq(ss.c.uq_found, uq, "the campaign's unique is marked")


func test_event_pick_one_row_no_draw_else_one_weighted_draw() -> void:
	var one: StreetSession = _street({"eventNew": 0})
	var st0: int = one.c.rng.get_state()
	var e: BEventData = EventRules.pick(one.c, one.K)
	assert_eq(e.proto_id, "EV_STASH", "eventNew 0: only the dead drop is eligible")
	assert_eq(one.c.rng.get_state(), st0, "one eligible row = NO draw")
	assert_true(one.c.ev_seen.has("EV_STASH"), "the pick is recorded as seen")
	var many: StreetSession = _street()
	var el: Array = EventRules.eligible(many.c, many.K, 1)
	assert_eq(el.map(func(x: BEventData) -> String: return x.proto_id), ["EV_BLACK_MARKET", "EV_CRATE", "EV_FIXER_FAVOR", "EV_STASH"], "four rows, sorted by id")
	var r := ProtoRng.from_state(int(_snap["rng"]))
	var x: float = r.next_float() * 22.0
	var want: String = ""
	for row in el:
		x -= float((row as BEventData).weight)
		if x < 0.0:
			want = (row as BEventData).proto_id
			break
	assert_eq(EventRules.pick(many.c, many.K).proto_id, want, "one draw x = next * 22, cumulative over the sorted ids")
	assert_eq(many.c.rng.get_state(), r.get_state(), "exactly one draw")
	# the weights show over many seeds: EV_STASH (10 of 22) is the most common
	var counts: Dictionary = {}
	for i in 220:
		var s: StreetSession = _street()
		s.c.rng = ProtoRng.from_state(1000 + i)
		var id: String = EventRules.pick(s.c, s.K).proto_id
		counts[id] = int(counts.get(id, 0)) + 1
	assert_gt(int(counts["EV_STASH"]), int(counts["EV_CRATE"]), "weight 10 beats weight 4: %s" % str(counts))
	assert_eq(counts.size(), 4, "every row comes up")


func test_event_requires_and_once() -> void:
	var ss: StreetSession = _street()
	var K: TakeoverContent = ss.K.with_levers({})
	var evs: Dictionary = K.events.duplicate()
	var t_once := BEventData.new()
	t_once.proto_id = "T_ONCE"
	t_once.tiers = [1]
	t_once.weight = 1
	t_once.once = true
	var t_seen := BEventData.new()
	t_seen.proto_id = "T_SEEN"
	t_seen.tiers = [1]
	t_seen.weight = 1
	t_seen.requires = {"seen": ["EV_STASH"]}
	var t_held := BEventData.new()
	t_held.proto_id = "T_HELD"
	t_held.tiers = [1]
	t_held.weight = 1
	t_held.requires = {"held": ["NO_SUCH_IMPLANT"], "class": [ss.runner().cls]}
	evs["T_ONCE"] = t_once
	evs["T_SEEN"] = t_seen
	evs["T_HELD"] = t_held
	K.events = evs
	var ids := func() -> Array:
		return EventRules.eligible(ss.c, K, 1).map(func(x: BEventData) -> String: return x.proto_id)
	assert_true(ids.call().has("T_ONCE"), "once: eligible until seen")
	ss.c.ev_seen.append("T_ONCE")
	assert_false(ids.call().has("T_ONCE"), "once: never again this campaign")
	assert_false(ids.call().has("T_SEEN"), "requires seen: not before EV_STASH was seen")
	ss.c.ev_seen.append("EV_STASH")
	assert_true(ids.call().has("T_SEEN"), "requires seen: after it")
	assert_false(ids.call().has("T_HELD"), "requires held: an implant not held")
	ss.c.imps.append("NO_SUCH_IMPLANT")
	assert_true(ids.call().has("T_HELD"), "requires held + class: met")
	assert_false(EventRules.eligible(ss.c, K, 2).has(t_once), "a tier outside `tiers` is not eligible")


func test_event_rows_use_the_closed_verb_set_only() -> void:
	for e in TakeoverContent.shared().events.values():
		assert_true((e as BEventData).validate().is_empty(), "%s validates" % (e as BEventData).proto_id)
	var bad := BEventData.new()
	bad.id = &"b_event_bad"
	bad.proto_id = "BAD"
	bad.label = "bad"
	bad.weight = 1
	bad.tiers = [1]
	bad.options = [{"id": "a", "cost": {"verb": "NONE"}, "loss": [{"verb": "LOSE_HEALTH", "n": 2}], "gain": [{"verb": "CREDITS", "n": 1}], "needs": []}]
	var errs: PackedStringArray = bad.validate()
	assert_eq(errs.size(), 1, "an unknown verb is refused: %s" % str(errs))
	assert_true(errs[0].contains("LOSE_HEALTH"), "and named")


func test_preview_equals_result_for_every_fixed_option() -> void:
	# EV_FIXER_FAVOR scrub: cost 5, Heat down by shopHeatDown
	var ss: StreetSession = _at_event("EV_FIXER_FAVOR")
	ss.c.credits = 40
	ss.c.heat = 30
	var opt: Dictionary = (ss.K.events["EV_FIXER_FAVOR"] as BEventData).option("scrub")
	var pv: Dictionary = EventRules.preview(ss, opt)
	var cr0: int = ss.c.purse()
	var h0: int = ss.c.heat
	assert_true(bool(ss.move("ev:scrub")["ok"]))
	assert_eq(cr0 - ss.c.purse(), int(pv["cost"]["n"]), "the credits paid are the previewed cost")
	assert_eq(h0 - ss.c.heat, int(pv["gain"][0]["n"]), "the Heat dropped is the previewed gain")
	assert_eq(ss.c.screen, BCampaignState.SCREEN_NETRUN, "the street goes on")
	# the dirty job: Heat +5 for 8 credits
	var jb: StreetSession = _at_event("EV_FIXER_FAVOR")
	jb.c.heat = 10
	var jopt: Dictionary = (jb.K.events["EV_FIXER_FAVOR"] as BEventData).option("job")
	var jp: Dictionary = EventRules.preview(jb, jopt)
	var u0: int = jb.c.street.unb_credits
	assert_true(bool(jb.move("ev:job")["ok"]))
	assert_eq(jb.c.heat - 10, int(jp["loss"][0]["n"]), "Heat up by the previewed loss")
	assert_eq(jb.c.street.unb_credits - u0, int(jp["gain"][0]["n"]), "the previewed credits are gained")
	# the black market sell: lose a card, +5 credits (a deck above 6 cards)
	var sl: StreetSession = _at_event("EV_BLACK_MARKET")
	var op: BOperativeState = sl.runner()
	while op.deck.size() <= EventRules.SELL_DECK_MIN:
		op.deck.append(TakeoverCardState.make(900 + op.deck.size(), op.deck[0].k, 0))
	var sopt: Dictionary = (sl.K.events["EV_BLACK_MARKET"] as BEventData).option("sell")
	var sp: Dictionary = EventRules.preview(sl, sopt)
	var victim: TakeoverCardState = EventRules.sellable(sl)[0]
	var n0: int = op.deck.size()
	var u1: int = sl.c.street.unb_credits
	assert_true(bool(sl.move("ev:sell:%d" % victim.id)["ok"]))
	assert_eq(op.deck.size(), n0 - 1, "a card left the deck")
	assert_eq(sl.c.street.unb_credits - u1, int(sp["gain"][0]["n"]), "the previewed credits are gained")
	# the black market buy: 8 credits, then a card offer (the supply page of the table)
	var by: StreetSession = _at_event("EV_BLACK_MARKET")
	by.c.credits = 30
	var bopt: Dictionary = (by.K.events["EV_BLACK_MARKET"] as BEventData).option("buy")
	var bp: Dictionary = EventRules.preview(by, bopt)
	var c1: int = by.c.purse()
	assert_true(bool(by.move("ev:buy")["ok"]))
	assert_eq(c1 - by.c.purse(), int(bp["cost"]["n"]))
	assert_eq(by.c.screen, BCampaignState.SCREEN_REWARD, "CARD_OFFER opens the card page")
	assert_true(by.c.offer.supply, "a supply-type offer")
	assert_eq(by.c.offer.tbl["type"], "supply", "rolled on the supply row of the table")
	assert_eq(by.c.offer.cards.size(), 3)


func test_ev_refusals_and_leave() -> void:
	var ss: StreetSession = _at_event("EV_FIXER_FAVOR")
	ss.c.credits = 0
	ss.c.street.unb_credits = 0
	ss.c.heat = 30
	var r: Dictionary = ss.move("ev:scrub")
	assert_false(bool(r["ok"]), "5 credits short")
	assert_eq(r["why"], StreetSession.WHY_EVENT)
	ss.c.heat = 0
	assert_false(bool(ss.move("ev:nonsense")["ok"]), "an unknown option")
	assert_false(bool(ss.move("heal")["ok"]) and ss.c.screen != BCampaignState.SCREEN_EVENT, "TERMINAL moves are not ev: moves")
	assert_true(bool(ss.move("ev:leave")["ok"]), "leave is always legal")
	assert_eq(ss.c.screen, BCampaignState.SCREEN_NETRUN)
	var sell: StreetSession = _at_event("EV_BLACK_MARKET")
	var op: BOperativeState = sell.runner()
	while op.deck.size() > EventRules.SELL_DECK_MIN:
		op.deck.pop_back()
	assert_false(bool(sell.move("ev:sell:%d" % op.deck[0].id)["ok"]), "a deck of six cannot sell")


func test_random_outcome_is_one_draw_and_a_listed_outcome() -> void:
	var ss: StreetSession = _at_event("EV_CRATE")
	ss.c.credits = 20
	var opt: Dictionary = (ss.K.events["EV_CRATE"] as BEventData).option("pry")
	var pv: Dictionary = EventRules.preview(ss, opt)
	assert_eq((pv["outcomes"] as Array).size(), 4, "a RANDOM option lists its outcomes")
	var seen: Dictionary = {}
	for i in 60:
		var s: StreetSession = _at_event("EV_CRATE")
		s.c.rng = ProtoRng.from_state(500 + i)
		s.c.credits = 20
		var res: Dictionary = EventRules.apply(s, opt, "")
		assert_eq(int(res["cost"]["n"]), 3, "the 3 credits are the cost")
		assert_eq((res["gain"] as Array).size(), 1, "exactly one outcome applies (the fallback covers an effect that cannot)")
		seen[String(res["gain"][0]["verb"])] = true
	assert_true(seen.has("CREDITS"), "the common outcome comes up: %s" % str(seen.keys()))
	assert_gt(seen.size(), 1, "the others do too")


func test_stash_keeps_its_own_moves_and_digest() -> void:
	var ss: StreetSession = _at_event(EventRules.EV_STASH)
	assert_false(ss.c.offer.ev_new)
	assert_eq(ss.c.offer.digest()["ev"], "EV_STASH", "the digest says which row")
	assert_false(bool(ss.move("ev:leave")["ok"]), "the dead drop has no ev: moves")
	var n: StreetSession = _at_event("EV_CRATE")
	assert_eq(n.c.offer.digest(), {"ev": "EV_CRATE", "evNew": true, "street": true})


func test_bot_picks_as_the_page_bot() -> void:
	var ss: StreetSession = _at_event("EV_FIXER_FAVOR")
	ss.c.credits = 40
	ss.c.heat = 45
	assert_eq(EventRules.bot_move(ss), "ev:scrub", "Heat 40+: scrub the trail")
	ss.c.heat = 10
	assert_eq(EventRules.bot_move(ss), "ev:leave", "credits and low Heat but no job: leave")
	var poor: StreetSession = _at_event("EV_FIXER_FAVOR")
	poor.c.credits = 0
	poor.c.street.unb_credits = 0
	poor.c.heat = 10
	assert_eq(EventRules.bot_move(poor), "ev:job", "low Heat, under 20 credits: the dirty job")
	var cr: StreetSession = _at_event("EV_CRATE")
	cr.c.credits = 25
	assert_eq(EventRules.bot_move(cr), "ev:pry", "20+ credits: pry")
	var bm: StreetSession = _at_event("EV_BLACK_MARKET")
	bm.c.credits = 35
	assert_eq(EventRules.bot_move(bm), "ev:buy", "30+ credits: buy")


func test_a_campaign_at_the_shipped_levers_plays_to_the_end_and_replays() -> void:
	var maker: Callable = BCitySource.maker()
	var a := BCampaignBot.new()
	var ra: Dictionary = a.play(SEED, {}, maker)
	assert_true(bool(ra["end"]), "the bot reaches an end screen: %s" % str(ra["failure"]))
	var b := BCampaignBot.new()
	var rb: Dictionary = b.play(SEED, {}, maker)
	assert_eq([rb["moves"], rb["kind"]], [ra["moves"], ra["kind"]], "same seed, same game (seeded replay)")
	assert_eq(RaidDigest.canon(BRaidState.normalize(b.gs.digest())), RaidDigest.canon(BRaidState.normalize(a.gs.digest())), "and the same digest")
	# a save of the finished game loads to the same digest (format 13 says the C8 levers)
	var sv: Dictionary = BCampaignSave.save(a.gs)
	assert_eq([sv["rarity5Rule"], sv["eventData"], sv["eventNew"]], [1, 1, 1])
	var loaded: Variant = BCampaignSave.load_save(sv, null, null, maker)
	assert_true(loaded is BCampaignSession, str(loaded))


func test_save_format_13_migrates_older_saves_to_the_v71_rules() -> void:
	assert_gte(BCampaignSave.VERSION, 13)  # SY34 raised the format to 14; this test covers the format-13 migration
	var gs := BCampaignSession.new_campaign(SEED)
	var sv: Dictionary = BCampaignSave.save(gs)
	assert_eq([sv["rarity5Rule"], sv["eventData"], sv["eventNew"]], [1, 1, 1], "a new save says the C8 levers")
	var old: Dictionary = sv.duplicate(true)
	old["version"] = 12
	old["rarity5Rule"] = 1  # a format 12 save never carries it; a stray flag is read as 0
	var r: Variant = BCampaignSave.load_save(old)
	assert_true(r is BCampaignSession, str(r))
	if r is BCampaignSession:
		assert_eq([(r as BCampaignSession).K.lv("rarity5Rule"), (r as BCampaignSession).K.lv("eventData")], [0, 0], "replays at rarity5Rule 0 / eventData 0")
	var z: Dictionary = sv.duplicate(true)
	z["rarity5Rule"] = 0
	z["eventData"] = 0
	var r0: Variant = BCampaignSave.load_save(z)
	assert_true(r0 is BCampaignSession and (r0 as BCampaignSession).K.lv("rarity5Rule") == 0, "a format 13 save at lever 0 loads at lever 0")
