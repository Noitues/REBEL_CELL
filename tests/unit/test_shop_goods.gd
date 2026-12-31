extends GutTest
## The street's shop sells for the deck the netrun's fights are played with (`FwSeamConfigData.shop_goods`): four-wedge stickers rolled as an elite's are,
## at the prices the old ones had, and nothing that no four-wedge fight knows. A campaign begun before that replays as it was played, and has it from there.

const SEED := 4
const MOST_MOVES := 400

var _dev := false


func before_each() -> void:
	_dev = BCampaignSession.dev_allowed
	BJumpDriver.enable()


func after_each() -> void:
	BCampaignSession.dev_allowed = _dev


## A campaign that stands in its next shop, every fight on the way won; `old`: begun before there was such a shop.
func _in_a_shop(old := false) -> BCampaignSession:
	var gs := BCampaignSession.new_campaign(SEED)
	if old:
		gs.fw_goods_from = BCampaignSession.NEVER
		gs.c.fw_goods = false
	_go_on(gs)
	return gs


func _go_on(gs: BCampaignSession) -> void:
	var d := BJumpDriver.new()
	d.gs = gs
	for i in MOST_MOVES:
		var m := "leave" if gs.c.screen == BCampaignState.SCREEN_SAFE else d.next_move(BJumpDriver.HQ_READY)
		if gs.c.screen == BCampaignState.SCREEN_NETRUN:
			for n in gs.c.street.next_nodes():
				if n.type == StreetNodeState.T_SHOP:
					m = "go:%d" % n.id
		gs.move(m)
		if gs.c.screen == BCampaignState.SCREEN_SAFE:
			return
	fail_test("no shop on the way")


func test_a_shop_sells_stickers_of_the_four_wedge_deck() -> void:
	var gs := _in_a_shop()
	var o := gs.c.offer
	var pool := FwLootConfigData.shipped().pool(FwContent.shared())
	assert_eq(o.buy.size(), 3)
	for i in 3:
		assert_true(pool.has(o.buy[i]))
		assert_eq(o.buy.find(o.buy[i]), i, "no sticker twice")
	assert_eq(_in_a_shop().c.offer.buy, o.buy, "the same seed and moves, the same goods")
	var op := gs.ss.runner()
	var old := op.deck.size()
	var k := o.buy[1]
	var price := gs.ss.sticker_price(k)
	assert_eq(price, {"C": 8, "U": 12, "R": 18}[(FwContent.shared().cards[k] as FwCardData).rarity])
	gs.c.credits = 0
	gs.c.street.unb_credits = price - 1
	assert_eq(gs.move("buy:" + k)["why"], StreetSession.WHY_CREDITS)
	gs.c.street.unb_credits = price
	assert_true(gs.move("buy:" + k)["ok"])
	assert_eq(gs.c.purse(), 0)
	assert_eq(op.fw_cards[-1], k)
	assert_eq(op.deck.size(), old)
	assert_eq(FwStreetAdapter.deck_of(op, gs.c.seed)[-1], k, "the next fight is played with it")
	assert_eq(gs.move("buy:" + k)["why"], StreetSession.WHY_NOT_OFFERED, "once")


func test_what_no_fight_knows_is_not_sold() -> void:
	var gs := _in_a_shop()
	gs.c.credits = 500
	gs.c.imps.append("ETCHING")
	var card := str(gs.ss.runner().deck[0].id)
	var was := JSON.stringify(gs.ss.digest())
	for m: String in ["upgrade:" + card, "transform:" + card, "remove:" + card, "impup:ETCHING"]:
		assert_eq(gs.move(m)["why"], StreetSession.WHY_NOT_OFFERED, m)
	assert_eq(JSON.stringify(gs.ss.digest()), was)


func test_the_goods_are_the_richer_row_and_every_sticker_weighs_the_same() -> void:
	var rng := ProtoRng.from_state(11)
	var n := {"C": 0, "U": 0, "R": 0}
	for i in 1000:
		for k in FwLoot.roll_shop(rng, FwContent.shared()):
			n[(FwContent.shared().cards[k] as FwCardData).rarity] += 1
	var want := FwLootConfigData.shipped().rarity_elite
	for r: String in n:
		assert_almost_eq(n[r] / 30.0, float(want[r]), 4.0, r)


func test_a_save_from_a_shop_loads_as_it_was() -> void:
	var gs := _in_a_shop()
	gs.c.credits = 0  # what is played has to replay: no credits but the run's own
	var g := BCampaignSession.new_campaign(SEED)
	for m: Variant in gs.inputs:
		g.apply_input(m)
	for k in g.c.offer.buy:
		if g.move("buy:" + k)["ok"]:
			break
	var l := _loaded(BCampaignSave.save(g))
	assert_eq(l.c.offer.buy, g.c.offer.buy)
	assert_eq(l.ss.runner().fw_cards, g.ss.runner().fw_cards)
	assert_eq(l.fw_goods_from, 0)


func _loaded(d: Dictionary) -> BCampaignSession:
	var l: Variant = BCampaignSave.load_save(BCampaignSave.from_text(BCampaignSave.to_text(d)))
	assert_true(l is BCampaignSession, str(l))
	return l as BCampaignSession


func test_an_older_campaign_replays_as_played_and_has_the_new_shop_from_then_on() -> void:
	var gs := _in_a_shop(true)
	assert_not_null(gs.K.card(gs.c.offer.buy[0]))
	var bought := ""
	for k in gs.c.offer.buy:
		if bought == "" and gs.move("buy:" + k)["ok"]:
			bought = k
	var old := gs.ss.runner().deck.size()
	var d := BCampaignSave.save(gs)
	d.erase("shopGoods")
	var l := _loaded(d)
	assert_eq(l.ss.runner().deck.size(), old, "what was bought is there")
	assert_true(l.c.fw_goods)
	assert_eq(l.fw_goods_from, l.inputs.size())
	assert_eq(l.c.offer.buy.size(), 0, "the open shop has none of the old deck left")
	assert_eq(l.c.offer.imp_sale, gs.c.offer.imp_sale)
	assert_eq(_loaded(BCampaignSave.save(l)).c.offer.buy.size(), 0, "saved again at once")
	_go_on(l)
	assert_true(FwLootConfigData.shipped().pool(FwContent.shared()).has(l.c.offer.buy[0]), "the next one sells for the fights")
	var again := _loaded(BCampaignSave.save(l))
	assert_eq(again.c.offer.buy, l.c.offer.buy)
	assert_eq(RaidDigest.canon(BRaidState.normalize(again.digest())), RaidDigest.canon(BRaidState.normalize(l.digest())))


func test_a_fight_started_over_keeps_the_shop_it_had() -> void:
	var gs := _in_a_shop()
	var d := BJumpDriver.new()
	d.gs = gs
	for i in MOST_MOVES:
		if gs.c.screen == BCampaignState.SCREEN_FIGHT:
			break
		gs.move("leave" if gs.c.screen == BCampaignState.SCREEN_SAFE else d.next_move(BJumpDriver.HQ_READY))
	var g2: BCampaignSession = gs.restart()
	assert_true(g2.c.fw_goods)
	assert_eq(RaidDigest.canon(BRaidState.normalize(g2.digest())), RaidDigest.canon(BRaidState.normalize(gs.digest())))


func test_an_implant_is_told_of_in_the_words_of_the_fight_it_works_in() -> void:
	var K := TakeoverContent.shared()
	var bmap := FwCampaignMapData.shipped()
	for id: String in bmap.implants:
		var row: FwPerkData = FwContent.shared().perks[bmap.implants[id]]
		assert_eq(ImplantChipDress.description(K.implants[id]), row.line, id)


func test_the_old_fight_keeps_the_old_shop() -> void:
	var gs := BCampaignSession.new_campaign(SEED, null, null, Callable(), true, FwSeamConfigData.FIGHT_TAKEOVER)
	assert_false(gs.c.fw_goods)
	gs = BCampaignSession.new_campaign(SEED)
	assert_true(gs.c.fw_goods)
	gs.netrun_fight = FwSeamConfigData.FIGHT_TAKEOVER
	assert_false(gs.c.fw_goods)
