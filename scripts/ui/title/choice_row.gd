class_name ChoiceRow
extends HBoxContainer
## One choice of the new campaign's page: what it is, and the thing chosen between two arrows. The keyboard holds the middle and goes left and
## right; a click on it goes on to the next.

signal changed(index: int)

const ART_NAME_W := 110.0
const VALUE_W := 340.0
const ARROW_W := 36.0
const LINE := 2

## {name, tip} in order.
var options: Array[Dictionary] = []
var index := 0
var value := Button.new()
var _less := Button.new()
var _more := Button.new()


func _init(head: String, p_options: Array[Dictionary], at: int = 0) -> void:
	add_theme_constant_override(&"separation", UiTheme.SP_S)
	var l := Chrome.caps_label(head.to_upper(), UiTheme.LABEL, PaletteSkins.chrome(Palette.NET_CYAN))
	l.custom_minimum_size.x = ART_NAME_W
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_child(l)
	for b: Button in [_less, value, _more]:
		for box: StringName in [&"normal", &"hover", &"pressed", &"disabled", &"hover_pressed", &"focus"]:
			b.add_theme_stylebox_override(box, StyleBoxEmpty.new())
		b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		add_child(b)
	_less.name = "Less"
	_less.text = "<"
	_more.name = "More"
	_more.text = ">"
	for b: Button in [_less, _more]:
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size.x = ARROW_W
	value.name = "Value"
	value.custom_minimum_size.x = VALUE_W
	value.clip_text = true
	value.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	value.add_theme_font_override(&"font", Palette.display())
	value.add_theme_font_size_override(&"font_size", Chrome.px(UiTheme.HEADING))
	var held := StyleBoxFlat.new()  # a line under what the keyboard holds
	held.draw_center = false
	held.border_width_bottom = LINE
	held.border_color = PaletteSkins.chrome(Palette.NET_CYAN)
	value.add_theme_stylebox_override(&"focus", held)
	_less.pressed.connect(step.bind(-1))
	_more.pressed.connect(step.bind(1))
	value.pressed.connect(step.bind(1))
	value.gui_input.connect(_on_key)
	fill(p_options, at)


## Other options for the same choice; what was chosen stays if it is still there.
func fill(p_options: Array[Dictionary], at: int) -> void:
	options = p_options
	index = clampi(at, 0, maxi(0, options.size() - 1))
	_show()


## The next one, or the one before; round at the ends.
func step(by: int) -> void:
	if options.size() < 2:
		return
	index = posmod(index + by, options.size())
	_show()
	changed.emit(index)


func _show() -> void:
	var o: Dictionary = options[index] if not options.is_empty() else {}
	value.text = String(o.get("name", ""))
	value.tooltip_text = UiTip.fold(String(o.get("tip", "")))
	for b: Button in [_less, _more]:
		b.disabled = options.size() < 2


func _on_key(event: InputEvent) -> void:
	for pair: Array in [[&"ui_left", -1], [&"ui_right", 1]]:
		if event.is_action_pressed(pair[0], true):
			step(pair[1])
			value.accept_event()
