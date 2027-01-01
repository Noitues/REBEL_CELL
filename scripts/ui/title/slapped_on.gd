class_name SlappedOn
extends Node
## Stickers that come back after a flight are slapped on in their places, one after the other, the first with a pause after it. Any press that ends
## another motion ends this too.

const FROM := 1.35
const SECONDS := 0.12
const SHOWS := 0.04
const FIRST := 0.1
const GAP := 0.05

var _tweens: Array[Tween] = []


## Slaps `stickers` on. Without motion they are simply there.
static func play(stickers: Array[VerbSticker]) -> void:
	if stickers.is_empty() or not Motion.animating():
		return
	var s := SlappedOn.new()
	stickers[0].add_child(s)
	for i in stickers.size():
		s._slap(stickers[i], GAP * i + (FIRST if i > 0 else 0.0))
	MotionSkip.register_passive(s)


func _slap(v: VerbSticker, after: float) -> void:
	v.pivot_offset = v.size * 0.5
	v.modulate.a = 0.0
	v.scale = Vector2.ONE * FROM
	var t := v.create_tween()
	t.tween_interval(after)
	t.tween_property(v, ^"modulate:a", 1.0, SHOWS)
	t.parallel().tween_property(v, ^"scale", Vector2.ONE, SECONDS).set_trans(StickerUsed.SLAM_TRANS).set_ease(StickerUsed.SLAM_EASE)
	_tweens.append(t)


## MotionSkip: one is still on its way.
func motion_running() -> bool:
	return _tweens.any(func(t: Tween) -> bool: return t.is_running())


## MotionSkip: all are on.
func complete_motion() -> void:
	for t in _tweens:
		if t.is_running():
			t.custom_step(FIRST + GAP * _tweens.size() + SECONDS)
