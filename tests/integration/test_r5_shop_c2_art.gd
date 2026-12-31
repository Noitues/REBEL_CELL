extends GutTest
## The shop's page: r5 art on SC6a's C2 stall seams (ShopC2Dress), three stickers for the fight's deck over the board, each with a tag that is its button,
## the hatch, and the deck's sticker book. The look has no red (red is reserved; the sign stays BLUE).


func _shop_view() -> BOfferView:
	var gs: BCampaignSession = BCampaignSession.new_campaign(3)
	var c: BCampaignState = gs.c
	var op: BOperativeState = BOperativeState.new()
	op.id = 91
	var cls: Array = gs.K.classes.keys()
	cls.sort()
	op.cls = String(cls[0])
	c.crew.append(op)
	op.fw_cards.append_array(["SPIKE", "BATTERY"])
	c.street = StreetState.new()
	c.street.op = op.id
	c.offer = StreetOfferState.new()
	c.offer.kind = StreetOfferState.K_SHOP
	c.offer.buy = FwLoot.roll_shop(c.rng, FwContent.shared())
	var sale: PackedStringArray = RewardRules.roll_imps(c, 1, gs.K)
	c.offer.imp_sale = sale[0] if not sale.is_empty() else ""
	c.screen = BCampaignState.SCREEN_SAFE
	gs.ss = StreetSession.make(c, gs.K)
	var game: BGame = add_child_autofree(load("res://scenes/b/b_game.tscn").instantiate())
	game.gs = gs
	game.refresh()
	return game.view as BOfferView


func test_pieces_sit_on_the_seams() -> void:
	var view: BOfferView = _shop_view()
	assert_not_null(view, "the shop view shows")
	await get_tree().process_frame
	var ctr: Control = view.get_node_or_null(^"SeamCounter") as Control
	assert_not_null(ctr)
	assert_eq(ctr.get_child(0).name, &"ShopC2Counter", "the counter's material under what stands on it")
	(view.find_child("SlapStackNotebook", true, false) as ShopC2OpenBook).pressed.emit()
	var roll: Node = view.find_child("DeckRoll", true, false)
	assert_eq(roll.get_child(0).name, &"ShopC2Roll", "the roll's paper under its stickers")
	var board: Node = view.get_node(^"SeamPegboard")
	var cards: int = 0
	var hangers: int = 0
	for ch in board.get_children():
		if String(ch.name).begins_with("Sheet_"):
			cards += 1
			var next: Node = board.get_child(ch.get_index() + 1)
			assert_true(next is ShopC2Hanger, "%s hangs from a peg just over it" % ch.name)
		if ch is ShopC2Hanger:
			hangers += 1
			assert_eq((ch as Control).mouse_filter, Control.MOUSE_FILTER_IGNORE)
	assert_gt(cards, 1, "the board holds sample cards")
	assert_eq(hangers, cards, "one hanger per sticker")
	# no peg or string over a label tape's lettering (PROGRAMS over the first sheet, IMPLANT over the sample)
	for ch in board.get_children():
		if String(ch.name).begins_with("Sheet_"):
			var h: Control = board.get_child(ch.get_index() + 1) as Control
			for t in ShopC2Hanger.tapes_over(ch as Control):
				assert_false(t.get_rect().intersects(h.get_rect()), "%s's hanger clears tape %s" % [ch.name, t.name])
			assert_true((ch as Control).get_rect().has_point(h.get_rect().end - Vector2(1, 1)), "%s's hole stays on the card" % ch.name)


func test_the_look_has_no_red() -> void:
	var L: ShopC2Look = ShopC2Look.shared()
	for p in L.get_property_list():
		if p["type"] == TYPE_COLOR:
			var col: Color = L.get(p["name"])
			assert_false(col.a > 0.3 and col.r > 0.7 and col.g < 0.35 and col.b < 0.35, "%s is not red" % p["name"])


## PTE1 MF1: the deck is a closed SLAP STACK notebook on the counter; pressing it opens the pages over the pegboard, CLOSE returns.
func test_slap_stack_opens_and_closes() -> void:
	var view: BOfferView = _shop_view()
	await get_tree().process_frame
	assert_not_null(view.find_child("SlapStackNotebook", true, false), "the notebook lies open on the counter")
	assert_null(view.find_child("DeckRoll", true, false), "no deck strip until it is opened")
	assert_null(view.find_child("SlapStack", true, false))
	(view.find_child("SlapStackNotebook", true, false) as ShopC2OpenBook).pressed.emit()
	assert_not_null(view.find_child("SlapStack", true, false), "the open notebook")
	assert_not_null(view.find_child("DeckRoll", true, false), "the deck pages")
	assert_null(view.find_child("SlapStackNotebook", true, false), "the one on the counter is the large one")
	(view.find_child("BookClose", true, false) as BaseButton).pressed.emit()
	assert_null(view.find_child("SlapStack", true, false), "CLOSE returns to the pegboard")
	assert_not_null(view.find_child("SlapStackNotebook", true, false))


## The three for sale stand side by side over the whole board, each with one tag, inside the board and clear of one another.
func test_the_stickers_fill_the_board() -> void:
	var view: BOfferView = _shop_view()
	await get_tree().process_frame
	var board: Control = view.get_node(^"SeamPegboard") as Control
	var whole := Rect2(Vector2.ZERO, board.size)
	var rects: Array[Rect2] = []
	for k in view.gs.c.offer.buy:
		var card := board.get_node("Sheet_" + k) as BRewardSticker
		assert_eq(card.fw_data.id, FwContent.shared().cards[k].id, "a sticker of the four-wedge deck")
		var tag := board.get_node("Move_buy_" + k) as BTakeTag
		assert_true(whole.encloses(card.get_rect()) and whole.encloses(tag.get_rect()), k)
		for o in rects:
			assert_false(o.intersects(card.get_rect().merge(tag.get_rect())), "%s overlaps" % k)
		rects.append(card.get_rect().merge(tag.get_rect()))
	assert_eq(rects.size(), 3)
	assert_gt(rects[2].end.x, board.size.x * 0.9, "to its right end")
	assert_null(view.find_child("*pgrade*", true, false), "nothing is sold here that the fight does not know")


## A tag is the button of its thing and says what it costs; too dear, it does nothing and its price is struck out.
func test_the_price_tag_is_the_button() -> void:
	var view: BOfferView = _shop_view()
	var gs := view.gs
	var dear := ""
	for k in gs.c.offer.buy:
		if dear == "" or gs.ss.sticker_price(k) > gs.ss.sticker_price(dear):
			dear = k
	gs.c.credits = gs.ss.sticker_price(dear) - 1
	view.call("_rebuild")
	var tag := view.find_child("Move_buy_" + dear, true, false) as BTakeTag
	assert_true(tag.disabled)
	assert_eq(tag.tag.state, KraftTag.State.SHORT)
	assert_eq(tag.modulate.a, 1.0, "the price is read, not faded")
	gs.c.credits += 1
	view.call("_rebuild")
	tag = view.find_child("Move_buy_" + dear, true, false) as BTakeTag
	assert_false(tag.disabled)
	assert_eq(tag.tag.price_words(), "$%d" % gs.ss.sticker_price(dear))
	var wants: Array[String] = []
	view.intent.connect(func(m: String) -> void: wants.append(m))
	tag.pressed.emit()
	assert_eq(wants[0], "buy:" + dear)
	assert_null(view.find_child("Sheet_" + dear, true, false), "it is gone from the board")
	gs.c.credits = 100
	view.call("_rebuild")
	var next := gs.c.offer.buy[0]
	(view.find_child("Sheet_" + next, true, false) as Button).pressed.emit()
	assert_eq(wants[-1], "buy:" + next, "a press on the sticker takes it too")


## The book has the deck the next fight is given, and what was bought is in it.
func test_the_book_shows_the_deck_of_the_fight() -> void:
	var view: BOfferView = _shop_view()
	var gs := view.gs
	gs.c.credits = 100
	var k := gs.c.offer.buy[0]
	assert_true(gs.ss.move("buy:" + k)["ok"])
	view.call("_open_book", true)
	var n := {}
	for id in FwStreetAdapter.deck_of(gs.ss.runner(), gs.c.seed):
		n[id] = int(n.get(id, 0)) + 1
	assert_true(n.has(k))
	var cells := view.find_child("DeckList", true, false).get_children()
	assert_eq(cells.size(), n.size())
	for cell in cells:
		var st := cell.get_node(^"Sticker") as BRewardSticker
		var count := cell.get_node_or_null(^"Count") as Label
		assert_eq(count.text if count != null else "x1", "x%d" % n[st.k], st.k)


## The implant for sale hangs in the hatch with the tag that is its button.
func test_the_implant_for_sale_hangs_in_the_hatch() -> void:
	var view: BOfferView = _shop_view()
	await get_tree().process_frame
	var hatch := view.get_node(^"SeamClerk") as BShopHatch
	var imp: String = view.gs.c.offer.imp_sale
	assert_ne(imp, "")
	assert_not_null(hatch.find_child("Thing_buyimp_%s" % imp, true, false), "the chip")
	assert_true(hatch.find_child("Move_buyimp_%s" % imp, true, false) is BTakeTag)
	assert_true(hatch.framed, "no room behind it: it has a frame of its own")


func test_the_paper_tells_of_the_chosen_thing_and_what_is_carried_has_no_button() -> void:
	var view: BOfferView = _shop_view()
	var ids: Array = view.gs.K.implants.keys()
	IdSort.sort_ids(ids)
	for i in 12:
		view.gs.c.imps.append(String(ids[i]))
	view.call("_rebuild")
	var hatch := view.get_node(^"SeamClerk") as BShopHatch
	var wants: Array[String] = []
	view.intent.connect(func(m: String) -> void: wants.append(m))
	var thing := hatch.find_child("Thing_own_" + String(ids[11]), true, false) as Button
	assert_lte(thing.get_rect().end.x, hatch.size.x, "one row, however many")
	thing.pressed.emit()
	assert_eq(_title(hatch), view.implant_name(ids[11]).to_upper())
	assert_eq(wants, [] as Array[String])
	assert_eq(hatch.find_children("Move_*", "Button", true, false).size(), 1, "only what is for sale has one")
	hatch.tell({"title": "A STICKER", "text": "on the board", "foot": ""})
	assert_eq(_title(hatch), "A STICKER")
	hatch.tell({})
	assert_eq(_title(hatch), view.implant_name(ids[11]).to_upper(), "then of the chosen one again")


func _title(hatch: BShopHatch) -> String:
	return ((hatch.get("_note") as Control).get_child(0) as Label).text


func test_every_paper_ends_above_what_is_carried() -> void:
	var view: BOfferView = _shop_view()
	var hatch := view.get_node(^"SeamClerk") as BShopHatch
	for id in view.gs.K.implants:
		hatch.tell(view.call("_ware", "own", String(id)))
		assert_lte((hatch.get("_note") as Control).size.y, BShopHatch.NOTE_MOST, String(id))
	for id in FwLootConfigData.shipped().pool(FwContent.shared()):
		hatch.tell(view.call("_read_of", "buy", String(id)))
		assert_lte((hatch.get("_note") as Control).size.y, BShopHatch.NOTE_MOST, String(id))
