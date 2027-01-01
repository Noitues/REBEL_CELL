extends Node
## PZ2F capture (PZ2 plan S6-S7 on the netrun lot, zr_pz2_on for this run only): plays a seeded Campaign B to its first
## netrun street (as pz2b_capture), shoots the street as the game left it ("settled"), then replays the arrival on the parked
## overview and on the first focus framing with the clock held (BStreetCine.hold + seek): park (walls whole), the walls
## dissolving (two shares), the pen tracing, the stickers on; then the departure's seal on the focus framing.
## Windowed only:
##   python tools/run_windowed.py --log <log> --timeout 900 -- --resolution 1920x1080 --fixed-fps 30 \
##       res://tools/b_capture/pz2f_capture.tscn -- --out=<dir> [--seed=7]
## Saves <out>/s<seed>_<framing>_<beat>.png; prints PZ2FCAP lines.

const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const StreetView := preload("res://scripts/ui/b/b_street_view.gd")
const LOAD_FRAMES := 3600
const MAP_SETTLE := 120
const STEP_CAP := 2400
const IDLE_FRAMES := 45
const SHOT_SETTLE := 20
const SLAP_FRAMES := 40

var out_dir: String = "user://pz2f_capture"
var campaign_seed: int = 7
var game: BGame = null


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
		elif a.begins_with("--seed="):
			campaign_seed = int(a.substr(7))
	var c: CityConfig = CityView3D.CONFIG
	c.zr_pz2_on = true  # this run only (the tool's process); the shipped flag stays off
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


func _shot(name: String, settle: int = SHOT_SETTLE) -> void:
	await _frames(settle)
	await RenderingServer.frame_post_draw
	var p: String = out_dir.path_join("s%d_%s.png" % [campaign_seed, name])
	get_viewport().get_texture().get_image().save_png(p)
	print("PZ2FCAP shot ", p)


func _frame_on(sv: StreetView, cam: CityIsoCamera) -> void:
	sv.lot.glide(cam, true)
	sv._place()  # the view seats the lot's camera, lays the rooms' rects and the pen on it


## The arrival replayed on the framing now, clock held: park, walls 35 % / 70 %, the pen at 60 %, the stickers.
func _arrival(sv: StreetView, tag: String) -> void:
	var cine: BStreetCine = sv.cine
	cine.hold = true
	cine.plate = null
	cine.walls = sv.lot
	cine.stage = sv.lot_marks
	cine.arrive()
	var b: PackedFloat32Array = BStreetCine.beats(BStreetCine.K_ARRIVE)
	cine.seek(b[0] * 0.5)
	await _shot(tag + "_1park")
	cine.seek(b[0] + b[1] * 0.35)
	await _shot(tag + "_2walls35")
	cine.seek(b[0] + b[1] * 0.7)
	await _shot(tag + "_3walls70")
	cine.seek(b[0] + b[1] + b[2] * 0.6)
	await _shot(tag + "_4pen")
	cine.seek(b[0] + b[1] + b[2] + 0.01)
	await _shot(tag + "_5stickers", SLAP_FRAMES)
	print("PZ2FCAP %s walls %s marks routes %d stickers %d" % [tag, _walls(sv), sv.lot_marks.pen.get_child_count(), sv.lot_marks.stickers.size()])
	cine.hold = false
	cine.complete_motion()


func _walls(sv: StreetView) -> String:
	var out: Array = []
	var ids: Array = sv.lot.plugs.keys()
	IdSort.sort_ids(ids)
	for id: Variant in ids:
		out.append("%d:%.2f" % [int(id), sv.lot.wall_of(int(id))])
	return " ".join(out)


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
		print("PZ2FCAP no launchable site")
		get_tree().quit()
		return
	game.apply_intent("site:%s@%d" % [pick["site"], pick["op"]])
	var idle: int = 0
	var started: bool = false
	var mid: bool = false
	for i in STEP_CAP:
		await get_tree().process_frame
		var v0: Control = game.view
		if not mid and v0 is StreetView and (v0 as StreetView).cine_playing() and (v0 as StreetView).lot_active():
			mid = true
			await _shot("game_arrival", 0)  # the live arrival (walls going on the parked overview)
		if _busy():
			started = true
			idle = 0
		else:
			idle += 1
			if started and idle >= IDLE_FRAMES:
				break
	var v: Control = game.view
	if not (v is StreetView) or not (v as StreetView).lot_active():
		print("PZ2FCAP not on the lot")
		get_tree().quit()
		return
	var sv := v as StreetView
	await _shot("game_settled")
	print("PZ2FCAP settled: mode %s walls %s marks visible %s rects %d" % [sv.lot.built_mode, _walls(sv), str(sv.lot_marks.visible), sv._rects.size()])
	var lot: CityNetrunLot = sv.lot
	var rooms: Array = lot.rooms()
	var vs := Vector2(sv._city.size)
	var n: int = lot.spans.size()
	lot.set_window(Vector2i(0, n - 1), "over")
	_frame_on(sv, CityNetrunLot.overview_cam(lot.cfg, lot.frame, rooms, lot.spans, vs))
	await _arrival(sv, "over")
	lot.set_window(CityNetrunLot.focus_cols(lot.cfg, n, -1), "focus")
	_frame_on(sv, CityNetrunLot.focus_cam(lot.cfg, lot.frame, rooms, lot.spans, -1, vs))
	await _arrival(sv, "focus")
	# the departure's seal on the focus framing
	var cine: BStreetCine = sv.cine
	cine.hold = true
	cine.walls = lot
	cine.stage = sv.lot_marks
	cine.depart()
	var d: PackedFloat32Array = BStreetCine.beats(BStreetCine.K_DEPART)
	cine.seek(d[0] + d[1] * 0.5)
	await _shot("focus_6seal")
	cine.hold = false
	cine.complete_motion()
	print("PZ2FCAP done")
	await _frames(5)
	get_tree().quit()
