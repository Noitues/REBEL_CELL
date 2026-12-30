class_name StickerUsed
extends Control
## A sticker that was pressed is used up: it slams down in its own place and comes apart into bits (designer, 2026-12-30). A press ends it.
## Without motion it is simply gone.

const LIFT := 1.16
const SLAM := 0.09
## It hits hard.
const SLAM_TRANS := Tween.TRANS_QUAD
const SLAM_EASE := Tween.EASE_IN
const APART := 0.45
const CELL := 7.0
const FALL := 90.0

var _bits: FallingBits
var _tween: Tween


## Uses up `sticker`, drawn under `layer`. The sticker itself is hidden from now on.
static func play(layer: Control, sticker: VerbSticker) -> StickerUsed:
	var pic := sticker.picture()
	sticker.modulate.a = 0.0
	if pic.is_empty() or not Motion.animating() or not Motion.camera_moves_allowed():
		return null
	var u := StickerUsed.new()
	u._bits = FallingBits.new()
	layer.add_child(u)
	u.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var to_layer := layer.get_global_transform().affine_inverse() * sticker.get_global_transform()
	var at: Rect2 = pic["rect"]
	u.position = to_layer * at.get_center()
	u.rotation = to_layer.get_rotation()
	u.add_child(u._bits)
	u._bits.setup(pic["texture"], Rect2(-at.size * 0.5, at.size), at.size.y * 0.5 + FALL, CELL)
	u.scale = Vector2.ONE * LIFT
	u._tween = u.create_tween()
	u._tween.tween_property(u, ^"scale", Vector2.ONE, SLAM).set_trans(SLAM_TRANS).set_ease(SLAM_EASE)
	u._tween.tween_method(u._bits.set_k, 0.0, 1.0, APART)
	u._tween.tween_callback(u.queue_free)
	MotionSkip.register_passive(u)
	return u


## MotionSkip: it still comes apart.
func motion_running() -> bool:
	return _tween != null and _tween.is_running()


## MotionSkip: gone at once.
func complete_motion() -> void:
	if _tween != null:
		_tween.kill()
	queue_free()
