class_name HeldPicture
extends CanvasLayer
## The last picture stands still while the next scene is built under it, then lets it through. A save's stamp waits for it (`Fx.hold_saved`). Until every screen stands in the World.

const OVER_ALL := 99
const DRAWN := 2
const SECONDS := 0.3

var _picture := TextureRect.new()
var _drawn := 0
var _t := 0.0


## Holds what `node`'s window shows now. Null where nothing is drawn or nothing moves.
static func hold(node: Node) -> HeldPicture:
	if DisplayServer.get_name() == "headless" or not Motion.animating():
		return null
	var h := HeldPicture.new()
	h.layer = OVER_ALL
	h._picture.texture = ImageTexture.create_from_image(node.get_viewport().get_texture().get_image())
	h._picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	h._picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	h._picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(h._picture)
	node.get_tree().root.add_child(h)
	MotionSkip.register_passive(h)
	return h


## MotionSkip: it still stands.
func motion_running() -> bool:
	return not is_queued_for_deletion()


## MotionSkip: away.
func complete_motion() -> void:
	queue_free()


func _exit_tree() -> void:
	Fx.hold_saved(false)


func _process(delta: float) -> void:
	if get_tree().current_scene == null or get_tree().current_scene.scene_file_path != RunManager.HQ_SCENE:
		return
	_drawn += 1  # its first pictures are being built
	if _drawn <= DRAWN:
		return
	_t += minf(delta, EdgeLayer.LOOK.longest_step)
	_picture.modulate.a = 1.0 - smoothstep(0.0, SECONDS, _t)
	if _t >= SECONDS:
		queue_free()
