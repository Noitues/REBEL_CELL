class_name FwWheelParts
extends RefCounted
## The things drawn on the wheel's wedges (icons, numbers, tags, chips), each with the part of the finished layer that is its own: while the wheel
## turns each goes where its wedge goes and stays upright; what lies along the rim turns with it. View only: it draws, it changes nothing.

## How far past a thing's own radius its part reaches (px): shadows, spray and strokes.
const ROOM := 26.0
## A text's middle over its foot, share of its size.
const TEXT_UP := 0.35

var _places: Array[Dictionary] = []  # as FwWheelSvg gives them, with "part": its piece of the picture (px)


## The things of the wheel `model` (FwWheelModel.from_fight).
func _init(model: Dictionary) -> void:
	for w: Dictionary in FwWheelSvg.fragments(model)["wedges"]:
		for p: Dictionary in w.get("places", []):
			_places.append(p.duplicate())
	for p in _places:
		p["part"] = _part_of(p)


## Draws every thing of `role` ("ink" or "st") out of the finished layer `tex`, the wheel being turned by `turn`.
func draw(ci: CanvasItem, tex: Texture2D, role: String, turn: Transform2D) -> void:
	for p in _places:
		var part: PackedVector2Array = p["part"]
		if p["role"] != role or part.size() < 3:
			continue
		var uv := PackedVector2Array()
		for at in part:
			uv.append(at / tex.get_size())
		ci.draw_set_transform_matrix(_way(p, turn))
		ci.draw_colored_polygon(part, Palette.NO_TINT, uv, tex)


## Where the thing of `role` at `at` is drawn, the wheel being turned by `turn`.
func way(role: String, at: Vector2, turn: Transform2D) -> Transform2D:
	var best: Dictionary = {}
	for p in _places:
		if p["role"] == role and (best.is_empty() or _far(p, at) < _far(best, at)):
			best = p
	return turn if best.is_empty() else _way(best, turn)


## The middle of a text as FwSvgText reads it.
static func middle_of(it: Dictionary) -> Vector2:
	return (it["xf"] as Transform2D) * Vector2(float(it["x"]), float(it["y"]) - float(it["size"]) * TEXT_UP)


## The things and their parts (tests).
func places() -> Array[Dictionary]:
	return _places


static func _way(p: Dictionary, turn: Transform2D) -> Transform2D:
	var at: Vector2 = p["at"]
	return turn if p["turns"] else Transform2D(0.0, turn * at - at)


## How far `at` is out of the thing `p`: squared, less its own radius squared, so that a larger one has more room about it.
static func _far(p: Dictionary, at: Vector2) -> float:
	return at.distance_squared_to(p["at"]) - float(p["r"]) * float(p["r"])


## The square about a thing, cut where another of the same role is nearer.
func _part_of(p: Dictionary) -> PackedVector2Array:
	var at: Vector2 = p["at"]
	var half := float(p["r"]) + ROOM
	var out := PackedVector2Array([at + Vector2(-half, -half), at + Vector2(half, -half), at + Vector2(half, half), at + Vector2(-half, half)])
	for q in _places:
		var to: Vector2 = q["at"]
		if is_same(p, q) or q["role"] != p["role"] or to.is_equal_approx(at) or at.distance_to(to) > (half + float(q["r"]) + ROOM) * 1.5:
			continue
		var line := to - at
		var share := 0.5 + (float(p["r"]) ** 2 - float(q["r"]) ** 2) / (2.0 * line.length_squared())
		out = _cut(out, at + line * share, line)
	return out


## What of `poly` lies before the line through `on` that looks along `out_of`.
static func _cut(poly: PackedVector2Array, on: Vector2, out_of: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		var da := (a - on).dot(out_of)
		var db := (b - on).dot(out_of)
		if da <= 0.0:
			out.append(a)
		if (da < 0.0 and db > 0.0) or (da > 0.0 and db < 0.0):
			out.append(a.lerp(b, da / (da - db)))
	return out
