extends Control
## N3D lab (spike tool; windowed via tools/run_windowed.py only). Spike 2 (A-214): the layered netrun view
## (NetrunLayerStack: sky, under, rooms, street, each its own SubViewport and look, inked, plus the UI overlay of pencil
## and stickers) rendered at 1920 x 1080 over the 1280 x 720 game canvas, with live sliders per layer (exposure,
## saturation, ambient, key, glow) and for grime and tilt, the two poses, and Save (writes the tuned copy back to
## content/netrun/netrun_3d_kit.tres). Capture mode (user args `--capture=<dir>`, `--prefix=n3d2`): no panel; renders the
## wide and close poses, measures the frame time (every layer's RenderingServer render time, CPU and GPU, summed, over
## `--frames=N`), saves <prefix>_wide.png, <prefix>_close.png, <prefix>_layers.png (each layer alone and the overlay
## alone, a strip) and <prefix>_timing.json, prints PencilLint's count, and quits.
##   python tools/run_windowed.py --log <log> -- res://tools/netrun3d/n3d_lab.tscn -- --capture=D:/rc_tmp/critic/netrun_3d/spike2

const SIZE := Vector2i(1920, 1080)
const SETTLE_FRAMES := 70
const STRIP_TILE := Vector2i(640, 360)
## Per-layer sliders: [key, min, max, step, default].
const LAYER_SLIDERS: Array = [["exposure", 0.3, 3.0, 0.01, 1.0], ["sat", 0.5, 2.0, 0.01, 1.0], ["ambient_energy", 0.0, 2.0, 0.01, 0.3],
	["key_energy", 0.0, 2.0, 0.01, 0.5], ["glow_intensity", 0.0, 3.0, 0.01, 0.7]]
## Global sliders: [property, min, max, step, rebuild?].
const SLIDERS: Array = [["grime_k", 0.0, 2.0, 0.01, true], ["room_light_k", 0.0, 3.0, 0.01, false], ["tilt_deg", 0.0, 12.0, 0.1, false]]

var def: NetrunKit3dDef
var out: SubViewport
var stack: NetrunLayerStack
var _capture_dir: String = ""
var _prefix: String = "n3d2"
var _frames: int = 90


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--capture="):
			_capture_dir = a.trim_prefix("--capture=")
		elif a.begins_with("--frames="):
			_frames = int(a.trim_prefix("--frames="))
		elif a.begins_with("--prefix="):
			_prefix = a.trim_prefix("--prefix=")
	var src: NetrunKit3dDef = load(NetrunKit3dDef.CONTENT_PATH) as NetrunKit3dDef
	def = src.duplicate(true) as NetrunKit3dDef  # the loaded content stays read-only
	def.layers = def.layers.duplicate(true)
	def.dims = def.dims.duplicate(true)
	def.slice = def.slice.duplicate(true)
	out = SubViewport.new()
	out.name = "Out"
	out.size = SIZE
	out.size_2d_override = Vector2i(NetrunLayerStack.CANVAS)
	out.size_2d_override_stretch = true
	out.transparent_bg = false
	out.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	stack = NetrunLayerStack.new()
	stack.name = "Stack"
	stack.render_size = SIZE
	out.add_child(stack)
	if _capture_dir != "":
		add_child(out)
		stack.build(def)
		_capture.call_deferred()
		return
	var box := HBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(box)
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(svc)
	svc.add_child(out)
	stack.build(def)
	_build_panel(box)


func _build_panel(box: HBoxContainer) -> void:
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(360, 0)
	box.add_child(sc)
	var panel := VBoxContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(panel)
	var row := HBoxContainer.new()
	panel.add_child(row)
	for p: String in ["wide", "close"]:
		var b := Button.new()
		b.text = p.to_upper()
		b.pressed.connect(func() -> void: stack.set_pose(p))
		row.add_child(b)
	var save := Button.new()
	save.text = "SAVE .tres"
	save.pressed.connect(_save)
	row.add_child(save)
	for s: Array in SLIDERS:
		var prop: String = s[0]
		var rebuild: bool = s[4]
		_slider(panel, prop, float(def.get(prop)), s, func(v: float) -> void:
			def.set(prop, v)
			if rebuild:
				stack.build(def)
			else:
				stack.apply_look()
				stack.set_pose(stack.pose))
	for layer: String in NetrunDiorama.LAYERS:
		var head := Label.new()
		head.text = "- " + layer.to_upper()
		panel.add_child(head)
		for ls: Array in LAYER_SLIDERS:
			var key: String = ls[0]
			var cur: float = float((def.layers.get(layer, {}) as Dictionary).get(key, ls[4]))
			_slider(panel, layer + "." + key, cur, ls, func(v: float) -> void:
				if not def.layers.has(layer):
					def.layers[layer] = {}
				(def.layers[layer] as Dictionary)[key] = v
				stack.apply_look())


func _slider(panel: VBoxContainer, title: String, cur: float, s: Array, on_change: Callable) -> void:
	var lab := Label.new()
	lab.text = "%s  %.3f" % [title, cur]
	panel.add_child(lab)
	var sl := HSlider.new()
	sl.min_value = float(s[1])
	sl.max_value = float(s[2])
	sl.step = float(s[3])
	sl.value = cur
	sl.value_changed.connect(func(v: float) -> void:
		lab.text = "%s  %.3f" % [title, v]
		on_change.call(v))
	panel.add_child(sl)


## Saves the tuned copy over the kit's content file (a lab action: the game never writes content).
func _save() -> void:
	var err: int = ResourceSaver.save(def, NetrunKit3dDef.CONTENT_PATH)
	print("N3D lab: saved %s (%s)" % [NetrunKit3dDef.CONTENT_PATH, error_string(err)])


func _rids() -> Array[RID]:
	var r: Array[RID] = [out.get_viewport_rid()]
	for layer: String in stack.vps:
		r.append((stack.vps[layer] as SubViewport).get_viewport_rid())
	return r


func _capture() -> void:
	DirAccess.make_dir_recursive_absolute(_capture_dir)
	var rids: Array[RID] = _rids()
	for rid in rids:
		RenderingServer.viewport_set_measure_render_time(rid, true)
	var timing: Dictionary = {}
	for p: String in ["wide", "close"]:
		stack.set_pose(p)
		for i in SETTLE_FRAMES:
			await RenderingServer.frame_post_draw
		var cpu: float = 0.0
		var gpu: float = 0.0
		var t0: int = Time.get_ticks_usec()
		for i in _frames:
			await RenderingServer.frame_post_draw
			for rid in rids:
				cpu += RenderingServer.viewport_get_measured_render_time_cpu(rid)
				gpu += RenderingServer.viewport_get_measured_render_time_gpu(rid)
		var wall_ms: float = float(Time.get_ticks_usec() - t0) / 1000.0 / float(_frames)
		var lint: int = stack.marks.lint().size()
		timing[p] = {"cpu_ms": cpu / float(_frames), "gpu_ms": gpu / float(_frames), "frame_ms": wall_ms, "pencil_lint": lint}
		out.get_texture().get_image().save_png("%s/%s_%s.png" % [_capture_dir, _prefix, p])
		print("N3D2 capture %s: cpu %.2f ms gpu %.2f ms frame %.2f ms, PencilLint %d" % [p, cpu / float(_frames),
			gpu / float(_frames), wall_ms, lint])
	# the strip: each layer alone (wide), then the overlay alone
	stack.set_pose("wide")
	for i in SETTLE_FRAMES:
		await RenderingServer.frame_post_draw
	var tiles: Array[Image] = []
	for layer: String in NetrunLayerStack.ORDER:
		tiles.append(stack.layer_texture(layer).get_image())
	for layer: String in NetrunLayerStack.ORDER:
		(stack.rects[layer] as CanvasItem).visible = false
	for i in 4:
		await RenderingServer.frame_post_draw
	tiles.append(out.get_texture().get_image())
	var strip := Image.create(STRIP_TILE.x * tiles.size(), STRIP_TILE.y, false, Image.FORMAT_RGBA8)
	strip.fill(Color(0.12, 0.12, 0.14))
	for i in tiles.size():
		var im: Image = tiles[i]
		im.convert(Image.FORMAT_RGBA8)
		im.resize(STRIP_TILE.x, STRIP_TILE.y, Image.INTERPOLATE_LANCZOS)
		strip.blend_rect(im, Rect2i(Vector2i.ZERO, STRIP_TILE), Vector2i(STRIP_TILE.x * i, 0))
	strip.save_png("%s/%s_layers.png" % [_capture_dir, _prefix])
	timing["size"] = [SIZE.x, SIZE.y]
	timing["adapter"] = RenderingServer.get_video_adapter_name()
	var f := FileAccess.open("%s/%s_timing.json" % [_capture_dir, _prefix], FileAccess.WRITE)
	f.store_string(JSON.stringify(timing, "  "))
	f.close()
	get_tree().quit(0)
