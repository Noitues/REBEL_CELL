extends Control
## DOCK1 sketch helper: a full-frame Control that holds painted children (a callable draws each) and captions.

class Painter extends Control:
	var fn: Callable = Callable()

	func _draw() -> void:
		if fn.is_valid():
			fn.call(self)

var _texts: Array = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Removes everything the last option put on the layer.
func clear() -> void:
	for c in get_children():
		remove_child(c)
		c.free()
	_texts.clear()
	queue_redraw()


## Adds a Control at `rect` whose _draw calls `fn(control)` (local coordinates, origin at rect.position).
func paint(fn: Callable, rect: Rect2, rot_deg: float = 0.0, pivot: Vector2 = Vector2.ZERO) -> Control:
	var p := Painter.new()
	p.fn = fn
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.position = rect.position
	p.size = rect.size
	p.pivot_offset = pivot
	p.rotation_degrees = rot_deg
	add_child(p)
	return p


func text(font: Font, pos: Vector2, s: String, px: int, col: Color) -> void:
	_texts.append([font, pos, s, px, col])
	queue_redraw()


func _draw() -> void:
	for t in _texts:
		draw_string(t[0], t[1] + Vector2(1, 1), t[2], HORIZONTAL_ALIGNMENT_LEFT, -1, t[3], Color(0, 0, 0, 0.8))
		draw_string(t[0], t[1], t[2], HORIZONTAL_ALIGNMENT_LEFT, -1, t[3], t[4])
