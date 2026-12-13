extends Node
## RAR2 capture: the real reward page of a seeded campaign with a four-wedge loot offer of kit card faces at each band tier
## (DRAIN uncommon, AMPLIFIER rare, BRAND unique, FORTIFY rare; DRAIN / FORTIFY re-tiered for the capture only). Windowed only, through
## `python tools/run_windowed.py --log <log> -- res://tools/b_capture/rar2_capture.tscn -- --out=<dir>`.

const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const SETTLE := 120
const MAX_STEPS := 6000
const FACES: Array = ["DRAIN", "AMPLIFIER", "BRAND", "FORTIFY"]
## capture-only tiers for paper-body faces (no shipped card of these shapes is rare); the content Resource is restored on exit by the process ending.
const TIERS: Dictionary = {"DRAIN": "U", "FORTIFY": "R"}

var out_dir: String = "user://rar2_capture"
var game: BGame = null


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out_dir)
	game = load("res://scenes/b/b_game.tscn").instantiate()
	add_child(game)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _run() -> void:
	game.gs = BCampaignSession.new_campaign(7)
	game.refresh()
	await _frames(10)
	for step in MAX_STEPS:
		var gs: BCampaignSession = game.gs
		var c: BCampaignState = gs.c
		if c.screen == BCampaignState.SCREEN_REWARD and c.offer != null and not c.offer.cards.is_empty():
			for id in TIERS:
				(FwContent.shared().cards[id] as FwCardData).rarity = String(TIERS[id])
			c.offer.loot = {"enemy": "capture", "elite": false}
			c.offer.cards = PackedStringArray(FACES)
			game.refresh()
			await _frames(SETTLE)
			get_viewport().get_texture().get_image().save_png(out_dir.path_join("loot_tiers.png"))
			print("rar2_capture: loot_tiers offer ", c.offer.cards)
			for st in game.find_children("*", "BRewardSticker", true, false):
				var s: BRewardSticker = st as BRewardSticker
				print("rar2_capture: sticker ", s.k, " ", s.fw_band_tier(), " u=", s.fw_band_u(), " face=", s.fw_face != null)
			break
		var m: String = Driver.next_move(gs)
		if m == "" or not bool(gs.move(m)["ok"]):
			print("rar2_capture: stuck on ", c.screen)
			break
		game.refresh()
		await _frames(2)
	get_tree().quit()
