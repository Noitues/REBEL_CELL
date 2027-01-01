class_name PenChoice
extends Control
## One row of a page of settings: what it is, in pen, and its answers beside it; the marker lies on the one that counts. A press on another picks it.

signal picked(index: int)

var chosen := 0:
	set(v):
		chosen = v
		queue_redraw()
var words: PackedStringArray
var look: PauseLook = load(PauseLook.PATH)
var _boxes: Array[Rect2] = []
var _hot := -1


func _init(p_words: PackedStringArray, p_chosen: int, wide: float) -> void:
	words = p_words
	chosen = p_chosen
	size = Vector2(wide, look.choice_h)
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	var x := look.choice_x
	for w in words:
		var long := Palette.hand().get_string_size(w, HORIZONTAL_ALIGNMENT_LEFT, -1, look.choice_px).x
		_boxes.append(Rect2(x, 0, long + look.choice_pad * 2.0, size.y))
		x += long + look.choice_pad * 2.0
	mouse_exited.connect(_point.bind(-1))


## Where answer `i` stands in the row.
func box(i: int) -> Rect2:
	return _boxes[i]


func _gui_input(event: InputEvent) -> void:
	var at := -1
	if event is InputEventMouse:
		at = _boxes.find_custom(func(r: Rect2) -> bool: return r.has_point((event as InputEventMouse).position))
		_point(at)
	var press := event as InputEventMouseButton
	if at >= 0 and press != null and press.pressed and press.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		if at != chosen:
			chosen = at
			picked.emit(at)


func _point(at: int) -> void:
	if _hot != at:
		_hot = at
		queue_redraw()


func _draw() -> void:
	var font := Palette.hand()
	var paper := NotebookLook.shared()
	for i in words.size():
		var r := _boxes[i]
		var base := Vector2(r.position.x + look.choice_pad, (size.y + font.get_ascent(look.choice_px) - font.get_descent(look.choice_px)) * 0.5)
		if i == chosen:
			draw_rect(r.grow_individual(-look.choice_pad * 0.4, -look.choice_mark, -look.choice_pad * 0.4, -look.choice_mark), paper.highlight_inks[0])
		elif i == _hot:
			draw_line(Vector2(base.x, base.y + look.choice_under), Vector2(r.end.x - look.choice_pad, base.y + look.choice_under), NotebookPieces.PEN, look.choice_line)
		draw_string(font, base, words[i], HORIZONTAL_ALIGNMENT_LEFT, -1, look.choice_px, Color(NotebookPieces.PEN, 1.0 if i == chosen or i == _hot else look.choice_rest))
