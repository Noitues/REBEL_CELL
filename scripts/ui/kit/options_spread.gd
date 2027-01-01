class_name OptionsSpread
extends PauseSpread
## OPTIONS as a spread of the notebook: the settings the campaign reads (SettingsPanel's B_ lists, the title's own), all on one look. A press counts
## at once and is saved with the player's profile.

const ON_OFF: PackedStringArray = ["ON", "OFF"]
## Settings.window_mode: 0, 1, 2.
const MODES: PackedStringArray = ["Window", "Full", "No border"]

## The rows by the setting they change.
var rows: Dictionary = {}
var _follow: Array[Callable] = []


func _init() -> void:
	super()
	var left := book.left_page
	var right := book.right_page
	head(left, "OPTIONS", BRosterBook.PAGE_PAD, look.head_px)
	var at := look.options_rows
	var sizes := PackedStringArray()
	for r in Settings.RESOLUTIONS:
		sizes.append("%dp" % r.y)
	at = _choice(left, at, "Screen", &"window_mode", MODES, range(MODES.size()))
	at = _choice(left, at, "Window size", &"resolution", sizes, Settings.RESOLUTIONS)
	at = _choice(left, at, "V-sync", &"vsync", ON_OFF, [true, false])
	at = _choice(left, at, "Smooth edges", &"smooth_edges", PackedStringArray(SettingsPanel.EDGES_WORDS), Settings.SMOOTH_EDGES)
	at = _choice(left, at, "3D picture", &"picture_3d", PackedStringArray(SettingsPanel.PICTURE_WORDS), Settings.PICTURE_3D)
	at = _choice(left, at, "Frame rate", &"show_fps", ON_OFF, [true, false])
	head(left, "SOUND", Vector2(BRosterBook.PAGE_PAD.x, at.y + look.options_gap), look.head_px)
	at.y += look.options_gap + look.options_rows.y - BRosterBook.PAGE_PAD.y
	for row in [["All of it", &"master_volume"], ["Music", &"music_volume"], ["Effects", &"sfx_volume"]]:
		at = _volume(left, at, row[0], row[1])
	head(right, "CALMER", Vector2(look.leave_at.x, BRosterBook.PAGE_PAD.y), look.head_px)
	at = Vector2(look.leave_at.x, look.options_rows.y)
	at = _choice(right, at, "Fewer effects", &"reduce_effects", ON_OFF, [true, false], "no scanlines, no flicker, nothing distorted")
	at = _choice(right, at, "Less motion", &"reduce_motion", ON_OFF, [true, false], "the camera stays, pages fade")
	at = _choice(right, at, "Flashes held", &"flash_limiter", ON_OFF, [true, false], "three in a second at most")
	head(right, "KEYS", Vector2(look.leave_at.x, look.keys_y), look.head_px)
	for i in SettingsPanel.B_KEYS.size():
		var y := look.keys_y + look.options_rows.y - BRosterBook.PAGE_PAD.y + look.keys_step * i
		pen(right, String(SettingsPanel.B_KEYS[i][0]), Vector2(look.leave_at.x, y), look.keys_px)
		pen(right, String(SettingsPanel.B_KEYS[i][1]), Vector2(look.leave_at.x + look.keys_x, y), look.keys_px).add_theme_color_override(&"font_color", look.key_ink)
	var again := sticker(right, "ResetDefaults", "RESET ALL", look.back_px, look.reset_at)
	(again.get_node(KeyBind.HINT_NAME) as Label).text = ""
	UiTip.note(again, SettingsPanel.RESET_TIP)
	again.pressed.connect(reset_all)
	Settings.changed.connect(read_again)


## Every setting of the spread back to its default (the Settings script's own values).
func reset_all() -> void:
	var defaults: Node = (Settings.get_script() as GDScript).new()
	for part: Array in SettingsPanel.B_RESETS.values():
		for pair: Array in part:
			Settings.call(StringName(pair[1]), defaults.get(StringName(pair[0])))
	defaults.free()
	read_again()


## The rows show what counts now.
func read_again() -> void:
	for f in _follow:
		f.call()


func _choice(page: Control, at: Vector2, words: String, setting: StringName, answers: PackedStringArray, values: Array, aside := "") -> Vector2:
	var name_ := pen(page, words, at, look.options_px)
	name_.position.y += (look.choice_h - name_.size.y) * 0.5
	var row := PenChoice.new(answers, values.find(Settings.get(setting)), page.size.x - at.x)
	row.position = at
	row.picked.connect(func(i: int) -> void: Settings.call(StringName("set_" + setting), values[i]))
	page.add_child(row)
	rows[setting] = row
	_follow.append(func() -> void: row.chosen = values.find(Settings.get(setting)))
	if aside == "":
		return at + Vector2(0, look.options_step)
	pen(page, aside, at + Vector2(0, look.choice_h), look.keys_px)
	return at + Vector2(0, look.options_step + look.options_aside)


func _volume(page: Control, at: Vector2, words: String, setting: StringName) -> Vector2:
	var name_ := pen(page, words, at, look.options_px)
	name_.position.y += (look.choice_h - name_.size.y) * 0.5
	var row := PenSlider.new(float(Settings.get(setting)), page.size.x - at.x)
	row.position = at
	row.changed.connect(func(v: float) -> void: Settings.call(StringName("set_" + setting), v))
	page.add_child(row)
	rows[setting] = row
	_follow.append(func() -> void: row.value = float(Settings.get(setting)))
	return at + Vector2(0, look.options_step)
