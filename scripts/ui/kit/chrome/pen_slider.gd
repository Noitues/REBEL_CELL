class_name PenSlider
extends Control
## A loudness on a page of settings: a row of strokes in pen, the marker over as many as count. Pressed or drawn along with the mouse.

signal changed(value: float)

var value := 1.0:
	set(v):
		value = clampf(v, 0.0, 1.0)
		queue_redraw()
var look: PauseLook = load(PauseLook.PATH)
var _held := false


func _init(p_value: float, wide: float) -> void:
	value = p_value
	size = Vector2(wide, look.choice_h)
	mouse_default_cursor_shape = CURSOR_POINTING_HAND


func _gui_input(event: InputEvent) -> void:
	var press := event as InputEventMouseButton
	if press != null and press.button_index == MOUSE_BUTTON_LEFT:
		_held = press.pressed
	if not event is InputEventMouse or not _held:
		return
	accept_event()
	var to := snappedf(clampf(((event as InputEventMouse).position.x - look.choice_x) / look.slider_w, 0.0, 1.0), 1.0 / look.slider_steps)
	if not is_equal_approx(to, value):
		value = to
		changed.emit(value)


func _draw() -> void:
	var paper := NotebookLook.shared()
	draw_rect(Rect2(look.choice_x, look.choice_mark, look.slider_w * value, size.y - look.choice_mark * 2.0), paper.highlight_inks[0])
	for i in look.slider_steps + 1:
		var x := look.choice_x + look.slider_w * i / look.slider_steps
		var long := look.choice_mark * (1.0 if i % look.slider_long == 0 else 1.7)
		draw_line(Vector2(x, long), Vector2(x, size.y - long), NotebookPieces.PEN, look.choice_line)
	draw_string(Palette.hand(), Vector2(look.choice_x + look.slider_w + look.choice_pad * 2.0, size.y * 0.5 + look.choice_px * 0.35), "%d" % roundi(value * 100.0),
			HORIZONTAL_ALIGNMENT_LEFT, -1, look.choice_px, NotebookPieces.PEN)
