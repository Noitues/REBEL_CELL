extends Node
## FOCUS1 capture: the title, its options, the game menu (and its options) of Campaign B, one PNG each (the fight, the shop and
## the raid plan come from b_capture.gd). Windowed only:
## `python tools/run_windowed.py --log <log> -- res://tools/b_capture/focus1_capture.tscn -- --out=<dir>`.

const SETTLE := 20

var out_dir: String = "user://focus1_capture"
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
	await _frames(SETTLE)
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(name + ".png"))
	print("focus1_capture: ", name)


func _run() -> void:
	await _shot("title")
	game.view.call("show_options")
	await _shot("title_options")
	game.view.call("close_options")
	game.new_campaign(7)
	await _frames(5)
	game.open_menu()
	await _shot("menu")
	get_tree().quit()
