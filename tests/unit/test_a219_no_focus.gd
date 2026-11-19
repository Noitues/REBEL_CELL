extends GutTest
## A-219.2 (user ruling): "Ditch focus altogether. Keyboard triggers keybind shortcuts, and mouse is most if not all the
## interaction otherwise. No need for UI focus." The kit's controls take no focus and draw no focus look: every kit
## Control script, instantiated and in the tree, has no descendant that can take focus (a text field takes the keys a
## click gives it: FOCUS_CLICK); the theme's focus boxes are empty and its focus colours are the rest colours; the kit
## sources never grab, test or watch focus.

const KIT_DIRS: Array[String] = ["res://scripts/ui/kit"]
## Art files outside the kit folder that drew their own focus before A-219.
const ART_FILES: Array[String] = ["res://scripts/ui/fx/card_face.gd", "res://scripts/ui/hq_run/central_server_gate.gd",
	"res://scripts/ui/campaign_end/vinyl_button.gd"]
## Kit scripts not instantiated bare, with why (a class that needs its caller's data or a running screen to build).
const SKIP: Dictionary = {
	"res://scripts/ui/kit/codex_holo_card.gd": "needs a corporation id (its defaults look up '')",
	"res://scripts/ui/kit/forecast_chip.gd": "builds its words only with its caller's forecast",
	"res://scripts/ui/kit/heat_terminal.gd": "needs the campaign's Heat bands",
}
## Source words that mean a control takes, tests or watches focus.
const FOCUS_WORDS: Array[String] = ["FOCUS_ALL", "grab_focus(", "grab_focus.call", "has_focus()", "focus_entered", "focus_exited",
	"StyleBoxBrackets", "KitState.FOCUS"]


func _sources() -> Array[String]:
	var out: Array[String] = []
	for d in KIT_DIRS:
		_walk(d, out)
	out.append_array(ART_FILES)
	return out


func _walk(dir: String, out: Array[String]) -> void:
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	for sub in DirAccess.get_directories_at(dir):
		_walk(dir.path_join(sub), out)


func test_kit_sources_never_take_or_watch_focus() -> void:
	var bad: Array[String] = []
	for p in _sources():
		var lines := FileAccess.get_file_as_string(p).split("\n")
		for i in lines.size():
			var code := lines[i].get_slice("#", 0)
			for w in FOCUS_WORDS:
				if code.contains(w):
					bad.append("%s:%d %s" % [p.trim_prefix("res://"), i + 1, w])
			if code.contains("FOCUS_CLICK") and not (code.contains("search.") or code.contains("field.")):
				bad.append("%s:%d FOCUS_CLICK off a text field" % [p.trim_prefix("res://"), i + 1])
	assert_eq(bad, [] as Array[String], "A-219: no focus in the kit")


func test_theme_focus_looks_like_rest() -> void:
	var t := UiTheme.build(1.0)
	for kind in UiTheme.FOCUS_BOX_TYPES:
		if t.has_stylebox(&"focus", kind):
			assert_true(t.get_stylebox(&"focus", kind) is StyleBoxEmpty, "%s: an empty focus box" % kind)
		if t.has_color(&"font_focus_color", kind) and t.has_color(&"font_color", kind):
			assert_eq(t.get_color(&"font_focus_color", kind), t.get_color(&"font_color", kind), "%s: focus words as at rest" % kind)
	assert_true(t.get_stylebox(&"tab_focus", &"TabBar") is StyleBoxEmpty, "tabs: an empty focus box")
	assert_false(KitState.ALL.has(&"focus"), "no focus state")


func test_glass_chips_have_no_focus_box() -> void:
	var b := Button.new()
	add_child_autofree(b)
	GlassPanel.style_chip(b, Palette.CELL_ACID)
	assert_true(b.get_theme_stylebox(&"focus") is StyleBoxEmpty, "a glass chip draws no focus edge")


## Every kit Control script whose constructor needs no arguments, built and put in the tree: nothing under it can take
## focus (a text field only by a click).
func test_every_kit_control_takes_no_focus() -> void:
	var host := Control.new()
	host.size = Vector2(1280, 720)
	add_child_autofree(host)
	UiTheme.apply(host)
	var made := 0
	var bad: Array[String] = []
	for p in _sources():
		if SKIP.has(p) or not p.begins_with("res://scripts/ui/kit"):
			continue
		var s := load(p) as GDScript
		if s == null or not s.can_instantiate() or not _is_control(s) or _needs_args(s):
			continue
		var c: Control = s.new()
		host.add_child(c)
		made += 1
		for n in [c] + c.find_children("*", "Control", true, false):
			var ctl := n as Control
			var mode := ctl.focus_mode
			if _ok(ctl):
				continue
			bad.append("%s: %s (%s) focus_mode %d" % [p.get_file(), ctl.name, ctl.get_class(), mode])
	await wait_physics_frames(2)
	for c in host.get_children():
		for n in [c] + c.find_children("*", "Control", true, false):
			var ctl := n as Control
			if not _ok(ctl):
				bad.append("after _ready: %s (%s) focus_mode %d" % [ctl.name, ctl.get_class(), ctl.focus_mode])
	assert_gt(made, 20, "the kit's controls were built")
	for b in bad:
		fail_test("A-219: takes focus: " + b)


## No keyboard or mouse focus on the screen: FOCUS_NONE, a text field's FOCUS_CLICK, or FOCUS_ACCESSIBILITY (a screen reader's only:
## the engine's default for text; neither a click nor a key gives it).
func _ok(ctl: Control) -> bool:
	if ctl.get_window() != get_tree().root:
		return true  # inside a popup's own window (an OptionButton's list): the popup's, not the screen's
	var mode := ctl.focus_mode
	return mode == Control.FOCUS_NONE or mode == Control.FOCUS_ACCESSIBILITY or (mode == Control.FOCUS_CLICK and ctl is LineEdit)


func _is_control(s: GDScript) -> bool:
	var base := s.get_instance_base_type()
	return ClassDB.is_parent_class(base, &"Control")


func _needs_args(s: GDScript) -> bool:
	for m in s.get_script_method_list():
		if m["name"] == "_init":
			return (m["args"] as Array).size() > (m["default_args"] as Array).size()
	return false
