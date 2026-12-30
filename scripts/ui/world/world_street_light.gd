class_name WorldStreetLight
extends RefCounted
## The light on the fronts of one street as a picture: across = metres along the street, up = metres of height. Every lamp, shop and sign lays a soft pool
## of its own colour on the wall round it; where nothing shines a wall stays dark. Pure: the same lamps and signs give the same picture.

## Metres of a texel, and what the picture spans: from -SPAN to SPAN along the street, HIGH up.
const TEXEL := 2.0
const SPAN := 512.0
const HIGH := 128.0
## The picture holds up to so much light.
const MOST := 2.0

var _wide := int(SPAN * 2.0 / TEXEL)
var _high := int(HIGH / TEXEL)
var _sum := PackedVector3Array()


func _init() -> void:
	_sum.resize(_wide * _high)


## Light of `color`, `strong` at `at` (along, up) with its half axes `reach` (metres); it falls softly to nothing at its rim.
func pool(at: Vector2, reach: Vector2, color: Color, strong: float) -> void:
	var c := Vector3(color.r, color.g, color.b) * strong
	var from := Vector2i(((at - reach + Vector2(SPAN, 0)) / TEXEL).floor()).max(Vector2i.ZERO)
	var to := Vector2i(((at + reach + Vector2(SPAN, 0)) / TEXEL).ceil()).min(Vector2i(_wide - 1, _high - 1))
	for y in range(from.y, to.y + 1):
		for x in range(from.x, to.x + 1):
			var d := ((Vector2(x + 0.5, y + 0.5) * TEXEL - Vector2(SPAN, 0) - at) / reach).length_squared()
			if d < 1.0:
				_sum[y * _wide + x] += c * (1.0 - d) * (1.0 - d)


## The light at `at` (along, up), for tests.
func at(p: Vector2) -> Vector3:
	var i := Vector2i(((p + Vector2(SPAN, 0)) / TEXEL).floor())
	return _sum[i.y * _wide + i.x] if i.x >= 0 and i.y >= 0 and i.x < _wide and i.y < _high else Vector3.ZERO


func texture() -> ImageTexture:
	var bytes := PackedByteArray()
	bytes.resize(_sum.size() * 3)
	for i in _sum.size():
		for k in 3:
			bytes[i * 3 + k] = int(clampf(sqrt(_sum[i][k] / MOST), 0.0, 1.0) * 255.0)  # the root: dark steps stay fine
	return ImageTexture.create_from_image(Image.create_from_data(_wide, _high, false, Image.FORMAT_RGB8, bytes))
