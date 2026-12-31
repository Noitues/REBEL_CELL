class_name NbPenMarks
extends RefCounted
## NB1.3: pen strokes the existing kit does not make. HandMarks already gives an X and a loop (circle)
## and GreasePencilMark draws any polyline as wax, so circles, underlines and boxes stay there; this adds
## the curved ARROW (a bowed shaft and a two-stroke head, ref 4) and a hand-drawn UNDERLINE swoosh.
## Every function returns strokes (PackedVector2Array) for `GreasePencilMark.add_stroke` or
## `draw_polyline`. Pure: the same arguments give the same strokes (NbHash).

const HEAD_LEN := 11.0
const SHAFT_STEPS := 14


## A bowed arrow from `a` to `b`; `bow` is the shaft's sideways bend as a share of its length (signed).
static func arrow_strokes(a: Vector2, b: Vector2, p_seed: int, bow: float = 0.2) -> Array[PackedVector2Array]:
	var d: Vector2 = b - a
	var n := Vector2(-d.y, d.x).normalized()
	var shaft := PackedVector2Array()
	for i in SHAFT_STEPS + 1:
		var t: float = float(i) / float(SHAFT_STEPS)
		var wobble: float = 0.0 if i == 0 or i == SHAFT_STEPS else (NbHash.unit(p_seed, i) - 0.5) * 1.2
		shaft.append(a.lerp(b, t) + n * (sin(t * PI) * d.length() * bow + wobble))
	var tip: Vector2 = shaft[shaft.size() - 1]
	var dir: Vector2 = (tip - shaft[shaft.size() - 3]).normalized()
	var head_a := PackedVector2Array([tip - dir.rotated(0.5) * HEAD_LEN, tip])
	var head_b := PackedVector2Array([tip - dir.rotated(-0.5) * HEAD_LEN * 0.9, tip])
	var out: Array[PackedVector2Array] = [shaft, head_a, head_b]
	return out


## A quick underline swoosh under the span from `a` (left) to `b` (right): one stroke, a tiny rise at the end.
static func underline_stroke(a: Vector2, b: Vector2, p_seed: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var n: int = 8
	for i in n + 1:
		var t: float = float(i) / float(n)
		pts.append(a.lerp(b, t) + Vector2(0.0, (NbHash.unit(p_seed, 50 + i) - 0.5) * 2.0 - sin(t * PI) * 2.0 - t * t * 3.0))
	return pts
