extends GutTest
## FOCUS1 (designer 2026-11-19, A-219.2): "Ditch focus altogether. Keyboard triggers keybind shortcuts, and mouse is most
## if not all the interaction otherwise. No need for UI focus." The screens side of the kit's no-focus rule: no screen
## script takes focus, wires focus neighbours or walks focus, every control on the main screens takes no focus (a text
## field takes the keys a click gives it), and the keys that focus used to give are keybinds: ENTER takes the title's
## main verb, the arrows step the HQ map.

const SCREEN_DIR := "res://scripts/ui"
## The kit's own sources are art's (`test_a219_no_focus` guards them).
const SKIP_DIR := "res://scripts/ui/kit"
## The one rule that names the modes it sets.
const RULE_FILE := "res://scripts/ui/no_focus.gd"
const FOCUS_WORDS: Array[String] = ["grab_focus(", "grab_focus.call", "FOCUS_ALL", "focus_neighbor_", "focus_next", "focus_previous",
	"ui_focus_next", "ui_focus_prev"]
const TITLE := "res://scenes/menu/title_scene.tscn"
const HQ := "res://scenes/hq/hq_scene.tscn"
const B_GAME := "res://scenes/b/b_game.tscn"

var _saved_settings: Dictionary


func before_each() -> void:
	RaidModelFixture.use_resolver()  # Phase 2b: Solace is the resolver's carrier here (the HQ reads the raid model)
	AudioDirector.muted = true
	_saved_settings = Settings.to_dict()
	RunManager.scene_switching_enabled = false
	RunManager.save_slot = "gut_focus1"
	RunManager.delete_save()
	RunManager.reset()


func after_each() -> void:
	RaidModelFixture.restore()
	AudioDirector.muted = false
	RunManager.delete_save()
	RunManager.reset()
	RunManager.save_slot = RunManager.DEFAULT_SLOT
	RunManager.scene_switching_enabled = true
	Settings.from_dict(_saved_settings)
	Settings.save_settings()


func _sources(dir: String, out: Array[String]) -> void:
	if dir == SKIP_DIR:
		return
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd") and dir.path_join(f) != RULE_FILE:
			out.append(dir.path_join(f))
	for sub in DirAccess.get_directories_at(dir):
		_sources(dir.path_join(sub), out)


func test_no_screen_script_takes_or_walks_focus() -> void:
	var files: Array[String] = []
	_sources(SCREEN_DIR, files)
	assert_gt(files.size(), 50, "the screens' sources were found")
	var bad: Array[String] = []
	for p in files:
		var lines := FileAccess.get_file_as_string(p).split("\n")
		for i in lines.size():
			var code := lines[i].get_slice("#", 0)
			for w in FOCUS_WORDS:
				if code.contains(w):
					bad.append("%s:%d %s" % [p.trim_prefix("res://"), i + 1, w])
	assert_true(bad.is_empty(), "FOCUS1: no screen grabs focus: " + "\n".join(bad))


## FOCUS_NONE, a text field's FOCUS_CLICK, or FOCUS_ACCESSIBILITY (a screen reader's only; neither a click nor a key gives it).
func _takes_focus(ctl: Control) -> bool:
	if ctl.get_window() != get_tree().root:
		return false  # inside a popup's own window (an OptionButton's list): the popup's, not the screen's
	var mode := ctl.focus_mode
	return not (mode == Control.FOCUS_NONE or mode == Control.FOCUS_ACCESSIBILITY or (mode == Control.FOCUS_CLICK and ctl is LineEdit))


func _focusable(root: Node, label: String, bad: Array[String]) -> int:
	var n := 0
	for node in [root] + root.find_children("*", "Control", true, false):
		var ctl := node as Control
		if ctl == null:
			continue
		n += 1
		if _takes_focus(ctl):
			bad.append("%s: %s (%s) focus_mode %d" % [label, ctl.name, ctl.get_class(), ctl.focus_mode])
	return n


func test_every_control_on_the_title_pages_takes_no_focus() -> void:
	var title: Control = add_child_autofree(load(TITLE).instantiate())
	var bad: Array[String] = []
	var seen := 0
	for page in ["show_main", "show_slots", "show_codex", "show_stats", "show_options"]:
		title.call(page)
		await get_tree().process_frame
		seen += _focusable(title, page, bad)
	assert_gt(seen, 100, "the title's controls were walked")
	assert_true(bad.is_empty(), "FOCUS1: no title control takes focus: " + "\n".join(bad))
	assert_null(title.get_viewport().gui_get_focus_owner(), "nothing holds focus")


func test_every_control_on_the_hq_takes_no_focus() -> void:
	RunManager.new_campaign(1)
	var holder: Control = add_child_autofree(Control.new())
	holder.size = Vector2(1280, 720)
	var hq: Control = load(HQ).instantiate()
	holder.add_child(hq)
	hq.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for i in 4:
		await get_tree().process_frame
	var bad: Array[String] = []
	var seen := _focusable(hq, "hq", bad)
	assert_gt(seen, 15, "the HQ controls were walked (%d, page %s, children %d, vis %s)" % [seen, hq.get("panel_name"), hq.get_child_count(), hq.visible])
	assert_true(bad.is_empty(), "FOCUS1: no HQ control takes focus: " + "\n".join(bad))
	assert_null(hq.get_viewport().gui_get_focus_owner(), "nothing holds focus")


func test_every_control_on_the_b_screens_takes_no_focus() -> void:
	var game: BGame = add_child_autofree(load(B_GAME).instantiate())
	game.save_path = "user://gut_focus1_b.save"
	await get_tree().process_frame
	var bad: Array[String] = []
	var seen := _focusable(game, "title", bad)
	var title: Control = game.view
	title.call("press_new")
	await get_tree().process_frame
	seen += _focusable(game, "new campaign", bad)
	(title.get("seed_edit") as LineEdit).text = "7"
	title.call("confirm_new")
	for i in 3:
		await get_tree().process_frame
	seen += _focusable(game, "after the new campaign", bad)
	assert_gt(seen, 20, "the B screens' controls were walked")
	assert_true(bad.is_empty(), "FOCUS1: no B control takes focus: " + "\n".join(bad))
	assert_null(game.get_viewport().gui_get_focus_owner(), "nothing holds focus")
	if FileAccess.file_exists("user://gut_focus1_b.save"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gut_focus1_b.save"))


func test_enter_takes_the_titles_main_verb() -> void:
	var title: Control = add_child_autofree(load(TITLE).instantiate())
	await get_tree().process_frame
	var pressed: Array[int] = [0]
	for v in title.verbs:
		v.pressed.connect(func() -> void: pressed[0] += 1)
	title.press_default_verb()
	assert_eq(pressed[0], 1, "ENTER presses one verb, the first live one (a keybind, not focus)")


func test_a_plain_control_entering_the_tree_takes_no_focus() -> void:
	UiTheme.apply(add_child_autofree(Control.new()))  # installs the rule, as every screen does
	var host: Control = add_child_autofree(Control.new())
	var plain := Button.new()
	var check := CheckBox.new()
	var slider := HSlider.new()
	var field := LineEdit.new()
	for c in [plain, check, slider, field]:
		assert_eq((c as Control).focus_mode, Control.FOCUS_ALL, "%s: Godot's own default takes focus" % c.get_class())
		host.add_child(c)
	assert_eq(plain.focus_mode, Control.FOCUS_NONE, "a Button takes none")
	assert_eq(check.focus_mode, Control.FOCUS_NONE, "a CheckBox takes none")
	assert_eq(slider.focus_mode, Control.FOCUS_NONE, "a Slider takes none")
	assert_eq(field.focus_mode, Control.FOCUS_CLICK, "a text field takes the keys a click gives it")
