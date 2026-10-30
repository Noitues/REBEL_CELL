extends GutTest
## Horizontal pass 18 fixes (GAP_ANALYSIS H18; v2 port S10: the wheel combat tests are gone): Reset to defaults
## keeps the pad buttons; subtitles follow the text scale.

var _text_scale_before: float = 1.0


func before_all() -> void:
	_text_scale_before = Settings.text_scale


func after_each() -> void:
	if not is_equal_approx(Settings.text_scale, _text_scale_before):
		Settings.set_text_scale(_text_scale_before)


func _frames(n: int = 3) -> void:
	for i in n:
		await get_tree().process_frame


func _has_pad(action: StringName) -> bool:
	for ev in InputMap.action_get_events(action):
		if ev is InputEventJoypadButton:
			return true
	return false


func test_reset_to_defaults_keeps_the_pad_buttons() -> void:
	Settings.reset_keybinds()
	for action in Settings.CONTROLLER_BINDS:
		if InputMap.has_action(action):
			assert_true(_has_pad(action), "%s keeps its pad button after a reset" % action)


func test_subtitles_follow_the_text_scale() -> void:
	if TestScope.deferred():
		pending(TestScope.REASON)
		return
	Settings.set_text_scale(1.0)
	var small := Dialogue.text_label.get_theme_font_size("normal_font_size")
	Settings.set_text_scale(Settings.TEXT_SCALE_MAX)
	var big := Dialogue.text_label.get_theme_font_size("normal_font_size")
	assert_eq(big, roundi(Dialogue.TEXT_FONT_SIZE * Settings.TEXT_SCALE_MAX))
	assert_true(big > small)
