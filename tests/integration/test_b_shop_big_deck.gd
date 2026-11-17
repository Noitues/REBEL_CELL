extends GutTest
## SH1: the street shop lists the whole deck; a 150-card deck crashed Godot (native recursion in the wrapping rows'
## minimum size). The deck list is bounded and scrolls, and every card keeps its UPGRADE / REMOVE / TRANSFORM controls.

const DECK_SIZE := 150


func _count_buttons(n: Node, moves: Dictionary) -> void:
	for ch in n.get_children():
		if ch is Button and ch.has_meta("move"):
			moves[String(ch.get_meta("move"))] = true
		_count_buttons(ch, moves)


func test_big_deck_shop_opens_and_every_card_has_its_moves() -> void:
	var gs: BCampaignSession = BCampaignSession.new_campaign(3)
	var c: BCampaignState = gs.c
	var op: BOperativeState = BOperativeState.new()
	op.id = 90
	var cls: Array = gs.K.classes.keys()
	cls.sort()
	op.cls = String(cls[0])
	c.crew.append(op)
	var ks: Array = gs.K.cards.keys()
	ks.sort()
	for i in DECK_SIZE:
		op.deck.append(TakeoverCardState.make(1000 + i, String(ks[i % ks.size()]), 0))
	c.street = StreetState.new()
	c.street.op = op.id
	c.offer = StreetOfferState.new()
	c.offer.kind = StreetOfferState.K_SHOP
	c.screen = BCampaignState.SCREEN_SAFE
	gs.ss = StreetSession.make(c, gs.K)
	var game: BGame = add_child_autofree(load("res://scenes/b/b_game.tscn").instantiate())
	c.credits = 0
	game.gs = gs
	game.refresh()
	var view: Control = game.view
	await get_tree().process_frame
	await get_tree().process_frame
	var moves: Dictionary = {}
	_count_buttons(view, moves)
	for card in op.deck:
		for w in ["upgrade", "remove", "transform"]:
			assert_true(moves.has("%s:%d" % [w, card.id]), "%s on card %d has a control" % [w, card.id])
	assert_true(moves.has("leave"), "LEAVE stays")
	var sc: ScrollContainer = view.find_child("DeckScroll", true, false)
	assert_not_null(sc, "the deck list scrolls")
	if sc != null:
		assert_lt(sc.size.y, 400.0, "the deck box is bounded, not as tall as the deck")
		assert_gt(sc.get_child(0).size.y, sc.size.y, "the 150 rows overflow into the scroll")
