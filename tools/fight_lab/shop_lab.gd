extends Node
## The shop of a netrun without the way to it, as pictures: `-- --out=<dir> [--seed=3] [--buy=3]`: shut and with the sticker book open.

const DECK_SIZE := 12
const WAIT := 40


func _ready() -> void:
	var args: Dictionary = {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var gs := BCampaignSession.new_campaign(int(args.get("seed", "3")))
	var c := gs.c
	var op := BOperativeState.new()
	op.id = 91
	op.cs = "OZZY"
	var classes: Array = gs.K.classes.keys()
	IdSort.sort_ids(classes)
	op.cls = String(classes[0])
	c.crew.append(op)
	var cards: Array = gs.K.cards.keys()
	IdSort.sort_ids(cards)
	for i in DECK_SIZE:
		op.deck.append(TakeoverCardState.make(2000 + i, String(cards[i % cards.size()]), 0))
	c.credits = int(args.get("money", "40"))
	var ids: Array = gs.K.implants.keys()
	IdSort.sort_ids(ids)
	for i in int(args.get("imps", "3")):
		c.imps.append(String(ids[i * 3]))
	c.street = StreetState.new()
	c.street.op = op.id
	c.street.hp = 24
	c.street.max_hp = 30
	c.offer = StreetOfferState.new()
	c.offer.kind = StreetOfferState.K_SHOP
	c.offer.buy = RewardRules.roll_offer(c, PackedStringArray([op.cls]), int(args.get("buy", "3")), true, gs.K.lv("rewardClass"), gs.K)
	var sale := RewardRules.roll_imps(c, 1, gs.K)
	c.offer.imp_sale = sale[0] if not sale.is_empty() else ""
	if args.has("sale"):
		# the implant with the most to say
		var long := func(k: Variant) -> int: return TextDb.t(gs.K.implants[k], TakeoverTrig2.text_field(gs.K.implants[k], gs.K)).length()
		for k: Variant in ids:
			if long.call(k) > long.call(c.offer.imp_sale):
				c.offer.imp_sale = String(k)
	c.screen = BCampaignState.SCREEN_SAFE
	gs.ss = StreetSession.make(c, gs.K)
	var game: BGame = (load("res://scenes/b/b_game.tscn") as PackedScene).instantiate()
	add_child(game)
	game.gs = gs
	game.refresh()
	await _still(args, "shop")
	for b in game.view.find_children("Thing_impup*", "Button", true, false).slice(0, 1):
		(b as Button).pressed.emit()
		await _still(args, "mine")
	(game.view.find_child("SlapStackNotebook", true, false) as ShopC2OpenBook).pressed.emit()
	await _still(args, "book")
	get_tree().quit()


func _still(args: Dictionary, what: String) -> void:
	for i in WAIT:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(String(args.get("out", "user://")).path_join(what + ".png"))
