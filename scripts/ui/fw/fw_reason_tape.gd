class_name FwReasonTape
extends Control
## Why something does not go, in our marker on a strip of masking tape over the hand: over the card it is about, or the hand's middle. It decides nothing.

const TITLE_PX := 16.0
const HIGH := 26.0
const PAD := 12.0
const TILT := -1.2

## What it says; "" hides it.
var text := "":
	set(v):
		if v != text:
			text = v
			_write()
## Its middle (px of the frame).
var at := Vector2.ZERO:
	set(v):
		at = v
		_lay()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	scale = Vector2.ONE * FwNf44.K
	rotation_degrees = TILT
	visible = false


func _write() -> void:
	for c in get_children():
		c.queue_free()
	visible = text != ""
	if not visible:
		return
	var words := FwNf44Text.new()
	words.setup(text, "PermanentMarker-Regular", TITLE_PX, TITLE_PX, Palette.PAPER_TYPE_INK, 0.0, 0.0)
	size = Vector2(words.line_w() + PAD * 2.0, HIGH)
	add_child(FwNf44.nine("fight_guide", "note_tape", FwNf44.data("fight_guide")["note_tape"]["nine_slice_margin"], size, Vector2.ZERO))
	words.position = Vector2(PAD, (HIGH - words.height()) * 0.5)
	add_child(words)
	_lay()


func _lay() -> void:
	pivot_offset = size * 0.5
	position = at - size * 0.5


## Where it lies (px of the frame), not turned.
func rect() -> Rect2:
	return Rect2(at - size * FwNf44.K * 0.5, size * FwNf44.K)
