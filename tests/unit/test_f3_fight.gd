extends GutTest
## F3 (PB-V2-004 fight bugs): every number on the end-turn rows and readouts matches the state it claims (B1), the soak / SET rows
## take a click (B4), the armed END TURN says so at the button (C4), Esc puts an armed card back (B10), a number key's card is the
## highlighted one (B11), a greyed UNDO says why (C5), the soak list and the lethal banner fit on screen (C7), the result bar names
## the fight's end (B8). The motion tester's burst starts with the motion (M1-M3: the bridge's `do_now`).

const NETRUN := "res://scenes/netrun_map/netrun_scene.tscn"
const WAVES := "res://scenes/waves/waves_scene.tscn"
const SCREEN := Vector2(1280, 720)
const TURN_CAP := 8

var _win_size: Vector2i
var _gut_layer: CanvasLayer
var _gut_layer_was: bool = true


func before_all() -> void:
	await StrayScene.clear(get_tree())


func before_each() -> void:
	AudioDirector.muted = true
	RunManager.save_slot = "gut_f3_fight"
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


func _key(keycode: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = keycode
		e.physical_keycode = keycode
		e.pressed = down
		Input.parse_input_event(e)
		Input.flush_buffered_events()
		await _frames(2)


func test_hp_path_words() -> void:
	assert_eq(WavesFight.hp_path(30, [4, 3]), "run HP 30 -> 26 -> 23")
	assert_eq(WavesFight.hp_path(15, [0, 0]), "run HP 15 -> 15 -> 15", "a turn that costs nothing still names the HP it leaves")


## B1: the HP a row names is the HP the fight is at after that END TURN; the bar shows the same number.
func test_rows_name_the_hp_the_turn_leaves() -> void:
	var page := await _fight_page()
	var f := page.fight
	for turn in TURN_CAP:
		if f.session.is_over():
			break
		f.motion.complete_motion()
		var hp := f.session.state.run_hp
		var rows := f._end_list.get_children()
		assert_gt(rows.size(), 0, "turn %d lists END TURN rows" % turn)
		var ends := f.session.end_previews()
		for i in mini(rows.size(), ends.size()):
			var pv: Dictionary = ends[i]["preview"]
			var want := WavesFight.hp_step(hp, int(pv["run_hp_lost"]))
			assert_string_contains((rows[i] as Button).text, want, "turn %d row %d" % [turn, i])
		var chosen := f._chosen_end()
		var after := WavesFight.hp_after(hp, int(f.session.preview(chosen)["run_hp_lost"]))
		if f.lethal_banner_text() != "":
			f.end_turn()
		f.end_turn()
		f.motion.complete_motion()
		if not f.session.is_over():
			assert_eq(f.session.state.run_hp, after, "turn %d: the row's HP is what the fight is at" % turn)
			assert_string_contains(f.hud.bar_text(), "RUN HP %d" % after, "turn %d: the bar says the same" % turn)
	assert_eq(f.previews_checked > 0, true)
	assert_eq(f.preview_mismatches, 0, "preview == result")


## B4: pressing a soak / SET row picks it (and a press on the picked one keeps it).
func test_rows_take_a_press() -> void:
	var page := await _fight_page()
	var f := page.fight
	var n := f._end_list.get_child_count()
	assert_gt(n, 1)
	for i in n:
		var rows := f._end_list.get_children()
		assert_eq(rows.size(), n, "the list keeps its rows")
		var b := rows[i] as Button
		b.pressed.emit()
		await _frames(2)
		var want: WavesAction = f.session.end_previews()[i]["action"]
		var got := f._chosen_end()
		assert_true(got.equals(want), "row %d is the chosen END TURN" % i)
		assert_true((f._end_list.get_child(i) as Button).text.begins_with("> "), "row %d carries the mark" % i)


## B11: the highlighted card is the armed one, for every number key.
func test_number_key_highlights_its_card() -> void:
	var page := await _fight_page()
	var f := page.fight
	for slot in f.slot_kinds().size():
		f.disarm()
		f.press_slot(slot)
		await _frames(2)
		for i in f.hand.get_child_count():
			var b := f.hand.get_child(i) as Button
			if b != null:
				assert_eq(b.button_pressed, i == f.armed, "slot %d armed: card %d highlight" % [slot, i])


## B10: Esc puts the armed card back first; the next Esc opens the pause menu.
func test_escape_puts_the_card_back_first() -> void:
	var page := await _fight_page()
	var f := page.fight
	f.press_slot(0)
	assert_true(f.armed >= 0 or f.slot_kinds()[0] == &"")
	await _key(KEY_ESCAPE)
	assert_eq(f.armed, -1, "Esc disarms")
	assert_null(page._settings_panel, "and opens no menu")
	await _key(KEY_ESCAPE)
	assert_not_null(page._settings_panel, "the next Esc opens the pause menu")


## C4 / C5: a losing END TURN asks, and the button says it is waiting; a greyed UNDO says why.
func test_lethal_end_turn_marks_the_button() -> void:
	var page := await _fight_page()
	var f := page.fight
	assert_true(f._undo_btn.disabled)
	assert_ne(f._undo_btn.tooltip_text, "", "UNDO says why it is greyed")
	assert_ne(f._rewind_btn.tooltip_text, "", "REWIND says why it is greyed")
	f.session.state.run_hp = 1
	f.refresh()
	for i in TURN_CAP:
		if f.lethal_banner_text() != "":
			break
		f.end_turn()
		f.motion.complete_motion()
		f.session.state.run_hp = 1
		f.refresh()
	assert_ne(f.lethal_banner_text(), "", "a lethal END TURN is on")
	assert_false(f._end_btn.text.contains("CONFIRM"))
	assert_false(f.end_turn(), "the first press only asks")
	assert_string_contains(f._end_btn.text, "CONFIRM", "the button itself says it is waiting for the second press")


## C7: the soak list ends above the END TURN row and the lethal banner fits under it on the screen.
func test_lethal_banner_fits() -> void:
	var page := await _fight_page()
	var f := page.fight
	assert_true(f._end_scroll.position.y + f._end_scroll.size.y <= WavesFight.END_ROW_Y)
	assert_true(WavesFight.LETHAL_BANNER.position.y >= WavesFight.END_ROW_Y + 40.0, "the banner sits under the buttons")
	assert_true(WavesFight.LETHAL_BANNER.end.y <= WavesFight.SIZE_PX.y, "and ends inside the fight's rect")


## B8: the bar's result word cannot be read as part of the turn.
func test_result_status_words() -> void:
	var page := await _fight_page()
	var f := page.fight
	f.session.state.run_hp = 0
	f.session.state.done = true
	var text := f.hud.bar_text()
	assert_string_contains(text, "FIGHT LOST", "the status is FIGHT LOST, not a bare LOST after TURN")


# ---- F4 (PB-V2-005): the preview's words ------------------------------------------------------------------------------

## B1: an HP step is in the HUD's numbers and never below 0 (an overkill reads "HP 1 -> 0 (-1)", not "-13").
func test_hp_step_words() -> void:
	assert_eq(WavesFight.hp_step(11, 0), "HP 11 -> 11")
	assert_eq(WavesFight.hp_step(11, 1), "HP 11 -> 10 (-1)")
	assert_eq(WavesFight.hp_step(1, 13), "HP 1 -> 0 (-1)", "the loss is capped at the HP there was")
	assert_eq(WavesFight.hp_after(3, 99), 0)


## B1: the bar never shows a negative run HP, and after the last END TURN it names the turn that was played.
func test_bar_after_a_lethal_end_turn() -> void:
	var page := await _fight_page()
	var f := page.fight
	var played := f.session.state.turn
	f.session.state.run_hp = 1
	f.session.state.turn = played + 3
	f.refresh()
	assert_string_contains(f.hud.bar_text(), "TURN %d" % (played + 3), "mid-fight the bar names the turn being played")
	f.session.state.run_hp = -3
	f.session.state.done = true
	var text := f.hud.bar_text()
	assert_string_contains(text, "RUN HP 0", "no negative HP on the bar")
	assert_string_contains(text, "TURN %d" % (played + 2), "the turn played, not the one after it")


## B1: a lethal row names the HP the player is left with, and the next-turn line is not there when the fight ends.
func test_lethal_rows_end_on_zero() -> void:
	var page := await _fight_page()
	var f := page.fight
	f.session.state.run_hp = 1
	f.refresh()
	var rows := f._end_list.get_children()
	var ends := f.session.end_previews()
	assert_eq(rows.size(), mini(ends.size(), WavesFight.LIST_CAP), "every END TURN option is a row, none dropped")
	for r in rows:
		assert_false((r as Button).text.contains("-13"), "no overkill figure")
		assert_false((r as Button).text.contains("-> -"), "no HP below 0")


## B6: Esc puts back a card that is ARMED. A number key pressed twice PLAYS the card (the second press), so the next Esc
## has nothing to put back and opens the pause menu: the tester's "Esc with a card armed" was this case.
func test_escape_after_a_double_press_is_the_pause_menu() -> void:
	var page := await _fight_page()
	var f := page.fight
	f.press_slot(0)
	if f.armed < 0:
		pending("slot 0 empty")
		return
	var hand_before := f.session.state.hand.size()
	f.press_slot(0)
	assert_eq(f.armed, -1, "the second press played the card")
	assert_lt(f.session.state.hand.size(), hand_before, "so it left the hand")
	await _key(KEY_ESCAPE)
	assert_not_null(page._settings_panel, "nothing armed: Esc is the pause menu")
