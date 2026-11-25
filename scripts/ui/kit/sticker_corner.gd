class_name StickerCorner
extends RefCounted
## PTH1 CB10 / CB11 (RW9): the one dog-ear every vinyl sticker shows. Hovering a sticker folds its top-right corner a
## little (anticipation, DefaceLook.hover_curl); selecting it opens the fold to DefaceLook.peel_curl while the sticker
## peels off from that corner and follows the cursor. Fight hand, reward page, sheets: all call `draw`. View only.

## The fold's share of the sticker's height for a sticker that is `hot` (the mouse on it) or `peel` (0..1: how far it has
## peeled; any peel > 0 counts as selected). 0 = flat.
static func share(look: DefaceLook, hot: bool, peel: float) -> float:
	if peel > 0.0:
		return lerpf(look.hover_curl, look.peel_curl, clampf(peel, 0.0, 1.0))
	return look.hover_curl if hot else 0.0


## Draws the dog-ear on `ci` (the sticker's transform is already set): the corner of `shape` folded back `share` of its
## height, in `paper` with a `keyline` along the fold. Nothing when `share` is 0.
static func draw(ci: CanvasItem, shape: PackedVector2Array, share_k: float, paper: Color, keyline: Color) -> void:
	if share_k <= 0.0:
		return
	var r: Rect2 = PencilShapes.bounds(shape)
	var k: float = r.size.y * share_k
	var corner := Vector2(r.end.x, r.position.y)
	ci.draw_colored_polygon(PackedVector2Array([corner + Vector2(-k, 0), corner + Vector2(0, k), corner + Vector2(-k, k)]),
		paper.darkened(0.15))
	ci.draw_polyline(PackedVector2Array([corner + Vector2(-k, 0), corner + Vector2(-k, k), corner + Vector2(0, k)]), keyline, 1.5)
