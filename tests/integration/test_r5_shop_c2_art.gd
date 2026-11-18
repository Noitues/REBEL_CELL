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
	# a real stall: three programs and an implant on the board (as a shop node rolls them), the free move on
	c.offer.buy = RewardRules.roll_offer(c, PackedStringArray([op.cls]), 3, true, gs.K.lv("rewardClass"), gs.K)
	c.offer.free_ok = true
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
	var roll: Node = view.find_child("DeckRoll", true, false)
	assert_eq(roll.get_child(0).name, &"ShopC2Roll", "the roll's paper under its stickers")
	var board: Node = view.get_node(^"SeamPegboard")
	var cards: int = 0
	var hangers: int = 0
	for ch in board.get_children():
		if String(ch.name).begins_with("Sheet_") or ch.name == &"ImplantSample":
			cards += 1
			var next: Node = board.get_child(ch.get_index() + 1)
			assert_true(next is ShopC2Hanger, "%s hangs from a peg just over it" % ch.name)
		if ch is ShopC2Hanger:
			hangers += 1
			assert_eq((ch as Control).mouse_filter, Control.MOUSE_FILTER_IGNORE)
	assert_gt(cards, 1, "the board holds sample cards")
	assert_eq(hangers, cards, "one hanger per sample card")
	# no peg or string over a label tape's lettering (PROGRAMS over the first sheet, IMPLANT over the sample)
	for ch in board.get_children():
		if String(ch.name).begins_with("Sheet_") or ch.name == &"ImplantSample":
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
