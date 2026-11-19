extends Control
## N3D lab (spike tool; windowed via tools/run_windowed.py only): the lit 3D netrun diorama (NetrunDiorama) in a 1920 x 1080
## SubViewport with live sliders for light, fog, glow, grime and the camera tilt, the two poses, and Save (writes the tuned
## copy back to content/netrun/netrun_3d_kit.tres). Capture mode (user args `--capture=<dir>`): no panel; renders the wide
## and the close pose, measures the frame time at each (RenderingServer measured render time, CPU and GPU, over
## `--frames=N`), saves n3d_wide.png, n3d_close.png and n3d_timing.json, and quits.
##   python tools/run_windowed.py --log <log> -- res://tools/netrun3d/n3d_lab.tscn -- --capture=D:/rc_tmp/critic/netrun_3d/spike1

const SIZE := Vector2i(1920, 1080)
const SETTLE_FRAMES := 40
## The sliders: [property, min, max, step, rebuild?].
const SLIDERS: Array = [
	["key_energy", 0.0, 2.0, 0.01, false], ["ambient_energy", 0.0, 2.0, 0.01, false], ["room_light_k", 0.0, 3.0, 0.01, false],
	["exposure", 0.3, 3.0, 0.01, false], ["glow_intensity", 0.0, 3.0, 0.01, false], ["glow_bloom", 0.0, 0.5, 0.005, false],
	["glow_threshold", 0.2, 3.0, 0.01, false], ["ssao_intensity", 0.0, 6.0, 0.05, false], ["fog_density", 0.0, 1.0, 0.01, false],
	["vol_fog_density", 0.0, 0.15, 0.001, false], ["adjust_sat", 0.5, 1.6, 0.01, false], ["adjust_contrast", 0.6, 1.6, 0.01, false],
	["grime_k", 0.0, 2.0, 0.01, true], ["window_emit", 0.0, 6.0, 0.05, true], ["sign_emit", 0.0, 12.0, 0.1, true],
	["lamp_energy", 0.0, 20.0, 0.1, true], ["tilt_deg", 0.0, 12.0, 0.1, false]]

var def: NetrunKit3dDef
var vp: SubViewport
var dio: NetrunDiorama
var _panel: VBoxContainer
var _capture_dir: String = ""
var _frames: int = 90


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--capture="):
			_capture_dir = a.trim_prefix("--capture=")
		elif a.begins_with("--frames="):
			_frames = int(a.trim_prefix("--frames="))
	var src: NetrunKit3dDef = load(NetrunKit3dDef.CONTENT_PATH) as NetrunKit3dDef
	def = src.duplicate(true) as NetrunKit3dDef  # the loaded content stays read-only
	vp = SubViewport.new()
	vp.size = SIZE
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	vp.positional_shadow_atlas_size = 4096
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	dio = NetrunDiorama.new()
	dio.name = "Diorama"
	vp.add_child(dio)
	if _capture_dir != "":
		add_child(vp)  # off screen at its own size: the capture is exactly SIZE
		dio.build(def)
		_capture.call_deferred()
		return
	var box := HBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(box)
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(svc)
	svc.add_child(vp)
	dio.build(def)
	_build_panel(box)


func _build_panel(box: HBoxContainer) -> void:
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(340, 0)
	box.add_child(sc)
	_panel = VBoxContainer.new()
	_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(_panel)
	var row := HBoxContainer.new()
	_panel.add_child(row)
	for p: String in ["wide", "close"]:
		var b := Button.new()
		b.text = p.to_upper()
		b.pressed.connect(func() -> void: dio.set_pose(p))
		row.add_child(b)
	var save := Button.new()
	save.text = "SAVE .tres"
	save.pressed.connect(_save)
	row.add_child(save)
	for s: Array in SLIDERS:
		var prop: String = s[0]
		var lab := Label.new()
		lab.text = "%s  %.3f" % [prop, float(def.get(prop))]
		_panel.add_child(lab)
		var sl := HSlider.new()
		sl.min_value = float(s[1])
		sl.max_value = float(s[2])
		sl.step = float(s[3])
		sl.value = float(def.get(prop))
		var rebuild: bool = s[4]
		sl.value_changed.connect(func(v: float) -> void:
			def.set(prop, v)
			lab.text = "%s  %.3f" % [prop, v]
			if rebuild:
				dio.build(def)
			else:
				dio.apply_look())
		_panel.add_child(sl)


## Saves the tuned copy over the kit's content file (a lab action: the game never writes content).
func _save() -> void:
	var err: int = ResourceSaver.save(def, NetrunKit3dDef.CONTENT_PATH)
	print("N3D lab: saved %s (%s)" % [NetrunKit3dDef.CONTENT_PATH, error_string(err)])


func _capture() -> void:
	DirAccess.make_dir_recursive_absolute(_capture_dir)
	var rid: RID = vp.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	var timing: Dictionary = {}
	for p: String in ["wide", "close"]:
		dio.set_pose(p)
		for i in SETTLE_FRAMES:
			await RenderingServer.frame_post_draw
		var cpu: float = 0.0
		var gpu: float = 0.0
		var t0: int = Time.get_ticks_usec()
		for i in _frames:
			await RenderingServer.frame_post_draw
			cpu += RenderingServer.viewport_get_measured_render_time_cpu(rid)
			gpu += RenderingServer.viewport_get_measured_render_time_gpu(rid)
		var wall_ms: float = float(Time.get_ticks_usec() - t0) / 1000.0 / float(_frames)
		timing[p] = {"cpu_ms": cpu / float(_frames), "gpu_ms": gpu / float(_frames), "frame_ms": wall_ms}
		var img: Image = vp.get_texture().get_image()
		img.save_png("%s/n3d_%s.png" % [_capture_dir, p])
		print("N3D capture %s: cpu %.2f ms gpu %.2f ms frame %.2f ms" % [p, cpu / float(_frames), gpu / float(_frames), wall_ms])
	timing["size"] = [SIZE.x, SIZE.y]
	timing["adapter"] = RenderingServer.get_video_adapter_name()
	var f := FileAccess.open("%s/n3d_timing.json" % _capture_dir, FileAccess.WRITE)
	f.store_string(JSON.stringify(timing, "  "))
	f.close()
	get_tree().quit(0)
