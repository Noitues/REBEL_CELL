class_name SlotsPage
extends VBoxContainer
## The three campaigns side by side, and the way back. It says so when an older save waits for a free slot.

signal load_pressed(slot: int)
signal delete_pressed(slot: int)
signal new_pressed(slot: int)
signal back_pressed

const WAITS := "A campaign saved before the slots waits: it takes the next free one."

var files: Array[SlotFile] = []


## `refused`: the slots whose campaign could not be taken up -> why.
func _init(slots: BSaveSlots, old_waits: bool, refused: Dictionary[int, String] = {}) -> void:
	name = "SlotsPage"
	add_theme_constant_override(&"separation", UiTheme.SP_M)
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var all := range(1, BSaveSlots.COUNT + 1)
	var row := HBoxContainer.new()
	row.name = "Files"
	row.add_theme_constant_override(&"separation", UiTheme.GUTTER)
	add_child(row)
	for slot: int in all:
		var f := SlotFile.new(slot, {"unreadable": refused[slot]} if refused.has(slot) else slots.summary(slot))
		f.load_pressed.connect(load_pressed.emit)
		f.delete_pressed.connect(delete_pressed.emit)
		f.new_pressed.connect(new_pressed.emit)
		row.add_child(f)
		files.append(f)
	if old_waits:
		var l := NotebookPieces.pen(WAITS, TitlePaper.WORD_PX, 0.0, Palette.PAPER)
		l.name = "OldSave"
		add_child(l)
	var back := SlotsPage.marker("BACK")
	back.name = "Back"
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back.pressed.connect(back_pressed.emit)
	add_child(back)


## Words in marker on the night that can be pressed: they light up under the pointer.
static func marker(words: String) -> Button:
	var b := TitlePaper.line(words)
	for ink: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_hover_pressed_color", &"font_focus_color"]:
		b.add_theme_color_override(ink, Palette.PAPER)
	return b
