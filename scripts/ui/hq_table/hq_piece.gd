class_name HqPiece
extends Control
## A torn piece of the doctrine wheel, lying on the page beside it: a sticker (StickerFx) that is picked up with a press and then stays lifted.

const LOOK: HqTableLook = preload("res://content/config/hq_table_look.tres")
## The part of the picture the paper fills (its splats lie round it), the stencil's place and size on it.
const PAPER := Rect2(16, 28, 308, 274)
const STENCIL_DOWN := 0.44
const STENCIL_SHARE := 0.36

signal pressed

var id := ""
var fx: StickerFx
var _paint: Texture2D


func _init(p_id: String, p_size: Vector2, takes_press: bool) -> void:
	id = p_id
	size = p_size
	pivot_offset = size * 0.5
	_paint = HqWheel.paint_of(id)
	mouse_filter = MOUSE_FILTER_STOP if takes_press else MOUSE_FILTER_IGNORE
	focus_mode = FOCUS_ALL if takes_press else FOCUS_NONE
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	if takes_press:
		fx = StickerFx.wear(self, _put)
		focus_entered.connect(fx.focus_enter)
		focus_exited.connect(fx.focus_exit)


## Picked up, or laid back down.
func take(on: bool) -> void:
	fx.set_lifted(on)


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if event.is_action_pressed(&"ui_accept") or (click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT):
		accept_event()
		pressed.emit()


func _draw() -> void:
	_put(self, Vector2.ZERO)


func _put(on: CanvasItem, at: Vector2) -> void:
	var k := minf(size.x / PAPER.size.x, size.y / PAPER.size.y)
	var paper := Rect2(at + (size - PAPER.size * k) * 0.5, PAPER.size * k)
	on.draw_texture_rect_region(_paint, paper, PAPER)
	var m := Vector2.ONE * paper.size.y * STENCIL_SHARE
	DoctrineStencil.paint(on, HqStickerKit.motif_key(id), Rect2(paper.position + Vector2(paper.size.x * 0.5, paper.size.y * STENCIL_DOWN) - m * 0.5, m),
			Color(LOOK.wheel_ink, 0.94))
