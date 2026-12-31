class_name DogEarTab
extends Control
## PTH1 CB7 / CB8 / RW3: a dog-eared page corner that is a button ("Slap Stack", "Deleted 3", "Back"). A folded triangle sits
## in the page's corner and the word is written beside it in the notebook's hand; the mouse on it opens the fold a little
## (anticipation, as a sticker's corner does), a click sends `pressed`. `top_right`: the fold is in the top-right corner (the
## word to its left), else the top-left one. Look: NotebookLook (Dog-ear tab group). View only.

signal pressed

var look: NotebookLook = NotebookLook.shared()
var word: String = "":
	set(v):
		word = v
		_fit()
		queue_redraw()
var top_right: bool = false:
	set(v):
		top_right = v
		queue_redraw()
## The mouse is on the tab (the fold is open).
var hot: bool = false


func _init(p_word: String = "", p_top_right: bool = false) -> void:
	name = "DogEarTab"
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	top_right = p_top_right
	word = p_word
	mouse_entered.connect(func() -> void: set_hot(true))
	mouse_exited.connect(func() -> void: set_hot(false))


## The fold's side now (px): open when the mouse is on the tab.
func fold_px() -> float:
	return look.tab_fold_hot if hot else look.tab_fold_rest


## Opens or closes the fold (the mouse entering / leaving; tests).
func set_hot(on: bool) -> void:
	if on == hot:
		return
	hot = on
	queue_redraw()


func _font_px() -> int:
	return UiTheme.font_px(UiTheme.BODY)


func _fit() -> void:
	var w: float = Palette.hand().get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, _font_px()).x
	size = Vector2(look.tab_fold_hot + look.tab_word_gap + w, look.tab_fold_hot + look.tab_word_gap * 0.5)
	custom_minimum_size = size


func _gui_input(e: InputEvent) -> void:
	var mb := e as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		pressed.emit()


func _draw() -> void:
	var f: float = fold_px()
	var paper: Color = look.paper
	var flap: Color = paper.darkened(look.tab_flap_shade)
	var pen: Color = look.pen
	# the page's corner cut off, its flap folded over (the diagonal is the crease)
	var a: Vector2  # the crease's end on the top edge
	var d: Vector2  # the crease's end on the side edge
	var c: Vector2  # the folded corner (the page's corner reflected over the crease)
	if top_right:
		a = Vector2(size.x - f, 0.0)
		d = Vector2(size.x, f)
		c = Vector2(size.x - f, f)
	else:
		a = Vector2(f, 0.0)
		d = Vector2(0.0, f)
		c = Vector2(f, f)
	draw_colored_polygon(PackedVector2Array([a, d, c]), paper)
	draw_colored_polygon(PackedVector2Array([a, d, c]), flap)
	draw_polyline(PackedVector2Array([a, d]), pen, 1.4, true)
	draw_polyline(PackedVector2Array([d, c, a]), Color(pen, 0.5), 1.0, true)
	var px: int = _font_px()
	var font: Font = Palette.hand()
	var w: float = font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var x: float = size.x - look.tab_fold_hot - look.tab_word_gap - w if top_right else look.tab_fold_hot + look.tab_word_gap
	var y: float = px * 0.9
	draw_string(font, Vector2(x, y), word, HORIZONTAL_ALIGNMENT_LEFT, -1, px, pen)
	if hot:
		NotebookInk.underline(self, x, x + w, y + 4.0, pen, 1.4, word.hash(), look)
