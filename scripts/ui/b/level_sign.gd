class_name LevelSign
extends Control
## The sign for a choice on a person's talent wheel, where their next level goes: a small sticker. A press on it gives that level.

signal pressed

const ROOM := 40.0

var _grow := 1.0


## Its middle stands at `at`, `k` times the usual sign.
func _init(at: Vector2, k: float) -> void:
	name = "LevelSign"
	_grow = k
	size = Vector2.ONE * ROOM * k
	position = at - size * 0.5
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	StickerFx.wear(self, _put)


func _draw() -> void:
	_put(self, Vector2.ZERO)


func _put(on: CanvasItem, at: Vector2) -> void:
	ChoiceMark.draw(on, at + size * 0.5, _grow)


func _gui_input(event: InputEvent) -> void:
	var b := event as InputEventMouseButton
	if b != null and b.button_index == MOUSE_BUTTON_LEFT and b.pressed:
		accept_event()
		pressed.emit()
