extends Node
## BOSSUI1 capture pack: the campaign map with the boss-ability tapes on the tier 3 sites (`map`), the HQ boss screen with the ability lines
## (OFF for a held site) and no DEV panel (`boss`). Windowed only, through
##   python tools/run_windowed.py --log <log> --timeout 1200 -- --resolution 1280x720 res://tools/b_capture/bossui1_capture.tscn -- --out=<dir>

const SCENE := "res://scenes/b/b_game.tscn"
const SETTLE := 60
const CITY_WAIT_CAP := 3000

var out_dir: String = "user://bossui1"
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


func _shot(name: String) -> void:
	await _frames(SETTLE)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(name + ".png"))
	print("bossui1_capture: ", name)


func _run() -> void:
	game = load(SCENE).instantiate()
	game.save_path = "user://bossui1_capture.save"
	add_child(game)
	await _frames(10)
	if game.start_jump(BJumpDriver.HQ_READY):
		for i in CITY_WAIT_CAP:
			var v: Control = game.view
			if v != null and v.has_method("city_built") and bool(v.call("city_built")):
				break
			await get_tree().process_frame
		await _shot("map")
	if game.start_jump(BJumpDriver.CAMPAIGN_BOSS):
		var s: TakeoverState = game.gs.c.fight
		print("bossui1_capture: held=", (s.b1["held"] as Dictionary).keys() if s != null and TakeoverBoss1.on(s) else "not boss1")
		await _shot("boss")
	get_tree().quit()
