extends Node
## PLU1 capture: plays a seeded Campaign B (the flow driver's moves) to the first netrun street, and at its first and middle layer
## saves one still, then a strip of `--frames` stills `--gap` frames apart (the living street: flicker, drips, fans). Windowed only:
## `python tools/run_windowed.py --log <log> -- res://tools/b_capture/plu1_capture.tscn -- --out=<dir> [--seed=N] [--frames=6] [--gap=12]`.

const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const MAX_STEPS := 4000
const CITY_SETTLE := 90
const CITY_WAIT_CAP := 1800
const QUIT_FRAMES := 5

var out_dir: String = "user://plu1_capture"
var seed_n: int = 7
var frames_n: int = 6
var gap: int = 12
var game: BGame = null
var shots: Dictionary = {}
var _last_k: int = -1


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
		elif a.begins_with("--seed="):
			seed_n = int(a.substr(7))
		elif a.begins_with("--frames="):
			frames_n = int(a.substr(9))
		elif a.begins_with("--gap="):
			gap = int(a.substr(6))
	DirAccess.make_dir_recursive_absolute(out_dir)
	game = load("res://scenes/b/b_game.tscn").instantiate()
	add_child(game)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _run() -> void:
	game.new_campaign(seed_n)
	for i in 3600:
		if game.gs != null:
			break
		await get_tree().process_frame
	await _frames(10)
	for n in MAX_STEPS:
		var c: BCampaignState = game.gs.c
		if c.screen == BCampaignState.SCREEN_NETRUN and c.street != null:
			var depth: int = c.street.layers.size()
			var k: int = c.street.path.size()
			var name: String = "s%d_L%d" % [seed_n, k]
			if k != _last_k:
				_last_k = k
				print("plu1_capture: layer ", k, " of ", depth, " at ", Time.get_ticks_msec() / 1000, " s")
			if (k == 0 or k == depth / 2) and not shots.has(name):
				var v: Control = game.view
				for i in CITY_WAIT_CAP:
					if bool(v.call("city_built")):
						break
					await get_tree().process_frame
				await _frames(CITY_SETTLE)
				get_viewport().get_texture().get_image().save_png(out_dir.path_join(name + ".png"))
				shots[name] = true
				print("plu1_capture: ", name)
				if k != 0:
					for j in frames_n:
						await RenderingServer.frame_post_draw
						get_viewport().get_texture().get_image().save_png(out_dir.path_join("%s_f%d.png" % [name, j]))
						await _frames(gap)
					print("plu1_capture: strip")
		if shots.size() >= 2:
			break
		var m: String = Driver.next_move(game.gs)
		print("plu1_capture: move ", m)
		if m == "" or not bool(game.apply_intent(m)["ok"]):
			break
	print("plu1_capture: done ", shots.keys())
	await _frames(QUIT_FRAMES)
	get_tree().quit(0)
