extends Node
## CO2-b7 capture: the title (no save, 1280 x 720) and the in-game menu.
## Windowed only, through `python tools/run_windowed.py --log <log> -- res://tools/b_capture/co2b7_capture.tscn -- --out=<dir>`.

const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const SIZE := Vector2i(1280, 720)
const SEED := 7
const PLAY_MOVES := 30
const SETTLE := 150

var out_dir: String = "user://co2b7_capture"
var game: BGame = null


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out_dir)
	game = load("res://scenes/b/b_game.tscn").instantiate()
	game.save_path = "user://co2b7_capture.save"
	add_child(game)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(name: String) -> void:
	await _frames(SETTLE)
	var img: Image = get_viewport().get_texture().get_image()
	img.save_png(out_dir.path_join(name + ".png"))
	print("co2b7_capture: ", name, " ", img.get_size())


func _run() -> void:
	get_window().size = SIZE
	await _frames(10)
	print("co2b7_capture: plan seed ", CityPlan.current().city_seed, " solace hq ", NeonCity.hq_of(&"solace"))
	await _shot("title_nosave")
	var gs: BCampaignSession = BCampaignSession.new_campaign(SEED, null, null, BCitySource.maker())
	for i in PLAY_MOVES:
		var m: String = Driver.next_move(gs)
		if m == "" or not bool(gs.move(m).get("ok", false)):
			break
	game.gs = gs
	game.refresh()
	await _frames(30)
	game.open_menu()
	await _frames(5)
	await _shot("menu")
	get_tree().quit()
