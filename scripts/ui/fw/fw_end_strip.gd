class_name FwEndStrip
extends Node2D
## The torn strip of paper the word of a fight that is over is sprayed on (`FwEndStamp`). Drawn round its own middle.

const HALF := Vector2(520.0, 142.0)
const STEP := 22.0
const ROUGH := 7.0  ## how far its long edges are torn
const ENDS := 26.0  ## and its short ones
const SHADOW_AT := Vector2(5.0, 11.0)
const SHADOW_ALPHA := 0.5
const SEED := "end_strip"

var _ring := PackedVector2Array()


func _init() -> void:
	var rng := FwRng8.keyed(SEED)
	var across := int(HALF.x * 2.0 / STEP)
	var down := int(HALF.y * 2.0 / STEP)
	for i in across:
		_ring.append(Vector2(-HALF.x + STEP * i, -HALF.y + rng.next() * ROUGH))
	for i in down:
		_ring.append(Vector2(HALF.x - rng.next() * ENDS, -HALF.y + STEP * i))
	for i in across:
		_ring.append(Vector2(HALF.x - STEP * i, HALF.y - rng.next() * ROUGH))
	for i in down:
		_ring.append(Vector2(-HALF.x + rng.next() * ENDS, HALF.y - STEP * i))


func _draw() -> void:
	draw_set_transform(SHADOW_AT)
	draw_colored_polygon(_ring, Color(Palette.INK, SHADOW_ALPHA))
	draw_set_transform(Vector2.ZERO)
	draw_colored_polygon(_ring, Color(String(FwWheelSvg.glyphs()["WV"]["ink"])))
	draw_polyline(_ring + PackedVector2Array([_ring[0]]), Color(String(FwWheelSvg.glyphs()["WV"]["paper"])), ROUGH, true)
