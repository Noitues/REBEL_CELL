extends GutTest
## I1 (PB-V2-003 B1/B2/B7, tester clicks "do nothing"): a real click on a custom-drawn control (the SET dial, a route room) is
## not eaten by a motion that is running. MotionSkip consumed every press that was not on a Button while a motion ran (a typing
## subtitle, the route page's ambient Vinyl: about a fifth of the route page's time), so the first click on a SET value or a room
## did nothing. A press on a control in MotionSkip.CLICK_GROUP works the screen: it completes the motion and passes on.

const NETRUN := "res://scenes/netrun_map/netrun_scene.tscn"
const WAVES := "res://scenes/waves/waves_scene.tscn"
const SCREEN := Vector2(1280, 720)

var _win_size: Vector2i
var _gut_layer: CanvasLayer
var _gut_layer_was: bool = true


class FakeMotion extends Node:
	## A registered helper whose motion runs until a press completes it, consuming presses like the Dialogue subtitle does.
	var runs: bool = true

	func _ready() -> void:
		MotionSkip.register(self)

	func _input(event: InputEvent) -> void:
		if runs:
			MotionSkip.handle(event, self)

	func motion_running() -> bool:
		return runs

	func complete_motion() -> void:
		runs = false


func before_each() -> void:
	AudioDirector.muted = true
	RunManager.save_slot = "gut_i1_clicks"
	RunManager.scene_switching_enabled = false
	RunManager.delete_save()
	RunManager.reset()
	_win_size = get_window().size
	get_window().size = Vector2i(SCREEN)
	_gut_layer = get_tree().root.find_child("GutLayer", true, false) as CanvasLayer
	if _gut_layer != null:
		_gut_layer_was = _gut_layer.visible
		_gut_layer.visible = false


func after_each() -> void:
	get_window().size = _win_size
	if _gut_layer != null and is_instance_valid(_gut_layer):
		_gut_layer.visible = _gut_layer_was
	RunManager.focus_corp_override = &""
	RunManager.delete_save()
	DirAccess.remove_absolute(RunManager.profile_path())
	RunManager.save_slot = RunManager.DEFAULT_SLOT
	RunManager.reset()
	RunManager.scene_switching_enabled = true
	AudioDirector.muted = false


func _frames(n: int = 3) -> void:
	for i in n:
		await get_tree().process_frame


func _mount(path: String) -> Control:
	var holder: Control = add_child_autofree(Control.new())
	holder.size = SCREEN
	var scene: Control = load(path).instantiate()
	holder.add_child(scene)
	scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await get_tree().process_frame
	return scene


func _send(e: InputEvent) -> void:
	Input.parse_input_event(e)
	Input.flush_buffered_events()


## A real pointer click: the move first (the GUI hovers), then press and release.
func _click(at: Vector2) -> void:
	var m := InputEventMouseMotion.new()
	m.position = at
	m.global_position = at
	_send(m)
	await _frames(2)
	for down in [true, false]:
		var b := InputEventMouseButton.new()
		b.button_index = MOUSE_BUTTON_LEFT
		b.pressed = down
		b.position = at
		b.global_position = at
		b.button_mask = 1 if down else 0
		_send(b)
		await _frames(2)
	await _frames(2)


func _fight_page() -> WavesScene:
	RunManager.focus_corp_override = &"solace"
	RunManager.new_campaign(1, &"solace")
	var netrun_page: Control = await _mount(NETRUN)
	netrun_page.start_run(1)
	await get_tree().process_frame
	var s := RunManager.netrun
	for id in s.available_nodes():
		if int(s.run.map.get_node(id)["type"]) == RC.InfilNodeType.ROUTER:
			netrun_page.enter_node(id)
			break
	assert_true(s.in_combat(), "a fight is on")
	netrun_page.get_parent().queue_free()
	await get_tree().process_frame
	return await _mount(WAVES) as WavesScene


func test_a_click_on_a_set_value_works_while_a_motion_runs() -> void:
	var page := await _fight_page()
	await _frames(4)
	var f: WavesFight = page.fight
	var strip := f.step_strip
	var motion: FakeMotion = add_child_autofree(FakeMotion.new())
	var vals := f.rules.config.set_steps
	var printed: int = f.session.state.steps[f.session.state.turn] if f.session.state.turn < f.session.state.steps.size() else 0
	var pick := -1
	var pick_i := -1
	for i in vals.size():
		if vals[i] != printed:
			pick = vals[i]
			pick_i = i
			break
	assert_gt(pick_i, -1, "a SET value other than the printed one")
	var d: Rect2 = strip._dial[pick_i]
	await _click(strip.get_global_transform() * (d.position + d.size * 0.5))
	assert_eq(f.end_set, pick, "the click picked the SET value although a motion was running")
	assert_false(motion.runs, "and it completed the motion (a press that works the screen passes on)")


func test_a_click_on_a_room_works_while_a_motion_runs() -> void:
	RunManager.new_campaign(1)
	var scene: Control = await _mount(NETRUN)
	scene.start_run(1)
	await _frames(6)
	var s := RunManager.netrun
	var sv: StreetRouteView = scene.street_view
	assert_not_null(sv, "the route page draws the street view")
	sv.rig.complete_move()
	await _frames(2)
	var options := s.available_nodes()
	assert_gt(options.size(), 0, "the route offers rooms")
	var motion: FakeMotion = add_child_autofree(FakeMotion.new())
	var id: StringName = options[0]
	var at: Vector2 = sv.overlay.get_global_transform() * sv.overlay.sticker_pos(String(id))
	await _click(at)
	assert_eq(scene.route_selected(), id, "the click selected the room although a motion was running")
	assert_false(motion.runs, "and it completed the motion")


func test_a_click_on_nothing_clickable_is_still_consumed_by_a_running_motion() -> void:
	var page := await _fight_page()
	await _frames(4)
	var motion: FakeMotion = add_child_autofree(FakeMotion.new())
	var empty := Vector2(1200.0, 420.0)  # the info column: a panel, no Button, no clicker
	assert_false(MotionSkip.on_clicker(get_viewport(), empty), "nothing clickable there")
	var before: int = page.fight.end_set
	await _click(empty)
	assert_false(motion.runs, "the press completed the motion")
	assert_eq(page.fight.end_set, before, "and did nothing else")
