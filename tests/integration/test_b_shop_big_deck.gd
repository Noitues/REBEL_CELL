extends GutTest
## A 150-card deck once crashed the street shop (native recursion in the wrapping rows' minimum size). The deck's sticker book is a bounded roll of fixed
## cells that scrolls sideways, one sticker per kind.


func test_a_big_deck_opens_in_a_bounded_book() -> void:
	var gs: BCampaignSession = BCampaignSession.new_campaign(3)
	var c: BCampaignState = gs.c
	var op: BOperativeState = BOperativeState.new()
	op.id = 90
	op.cls = "FIXER"
	c.crew.append(op)
	var pool := FwLootConfigData.shipped().pool(FwContent.shared())
	for i in 150:
		op.fw_cards.append(String(pool[i % pool.size()]))
	c.street = StreetState.new()
	c.street.op = op.id
	c.offer = StreetOfferState.new()
	c.offer.kind = StreetOfferState.K_SHOP
	c.screen = BCampaignState.SCREEN_SAFE
	gs.ss = StreetSession.make(c, gs.K)
	var game: BGame = add_child_autofree(load("res://scenes/b/b_game.tscn").instantiate())
	game.gs = gs
	game.refresh()
	var view: BOfferView = game.view as BOfferView
	assert_not_null(view.find_child("Move_leave", true, false))
	(view.find_child("SlapStackNotebook", true, false) as ShopC2OpenBook).pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	var sc: ScrollContainer = view.find_child("DeckScroll", true, false)
	assert_lt(sc.size.y, 400.0, "not as tall as the deck")
	assert_gt((sc.get_child(0) as Control).size.x, sc.size.x, "the kinds go on sideways")
