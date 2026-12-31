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
## PZ2D: `--dim=0` (with --pz2=1) turns the towers' dim off; the shots carry a "_nodim" suffix.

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
## PZ2C: `--diag=1` also shoots the focus framing with the city's post, fog and adjustment switched off one at a time (the
## grade's sources), and prints the environment.
var diag: bool = false
## PZ2D: `--dim=0` shoots with the towers' dim off (zr_pz2_dim zero, this run only): the before / after pair.
var dim_off: bool = false
## PZ2L2: `--steps=1` also shoots the focus framing at every step (focus_s<cur>.png); `--set=<key>=<var>` overrides a
## CityConfig value for this run only (look tuning).
var steps: bool = false
var sets: Dictionary = {}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
		elif a.begins_with("--seed="):
			campaign_seed = int(a.substr(7))
		elif a.begins_with("--pz2="):
			pz2 = a.substr(6) == "1"
		elif a.begins_with("--diag="):
			diag = a.substr(7) == "1"
		elif a.begins_with("--dim="):
			dim_off = a.substr(6) == "0"
		elif a.begins_with("--steps="):
			steps = a.substr(8) == "1"
		elif a.begins_with("--set="):
			var kv: PackedStringArray = a.substr(6).split("=", true, 1)
			sets[kv[0]] = str_to_var(kv[1])
	CityNetrunLot.trace = true
	if pz2:
		var c: CityConfig = CityView3D.CONFIG
		c.zr_pz2_on = true  # this run only (the tool's process); the shipped flag stays off
		if dim_off:
			c.zr_pz2_dim = Vector2.ZERO
		for k: String in sets:
			c.set(k, sets[k])  # this run only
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
	var p: String = out_dir.path_join("s%d_%s%s.png" % [campaign_seed, name, "_nodim" if dim_off else ""])
	get_viewport().get_texture().get_image().save_png(p)
	print("PZ2BCAP shot ", p)
	_band(name)


## PZ2L2: prints the rooms band of the shot: the share of the view's height from the top of the highest on-screen room
## rect to the foot of the lowest, and the mean room height (px).
func _band(name: String) -> void:
	var v: Control = game.view
	if not (v is StreetView):
		return
	var sv := v as StreetView
	var vh: float = sv.get_global_rect().size.y
	var top: float = INF
	var bot: float = -INF
	var hs: float = 0.0
	var n: int = 0
	for id: Variant in sv._rects:
		var r: Rect2 = sv._rects[id]
		if r.end.y < 0.0 or r.position.y > vh or r.end.x < 0.0 or r.position.x > sv.get_global_rect().size.x:
			continue
		top = minf(top, r.position.y)
		bot = maxf(bot, r.end.y)
		hs += r.size.y
		n += 1
	if n > 0:
		print("PZ2BAND s%d %s share %.3f top %.3f foot %.3f room_h %.0f n %d" % [campaign_seed, name, (bot - top) / vh, top / vh, bot / vh, hs / n, n])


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
		_room_box(sv)
		print("PZ2BCAP done")
		get_tree().quit()
		return
	if not sv.lot_active():
		print("PZ2BCAP the lot is not built (run %s, columns %s, stretch %s, city %s, model %s)" % [str(sv.run.get("run_id", "")), str(sv.run.has("columns")), str(gs.city.final_stretch if gs.city != null else null), str(sv._city != null), str(sv._city.model != null if sv._city != null else false)] + " flag %s" % str((CityView3D.CONFIG as CityConfig).get("zr_pz2_on")))
		get_tree().quit()
		return
	var lot: CityNetrunLot = sv.lot
	var rooms: Array = lot.rooms()
	var vs := Vector2(sv._city.size)
	var n: int = lot.spans.size()
	print("PZ2BCAP columns %s parts %d hidden %d rects %d" % [str(sv.run["columns"]), lot.parts, (lot.get("_hidden") as Array).size(), sv._rects.size()])
	_map_dump(sv, String(pick["site"]))
	lot.set_window(Vector2i(0, n - 1), "over")
	_frame_on(sv, CityNetrunLot.overview_cam(lot.cfg, lot.frame, rooms, lot.spans, vs))
	await _shot("over")
	lot.set_window(CityNetrunLot.focus_cols(lot.cfg, n, -1), "focus", CityNetrunLot.focus_x_range(lot.cfg, lot.frame, rooms, lot.spans, -1, vs))
	_frame_on(sv, CityNetrunLot.focus_cam(lot.cfg, lot.frame, rooms, lot.spans, -1, vs))
	await _shot("focus12")
	_room_box(sv)
	if diag:
		await _diag(sv)
	lot.set_window(CityNetrunLot.focus_cols(lot.cfg, n, 2), "focus", CityNetrunLot.focus_x_range(lot.cfg, lot.frame, rooms, lot.spans, 2, vs))
	_frame_on(sv, CityNetrunLot.focus_cam(lot.cfg, lot.frame, rooms, lot.spans, 2, vs))
	await _shot("focus34")
	if steps:
		for cur in range(0, n):
			lot.set_window(CityNetrunLot.focus_cols(lot.cfg, n, cur), "focus", CityNetrunLot.focus_x_range(lot.cfg, lot.frame, rooms, lot.spans, cur, vs))
			_frame_on(sv, CityNetrunLot.focus_cam(lot.cfg, lot.frame, rooms, lot.spans, cur, vs))
			var fc: Vector2i = CityNetrunLot.focus_cols(lot.cfg, n, cur)
			var h: Vector2 = CityNetrunLot.hull(lot.spans, fc.x, fc.y)
			print("PZ2BSTEP s%d cur %d cols %s hull_m %.1f" % [campaign_seed, cur, str(fc), h.y - h.x])
			await _shot("focus_s%d" % cur)
	print("PZ2BCAP done")
	for ln: String in lot.build_log:
		print("PZ2T ", ln)
	await _frames(5)
	get_tree().quit()


## PZ2E: prints the stretch for the sheet's top-down map (one PZ2EMAP JSON line): the run's lots (street cell, frontage
## floors, open), the end lot, and every room's layer, lot, sub-column, x along (lots), storey / under.
func _map_dump(sv: StreetView, site: String) -> void:
	var s: StreetState = game.gs.c.street
	var bm: BCityMap = game.gs.city
	if s == null or bm == null:
		return
	var lots: Array = []
	for fe: Dictionary in sv.run.get("frontage", []):
		lots.append({"floors": int(fe.get("floors", 0)), "open": String(fe.get("open_kind", "")), "drawn": bool(fe.get("drawn", false))})
	var rooms: Array = []
	for layer: Array in s.layers:
		for nd in layer:
			var rec: Dictionary = bm.room_lot(site, s, (nd as StreetNodeState).id)
			rooms.append({"id": nd.id, "row": nd.row, "layer": int(rec.get("layer", -1)), "lot": int(rec.get("column", -1)), "sub": int(rec.get("sub", 0)),
				"x": float(rec.get("x_along_bu", 0.0)) / maxf(bm.lot_bu, 0.001), "storey": int(rec.get("storey", 0)),
				"under": bool(rec.get("underground", false)), "end": rec.has("end"), "links": nd.links})
	var raw: Dictionary = bm.run_of(site, s.layers.size(), BCityMap.web_of(s))
	print("PZ2EMAP " + JSON.stringify({"seed": campaign_seed, "lot_m": bm.lot_bu * bm.m_per_bu, "lots": lots, "columns": sv.run.get("columns", []),
		"end_i": int(BStreetRun.final_columns(raw, 1)["end_i"]), "layers": s.layers.size(), "rooms": rooms}))


## PZ2C: prints the window box (px) of the street's first room that has a rect (layer 0 first; the sheet crops it from the
## plate and from the focus framing: the same node).
func _room_box(sv: StreetView) -> void:
	var s: StreetState = game.gs.c.street
	var ids: Array = []
	if s != null:
		for layer: Array in s.layers:
			for nd in layer:
				ids.append((nd as StreetNodeState).id)
	else:
		ids = sv._rects.keys()
		IdSort.sort_ids(ids)
	var off: Vector2 = sv.get_global_rect().position
	var k: float = sv.get_global_rect().size.x / 1920.0
	for id: Variant in ids:
		if sv._rects.has(id):
			var r: Rect2 = sv._rects[id]
			print("PZ2BCAP roombox s%d id %d %d %d %d %d" % [campaign_seed, int(id), int(off.x + r.position.x), int(off.y + r.position.y), int(r.size.x), int(r.size.y)])
			return
	print("PZ2BCAP roombox none (rects %d)" % sv._rects.size())


func _diag(sv: StreetView) -> void:
	var env: Environment = sv._city.environment()
	var keys: Array = ["tonemap_mode", "tonemap_exposure", "fog_enabled", "fog_density", "fog_light_color", "volumetric_fog_enabled",
		"volumetric_fog_density", "volumetric_fog_albedo", "ambient_light_source", "ambient_light_color", "ambient_light_energy",
		"adjustment_enabled", "adjustment_saturation", "background_color", "glow_enabled", "glow_intensity"]
	var line: String = ""
	for k: String in keys:
		line += "%s=%s " % [k, str(env.get(k))]
	print("PZ2BCAP env ", line)
	print("PZ2BCAP look_blend %s" % str(sv._city.look_blend))
	var cam3: Camera3D = sv._city.camera
	var off: Vector2 = sv._city.get_parent().get_global_rect().position if sv._city.get_parent() is Control else Vector2.ZERO
	print("PZ2BCAP city offset %s" % str(off))
	var groups: Dictionary = {"lanes": [], "chunkmesh": [], "neon": [], "kitfacade_wide": []}
	var st: Array[Node] = [sv._city]
	while not st.is_empty():
		var nn: Node = st.pop_back()
		st.append_array(nn.get_children())
		if not (nn is GeometryInstance3D):
			continue
		var pth: String = str(nn.get_path())
		if nn.name == &"Lanes":
			groups["lanes"].append(nn)
		elif nn.name.begins_with("Neon"):
			groups["neon"].append(nn)
		elif pth.contains("/Buildings/") and nn.name.begins_with("@MeshInstance3D"):
			groups["chunkmesh"].append(nn)
		elif pth.contains("Facade_-1") and (nn as GeometryInstance3D).get_aabb().size.length() > 60.0:
			groups["kitfacade_wide"].append(nn)
	for g: String in groups:
		var ns: Array = groups[g]
		for nd: Node3D in ns:
			nd.visible = false
		await _shot("d_hide_" + g)
		for nd: Node3D in ns:
			nd.visible = true
		print("PZ2BCAP group %s %d" % [g, ns.size()])
	print("PZ2BCAP camera near %.1f far %.1f eye %.1f post %s" % [cam3.near, cam3.far, sv._city.iso.eye_distance(), str((cam3.get_node_or_null("Post") as Node3D).visible if cam3.get_node_or_null("Post") != null else null)])
	for ci: CanvasItem in [sv._life_tex, sv.fronts_fx, sv.cine]:
		if ci == null or not ci.visible:
			continue
		ci.visible = false
		await _shot("d_no_" + String(ci.name))
		ci.visible = true
	sv.lot.visible = false
	await _shot("d_nolot")
	sv.lot.visible = true
	for ln: StringName in [&"network"]:
		var l: Node3D = sv._city.layer(ln)
		if l == null:
			continue
		var v0: bool = l.visible
		l.visible = false
		await _shot("d_no" + String(ln))
		l.visible = v0
