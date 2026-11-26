extends GutTest
## SH1 / SC6a: the street shop lists the whole deck; a 150-card deck crashed Godot (native recursion in the wrapping rows'
## minimum size). The deck is a bounded sideways-scrolling roll of fixed cells, one sticker per kind; selecting a sticker
## (one click) opens its action strip with UPGRADE / REMOVE / TRANSFORM, which act on one copy. Selection model (SC6a): only
## the selected sticker shows the three moves.

const DECK_SIZE := 150


func _count_buttons(n: Node, moves: Dictionary) -> void:
	for ch in n.get_children():
		if ch is Button and ch.has_meta("move"):
			moves[String(ch.get_meta("move"))] = true
		_count_buttons(ch, moves)


func test_big_deck_shop_opens_and_every_kind_has_its_moves() -> void:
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
	var view: BOfferView = game.view as BOfferView
	assert_not_null(view, "the shop view shows")
	await get_tree().process_frame
	await get_tree().process_frame
	var moves: Dictionary = {}
	_count_buttons(view, moves)
	assert_true(moves.has("leave"), "LEAVE stays")
	for card in op.deck:
		for w in ["upgrade", "remove", "transform"]:
			assert_false(moves.has("%s:%d" % [w, card.id]), "no %s control until the sticker is selected" % w)
	# each kind's first copy: selecting it opens the strip with its two moves (PTU1 MF5: upgrade is the pegboard UPGRADE sticker)
	var first: Dictionary = {}
	for card in op.deck:
		if not first.has(card.k):
			first[card.k] = card.id
	for k in first:
		assert_true(view.select_move("remove:%d" % int(first[k])), "select %s" % k)
		var m2: Dictionary = {}
		_count_buttons(view.find_child("ActionStrip", true, false), m2)
		for w in ["remove", "transform"]:
			assert_true(m2.has("%s:%d" % [w, int(first[k])]), "%s on the selected %s has a control" % [w, k])
		assert_eq(m2.size(), 2, "only the selected sticker's two moves show")
	await get_tree().process_frame  # PTE1: the SLAP STACK was opened by the selects above; let its roll lay out
	var sc: ScrollContainer = view.find_child("DeckScroll", true, false)
	assert_not_null(sc, "the deck roll scrolls")
	if sc != null:
		assert_lt(sc.size.y, 400.0, "the deck roll is bounded, not as tall as the deck")
		assert_gt(sc.get_child(0).size.x, sc.size.x, "the kinds overflow sideways into the scroll")
