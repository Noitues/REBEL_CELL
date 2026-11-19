extends "res://tools/b_capture/critic_world_capture.gd"
## RV5 (A-211 tools deliverable): the holo lab. The real game at the v5 plates' state (the rs1b compact raid on seed 2,
## planning at stop 1), the live procgen city at the planning pose, with sliders bound to a working copy of RaidHoloLook
## (fade, wire, grid, outline, ping, cells), a ping-sequence preview (live, or stepped and saved as PNGs) and
## "Save to .tres" (content/raid/raid_holo_look.tres). How the user or the art team iterates the look without Python.
## Windowed only:
##   python tools/run_windowed.py --log <log> -- --resolution 1920x1080 res://tools/raid/holo_lab.tscn -- [--out=<dir>]
##   [--auto=1: the parity tool's sample run: build the panel, step one ping to <out>/lab_ping_NN.png, save a shot, quit]

## [field, min, max, step] per slider, grouped.
const SLIDERS: Array = [
	["Fade", [["fall_lots", 1.0, 20.0, 0.1], ["fall_floor", 0.0, 1.0, 0.01], ["facet_k", 0.0, 2.0, 0.05], ["facet_pow", 0.5, 4.0, 0.1]]],
	["Wire", [["wire_gain", 0.0, 2.0, 0.05], ["glow_px", 0.0, 8.0, 0.5], ["glow_k", 0.0, 1.0, 0.05], ["normal_edge", 0.05, 1.0, 0.01]]],
	["Grid / body", [["grid_gain", 0.0, 3.0, 0.05], ["grid_fall_lots", 1.0, 30.0, 0.5], ["grid_floor", 0.0, 1.0, 0.01], ["frame_lots", 10.0, 60.0, 0.01]]],
	["Outline", [["outline_px", 0.5, 6.0, 0.25], ["outline_gain", 0.0, 3.0, 0.05], ["outline_glow_px", 0.0, 12.0, 0.01], ["outline_glow_k", 0.0, 1.0, 0.05]]],
	["Ping", [["ping_period_s", 1.0, 15.0, 0.25], ["ping_lots_s", 1.0, 20.0, 0.25], ["ping_width_lots", 0.2, 8.0, 0.1], ["ping_amp", 0.0, 1.5, 0.05], ["ping_wire", 0.0, 2.0, 0.05], ["ping_reach_lots", 2.0, 40.0, 0.5]]],
	["Cells", [["cell_other_k", 0.0, 1.0, 0.05], ["cell_inset", 0.4, 1.0, 0.02], ["cell_fill_a", 0.0, 0.15, 0.01], ["cell_edge_a", 0.0, 1.0, 0.05], ["cell_edge_px", 0.5, 4.0, 0.1], ["cell_tick_k", 0.0, 0.5, 0.02], ["cell_tick_a", 0.0, 1.0, 0.05], ["cell_node_px", 0.0, 5.0, 0.1], ["cell_held_edge_k", 1.0, 3.0, 0.1], ["pencil_value_lift", 0.0, 0.5, 0.02], ["pencil_lighten", 0.0, 0.5, 0.02], ["pin_px", 10.0, 60.0, 1.0], ["lane_px", 6.0, 40.0, 1.0]]],
]
const PANEL_W := 360.0
const PREVIEW_STEP := 0.2

var _work: RaidHoloLook = null
var _status: Label = null
var _auto: bool = false


func _run() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "--auto=1":
			_auto = true
	await _frames(3)
	await _settle_size()
	_work = (load(RaidHoloLook.CONFIG_PATH) as RaidHoloLook).duplicate() as RaidHoloLook
	RaidHoloLook.use_for_tools(_work)
	game.gs = _rs1b_session(2)
	await _rs1b_show()
	_press("Primary")
	await _rs1b_show()
	_panel()
	if _auto:
		await _preview(true)
		await _shot("lab_panel", 5)
		get_tree().quit(0)


func _panel() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	var bg := PanelContainer.new()
	bg.position = Vector2(8.0, 90.0)
	bg.custom_minimum_size = Vector2(PANEL_W, 0.0)
	layer.add_child(bg)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(PANEL_W, 760.0)
	bg.add_child(sc)
	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(PANEL_W - 16.0, 0.0)
	sc.add_child(col)
	var head := Label.new()
	head.text = "RV5 HOLO LAB (RaidHoloLook)"
	col.add_child(head)
	for grp: Array in SLIDERS:
		var gl := Label.new()
		gl.text = String(grp[0]).to_upper()
		col.add_child(gl)
		for sd: Array in grp[1]:
			col.add_child(_slider(String(sd[0]), float(sd[1]), float(sd[2]), float(sd[3])))
	var row := HBoxContainer.new()
	col.add_child(row)
	var live := Button.new()
	live.text = "Ping live"
	live.pressed.connect(func() -> void: _view().rv5_ping_hold = false)
	row.add_child(live)
	var seq := Button.new()
	seq.text = "Ping sequence"
	seq.pressed.connect(func() -> void: _preview(false))
	row.add_child(seq)
	var save := Button.new()
	save.text = "Save to .tres"
	save.pressed.connect(_save_tres)
	row.add_child(save)
	_status = Label.new()
	col.add_child(_status)


func _slider(field: String, lo: float, hi: float, st: float) -> Control:
	var row := HBoxContainer.new()
	var nm := Label.new()
	nm.custom_minimum_size = Vector2(150.0, 0.0)
	nm.text = field
	row.add_child(nm)
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = st
	s.value = float(_work.get(field))
	s.custom_minimum_size = Vector2(130.0, 0.0)
	row.add_child(s)
	var val := Label.new()
	val.text = str(s.value)
	row.add_child(val)
	s.value_changed.connect(func(x: float) -> void:
		_work.set(field, x)
		val.text = str(snappedf(x, st))
		_apply())
	return row


func _view() -> BRaidView:
	return _raid_view()


## Re-reads the working look: the city's uniforms, the outlines (recomputed) and the marks; the camera when framing moved.
func _apply() -> void:
	var v: BRaidView = _view()
	if v == null:
		return
	v.set("_rv5_key", "")
	v.rv5_apply()
	v._place()


## One ping stepped (PREVIEW_STEP s a frame); with `save` each frame lands in <out>/lab_ping_NN.png.
func _preview(save: bool) -> void:
	var v: BRaidView = _view()
	if v == null:
		return
	v.rv5_ping_hold = true
	var t: float = 0.0
	var i: int = 0
	while t <= _work.ping_reach_lots / _work.ping_lots_s + PREVIEW_STEP:
		v.rv5_ping_t = t
		await _frames(2)
		if save:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(_out.path_join("lab_ping_%02d.png" % i))
		t += PREVIEW_STEP
		i += 1


func _save_tres() -> void:
	var err: int = ResourceSaver.save(_work, RaidHoloLook.CONFIG_PATH)
	_status.text = "saved %s: %s" % [RaidHoloLook.CONFIG_PATH, error_string(err)]
	print("HOLOLAB %s" % _status.text)
