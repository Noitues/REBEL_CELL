extends Control
## A-208 city look fill (art): the city view of one seed at the plate census poses (`CityPlateCensus.pose_rect`: map, district, street),
## stack on (the shipped switches), one PNG per pose, and a frame-time probe at the map pose. Windowed only, through
##   python tools/run_windowed.py --log <file> -- res://tools/city_look/city_look_capture.tscn -- --seed=7 --out=<dir> [--look=0] [--perf=8]
## --look=0 runs with the A-208 look off (`CityLookApply.lab_off`: the shader's identity values), for the "defaults = before" diff.
## --poses=map,district,street (default); --size=WxH (default 1920x1080); --settle=<frames>.
## --shader=res://... (lab only): the building material runs that shader (a patched copy under review), with the same uniforms.
## --g1debug=N (lab only): the post grade's debug view N (3 = district warmth, 2 = pixel class).

const ZOOMS := {&"map": 1300.0, &"district": 440.0, &"street": 160.0}
const SETTLE_DEFAULT := 40

var _args: Dictionary = {}
var _poses: Array[StringName] = []
var _i := -1
var _frame := 0
var _perf: Dictionary = {}
var _lots: Dictionary = {}
var view: CityView3D


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and a.contains("="):
			var kv := a.trim_prefix("--").split("=", true, 1)
			_args[kv[0]] = kv[1]
	CityLookApply.lab_off = _args.get("look", "1") == "0"
	for p in String(_args.get("poses", "map,district,street")).split(","):
		_poses.append(StringName(p))
	var wh := String(_args.get("size", "1920x1080")).split("x")
	DisplayServer.window_set_size(Vector2i(int(wh[0]), int(wh[1])))
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sd := int(_args.get("seed", "7"))
	var plan := CityPlan.for_seed(sd)
	_lots = CityA2Builder.lots_for(plan, CityPlan.plan_config(), NeonCity.HQ_LOTS, NeonCity.FIST_TERRITORY, 1.0 / CityView3D.CONFIG.height_px_bu)
	view = CityView3D.new()
	view.city_seed = sd
	view.size = DisplayServer.window_get_size()
	add_child(view)
	var r := TextureRect.new()
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r.texture = view.get_texture()
	r.stretch_mode = TextureRect.STRETCH_SCALE
	add_child(r)
	view.model_ready.connect(_on_ready, CONNECT_ONE_SHOT)
	print("LOOKCAP start seed=%d look=%s" % [sd, "off" if CityLookApply.lab_off else "on"])


func _next() -> void:
	_i += 1
	_frame = 0
	if _i >= _poses.size():
		get_tree().quit()
		return
	var pose := _poses[_i]
	var rect := CityPlateCensus.pose_rect(view.model, pose, _lots)
	var at := Vector2(rect.get_center())
	var sz := Vector2(DisplayServer.window_get_size())
	view.set_iso(CityIsoCamera.make(view.cfg, view.lot_world(at), float(ZOOMS.get(pose, 440.0)), sz))
	view.set_network(null)
	print("LOOKCAP pose %s at %s" % [pose, str(at)])


func _process(_d: float) -> void:
	if _i < 0 or _i >= _poses.size():
		return
	_frame += 1
	var settle := int(_args.get("settle", str(SETTLE_DEFAULT)))
	if _frame == settle:
		var path := "%s/%s_s%s.png" % [String(_args["out"]), _poses[_i], String(_args.get("seed", "7"))]
		view.get_texture().get_image().save_png(path)
		print("LOOKCAP shot %s" % path)
		if not (_args.has("perf") and _poses[_i] == &"map"):
			_next()
		return
	if _frame > settle and _args.has("perf") and _poses[_i] == &"map":
		_probe()


func _probe() -> void:
	var now := Time.get_ticks_usec()
	if _perf.is_empty():
		RenderingServer.viewport_set_measure_render_time(view.get_viewport_rid(), true)
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		Engine.max_fps = 0
		_perf = {"t0": now, "last": now, "n": 0, "max": 0.0, "gpu": 0.0}
		return
	var dt := (now - int(_perf["last"])) / 1000.0
	_perf["last"] = now
	_perf["n"] = int(_perf["n"]) + 1
	_perf["max"] = maxf(float(_perf["max"]), dt)
	_perf["gpu"] = float(_perf["gpu"]) + RenderingServer.viewport_get_measured_render_time_gpu(view.get_viewport_rid())
	if now - int(_perf["t0"]) >= int(float(_args["perf"]) * 1000000.0):
		var n := float(_perf["n"])
		print("LOOKCAP PERF pose=map seed=%s look=%s tier=%d frames=%d frame_avg_ms=%.2f frame_max_ms=%.2f city_gpu_ms=%.2f" % [
			String(_args.get("seed", "7")), "off" if CityLookApply.lab_off else "on", int(view.quality["tier"]), int(n),
			(now - int(_perf["t0"])) / 1000.0 / n, float(_perf["max"]), float(_perf["gpu"]) / n])
		_perf = {}
		_next()


func _on_ready() -> void:
	if _args.has("shader"):
		var m: ShaderMaterial = view.get("_building_mat")
		m.shader = load(String(_args["shader"]))
		print("LOOKCAP building shader %s" % String(_args["shader"]))
	var pm: ShaderMaterial = view.post_material()
	if pm != null:
		print("LOOKCAP post g1_lk_cool_k=%s g1_level=%s" % [str(pm.get_shader_parameter(&"g1_lk_cool_k")), str(pm.get_shader_parameter(&"g1_level"))])
		if _args.has("g1debug"):
			pm.set_shader_parameter(&"g1_debug", int(_args["g1debug"]))
	_next()
