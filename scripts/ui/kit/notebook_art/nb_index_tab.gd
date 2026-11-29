class_name NbIndexTab
extends Control
## DOCK2: one index tab of the dock (ROSTER / ARCHIVE), after the repositionable-tab reference: a coloured head with angled shoulders at its
## free (lower) end, a pale stem above it that shows when the tab is pulled out, and a die-cut sticker (white border, drop shadow, a little
## tilt) on the head with the key letter (R / V) big and the word under it, readable. No book edge behind it. Hovered, the host pulls the tab
## out (`NbTabSlide.tab_rect`); here it gets a longer drop shadow and a lighter head. Procedural; look only (the host places it and reacts
## to `pressed`). Nothing here changes game state.

signal pressed

var slot: int = 0
var hot: bool = false:
	set(v):
		hot = v
		queue_redraw()
## v1 left-edge flag, kept so callers still compile; v2 never mirrors (the text is always drawn upright).
var mirrored: bool = false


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


## The head's outline (local px): the head fills the lower PEEK px, the free end's corners cut at an angle.
static func head_polygon(sz: Vector2) -> PackedVector2Array:
	var top: float = sz.y - NbTabSlide.PEEK
	var s: float = NbTabSlide.SHOULDER
	return PackedVector2Array([Vector2(0.0, top), Vector2(sz.x, top), Vector2(sz.x, sz.y - s), Vector2(sz.x - s, sz.y), Vector2(s, sz.y), Vector2(0.0, sz.y - s)])


func _draw() -> void:
	var def: Dictionary = NbTabSlide.TABS[slot]
	var r := Rect2(Vector2.ZERO, size)
	var col: Color = def["color"]
	var head: PackedVector2Array = head_polygon(size)
	var top: float = size.y - NbTabSlide.PEEK
	# the pale stem (the part of the tab that goes into the book), shown when pulled out
	var inset: float = NbTabSlide.STEM_INSET
	var stem := Rect2(Vector2(inset, 0.0), Vector2(r.size.x - inset * 2.0, top + 4.0))
	draw_rect(Rect2(stem.position + Vector2(-3.0, 5.0), stem.size), Color(Palette.INK, 0.3 if hot else 0.15))
	draw_rect(stem, Palette.PAPER.darkened(0.06))
	draw_rect(stem, Palette.INK, false, 2.0)
	# the head's drop shadow, then the head
	var sh := PackedVector2Array()
	var so: Vector2 = Vector2(-5.0, 9.0) if hot else Vector2(-3.0, 5.0)
	for p in head:
		sh.append(p + so)
	draw_colored_polygon(sh, Color(Palette.INK, 0.5 if hot else 0.35))
	draw_colored_polygon(head, col.lightened(0.12) if hot else col)
	var outline := PackedVector2Array(head)
	outline.append(head[0])
	draw_polyline(outline, Palette.INK, 3.0)
	draw_rect(Rect2(Vector2(10.0, top + 6.0), Vector2(r.size.x - 20.0, 3.0)), Color(Palette.PAPER, 0.45))  # card sheen
	# the die-cut sticker: white border, shadow, tilt, on the head
	var pad: float = NbTabSlide.STICKER_PAD
	var st := Rect2(Vector2(pad + 4.0, top + pad + 2.0), Vector2(r.size.x - 2.0 * pad - 8.0, NbTabSlide.PEEK - 2.0 * pad - 8.0))
	var tilt: float = deg_to_rad(NbTabSlide.STICKER_TILT_DEG)
	draw_set_transform(st.get_center(), tilt)
	var local := Rect2(-st.size * 0.5, st.size)
	var shadow := StyleBoxFlat.new()
	shadow.bg_color = Color(Palette.INK, 0.35)
	shadow.set_corner_radius_all(12)
	draw_style_box(shadow, Rect2(local.position + Vector2(3.0, 4.0), local.size))
	var cut := StyleBoxFlat.new()
	cut.bg_color = Palette.PAPER
	cut.set_corner_radius_all(12)
	cut.set_border_width_all(2)
	cut.border_color = Palette.INK
	draw_style_box(cut, local)
	var font: Font = NotebookPieces.graffiti_font()
	var key_px: int = NbTabSlide.KEY_PX
	var kw: float = font.get_string_size(def["key"], HORIZONTAL_ALIGNMENT_LEFT, -1, key_px).x
	draw_string(font, Vector2(-kw * 0.5, local.position.y + float(key_px) * 0.92), def["key"], HORIZONTAL_ALIGNMENT_LEFT, -1, key_px, Palette.INK)
	var lp: int = NbTabSlide.LABEL_PX
	var ww: float = font.get_string_size(def["word"], HORIZONTAL_ALIGNMENT_LEFT, -1, lp).x
	var wy: float = local.end.y - 8.0
	draw_string(font, Vector2(-ww * 0.5, wy), def["word"], HORIZONTAL_ALIGNMENT_LEFT, -1, lp, Palette.INK)
	draw_set_transform(Vector2.ZERO, 0.0)
