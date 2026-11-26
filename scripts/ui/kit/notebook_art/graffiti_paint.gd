class_name GraffitiPaint
extends RefCounted
## NB1.1: the graffiti title as one `CanvasItem` call, for `NotebookPieces.draw_graffiti`'s slot (no child nodes, no
## shader, so it works inside any `draw` callback): white ring + dark outer ring, a pink -> cyan fill stepped per letter
## (cyan at the left, pink at the right; the node `GraffitiTitle` has the true vertical gradient), and the same seeded
## drips as `GraffitiTitle.drips_for`, ringed like the letters. Same text + seed = same picture.
##
## `GraffitiPaint.paint(ci, base, text, px, seed)`; `base` is the text's baseline-left, as draw_graffiti's.


## Paints `text` with its baseline-left at `base`; returns the painted width (px).
static func paint(ci: CanvasItem, base: Vector2, text: String, px: int, p_seed: int = -1, drips: int = -1) -> float:
	var f := GraffitiTitle.face()
	var sd: int = NbHash.seed_of(text) if p_seed < 0 else p_seed
	var white: float = maxf(2.0, float(px) * GraffitiTitle.WHITE_K)
	var dark: float = maxf(2.0, float(px) * GraffitiTitle.DARK_K)
	var w: float = f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var list: Array = GraffitiTitle.drips_for(text, px, sd)
	if drips >= 0 and list.size() > drips:
		list = list.slice(0, drips)
	# rings first (dark outside, white inside), drips ringed the same way
	for layer in 2:
		var grow: float = (white + dark) if layer == 0 else white
		var col: Color = GraffitiTitle.OUTLINE_DARK if layer == 0 else GraffitiTitle.OUTLINE_WHITE
		ci.draw_string_outline(f, base, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, int(ceilf(grow * 2.0)), col)
		ci.draw_string(f, base, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)
		for d in list:
			_drip(ci, f, base, text, px, d, grow, col)
	# the fill, one letter at a time
	var n: int = maxi(text.length() - 1, 1)
	for i in text.length():
		var x: float = f.get_string_size(text.substr(0, i), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		var col2: Color = GraffitiTitle.COLOR_TOP.lerp(GraffitiTitle.COLOR_BOTTOM, float(i) / float(n))
		ci.draw_string(f, base + Vector2(x, 0.0), text.substr(i, 1), HORIZONTAL_ALIGNMENT_LEFT, -1, px, col2)
	for d in list:
		var o := _drip_origin(f, base, text, px, d)
		_drip_shape(ci, o, float(d[1]), px, 0.0, GraffitiTitle.COLOR_BOTTOM)
	return w


static func _drip_origin(f: Font, base: Vector2, text: String, px: int, d: Array) -> Vector2:
	var i: int = d[0]
	var x: float = f.get_string_size(text.substr(0, i), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var adv: float = f.get_string_size(text.substr(i, 1), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	return Vector2(base.x + x + adv * float(d[2]), base.y - float(px) * 0.06)


static func _drip(ci: CanvasItem, f: Font, base: Vector2, text: String, px: int, d: Array, grow: float, col: Color) -> void:
	_drip_shape(ci, _drip_origin(f, base, text, px, d), float(d[1]), px, grow, col)


static func _drip_shape(ci: CanvasItem, o: Vector2, length: float, px: int, grow: float, col: Color) -> void:
	var w: float = float(px) * GraffitiTitle.DRIP_W_K
	var top_w: float = w + grow * 2.0
	var mid_w: float = w * 0.55 + grow * 2.0
	var tip := Vector2(o.x, o.y + length)
	ci.draw_colored_polygon(PackedVector2Array([
		Vector2(o.x - top_w * 0.5, o.y - grow), Vector2(o.x + top_w * 0.5, o.y - grow),
		Vector2(o.x + mid_w * 0.5, o.y + length * 0.55), Vector2(tip.x + mid_w * 0.5, tip.y),
		Vector2(tip.x - mid_w * 0.5, tip.y), Vector2(o.x - mid_w * 0.5, o.y + length * 0.55),
	]), col)
	ci.draw_circle(tip, w * GraffitiTitle.DRIP_TIP_K + grow, col)
