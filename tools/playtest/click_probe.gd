extends Node
## Playtest tooling probe (dev tool, windowed only through tools/run_windowed.py): mounts the real v2 Waves fight (--mode=waves) or the
## netrun route page (--mode=route), records the on-screen rects of the controls a tester clicks, every mouse button event the viewport
## receives, and every game reaction (SET picked, card pressed, END TURN, room selected, CONFIRM state), one line each, to --out=<path>.
## With --auto it also clicks each control itself through Input.parse_input_event (the baseline tools/playtest/check_clicks.py
## compares blackbox.py clicks against). Not game code.

const NETRUN := "res://scenes/netrun_map/netrun_scene.tscn"
const WAVES := "res://scenes/waves/waves_scene.tscn"
const SLOT := "click_probe"
const SEED := 11

var _out: FileAccess
var _mode: String = "waves"
var _auto: bool = false
var _holder: Control
var _page: Control
var _fight: WavesFight
var _last_turn: int = -1
var _last_confirm: String = ""
var _motions: int = 0
var _seq: Array = [2, 1, 2, 0, 2]
var _settle: int = 30
var _last_motions: String = "?"


func _ready() -> void:
	var path := "user://click_probe.txt"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			path = a.substr(6)
		elif a.begins_with("--mode="):
			_mode = a.substr(7)
		elif a.begins_with("--seq="):
			_seq = Array(a.substr(6).split(","))
		elif a.begins_with("--settle="):
			_settle = int(a.substr(9))
		elif a == "--auto":
			_auto = true
	_out = FileAccess.open(path, FileAccess.WRITE)
	RunManager.save_slot = SLOT
	RunManager.scene_switching_enabled = false
	RunManager.delete_save()
	RunManager.reset()
	RunManager.focus_corp_override = &"solace"
	AudioDirector.muted = true
	RunManager.new_campaign(SEED, &"solace")
	_holder = Control.new()
	_holder.size = Vector2(1280, 720)
	add_child(_holder)
	_page = load(NETRUN).instantiate()
	_holder.add_child(_page)
	_page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_page.start_run(1)
	await _frames(3)
	if _mode == "waves":
		await _open_fight()
	else:
		_route_setup()
	get_tree().node_added.connect(_hook_node)
	_hook_all(get_tree().root)
	get_window().focus_entered.connect(func() -> void: _say("WIN focus_entered"))
	get_window().focus_exited.connect(func() -> void: _say("WIN focus_exited"))
	get_viewport().gui_focus_changed.connect(func(n: Control) -> void: _say("GUI focus_changed %s" % n.name))
	_say("READY mode=%s window=%s" % [_mode, str(get_window().size)])
	if _auto:
		await _run_auto()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _say(line: String) -> void:
	if _out != null:
		_out.store_line("%d %s" % [Time.get_ticks_msec(), line])
		_out.flush()


func _rect(label: String, c: Control) -> void:
	var r := c.get_global_rect()
	_say("RECT %s %.0f %.0f %.0f %.0f" % [label, r.position.x, r.position.y, r.size.x, r.size.y])


func _open_fight() -> void:
	var s := RunManager.netrun
	var fight_id: StringName = &""
	for id in s.available_nodes():
		if int(s.run.map.get_node(id)["type"]) == RC.InfilNodeType.ROUTER:
			fight_id = id
			break
	_page.enter_node(fight_id)
	_holder.queue_free()
	await _frames(2)
	_holder = Control.new()
	_holder.size = Vector2(1280, 720)
	add_child(_holder)
	var scene: WavesScene = load(WAVES).instantiate()
	_holder.add_child(scene)
	scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_page = scene
	await _frames(4)
	_fight = scene.fight
	var strip := _fight.step_strip
	for i in strip._dial.size():
		var d: Rect2 = strip._dial[i]
		var r := Rect2(strip.get_global_position() + d.position, d.size)
		_say("RECT chip%d %.0f %.0f %.0f %.0f" % [i, r.position.x, r.position.y, r.size.x, r.size.y])
	var hb := _fight.hand.get_children()
	for i in hb.size():
		_rect("card%d" % (i + 1), hb[i])
	_rect("end_turn", _fight._end_btn)
	_rect("undo", _fight._undo_btn)
	strip.set_picked.connect(func(v: int) -> void: _say("EVT set_picked %d end_set=%d" % [v, _fight.end_set]))
	_fight.hand.card_pressed.connect(func(i: int) -> void: _say("EVT card_pressed %d" % i))
	strip.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton:
			_say("EVT strip_gui_button pressed=%s local=%s" % [e.pressed, str(e.position)]))
	strip.set_hovered.connect(func(v: int) -> void: _say("EVT set_hovered %d" % v))
	_fight._end_btn.pressed.connect(func() -> void: _say("EVT end_btn_pressed"))
	_last_turn = _fight.session.state.turn


func _route_setup() -> void:
	var sv: StreetRouteView = _page.street_view
	if sv == null:
		_say("NOROUTE street_view null")
		return
	for id in RunManager.netrun.available_nodes():
		var p := sv.overlay.sticker_pos(str(id))
		_say("RECT room_%s %.0f %.0f radius=%.1f" % [str(id), p.x, p.y, sv.overlay.sticker_radius()])
	sv.node_hovered.connect(func(id: String) -> void: _say("EVT node_hovered %s" % id))
	sv.node_selected.connect(func(id: String) -> void: _say("EVT node_selected %s" % id))
	sv.node_confirmed.connect(func(id: String) -> void: _say("EVT node_confirmed %s" % id))
	if _page._route_confirm != null:
		_rect("confirm", _page._route_confirm)


func _process(_d: float) -> void:
	if Engine.get_process_frames() % 3 == 0:
		var mr := PackedStringArray()
		for h in MotionSkip.running(self):
			mr.append("%s(%s)" % [h.name, h.get_class()])
		var cur := ", ".join(mr)
		if cur != _last_motions:
			_last_motions = cur
			_say("HB motions_now=[%s] subtitle=%s" % [cur, Dialogue.current_text() if Dialogue.has_method("current_text") else "?"])
	if _mode == "waves" and _fight != null and is_instance_valid(_fight) and _fight.session != null:
		var t: int = _fight.session.state.turn
		if t != _last_turn:
			_say("EVT turn %d -> %d" % [_last_turn, t])
			_last_turn = t
	if _mode == "route" and _page != null and is_instance_valid(_page) and _page._route_confirm != null \
			and is_instance_valid(_page._route_confirm):
		var c: String = "%s|disabled=%s" % [_page._route_confirm.text, _page._route_confirm.disabled]
		if c != _last_confirm:
			_last_confirm = c
			_say("EVT confirm_state %s" % c)
		if _page.street_view != null and Engine.get_process_frames() % 30 == 0:
			for id in RunManager.netrun.available_nodes():
				var p: Vector2 = _page.street_view.overlay.sticker_pos(str(id))
				_say("STICKER %s %.0f %.0f" % [str(id), p.x, p.y])


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var m := event as InputEventMouseButton
		if m.pressed:
			var gl := PackedStringArray()
			for gn in get_tree().get_nodes_in_group("_vp_input" + str(get_viewport().get_instance_id())):
				gl.append(str(gn.get_path()) if gn.is_inside_tree() else str(gn.name))
			_say("INPUTGROUP %s handled_before_me=%s" % [" | ".join(gl), get_viewport().is_input_handled()])
			var mr := PackedStringArray()
			for h in MotionSkip.running(self):
				mr.append("%s(%s)" % [h.name, h.get_class()])
			_say("MOTIONS running=%s verdict=%d" % [", ".join(mr), MotionSkip.verdict(event, self)])
			var st := ""
			if _fight != null:
				var sp := _fight.step_strip
				st = "paused=%s can_process=%s vis=%s pmode=%d dragging=%s mask=%d fps=%d double=%s" % [get_tree().paused, sp.can_process(), sp.is_visible_in_tree(), sp.process_mode, get_viewport().gui_is_dragging(), Input.get_mouse_button_mask(), Engine.get_frames_per_second(), m.double_click]
			_say("PRESS %s hovered=%s covering=%s" % [st, _hovered(), _covering(m.position)])
		_say("MOUSE button=%d pressed=%s pos=%.0f,%.0f motions_before=%d" % [m.button_index, m.pressed, m.position.x, m.position.y, _motions])
		_motions = 0
	elif event is InputEventMouseMotion:
		_motions += 1


# --- baseline: the same clicks through parse_input_event ---------------------------------------------------

func _warp(p: Vector2) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = p
	ev.global_position = p
	Input.parse_input_event(ev)


func _hovered() -> String:
	var h: Control = get_viewport().gui_get_hovered_control()
	if h == null:
		return "none"
	return "%s(%s) %s" % [h.name, h.get_class(), str(h.get_global_rect())]


func _covering(p: Vector2) -> String:
	var out := PackedStringArray()
	var stack: Array[Node] = [get_tree().root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Window and n != get_tree().root and (n as Window).visible:
			out.append("WINDOW %s(%s) %s" % [n.name, n.get_class(), str((n as Window).get_visible_rect())])
		for c in n.get_children():
			stack.append(c)
		if n is Control and (n as Control).is_visible_in_tree() and (n as Control).mouse_filter != Control.MOUSE_FILTER_IGNORE 				and (n as Control).get_global_rect().has_point(p):
			out.append("%s(%s,f%d)" % [n.name, n.get_class(), (n as Control).mouse_filter])
	return ", ".join(out)


func _click_at(p: Vector2, settle_frames: int) -> void:
	_warp(p)
	await _frames(settle_frames)
	_say("AUTO hovered=%s" % _hovered())
	for pressed in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.position = p
		ev.global_position = p
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = pressed
		ev.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		Input.parse_input_event(ev)
		await _frames(2)
	await _frames(settle_frames)


func _run_auto() -> void:
	await _frames(20)
	var targets: Array[Vector2] = []
	if _mode == "waves":
		var strip := _fight.step_strip
		for si in _seq:
			var i := int(si)
			var d: Rect2 = strip._dial[i]
			targets.append(strip.get_global_position() + d.position + d.size * 0.5)
		targets.append(_fight.hand.get_child(0).get_global_rect().get_center())
		targets.append(_fight._end_btn.get_global_rect().get_center())
	else:
		for id in RunManager.netrun.available_nodes():
			targets.append(_page.street_view.overlay.sticker_pos(str(id)))
	for p in targets:
		_say("AUTO click %.0f,%.0f" % [p.x, p.y])
		await _click_at(p, _settle)
		await _frames(20)
	_say("AUTO done")


func _hook_all(n: Node) -> void:
	_hook_node(n)
	for c in n.get_children():
		_hook_all(c)


func _hook_node(n: Node) -> void:
	if n is Control and not n.name.begins_with("@"):
		(n as Control).gui_input.connect(func(e: InputEvent) -> void:
			if e is InputEventMouseButton:
				_say("GUIIN %s(%s) pressed=%s" % [n.name, n.get_class(), e.pressed]))
	elif n is Control:
		(n as Control).gui_input.connect(func(e: InputEvent) -> void:
			if e is InputEventMouseButton:
				_say("GUIIN %s(%s) pressed=%s" % [n.name, n.get_class(), e.pressed]))
