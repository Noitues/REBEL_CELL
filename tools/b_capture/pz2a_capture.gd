extends Node
## PZ2A capture (the netrun lot built into the real city): plays a seeded Campaign B to its first netrun street (as
## pcn1_capture's jack-in), waits for the street to settle, then shoots (a) today's plate, (b) the street's own city parked on
## the lot camera (CityNetrunLot.parked_cam) with the plate off and no lot, (c) the same with the lot built in (band weight 1),
## and a 6-frame strip of the camera dollying in across the lot's band (zr_pz2_band_bu) as the kit fades in. Windowed only:
##   python tools/run_windowed.py --log <log> --timeout 900 -- --resolution 1920x1080 --fixed-fps 30 \
##       res://tools/b_capture/pz2a_capture.tscn -- --out=<dir> [--seed=7]
## Saves <out>/s<seed>_plate.png, _off.png, _lot.png, _strip_<k>.png; prints PZ2ACAP lines.

const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const StreetView := preload("res://scripts/ui/b/b_street_view.gd")
const LOAD_FRAMES := 3600
const MAP_SETTLE := 120
const STEP_CAP := 1500
const IDLE_FRAMES := 45
const SHOT_SETTLE := 20
const STRIP := 6
const STRIP_FAR_K := 3.2

var out_dir: String = "user://pz2a_capture"
var campaign_seed: int = 7
var game: BGame = null
var _view: Control = null


## The street view with only the city's picture (the plate and every overlay off; the view re-shows them on refresh).
func _bare() -> void:
	if _view == null:
		return
	var tex: TextureRect = _view.get("_tex") as TextureRect
	for c: Node in _view.get_children():
		if c is CanvasItem and c != tex:
			(c as CanvasItem).visible = false
	if tex != null:
		tex.visible = true
		tex.modulate.a = 1.0
	for c2: Node in game.get_children():
		if c2 is CanvasLayer:
			(c2 as CanvasLayer).visible = false


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
		elif a.begins_with("--seed="):
			campaign_seed = int(a.substr(7))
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
		return sv.zooming() or (sv.motion != null and sv.motion.playing()) or sv.cine_playing()
	return false


func _shot(name: String, cv: CityView3D = null, cam: CityIsoCamera = null) -> void:
	for i in SHOT_SETTLE:
		if cv != null and cam != null:
			cv.set_iso(cam)
			_bare()
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var p: String = out_dir.path_join("s%d_%s.png" % [campaign_seed, name])
	get_viewport().get_texture().get_image().save_png(p)
	print("PZ2ACAP shot ", p)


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
		print("PZ2ACAP no launchable site")
		get_tree().quit()
		return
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
		print("PZ2ACAP not on the street")
		get_tree().quit()
		return
	await _shot("plate")
	_view = v
	var cv: CityView3D = v.get("_city") as CityView3D
	var run: Dictionary = gs.street_run()
	var recs: Dictionary = {}
	for nd in gs.c.street.nodes():
		recs[nd.id] = gs.room_lot(nd.id)
	var def3d: NetrunKit3dDef = CityNetrunLot.game_def()
	var kit: NetrunKitDef = load(NetrunKitDef.CONTENT_PATH) as NetrunKitDef
	var t0: int = Time.get_ticks_msec()
	var lot: Dictionary = NetrunLotSlice.from_run(cv.cfg, kit, def3d, run, gs.c.street, recs, cv.model, gs.city.city_seed)
	var t1: int = Time.get_ticks_msec()
	var node := CityNetrunLot.new()
	node.build(cv, lot, def3d)
	var t2: int = Time.get_ticks_msec()
	var wx: Vector2 = node.win
	var vp := Vector2(cv.size)
	var cam: CityIsoCamera = CityNetrunLot.parked_cam(cv.cfg, lot["frame"], (def3d.slice as Dictionary).get("rooms", []), wx, vp)
	print("PZ2ACAP slice_ms=%d build_ms=%d parts=%d hidden=%d win=%s eye_d=%.1f" % [t1 - t0, t2 - t1, node.parts,
		(node.get("_hidden") as Array).size(), str(wx), cam.eye().distance_to(node.centre)])
	await _shot("off", cv, cam)
	cv.add_child(node)
	node.hold = 1.0
	await _shot("lot", cv, cam)
	node.hold = -1.0
	var far: float = cv.cfg.zr_pz2_band_bu.x * 1.15
	var d_park: float = cam.eye_distance()
	for k in STRIP:
		var c2: CityIsoCamera = cam.copy()
		var d: float = lerpf(far, d_park, float(k) / float(STRIP - 1))
		c2.ortho = cam.ortho * d / maxf(d_park, 0.001)
		await _shot("strip_%d" % k, cv, c2)
		print("PZ2ACAP strip %d eye=%.1f weight=%.3f" % [k, c2.eye().distance_to(node.centre), node.weight])
	print("PZ2ACAP done")
	await _frames(5)
	get_tree().quit()
