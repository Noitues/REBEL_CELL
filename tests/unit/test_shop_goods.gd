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
	var gs := BCampaignSession.new_campaign(SEED, null, null, Callable(), true, "", not old)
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
	for m: String in ["upgrade:" + card, "transform:" + card, "impup:ETCHING"]:
		assert_eq(gs.move(m)["why"], StreetSession.WHY_NOT_OFFERED, m)
	assert_eq(JSON.stringify(gs.ss.digest()), was)


func test_only_what_was_won_can_be_removed_or_sold() -> void:
	var gs := _in_a_shop()
	var op := gs.ss.runner()
	op.fw_cards = PackedStringArray(["RANGE", "SPIKE", "RANGE"])
	var began := FwStreetAdapter.deck_of(op, gs.c.seed).size() - 3
	gs.c.credits = 0
	gs.c.street.unb_credits = PriceRules.remove_price(op, gs.K)
	assert_eq(gs.move("remove:3")["why"], StreetSession.WHY_NO_CARD)
	assert_true(gs.move("remove:0")["ok"])
	assert_eq(op.fw_cards, PackedStringArray(["SPIKE", "RANGE"]))
	assert_eq(gs.c.purse(), 0)
	assert_eq(gs.move("remove:0")["why"], StreetSession.WHY_CREDITS)
	var sell: Dictionary = (gs.K.events["EV_BLACK_MARKET"] as BEventData).option("sell")
	assert_eq(EventRules.choices(gs.ss, sell).size(), 2)
	EventRules.apply(gs.ss, sell, "1")
	assert_eq(op.fw_cards, PackedStringArray(["SPIKE"]))
	assert_eq(gs.c.purse(), 5)
	EventRules.apply(gs.ss, sell, "0")
	assert_ne(EventRules.why(gs.ss, sell, "0"), "", "the deck it began with is not for sale")
	assert_eq(FwStreetAdapter.deck_of(op, gs.c.seed).size(), began)


func test_a_sticker_before_the_first_room_and_the_black_markets_are_for_the_fight() -> void:
	var gs := _in_a_shop()
	var pool := FwLootConfigData.shipped().pool(FwContent.shared())
	gs.ss.supply_offer(gs.ss.runner())
	assert_eq(gs.c.offer.cards.size(), 3)
	for k in gs.c.offer.cards:
		assert_true(pool.has(k), k)
	gs.c.doc_fx[BCellDoctrineData.FX_REWARD_CARDS] = 1
	gs.c.credits = 50
	assert_true(gs.move("reroll")["ok"])
	assert_eq(gs.c.offer.cards.size(), 4, "OPEN SOURCE: one more")
	var k := gs.c.offer.cards[3]
	assert_true(gs.move("card:" + k)["ok"])
	assert_eq(gs.c.op(gs.c.street.op).fw_cards[-1], k)


func test_nothing_is_upgraded_anywhere() -> void:
	var gs := _in_a_shop()
	gs.c.offer = StreetOfferState.new()
	gs.c.street.hp = gs.c.street.max_hp
	assert_true(gs.ss.stash_leave_why().is_empty(), "a stash without its UPGRADE can be left")
	assert_false(gs.ss.stash_upgrade_why("").is_empty())
	var pry: Dictionary = (gs.K.events["EV_CRATE"] as BEventData).option("pry")
	for o: Dictionary in EventRules.preview(gs.ss, pry)["outcomes"]:
		for g: Dictionary in o["gain"]:
			assert_ne(g["verb"], EventRules.V_UPGRADE_RANDOM)
	gs.c.credits = 1000
	gs.c.imps.append("ETCHING")
	for i in 60:
		var before := gs.c.purse()
		var got: Array = EventRules.apply(gs.ss, pry, "")["gain"]
		assert_eq(got.size(), 1)
		if got[0]["verb"] == EventRules.V_CREDITS:
			assert_eq(gs.c.purse(), before - 3 + 9)
		gs.roll_netrun_reward()
		assert_false(gs.c.nr.any(func(e: Dictionary) -> bool: return e["kind"] == "impup"))
	assert_true(gs.ss.runner().deck.all(func(x: TakeoverCardState) -> bool: return x.up == 0))


func test_an_implant_without_a_rule_is_never_offered() -> void:
	assert_true(FwStreetAdapter.is_dropped("REGULATOR"))
	assert_false(FwStreetAdapter.is_dropped("ETCHING"))
	var gs := _in_a_shop()
	assert_false(RewardRules.roll_imps(gs.c, 999, gs.K).has("REGULATOR"))
	gs.c.fw_goods = false
	assert_true(RewardRules.roll_imps(gs.c, 999, gs.K).has("REGULATOR"), "in the old fight it has one")


## The last rack of a tier 3 street gives its four-wedge offer like any other, and by the old rule a unique, whose card the fights are then played with.
func test_the_last_rack_of_a_tier_3_street() -> void:
	var gs := _in_a_shop()
	var d := BJumpDriver.new()
	d.gs = gs
	for i in MOST_MOVES:
		var n := gs.c.street.node(gs.c.street.cur)
		if gs.c.screen == BCampaignState.SCREEN_FIGHT and n.type == StreetNodeState.T_RACK and n.layer == gs.c.street.depth:
			break
		gs.move("leave" if gs.c.screen == BCampaignState.SCREEN_SAFE else d.next_move(BJumpDriver.HQ_READY))
	gs.c.street.d_st = 3
	gs.c.uq_force = true
	var last := gs.c.street.node(gs.c.street.cur)
	var deck := gs.ss.runner().deck.size()
	while gs.c.screen == BCampaignState.SCREEN_FIGHT:
		gs.move(d.next_move(BJumpDriver.HQ_READY))
	var o := gs.c.offer
	assert_eq(last.type, StreetNodeState.T_RACK)
	assert_false(o.power_pick)
	assert_false(o.loot.is_empty())
	assert_eq(o.cards.size(), 3)
	assert_eq((o.uq["opts"] as Array).size(), 3)
	_the_fullest_page_is_in_the_picture(gs)
	var u := String(o.uq["opts"][0])
	var op := gs.c.op(o.for_op)
	assert_true(gs.move("uniq:" + u)["ok"])
	assert_eq(gs.c.uq_found, u)
	assert_eq(op.deck.size(), deck + 1)
	assert_true(FwStreetAdapter.deck_of(op, gs.c.seed).has((FwContent.shared().perks[u] as FwPerkData).card))
	assert_true(RewardRules.unique_roll(gs.c, op, "another", gs.K).is_empty(), "one in a campaign")


func test_what_a_sticker_does_stands_under_it() -> void:
	var gs := _in_a_shop()
	gs.ss.supply_offer(gs.ss.runner())
	var longest := ""
	for id: String in FwLootConfigData.shipped().pool(FwContent.shared()):
		if longest == "" or FwCardWords.of(FwContent.shared().cards[id]).length() > FwCardWords.of(FwContent.shared().cards[longest]).length():
			longest = id
	gs.c.offer.cards[2] = longest
	var page := BRewardScreen.new()
	page.size = Vector2(1280, 720)
	add_child_autofree(page)
	page.refresh(gs)
	var told := page.find_child("Told", true, false) as Label
	var reroll := page.find_child("Move_reroll", true, false) as Control
	assert_almost_eq(page._book.get_rect().get_center().x, 640.0, 1.0, "the book lies in the middle")
	for k in gs.c.offer.cards:
		var st := page.items["card:" + k] as BRewardSticker
		st.mouse_entered.emit()
		assert_string_contains(told.text, FwCardWords.of(st.fw_data), k)
		var middle := st.position.x + st.size.x * 0.5
		assert_between(middle, told.position.x, told.position.x + told.size.x, k + ": over its own words")
		assert_lte(told.get_global_rect().position.y + told.get_minimum_size().y, reroll.get_global_rect().position.y, k + ": clear of REROLL")


func test_the_note_of_a_stashed_implant_is_clear_of_its_ring() -> void:
	var gs := _in_a_shop()
	var o := StreetOfferState.new()
	o.kind = StreetOfferState.K_EVENT
	o.imp = "ACIDTIP"
	gs.c.offer = o
	gs.c.screen = BCampaignState.SCREEN_EVENT
	var page := BRewardScreen.new()
	page.size = Vector2(1280, 720)
	add_child_autofree(page)
	page.refresh(gs)
	var chip := page.items["implant"] as Control
	var note := page.find_child(ImplantChipDress.POST_NAME, true, false) as Control
	assert_gte(note.position.x, chip.size.x * 1.14, "beside the whole box its ring goes round")


## Programs, an implant and uniques on one page: everything with its own name and words, and in the picture.
func _the_fullest_page_is_in_the_picture(gs: BCampaignSession) -> void:
	var o := gs.c.offer
	var none := o.imps
	o.imps = PackedStringArray(["ACIDTIP"])
	var page := BRewardScreen.new()
	page.size = Vector2(1280, 720)
	add_child_autofree(page)
	page.refresh(gs)
	_look_over(page, o)
	o.imps = none


func _look_over(page: BRewardScreen, o: StreetOfferState) -> void:
	var book := page.find_child("NotebookBook", true, false) as Control
	var told := page.find_child("Told", true, false) as Label
	var picture := Rect2(Vector2.ZERO, page.size)
	assert_true(picture.encloses((page.find_child("Move_reroll", true, false) as Control).get_global_rect()), "REROLL is in the picture")
	for u: String in o.uq["opts"]:
		var st := page.items["uniq:" + u] as BRewardSticker
		assert_not_null(st.fw_data, u + " has the face of its card")
		st.mouse_entered.emit()
		assert_ne(told.text, "", u + " says what it does")
		assert_lte(told.get_global_rect().position.y + told.get_minimum_size().y, book.get_global_rect().end.y - 12.0, u + ": its words are on the page")


func test_what_the_hacks_stole_weakens_the_hq_boss() -> void:
	var gs := _in_a_shop()
	var n := StreetNodeState.new()
	n.id = 9001
	n.type = StreetNodeState.T_BOSS
	n.layer = gs.c.street.depth
	gs.ss.start_fight(n)
	var plain := gs.ss.fw.state
	gs.c.hacks = PackedStringArray(["ARMOR", "KILL"])
	gs.ss.start_fight(n)
	var s := gs.ss.fw.state
	assert_eq(plain.wedges.size(), s.wedges.size())
	for i in s.wedges.size():
		var a: FwWedge = plain.wedges[i]
		var b: FwWedge = s.wedges[i]
		assert_eq(b.hp, a.hp - (gs.K.lv("hackBossHp") if a.o == FwFight.OWNER_CORP else 0), "wedge %d" % i)
	var c := gs.ss.fw.content
	var from: int = (c.enemies[s.enemy_id] as FwEnemyData).enrage_from
	s.turn = from + gs.K.lv("hackEsc") - 1
	assert_eq(FwFight.enrage_of(c, s), 0)
	s.turn += 1
	assert_eq(FwFight.enrage_of(c, s), 1)
	gs.c.fw_goods = false
	gs.ss.start_fight(n)
	assert_eq(gs.ss.fw.state.corp_hp_bonus, 0, "a campaign from before keeps the boss it had")


func test_every_sticker_has_its_words() -> void:
	for id: String in FwContent.shared().cards:
		assert_ne(FwCardWords.of(FwContent.shared().cards[id]), "", id)


## Every page that shows a deck asks for this one.
func test_the_deck_that_is_shown_is_the_deck_of_the_fight() -> void:
	var gs := _in_a_shop()
	var op := gs.ss.runner()
	op.fw_cards = PackedStringArray(["RANGE", "WILDFIRE"])
	var shown := FwStreetAdapter.shown_deck(gs.c, op).map(func(x: Dictionary) -> String: return x["k"])
	assert_eq(PackedStringArray(shown), FwStreetAdapter.deck_of(op, gs.c.seed))
	var n := 0
	for e in StickerSheet.of_deck(gs, op):
		assert_true(e["d"] is FwCardData)
		assert_ne(StickerSheet.card_text(e["d"], 0), "", e["k"])
		n += int(e["count"])
	assert_eq(n, shown.size())
	gs.archive.sweep(gs)
	assert_eq(gs.archive.status(BArchiveLog.K_STICKERS, "WILDFIRE"), BArchiveLog.OWNED)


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


func test_the_hack_for_a_power_card_is_at_no_site_and_an_older_save_keeps_it() -> void:
	var power := StreetSession.hack_of(StreetSession.HACK_POWER)
	var gs := BCampaignSession.new_campaign(3)
	var at := func(g: BCampaignSession) -> Array: return g.c.sites.filter(func(s: Dictionary) -> bool: return s["hack"] != null).map(
			func(s: Dictionary) -> String: return String(g.cr.hacks[int(s["hack"])]["id"]))
	assert_false(at.call(gs).has(power))
	assert_gte(at.call(gs).size(), gs.K.lv("hacksNeeded"), "enough are left for their HQ")
	assert_eq(gs.hacks_about().size(), gs.cr.hacks.size() - 1)
	var old := BCampaignSession.new_campaign(3)
	old.deal_power_hack(true)
	assert_true(at.call(old).has(power))
	var d := BCampaignSave.save(old)
	d.erase("powerHack")
	assert_true(_loaded(d).power_hack)
	assert_false(_loaded(BCampaignSave.save(gs)).power_hack)


func test_the_first_aid_kit_gives_no_number_where_nothing_is_to_mend() -> void:
	var gs := _in_a_shop()
	for hurt: bool in [true, false]:
		gs.c.street.hp = gs.c.street.max_hp / (2 if hurt else 1)
		var page := BOfferView.new()
		page.size = Vector2(1280, 720)
		add_child_autofree(page)
		page.refresh(gs)
		assert_eq((page.find_child("PatchGives", true, false) as Label).text != "", hurt)
		assert_eq(String(page._read_of("patch", "")["text"]) != "", hurt)
