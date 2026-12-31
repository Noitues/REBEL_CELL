class_name SlotsPage
extends VBoxContainer
## The three campaigns side by side, and the way back. It says so when an older save waits for a free slot.

signal load_pressed(slot: int)
signal delete_pressed(slot: int)
signal new_pressed(slot: int)
signal back_pressed

const WAITS := "A CAMPAIGN SAVED BEFORE THE SLOTS WAITS: IT TAKES THE NEXT FREE ONE."

var files: Array[SlotFile] = []


func _init(slots: BSaveSlots, old_waits: bool) -> void:
	name = "SlotsPage"
	add_theme_constant_override(&"separation", UiTheme.SP_M)
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var all := range(1, BSaveSlots.COUNT + 1)
	var filed := all.filter(func(slot: int) -> bool: return not slots.is_free(slot)).size()
	var win := CrtWindow.new("CAMPAIGN SLOTS  //  %d OF %d FILED" % [filed, BSaveSlots.COUNT])
	win.name = "Slots"
	add_child(win)
	var row := HBoxContainer.new()
	row.name = "Files"
	row.add_theme_constant_override(&"separation", UiTheme.GUTTER)
	win.body.add_child(row)
	for slot: int in all:
		var f := SlotFile.new(slot, slots.summary(slot))
		f.load_pressed.connect(load_pressed.emit)
		f.delete_pressed.connect(delete_pressed.emit)
		f.new_pressed.connect(new_pressed.emit)
		row.add_child(f)
		files.append(f)
	if old_waits:
		var l := Chrome.caps_label(WAITS, UiTheme.CAPTION, Palette.TEXT_MID)
		l.name = "OldSave"
		win.body.add_child(l)
	var back := Button.new()
	back.name = "Back"
	back.text = "BACK"
	back.theme_type_variation = &"MenuItem"
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back.pressed.connect(back_pressed.emit)
	add_child(back)
