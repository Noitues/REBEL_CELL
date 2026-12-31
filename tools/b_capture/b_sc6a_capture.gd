extends Node
## SC6a capture pack: the MAINFRAME shop (the golden seed 2 campaign's first shop) shown on a first visit, on a later visit
## (no free move), and with one deck sticker selected (its action strip open). Windowed only, through
## `python tools/run_windowed.py --log <log> -- res://tools/b_capture/b_sc6a_capture.tscn -- --out=<dir> --tag=<name>`.

const Golden := preload("res://tests/unit/test_campaign_golden.gd")
const GOLDEN := "res://tools/proto_web/export/golden_port/campaigns"
const FILE := "01_seed2_won.json"
const SETTLE := 8
const PENCIL_WAIT_CAP := 600
## The deck sticker the selected frame picks (the first copy of this kind).
const PICK_KIND := "TIME BOMB"

var out_dir: String = "user://b_sc6a_capture"
var tag: String = "after"
var game: BGame = null


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
		if a.begins_with("--tag="):
			tag = a.substr(6)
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
	get_viewport().get_texture().get_image().save_png(out_dir.path_join("%s_%s.png" % [tag, name]))
	print("b_sc6a_capture: ", name)


## Waits until every pencil write-on under the game is complete: words, marks AND the kit's wax-plate arts
## (GreasePencilArt, which the PencilPlan / PencilWords boards draw on; the Word / Mark test missed them). Two idle
## passes in a row, because completing one can start another on the next frame.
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
			print("b_sc6a_capture: refused ", i, " ", m)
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
	game.refresh()
	await _shot("first_visit")
	var op: BOperativeState = gs.ss.runner()
	gs.c.offer.free_ok = false
	game.refresh()
	await _shot("later_visit")
	# a later visit with a short purse (11 cr, as the plate): the refusals show their "need N cr"
	var banked: int = gs.c.credits
	gs.c.credits = 1
	gs.c.street.unb_credits = 10
	game.refresh()
	if game.view.has_method("select_move"):
		game.view.call("select_move", "upgrade:%d" % op.deck[0].id)
	await _shot("later_short")
	gs.c.credits = banked
	gs.c.offer.free_ok = true
	game.refresh()
	var pick: TakeoverCardState = null
	for card in op.deck:
		if pick == null or card.k == PICK_KIND:
			pick = card
			if card.k == PICK_KIND:
				break
	if game.view.has_method("select_move") and pick != null:
		game.view.call("select_move", "upgrade:%d" % pick.id)
		await _shot("selected")
	# SH1: the clerk's window reads the offer under the cursor (a payload sheet, then an implant upgrade row)
	if game.view.has_method("_show_read") and not gs.c.offer.buy.is_empty():
		game.view.call("_show_read", "buy", String(gs.c.offer.buy[0]))
		await _shot("read_payload")
		game.view.call("_show_read", "impup", String(gs.c.imps[0]))
		await _shot("read_upgrade")
