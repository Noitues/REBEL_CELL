extends Node
## SC4d: the map screen for the before / after pair: the first map with site B1 hovered, and the same frame with a road
## raid called (the RAID INCOMING banner and the order). Same inputs for both builds. Windowed only:
##   python tools/run_windowed.py --log <log> --timeout 900 -- --path . res://tools/b_capture/sc4d_map_capture.tscn -- --out=<dir>

const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const MAX_STEPS := 4000
const SETTLE := 90
const CITY_WAIT_CAP := 3000
const SIZE_SETTLE := 10
const HOVER_SITE := "B1"

var _out := "user://sc4d"
var _seed := 7
var _size := Vector2i(1920, 1080)
var game: BGame = null


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.trim_prefix("--out=")
		elif a.begins_with("--seed="):
			_seed = int(a.trim_prefix("--seed="))
	DirAccess.make_dir_recursive_absolute(_out)
	Settings.resolution = _size
	Settings.apply_display()
	game = load("res://scenes/b/b_game.tscn").instantiate()
	add_child(game)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	if img.get_size() != _size:
		img.resize(_size.x, _size.y, Image.INTERPOLATE_LANCZOS)
	img.save_png(_out.path_join(file))
	print("SC4DCAP %s" % file)


func _map_view() -> Control:
	for i in CITY_WAIT_CAP:
		var v: Control = game.view
		if v != null and v.has_method("route_lots") and bool(v.call("city_built")) and v.get("cam") != null:
			return v
		await get_tree().process_frame
	return null


## Hovers `id` the way the mouse does (the new view's `_hover_to`, else the old one's fields).
func _hover(v: Control, id: String) -> void:
	if v.has_method("_hover_to"):
		v.call("_hover_to", id)
	else:
		v.set("hover_site", id)
		v.call("_show_info")
	await _frames(5)


func _run() -> void:
	await _frames(SIZE_SETTLE)
	game.new_campaign(_seed)
	for step in MAX_STEPS:
		if game.gs.c.screen == BCampaignState.SCREEN_MAP:
			break
		var m0: String = Driver.next_move(game.gs)
		if m0 == "" or not bool(game.apply_intent(m0)["ok"]):
			break
		await _frames(2)
	var v: Control = await _map_view()
	if v == null:
		print("SC4DCAP no map")
		return
	await _frames(SETTLE)
	await _shot("map_idle.png")
	await _hover(v, HOVER_SITE)
	await _shot("map_hover.png")
	await _hover(v, "")
	var claimed := false
	for step in MAX_STEPS:
		if game.gs.c.screen == BCampaignState.SCREEN_MAP and claimed:
			break
		var m: String = Driver.next_move(game.gs)
		if m == "" or not bool(game.apply_intent(m)["ok"]):
			break
		for s in game.gs.c.sites:
			if String(s["state"]) == "claimed":
				claimed = true
		MotionSkip.complete_all(game)
		await _frames(2)
	var thr: int = int(game.gs.raid.thr_list()[0])
	for x in game.gs.raid.thr_list():
		if (game.gs.raid.route_for(int(x)).get("path", []) as Array).size() > 1:
			thr = int(x)
			break
	game.gs.raid.begin_raid(thr)
	game.gs.c.screen = BCampaignState.SCREEN_MAP
	game.refresh()
	await _frames(3)
	v = await _map_view()
	await _frames(SETTLE)
	await _shot("map_raid.png")
	get_tree().quit()
