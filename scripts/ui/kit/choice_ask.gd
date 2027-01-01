class_name ChoiceAsk
extends Control
## The sign of a choice (`ChoiceMark`) that beats on its own where something still waits to be chosen. With reduced motion it lies still.

## How much larger it beats, and a beat's seconds.
const BEAT := 0.22
const BEAT_S := 0.9

var _k := 1.0
var _t := 0.0


## The sign at `at` (px of its parent), `k` times its usual size.
func _init(at: Vector2 = Vector2.ZERO, k: float = 1.0) -> void:
	name = "ChoiceAsk"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = at
	_k = k


func _process(delta: float) -> void:
	_t += delta
	scale = Vector2.ONE * (1.0 + (BEAT * maxf(0.0, sin(_t / BEAT_S * TAU)) if Motion.animating() else 0.0))


func _draw() -> void:
	ChoiceMark.draw(self, Vector2.ZERO, _k)
