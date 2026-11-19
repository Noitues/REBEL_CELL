class_name CodeField
extends HBoxContainer
## ported from art-m13-final scripts/ui/kit/code_field.gd (v2 kit: a TerminalButton copy). ART_BIBLE §6.5 text field (seeds, codes): a mono GLASS field with a copy button beside
## it, so a raw code never shows as body text (critique 18: the pause menu's code). The
## field is a themed LineEdit (focus brackets, the §6 states from UiTheme); the copy button
## is a terminal button with the COPY icon. `value` is the text; `text_changed` and
## `copied` are emitted; `read_only` shows a code to copy, not to type. A refused edit or
## copy flashes the refused state (RefusalMark). View only: the screen decides what a code
## does.

## The text changed (typed).
signal text_changed(value: String)
## The code went to the clipboard.
signal copied(value: String)
## A copy or an edit while disabled.
signal refused

## The field's least width in characters of the mono face (a seed or code fits).
const MIN_CHARS := 12

## D1 (A1 click coverage): how long the copy button says COPIED after a copy (seconds).
const COPIED_SECONDS := 1.6

var field: LineEdit
var copy_button: Button
var _copied_tag: int = 0

## The field's text.
var value: String:
	get:
		return field.text
	set(v):
		field.text = v
## A code to read and copy, not to type.
var read_only: bool = false:
	set(v):
		read_only = v
		field.editable = not v and not disabled
## Unavailable: no typing, no copying (both refused).
var disabled: bool = false:
	set(v):
		disabled = v
		field.editable = not v and not read_only
		copy_button.disabled = v


func _init(p_value: String = "", p_read_only: bool = false, copy_tip: String = "Copy") -> void: # TR
	add_theme_constant_override("separation", UiTheme.SP_XS)
	field = LineEdit.new()
	field.focus_mode = Control.FOCUS_CLICK  # A-219: no UI focus (a text field takes the keys a click gives it)
	field.name = "Field"
	field.text = p_value
	field.add_theme_font_override(&"font", Palette.mono())
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.text_changed.connect(func(t: String) -> void: text_changed.emit(t))
	field.gui_input.connect(_field_input)
	add_child(field)
	copy_button = Button.new()
	copy_button.focus_mode = Control.FOCUS_NONE  # A-219: no UI focus
	copy_button.name = "Copy"
	copy_button.theme_type_variation = UiTheme.TERMINAL_BUTTON
	copy_button.tooltip_text = copy_tip
	copy_button.pressed.connect(copy)
	add_child(copy_button)
	IconMark.attach(copy_button, StatIcon.COPY)
	read_only = p_read_only


func _ready() -> void:
	field.custom_minimum_size.x = Palette.mono().get_string_size("0".repeat(MIN_CHARS), HORIZONTAL_ALIGNMENT_LEFT, -1, UiTheme.font_px(UiTheme.BODY)).x


func _field_input(event: InputEvent) -> void:
	if disabled and (event is InputEventKey and (event as InputEventKey).pressed or event is InputEventMouseButton and (event as InputEventMouseButton).pressed):
		refuse()


## Tests' seam: a Callable(text) that takes the copied text instead of the system clipboard
## (a headless display server has none). Unset in the game.
static var clipboard_writer: Callable = Callable()


## Copies the code to the clipboard (refused while disabled or empty).
func copy() -> void:
	if disabled or field.text == "":
		refuse()
		return
	if clipboard_writer.is_valid():
		clipboard_writer.call(field.text)
	else:
		DisplayServer.clipboard_set(field.text)
	_show_copied()
	copied.emit(field.text)


## True while the copy button says COPIED.
func says_copied() -> bool:
	return copy_button.text != ""


## D1: the copy button reads COPIED for COPIED_SECONDS, so the player can tell the copy happened.
func _show_copied() -> void:
	copy_button.text = tr("COPIED")
	_copied_tag += 1
	if not is_inside_tree():
		return
	var tag := _copied_tag
	get_tree().create_timer(COPIED_SECONDS).timeout.connect(func() -> void:
		if tag == _copied_tag and is_instance_valid(copy_button):
			copy_button.text = "")


## Shows the refused state (§6) on the field and emits `refused`.
func refuse() -> void:
	RefusalMark.flash(field)
	refused.emit()
