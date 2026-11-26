class_name ClosedNotebook
extends Control
## PTN1 CY8: a closed composition notebook that is a button: a dark marbled cover on a cloth spine, a white label with its title
## written in graffiti (hot pink marker with drips, as the Cell's scrawls), a little tilt on the desk. The mouse on it lifts it
## a few px (anticipation); a click sends `pressed` (the owner opens the book). Look: NotebookLook (Closed notebook group). View only.

signal pressed

var look: NotebookLook = NotebookLook.shared()
var title: String = "":
	set(v):
		title = v
		queue_redraw()
## The mouse is on the book (it is lifted).
var hot: bool = false
## The title's size multiple (a bigger book letters its label bigger); it is always fitted to the label's width.
var word_scale: float = 1.0
var _marble: Texture2D = null
var _cloth: Texture2D = null


func _init(p_title: String = "") -> void:
	name = "ClosedNotebook"
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL  # PTE1 MF1: the keyboard opens it too (Enter / Space)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	title = p_title
	size = look.closed_size
	custom_minimum_size = size
	pivot_offset = size * 0.5
	rotation_degrees = look.closed_tilt_deg
	_marble = load(look.marble_path) as Texture2D
	_cloth = load(look.cloth_path) as Texture2D
	mouse_entered.connect(func() -> void: set_hot(true))
	mouse_exited.connect(func() -> void: set_hot(false))


## Resizes the book (px) and its title scale (the pivot follows).
func fit(p_size: Vector2, p_word_scale: float) -> void:
	size = p_size
	custom_minimum_size = p_size
	pivot_offset = p_size * 0.5
	word_scale = p_word_scale
	queue_redraw()


## Lifts or lowers the book (the mouse entering / leaving; tests).
func set_hot(on: bool) -> void:
	if on == hot:
		return
	hot = on
	queue_redraw()


func _gui_input(e: InputEvent) -> void:
	if has_focus() and e.is_action_pressed(&"ui_accept"):
		accept_event()
		pressed.emit()
		return
	var mb := e as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		pressed.emit()


func _draw() -> void:
	var lift: float = look.closed_lift_px if hot else 0.0
	var r := Rect2(Vector2(0.0, -lift), size)
	draw_rect(Rect2(r.position + look.closed_shadow_offset, r.size), Palette.SHADOW)
	draw_rect(r, look.closed_cover)
	if _marble != null:
		draw_texture_rect(_marble, r, true, Color(look.closed_cover_tint, look.marble_k))
	# the cloth spine down the left edge
	var spine := Rect2(r.position, Vector2(look.closed_spine_w, r.size.y))
	draw_rect(spine, look.closed_spine)
	if _cloth != null:
		draw_texture_rect(_cloth, spine, true, Color(look.closed_spine, 0.6))
	draw_rect(r, Color(look.pen, 0.7), false, 1.5)
	# the label: white paper, the title in graffiti across it
	var body_w: float = r.size.x - look.closed_spine_w
	var lw: float = body_w * look.closed_label_share.x
	var lh: float = r.size.y * look.closed_label_share.y
	var label := Rect2(Vector2(look.closed_spine_w + (body_w - lw) * 0.5, r.position.y + (r.size.y - lh) * 0.5), Vector2(lw, lh))
	draw_rect(label, look.paper)
	draw_rect(label, Color(look.pen, 0.6), false, 1.0)
	var px: int = roundi(UiTheme.font_px(look.closed_word_step) * word_scale)
	var w: float = Palette.marker().get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	if w > lw * 0.92:
		px = maxi(1, floori(px * lw * 0.92 / w))
		w = Palette.marker().get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var base := Vector2(label.position.x + (label.size.x - w) * 0.5, label.position.y + (label.size.y + px * 0.72) * 0.5)
	DripButton.draw_drip_text(self, base, title, px, Palette.CELL_PINK, DripButton.auto_drips(title, 2), false, true, false)
