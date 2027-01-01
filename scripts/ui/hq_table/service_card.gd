class_name ServiceCard
extends Control
## What the city's services do for HQ, drawn on a card taped into the WAR CHEST: the sectors of HQ with those that REPAIR would mend, or our Heat in
## strokes with those that DEFLECT would take and the line of the next raid. View only.

const LOOK := HqTable.LOOK
const HEAT_MOST := 100

var _now: int
var _change: int
var _most: int
var _raid := 0


## `now` of `most`, and by how much the service changes it. `most` = 0: strokes on the way to HEAT_MOST (Heat), with a line where the next raid comes (`raid`, 0: none).
func _init(now: int, change: int, most: int, tilt: float, raid := 0) -> void:
	_raid = raid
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


## The middle of the stroke for point `i` of Heat: the card is always as long as HEAT_MOST, so more Heat reaches further.
func stroke_x(i: int) -> float:
	@warning_ignore("integer_division")
	var gaps := (HEAT_MOST - 1) / 5
	@warning_ignore("integer_division")
	return LOOK.service_pad.x + (i + i / 5 + 0.5) * (size.x - LOOK.service_pad.x * 2.0) / (HEAT_MOST + gaps)


## A stroke for every point of Heat, five and five; those the service takes are struck out by the pen.
func _strokes() -> void:
	var top := LOOK.service_pad.y
	var foot := size.y - LOOK.service_pad.y - LOOK.service_foot
	var step := stroke_x(1) - stroke_x(0)
	for i in mini(_now, HEAT_MOST):
		draw_line(Vector2(stroke_x(i) + 1.0, top), Vector2(stroke_x(i) - 1.0, foot), Palette.HEAT_FLAGGED, step * LOOK.service_stroke, true)
	if _now > 0:
		draw_line(Vector2(stroke_x(maxi(0, _now - _change)) - step * 2.0, foot - 2.0), Vector2(stroke_x(_now - 1) + step * 2.0, top + 2.0), NotebookPieces.PEN, 4.0, true)
	draw_line(Vector2(LOOK.service_pad.x, foot + 3.0), Vector2(size.x - LOOK.service_pad.x, foot + 2.0), NotebookPieces.PEN, 2.0, true)
	if _raid > 0:
		var x := (stroke_x(_raid - 1) + stroke_x(_raid)) * 0.5
		draw_line(Vector2(x + 1.0, top - 8.0), Vector2(x - 1.0, foot + 6.0), NotebookPieces.PEN, 3.5, true)
		var words := CityHeatLine.RAID_AT % _raid
		var wide := Palette.hand().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, LOOK.rule_px).x
		draw_string(Palette.hand(), Vector2(clampf(x - wide * 0.5, LOOK.service_pad.x, size.x - LOOK.service_pad.x - wide), size.y - LOOK.service_pad.y * 0.4), words, HORIZONTAL_ALIGNMENT_LEFT, -1, LOOK.rule_px, NotebookPieces.PEN)
