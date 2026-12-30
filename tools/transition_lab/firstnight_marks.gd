class_name FirstnightMarks
extends CityViewMarks
## Lab: the city view's marks, one after another as the first night brings them; their tower is a building here, not a drawing.
## Beside them the two signs our house can carry: chevrons (here you may choose) and the event's sign (something came).

const TERMINAL := preload("res://assets/netrun/route/node_terminal.png")
## Are places drawn at all?
var ours_drawn := true
var chevrons := false
var came := false


func _draw() -> void:
	if not ours_drawn or model == null:
		return
	super._draw()
	var c := px(CityViewModel.HOME) + Vector2(24, -22)
	if chevrons:
		draw_circle(c, 15.0, Palette.STICKER_DIE_CUT, true, -1.0, true)
		draw_circle(c, 12.0, Palette.VINYL_EXTRUDE, true, -1.0, true)
		for y: float in [-2.0, 5.0]:
			draw_polyline(PackedVector2Array([c + Vector2(-6, y + 2), c + Vector2(0, y - 4), c + Vector2(6, y + 2)]), Palette.CELL_ACID, 3.0, true)
	if came:
		draw_texture_rect(TERMINAL, Rect2(c - Vector2(20, 20), Vector2(46, 46)), false)


func _tower(_at: Vector2, _open: bool) -> void:
	pass
