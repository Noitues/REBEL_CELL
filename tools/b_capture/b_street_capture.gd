extends Node
## S8f street capture: plays a seeded Campaign B (the flow driver's moves) and saves the first / middle / last netrun
## layer of every street of the depths asked (default 8 and 10), for the sheet beside art's staged-run plates. Windowed only:
## `python tools/run_windowed.py --log <log> -- res://tools/b_capture/b_street_capture.tscn -- --out=<dir> [--seed=N] [--depths=8,10]`.

const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const MAX_STEPS := 4000
const CITY_SETTLE := 90
const CITY_WAIT_CAP := 1800
const QUIT_FRAMES := 5

var out_dir: String = "user://b_street_capture"
var seed_n: int = 7
var want: Array[int] = [8, 10]
var game: BGame = null
var shots: Dictionary = {}
## --force-depth=N regenerates the first street at N layers (the default street depth is 8).
var force_depth: int = 0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
		elif a.begins_with("--seed="):
			seed_n = int(a.substr(7))
		elif a.begins_with("--force-depth="):
			force_depth = int(a.substr(14))
		elif a.begins_with("--depths="):
			want.clear()
			for d in a.substr(9).split(","):
				want.append(int(d))
	DirAccess.make_dir_recursive_absolute(out_dir)
	game = load("res://scenes/b/b_game.tscn").instantiate()
	add_child(game)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _key(d: int, k: int) -> String:
	return "d%02d_L%d" % [d, k]


func _done() -> bool:
	for d in want:
		for k in [0, d / 2, d - 1]:
			if not shots.has(_key(d, k)):
				return false
	return true


func _run() -> void:
	game.new_campaign(seed_n)
	for n in MAX_STEPS:
		var c: BCampaignState = game.gs.c
		if c.screen == BCampaignState.SCREEN_NETRUN and c.street != null:
			if force_depth > 0 and c.street.path.is_empty() and c.street.layers.size() != force_depth:
				# A street of the depth asked (a deeper street than the seed's first): regenerated in place, like a new visit.
				game.gs.ss.start(c.street, c.street.op, StreetGenerator.options(force_depth))
				game.refresh()
			var depth: int = c.street.layers.size()
			var k: int = c.street.path.size()
			var name: String = _key(depth, k)
			if want.has(depth) and (k == 0 or k == depth / 2 or k == depth - 1) and not shots.has(name):
				var v: Control = game.view
				for i in CITY_WAIT_CAP:
					if bool(v.call("city_built")):
						break
					await get_tree().process_frame
				await _frames(CITY_SETTLE)
				get_viewport().get_texture().get_image().save_png(out_dir.path_join(name + ".png"))
				shots[name] = true
				print("b_street_capture: ", name)
		if _done():
			break
		var m: String = Driver.next_move(game.gs)
		if m == "" or not bool(game.apply_intent(m)["ok"]):
			break
	print("b_street_capture: done ", shots.keys())
	await _frames(QUIT_FRAMES)
	get_tree().quit(0)
