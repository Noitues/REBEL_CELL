extends Node
## PTU1 capture pack: the MAINFRAME with its UPGRADE sticker (the golden seed 2 campaign's first shop, no free move), the
## deck roll armed (the picker), the sticker upgraded after the pick, and the STASH with its UPGRADE option. Windowed only:
## `python tools/run_windowed.py --log <log> -- res://tools/b_capture/b_ptu1_capture.tscn -- --out=<dir>`.

const Golden := preload("res://tests/unit/test_campaign_golden.gd")
const GOLDEN := "res://tools/proto_web/export/data/golden/campaigns"
const FILE := "01_seed2_won.json"
const SETTLE := 8
const PENCIL_WAIT_CAP := 600

var out_dir: String = "user://b_ptu1_capture"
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


func _shot(name: String) -> void:
	await _wait_pencil()
	await _frames(SETTLE)
	get_viewport().get_texture().get_image().save_png(out_dir.path_join("%s.png" % name))
	print("b_ptu1_capture: ", name)


## Waits until every pencil write-on under the game is complete (two idle passes in a row).
func _wait_pencil() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var idle: int = 0
	for i in PENCIL_WAIT_CAP:
		var busy: bool = false
		for n in game.find_children("*", "Node2D", true, false):
			if n is GreasePencilWord:
				(n as GreasePencilWord).complete_motion()
				busy = busy or (n as GreasePencilWord).motion_running()
			elif n is GreasePencilMark:
				(n as GreasePencilMark).complete_motion()
				busy = busy or (n as GreasePencilMark).motion_running()
			elif n is GreasePencilArt:
				(n as GreasePencilArt).complete_motion()
				busy = busy or (n as GreasePencilArt).motion_running()
		idle = 0 if busy else idle + 1
		if idle >= 2:
			return
		await get_tree().process_frame


func _run() -> void:
	var g: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GOLDEN.path_join(FILE)))
	var raids: Array = Golden.raids_of(FILE)
	var moves: Array = g["moves"]
	TakeoverFightConfig.proto_replay = true  # the golden moves replay by the page rules; the shots below use the game rules
	var gs: BCampaignSession = BCampaignSession.new_campaign(int(g["seed"]))
	var ri: int = -1
	var bi: int = 0
	for i in moves.size():
		var m: String = String(moves[i])
		if m == "bot:brief_slots":
			gs.bot_slots(raids[ri]["slots_bot"])
			continue
		if m == "bot:raid_setup":
			gs.inject_raid(raids[ri]["bots"][bi]["after"])
			bi += 1
			continue
		var sc0: String = gs.c.screen
		if not bool(gs.move(m)["ok"]):
			print("b_ptu1_capture: refused ", i, " ", m)
			break
		if sc0 != BCampaignState.SCREEN_BRIEF and gs.c.screen == BCampaignState.SCREEN_BRIEF:
			ri += 1
			bi = 0
		if gs.c.screen == BCampaignState.SCREEN_SAFE:
			await _shots(gs)
			break
	get_tree().quit(0)


func _shots(gs: BCampaignSession) -> void:
	game.gs = gs
	var op: BOperativeState = gs.ss.runner()
	TakeoverFightConfig.proto_replay = false
	gs.c.offer.free_ok = false  # PTU1: the game has no free move
	gs.c.credits = 200
	game.refresh()
	await _shot("1_mainframe")
	game.view.call("_set_arming", true)
	await _shot("2_deck_picker")
	var target: TakeoverCardState = gs.ss.upgrade_targets(op)[0]
	var tag: String = "%s" % target.k
	game.view.call("_pick", "%s|0" % target.k, target.id)
	game.refresh()
	print("b_ptu1_capture: upgraded ", tag, " up=", target.up)
	await _shot("3_upgraded")
	# the stash
	var o := StreetOfferState.new()
	o.kind = StreetOfferState.K_EVENT
	gs.c.offer = o
	gs.c.screen = BCampaignState.SCREEN_EVENT
	game.refresh()
	await _shot("4_stash")
	var t2: TakeoverCardState = gs.ss.upgrade_targets(op)[0]
	game.view.call("select_move", "upgrade:%d" % t2.id)
	await _shot("5_stash_picked")
	get_tree().quit(0)
