class_name TitleStickerShadow
extends RefCounted
## A-202 / TITLE1: the baked title stickers' own drop shadow. VerbSticker shows concept art with its finish on
## (`own_finish`: no shader shadow), so a baked word carries a soft shadow, as the concept images it replaces do: the
## die-cut's alpha, offset by the look's `shadow_offset_k` x lettering, box-blurred twice by `shadow_blur_px`, in
## Palette.VINYL_INK at `shadow_alpha` (under 0.5, so VerbSticker._opaque_rect still finds the die-cut body).


## The margin (px) a shadowed image needs on every side for `look`.
static func pad_px(look: TitleStickerLook) -> int:
	var off := look.shadow_offset_k * float(look.lettering_px)
	return ceili(maxf(absf(off.x), absf(off.y))) + look.shadow_blur_px * 2 + 1


## `img` padded by pad_px with the shadow of `cut` (an image of the same size whose alpha is the die-cut; the same
## for every frame of a word, so every frame's silhouette and shadow are identical) laid under it.
static func apply(img: Image, cut: Image, look: TitleStickerLook) -> Image:
	var pad := pad_px(look)
	var w := img.get_width() + pad * 2
	var h := img.get_height() + pad * 2
	var off := Vector2i((look.shadow_offset_k * float(look.lettering_px)).round())
	var a := PackedFloat32Array()
	a.resize(w * h)
	for y in cut.get_height():
		for x in cut.get_width():
			var sx := x + pad + off.x
			var sy := y + pad + off.y
			if sx >= 0 and sx < w and sy >= 0 and sy < h:
				a[sy * w + sx] = cut.get_pixel(x, y).a
	for i in 2:
		a = _box(a, w, h, look.shadow_blur_px, true)
		a = _box(a, w, h, look.shadow_blur_px, false)
	var out := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			out.set_pixel(x, y, Color(Palette.VINYL_INK, a[y * w + x] * look.shadow_alpha))
	var body := img.duplicate() as Image
	body.convert(Image.FORMAT_RGBA8)
	out.blend_rect(body, Rect2i(Vector2i.ZERO, body.get_size()), Vector2i(pad, pad))
	return out


## One pass of a box blur of radius `r` over `a` (w x h), along x (`along_x`) or y.
static func _box(a: PackedFloat32Array, w: int, h: int, r: int, along_x: bool) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(w * h)
	var n := float(r * 2 + 1)
	var lines := h if along_x else w
	var length := w if along_x else h
	for l in lines:
		var acc := 0.0
		for t in range(-r, r + 1):
			acc += _at(a, w, l, t, along_x, length)
		for t in length:
			out[(l * w + t) if along_x else (t * w + l)] = acc / n
			acc += _at(a, w, l, t + r + 1, along_x, length) - _at(a, w, l, t - r, along_x, length)
	return out


static func _at(a: PackedFloat32Array, w: int, l: int, t: int, along_x: bool, length: int) -> float:
	if t < 0 or t >= length:
		return 0.0
	return a[(l * w + t) if along_x else (t * w + l)]
