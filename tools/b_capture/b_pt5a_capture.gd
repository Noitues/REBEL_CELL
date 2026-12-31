extends Node
## PT5a capture: the HQ boss fight (`fight`), the ARCHIVE (`archive`) and the ROSTER (`roster`) open over the city map, and a frame
## difference of the map behind (`city_moves`). Windowed only:
## `python tools/run_windowed.py --log <log> -- res://tools/b_capture/b_pt5a_capture.tscn -- --out=<dir>`.

const SETTLE := 60

var out_dir: String = "user://b_pt5a_capture"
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


func _img() -> Image:
	return get_viewport().get_texture().get_image()


func _shot(name: String) -> Image:
	await _frames(SETTLE)
	var im: Image = _img()
	im.save_png(out_dir.path_join(name + ".png"))
	print("b_pt5a_capture: ", name)
	return im


func _run() -> void:
	game = load("res://scenes/b/b_game.tscn").instantiate()
	add_child(game)
	game.start_jump(BJumpDriver.CAMPAIGN_BOSS)
	await _frames(20)
	await _shot("fight")
	game.start_jump(BJumpDriver.HQ_READY)
	await _frames(20)
	var a: Image = await _shot("map_a")
	WorldPanels.layer().open(&"hq")
	await _frames(SETTLE)
	WorldPanels.layer().finish()
	await _shot("archive")
	WorldPanels.layer().close_now()
	WorldPanels.layer().open(&"crew")
	await _frames(SETTLE)
	WorldPanels.layer().finish()
	var b: Image = await _shot("roster")
	WorldPanels.layer().close_now()
	await _frames(SETTLE)
	var c: Image = _img()
	var n: int = 0
	var da: PackedByteArray = a.get_data()
	var dc: PackedByteArray = c.get_data()
	if da.size() == dc.size():
		for i in range(0, da.size(), 4):
			if da[i] != dc[i] or da[i + 1] != dc[i + 1]:
				n += 1
	print("b_pt5a_capture: city_moves diff_px=", n)
	b = null
	get_tree().quit()
