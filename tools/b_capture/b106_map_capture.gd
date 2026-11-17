extends Node
## Art lane B, B-106: captures the integrated city map (CityMapMarks over the map's own CityView3D) in the real game flow on
## the campaign's city: the first map (stations and links), the map after the first won netrun (ours lime, the advance
## stickers), and the review of an incoming raid (screens_b107 raid_a: the route dotted, TARGET / THEN / END): a road raid
## called for real (BCampaignRaid.begin_raid at the first Heat mark whose route is a road), shown on the map. Also shoots each with the marks off (the RC1b 2D overlays)
## for comparison. Windowed only:
##   python tools/run_windowed.py --log <log> --timeout 1800 -- res://tools/b_capture/b106_map_capture.tscn -- --out=<dir>

const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const MAX_STEPS := 4000
const SETTLE := 90
const CITY_WAIT_CAP := 3000
## Frames to let the window resize land.
const SIZE_SETTLE := 10

var _out := "user://b106"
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
	print("B106CAP %s" % file)


## The map view once its city is drawn.
func _map_view() -> Control:
	for i in CITY_WAIT_CAP:
		var v: Control = game.view
		if v != null and v.has_method("route_lots") and bool(v.call("city_built")) and v.get("cam") != null:
			return v
		await get_tree().process_frame
	return null


## Prints each stop ring's centre and the route's ends as the map camera's px (where to look for them in the stills).
func _print_stops(v: Control, mk: CityMapMarks) -> void:
	if mk == null:
		return
	var cam: CityIsoCamera = v.get("cam")
	var cfg: CityConfig = mk.cfg
	var m: Dictionary = CityMapMarks.marks_for(game.gs, v.call("_places"), v.call("route_lots"))
	for st: Dictionary in m.get("stops", []):
		var cell: Rect2i = st["cell"]
		var c := Vector2(cell.position) + Vector2(cell.size) * 0.5
		var w: Vector3 = CityIsoCamera.lot_to_world(cfg, c, cfg.zr_mm_lift_bu + cfg.zr_mm_stop_float_bu + cfg.zr_mm_over_lift_bu)
		print("B106CAP stop %s %s cell=%s px=%s" % [st["id"], st["role"], str(cell), str(cam.project(w))])
	if mk.route_world.size() > 1:
		print("B106CAP route px %s .. %s view=%s" % [str(cam.project(mk.route_world[0])), str(cam.project(mk.route_world[-1])),
			str(v.get_global_rect())])


## Shoots the map with the marks on, then off (the 2D overlays), then on again.
func _both(tag: String) -> void:
	var v: Control = await _map_view()
	if v == null:
		print("B106CAP %s: no map" % tag)
		return
	await _frames(SETTLE)
	var mk: CityMapMarks = v.get("marks3d")
	print("B106CAP %s marks=%s" % [tag, str(mk.mark_names().size()) if mk != null else "-"])
	_print_stops(v, mk)
	await _shot(tag + "_3d.png")
	if mk != null:
		mk.visible = false
		v.set("marks3d", null)
		v.call("_place")
		await _frames(3)
		await _shot(tag + "_2d.png")
		v.set("marks3d", mk)
		mk.visible = true
		v.call("_place")
		await _frames(3)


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
	await _both("map_first")
	var claimed := false
	for step in MAX_STEPS:
		var c: BCampaignState = game.gs.c
		if c.screen == BCampaignState.SCREEN_MAP and claimed:
			break
		var m: String = Driver.next_move(game.gs)
		if m == "":
			break
		var res: Dictionary = game.apply_intent(m)
		if not bool(res["ok"]):
			print("B106CAP refused %s" % m)
			break
		for s in game.gs.c.sites:
			if String(s["state"]) == "claimed":
				claimed = true
		# skip the moves' animations: the stills are of the screens
		MotionSkip.complete_all(game)
		await _frames(2)
	await _frames(SETTLE)
	await _both("map_claimed")
	# a real called road raid: the raid of the first Heat mark whose route is a road (the PURGE when the site raids are on)
	var thr: int = int(game.gs.raid.thr_list()[0])
	for x in game.gs.raid.thr_list():
		if (game.gs.raid.route_for(int(x)).get("path", []) as Array).size() > 1:
			thr = int(x)
			break
	game.gs.raid.begin_raid(thr)
	var rt: Dictionary = game.gs.c.rctx.get("route", {})
	print("B106CAP raid called thr=%d screen=%s" % [thr, game.gs.c.screen])
	game.gs.c.screen = BCampaignState.SCREEN_MAP  # the review is shown on the map (the brief's own screen is build's)
	print("B106CAP raid route keys=%s path=%d sites=%s" % [str(rt.keys()), (rt.get("path", []) as Array).size(), str(rt.get("sites", []))])
	game.refresh()
	await _frames(3)
	if game.view != null and game.view.has_method("route_lots"):
		print("B106CAP route lots=%d" % (game.view.call("route_lots") as PackedVector2Array).size())
	await _both("raid_review")
	print("B106CAP done")
	await _frames(5)
	get_tree().quit(0)
