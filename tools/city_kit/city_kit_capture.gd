extends Control
## Art city kit 1: the city view of one seed at the plate census poses (map, district, street) with the kit layer on or off
## (`CityKitLayer.attach` after `model_ready`, as build's hook would), one PNG per pose, and a frame-time probe at the map pose.
## Windowed only, through python tools/run_windowed.py --log <file> -- res://tools/city_kit/city_kit_capture.tscn -- --seed=7 --out=<dir>
##   [--kit=0] [--perf=8] [--poses=map,district,street] [--size=WxH] [--settle=<frames>] [--off=blades,holo,...] (pieces switched off).
## The A-208 look (CityLookApply) is left as shipped.

## "roofs": the closest district framing that still draws the roof props (ortho at most CityConfig.roof_props_below, 420).
const ZOOMS := {&"map": 1300.0, &"district": 440.0, &"street": 160.0, &"kf": 220.0, &"roofs": 400.0}
const SETTLE_DEFAULT := 40

var _args: Dictionary = {}
var _poses: Array[StringName] = []
var _i := -1
var _frame := 0
var _perf: Dictionary = {}
var _lots: Dictionary = {}
var view: CityView3D
## The "kf" pose (the A-208 keyframe's raid framing, ortho 220): the centre of the 6 x 6 lot window holding the most storefront and
## blade quads of the kit plan (deterministic: ties to the lowest lot), so the kit is framed where it is densest.
var _kf_at := Vector2.ZERO
## --ab=1: every pose is shot twice in one run: first without the kit layer ("<pose>_s<seed>.png"), then with it attached
## ("<pose>_s<seed>_b.png"), so a toggle compares on one camera and one settled frame.
var _ab_kc: CityKitConfigData = null
var _ab_shown: Array[Dictionary] = []
var _ab_b := false
## --ab_off=piece,...: the game's own kit hook (CityView3D._build_neon) is shot twice per pose: first with those pieces off through
## CityKitConfigData.tool_override ("<pose>_s<seed>.png"), then with the shipped config, the neon rebuilt ("_b"). With --perf the
## map pose is measured in both states.
var _ab_off_kc: CityKitConfigData = null
var _probing := false


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and a.contains("="):
			var kv := a.trim_prefix("--").split("=", true, 1)
			_args[kv[0]] = kv[1]
	for p in String(_args.get("poses", "map,district,street")).split(","):
		_poses.append(StringName(p))
	var wh := String(_args.get("size", "1920x1080")).split("x")
	DisplayServer.window_set_size(Vector2i(int(wh[0]), int(wh[1])))
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if _args.has("roof_shapes"):
		CityRoofProps.force_shapes(_args["roof_shapes"] != "0")
	if _args.has("ab_off"):
		_ab_off_kc = CityKitConfigData.shipped().duplicate() as CityKitConfigData
		for p in String(_args["ab_off"]).split("+", false):
			_ab_off_kc.set("%s_on" % p, false)
		CityKitConfigData.tool_override = _ab_off_kc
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
	view.model_ready.connect(_on_model, CONNECT_ONE_SHOT)
	print("KITCAP start seed=%d kit=%s" % [sd, _args.get("kit", "1")])


func _next() -> void:
	_i += 1
	_frame = 0
	if _i >= _poses.size():
		get_tree().quit()
		return
	var pose := _poses[_i]
	var at := _kf_at if pose == &"kf" else Vector2(CityPlateCensus.pose_rect(view.model, &"district" if pose == &"roofs" else pose, _lots).get_center())
	var sz := Vector2(DisplayServer.window_get_size())
	view.set_iso(CityIsoCamera.make(view.cfg, view.lot_world(at), float(ZOOMS.get(pose, 440.0)), sz))
	view.set_network(null)
	# --hide=layer,...: view layers hidden at every pose (finding what draws a shape); "neon:<name>" hides one props child.
	for ln in String(_args.get("hide", "")).split(",", false):
		if ln.begins_with("neon:"):
			for ch in view.layer(&"props").find_children(ln.trim_prefix("neon:"), "", true, false):
				(ch as Node3D).visible = false
		else:
			view.layer(StringName(ln)).visible = false
	if _args.has("hide_props"):
		var hp := PackedStringArray()
		for nm in CityRoofProps.names():
			if _args["hide_props"] == "all" or String(nm) in String(_args["hide_props"]).split("+"):
				hp.append(String(nm))
		view.set_hidden_props(hp)
	if _args.has("dump") and _i == 0:
		for ln: StringName in CityView3D.LAYERS:
			var names := PackedStringArray()
			for ch in view.layer(ln).get_children():
				if names.size() < 40:
					names.append(String(ch.name))
			print("KITCAP layer %s: %s" % [ln, ", ".join(names)])
	print("KITCAP pose %s at %s" % [pose, str(at)])


func _process(_d: float) -> void:
	if _i < 0 or _i >= _poses.size():
		return
	_frame += 1
	var settle := int(_args.get("settle", str(SETTLE_DEFAULT)))
	if _frame == settle:
		var path := "%s/%s_s%s%s.png" % [String(_args["out"]), _poses[_i], String(_args.get("seed", "7")), "_b" if _ab_b else ""]
		view.get_texture().get_image().save_png(path)
		print("KITCAP shot %s" % path)
		if _ab_kc != null and not _ab_b:
			var r := CityKitLayer.attach(view, view.model, _ab_shown, _ab_kc)
			print("KITCAP ab attached=%s" % str(r != null))
			_ab_b = true
			_frame = 0
			return
		if _args.has("perf") and _poses[_i] == &"map":
			_probing = true
			return
		_after_shot()
		return
	if _probing:
		_probe()


## After a pose's shot (and its perf probe): the --ab / --ab_off second state, or the next pose.
func _after_shot() -> void:
	if _ab_off_kc != null and not _ab_b:
		CityKitConfigData.tool_override = null
		view._build_neon(view.model)
		print("KITCAP ab_off: shipped kit")
		_ab_b = true
		_frame = 0
		return
	if _ab_off_kc != null and _ab_b:
		CityKitConfigData.tool_override = _ab_off_kc
		view._build_neon(view.model)
		_ab_b = false
		_next()
		return
	if _ab_b:
		var old := view.layer(&"props").get_node_or_null(CityKitLayer.NODE_NAME)
		if old != null:
			old.free()
		_ab_b = false
	_next()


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
		print("KITCAP PERF pose=map seed=%s kit=%s state=%s tier=%d frames=%d frame_avg_ms=%.2f frame_max_ms=%.2f city_gpu_ms=%.2f" % [
			String(_args.get("seed", "7")), _args.get("kit", "1"), "b" if _ab_b else "a", int(view.quality["tier"]), int(n),
			(now - int(_perf["t0"])) / 1000.0 / n, float(_perf["max"]), float(_perf["gpu"]) / n])
		_perf = {}
		_probing = false
		_after_shot()


## Attaches the kit layer (unless --kit=0), with the pieces named in --off switched off, then starts the poses. The plan is made with
## the kit on or off, so the "kf" pose frames the same spot in both.
func _on_model() -> void:
	var kc := (CityKitConfigData.shipped().duplicate() as CityKitConfigData)
	for p in String(_args.get("on", "")).split(",", false):
		kc.set("%s_on" % p, true)
	for kv in String(_args.get("set", "")).split(",", false):
		var pair := kv.split(":")
		kc.set(pair[0], float(pair[1]))
	if _args.has("beacon_col"):
		var bc := String(_args["beacon_col"]).split_floats(",")
		var arr: Array[Color] = [Color(bc[0], bc[1], bc[2])]
		kc.beacon_cols = arr
	for p in String(_args.get("off", "")).split(",", false):
		kc.set("%s_on" % p, false)
	var shown := CityKitLayer.shown_prisms(view, view.model)
	var t0 := Time.get_ticks_usec()
	var quads := CityKit208.plan(view.cfg, kc, shown, view.model.fields, view.model.streets, func(l: Vector2) -> float: return view.model.ground_at(l), view.model.city_seed, view.lamp_lots)
	var plan_ms := (Time.get_ticks_usec() - t0) / 1000.0
	# The kf framing always comes from the kit1 sign pieces all on (the kit1 panels' framing; --on / --off never move it).
	var fk := CityKitConfigData.shipped().duplicate() as CityKitConfigData
	for p: StringName in CityKit208.PIECES:
		fk.set("%s_on" % p, p != &"street_light")
	var full := CityKit208.plan(view.cfg, fk, shown, view.model.fields, view.model.streets, func(l: Vector2) -> float: return view.model.ground_at(l), view.model.city_seed)
	_kf_at = _densest(full, shown)
	print("KITCAP kf at %s" % str(_kf_at))
	if _args.has("ab"):
		_ab_kc = kc
		_ab_shown = shown
	elif _args.get("kit", "1") != "0":
		var t1 := Time.get_ticks_usec()
		var root := CityKitLayer.attach(view, view.model, shown, kc)
		print("KITCAP kit attached=%s plan_ms=%.1f attach_ms=%.1f quads=%d census=%s" % [str(root != null), plan_ms, (Time.get_ticks_usec() - t1) / 1000.0, quads.size(), str(CityKit208.census(quads))])
	_next()


## The "kf" pose centre from `quads` (see `_kf_at`).
func _densest(quads: Array[Dictionary], shown: Array[Dictionary]) -> Vector2:
	var count := {}
	for q: Dictionary in quads:
		if not (String(q["cat"]) in ["kit_store", "kit_blade", "kit_billboard"]) or int(q["own"]) < 0:
			continue
		var p: Vector2i = (shown[int(q["own"])]["cell"] as Rect2i).position
		var c := Vector2i(floori(p.x / 6.0), floori(p.y / 6.0))
		count[c] = int(count.get(c, 0)) + 1
	var best := Vector2i.ZERO
	var bn := -1
	var keys: Array = count.keys()
	IdSort.sort_ids(keys)
	for k: Vector2i in keys:
		if int(count[k]) > bn:
			bn = int(count[k])
			best = k
	return Vector2(best * 6) + Vector2(3.0, 3.0)
