class_name NbIndexTab
extends Control
## DOCK1: one index tab of the dock (ROSTER / ARCHIVE): a card-stock tab with rounded outer corners, the comp book's marbled edge showing
## behind it, and a die-cut sticker (white border, drop shadow, a little tilt) holding the key letter (R / V) big and the word turned along
## it. Hovered, the host pulls the tab out further and lifts it (`NbTabSlide.tab_rect`); here it gets a longer drop shadow and a lighter
## card. Procedural; look only (the host places it and reacts to `pressed`). Nothing here changes game state.

signal pressed

var slot: int = 0
var hot: bool = false:
	set(v):
		hot = v
		queue_redraw()
## A left-edge tab: the host mirrors the whole tab (`scale.x = -1`) and sets this, so the card, the marble and the shadow
## mirror while the R / V letter and the word are drawn counter-flipped and read the right way round.
var mirrored: bool = false:
	set(v):
		mirrored = v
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
	var r := Rect2(Vector2.ZERO, size)
	var mp: float = NbTabSlide.MARBLE_PEEK
	var rad: int = roundi(NbTabSlide.TAB_RADIUS)
	# the comp book's marbled edge, behind the card
	var marble: Texture2D = NotebookCover.marble_texture(NotebookCover.seed_for(String(def["word"]), slot == 1))
	var m_rect := Rect2(Vector2(0.0, NbTabSlide.TAB_RADIUS * 0.7), Vector2(mp + 24.0, r.size.y - NbTabSlide.TAB_RADIUS * 1.4))
	draw_texture_rect(marble, m_rect, false)
	draw_rect(m_rect, Color(Palette.INK, 0.25), false, 2.0)
	# the card stock
	var card := Rect2(Vector2(mp, 0.0), Vector2(r.size.x - mp, r.size.y))
	var sb := StyleBoxFlat.new()
	sb.bg_color = (def["color"] as Color).lightened(0.12) if hot else def["color"]
	sb.corner_radius_top_left = rad
	sb.corner_radius_bottom_left = rad
	sb.set_border_width_all(3)
	sb.border_color = Palette.INK
	sb.shadow_color = Color(Palette.INK, 0.7 if hot else 0.4)
	sb.shadow_size = 22 if hot else 6
	sb.shadow_offset = Vector2(-8.0, 10.0) if hot else Vector2(-3.0, 4.0)
	draw_style_box(sb, card)
	draw_rect(Rect2(card.position + Vector2(6.0, rad), Vector2(3.0, card.size.y - rad * 2.0)), Color(Palette.PAPER, 0.5))  # card grain
	# the die-cut sticker: white border, shadow, tilt; it sits inside the part that shows parked
	var sw: float = NbTabSlide.PEEK - mp - 2.0 * NbTabSlide.STICKER_PAD - 6.0
	var st := Rect2(Vector2(mp + NbTabSlide.STICKER_PAD + 3.0, 16.0), Vector2(sw, card.size.y - 32.0))
	var tilt: float = deg_to_rad(NbTabSlide.STICKER_TILT_DEG)
	draw_set_transform(st.get_center(), tilt)
	var local := Rect2(-st.size * 0.5, st.size)
	var shadow := StyleBoxFlat.new()
	shadow.bg_color = Color(Palette.INK, 0.35)
	shadow.set_corner_radius_all(14)
	draw_style_box(shadow, Rect2(local.position + Vector2(3.0, 4.0), local.size))
	var cut := StyleBoxFlat.new()
	cut.bg_color = Palette.PAPER
	cut.set_corner_radius_all(14)
	cut.set_border_width_all(2)
	cut.border_color = Palette.INK
	draw_style_box(cut, local)
	var font: Font = NotebookPieces.graffiti_font()
	var key_px: int = NbTabSlide.KEY_PX
	var kw: float = font.get_string_size(def["key"], HORIZONTAL_ALIGNMENT_LEFT, -1, key_px).x
	_text_xf(st.get_center(), tilt)
	draw_string(font, Vector2(-kw * 0.5, local.position.y + float(key_px) + 6.0), def["key"], HORIZONTAL_ALIGNMENT_LEFT, -1, key_px, Palette.INK)
	# the word, turned along the sticker (reads top to bottom), under the letter
	var lp: int = NbTabSlide.LABEL_PX
	var ww: float = font.get_string_size(def["word"], HORIZONTAL_ALIGNMENT_LEFT, -1, lp).x
	var wy: float = local.position.y + float(key_px) + 26.0
	_text_xf(st.get_center(), tilt + PI * 0.5)
	draw_string(font, Vector2(wy, float(lp) * 0.35), def["word"], HORIZONTAL_ALIGNMENT_LEFT, -1, lp, Palette.INK)
	draw_line(Vector2(wy, float(lp) * 0.35 + 6.0), Vector2(wy + ww, float(lp) * 0.35 + 4.0), Color(Palette.INK, 0.6), 3.0)  # grease-pen underline
	# tape on the card's top-right corner (shows when pulled out)
	draw_set_transform(Vector2(r.size.x - 50.0, 6.0), 0.35)
	draw_rect(Rect2(Vector2.ZERO, Vector2(40.0, 14.0)), Palette.NOTE_TAPE)
	draw_set_transform(Vector2.ZERO, 0.0)


## The text's draw transform. Mirrored, the host's x flip is undone locally: under the flip, R(a) S(-1, 1) reads as R(-a)
## unflipped, so the text is never mirrored; `text_rot_mirrored` picks `a` so the letter tilts with the mirrored sticker
## and the word still reads top to bottom.
func _text_xf(at: Vector2, rot: float) -> void:
	if mirrored:
		draw_set_transform(at, text_rot_mirrored(rot), Vector2(-1.0, 1.0))
	else:
		draw_set_transform(at, rot)


## The local rotation a mirrored tab draws its text at, given the right-edge rotation `rot`. The letter (|rot| small) keeps
## `rot` (it shows as -rot: the mirrored tilt). The word (rot near PI/2) uses rot - PI, so it shows as PI/2 - tilt: top to bottom.
static func text_rot_mirrored(rot: float) -> float:
	return rot - PI if absf(rot) > PI * 0.25 else rot
