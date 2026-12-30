extends Control
## Lab: a choice that waits at our HQ (G2), over the real city view and panels' real page, played by a scripted hand.
##   bash tools/cloud/render.sh <out.avi> 24 res://tools/transition_lab/root_lab.tscn -- --edge=G2
## Edges: `G2` a sticker, `G2_upgrade` an upgrade, `G2_both` first the one, then the other, `G2_later` closed without choosing.
## `--stills=<seconds,...> --out=<dir>`: PNGs at those seconds of the film.

const FIXTURE := preload("res://tools/transition_lab/panels_fixture.gd")
const TAIL := 1.2
## How long the hand takes from one place to the next, and how long it waits there.
const REACH := 0.45
const REST := 0.3
const WEDGE := 4

var view := AnswerView.new()
var panels: PanelLayer
var choice: RootChoice
var _pointer := Control.new()
var _stuck: Dictionary = {}
var _carried: Array[Dictionary] = []
var _queue: Array[StringName] = []
var _clock := 0.0
var _stills: Array = []
var _out := ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else ""
	var edge: String = args.get("edge", "G2")
	_stills = Array(String(args.get("stills", "")).split(",", false))
	_out = args.get("out", "user://root")
	process_mode = PROCESS_MODE_ALWAYS
	CityMeshes.of_session().open(CityLabCampaign.CITY, RaidBoardView.LOOK)
	await get_tree().process_frame
	add_child(view)
	view.process_mode = PROCESS_MODE_PAUSABLE
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_queue.assign({"G2_upgrade": [&"upgrade"], "G2_both": [&"root", &"upgrade"]}.get(edge, [&"root"]))
	panels = PanelLayer.mount(self, func() -> StringName: return &"city")
	panels.facts_of = _facts
	choice = RootChoice.mount(panels)
	choice.apply = _apply
	choice.coin_at = func() -> Vector2: return view.marks.px(CityViewModel.HOME).round()
	choice.coin_r = view.look.coin_home
	choice.done.connect(_back)
	choice.leaving.connect(func(made: bool) -> void:
		if made:
			view.chosen())
	view.home_pressed.connect(func() -> void:
		choice.open(_queue[0])
		_house_away(choice.phase != &""))
	var top := CanvasLayer.new()
	top.layer = PanelLayer.LAYER + 5
	add_child(top)
	top.add_child(_pointer)
	_pointer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pointer.draw.connect(_draw_pointer)
	_pointer.position = Vector2(760, 560)
	await get_tree().process_frame
	AnswerCases.named("all").open_in(view)
	view.play()
	view.end_news()
	await get_tree().process_frame
	_clock = 0.0
	_film_stills()
	await _wait(REST)
	await _go(choice.coin_at.call())
	_say("press on HQ")
	_press()
	await _wait(choice._seconds() + REST)
	if edge == "G2_later":
		await _go(Vector2(1230, 660))
		_say("closed")
		_press()
	for i in _queue.size() if edge != "G2_later" else 0:
		var root := _queue[0] == &"root"
		var o := choice._offers()[1]
		await _go(o.get_global_rect().get_center())
		_say("press on an offer")
		_press()
		if root:
			var w := choice._page().wheel
			await _go(w.global_position + w.sticker_at(WEDGE) + Vector2(14, 10))
			_say("let go")
			_press()
		await _wait(1.0)
	await _wait(TAIL)
	_say("end")
	get_tree().quit()


func _facts(mode: StringName) -> PanelFacts:
	FIXTURE.waits = _queue[0] if not _queue.is_empty() else &""
	var f := FIXTURE.read(mode)
	f.upgrade_open = f.upgrade_open or &"upgrade" in _queue
	for i: int in _stuck:
		f.wedges[i]["sticker"] = _stuck[i]
	if not _carried.is_empty():
		f.carried.pop_back()  # the fixture's fourth, which made room for the one that waited
	f.carried.append_array(_carried)
	return f


func _apply(of: StringName, at: Variant, id: String) -> void:
	for q: Dictionary in choice._page().facts.choice["offers"]:
		if q["sign"]["id"] == id and of == &"root":
			_stuck[int(at)] = q
		elif q["sign"]["id"] == id:
			_carried.append({"sign": q["sign"], "name": q["name"], "rank": 1, "says": q["says"]})
	_queue.pop_front()


func _back(made: bool) -> void:
	_house_away(false)
	_say("home, %s" % ("chosen" if made else "still waiting"))
	if made:
		view.beat()


## The house is the wheel now: the map does not show it a second time.
func _house_away(on: bool) -> void:
	view.marks.hq_away = on
	view.marks.queue_redraw()


func _process(dt: float) -> void:
	_clock += dt


func _film_stills() -> void:
	for s: String in _stills:
		while _clock < s.to_float():
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		DirAccess.make_dir_recursive_absolute(_out)
		get_viewport().get_texture().get_image().save_png(_out.path_join("%s.png" % s))


func _wait(seconds: float) -> void:
	var until := _clock + seconds
	while _clock < until:
		await get_tree().process_frame


func _go(to: Vector2) -> void:
	var from := _pointer.position
	var start := _clock
	while _clock < start + REACH:
		await get_tree().process_frame
		_pointer.position = to if _clock >= start + REACH else from.lerp(to, smoothstep(0.0, 1.0, (_clock - start) / REACH))
		var m := InputEventMouseMotion.new()
		m.position = _pointer.position
		m.global_position = m.position
		get_viewport().push_input(m, true)
	await _wait(REST)


func _press() -> void:
	for down: bool in [true, false]:
		var b := InputEventMouseButton.new()
		b.button_index = MOUSE_BUTTON_LEFT
		b.pressed = down
		b.position = _pointer.position
		b.global_position = b.position
		get_viewport().push_input(b, true)


func _draw_pointer() -> void:
	var pts := PackedVector2Array([Vector2.ZERO, Vector2(0, 22), Vector2(5, 17), Vector2(9, 25), Vector2(13, 23), Vector2(9, 15), Vector2(16, 15)])
	_pointer.draw_colored_polygon(pts, Palette.TEXT_HI)
	pts.append(pts[0])
	_pointer.draw_polyline(pts, Palette.VINYL_EXTRUDE, 2.0, true)


func _say(what: String) -> void:
	print("ROOT %.2f frame %d: %s" % [_clock, Engine.get_process_frames(), what])
