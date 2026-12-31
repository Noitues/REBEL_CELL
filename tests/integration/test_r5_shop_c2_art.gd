extends GutTest
## r5 art on SC6a's C2 stall seams (ShopC2Dress): the counter and the roll's paper go under their content, each sample
## card on the pegboard hangs from a peg, the selected deck sticker alone carries the halo and the strip gets its paper;
## build's controls keep their place and order. The look has no red (red is reserved; the sign stays BLUE).

const DECK_SIZE := 12


func _shop_view() -> BOfferView:
	var gs: BCampaignSession = BCampaignSession.new_campaign(3)
	var c: BCampaignState = gs.c
	var op: BOperativeState = BOperativeState.new()
	op.id = 91
	var cls: Array = gs.K.classes.keys()
	cls.sort()
	op.cls = String(cls[0])
	c.crew.append(op)
	var ks: Array = gs.K.cards.keys()
	ks.sort()
	for i in DECK_SIZE:
		op.deck.append(TakeoverCardState.make(2000 + i, String(ks[i % ks.size()]), 0))
	c.street = StreetState.new()
	c.street.op = op.id
	c.offer = StreetOfferState.new()
	c.offer.kind = StreetOfferState.K_SHOP
	# a real stall: three programs and an implant on the board (as a shop node rolls them)
	c.offer.buy = RewardRules.roll_offer(c, PackedStringArray([op.cls]), 3, true, gs.K.lv("rewardClass"), gs.K)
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
	assert_true(view.select_move("remove:%d" % view.gs.ss.runner().deck[0].id))  # PTE1 MF1: the deck pages are in the SLAP STACK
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
	assert_eq(hangers, cards + 1, "one hanger per sample card, one for the sheet with the UPGRADE")
	# no peg or string over a label tape's lettering (PROGRAMS over the first sheet, IMPLANT over the sample)
	for ch in board.get_children():
		if String(ch.name).begins_with("Sheet_"):
			var h: Control = board.get_child(ch.get_index() + 1) as Control
			for t in ShopC2Hanger.tapes_over(ch as Control):
				assert_false(t.get_rect().intersects(h.get_rect()), "%s's hanger clears tape %s" % [ch.name, t.name])
			assert_true((ch as Control).get_rect().has_point(h.get_rect().end - Vector2(1, 1)), "%s's hole stays on the card" % ch.name)


func test_only_the_selected_sticker_carries_the_halo() -> void:
	var view: BOfferView = _shop_view()
	await get_tree().process_frame
	var op: BOperativeState = view.gs.ss.runner()
	assert_true(view.select_move("upgrade:%d" % op.deck[0].id))
	var lit: int = 0
	for cell in view.find_child("DeckList", true, false).get_children():
		var st: BRewardSticker = cell.get_node(^"Sticker") as BRewardSticker
		assert_eq(st._halo, st.selected, cell.name)
		if st._halo:
			lit += 1
	assert_eq(lit, 1, "one sticker selected, one halo")
	var back: Node = view.find_child("StripBack", true, false)
	assert_not_null(back)
	assert_not_null(back.get_node_or_null(^"ShopC2Strip"), "the action strip on its paper")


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


## PTE1 MF2: the offer's stickers stand in two rows on the pegboard, none overlapping, all inside the board.
func test_stickers_in_two_rows_inside_the_board() -> void:
	var view: BOfferView = _shop_view()
	await get_tree().process_frame
	var board: Control = view.get_node(^"SeamPegboard") as Control
	var rects: Array[Rect2] = []
	var ys: Dictionary = {}
	for ch in board.get_children():
		if String(ch.name).begins_with("Sheet_"):
			var r: Rect2 = (ch as Control).get_rect()
			assert_true(Rect2(Vector2.ZERO, board.size).encloses(r), "%s inside the board" % ch.name)
			for o in rects:
				assert_false(o.intersects(r), "%s overlaps" % ch.name)
			rects.append(r)
			ys[snappedf(r.position.y, 1.0)] = true
	assert_eq(rects.size(), view.gs.c.offer.buy.size(), "every offered sticker is shown")
	assert_eq(ys.size(), 2, "two rows")


## PTE1 MF5: the UPGRADE sticker sits on the pegboard beside the rows; arming it opens the SLAP STACK as the picker.
func test_upgrade_sticker_on_the_board_arms_the_book() -> void:
	var view: BOfferView = _shop_view()
	view.gs.c.credits = 500
	await get_tree().process_frame
	var board: Control = view.get_node(^"SeamPegboard") as Control
	var up: Node = board.get_node_or_null(^"Move_upgrade")
	assert_not_null(up, "UPGRADE hangs on the pegboard")
	for ch in board.get_children():
		if String(ch.name).begins_with("Sheet_"):
			assert_lt((ch as Control).get_rect().end.x, (up as Control).position.x, "beside the rows, not over them")


## The implant for sale hangs in the hatch with its price tag and its sticker; the box on the counter holds the rest.
func test_the_implant_for_sale_hangs_in_the_hatch() -> void:
	var view: BOfferView = _shop_view()
	await get_tree().process_frame
	var hatch := view.get_node(^"SeamClerk") as BShopHatch
	assert_null(view.find_child("ImplantScroll", true, false), "nothing scrolls")
	var imp: String = view.gs.c.offer.imp_sale
	assert_ne(imp, "")
	assert_not_null(hatch.find_child("Thing_buyimp_%s" % imp, true, false), "the chip")
	assert_true((hatch.find_child("Move_buyimp_%s" % imp, true, false) as Control).visible, "it is chosen at first, with ISSUE under its paper")
	view.call("_set_arming", true)
	assert_not_null(view.find_child("SlapStack", true, false), "armed: the SLAP STACK opens as the picker")
	assert_true(view.get("_arming"), "and the UPGRADE stays armed")


func test_one_paper_tells_of_the_chosen_thing_and_one_sticker_does_it() -> void:
	var view: BOfferView = _shop_view()
	var ids: Array = view.gs.K.implants.keys()
	IdSort.sort_ids(ids)
	for i in 3:
		view.gs.c.imps.append(String(ids[i]))
	view.gs.c.credits = 500
	view.call("_rebuild")
	var hatch := view.get_node(^"SeamClerk") as BShopHatch
	var wants: Array[String] = []
	hatch.done.connect(func(m: String) -> void: wants.append(m))
	var second := "impup:" + String(ids[1])
	(hatch.find_child("Thing_" + second.replace(":", "_"), true, false) as Button).pressed.emit()
	var shown := hatch.find_children("Move_*", "Button", true, false).filter(func(b: Button) -> bool: return b.visible)
	assert_eq(shown.size(), 1, "one sticker")
	assert_eq(String((shown[0] as Button).get_meta("move")), second)
	assert_eq(wants, [] as Array[String], "to choose is not to buy")
	hatch.tell({"title": "A STICKER", "text": "on the board", "foot": "", "why": ""})
	assert_false((shown[0] as Button).visible, "no sticker under a paper that tells of something else")
	hatch.tell({})
	assert_true((shown[0] as Button).visible)


func test_every_implants_paper_ends_above_what_is_carried() -> void:
	var view: BOfferView = _shop_view()
	var hatch := view.get_node(^"SeamClerk") as BShopHatch
	for id in view.gs.K.implants:
		for w: String in ["buyimp", "impup"]:
			var s: Dictionary = view.call("_ware", w, String(id), "ISSUE", "works for SOMEONE", true, 0)
			s["why"] = "Needs 100 credits (you have 10)."
			(s["tag"] as Node).free()
			hatch.tell(s)
			assert_lte((hatch.get("_note") as Control).size.y, BShopHatch.NOTE_MOST, "%s %s" % [w, id])
