class_name StickerHand
extends Control
## The sticker that hangs at the pointer until it is put on a wedge of /root, or back.

## So much larger than on the wheel while it hangs.
const LIFT := 1.35
const SHADE := Vector2(5, 10)

var thing: Dictionary
## The wedge it was lifted from, -1: a new one from the offers.
var from := -1
var radius := 40.0
## Where it hangs, on the page.
var at := Vector2.ZERO:
	set(v):
		at = v
		queue_redraw()


func _init(p_thing: Dictionary, p_from: int, p_at: Vector2, p_radius: float) -> void:
	texture_repeat = TEXTURE_REPEAT_ENABLED  # marble and spray are tiled
	name = "StickerHand"
	thing = p_thing
	from = p_from
	radius = p_radius * LIFT
	at = p_at
	mouse_filter = MOUSE_FILTER_IGNORE


func _draw() -> void:
	draw_circle(at + SHADE, radius * 0.9, Palette.SHADOW, true, -1.0, true)
	NotebookKit.scrap(self, thing, at, radius)
