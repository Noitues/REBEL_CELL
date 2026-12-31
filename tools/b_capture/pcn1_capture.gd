extends Node
## PCN1 capture (CY5 jack-in, NR14 end of netrun): films the real game on a fixed clock, one jpg per FRAME_STEP frames. `in/` is the
## jack-in from the picked node (the map, the wipe, the pulse, the switch, the dive, REVEAL / MARK / ZOOM); `out/` is the street's
## end (the campaign sent back to the map, then the move back, the exit's street side, the map side with its slap). Each frame logs
## one line to <out>/frames.csv (step, frame, time, jacking, jack playing, street zooming, motion kind / mode). Windowed only, with
## `--fixed-fps 30`:
##   python tools/run_windowed.py --log <log> --timeout 900 -- --resolution 1280x720 --fixed-fps 30 \
##       res://tools/b_capture/pcn1_capture.tscn -- --out=<dir> [--seed=7]

const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const StreetView := preload("res://scripts/ui/b/b_street_view.gd")
const MAP_SETTLE := 240
const IDLE_FRAMES := 45
const STEP_CAP := 900
const FRAME_STEP := 2
## PZ1: `--step=N` films every Nth frame (1: every frame, for the continuity curve).
var frame_step: int = FRAME_STEP
const LOAD_FRAMES := 3600

var out_dir: String = "user://pcn1_capture"
var campaign_seed: int = 7
## `out/` leaves the street from a lost room (--lost=1) instead of a won one.
var lost: bool = false
var game: BGame = null
var _csv: PackedStringArray = PackedStringArray()
var _n: int = 0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
		elif a.begins_with("--seed="):
			campaign_seed = int(a.substr(7))
		elif a == "--lost=1":
			lost = true
		elif a.begins_with("--step="):
			frame_step = maxi(1, int(a.substr(7)))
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


func _line(step: String) -> String:
	var v: Control = game.view
	var zooming: bool = v is StreetView and (v as StreetView).zooming()
	var kind: String = ""
	if v is StreetView and (v as StreetView).motion != null:
		var m: BStreetMotion = (v as StreetView).motion
		kind = "%s/%d/%s" % [String(m.kind), int(m.mode), String((v as StreetView).cine.kind) if (v as StreetView).cine != null else ""]
	var share: String = "%.3f/%.3f" % [(v as StreetView).dive_share(true), (v as StreetView).dive_share(false)] if v is StreetView else "-"
	kind += "|w=%s|over=%s" % [share, str(game.jack.map_over_on())]
	var ic: CityIsoCamera = (v as StreetView).city_cam() if v is StreetView else null
	if ic != null:
		kind += "|cam=%.1f %.1f %.1f o%.1f f%.2f p%.1f y%.1f s%.3f" % [ic.target.x, ic.target.y, ic.target.z, ic.ortho, ic.fov_deg,
			ic.pitch_deg, ic.yaw_deg, ic.shift_y]
	if v is StreetView:
		# PZ1: what draws the street city (the picture, its viewport, the occluder set)
		var tx: TextureRect = v.get("_tex") as TextureRect
		var st: TextureRect = v.get("_stage_tex") as TextureRect
		var cv: CityView3D = v.get("_city") as CityView3D
		kind += "|tex=%s a%.2f st=%s a%.2f" % [str(tx.visible) if tx != null else "-", tx.modulate.a if tx != null else -1.0,
			str(st.visible) if st != null else "-", st.modulate.a if st != null else -1.0]
		if cv != null:
			kind += "|vp=%d cov=%s band=%d step=%d" % [cv.render_target_update_mode, str(cv.covered), cv.band_lock, int(cv.get("_render_step"))]
			if cv.zoom_street != null:
				kind += "|occ=%s m%.2f l%.2f n%d" % [String(cv.zoom_street.get("_last_key")).left(12), cv.zoom_street.melt,
					float(cv.zoom_street.get("land_amt")) if cv.zoom_street.get("land_amt") != null else -1.0, cv.zoom_street.classes.size()]
				kind += " fl%d ls%d hk%d sk%d" % [(cv.zoom_street.get("_flat") as Dictionary).size(),
					(cv.zoom_street.get("_land_classes") as Dictionary).size(), (cv.zoom_street.get("_hosts") as Dictionary).size(),
					(cv.zoom_street.get("_skip_hidden") as Dictionary).size()]
	return "%s,%d,%.3f,%s,%s,%s,%s" % [step, _n, float(_n) / 30.0, str(game.jacking), str(game.jack.playing()), str(zooming), kind]


## Films `step` until nothing has played for IDLE_FRAMES (after it first played), capped.
func _film(step: String) -> void:
	var dir: String = out_dir.path_join(step)
	DirAccess.make_dir_recursive_absolute(dir)
	var idle: int = 0
	var started: bool = false
	for i in STEP_CAP:
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		if i % frame_step == 0:
			get_viewport().get_texture().get_image().save_jpg(dir.path_join("f_%04d.jpg" % i), 0.9)
			_csv.append(_line(step) + ",%d" % i)
		_n += 1
		if _busy():
			started = true
			idle = 0
		else:
			idle += 1
			if started and idle >= IDLE_FRAMES:
				break
	_flush()


func _flush() -> void:
	var f := FileAccess.open(out_dir.path_join("frames.csv"), FileAccess.WRITE)
	f.store_string("step,n,t,jacking,jack,zooming,motion,i\n" + "\n".join(_csv) + "\n")
	f.close()


func _first_launchable(gs: BCampaignSession) -> Dictionary:
	for s in gs.c.sites:
		for o in gs.c.crew:
			if gs.site_why(String(s["id"]), o.id).is_empty():
				return {"site": String(s["id"]), "op": o.id}
	return {}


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
	var pick: Dictionary = _first_launchable(gs)
	if pick.is_empty():
		print("pcn1_capture: no launchable site")
		get_tree().quit()
		return
	# the map's frames before the press, then the jack-in itself
	game.apply_intent("site:%s@%d" % [pick["site"], pick["op"]])
	print("pcn1_capture: jack-in to ", pick["site"])
	await _film("in")
	var v: Control = game.view
	print("pcn1_capture: after jack-in view ", v.get_class(), " ", v is StreetView)
	await _frames(60)
	# the street's end: the campaign goes back to the map, the street's own move back and exit play, then the map side
	if v is StreetView:
		var bg: Control = v
		var bmo: BStreetMotion = (v as StreetView).motion
		# the street left from a fought room, as the real T5: the camera in the room's combat pose, won (or lost with --lost=1)
		bmo.play(CityZoomMotion.K_T2, BStreetStage.zoom_room(gs.c.street))
		bmo.complete_motion()
		bmo.play(CityZoomMotion.K_LOSE if lost else CityZoomMotion.K_WON)
		bmo.complete_motion()
		gs.c.screen = BCampaignState.SCREEN_MAP
		game.street_bg = null
		game._view_script = null
		game._leave_street(bg, bmo, lost, {})
		print("pcn1_capture: leave called: kind=", bmo.kind, " mode=", bmo.mode, " view_same=", game.view == bg, " jack=", game.jack.playing())
		await _frames(30)
		print("pcn1_capture: +30f: kind=", bmo.kind, " mode=", bmo.mode, " view=", game.view, " screen=", gs.c.screen, " jack=", game.jack.playing())
		await _film("out")
	print("pcn1_capture: done")
	await _frames(5)
	get_tree().quit()
