extends GutTest
## Horizontal pass 17 fixes (GAP_ANALYSIS H17): the pause menu blocks the mouse over the
## whole screen; rebinding refuses reserved keys and keys another action holds
## (v2 port S10: the wheel Shunt tests are gone).

func _frames(n: int = 3) -> void:
	for i in n:
		await get_tree().process_frame


func test_the_pause_menu_backdrop_covers_the_screen_and_eats_clicks() -> void:
	var menu := PauseMenu.new()
	menu.position = Vector2(200, 100)
	add_child_autofree(menu)
	await _frames()
	var backdrop: ColorRect = menu.get_node("Backdrop")
	assert_eq(backdrop.mouse_filter, Control.MOUSE_FILTER_STOP)
	assert_eq(backdrop.get_index(), 0, "drawn behind the menu")
	assert_true(backdrop.get_global_rect().encloses(get_viewport().get_visible_rect()), "covers the whole screen")


func test_rebinding_refuses_card_keys_and_keys_in_use() -> void:
	assert_string_contains(Settings.bind_error(&"end_turn", KEY_1), "reserved")
	var nudge := Settings.key_for(&"nudge_left")
	assert_string_contains(Settings.bind_error(&"end_turn", nudge), "used by")
	assert_eq(Settings.bind_error(&"nudge_left", nudge), "", "its own key is fine")
	var panel := SettingsPanel.new()
	add_child_autofree(panel)
	panel.show_section("Controls")
	await _frames()
	var before := Settings.key_for(&"end_turn")
	panel.begin_rebind(&"end_turn")
	var one := InputEventKey.new()
	one.physical_keycode = KEY_1
	one.pressed = true
	assert_true(panel.handle_key(one))
	assert_eq(Settings.key_for(&"end_turn"), before, "the card key was refused")
	assert_eq(panel.rebinding, &"end_turn", "still waiting for another key")
	var esc := InputEventKey.new()
	esc.physical_keycode = KEY_ESCAPE
	esc.pressed = true
	panel.handle_key(esc)
