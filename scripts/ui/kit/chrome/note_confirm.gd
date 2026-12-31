class_name NoteConfirm
extends ConfirmDialog
## A question on a note taped into the notebook: ConfirmDialog's keys, answers and signals on paper, its two answers as stickers with their key
## written under them.

var look: PauseLook = load(PauseLook.PATH)


func _init(question: String, yes_text: String, no_text: String, body: String, warns: bool) -> void:
	enters = PageTransition.Look.PAPER
	super(question, yes_text, no_text, "", body, warns)
	custom_minimum_size.x = look.note_w
	panel.custom_minimum_size.x = look.note_w
	panel.rotation_degrees = look.note_tilt
	for l: Label in [find_child("Question", true, false), find_child("Body", true, false)]:
		if l == null:
			continue
		var head := l.name == &"Question"
		l.custom_minimum_size.x = 0.0
		l.add_theme_font_override(&"font", Palette.hand())
		l.add_theme_font_size_override(&"font_size", look.note_px if head else look.note_body_px)
		l.add_theme_color_override(&"font_color", look.note_warn if head and warns else look.note_ink)
	for rule in _box.get_children():
		if rule is ColorRect:
			(rule as ColorRect).visible = false


func _make_panel(title: String, destructive: bool) -> HudDialogPanel:
	return NotePanel.new(title, destructive)


func _sticker(row: Container, word: String, _note: String, paint: Color) -> Button:
	var safe := paint == HudSkin.VINYL_YELLOW
	var b := BVerb.sticker(word, VerbSticker.Fill.YELLOW if safe else VerbSticker.Fill.WHITE, (load(PauseLook.PATH) as PauseLook).note_sticker_px, 0.0)
	b.sweep_primary = safe
	var cell := VBoxContainer.new()
	cell.add_child(b)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var key := MarkerKey.words(NO_HINT if safe else YES_HINT)
	key.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cell.add_child(key)
	row.add_child(cell)
	b.set_meta(KeyBind.META, KEY_ESCAPE if safe else KEY_ENTER)
	b.set_meta(KeyBind.META_SHIFT, false)
	return b
