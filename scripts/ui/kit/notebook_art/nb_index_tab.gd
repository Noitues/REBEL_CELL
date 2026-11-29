class_name NbIndexTab
extends Control
## DOCK1: one index tab of the dock (ROSTER / ARCHIVE): a coloured card tab, word turned along its length, a keycap with the key hint
## (R / V), a grease-pen underline and a bit of tape. Procedural; look only (the host places it with `NbTabSlide.tab_rect` and reacts to
## `pressed`). Nothing here changes game state.

signal pressed

var slot: int = 0
var hot: bool = false:
	set(v):
		hot = v
		queue_redraw()


func _init(p_slot: int = 0) -> void:
	slot = p_slot
	name = "NbIndexTab%d" % p_slot
	size = NbTabSlide.TAB_SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mouse_entered.connect(func() -> void: hot = true)
	mouse_exited.connect(func() -> void: hot = false)


func _gui_input(e: InputEvent) -> void:
	var mb := e as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		pressed.emit()


func _draw() -> void:
	var def: Dictionary = NbTabSlide.TABS[slot]
	var col: Color = def["color"]
	var r := Rect2(Vector2.ZERO, size)
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.corner_radius_top_left = roundi(NbTabSlide.TAB_RADIUS)
	sb.corner_radius_bottom_left = roundi(NbTabSlide.TAB_RADIUS)
	sb.set_border_width_all(2)
	sb.border_color = Palette.INK
	sb.shadow_color = Palette.SHADOW
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(-3.0, 3.0)
	draw_style_box(sb, r)
	draw_rect(Rect2(r.position + Vector2(5.0, 6.0), Vector2(3.0, r.size.y - 12.0)), Color(Palette.PAPER, 0.45))
	# the keycap at the top
	var kc := Rect2(Vector2((r.size.x - NbTabSlide.KEYCAP) * 0.5 + 2.0, 12.0), Vector2(NbTabSlide.KEYCAP, NbTabSlide.KEYCAP))
	var kb := StyleBoxFlat.new()
	kb.bg_color = Palette.PAPER
	kb.set_corner_radius_all(5)
	kb.set_border_width_all(2)
	kb.border_color = Palette.INK
	draw_style_box(kb, kc)
	var font: Font = Palette.hand()
	var kw: float = font.get_string_size(def["key"], HORIZONTAL_ALIGNMENT_LEFT, -1, NbTabSlide.KEY_PX).x
	draw_string(font, kc.position + Vector2((kc.size.x - kw) * 0.5, kc.size.y - 7.0), def["key"], HORIZONTAL_ALIGNMENT_LEFT, -1, NbTabSlide.KEY_PX, Palette.INK)
	# the word, turned along the tab (reads top to bottom)
	var gf: Font = NotebookPieces.graffiti_font()
	var ww: float = gf.get_string_size(def["word"], HORIZONTAL_ALIGNMENT_LEFT, -1, NbTabSlide.LABEL_PX).x
	draw_set_transform(Vector2(r.size.x * 0.5 + 8.0, kc.end.y + 14.0), PI * 0.5)
	draw_string(gf, Vector2.ZERO, def["word"], HORIZONTAL_ALIGNMENT_LEFT, -1, NbTabSlide.LABEL_PX, Palette.INK)
	draw_line(Vector2(0.0, 8.0), Vector2(ww, 6.0), Color(Palette.INK, 0.7), 3.0)  # grease-pen underline
	draw_set_transform(Vector2(r.size.x - 30.0, -2.0), 0.35)
	draw_rect(Rect2(Vector2.ZERO, Vector2(34.0, 12.0)), Palette.NOTE_TAPE)  # tape on the corner
	draw_set_transform(Vector2.ZERO, 0.0)
	if hot:
		draw_rect(r.grow(-1.0), Color(Palette.WHITE_HOT, 0.12))
