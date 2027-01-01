extends GutTest
## The two shared pieces of the storyboards' edges (docs/storyboards/SHARED.md): the camera path is pure, a press ends a run once, the
## scene changes exactly once on every way through an edge, headless ends at once, a panel's press ends an edge and opens the panel.

const HQ := Vector3(-19.9, 0, -78)
var _reduce := false
var _switches := 0
var _calls: Array[String] = []


## An arriving screen that notes what the edge tells it.
class Arrival:
	extends Control
	var calls: Array[String] = []
	var pressed: Array[String] = []
	var ready_now := true

	func arrival_ready() -> bool:
		return ready_now

	func edge_landing(key: StringName) -> Rect2:
		return Rect2(500, 300, 60, 80) if key == &"person" else Rect2()

	func edge_open(id: StringName) -> void:
		calls.append("open %s" % id)

	func edge_done(id: StringName) -> void:
		calls.append("done %s" % id)

	func _unhandled_input(event: InputEvent) -> void:
		if event.is_action_pressed(&"open_settings"):
			pressed.append("panel, %s" % ("covered" if Fx.edge.running() else "free"))
		elif event is InputEventKey and event.is_pressed():
			pressed.append("key")


func before_all() -> void:
	_reduce = Settings.reduce_effects


func before_each() -> void:
	RunManager.scene_switching_enabled = false
	_switches = 0
	_calls = []
	_effects(true)


func after_each() -> void:
	Settings.by_mouse = false
	Motion.force_live = false
	Fx.edge.end()
	_effects(not _reduce)


func _effects(on: bool) -> void:
	if Settings.reduce_effects == on:
		Settings.set_reduce_effects(not on)
	Fx.apply_settings()


func _key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = true
	return e


func _title() -> CityPose:
	return CityPose.new(HQ, 135, 9, 260, 50)


func _slant() -> CityPose:
	return CityPose.new(Vector3(7.4, 0, -90), 135, 40, 880, 0)


func _switch() -> void:
	_switches += 1


func _plan(host: Object, cover := EdgePlan.Cover.HAZE) -> EdgePlan:
	var plan := EdgePlan.new(&"T1", cover, [EdgeCarry.place(&"person", Rect2(10, 10, 40, 40))] as Array[EdgeCarry])
	plan.host = host
	return plan


func _arrival() -> Arrival:
	var a := Arrival.new()
	add_child_autofree(a)
	return a


func _until_over() -> void:
	await wait_until(func() -> bool: return not Fx.edge.running() and not Fx.transitioning(), 8.0)


# --- Camera path -----------------------------------------------------------------------------------

func test_the_same_second_gives_the_same_pose_in_any_order() -> void:
	var from := _title()
	var path := CameraPath.new(from).to(_slant(), 1.2, &"fall").rest(0.3).to(CityPose.new(HQ, 90, 90, 260), 0.8, &"answer")
	var once: Array[CityPose] = []
	for i in 24:
		once.append(path.at(i * 0.1))
	for i in range(23, -1, -1):
		assert_true(path.at(i * 0.1).same_as(once[i]), "second %.1f" % (i * 0.1))
	assert_almost_eq(path.seconds(), 2.3, 0.0001)
	assert_true(path.at(-1.0).same_as(from), "before the start: the first pose")
	assert_true(path.at(99.0).same_as(path.last()), "after the end: the last")
	assert_true(from.same_as(_title()), "no pose is changed")


func test_the_way_between_two_poses() -> void:
	var a := CityPose.new(Vector3.ZERO, 170, 40, 800)
	var b := CityPose.new(Vector3(100, 0, 0), -170, 90, 200)
	var half := CameraPath.between(a, b, 0.5)
	assert_almost_eq(half.wide, 400.0, 0.01, "the width by ratio")
	assert_almost_eq(half.target.x, 66.667, 0.01, "the target in step with the width")
	assert_almost_eq(wrapf(half.yaw - 180.0, -180.0, 180.0), 0.0, 0.001, "the yaw the short way round")
	assert_almost_eq(half.pitch, 65.0, 0.001)
	var cam := CityIsoCamera.new()
	cam.viewport = Vector2(1280, 720)
	# With the angles kept, a place slides along a straight line on the screen.
	b.yaw = a.yaw
	b.pitch = a.pitch
	var on := PackedVector2Array()
	for s: float in [0.0, 0.3, 0.7, 1.0]:
		CameraPath.between(a, b, s).put(cam)
		on.append(cam.project(Vector3(100, 0, 0)))
	for p in [on[1], on[2]]:
		assert_almost_eq(Geometry2D.get_closest_point_to_segment(p, on[0], on[3]).distance_to(p), 0.0, 0.05, "on the line")


func test_the_lens_never_goes_under_its_least_and_keeps_the_width() -> void:
	var path := CameraPath.new(_title()).to(_slant(), 1.0)
	var cam := CityIsoCamera.new()
	cam.viewport = Vector2(1280, 720)
	for i in range(1, 20):
		var pose := path.at(i / 20.0)
		assert_gte(pose.lens, CameraPath.LEAST_LENS)
		pose.put(cam)
		var across := cam.project(pose.target + cam.right() * pose.wide * 0.5).x - cam.project(pose.target - cam.right() * pose.wide * 0.5).x
		assert_almost_eq(across, 1280.0, 0.1, "the width at the target at %d" % i)
	assert_eq(path.at(1.0).lens, 0.0, "the slant itself is orthographic")


func test_the_eases_start_and_end_and_join() -> void:
	for ease in CameraPath.EASES:
		assert_almost_eq(CameraPath.eased(ease, 0.0), 0.0, 0.0001, "%s starts" % ease)
		assert_almost_eq(CameraPath.eased(ease, 1.0), 1.0, 0.0001, "%s ends" % ease)
	assert_gt(CameraPath.eased(&"answer", 0.05), 0.1, "an answer moves at once")
	var a := CityPose.new(Vector3.ZERO, 0, 40, 800)
	var b := a.leaned(0.5)
	var d := a.leaned(0.125)
	var lands := CameraPath.land_seconds(a, b, 0.4, b, d)
	var fall := CameraPath.new(a).to(b, 0.4, &"fall")
	var land := CameraPath.new(b).to(d, lands, &"land")
	var out := log(fall.at(0.399).wide / fall.at(0.4).wide)
	var into := log(land.at(0.0).wide / land.at(0.001).wide)
	assert_almost_eq(out / into, 1.0, 0.02, "the landing enters at the speed the fall ended with")


# --- Camera run ------------------------------------------------------------------------------------

func test_headless_a_run_shows_its_last_pose_at_once_and_ends_in_the_same_frame() -> void:
	var a := _arrival()
	var shown: Array[CityPose] = []
	var path := CameraPath.new(_title()).to(_slant(), 1.0)
	var run := CameraRun.start(a, path, func(p: CityPose) -> void: shown.append(p))
	watch_signals(run)
	assert_eq(shown.size(), 1)
	assert_true(shown[0].same_as(path.last()))
	assert_signal_not_emitted(run, "ended", "after the caller could connect")
	var frame := Engine.get_process_frames()
	await run.ended
	assert_eq(Engine.get_process_frames() - frame, 0, "in the same frame")


func test_a_press_ends_a_run_once_at_its_last_pose() -> void:
	Motion.force_live = true
	var a := _arrival()
	var shown: Array[CityPose] = []
	var path := CameraPath.new(_title()).to(_slant(), 5.0)
	var run := CameraRun.start(a, path, func(p: CityPose) -> void: shown.append(p))
	var ends: Array[bool] = []
	run.ended.connect(func(skipped: bool) -> void: ends.append(skipped))
	await wait_process_frames(3)
	assert_true(run.running())
	assert_false(shown[-1].same_as(path.last()))
	get_viewport().push_input(_key(KEY_K))
	get_viewport().push_input(_key(KEY_K))
	assert_eq(ends, [true] as Array[bool], "ended once, by a press")
	assert_true(shown[-1].same_as(path.last()), "at the last pose")
	assert_eq(a.pressed, ["key"] as Array[String], "the first press only ended it, the second reached the screen")


func test_a_panel_key_does_not_end_a_run_inside_a_mode() -> void:
	Motion.force_live = true
	var a := _arrival()
	var run := CameraRun.start(a, CameraPath.new(_title()).to(_slant(), 5.0), func(_p: CityPose) -> void: pass)
	await wait_process_frames(2)
	get_viewport().push_input(_key(KEY_ESCAPE))
	assert_true(run.running(), "the panel holds what plays, it never skips it")
	assert_eq(a.pressed, ["panel, free"] as Array[String], "and it opens")
	run.end()


func test_a_held_run_stands_still_and_goes_on_from_there() -> void:
	Motion.force_live = true
	var a := _arrival()
	var shown: Array[CityPose] = []
	var path := CameraPath.new(_title()).to(_slant(), 0.4)
	var run := CameraRun.start(a, path, func(p: CityPose) -> void: shown.append(p))
	var ends: Array[bool] = []
	run.ended.connect(func(skipped: bool) -> void: ends.append(skipped))
	await wait_process_frames(3)
	run.hold()
	var stood: CityPose = run.pose()
	var count := shown.size()
	for i in 100:
		run._process(1.0)  # far more than its length
	get_viewport().push_input(_key(KEY_K))
	assert_true(run.running(), "held longer than its length, and a press is not for it")
	assert_eq(a.pressed, ["key"] as Array[String], "the press goes on to the screen")
	assert_eq(shown.size(), count, "nothing moved")
	assert_true((run.pose() as CityPose).same_as(stood))
	run.go_on()
	await wait_until(func() -> bool: return ends.size() > 0, 4.0)
	assert_eq(ends, [false] as Array[bool], "it went on to its end by itself")
	assert_true(shown[-1].same_as(path.last()))


func test_a_path_takes_the_streets_poses_too() -> void:
	var a := NetrunPose.make([0.0, 0.0, 0.0], 10.0, 20.0, 4.0, 35.0)
	var b := NetrunPose.make([2.0, 4.0, 0.0], 30.0, 40.0, 16.0, 35.0, 0.1)
	var path := CameraPath.new(a).to(b, 2.0, &"drift")
	assert_eq((path.at(1.0) as NetrunPose).to_json(), a.mix(b, 0.5).to_json(), "half way by the street's own mix")
	assert_same(path.at(9.0), b)
	var shown: Array[NetrunPose] = []
	var run := CameraRun.start(_arrival(), path, func(p: NetrunPose) -> void: shown.append(p))
	await run.ended
	assert_eq(shown, [b] as Array[NetrunPose], "headless: its last pose, once")


func test_a_new_run_takes_the_camera() -> void:
	Motion.force_live = true
	var a := _arrival()
	var cam := CityIsoCamera.new()
	var show := func(p: CityPose) -> void: p.put(cam)
	var first := CameraRun.start(a, CameraPath.new(_title()).to(_slant(), 5.0), show)
	await wait_process_frames(3)
	var seen := CityPose.of(cam)
	var ends := [0]
	first.ended.connect(func(_s: bool) -> void: ends[0] += 1)
	var second := CameraRun.start(a, CameraPath.new(seen).to(_title(), 5.0), show)
	assert_eq(ends[0], 1, "the first is over")
	assert_true(CityPose.of(cam).same_as(seen), "and the picture did not jump")
	assert_true(second.running())
	second.end()


# --- Edge ------------------------------------------------------------------------------------------

func test_headless_an_edge_switches_in_this_frame_and_covers_nothing() -> void:
	var a := _arrival()
	Fx.cross(_plan(a), _switch)
	assert_eq(_switches, 1)
	assert_false(Fx.transitioning())
	assert_false(Fx.edge.running())
	assert_eq(a.calls, ["open T1", "done T1"] as Array[String])


func test_every_cover_switches_once_and_tells_the_new_screen() -> void:
	Motion.force_live = true
	for cover: EdgePlan.Cover in [EdgePlan.Cover.HAZE, EdgePlan.Cover.STILL, EdgePlan.Cover.PAPER, EdgePlan.Cover.COLLAPSE, EdgePlan.Cover.NONE]:
		var a := _arrival()
		_switches = 0
		var plan := _plan(a, cover)
		plan.sheet = func() -> Control: return ColorRect.new()
		Fx.cross(plan, _switch)
		await _until_over()
		assert_eq(_switches, 1, "cover %d" % cover)
		assert_eq(a.calls, ["open T1", "done T1"] as Array[String], "cover %d" % cover)
		assert_false(Fx.edge.visible, "nothing is left of cover %d" % cover)
		assert_false(Fx.cover_opaque())


func test_a_press_in_any_part_switches_once_and_ends_it() -> void:
	Motion.force_live = true
	for part: EdgeLayer.Part in [EdgeLayer.Part.OUT, EdgeLayer.Part.HELD, EdgeLayer.Part.IN]:
		var a := _arrival()
		a.ready_now = part != EdgeLayer.Part.HELD
		_switches = 0
		Fx.cross(_plan(a), _switch)
		await wait_until(func() -> bool: return Fx.edge.part == part and (part != EdgeLayer.Part.HELD or _switches == 1), 5.0)
		assert_eq(Fx.transitioning(), part != EdgeLayer.Part.IN)
		get_viewport().push_input(_key(KEY_K))
		get_viewport().push_input(_key(KEY_K))
		a.ready_now = true
		var frames := Engine.get_process_frames()
		await _until_over()
		assert_lt(Engine.get_process_frames() - frames, 12, "part %d: at once" % part)
		assert_eq(_switches, 1, "part %d" % part)
		assert_eq(a.calls, ["open T1", "done T1"] as Array[String], "part %d" % part)
		assert_eq(a.pressed.size(), 1 if part == EdgeLayer.Part.IN else 0, "part %d: no press reaches a covered screen" % part)


func test_a_panel_key_ends_an_edge_and_opens_the_panel_on_the_new_screen() -> void:
	Motion.force_live = true
	for part: EdgeLayer.Part in [EdgeLayer.Part.OUT, EdgeLayer.Part.HELD, EdgeLayer.Part.IN]:
		for keeps: bool in [false, true]:
			var a := _arrival()
			_switches = 0
			var plan := _plan(a)
			plan.keep_press = keeps
			Fx.cross(plan, _switch)
			await wait_until(func() -> bool: return Fx.edge.part == part, 5.0)
			get_viewport().push_input(_key(KEY_ESCAPE))
			await _until_over()
			assert_eq(a.pressed, ["panel, free"] as Array[String], "part %d: once, with the edge over" % part)
			assert_eq(_switches, 1)


func test_every_panels_key_is_known_as_one() -> void:
	var keys: Array = PanelTabs.ACTIONS.values()
	keys.sort()
	var known: Array = MotionSkip.PANEL_ACTIONS.duplicate()
	known.sort()
	assert_eq(known, keys, "else a panel's key does not end an edge")
	for a: StringName in known:
		assert_true(InputMap.has_action(a), a)


func test_hq_asked_for_during_an_edge_ends_it_and_opens_on_the_new_screen() -> void:
	Motion.force_live = true
	var a := _arrival()
	WorldPanels.here(a, &"city")
	var panels := WorldPanels.layer()
	Fx.cross(_plan(a), _switch)
	await wait_process_frames(2)
	assert_true(Fx.transitioning())
	get_viewport().push_input(_key(KEY_H))
	await BoundedWait.until(get_tree(), func() -> bool: return panels.current != &"", 4.0)  # not GUT's waits: the open panel stops the tree
	assert_eq(_switches, 1)
	assert_eq(panels.current, &"hq")
	assert_false(Fx.edge.running(), "the edge is over, not standing under the panel")
	panels.close_now()
	RunManager.reset()


func test_lights_out_ends_in_the_dark_once_and_at_once_on_a_press() -> void:
	Fx.lights_out(_switch)
	assert_eq(_switches, 1, "headless: at once")
	Motion.force_live = true
	for press in [false, true]:
		_switches = 0
		Fx.lights_out(_switch)
		assert_eq(_switches, 0, "it is dark first")
		await wait_process_frames(2)
		assert_true(Fx.edge.says.visible, "SAVED is said")
		var frames := Engine.get_process_frames()
		if press:
			get_viewport().push_input(_key(KEY_K))
		await wait_until(func() -> bool: return _switches > 0, 5.0)
		if press:
			assert_lt(Engine.get_process_frames() - frames, 6, "a press closes at once")
		await _until_over()
		assert_eq(_switches, 1)
	Fx.hold_saved(false)


func test_lights_out_leaves_the_game_standing_under_its_panel() -> void:
	Motion.force_live = true
	WorldPanels.here(_arrival(), &"city")
	var panels := WorldPanels.layer()
	panels.open(&"pause")
	Fx.lights_out(func() -> void:
		_switches += 1
		assert_true(panels.standing(), "nothing played on after the save")
		panels.close_now())
	for i in 900:  # by hand: the tree stands
		if _switches > 0:
			break
		await get_tree().process_frame
	assert_eq(_switches, 1)
	await _until_over()
	Fx.hold_saved(false)
	RunManager.reset()


func test_a_plan_may_keep_the_press() -> void:
	Motion.force_live = true
	var a := _arrival()
	var button := Button.new()
	a.add_child(button)
	button.size = Vector2(200, 100)
	var hits := [0]
	button.pressed.connect(func() -> void: hits[0] += 1)
	for keeps: bool in [true, false]:
		hits[0] = 0
		var plan := _plan(a)
		plan.keep_press = keeps
		Fx.cross(plan, _switch)
		await wait_until(func() -> bool: return Fx.edge.opening(), 5.0)
		var there := InputEventMouseMotion.new()  # with the mouse: no key reaches a button that has no shortcut (FOCUS1)
		there.position = button.get_global_rect().get_center()
		there.global_position = there.position
		get_viewport().push_input(there, true)
		for down: bool in [true, false]:
			var e := InputEventMouseButton.new()
			e.button_index = MOUSE_BUTTON_LEFT
			e.position = there.position
			e.global_position = there.position
			e.pressed = down
			get_viewport().push_input(e, true)
		assert_false(Fx.edge.running(), "the press ends the edge")
		assert_eq(hits[0], 0 if keeps else 1, "keep_press %s" % keeps)


func test_a_run_that_starts_with_the_edge_ends_with_it() -> void:
	Motion.force_live = true
	var a := _arrival()
	Fx.cross(_plan(a), _switch)
	await wait_until(func() -> bool: return Fx.edge.opening(), 5.0)
	var run := CameraRun.start(a, CameraPath.new(_title()).to(_slant(), 5.0), func(_p: CityPose) -> void: pass)
	watch_signals(run)
	Fx.edge.end()
	assert_signal_emitted_with_parameters(run, "ended", [true])


func test_reduce_effects_fades_and_flies_nothing() -> void:
	Motion.force_live = true
	_effects(false)
	var a := _arrival()
	Fx.cross(_plan(a), _switch)
	assert_true(Fx.transitioning())
	assert_false(Fx.edge.running(), "no haze, nothing carried")
	await wait_until(func() -> bool: return a.calls.size() == 2, 6.0)
	assert_eq(_switches, 1)
	assert_eq(a.calls, ["open T1", "done T1"] as Array[String])


func test_no_second_edge_starts_under_a_cover_and_an_opening_one_gives_way() -> void:
	Motion.force_live = true
	var a := _arrival()
	Fx.cross(_plan(a), _switch)
	Fx.cross(_plan(a), _switch)
	await wait_until(func() -> bool: return Fx.edge.opening(), 5.0)
	assert_eq(_switches, 1, "the second one asked for nothing")
	Fx.cross(_plan(a), _switch)
	assert_eq(a.calls, ["open T1", "done T1"] as Array[String], "the first is over")
	await _until_over()
	assert_eq(_switches, 2)


func test_a_panels_sticker_counts_as_its_key() -> void:
	Motion.force_live = true
	var a := _arrival()
	var sticker := Button.new()
	sticker.add_to_group(MotionSkip.PANEL_STICKERS)
	sticker.position = Vector2(580, 380)  # clear of the test runner's own panel at the top edge
	sticker.size = Vector2(48, 52)
	a.add_child(sticker)
	var opened := [0]
	sticker.pressed.connect(func() -> void: opened[0] += 1)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = Vector2(600, 400)
	click.global_position = click.position
	assert_true(MotionSkip.opens_panel(click))
	assert_false(MotionSkip.is_press(click), "no press on what plays")
	Fx.cross(_plan(a), _switch)
	await wait_until(func() -> bool: return Fx.edge.part == EdgeLayer.Part.HELD, 5.0)
	get_viewport().push_input(click, true)
	assert_eq(opened[0], 0, "not under the cover")
	await _until_over()
	assert_eq(opened[0], 1, "once the new screen stands")
	click.position = Vector2(300, 500)
	assert_false(MotionSkip.opens_panel(click))


func test_a_scene_change_without_switching_asks_once_and_plays_nothing() -> void:
	Motion.force_live = true
	watch_signals(SignalBus)
	RunManager.change_scene("res://nowhere.tscn", _plan(null))
	assert_signal_emit_count(SignalBus, "scene_change_requested", 1)
	assert_false(Fx.edge.running())


# --- Carried things --------------------------------------------------------------------------------

func test_a_carried_thing_goes_from_where_it_was_to_where_it_lies() -> void:
	var c := EdgeCarry.place(&"person", Rect2(0, 0, 40, 40)).lands_turned(8.0)
	c.lift(1.0)
	c.fly(0.0, Rect2(100, 0, 80, 80))
	assert_eq(c.now, Rect2(0, 0, 40, 40))
	c.fly(1.0, Rect2(100, 0, 80, 80))
	assert_eq(c.now, Rect2(100, 0, 80, 80))
	assert_almost_eq(c.now_turn, deg_to_rad(8.0), 0.0001)
	c.fly(0.5, Rect2())
	assert_eq(c.seen, 0.5, "no place to land: it goes with the cover")
	var heat := EdgeCarry.place(&"heat", Rect2(400, 22, 560, 20))
	heat.fly(0.5, Rect2(400, 22, 560, 20))
	assert_eq(heat.now, heat.from, "the Heat line never moves")
