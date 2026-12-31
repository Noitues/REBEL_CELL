class_name ServiceCard
extends Control
## What the city's services do for HQ, drawn on a card taped into the WAR CHEST: the sectors of HQ with those that REPAIR would mend, or our Heat in
## strokes with those that DEFLECT would take. View only.

const LOOK := HqTable.LOOK

var _now: int
var _change: int
var _most: int


## `now` of `most`, and by how much the service changes it. `most` = 0: strokes without an end (Heat).
func _init(now: int, change: int, most: int, tilt: float) -> void:
	_now = now
	_change = change
	_most = most
	size = LOOK.service
	pivot_offset = size * 0.5
	rotation_degrees = tilt
	mouse_filter = MOUSE_FILTER_IGNORE
	var tape := NotebookPieces.tape(LOOK.service_tape, 3.0)
	tape.position = Vector2(size.x * 0.5 - tape.size.x * 0.5, -tape.size.y * 0.5)
	add_child(tape)


func _draw() -> void:
	draw_rect(Rect2(Vector2(2, 4), size), Palette.SHADOW)
	draw_rect(Rect2(Vector2.ZERO, size), Palette.PAPER)
	if _most > 0:
		_sectors()
	else:
		_strokes()


## One block for every sector: whole, one that would be mended, or burnt.
func _sectors() -> void:
	var across := ceili(_most / 2.0)
	var room := Rect2(LOOK.service_pad, size - LOOK.service_pad * 2.0)
	var step := Vector2(room.size.x / across, room.size.y / 2.0)
	for i in _most:
		@warning_ignore("integer_division")
		var r := Rect2(room.position + Vector2(i % across, i / across) * step, step - Vector2.ONE * 5.0)
		if i < _now:
			draw_rect(r, Palette.CELL_PINK)
			for w in 2:
				draw_rect(Rect2(r.position + Vector2(r.size.x * (0.2 + w * 0.38), r.size.y * 0.25), Vector2(r.size.x * 0.22, r.size.y * 0.25)), Palette.PAPER)
		elif i < _now + _change:
			var at: Array[Vector2] = [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
			for n in 4:
				draw_dashed_line(at[n], at[(n + 1) % 4], Palette.CELL_PINK, 2.5, 5.0, true, true)
			var c := r.get_center()
			draw_line(c - Vector2(6, 0), c + Vector2(6, 0), Palette.CELL_PINK, 3.0, true)
			draw_line(c - Vector2(0, 6), c + Vector2(0, 6), Palette.CELL_PINK, 3.0, true)
		else:
			draw_rect(r, Palette.DISABLED)


## A stroke for every point of Heat, five and five; the last ones are struck out by the pen.
func _strokes() -> void:
	var room := Rect2(LOOK.service_pad, size - LOOK.service_pad * 2.0)
	if _now <= 0:
		return
	@warning_ignore("integer_division")
	var gaps := (_now - 1) / 5
	var step := minf(LOOK.service_step, room.size.x / (_now + gaps))
	var from := Vector2.ZERO
	var to := Vector2.ZERO
	for i in _now:
		@warning_ignore("integer_division")
		var x := room.position.x + (i + i / 5 + 0.5) * step
		var lean := float((i * 7) % 5 - 2)
		draw_line(Vector2(x + lean, room.position.y + 4.0), Vector2(x - lean, room.end.y - 4.0), Palette.HEAT_FLAGGED, minf(5.0, step * 0.6), true)
		if i == maxi(0, _now - _change):
			from = Vector2(x - step * 0.7, room.end.y - 8.0)
		to = Vector2(x + step * 0.7, room.position.y + 10.0)
	draw_line(from, to, NotebookPieces.PEN, 4.0, true)
