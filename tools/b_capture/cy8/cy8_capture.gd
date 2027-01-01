extends Node
## PTN1 capture pack: the map city (`city`), the ROSTER notebook closed (`city`) and open (`deck_page`), the street with its room stickers and
## pen outlines / paths (`street`), a room hover (`room_hover`), the wheel's zoom to the city (`city_zoom`, the puddles at the zoom angle). A real seeded campaign in
## the game's own city mode, driven through the session (a view only where a shot is taken: a view per move would exhaust the
## renderer's instance limits). Windowed only, through
## `python tools/run_windowed.py --log <log> -- res://tools/b_capture/b_ptn1_capture.tscn -- --out=<dir> [--seed=N] [--exposure=X]`.

const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const MapView := preload("res://scripts/ui/b/b_map_view.gd")
const StreetView := preload("res://scripts/ui/b/b_street_view.gd")
const SETTLE := 25
const MAP_SETTLE := 200
const STREET_SETTLE := 300
const MAX_STEPS := 6000
const QUIT_FRAMES := 5
const LOAD_FRAMES := 3600

var out_dir: String = "user://b_ptn1_capture"
var campaign_seed: int = 7
var exposure: float = -1.0
var gamma: float = -1.0
var contrast: float = -1.0
var soften: float = -1.0
var sharpen: float = -1.0
var black_pt: float = -1.0
var near_m: float = -1.0
var road_m: float = -1.0
var tilt: float = -1.0  # CY10: -1 = the config's value
var sets: Array[String] = []  # CY11: --set=name=value (CityConfig property, floats / colours as r,g,b), repeatable
var zoom_dense: bool = false
var map_only: bool = false
var hills: bool = false
var probe: bool = false
var probe_earth: bool = false
var hills_cam: String = ""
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
		elif a.begins_with("--sharpen="):
			sharpen = float(a.substr(10))
		elif a.begins_with("--black="):
			black_pt = float(a.substr(8))
		elif a.begins_with("--near="):
			near_m = float(a.substr(7))
		elif a.begins_with("--road="):
			road_m = float(a.substr(7))
		elif a.begins_with("--set="):
			sets.append(a.substr(6))
		elif a.begins_with("--tilt="):
			tilt = float(a.substr(7))
		elif a == "--zoom_dense":
			zoom_dense = true
		elif a.begins_with("--hills_cam="):
			hills_cam = a.substr(12)
			hills = true
		elif a == "--hills":
			hills = true
		elif a == "--probe":
			probe = true
			hills = true
		elif a == "--probe_earth":
			probe_earth = true
		elif a == "--map_only":
			map_only = true
		elif a == "--legacy":
			legacy = true
		elif a == "--street_only":
			street_only = true
	TakeoverFightConfig.proto_replay = legacy
	var cy9_cfg: CityConfig = CityView3D.CONFIG
	if near_m >= 0.0:
		cy9_cfg.zr_pz2_near_m = near_m
	if road_m >= 0.0:
		cy9_cfg.zr_cy10_road_m = road_m
	if tilt >= 0.0:
		cy9_cfg.zr_cy9_tilt_deg = tilt
	for kv in sets:
		var parts: PackedStringArray = kv.split("=")
		var cur: Variant = cy9_cfg.get(parts[0])
		if cur is Color:
			var c3: PackedStringArray = parts[1].split(",")
			cy9_cfg.set(parts[0], Color(float(c3[0]), float(c3[1]), float(c3[2])))
		elif cur is int:
			cy9_cfg.set(parts[0], int(parts[1]))
		elif cur is bool:
			cy9_cfg.set(parts[0], parts[1] == "true")
		else:
			cy9_cfg.set(parts[0], float(parts[1]))
		print("cy8_capture: set ", parts[0], " = ", cy9_cfg.get(parts[0]))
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
	print("cy8_capture: ", name)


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
	if sharpen >= 0.0 and v._grade != null:
		v._grade.set_shader_parameter("sharpen_k", sharpen)
	if black_pt >= 0.0 and v._grade != null:
		v._grade.set_shader_parameter("black_pt", black_pt)
	if contrast >= 0.0 and v._grade != null:
		v._grade.set_shader_parameter("contrast", contrast)
	await _frames(MAP_SETTLE)
	var lnd0: Node = v._city.land
	if lnd0 != null:
		var mo := (lnd0 as MeshInstance3D).material_override as ShaderMaterial
		print("cy8_capture: land mat bay ", mo.get_shader_parameter("bay"), " land ", mo.get_shader_parameter("bay_land"), " mul ", mo.get_shader_parameter("hills_mul"), " ramp ", mo.get_shader_parameter("ramp_lit"), " vis ", (lnd0 as Node3D).visible)
	for ch in v._city.find_children("*", "MeshInstance3D", true, false):
		var m3 := ch as MeshInstance3D
		if m3.mesh != null and (m3.mesh.get_aabb().size.y > 150.0 or String(m3.name).contains("Land") or String(m3.name).contains("Terrain") or String(m3.name).contains("Hill")):
			print("cy8_capture: tall mesh ", m3.get_path(), " ", m3.mesh.get_aabb(), " mat ", m3.material_override, " ", (m3.material_override as ShaderMaterial).shader.resource_path if m3.material_override is ShaderMaterial else "", " vis ", m3.is_visible_in_tree())
	await _shot("city")
	if hills:  # CEN3: the map camera orbited / lowered toward the hills past the outer ring; same cameras in both trees
		var cands: Array = [[135.0, 28.0, 2300.0, 0.0, 0.6], [135.0, 28.0, -2300.0, 0.0, 0.6], [135.0, 28.0, 0.0, 2300.0, 0.6], [135.0, 28.0, 0.0, -2300.0, 0.6], [135.0, 40.0, 2300.0, 2300.0, 0.6], [135.0, 40.0, -2300.0, -2300.0, 0.6], [135.0, 40.0, 2300.0, -2300.0, 0.6], [135.0, 40.0, -2300.0, 2300.0, 0.6]]
		if hills_cam != "":
			cands = []
			for part in hills_cam.split(";"):
				var p: PackedStringArray = part.split(",")
				cands.append([float(p[0]), float(p[1]), float(p[2]), float(p[3]), float(p[4])])
		var n: int = 0
		for cd in cands:
			var c2: CityIsoCamera = v.cam.copy()
			c2.yaw_deg = float(cd[0])
			c2.pitch_deg = float(cd[1])
			c2.ortho = c2.ortho * float(cd[4])
			c2.target = c2.target + Vector3(float(cd[2]), 0.0, float(cd[3]))
			v._city.set_iso(c2)
			print("cy8_capture: cand ", n, " ", cd, " fov ", c2.fov_deg, " ortho ", c2.ortho, " target ", c2.target)
			await _shot("hills_%d" % n, 60)
			n += 1
		if probe:
			var c3: CityIsoCamera = v.cam.copy()
			c3.yaw_deg = 135.0
			c3.pitch_deg = 28.0
			c3.ortho = c3.ortho * 0.5
			c3.target = c3.target + Vector3(-1800.0, 0.0, -700.0)
			v._city.set_iso(c3)
			await _frames(30)
			var roots: Array = [v._city, v._city.get_node("Ground"), v._city.get_node("Ground/Water"), v._city.get_node("Buildings")]
			for r: Node in roots:
				for ch in r.get_children():
					if ch is Node3D and (ch as Node3D).visible:
						(ch as Node3D).visible = false
						await _frames(4)
						var im: Image = get_viewport().get_texture().get_image()
						var cr: Image = im.get_region(Rect2i(500, 170, 400, 130))
						var sum: float = 0.0
						var px: int = 0
						for yy in range(0, 130, 4):
							for xx in range(0, 400, 4):
								var col: Color = cr.get_pixel(xx, yy)
								sum += 0.2126 * col.r + 0.7152 * col.g + 0.0722 * col.b
								px += 1
						print("cy8_capture: probe hide ", r.name, "/", ch.name, " luma ", snappedf(sum / float(px) * 255.0, 0.1))
						(ch as Node3D).visible = true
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
	if probe_earth:
		var ea: Node3D = v.rooms3d.get("_earth") as Node3D
		print("cy8_capture: earth ", ea, " vis ", ea.visible if ea != null else false)
		if ea != null:
			ea.visible = false
			await _shot("street_noearth", 3)
			ea.visible = true
	await _shot("zoom_f000", 1)
	v.wheel_zoom(false)
	var last: int = 0
	for f in [10, 25, 45, 70, 100, 140, 200]:
		await _frames(int(f) - last)
		last = int(f)
		await _shot("zoom_f%03d" % f, 0)
	if probe_earth:
		await _hide_probe(v)
	print("cy8_capture: after wheel mode ", v.motion.mode, " playing ", v.motion.playing(), " kind ", v.motion.kind)
	var lnd: Node = v._city.find_child("OuterLand", true, false)
	if lnd != null:
		print("cy8_capture: land aabb ", (lnd as MeshInstance3D).mesh.get_aabb())
	for zn in v.find_children("ZoomRoad", "", true, false):
		print("cy8_capture: ZoomRoad ", zn.get_path(), " mesh vis ", (zn.get("_mesh_node") as Node3D).visible, " fade ", (zn.get("_mat") as ShaderMaterial).get_shader_parameter("fade_in"), " ppb ", (zn.get("_mat") as ShaderMaterial).get_shader_parameter("asphalt"))
	var zr: Node = v._city.find_child("ZoomRoad", true, false)
	if zr != null:
		print("cy8_capture: zoom road visible ", (zr.get("_mesh_node") as Node3D).visible, " fade ", (zr.get("_mat") as ShaderMaterial).get_shader_parameter("fade_in"), " refl ", (zr.get("_mat") as ShaderMaterial).get_shader_parameter("refl_on"))
	else:
		print("cy8_capture: no ZoomRoad node")
	print("cy8_capture: city view ", v.in_city_view())
	get_tree().quit()


## CY8B: hide each visible mesh / node group under the street view in turn, report the lower-third luma and keep a frame per hit.
func _hide_probe(v: Node) -> void:
	var base: float = _lower_luma()
	var lot: Node = v.find_child("NetrunLot", true, false)
	if lot != null:
		for st in lot.find_children("Strata", "Node3D", true, false):
			(st as Node3D).visible = false
		await _frames(4)
		get_viewport().get_texture().get_image().save_png(out_dir.path_join("zoom_nostrata.png"))
		for st in lot.find_children("Strata", "Node3D", true, false):
			(st as Node3D).visible = true
		await _frames(4)
	print("cy8_capture: probe base luma ", snappedf(base, 0.1))
	var seen: int = 0
	for ch in v.find_children("*", "Node3D", true, false):
		var n3 := ch as Node3D
		if not n3.is_visible_in_tree() or String(n3.get_path()).contains("/Buildings/") or n3 is Light3D or n3 is Camera3D:
			continue
		if n3.get_child_count() == 0 and not (n3 is MeshInstance3D):
			continue
		n3.visible = false
		await _frames(3)
		var l: float = _lower_luma()
		n3.visible = true
		if absf(l - base) > 0.4:
			seen += 1
			print("cy8_capture: probe hide ", n3.get_path(), " luma ", snappedf(l, 0.1))
	print("cy8_capture: probe hits ", seen)


func _lower_luma() -> float:
	var im: Image = get_viewport().get_texture().get_image()
	var sum: float = 0.0
	var px: int = 0
	for yy in range(500, 700, 4):
		for xx in range(0, 1280, 8):
			var col: Color = im.get_pixel(xx, yy)
			sum += 0.2126 * col.r + 0.7152 * col.g + 0.0722 * col.b
			px += 1
	return sum / float(px) * 255.0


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
			print("cy8_capture: no move on ", c.screen)
			break
		var r: Dictionary = gs.move(m)
		if not bool(r["ok"]):
			print("cy8_capture: refused ", m, " ", r)
			break
	print("cy8_capture: shot ", done.keys())
	print("cy8_capture: done")
	await _frames(QUIT_FRAMES)
	get_tree().quit()
