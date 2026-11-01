extends GutTest
## F5 (PB-V2-005 B9 + designer ruling 2026-11-01): ONE number-key press plays that card at the mouse (the target under the cursor;
## a card with no target plays at once); off every legal target it plays nothing and says why. A key that does nothing says
## why (an empty slot, Shift+Z / Z with nothing to take back).

const NETRUN := "res://scenes/netrun_map/netrun_scene.tscn"
const WAVES := "res://scenes/waves/waves_scene.tscn"
const SCREEN := Vector2(1280, 720)

var _win_size: Vector2i
var _gut_layer: CanvasLayer
var _gut_layer_was: bool = true


func before_all() -> void:
	await StrayScene.clear(get_tree())


func before_each() -> void:
	AudioDirector.muted = true
	RunManager.save_slot = "gut_f5_keys"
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
	netrun_page.get_parent().queue_free()
	await get_tree().process_frame
	return await _mount(WAVES) as WavesScene


func _key(keycode: Key, shift: bool = false) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = keycode
		e.physical_keycode = keycode
		e.shift_pressed = shift
		e.pressed = down
		Input.parse_input_event(e)
		Input.flush_buffered_events()
		await _frames(2)


func _playable_slot(f: WavesFight) -> int:
	for i in f.slot_kinds().size():
		var kind: StringName = f.slot_kinds()[i]
		if kind != &"" and not f._plays_of(kind).is_empty():
			return i
	return -1


func _mouse_to(global_pos: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = global_pos
	e.global_position = global_pos
	Input.parse_input_event(e)
	Input.flush_buffered_events()
	await _frames(2)


## A global point on the wheel that a click would take as a target of card slot `slot` (Vector2.INF: none).
func _target_point(f: WavesFight, slot: int) -> Vector2:
	var acts := f._plays_of(f.slot_kinds()[slot])
	var step := 8
	for y in range(0, int(f.spinner.size.y), step):
		for x in range(0, int(f.spinner.size.x), step):
			var p := Vector2(x, y)
			if f._action_in(acts, f.spinner.hit_test(p)) != null:
				return f.spinner.get_global_transform() * p
	return Vector2.INF


func _targeted_slot(f: WavesFight) -> int:
	for i in f.slot_kinds().size():
		var kind: StringName = f.slot_kinds()[i]
		if kind != &"" and not f._plays_of(kind).is_empty() and _target_point(f, i) != Vector2.INF:
			var eff := f.rules.card(kind).effect
			if eff != WavesCardData.Effect.TURN and eff != WavesCardData.Effect.BUG:
				return i
	return -1


func test_one_number_press_plays_the_card_at_the_mouse() -> void:
	var page := await _fight_page()
	var f := page.fight
	var slot := _targeted_slot(f)
	assert_gte(slot, 0, "a card with a target on the wheel")
	var hand0 := f.session.state.hand.size()
	await _mouse_to(_target_point(f, slot))
	await _key(KEY_1 + slot)
	assert_eq(f.armed, -1, "no arm step")
	assert_lt(f.session.state.hand.size(), hand0, "one press played it at the cursor")
	assert_null(page._settings_panel, "no menu opened")


func test_the_key_plays_what_the_click_would_target() -> void:
	var page := await _fight_page()
	var f := page.fight
	var slot := _targeted_slot(f)
	var at := _target_point(f, slot)
	await _mouse_to(at)
	var want := f.key_play_preview(slot)
	assert_not_null(want, "the preview names the play")
	var hit := f.spinner.hit_test(f.spinner.get_local_mouse_position())
	assert_true(want.equals(f._action_in(f._plays_of(f.slot_kinds()[slot]), hit)), "the same play a click on that spot takes")
	var shown: WavesState = f.session.preview(want)["state"]
	var before: String = shown.state_hash()
	await _key(KEY_1 + slot)
	assert_eq(f.session.state.state_hash(), before, "preview == result")


func test_a_number_key_off_every_target_plays_nothing_and_the_card_stays() -> void:
	var page := await _fight_page()
	var f := page.fight
	var slot := _targeted_slot(f)
	var kinds := f.slot_kinds()
	var hash0 := f.session.state.state_hash()
	await _mouse_to(f.hand.get_global_rect().get_center())
	await _key(KEY_1 + slot)
	await _frames(40)
	assert_eq(f.session.state.state_hash(), hash0, "nothing played: the state is unchanged")
	assert_eq(f.slot_kinds(), kinds, "the card is back in its slot")
	assert_eq(f.info_text.find("Point at"), -1, "no message")


func test_rewind_after_a_play_works_by_key() -> void:
	var page := await _fight_page()
	var f := page.fight
	var slot := _targeted_slot(f)
	var hand0 := f.session.state.hand.size()
	await _mouse_to(_target_point(f, slot))
	await _key(KEY_1 + slot)
	assert_lt(f.session.state.hand.size(), hand0)
	await _key(KEY_Z, true)
	assert_eq(f.session.state.hand.size(), hand0, "Shift+Z took the play back")


func test_rewind_with_nothing_played_says_why() -> void:
	var page := await _fight_page()
	var f := page.fight
	assert_true(f._undo_btn.disabled, "nothing played: UNDO greyed")
	await _key(KEY_Z, true)
	assert_string_contains(f.info_text, "Nothing to take back", "Shift+Z says why it did nothing")
	f._inspect_text = ""
	f.refresh()
	await _key(KEY_Z)
	assert_string_contains(f.info_text, "Nothing to take back", "Z too")
	assert_string_contains(f._rewind_btn.text, "[Shift+Z]", "the REWIND button prints its key")


func test_a_key_on_an_empty_slot_says_so() -> void:
	var page := await _fight_page()
	var f := page.fight
	var n := f.slot_kinds().size()
	assert_lt(n, 9, "the hand has fewer than nine slots")
	await _key(KEY_1 + n)
	assert_eq(f.armed, -1)
	assert_string_contains(f.info_text, "No card in slot %d" % (n + 1))
