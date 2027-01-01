class_name TitleStickerGlitch
extends RefCounted
## A-202 title option A, SIMULATE (round 33 menu33.glitch_art, the CORRUPTED language): on a baked sticker image, the
## burst's sliced bands shifted sideways and the thin pink / green scan lines, both ONLY inside the lettering (the
## ink keyline's area): the white die-cut and the image's alpha never change, so calm and burst frames share one
## silhouette (the die-cut of the clean word). The pink / green split ghosts are drawn by TitleStickerCanvas.
## Decoration randomness from KitNoise (never the game's RNG). Pure image work, view only.

## KitNoise channels of the bands and lines.
const CH_BAND_Y := 1
const CH_BAND_H := 2
const CH_BAND_DX := 3
const CH_BAND_SIGN := 4
const CH_LINE_Y := 5
const CH_LINE_H := 6
## Seed base per phase (the concept's random.Random(1000 + phase)).
const PHASE_SEED := 1000
## A band's start keeps this many 1x px above the fill's bottom.
const BAND_FOOT := 6.0


## `art` with the glitch of `phase` at `strength` (0 = unchanged); `letters` and `fill` are masks the same size (alpha
## or white > half = inside). Returns a new image; the alpha is `art`'s.
static func apply(art: Image, letters: Image, fill: Image, phase: int, strength: float, look: TitleStickerLook) -> Image:
	var out: Image = art.duplicate() as Image
	if strength <= 0.0:
		return out
	var s: float = look.scale_k
	var bb: Rect2i = fill.get_used_rect()
	if not bb.has_area():
		return out
	var sd: int = PHASE_SEED + phase
	var bands: int = int(look.band_k * strength - 0.5)
	for k in bands:
		var room: int = maxi(1, bb.size.y - int(BAND_FOOT * s))
		var y0: int = bb.position.y + int(KitNoise.h01(sd, k, CH_BAND_Y) * float(room))
		var bh: int = maxi(1, roundi(lerpf(look.band_h.x, look.band_h.y, KitNoise.h01(sd, k, CH_BAND_H)) * s))
		var side: float = -1.0 if KitNoise.h01(sd, k, CH_BAND_SIGN) < 0.5 else 1.0
		var dx: int = roundi(side * lerpf(look.band_shift.x, look.band_shift.y, KitNoise.h01(sd, k, CH_BAND_DX)) * s * strength)
		var src: Image = out.duplicate() as Image
		for y in range(y0, mini(y0 + bh, out.get_height())):
			for x in out.get_width():
				var tx: int = x + dx
				if tx < 0 or tx >= out.get_width():
					continue
				if inside(letters, x, y) and inside(letters, tx, y):
					out.set_pixel(tx, y, src.get_pixel(x, y))
	var lines: int = int(look.line_base + look.line_k * strength)
	var grow: int = roundi(look.line_grow_px * s)
	for k in lines:
		var y: int = bb.position.y + int(KitNoise.h01(sd, k, CH_LINE_Y) * float(bb.size.y))
		var th: int = maxi(1, roundi(lerpf(look.line_h.x, look.line_h.y, KitNoise.h01(sd, k, CH_LINE_H)) * s))
		var col: Color = Palette.RING_GLITCH_PINK if k % 2 == 0 else Palette.RING_CORRUPT
		for yy in range(y, mini(y + th, out.get_height())):
			for x in range(bb.position.x, bb.end.x):
				if inside(letters, x, yy) and _near(fill, x, yy, grow):
					out.set_pixel(x, yy, Color(col, out.get_pixel(x, yy).a))
	keep_alpha(out, art)
	return out


## True where mask `m` covers (x, y).
static func inside(m: Image, x: int, y: int) -> bool:
	if x < 0 or y < 0 or x >= m.get_width() or y >= m.get_height():
		return false
	return m.get_pixel(x, y).a > 0.5


## Sets `img`'s alpha to `from`'s everywhere (the die-cut of the clean word: one silhouette for every frame).
static func keep_alpha(img: Image, from: Image) -> void:
	for y in img.get_height():
		for x in img.get_width():
			var c: Color = img.get_pixel(x, y)
			var a: float = from.get_pixel(x, y).a
			if c.a != a:
				c.a = a
				img.set_pixel(x, y, c)


static func _near(m: Image, x: int, y: int, d: int) -> bool:
	if inside(m, x, y):
		return true
	for k in range(1, d + 1):
		if inside(m, x - k, y) or inside(m, x + k, y) or inside(m, x, y - k) or inside(m, x, y + k):
			return true
	return false
