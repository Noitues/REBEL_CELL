class_name CodexSpread
extends PauseSpread
## CODEX as a spread of the notebook: on the left the words of the rules and what a segment can carry, on the right the one that was pressed, in the
## rules' own sentence (BTakeoverRulesData.keyword_glossary, BStatusData). The arrow keys go through them.

## [name, what it says, the letters it has on the wheel ("" for a word)] in the order of the list.
var entries: Array[PackedStringArray] = []
var open := 0
## The names on the left page, one for each entry.
var names: Array[Control] = []
var _page := Control.new()
var _mark: ColorRect


func _init() -> void:
	super()
	_page.mouse_filter = MOUSE_FILTER_IGNORE
	book.right_page.add_child(_page)
	var words := BCardText.glossary()
	for k: String in words:
		var said: Array = words[k]
		entries.append(PackedStringArray([String(said[0]).to_upper(), BCardText.plain(String(said[1]), words), ""]))
	var first_status := entries.size()
	var known := TakeoverContent.shared().statuses
	var ids := known.keys()
	ids.sort_custom(func(a: String, b: String) -> bool: return [_name(known[a]), a] < [_name(known[b]), b])
	for id: String in ids:
		var d: BStatusData = known[id]
		if d.holder == "wheel" and entries.any(func(e: PackedStringArray) -> bool: return e[0] == _name(d)):
			continue  # REBOOT is told once, by the segment that carries it
		entries.append(PackedStringArray([_name(d), BCardText.plain(d.text, words), d.icon]))
	var left := book.left_page
	head(left, "WORDS", BRosterBook.PAGE_PAD, look.head_px)
	head(left, "ON THE WHEEL", Vector2(look.codex_wheel_x, BRosterBook.PAGE_PAD.y), look.head_px)
	_mark = NotebookPieces.highlight(Vector2.ONE, 2, 0.0)
	left.add_child(_mark)
	for i in entries.size():
		var at := Vector2(BRosterBook.PAGE_PAD.x, look.options_rows.y + look.codex_step * i)
		if i >= first_status:
			var n := i - first_status
			@warning_ignore("integer_division")
			at = Vector2(look.codex_wheel_x + look.codex_column * (n / look.codex_rows), look.options_rows.y + look.codex_step * (n % look.codex_rows))
		var l := pen(left, entries[i][0], at, look.codex_px)
		l.mouse_filter = MOUSE_FILTER_STOP
		l.mouse_default_cursor_shape = CURSOR_POINTING_HAND
		l.gui_input.connect(func(e: InputEvent) -> void:
			var press := e as InputEventMouseButton
			if press != null and press.pressed and press.button_index == MOUSE_BUTTON_LEFT:
				l.accept_event()
				show_entry(i))
		names.append(l)
	show_entry(0)


static func _name(d: BStatusData) -> String:
	return d.display_name.get_slice(" (", 0)


## Opens entry `i` on the right page.
func show_entry(i: int) -> void:
	open = i
	for c in _page.get_children():
		c.queue_free()
	var e := entries[i]
	_mark.position = names[i].position - Vector2(look.choice_pad * 0.5, 0)
	_mark.size = names[i].size + Vector2(look.choice_pad, 0)
	var at := look.codex_entry_at
	if e[2] != "":
		var sign_ := BVerb.sticker(e[2], VerbSticker.Fill.YELLOW, look.codex_sign_px)
		sign_.mouse_filter = MOUSE_FILTER_IGNORE
		sign_.position = at
		_page.add_child(sign_)
		pen(_page, "on the wheel", at + Vector2(sign_.size.x + look.aside_gap, sign_.size.y * 0.3), look.aside_px)
		at.y += look.codex_sign_h
	var title := MarkerKey.words(e[0])
	title.add_theme_font_size_override(&"font_size", look.codex_title_px)
	title.position = at
	_page.add_child(title)
	at.y += Palette.marker().get_height(look.codex_title_px)
	var room := look.back_at.y - at.y - look.codex_step
	pen(_page, e[1], at, NbPostIt.fit_px(Palette.hand(), e[1], look.codex_text_w, room, look.codex_text_px), look.codex_text_w)


func _unhandled_key_input(event: InputEvent) -> void:
	var step := int(event.is_action_pressed(&"ui_down", true)) - int(event.is_action_pressed(&"ui_up", true))
	if step != 0:
		accept_event()
		show_entry(wrapi(open + step, 0, entries.size()))
