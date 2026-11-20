extends GutTest
## Horizontal pass 5 fixes (GAP_ANALYSIS H5), driven through the viewport like real input:
## dialogs give focus back, Esc leaves the share-code field. v2 port S10: the three tests that
## drove the wheel combat scene are gone.



func _frames(n: int = 2) -> void:
	for i in n:
		await get_tree().process_frame


func _key(keycode: Key, shift: bool = false) -> void:
	var down := InputEventKey.new()
	down.keycode = keycode
	down.physical_keycode = keycode
	down.shift_pressed = shift
	down.pressed = true
	get_viewport().push_input(down)
	var up := down.duplicate() as InputEventKey
	up.pressed = false
	get_viewport().push_input(up)

func _end() -> void:
	RunManager.delete_save()
	DirAccess.remove_absolute(RunManager.profile_path())
	RunManager.save_slot = RunManager.DEFAULT_SLOT
	RunManager.reset()
	RunManager.scene_switching_enabled = true

func test_a_closed_confirm_dialog_gives_focus_back() -> void:
	pending(TestScope.NO_FOCUS_REASON)  # FOCUS1: pins UI focus
	return
	var opener := Button.new()
	opener.text = "Quit"
	add_child_autofree(opener)
	pass  # FOCUS1: no UI focus (was: opener.grab_focus())
	await _frames()
	var d := ConfirmDialog.new("Really?")
	add_child(d)
	await _frames()
	d.no_button.pressed.emit()
	await _frames(2)
	assert_eq(get_viewport().gui_get_focus_owner(), opener)


func test_esc_leaves_the_share_code_field() -> void:
	RunManager.save_slot = "gut_test_code_esc"
	RunManager.scene_switching_enabled = false
	RunManager.delete_save()
	RunManager.reset()
	var hq: Control = add_child_autofree(load("res://scenes/hq/hq_scene.tscn").instantiate())
	hq.show_start()
	await _frames()
	# Parity NEWC-03: the share code row folds under its toggle; open it first.
	(hq.find_child("CodesToggle", true, false) as Button).pressed.emit()
	await _frames()
	var field := hq.find_child("CodeEdit", true, false) as LineEdit
	field.grab_focus()
	await _frames()
	_key(KEY_ESCAPE)
	await _frames(2)
	assert_ne(get_viewport().gui_get_focus_owner(), field, "Esc released the field")
	_end()
