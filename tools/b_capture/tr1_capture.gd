extends Node
## PTN1 capture pack: the map city (`city`), the ROSTER notebook closed (`city`) and open (`deck_page`), the street with its room stickers and
## pen outlines / paths (`street`), a room hover (`room_hover`), the wheel's zoom to the city (`city_zoom`, the puddles at the zoom angle). A real seeded campaign in
## the game's own city mode, driven through the session (a view only where a shot is taken: a view per move would exhaust the
## renderer's instance limits). Windowed only, through
## `python tools/run_windowed.py --log <log> -- res://tools/b_capture/tr1_capture.tscn -- --out=<dir> [--seed=N] [--exposure=X]`.

const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const MapView := preload("res://scripts/ui/b/b_map_view.gd")
const StreetView := preload("res://scripts/ui/b/b_street_view.gd")
const SETTLE := 25
const MAP_SETTLE := 200
const STREET_SETTLE := 300
const MAX_STEPS := 6000
const QUIT_FRAMES := 5
const LOAD_FRAMES := 3600

var out_dir: String = "user://tr1_capture"
var campaign_seed: int = 7
var exposure: float = -1.0
var gamma: float = -1.0
var contrast: float = -1.0
var soften: float = -1.0
var map_only: bool = false
var hills: bool = false
var legacy: bool = false  # PNB1: the page's street shape (the "before" of the branching street)
var street_only: bool = false  # PNB1: the map shots are skipped; the street and street_mid only
var game: BGame = null
var done: Dictionary = {}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
		elif a.begins_with("--seed="):
			campaign_seed = int(a.substr(7))
		elif a.begins_with("--exposure="):
			exposure = float(a.substr(11))
		elif a.begins_with("--gamma="):
			gamma = float(a.substr(8))
		elif a.begins_with("--contrast="):
			contrast = float(a.substr(11))
		elif a.begins_with("--soften="):
			soften = float(a.substr(9))
		elif a == "--hills":
			hills = true
		elif a == "--map_only":
			map_only = true
		elif a == "--legacy":
			legacy = true
		elif a == "--street_only":
			street_only = true
	TakeoverFightConfig.proto_replay = legacy
	DirAccess.make_dir_recursive_absolute(out_dir)
	game = load("res://scenes/b/b_game.tscn").instantiate()
	add_child(game)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(name: String, settle: int = SETTLE) -> void:
	await _frames(settle)
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(name + ".png"))
	print("tr1_capture: ", name)


## Frames until `pred` holds (the jack-in and the page flights hand the screen over a few hundred frames later).
func _until_view(pred: Callable, limit: int = 1200) -> bool:
	for i in limit:
		if pred.call():
			return true
		await get_tree().process_frame
	return false


func _first_launchable(gs: BCampaignSession) -> Dictionary:
	for s in gs.c.sites:
		for o in gs.c.crew:
			if gs.site_why(String(s["id"]), o.id).is_empty():
				return {"site": String(s["id"]), "op": o.id}
	return {}


func _map_shots(gs: BCampaignSession) -> void:
	var v := game.view as MapView
	if exposure >= 0.0 and v._grade != null:
		v._grade.set_shader_parameter("exposure", exposure)
	if gamma >= 0.0 and v._grade != null:
		v._grade.set_shader_parameter("gamma", gamma)
	if soften >= 0.0 and v._grade != null:
		v._grade.set_shader_parameter("soften_px", soften)
	if contrast >= 0.0 and v._grade != null:
		v._grade.set_shader_parameter("contrast", contrast)
	await _frames(MAP_SETTLE)
	await _shot("city")
	if hills:  # PTN2 CY7: the hills past the outer ring, close (the camera panned toward the top left and zoomed in)
		var c2: CityIsoCamera = v.cam.copy()
		c2.pan_px(Vector2(240.0, 120.0))
		c2.zoom_about(Vector2(100.0, 200.0), 2.0, 10.0, 5000.0)
		v._city.set_iso(c2)
		await _shot("hills", 60)
		v._city.set_iso(v.cam)
		await _frames(30)
	var pick: Dictionary = _first_launchable(gs)
	if not pick.is_empty():
		v._hover_to(String(pick["site"]))
		await _shot("jack_hover")
		v._hover_to("")
	v.open_stack()
	await _shot("deck_page", 30)
	v.close_stack()


func _street_shots(gs: BCampaignSession) -> void:
	await _until_view(func() -> bool: return game.view is StreetView and not (game.view as StreetView).motion.playing())
	var v := game.view as StreetView
	if v == null:
		return
	await _frames(STREET_SETTLE)
	await _shot("street", 20)
	var hv: int = -1
	for id in v._rects.keys():
		if not v.has_room_sticker(int(id)) and (hv < 0 or int(id) < hv):
			hv = int(id)
	if hv >= 0:
		v.set_pen_room(hv)
		await _shot("room_hover", 40)
		v.set_pen_room(-1)
	print("tr1_capture: motion mode ", v.motion.mode, " playing ", v.motion.playing(), " kind ", v.motion.kind, " hud a ", v.hud.modulate.a)
	v.wheel_zoom(false)
	await _frames(10)
	print("tr1_capture: after wheel mode ", v.motion.mode, " playing ", v.motion.playing(), " kind ", v.motion.kind)
	await _shot("city_zoom", 90)
	# TR1: three more frames 8 apart over the zoom road: the moving fast traffic; the frame diff (mean abs RGB over the road band) is printed
	var cvw: Node = v._city
	var cmn: Node = cvw.find_child("CityMotion", false, false)
	var ml: CityMotionLayers = cmn.get("layers") as CityMotionLayers if cmn != null else null
	if ml != null:
		var tg: Node3D = cvw.layer(&"traffic")
		print("tr1_capture: traffic layer visible ", tg.visible if tg != null else "none", " street mmi ", ml._street_mmi != null and ml._street_mmi.visible, " count ", ml._street_mmi.multimesh.instance_count if ml._street_mmi != null else -1,
			" clock ", ml.layer_time(CityMotionClock.Layer.STREET_CARS), " paused ", ml.paused(), " live ", Motion.live(CityMotionLayers.STREET_CARS), " view ", ml.view, " covered ", ml.covered, " frozen ", CityMotionClock.frozen, " cut_on ", ml._street_mat.get_shader_parameter(&"cut_on") if ml._street_mat != null else "-", " deck ", ml._deck_mmi != null, " zoom lanes ", ml.has_zoom_lanes(), " corp ", ml.corp_cars != null, " streaks ", (cvw.find_child("ZoomRoad", true, false).get("streak_count") if cvw.find_child("ZoomRoad", true, false) != null else -1))
	else:
		print("tr1_capture: no motion layers")
	var zrn: Node = cvw.find_child("ZoomRoad", true, false)
	if zrn != null:
		var mv: Array = zrn.get("_moving")
		var cam0: CityIsoCamera = cvw.iso
		print("tr1_capture: eye ", cam0.eye(), " fwd ", cam0.forward(), " lanes ", mv.size())
		for q in mini(mv.size(), 14):
			var pl: PackedVector3Array = mv[q]
			print("tr1_capture: lane ", q, " ", pl[0], " -> ", pl[pl.size() - 1])
	var prev: Image = get_viewport().get_texture().get_image()
	for i in 3:
		await _shot("zoom_f%d" % i, 8)
		var cur: Image = get_viewport().get_texture().get_image()
		var sum := 0.0
		var n := 0
		for y in range(int(cur.get_height() * 0.6), cur.get_height(), 4):
			for x in range(0, cur.get_width(), 4):
				var a := prev.get_pixel(x, y)
				var b := cur.get_pixel(x, y)
				sum += absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b)
				n += 1
		print("tr1_capture: frame diff ", i, " ", sum / float(maxi(n, 1)))
		prev = cur
	var zr: Node = v._city.find_child("ZoomRoad", true, false)
	if zr != null:
		print("tr1_capture: zoom road visible ", (zr.get("_mesh_node") as Node3D).visible, " fade ", (zr.get("_mat") as ShaderMaterial).get_shader_parameter("fade_in"), " refl ", (zr.get("_mat") as ShaderMaterial).get_shader_parameter("refl_on"))
	else:
		print("tr1_capture: no ZoomRoad node")
	print("tr1_capture: city view ", v.in_city_view())
	v.wheel_zoom(true)
	await _frames(10)
	await _until_view(func() -> bool: return not v.motion.playing())
	await _frames(60)


func _street_move(gs: BCampaignSession) -> String:
	return Driver.next_move(gs)


func _run() -> void:
	game.new_campaign(campaign_seed)  # the real mode: the city map, the netrun streets on real buildings
	for i in LOAD_FRAMES:
		if game.gs != null:
			break
		await get_tree().process_frame
	await _frames(10)
	for step in MAX_STEPS:
		var gs: BCampaignSession = game.gs
		var c: BCampaignState = gs.c
		match c.screen:
			BCampaignState.SCREEN_MAP:
				if not done.has("map"):
					done["map"] = true
					game.refresh()
					if not street_only:
						await _map_shots(gs)
					if map_only:
						get_tree().quit()
						return
			BCampaignState.SCREEN_NETRUN:
				if not done.has("street"):
					done["street"] = true
					game.refresh()
					await _street_shots(gs)
				elif not done.has("mid") and c.street != null and c.street.path.size() >= 3:
					done["mid"] = true  # a street part way through: visited rooms, the cut-off ones
					game.refresh()
					await _until_view(func() -> bool: return game.view is StreetView and not (game.view as StreetView).motion.playing())
					await _frames(STREET_SETTLE)
					await _shot("street_mid", 20)
			_:
				pass
		if done.has("mid"):
			break
		var m: String = _street_move(gs) if c.screen == BCampaignState.SCREEN_NETRUN else Driver.next_move(gs)
		if m == "":
			print("tr1_capture: no move on ", c.screen)
			break
		var r: Dictionary = gs.move(m)
		if not bool(r["ok"]):
			print("tr1_capture: refused ", m, " ", r)
			break
	print("tr1_capture: shot ", done.keys())
	print("tr1_capture: done")
	await _frames(QUIT_FRAMES)
	get_tree().quit()
