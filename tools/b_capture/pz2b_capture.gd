extends Node
## PZ2B capture (the netrun on the final stretch of real street): plays a seeded Campaign B to its first netrun street (as
## pz2a_capture) and shoots it. `--pz2=0`: today's plate (the game as shipped). `--pz2=1`: the game with zr_pz2_on (a tool
## switch for this run only: the city map lays the final-stretch rooms, BStreetView builds the netrun lot and frames it):
## the arrival's overview of every column, the focus framing on columns 1-2 (where the street starts), and the focus
## framing after advancing (columns 3-4, the framing the view glides to when the current layer is the third).
## Windowed only:
##   python tools/run_windowed.py --log <log> --timeout 900 -- --resolution 1920x1080 --fixed-fps 30 \
##       res://tools/b_capture/pz2b_capture.tscn -- --out=<dir> [--seed=7] [--pz2=1]
## Saves <out>/s<seed>_plate.png (pz2=0) or _over.png, _focus12.png, _focus34.png (pz2=1); prints PZ2BCAP lines.

const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const StreetView := preload("res://scripts/ui/b/b_street_view.gd")
const LOAD_FRAMES := 3600
const MAP_SETTLE := 120
const STEP_CAP := 1800
const IDLE_FRAMES := 45
const SHOT_SETTLE := 24

var out_dir: String = "user://pz2b_capture"
var campaign_seed: int = 7
var pz2: bool = false
var game: BGame = null


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
		elif a.begins_with("--seed="):
			campaign_seed = int(a.substr(7))
		elif a.begins_with("--pz2="):
			pz2 = a.substr(6) == "1"
	if pz2:
		var c: CityConfig = CityView3D.CONFIG
		c.zr_pz2_on = true  # this run only (the tool's process); the shipped flag stays off
	print("PZ2BCAP args %s pz2 %s flag %s" % [str(OS.get_cmdline_user_args()), str(pz2), str((CityView3D.CONFIG as CityConfig).get("zr_pz2_on"))])
	DirAccess.make_dir_recursive_absolute(out_dir)
	game = load("res://scenes/b/b_game.tscn").instantiate()
	add_child(game)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _busy() -> bool:
	if game.jacking or (game.jack != null and game.jack.playing()) or (game.fx != null and game.fx.playing()):
		return true
	var v: Control = game.view
	if v is StreetView:
		var sv := v as StreetView
		return sv.zooming() or (sv.motion != null and sv.motion.playing()) or sv.cine_playing() \
			or (sv.lot != null and is_instance_valid(sv.lot) and sv.lot.motion_running())
	return false


func _shot(name: String) -> void:
	await _frames(SHOT_SETTLE)
	await RenderingServer.frame_post_draw
	var p: String = out_dir.path_join("s%d_%s.png" % [campaign_seed, name])
	get_viewport().get_texture().get_image().save_png(p)
	print("PZ2BCAP shot ", p)


func _frame_on(sv: StreetView, cam: CityIsoCamera) -> void:
	sv.lot.glide(cam, true)
	sv._place()  # the view seats the lot's camera and lays the rooms' rects on it


func _run() -> void:
	game.new_campaign(campaign_seed)
	for i in LOAD_FRAMES:
		if game.gs != null:
			break
		await get_tree().process_frame
	await _frames(10)
	var gs: BCampaignSession = game.gs
	for step in 400:
		if gs.c.screen == BCampaignState.SCREEN_MAP:
			break
		var m0: String = Driver.next_move(gs)
		if m0 == "" or not bool(gs.move(m0)["ok"]):
			break
	game.refresh()
	await _frames(MAP_SETTLE)
	var pick: Dictionary = {}
	for s in gs.c.sites:
		for o in gs.c.crew:
			if pick.is_empty() and gs.site_why(String(s["id"]), o.id).is_empty():
				pick = {"site": String(s["id"]), "op": o.id}
	if pick.is_empty():
		print("PZ2BCAP no launchable site")
		get_tree().quit()
		return
	var t_jack: int = Time.get_ticks_msec()
	game.apply_intent("site:%s@%d" % [pick["site"], pick["op"]])
	var idle: int = 0
	var started: bool = false
	for i in STEP_CAP:
		await get_tree().process_frame
		if _busy():
			started = true
			idle = 0
		else:
			idle += 1
			if started and idle >= IDLE_FRAMES:
				break
	var v: Control = game.view
	if not (v is StreetView):
		print("PZ2BCAP not on the street")
		get_tree().quit()
		return
	var sv := v as StreetView
	print("PZ2BCAP street settled after %d ms, site %s" % [Time.get_ticks_msec() - t_jack, pick["site"]])
	if not pz2:
		await _shot("plate")
		print("PZ2BCAP done")
		get_tree().quit()
		return
	if not sv.lot_active():
		print("PZ2BCAP the lot is not built (run %s, columns %s, stretch %s, city %s, model %s)" % [str(sv.run.get("run_id", "")), str(sv.run.has("columns")), str(gs.city.final_stretch if gs.city != null else null), str(sv._city != null), str(sv._city.model != null if sv._city != null else false)] + " flag %s" % str((CityView3D.CONFIG as CityConfig).get("zr_pz2_on")))
		get_tree().quit()
		return
	var lot: CityNetrunLot = sv.lot
	var rooms: Array = (lot.def3d.slice as Dictionary).get("rooms", [])
	var vs := Vector2(sv._city.size)
	print("PZ2BCAP columns %s parts %d hidden %d rects %d" % [str(sv.run["columns"]), lot.parts, (lot.get("_hidden") as Array).size(), sv._rects.size()])
	_frame_on(sv, CityNetrunLot.overview_cam(lot.cfg, lot.frame, rooms, lot.spans, vs))
	await _shot("over")
	_frame_on(sv, CityNetrunLot.focus_cam(lot.cfg, lot.frame, rooms, lot.spans, -1, vs))
	await _shot("focus12")
	_frame_on(sv, CityNetrunLot.focus_cam(lot.cfg, lot.frame, rooms, lot.spans, 2, vs))
	await _shot("focus34")
	print("PZ2BCAP done")
	await _frames(5)
	get_tree().quit()
