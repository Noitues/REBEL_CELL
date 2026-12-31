extends Node
## PRS1 capture pack: the start pick (`start`), the netrun-complete reward page (`reward`), the HQ without RECRUIT (`hq`) and the raid
## setup with bot placeables (`raid`), each in the real game window. Windowed only, through
## `python tools/run_windowed.py --log <log> -- res://tools/b_capture/b_prs1_capture.tscn -- --out=<dir>`.

const SCENE := "res://scenes/b/b_game.tscn"
const SEED := 7
const SETTLE := 90
const MAX_STEPS := 1500
const RICH := 70

var out_dir: String = "user://b_prs1_capture"
var game: BGame = null


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out_dir)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(name: String, settle: int = SETTLE) -> void:
	await _frames(settle)
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(name + ".png"))
	print("b_prs1_capture: ", name)


## Bounded wait (about 60 s) until the game's session is on `screen`.
func _until_screen(screen: String) -> void:
	for i in 3600:
		if game.gs != null and game.gs.c.screen == screen:
			return
		await get_tree().process_frame


func _fresh() -> void:
	if game != null:
		remove_child(game)
		game.queue_free()
		await _frames(2)
	game = load(SCENE).instantiate()
	game.save_path = "user://b_prs1_capture.save"
	add_child(game)
	await _frames(10)


func _run() -> void:
	await _fresh()
	var title: Control = game.view
	title.call("press_new")
	(title.get("seed_edit") as LineEdit).text = str(SEED)
	title.call("confirm_new")
	await _until_screen(BCampaignState.SCREEN_OPS)
	await _shot("start")
	# one pick, START, then the pilot to the first claimed netrun
	game.gs.move("op:" + game.gs.c.cand[1].cls)
	game.gs.move("start")
	BJumpDriver.enable()
	var d := BJumpDriver.new()
	d.gs = game.gs
	for n in MAX_STEPS:
		if game.gs.c.screen == BCampaignState.SCREEN_NRWARD:
			break
		var m: String = d.next_move(BJumpDriver.HQ_READY)
		if m == "":
			break
		game.gs.move(m)
	game.gs.c.credits = RICH
	game.refresh()
	await _shot("reward")
	game.gs.move("nr:skip")
	if not game.gs.c.adv.is_empty():
		game.gs.move("advance:no")
	game.refresh()
	await _frames(20)
	game.open_hq()
	await _shot("hq")
	await _fresh()
	game.start_jump(BJumpDriver.RAID_INCOMING)
	await _shot("raid_brief", 120)
	game.gs.move("deploy:0")
	game.refresh()
	await _shot("raid", 150)
	get_tree().quit()
