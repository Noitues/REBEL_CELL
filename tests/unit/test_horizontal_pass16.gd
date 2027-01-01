extends GutTest
## Horizontal pass 16 fixes (GAP_ANALYSIS H16): arrow keys can be rebound; Esc in the pause-menu Codex returns to
## the menu. (v2 port S10: the wheel Mirror / Shunt / fixed-boss and combat-pause tests are removed.)

var _text_scale_before: float = 1.0


func before_all() -> void:
	_text_scale_before = Settings.text_scale


func after_each() -> void:
	if not is_equal_approx(Settings.text_scale, _text_scale_before):
		Settings.set_text_scale(_text_scale_before)


func _frames(n: int = 3) -> void:
	for i in n:
		await get_tree().process_frame


func test_arrow_keys_can_be_rebound() -> void:
	var snap := Settings.snapshot()  # ANIM-R6 D9: rebinding back left the key saved as a keybind
	var panel := SettingsPanel.new()
	add_child_autofree(panel)
	panel.show_section("Controls")
	await _frames()
	panel.begin_rebind(&"nudge_left")
	var down := InputEventKey.new()
	down.keycode = KEY_LEFT
	down.physical_keycode = KEY_LEFT
	down.pressed = true
	get_viewport().push_input(down)
	await _frames()
	assert_eq(Settings.key_for(&"nudge_left"), KEY_LEFT, "Left is the new nudge -1")
	assert_eq(panel.rebinding, &"", "the rebind finished")
	Settings.restore(snap)


func test_esc_in_the_codex_returns_to_the_menu() -> void:
	var menu := PauseMenu.new()
	add_child_autofree(menu)
	var resumed := []
	menu.resumed.connect(func() -> void: resumed.append(true))
	menu.show_codex()
	await _frames()
	var esc := InputEventAction.new()
	esc.action = &"ui_cancel"
	esc.pressed = true
	menu._unhandled_input(esc)
	assert_null(menu.codex_note, "the Codex closed")
	assert_eq(resumed.size(), 0, "the menu stays open")
