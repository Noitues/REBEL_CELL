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
	var classes: Array = gs.K.classes.keys()
	IdSort.sort_ids(classes)
	op.cls = String(classes[0])
	c.crew.append(op)
	var cards: Array = gs.K.cards.keys()
	IdSort.sort_ids(cards)
	for i in DECK_SIZE:
		op.deck.append(TakeoverCardState.make(2000 + i, String(cards[i % cards.size()]), 0))
	c.credits = 40
	c.street = StreetState.new()
	c.street.op = op.id
	c.street.hp = 24
	c.street.max_hp = 30
	c.offer = StreetOfferState.new()
	c.offer.kind = StreetOfferState.K_SHOP
	c.offer.buy = RewardRules.roll_offer(c, PackedStringArray([op.cls]), int(args.get("buy", "3")), true, gs.K.lv("rewardClass"), gs.K)
	var sale := RewardRules.roll_imps(c, 1, gs.K)
	c.offer.imp_sale = sale[0] if not sale.is_empty() else ""
	c.screen = BCampaignState.SCREEN_SAFE
	gs.ss = StreetSession.make(c, gs.K)
	var game: BGame = (load("res://scenes/b/b_game.tscn") as PackedScene).instantiate()
	add_child(game)
	game.gs = gs
	game.refresh()
	await _still(args, "shop")
	(game.view.find_child("SlapStackNotebook", true, false) as ShopC2OpenBook).pressed.emit()
	await _still(args, "book")
	get_tree().quit()


func _still(args: Dictionary, what: String) -> void:
	for i in WAIT:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(String(args.get("out", "user://")).path_join(what + ".png"))
