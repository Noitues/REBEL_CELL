extends Control
## Plays the edges of group "city" on the real view, from their start state, with a drawn pointer; without `--edge` it is there to be
## tried by hand (a run is won after a second). Edges: b1, b1_cross, b2 (drag), b2_keys, b2_person (person first), g5, win (new ground lights up), raid (one is at hand), all.
##   bash tools/cloud/render.sh out.avi 12 res://tools/transition_lab/city_lab.tscn -- --edge=b1
## `--stills=<dir>` writes a picture of each step's end instead.

const HOLD := 0.9

var view := CityView.new()
var campaign := CityLabCampaign.new()
var _pointer := _Pointer.new()
var _at := Vector2(700, 640)
var _held := false
var _stills := ""
var _count := 0


## The pointer, as a film has none of its own.
class _Pointer extends Control:
	var down := false

	func _draw() -> void:
		var k := 0.85 if down else 1.0
		var shape := PackedVector2Array([Vector2.ZERO, Vector2(0, 24) * k, Vector2(6, 18) * k, Vector2(17, 17) * k])
		draw_colored_polygon(shape, Palette.TEXT_HI)
		shape.append(Vector2.ZERO)
		draw_polyline(shape, Palette.VINYL_EXTRUDE, 2.5, true)
		if down:
			draw_arc(Vector2.ZERO, 13.0, 0, TAU, 24, Palette.TEXT_HI, 2.0, true)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var edge := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--edge="):
			edge = a.trim_prefix("--edge=")
		elif a.begins_with("--stills="):
			_stills = a.trim_prefix("--stills=")
	add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await get_tree().process_frame
	if edge == "b1_cross":
		campaign.heat = 22
	elif edge == "g5":
		campaign.money = 90
	CityMeshes.of_session().open(CityLabCampaign.CITY, RaidBoardView.LOOK)
	view.jack_in.connect(_run)
	view.bought.connect(func(kind: String) -> void:
		campaign.buy(kind)
		view.show_model(campaign.model(), kind))
	view.pulled_out.connect(func(i: int) -> void:
		campaign.pull_out(i)
		view.show_model(campaign.model()))
	view.open(CityLabCampaign.CITY, CityLabCampaign.MAP, campaign.from, campaign.to, campaign.model())
	if edge == "":
		return
	if edge == "measure":
		await _measure()
		return
	add_child(_pointer)
	_pointer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pointer.position = _at
	await _wait(0.6)
	for e: String in ["b1", "b2", "b2_keys", "b2_person", "g5", "win"] if edge == "all" else [edge]:
		await call("_" + e)
	get_tree().quit()


func _run(site: int, person: int, _photo: Rect2, _coin: Vector2) -> void:
	await _wait(1.0)
	campaign.win(site, person)
	view.choice.site = CityViewModel.NOWHERE
	view.choice.person = CityViewChoice.NOBODY
	view.show_model(campaign.model())


func _b1() -> void:
	await _to(view.marks.px(6), 0.5)
	await _wait(0.4)
	await _click()
	await _hold("b1_picked")
	await _to(view.marks.px(1), 0.5)
	await _click()
	await _hold("b1_other")
	await _key(KEY_LEFT)  # three in a second: none is lost, none jumps
	await _wait(0.2)
	await _key(KEY_LEFT)
	await _wait(0.2)
	await _key(KEY_RIGHT)
	await _hold("b1_quick")
	await _key(KEY_BACKSPACE)
	await _hold("b1_back")


func _b1_cross() -> void:
	await _to(view.marks.px(1), 0.5)
	await _click()
	await _hold("cross_picked")
	await _to(view.marks.px(6), 0.5)
	await _click()
	await _hold("cross_other")
	await _key(KEY_1)
	await _hold("cross_sent")


func _b2() -> void:
	view.pick_site(6)
	await _wait(HOLD)
	await _to(Vector2(90, 650), 0.45)
	await _press(true)
	await _to(view.marks.px(6) + Vector2(70, -10), 0.7)
	await _press(false)
	await _hold("b2_sent")
	await _key(KEY_2)  # somebody else: the two swap
	await _hold("b2_swapped")
	await _to(view.verb.position + view.verb.size * 0.5, 0.4)
	await _wait(0.3)
	view.undo()
	await _wait(HOLD)
	view.undo()
	await _wait(HOLD)


func _b2_keys() -> void:
	await _key(KEY_RIGHT)
	await _wait(0.5)
	await _key(KEY_2)
	await _hold("keys_sent")
	view.undo()
	view.undo()
	await _wait(HOLD)


func _b2_person() -> void:
	await _to(Vector2(200, 650), 0.4)
	await _press(true)
	await _to(view.marks.px(3), 0.5)  # ours: nobody can be sent there
	await _shot("person_no")
	await _wait(0.4)
	await _to(view.marks.px(4) + Vector2(10, -10), 0.5)
	await _shot("person_over")
	await _press(false)
	await _hold("person_sent")
	view.undo()
	view.undo()
	await _wait(HOLD)
	await _to(view.hand.photos[1].area().get_center(), 0.4)
	await _wait(0.4)
	await _shot("person_locked")
	await _click()
	await _hold("person_pull")
	view.undo()
	await _wait(0.3)


func _win() -> void:
	campaign.tier_open = 3
	campaign.free.assign([1, 4, 7])  # a tier 3 place: it takes a power of the boss
	view.show_model(campaign.model())
	view.end_motion()
	await _hold("win_known")
	view.pick_site(7)
	view.send_person(3)
	await _hold("win_before")
	await _key(KEY_ENTER)
	await _wait(1.25)
	await _shot("win_front")
	await _wait(1.2)
	await _shot("win_after")
	view.hold(true)
	await _wait(0.1)
	view.hold(false)
	campaign.free.assign([4, 5, CityViewModel.THEIRS])
	campaign.ours.append(1)
	view.show_model(campaign.model())
	await _wait(2.0)
	await _shot("win_open")


func _raid() -> void:
	campaign.heat = 27
	campaign.raid_due = true
	view.show_model(campaign.model())
	await _wait(1.0)
	await _hold("raid_at_hand")
	await _to(view.marks.px(4), 0.5)  # nobody can be sent now
	await _click()
	await _hold("raid_no_run")


func _g5() -> void:
	await _to(view.hand._tab(1).get_center(), 0.4)
	await _click()
	await _hold("g5_market")
	await _to(Vector2(122, 600), 0.4)  # the pointer leaves the price free
	await _wait(0.5)
	await _shot("g5_aim")
	await _click()
	await _wait(0.2)
	await _click()
	await _hold("g5_repaired")
	await _to(Vector2(200, 650), 0.3)
	await _wait(0.5)
	await _click()
	await _hold("g5_recruited")
	await _key(KEY_TAB)
	await _to(Vector2(200, 650), 0.2)
	await _click()
	await _wait(0.1)
	await _hold("g5_poor")
	await _key(KEY_TAB)
	await _wait(HOLD)


# ---- hands

func _wait(seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		await get_tree().process_frame
		t += get_process_delta_time()


func _hold(key: String) -> void:
	await _wait(HOLD)
	await _shot(key)


func _shot(key: String) -> void:
	if _stills == "":
		return
	DirAccess.make_dir_recursive_absolute(_stills)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%02d_%s.png" % [_stills, _count, key])
	_count += 1


func _to(p: Vector2, seconds: float) -> void:
	var from := _at
	var t := 0.0
	while t < seconds:
		await get_tree().process_frame
		t += get_process_delta_time()
		var e := InputEventMouseMotion.new()
		var now := from.lerp(p, smoothstep(0.0, 1.0, t / seconds))
		e.position = now
		e.relative = now - _at
		e.velocity = e.relative / maxf(get_process_delta_time(), 0.001)
		e.button_mask = MOUSE_BUTTON_MASK_LEFT if _held else 0
		_at = now
		_pointer.position = now
		get_viewport().push_input(e)


func _press(down: bool) -> void:
	_held = down
	_pointer.down = down
	_pointer.queue_redraw()
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	e.position = _at
	get_viewport().push_input(e)
	await get_tree().process_frame


func _click() -> void:
	await _press(true)
	await _wait(0.08)
	await _press(false)


func _key(code: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = true
	get_viewport().push_input(e)
	await get_tree().process_frame


## What the view costs, by moment (`--edge=measure`): the lines that start with MEASURED. In software only the scripts' time and the counts say something.
func _measure() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var soft := RenderingServer.get_video_adapter_name().contains("llvmpipe")
	print("MEASURED on ", RenderingServer.get_video_adapter_name(), " at ", size)
	await _cost("rest", soft)
	view.pick_site(6)
	await _cost("moving", soft)
	await _wait(2.0)
	await _cost("picked", soft)
	campaign.heat = 27
	campaign.raid_due = true
	view.show_model(campaign.model())
	await _wait(2.0)
	await _cost("raid", soft)
	get_tree().quit()


func _cost(what: String, soft: bool) -> void:
	var rid := view.stage._view.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	var frames := 6 if soft else 60
	var gpu: Array[float] = []
	var cpu: Array[float] = []
	for i in frames:
		await RenderingServer.frame_post_draw
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
		var from := Time.get_ticks_usec()
		view._process(0.0)
		cpu.append((Time.get_ticks_usec() - from) / 1000.0)
	IdSort.sort_ids(gpu)
	IdSort.sort_ids(cpu)
	var info := func(which: RenderingServer.ViewportRenderInfo) -> int:
		return RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, which)
	print("MEASURED %-7s card middle %8.2f ms, worst %8.2f; scripts middle %5.2f ms, worst %5.2f; city %d draw calls, %d triangles; whole frame %d draw calls" % [what,
		gpu[frames / 2], gpu[-1], cpu[frames / 2], cpu[-1], info.call(RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
		info.call(RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
