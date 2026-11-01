extends GutTest
## D1 (A1 click coverage, 2026-10-31): three controls took a real click and showed nothing. The setup screen's ICE "-" stepper
## chip at its minimum now reads as disabled; the campaign end's MORE BELOW tag scrolls the story view (and the bridge sees the
## scroll); the pause menu's copy button says COPIED and really copies.

const SCREEN := Rect2(0, 0, 1280, 720)

var _clip: Array = []
var _writer_was: Callable
var _scale: float
var _win_size: Vector2i
var _gut_layer: CanvasLayer
var _gut_layer_was: bool = true


func before_all() -> void:
	await StrayScene.clear(get_tree())


func before_each() -> void:
	_scale = Settings.text_scale
	_writer_was = CodeField.clipboard_writer
	_clip = []
	CodeField.clipboard_writer = func(t: String) -> void: _clip.append(t)
	AudioDirector.muted = true
	RunManager.save_slot = "gut_d1_dead"
	RunManager.scene_switching_enabled = false
	RunManager.delete_save()
	RunManager.reset()
	_win_size = get_window().size
	get_window().size = Vector2i(SCREEN.size)
	_gut_layer = get_tree().root.find_child("GutLayer", true, false) as CanvasLayer
	if _gut_layer != null:
		_gut_layer_was = _gut_layer.visible
		_gut_layer.visible = false


func after_each() -> void:
	get_window().size = _win_size
	if _gut_layer != null and is_instance_valid(_gut_layer):
		_gut_layer.visible = _gut_layer_was
	CodeField.clipboard_writer = _writer_was
	if not is_equal_approx(Settings.text_scale, _scale):
		Settings.set_text_scale(_scale)
	AudioDirector.muted = false
	RunManager.delete_save()
	DirAccess.remove_absolute(RunManager.profile_path())
	RunManager.save_slot = RunManager.DEFAULT_SLOT
	RunManager.reset()
	RunManager.scene_switching_enabled = true


func _frames(n: int = 3) -> void:
	for i in n:
		await get_tree().process_frame


## A real pointer click at the middle of `c`: the move first (the GUI hovers), then press and release.
func _click(c: Control) -> void:
	var at := c.get_global_rect().get_center()
	var m := InputEventMouseMotion.new()
	m.position = at
	m.global_position = at
	Input.parse_input_event(m)
	Input.flush_buffered_events()
	await _frames(2)
	for down in [true, false]:
		var b := InputEventMouseButton.new()
		b.button_index = MOUSE_BUTTON_LEFT
		b.pressed = down
		b.position = at
		b.global_position = at
		b.button_mask = 1 if down else 0
		Input.parse_input_event(b)
		Input.flush_buffered_events()
		await _frames(2)


func test_the_ice_stepper_chip_at_its_end_reads_as_disabled() -> void:
	var spin := SpinBox.new()
	spin.min_value = 0
	spin.max_value = 3
	var holder: Control = add_child_autofree(Control.new())
	holder.size = SCREEN.size
	var st := ValueStepper.new(spin, "Ice")
	holder.add_child(st)
	await _frames(2)
	assert_true(st.down.disabled, "at 0 the - chip is disabled (the bridge lists it so)")
	assert_false(st.up.disabled)
	await _click(st.up)
	assert_eq(int(spin.value), 1, "a real click on + steps")
	assert_false(st.down.disabled, "off the minimum - is live")
	await _click(st.down)
	assert_eq(int(spin.value), 0, "a real click on - steps back")
	assert_true(st.down.disabled)
	spin.value = 3
	assert_true(st.up.disabled, "at the cap + is disabled")
	spin.max_value = 5
	assert_false(st.up.disabled, "a corporation with a taller ladder frees it")


func test_the_copy_button_says_copied_and_copies() -> void:
	var f := CodeField.new("ABC-123", true, "Copy")
	var holder: Control = add_child_autofree(Control.new())
	holder.size = SCREEN.size
	holder.add_child(f)
	await _frames(2)
	assert_false(f.says_copied())
	await _click(f.copy_button)
	assert_eq(_clip, ["ABC-123"], "the code went to the clipboard")
	assert_true(f.says_copied(), "the button says COPIED")
	assert_eq(f.copy_button.text, tr("COPIED"))
	await BoundedWait.until(get_tree(), func() -> bool: return not f.says_copied(), CodeField.COPIED_SECONDS + 2.0)
	assert_false(f.says_copied(), "and goes back to the icon")


func test_the_dossier_more_below_tag_scrolls_the_story_on_a_real_click() -> void:
	RunManager.new_campaign(1)
	var c := RunManager.campaign
	c.outcome = CampaignState.Outcome.WON
	c.story_beats_revealed = 99
	var beats: Array[Dictionary] = []
	for b in CampaignRules.revealed_beats(c, RunManager.corporation):
		beats.append({"title": TextDb.t(b, "title"), "text": TextDb.t(b, "text")})
	var facts := DossierFacts.build(c, RunManager.corporation, RunManager.profile, RunManager.config(), func(id: StringName) -> String: return String(id),
		func(id: StringName) -> String: return String(id), beats, 3)
	var d: AuditDossier = add_child_autofree(AuditDossier.new(facts))
	d.size = SCREEN.size
	await _frames(6)
	var hint := d.story_hint
	assert_true(hint.visible, "the story overflows: MORE BELOW shows")
	var before := d.story_view.scroll_vertical
	await _click(hint)
	assert_gt(d.story_view.scroll_vertical, before, "a real click on MORE BELOW scrolls the view down")


func test_the_bridge_sees_a_scroll_as_a_reaction() -> void:
	var holder: Control = add_child_autofree(Control.new())
	holder.size = SCREEN.size
	var sc := ScrollContainer.new()
	sc.name = "Pager"
	sc.custom_minimum_size = Vector2(300, 100)
	var tall := Control.new()
	tall.custom_minimum_size = Vector2(300, 900)
	sc.add_child(tall)
	holder.add_child(sc)
	var bridge: PlaytestBridge = add_child_autofree(PlaytestBridge.new())
	await _frames(3)
	bridge.scan()
	var before := bridge._screen_sig
	sc.scroll_vertical = 200
	bridge.scan()
	assert_ne(bridge._screen_sig, before, "a scrolled view changes the screen's signature")
