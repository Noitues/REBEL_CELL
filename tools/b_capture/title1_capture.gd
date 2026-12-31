extends Node
## TITLE1 capture pack: the Campaign B title at 1920 x 1080 and 1280 x 720, in the no-save state and with a save (a short
## seeded campaign saved to a scratch file), plus the options page and the quit confirm. Windowed only, through
## `python tools/run_windowed.py --log <log> -- res://tools/b_capture/title1_capture.tscn -- --out=<dir>`.

const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const SIZES: Array[Vector2i] = [Vector2i(1920, 1080), Vector2i(1280, 720)]
const SAVE := "user://title1_capture.save"
const SEED := 7
const PLAY_MOVES := 60
## Frames to let the sign, the city and the ticker settle, and the cap on the wait for the 3D city.
const SETTLE := 150
const CITY_WAIT_CAP := 1800

var out_dir: String = "user://title1_capture"
var game: BGame = null


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out_dir)
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	game = load("res://scenes/b/b_game.tscn").instantiate()
	game.save_path = SAVE
	add_child(game)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(name: String) -> void:
	for i in CITY_WAIT_CAP:
		var bd: BlurredCityBackdrop = game.view.get("backdrop") as BlurredCityBackdrop
		if bd == null or bd.city == null or bd.city_in():
			break
		await get_tree().process_frame
	await _frames(SETTLE)
	var img: Image = get_viewport().get_texture().get_image()
	img.save_png(out_dir.path_join(name + ".png"))
	print("title1_capture: ", name, " ", img.get_size())


func _size(sz: Vector2i) -> void:
	get_window().size = sz
	await _frames(10)


func _run() -> void:
	for sz in SIZES:
		await _size(sz)
		await _shot("title_nosave_%d" % sz.x)
	# a short seeded campaign, saved, then back to the title
	# (a session of its own, never the game's: the game's jack-in motion would switch the view under the shot)
	var gs: BCampaignSession = BCampaignSession.new_campaign(SEED, null, null, BCitySource.maker())
	for i in PLAY_MOVES:
		if gs.c.screen == BCampaignState.SCREEN_END:
			break
		var m: String = Driver.next_move(gs)
		if m == "" or not bool(gs.move(m).get("ok", false)):
			break
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	f.store_string(BCampaignSave.to_text(BCampaignSave.save(gs)))
	f.close()
	print("title1_capture: saved, moves ", gs.c.moves)
	game.show_title()
	for sz in SIZES:
		await _size(sz)
		await _shot("title_save_%d" % sz.x)
	await _size(SIZES[0])
	game.view.call("press_new")
	await _shot("title_new_dialog_1920")
	(game.view.get("_confirm") as ConfirmDialog).decline()
	await _frames(30)
	await _size(SIZES[1])
	game.view.call("show_options")
	await _shot("title_options_1280")
	game.view.call("close_options")
	await _size(SIZES[0])
	game.view.call("confirm_quit")
	await _shot("title_quit_1920")
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	get_tree().quit()
