class_name PictureHold
extends TextureRect
## The last picture stays over everything until what comes next stands, then it fades: nobody sees a place that is still being built. It takes every press
## while it lies there.

const FADE_S := 0.25
const LAYER := 90

var _over: CanvasLayer = null


## Holds what `on` shows now. Null where nothing is drawn or moved.
static func over(on: Node) -> PictureHold:
	if DisplayServer.get_name() == "headless" or not on.is_inside_tree():
		return null
	var img := on.get_viewport().get_texture().get_image()
	if img == null or img.is_empty():
		return null
	var out := PictureHold.new()
	out.name = "Held"
	out.texture = ImageTexture.create_from_image(img)
	out.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	out.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	out.mouse_filter = Control.MOUSE_FILTER_STOP
	out._over = CanvasLayer.new()
	out._over.name = "HeldLayer"
	out._over.layer = LAYER
	on.add_child(out._over)
	out._over.add_child(out)
	return out


## What comes next stands: the picture goes.
func let_go() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not Motion.animating():
		_over.queue_free()
		return
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, FADE_S)
	tw.tween_callback(_over.queue_free)
