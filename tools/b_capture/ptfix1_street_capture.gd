extends Node
## PTFIX1 B1: the guided fight to the first street, as a player plays it (windowed, animations on). Shots of the street 1 s, 3 s and 6 s
## after CONTINUE: `python tools/run_windowed.py --log <log> -- res://tools/b_capture/ptfix1_street_capture.tscn -- --out=<dir>`.

const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const CITY_WAIT_CAP := 1800

var out_dir: String = "user://ptfix1"
var game: BGame = null


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out_dir)
	game = load("res://scenes/b/b_game.tscn").instantiate()
	game.autosave = false
	game.session_log_on = false
	add_child(game)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(name: String) -> void:
	var img: Image = get_viewport().get_texture().get_image()
	img.save_png(out_dir.path_join(name + ".png"))
	var l: Dictionary = GameMoves.read(game)
	print("ptfix1_street_capture: ", name, " listing: ", ("waiting: " + str(l["waiting"])) if l.has("waiting") else ("%d moves" % (l["moves"] as Array).size()))


func _run() -> void:
	await _frames(30)
	game.new_campaign(2)
	for i in CITY_WAIT_CAP:
		if game.gs != null:
			break
		await get_tree().process_frame
	for n in 400:
		var c: BCampaignState = game.gs.c
		if c.screen == BCampaignState.SCREEN_FIGHT and game.gs.ss != null and game.gs.ss.fw != null:
			break
		game.apply_intent(Driver.next_move(game.gs))
		await _frames(20)
	print("ptfix1_street_capture: in the guided fight: ", game.gs.ss.guided)
	await _frames(60)
	for n in 60:
		var fw: FwStreetAdapter = game.gs.ss.fw
		if fw == null or not FwGuide.forced(fw.state, fw.content):
			break
		var st: Dictionary = FwGuide.step(fw.state, fw.content)
		if String(st["do"]) == FwGuideData.STEP_SEND:
			game.apply_intent(FwStreetAdapter.MOVE_SEND)
		else:
			game.apply_intent(FwStreetAdapter.play_move(fw.state.hand.find(String(st["k"])), int(st["i"])))
		await _frames(240)
	var m: int = 0
	while game.gs.c.screen == BCampaignState.SCREEN_FIGHT and not game.gs.ss.fw.is_over() and m < 40:
		game.apply_intent(FwStreetAdapter.MOVE_SEND)
		await _frames(200)
		m += 1
	await _frames(120)
	game.apply_intent("continue")
	print("ptfix1_street_capture: screen after continue: ", game.gs.c.screen)
	await _frames(60)
	await _shot("a_1s")
	await _frames(120)
	await _shot("b_3s")
	await _frames(180)
	await _shot("c_6s")
	get_tree().quit()
