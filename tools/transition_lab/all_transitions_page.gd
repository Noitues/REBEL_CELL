class_name AllTransitionsPage
extends CanvasLayer
## The list of `AllTransitions`: the groups on the left, the entries of one on the right, and the keys' line while a last picture stands.
## A plain tool page; shows what it is told and says what was chosen.

signal chosen(id: String)

const LAYER := 125
const EDGE := 32.0
const LEFT := 330.0
const ROW := 50.0
const PX := 18
const SMALL := 15
const KEYS := "1 to 0 or click: play     UP and DOWN: group     then SPACE: again     F: its other version     ESC: this list"
const STATE_COLOR := {"game": Palette.CELL_ACID, "lab": Palette.NET_CYAN, "missing": Palette.CELL_PINK}

var group := 0
var _list: TransitionList
var _ground := ColorRect.new()
var _left := VBoxContainer.new()
var _right := VBoxContainer.new()
var _line := Label.new()


func _init() -> void:
	layer = LAYER
	process_mode = PROCESS_MODE_ALWAYS
	_ground.color = Palette.NET_BG_OUTER
	add_child(_ground)
	_ground.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for c: Control in [_left, _right]:
		_ground.add_child(c)
		c.position = Vector2(EDGE if c == _left else EDGE + LEFT, EDGE)
	_left.add_theme_constant_override(&"separation", 0)
	_right.add_theme_constant_override(&"separation", 0)
	_write(_line, KEYS, SMALL, Palette.TEXT_MID)
	_line.add_theme_color_override(&"font_outline_color", Palette.INK)
	_line.add_theme_constant_override(&"outline_size", 8)
	add_child(_line)
	_line.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 16)
	_line.position.x = EDGE


## Shows `list`, its first group open.
func fill(list: TransitionList) -> void:
	_list = list
	turn_to(0)


## Opens group `i`, round the end.
func turn_to(i: int) -> void:
	group = posmod(i, _list.groups.size())
	_empty(_left)
	_empty(_right)
	for n in _list.groups.size():
		var b := _button(_left, String(_list.groups[n]["name"]), LEFT - EDGE, Palette.TEXT_HI if n == group else Palette.TEXT_LO)
		b.pressed.connect(turn_to.bind(n))
	var entries: Array = _list.groups[group]["entries"]
	for n in entries.size():
		_row(entries[n], (n + 1) % 10)


## A key pressed over the list; true when it was one of its own.
func key(code: Key) -> bool:
	match code:
		KEY_UP:
			turn_to(group - 1)
		KEY_DOWN:
			turn_to(group + 1)
		_:
			var n := posmod(int(code) - KEY_0 - 1, 10) if code >= KEY_0 and code <= KEY_9 else -1
			var entries: Array = _list.groups[group]["entries"]
			if n < 0 or n >= entries.size() or (entries[n]["versions"] as Array).is_empty():
				return false
			chosen.emit(String(entries[n]["id"]))
	return true


func show_list() -> void:
	visible = true
	_ground.show()
	_line.text = KEYS


func hide_all() -> void:
	visible = false


## Over the last picture of version `at` of `e`: what it was, and the keys.
func say_keys(e: Dictionary, at: int) -> void:
	visible = true
	_ground.hide()
	var all: Array = e["versions"]
	var other := "     F: %s" % all[(at + 1) % all.size()]["name"] if all.size() > 1 else ""
	_line.text = "%s  %s (%s)     SPACE: again%s     ESC: the list" % [e["id"], e["name"], all[at]["name"], other]


func _row(e: Dictionary, number: int) -> void:
	var versions: Array = e["versions"]
	var able := not versions.is_empty()
	var b := _button(_right, "%s   %s   %s" % [number if able else " ", String(e["id"]).rpad(4), e["name"]], 1280.0 - LEFT - EDGE * 2.0, Palette.TEXT_HI if able else Palette.TEXT_LO)
	b.disabled = not able
	b.pressed.connect(func() -> void: chosen.emit(String(e["id"])))
	var state := Label.new()
	_write(state, TransitionList.STATES[e["state"]], SMALL, STATE_COLOR[e["state"]])
	b.add_child(state)
	state.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 4)
	var says: PackedStringArray = []
	if versions.size() > 1:
		says.append(", ".join(versions.map(func(v: Dictionary) -> String: return v["name"])))
	if e["note"] != "":
		says.append(e["note"])
	var under := Label.new()
	_write(under, "; ".join(says), SMALL, Palette.TEXT_MID)
	b.add_child(under)
	under.position = Vector2(115, 23)


func _button(into: Control, text: String, wide: float, color: Color) -> Button:
	var b := Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(wide, ROW)
	for state: StringName in [&"normal", &"hover", &"pressed", &"disabled"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Palette.NET_BG_INNER if state == &"hover" else Palette.NET_BG_OUTER
		box.content_margin_left = 8
		if into == _right:
			box.content_margin_bottom = 20
		b.add_theme_stylebox_override(state, box)
	b.add_theme_font_override(&"font", Palette.mono())
	b.add_theme_font_size_override(&"font_size", PX)
	for state: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_disabled_color"]:
		b.add_theme_color_override(state, color)
	into.add_child(b)
	return b


static func _write(l: Label, text: String, px: int, color: Color) -> void:
	l.text = text
	l.add_theme_font_override(&"font", Palette.mono())
	l.add_theme_font_size_override(&"font_size", px)
	l.add_theme_color_override(&"font_color", color)


static func _empty(box: Control) -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()
