extends Control
## ART-5 5a: the city lab (windowed only, through tools/run_windowed.py). ONE launch walks a
## list of states (corporation x zoom) on the real CityView3D and writes a frame per state,
## or measures frame times. User args:
##   --shots=<dir>            a PNG per state (after --settle frames each), then quits
##   --states=a,b,...         states (default: every corp at grid, raid, netrun + city):
##                            <corp>:<grid|raid|netrun|close|city>
##   --perf=<seconds>         frame-time probe per state (PERF lines), then quits
##   --quality=0..2           Settings.city_quality for this run (-1 = default)
##   --size=WxH               window size; --settle=<frames>; --freeze=1 (stills)
##   --network=1              a sample network round each state's corp HQ (the decal)
##   --site=dx,dy             LOOK Solace S2: the Solace Site landmark (the hospital) on the lot dx lots right, dy down of the HQ centre;
##                            the state `solace:site` frames it (ortho 90)
##   --stack=0                PG4p2: the procgen stack (field heights, street graph, parcels) off for this run, to compare frame times
##   --seed=<n>               PG6: the city seed (CityPlan.b_campaign_seed) for this run
##   --at=x,y                 PG6b: centre the frame on that lot (absolute), before --shift
##   --day=1               the day look (set_night_share 0); --shift=right,down moves the frame (lots along the screen axes); --zoom=<ortho BU>
## Prints CITYLAB lines; grep the log for ERROR.
## Lab capture server (tools/dev/lab_server.py): under the server (meta lab_server) the args come from
## meta lab_args, no state list runs, and the server drives it through lab_is_ready / lab_set_camera
## (camera {pose: "<corp>:<zoom>", zoom: <ortho BU>, at: [lot x, lot y]}) / lab_capture.

const CONFIG := preload("res://content/config/city_config.tres")
const CORPS: Array[StringName] = [&"solace", &"meridian", &"halcyon", &"orbital", &"rebel_cell"]
## "gridpage": the Grid page's fitted frame (ortho ~220) holding the GRID band, as the game does.
const ZOOMS := {"grid": 440.0, "gridpage": 220.0, "raid": 300.0, "netrun": 160.0, "close": 70.0, "city": 1300.0, "site": 90.0, "hq": 110.0}
const SETTLE_DEFAULT := 40

var cfg: CityConfig = CONFIG
var view: CityView3D
var _rect: TextureRect
var _args: Dictionary = {}
var _states: Array[String] = []
var _state: int = -1
var _frame: int = 0
var _perf: Dictionary = {}
var _t0: int = 0
var _served := false
var _model_ok := false


func _ready() -> void:
	_served = has_meta("lab_server")
	var user_args: PackedStringArray = get_meta("lab_args", PackedStringArray()) if _served else OS.get_cmdline_user_args()
	for a in user_args:
		if a.begins_with("--") and a.contains("="):
			var kv := a.trim_prefix("--").split("=", true, 1)
			_args[kv[0]] = kv[1]
	if _args.get("stack", "1") == "0":
		var gen := CityPlan.plan_config()  # this run's copy of the shipped switches (a lab, not the game)
		gen.pg_heights_from_field = false
		gen.pg_streets_graph = false
		gen.pg_parcels = false
	if _args.has("seed"):
		CityPlan.b_campaign_seed = int(_args["seed"])  # PG6: the city seed of this run (a lab, not the game)
	if _args.has("quality"):
		Settings.city_quality = int(_args["quality"])
	if _args.has("size"):
		var wh := String(_args["size"]).split("x")
		DisplayServer.window_set_size(Vector2i(int(wh[0]), int(wh[1])))
	if _args.has("states"):
		for s in String(_args["states"]).split(","):
			_states.append(s)
	elif not _served:
		for c in CORPS:
			for z in ["grid", "raid", "netrun"]:
				_states.append("%s:%s" % [c, z])
		_states.append("halcyon:city")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	view = CityView3D.new()
	view.size = DisplayServer.window_get_size()
	add_child(view)
	_rect = TextureRect.new()
	_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rect.texture = view.get_texture()
	_rect.stretch_mode = TextureRect.STRETCH_SCALE
	add_child(_rect)
	_t0 = Time.get_ticks_msec()
	view.model_ready.connect(_on_ready, CONNECT_ONE_SHOT)
	print("CITYLAB start states=%d quality=%s" % [_states.size(), str(view.quality)])


func _on_ready() -> void:
	print("CITYLAB model ready in %d ms: prisms=%d buildings=%d chunks=%d" % [Time.get_ticks_msec() - _t0,
		view.model.prisms.size(), view.model.buildings, view.chunks_built()])
	var bl := view.layer(&"buildings")
	if bl.get_child_count() > 0 and bl.get_child(0).get_child_count() > 0:
		var mi := bl.get_child(0).get_child(0) as MultiMeshInstance3D
		if mi != null:
			print("CITYLAB chunk0 fam0 instances=%d buffer=%d surfaces=%d aabb=%s visible=%s" % [mi.multimesh.instance_count,
				mi.multimesh.buffer.size(), mi.multimesh.mesh.get_surface_count(), str(mi.get_aabb()), str(mi.is_visible_in_tree())])
	if _args.get("day", "0") == "1":
		view.set_night_share(0.0, CityViewMotion.day_look(CityMotionConfigData.shipped()))
	if _args.has("site"):
		var so := String(_args["site"]).split(",")
		view.set_site_landmark(&"solace", _solace_site_lot(Vector2(float(so[0]), float(so[1]))))
	_model_ok = true
	if not _served:
		_next_state()


## Lab server: true once the city model is built.
func lab_is_ready() -> bool:
	return _model_ok


## Lab server: frames `cam` = {pose: "<corp>:<zoom>" (default solace:grid), zoom: ortho BU, at: [lot x, lot y]}.
## Returns an error string, or "" when applied.
func lab_set_camera(cam: Dictionary) -> String:
	var pose := String(cam.get("pose", "solace:grid"))
	var parts := pose.split(":")
	if not CORPS.has(StringName(parts[0])):
		return "unknown corp '%s' (one of %s)" % [parts[0], str(CORPS)]
	if parts.size() > 1 and not ZOOMS.has(parts[1]):
		return "unknown zoom '%s' (one of %s)" % [parts[1], str(ZOOMS.keys())]
	_apply_state(pose, cam)
	return ""


## Lab server: the city frame, as --shots writes it.
func lab_capture() -> Image:
	return view.get_texture().get_image()


## The lot point of the lab's Solace Site: the HQ centre moved `off` lots along the screen axes (RIGHT, DOWN).
func _solace_site_lot(off: Vector2) -> Vector2:
	var c := NeonCity.hq_of(&"solace") + Vector2(NeonCity.HQ_LOTS * 0.5, NeonCity.HQ_LOTS * 0.5)
	return (c + CityLayout.RIGHT * off.x + CityLayout.DOWN * off.y).floor() + Vector2(0.5, 0.5)


func _next_state() -> void:
	_state += 1
	_frame = 0
	_perf = {}
	if _state >= _states.size():
		get_tree().quit()
		return
	_apply_state(_states[_state], {})


## Frames state "<corp>:<zoom>" (cam overrides zoom and the lot point `at`, for the lab server).
func _apply_state(state: String, cam: Dictionary) -> void:
	var parts := state.split(":")
	var corp := StringName(parts[0])
	var zoom := String(parts[1]) if parts.size() > 1 else "grid"
	var at := NeonCity.hq_of(corp) + Vector2(NeonCity.HQ_LOTS * 0.5, NeonCity.HQ_LOTS * 0.5) - CityLayout.RIGHT * 11.0
	if zoom == "hq":  # S9b: the corp HQ landmark centred (windows + crown hologram close up)
		at = NeonCity.hq_of(corp) + Vector2(NeonCity.HQ_LOTS * 0.5, NeonCity.HQ_LOTS * 0.5)
	if zoom == "city":
		at = Vector2(cfg.city_rect.get_center())
	if zoom == "site" and _args.has("site"):
		var so2 := String(_args["site"]).split(",")
		at = _solace_site_lot(Vector2(float(so2[0]), float(so2[1])))
	if _args.has("at"):
		var at2 := String(_args["at"]).split(",")
		at = Vector2(float(at2[0]), float(at2[1]))
	if _args.has("shift"):
		var sh := String(_args["shift"]).split(",")
		at += CityLayout.RIGHT * float(sh[0]) + CityLayout.DOWN * float(sh[1])
	if cam.has("at"):
		at = Vector2(float(cam["at"][0]), float(cam["at"][1]))
	var size := Vector2(DisplayServer.window_get_size())
	if Vector2i(size) != view.size:
		view.set_view_size(Vector2i(size))
	view.band_lock = CityLod.Band.GRID if zoom == "gridpage" else -1
	view.set_iso(CityIsoCamera.make(cfg, view.lot_world(at), float(cam.get("zoom", _args.get("zoom", ZOOMS.get(zoom, 440.0)))), size))
	if _args.get("network", "1") == "1":
		view.set_network(_sample_network(corp))
	else:
		view.set_network(null)
	print("CITYLAB state %s band=%d lod=%d" % [state, view.band, view.building_lod])


## A sample network round `corp`'s Grid origin: the Sites' points laid out like CityLayout
## (a ring of nodes, links along the lot grid in L shapes).
func _sample_network(corp: StringName) -> CityNetworkData:
	var origin := NeonCity.hq_of(corp) + Vector2(NeonCity.HQ_LOTS * 0.5, NeonCity.HQ_LOTS * 0.5) - CityLayout.RIGHT * 11.0 + CityLayout.DOWN * 2.5
	var nodes: Array[Dictionary] = []
	var lots := {}
	var cols: Array[Color] = [Palette.corp_color(corp), Palette.NET_CYAN, Palette.CELL_TURF, Palette.CELL_TURF, Palette.corp_color(corp),
		Palette.corp_color(corp), Palette.RESIST_GOLD, Palette.corp_color(corp)]
	for k in 8:
		var uv := Vector2(cos(TAU * k / 8.0), sin(TAU * k / 8.0))
		var p := origin + CityLayout.RIGHT * uv.x * 7.5 + CityLayout.DOWN * uv.y * 5.0
		var id := StringName("s%d" % k)
		lots[id] = Vector2i(roundi(p.x), roundi(p.y))
		nodes.append({"id": id, "color": cols[k], "tier": 1 + k % 3, "mark": CityMapOverlay.MARK_SPRAY if k in [2, 3] else "",
			"kind": CityMapOverlay.KIND_HOME if k == 2 else CityMapOverlay.KIND_TIER, "big": k == 2})
	var edges: Array[Dictionary] = []
	var routes: Array[PackedVector2Array] = []
	for k in 8:
		var a: Vector2i = lots[StringName("s%d" % k)]
		var b: Vector2i = lots[StringName("s%d" % ((k + 1) % 8))]
		var ours := k in [1, 2]
		edges.append({"a": StringName("s%d" % k), "b": StringName("s%d" % ((k + 1) % 8)), "color": Palette.CELL_TURF if ours else Palette.NET_CYAN,
			"width": 3.5 if ours else 2.0, "flow": ours, "dashed": k == 5})
		routes.append(PackedVector2Array([Vector2(a) + Vector2(0.5, 0.5), Vector2(b.x, a.y) + Vector2(0.5, 0.5), Vector2(b) + Vector2(0.5, 0.5)]))
	return CityNetworkData.from_graph(cfg, nodes, edges, func(id: StringName) -> Vector2i: return lots[id],
		func(k: int) -> PackedVector2Array: return routes[k])


func _process(_delta: float) -> void:
	if _served or _state < 0 or _state >= _states.size():
		return
	_frame += 1
	var settle := int(_args.get("settle", str(SETTLE_DEFAULT)))
	if _args.has("perf"):
		_probe(settle)
		return
	if _frame == settle:
		if _args.has("shots"):
			var img := view.get_texture().get_image()
			var path := "%s/%02d_%s.png" % [String(_args["shots"]), _state, _states[_state].replace(":", "_")]
			img.save_png(path)
			print("CITYLAB shot %s %dx%d" % [path, img.get_width(), img.get_height()])
		_next_state()


func _probe(settle: int) -> void:
	var rid := get_viewport().get_viewport_rid()
	var vrid := view.get_viewport_rid()
	if _frame == 2:
		RenderingServer.viewport_set_measure_render_time(rid, true)
		RenderingServer.viewport_set_measure_render_time(vrid, true)
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		Engine.max_fps = 0
	if _frame <= settle:
		_perf = {"t0": Time.get_ticks_usec(), "n": 0, "gpu": 0.0, "cpu": 0.0, "max": 0.0, "last": Time.get_ticks_usec(),
			"draws": 0.0, "prims": 0.0}
		return
	var now := Time.get_ticks_usec()
	var dt := (now - int(_perf["last"])) / 1000.0
	_perf["last"] = now
	_perf["n"] = int(_perf["n"]) + 1
	_perf["max"] = maxf(float(_perf["max"]), dt)
	_perf["gpu"] = float(_perf["gpu"]) + RenderingServer.viewport_get_measured_render_time_gpu(vrid)
	_perf["cpu"] = float(_perf["cpu"]) + RenderingServer.viewport_get_measured_render_time_cpu(vrid)
	_perf["draws"] = float(_perf["draws"]) + Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	_perf["prims"] = float(_perf["prims"]) + Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
	if now - int(_perf["t0"]) >= int(float(_args["perf"]) * 1000000.0):
		var n := float(_perf["n"])
		print("PERF state=%s tier=%d size=%s frames=%d frame_avg_ms=%.2f frame_max_ms=%.2f city_gpu_ms=%.2f city_cpu_ms=%.2f draws=%.0f prims=%.0f tex_mb=%.1f vmem_mb=%.1f" % [
			_states[_state], int(view.quality["tier"]), str(view.size), int(n), (now - int(_perf["t0"])) / 1000.0 / n,
			float(_perf["max"]), float(_perf["gpu"]) / n, float(_perf["cpu"]) / n, float(_perf["draws"]) / n,
			float(_perf["prims"]) / n, Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0,
			Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0])
		_next_state()
