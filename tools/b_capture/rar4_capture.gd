extends Node
## RAR4 capture: the real reward page of a seeded campaign with its card offer swapped for one card of each halo tier (uncommon, rare,
## epic, unique), or (--mode=loot) a four-wedge loot offer of kit card faces. Windowed only, through
## `python tools/run_windowed.py --log <log> -- res://tools/b_capture/rar4_capture.tscn -- --out=<dir> [--mode=loot]`.

const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const SETTLE := 40
const MAX_STEPS := 6000
const TIERS: Array = ["uncommon", "rare", "epic", "unique"]

var out_dir: String = "user://rar4_capture"
var mode: String = "tiers"
var game: BGame = null
const FACES: Array = ["DRAIN", "AMPLIFIER", "BRAND", "FORTIFY"]
## capture-only tiers for paper-body faces (no shipped card of these shapes is rare).
const FACE_TIERS: Dictionary = {"DRAIN": "U", "FORTIFY": "R"}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
		elif a.begins_with("--mode="):
			mode = a.substr(7)
	DirAccess.make_dir_recursive_absolute(out_dir)
	game = load("res://scenes/b/b_game.tscn").instantiate()
	add_child(game)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _picks() -> PackedStringArray:
	var C = game.gs.K
	var keys: Array = C.cards.keys()
	IdSort.sort_ids(keys)
	var out := PackedStringArray()
	for t in TIERS:
		for key in keys:
			var d: BCardData = C.card(String(key))
			if d != null and d.kind != "JUNK" and (d.rarity5 if d.rarity5 != "" else d.rarity).to_lower() == t:
				out.append(String(key))
				break
	return out


func _run() -> void:
	game.gs = BCampaignSession.new_campaign(7)
	game.refresh()
	await _frames(10)
	var picks: PackedStringArray = _picks()
	print("rar4_capture: picks ", picks)
	var seen: Dictionary = {}
	for key in game.gs.K.cards.keys():
		var dd: BCardData = game.gs.K.card(String(key))
		if dd != null:
			seen[dd.rarity5 + "/" + dd.rarity] = true
	print("rar4_capture: rarities ", seen.keys())
	for step in MAX_STEPS:
		var gs: BCampaignSession = game.gs
		var c: BCampaignState = gs.c
		if c.screen == BCampaignState.SCREEN_REWARD and c.offer != null and not c.offer.cards.is_empty():
			if mode == "loot":
				for id in FACE_TIERS:
					(FwContent.shared().cards[id] as FwCardData).rarity = String(FACE_TIERS[id])
				c.offer.loot = {"enemy": "capture", "elite": false}
				c.offer.cards = PackedStringArray(FACES)
				game.refresh()
				await _frames(120)
				get_viewport().get_texture().get_image().save_png(out_dir.path_join("loot_offer.png"))
				print("rar4_capture: loot_offer ", c.offer.cards)
				break
			c.offer.loot.clear()   # the Takeover sticker path (a four-wedge loot offer draws kit faces)
			if picks.size() < 4:   # no epic card ships: a capture-only copy of the second pick with the epic tier
				var ep: BCardData = (gs.K.card(picks[1]) as BCardData).duplicate()
				ep.rarity5 = "EPIC"
				gs.K.cards["EPIC_DEMO"] = ep
				picks.insert(2, "EPIC_DEMO")
			c.offer.cards = picks
			game.refresh()
			await _frames(SETTLE)
			get_viewport().get_texture().get_image().save_png(out_dir.path_join("reward_tiers.png"))
			print("rar4_capture: reward_tiers offer ", c.offer.cards)
			for st in game.find_children("*", "BRewardSticker", true, false):
				print("rar4_capture: sticker ", (st as BRewardSticker).k, " ", (st as BRewardSticker).rarity_word(), " ", (st as BRewardSticker).size)
			break
		var m: String = Driver.next_move(gs)
		if m == "" or not bool(gs.move(m)["ok"]):
			print("rar4_capture: stuck on ", c.screen)
			break
		game.refresh()
		await _frames(2)
	get_tree().quit()
