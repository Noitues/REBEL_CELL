class_name RarityBand
extends RefCounted
## RAR1 (art NF50, locked): the rarity ring is a patterned band on the sticker's own inset border. The band is the body's
## contour offset in by `inset` minus the contour offset in by `inset + band` (all in base px of a 180 px card, times k);
## on it the tier pattern (kit tile, tinted the tier color) with a 1 px black outline on each shape. No ground, no edge
## line. Baked once per kind shape, box size and tier into an Image (cached). Numbers come from the kit recipe nf50.json.

const RECIPE_PATH := "res://assets/ui/rarity_ring/nf50/nf50.json"
const TILE_PATH := "res://assets/ui/rarity_ring/nf50/tex_%s_2x.png"
## Bake resolution (image px per box px); the 2x kit tile matches it.
const SS := 2

static var _recipe: Dictionary = {}
static var _tiles: Dictionary = {}
static var _cache: Dictionary = {}
static var _textures: Dictionary = {}


## The kit recipe (nf50.json), read once.
static func recipe() -> Dictionary:
	if _recipe.is_empty():
		var f: FileAccess = FileAccess.open(RECIPE_PATH, FileAccess.READ)
		if f != null:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			if parsed is Dictionary:
				_recipe = parsed
	return _recipe


## True for the tiers that carry a band (common, starter and junk have none).
static func has_band(tier: String) -> bool:
	return recipe().get("tiers", []).has(tier)


## The band's inset and width in px of a sticker of scale `k`.
static func inset_px(k: float) -> float:
	return float(recipe().get("inset_base", 2.0)) * k


static func band_px(k: float) -> float:
	return float(recipe().get("band_base", 9.72)) * k


static func outline_px(k: float) -> float:
	return float(recipe().get("outline_base", 1.0)) * k


## The tier's pattern color.
static func tier_color(tier: String) -> Color:
	var rgb: Array = recipe().get("tier_rgb", {}).get(tier, [255, 255, 255])
	return Color(float(rgb[0]) / 255.0, float(rgb[1]) / 255.0, float(rgb[2]) / 255.0)


static func _ink() -> Color:
	var rgb: Array = recipe().get("outline_rgb", [11, 11, 16])
	return Color(float(rgb[0]) / 255.0, float(rgb[1]) / 255.0, float(rgb[2]) / 255.0)


static func _tile(tier: String) -> Image:
	if not _tiles.has(tier):
		var tex: Texture2D = load(TILE_PATH % tier) as Texture2D
		_tiles[tier] = tex.get_image() if tex != null else null
	return _tiles[tier] as Image


## Even-odd scanline fill of `polys` into a SS-scaled mask over the rect of `body` centred on the origin; 1 = inside.
static func fill_mask(polys: Array, body: Vector2) -> PackedByteArray:
	var w: int = int(ceil(body.x)) * SS
	var h: int = int(ceil(body.y)) * SS
	var mask := PackedByteArray()
	mask.resize(w * h)
	var origin := Vector2(float(w), float(h)) * 0.5
	for y in h:
		var sy: float = (float(y) + 0.5 - origin.y) / float(SS)
		var xs: Array[float] = []
		for p in polys:
			var pts: PackedVector2Array = p
			var n: int = pts.size()
			for i in n:
				var a: Vector2 = pts[i]
				var b: Vector2 = pts[(i + 1) % n]
				if (a.y <= sy) != (b.y <= sy):
					xs.append(a.x + (sy - a.y) / (b.y - a.y) * (b.x - a.x))
		xs.sort()
		var i: int = 0
		while i + 1 < xs.size():
			var x0: int = clampi(int(ceil(xs[i] * float(SS) + origin.x - 0.5)), 0, w)
			var x1: int = clampi(int(ceil(xs[i + 1] * float(SS) + origin.x - 0.5)), 0, w)
			for x in range(x0, x1):
				mask[y * w + x] = 1
			i += 2
	return mask


## The band mask (outer minus inner) of `shape` at scale `k`, grown by `grow` px (the outline clip uses +outline).
static func band_mask(shape: PackedVector2Array, body: Vector2, k: float, grow: float) -> PackedByteArray:
	var outer: Array = Geometry2D.offset_polygon(shape, -(inset_px(k) - grow), Geometry2D.JOIN_ROUND)
	var inner: Array = Geometry2D.offset_polygon(shape, -(inset_px(k) + band_px(k) + grow), Geometry2D.JOIN_ROUND)
	var mo: PackedByteArray = fill_mask(outer, body)
	if not inner.is_empty():
		var mi: PackedByteArray = fill_mask(inner, body)
		for i in mo.size():
			if mi[i] == 1:
				mo[i] = 0
	return mo


## The baked band of `shape` (the kind's body polygon, centred on the origin) for a body of `body` px at scale `k`:
## an RGBA image of the body's rect at SS x resolution (outline under the stripes), or null for a tier without a band.
## `key` names the shape (cache key with the size and tier). The pattern tiles in screen space from `anchor_px` (px from the body's centre).
static func bake(key: String, shape: PackedVector2Array, body: Vector2, k: float, tier: String, anchor_px: Vector2 = Vector2.ZERO) -> Image:
	if not has_band(tier):
		return null
	var ck: String = "%s|%d|%d|%s|%d|%d|%d" % [key, int(body.x), int(body.y), tier, int(round(k * 1000.0)), int(anchor_px.x * 100.0), int(anchor_px.y * 100.0)]
	if _cache.has(ck):
		return _cache[ck] as Image
	var w: int = int(ceil(body.x)) * SS
	var h: int = int(ceil(body.y)) * SS
	var band: PackedByteArray = band_mask(shape, body, k, 0.0)
	var clip: PackedByteArray = band_mask(shape, body, k, outline_px(k))
	var img: Image = _paint_band(band, clip, w, h, k, tier, anchor_px)
	if img != null:
		_cache[ck] = img
	return img


## Exact Euclidean distance (image px) of every set pixel of `mask` to the nearest clear pixel (0 for a clear one); the border of the
## image counts as clear. Felzenszwalb's two-pass transform.
static func inside_distance(mask: PackedByteArray, w: int, h: int) -> PackedFloat64Array:
	var inf: float = 1.0e9
	var g := PackedFloat64Array()
	g.resize(w * h)
	for y in h:
		for x in w:
			var edge: bool = x == 0 or y == 0 or x == w - 1 or y == h - 1
			g[y * w + x] = 0.0 if mask[y * w + x] == 0 else (1.0 if edge else inf)
	var n: int = maxi(w, h)
	var f := PackedFloat64Array()
	f.resize(n)
	var d := PackedFloat64Array()
	d.resize(n)
	var v := PackedInt32Array()
	v.resize(n)
	var z := PackedFloat64Array()
	z.resize(n + 1)
	for pass_i in 2:
		var lines: int = h if pass_i == 0 else w
		var len_: int = w if pass_i == 0 else h
		for l in lines:
			for i in len_:
				f[i] = g[(l * w + i) if pass_i == 0 else (i * w + l)]
			var k: int = 0
			v[0] = 0
			z[0] = -inf
			z[1] = inf
			for q in range(1, len_):
				var s: float = 0.0
				while true:
					var vk: int = v[k]
					s = ((f[q] + float(q * q)) - (f[vk] + float(vk * vk))) / float(2 * q - 2 * vk)
					if s <= z[k]:
						k -= 1
					else:
						break
				k += 1
				v[k] = q
				z[k] = s
				z[k + 1] = inf
			k = 0
			for q in len_:
				while z[k + 1] < float(q):
					k += 1
				var dq: float = float(q - v[k])
				d[q] = dq * dq + f[v[k]]
			for i in len_:
				g[(l * w + i) if pass_i == 0 else (i * w + l)] = d[i]
	for i in w * h:
		g[i] = sqrt(g[i]) if mask[i] == 1 else 0.0
	return g


## The band masks of a die-cut given as an alpha image (RAR2: a card face's own silhouette), at SS x its size, for scale `k`
## (image px per base px, 1 SS px = 1/SS): [band, clip, w, h]. A pixel is inside the offset(-r) contour when its distance to the
## outside is at least r.
static func alpha_masks(alpha: Image, k: float) -> Array:
	var src: Image = alpha.duplicate()
	src.convert(Image.FORMAT_RGBA8)
	src.resize(src.get_width() * SS, src.get_height() * SS, Image.INTERPOLATE_BILINEAR)
	var w: int = src.get_width()
	var h: int = src.get_height()
	var sil := PackedByteArray()
	sil.resize(w * h)
	for y in h:
		for x in w:
			if src.get_pixel(x, y).a > 0.5:
				sil[y * w + x] = 1
	var dist: PackedFloat64Array = inside_distance(sil, w, h)
	var s: float = float(SS)
	var outer_r: float = inset_px(k) * s
	var inner_r: float = (inset_px(k) + band_px(k)) * s
	var o: float = outline_px(k) * s
	var band := PackedByteArray()
	band.resize(w * h)
	var clip := PackedByteArray()
	clip.resize(w * h)
	for i in w * h:
		var dd: float = dist[i] - 0.5
		if dd >= outer_r and dd < inner_r:
			band[i] = 1
		if dd >= outer_r - o and dd < inner_r + o:
			clip[i] = 1
	return [band, clip, w, h]


## RAR2: the baked band of a card face from its silhouette `alpha` (the face's die-cut alpha, any size) at scale `k` (face px per base px
## of the 180 px card). RGBA at SS x the alpha's size, or null for a tier without a band. The pattern tiles from the canvas corner (the
## image's top-left), the same convention as the sticker path. `key` names the face (cache key with tier and scale).
static func bake_alpha(key: String, alpha: Image, k: float, tier: String) -> Image:
	if not has_band(tier):
		return null
	var ck: String = "a|%s|%s|%d|%d|%d" % [key, tier, int(round(k * 1000.0)), alpha.get_width(), alpha.get_height()]
	if _cache.has(ck):
		return _cache[ck] as Image
	var m: Array = alpha_masks(alpha, k)
	var w: int = int(m[2])
	var h: int = int(m[3])
	var img: Image = _paint_band(m[0], m[1], w, h, k, tier, -Vector2(float(w), float(h)) * 0.5 / float(SS))
	if img != null:
		_cache[ck] = img
	return img


## Tiles the tier pattern over `band` (tile origin at `anchor_px` from the image centre), outlines the clipped stripes in `clip`.
static func _paint_band(band: PackedByteArray, clip: PackedByteArray, w: int, h: int, k: float, tier: String, anchor_px: Vector2) -> Image:
	var tile: Image = _tile(tier)
	if tile == null:
		return null
	var tw: int = tile.get_width()
	var th: int = tile.get_height()
	var tile_px: float = float(recipe().get("tile_base", 48)) * k * float(SS)  # tile size in image px
	var stripes := PackedByteArray()   # tile alpha 0..255 times the band
	stripes.resize(w * h)
	var cx: float = float(w) * 0.5
	var cy: float = float(h) * 0.5
	for y in h:
		for x in w:
			if band[y * w + x] == 0:
				continue
			var u: int = posmod(int(floor((float(x) + 0.5 - cx - anchor_px.x * float(SS)) / tile_px * float(tw))), tw)
			var v: int = posmod(int(floor((float(y) + 0.5 - cy - anchor_px.y * float(SS)) / tile_px * float(th))), th)
			stripes[y * w + x] = int(round(tile.get_pixel(u, v).a * 255.0))
	var r: int = maxi(1, int(round(outline_px(k) * float(SS))))
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	var ink: Color = _ink()
	var col: Color = tier_color(tier)
	var r2: int = r * r
	for y in h:
		for x in w:
			var i: int = y * w + x
			if clip[i] == 0:
				continue
			var sa: float = float(stripes[i]) / 255.0
			var oa: float = 0.0
			if sa >= 1.0:
				oa = 1.0
			else:
				oa = _dilated(stripes, w, h, x, y, r, r2)
			var a: float = sa + oa * (1.0 - sa)
			if a <= 0.0:
				continue
			var rgb: Color = (col * sa + ink * (oa * (1.0 - sa))) / a
			img.set_pixel(x, y, Color(rgb.r, rgb.g, rgb.b, a))
	return img


## 1 when any stripe pixel (alpha above half) lies within `r` px of (x, y).
static func _dilated(stripes: PackedByteArray, w: int, h: int, x: int, y: int, r: int, r2: int) -> float:
	for dy in range(-r, r + 1):
		var yy: int = y + dy
		if yy < 0 or yy >= h:
			continue
		for dx in range(-r, r + 1):
			if dx * dx + dy * dy > r2:
				continue
			var xx: int = x + dx
			if xx >= 0 and xx < w and stripes[yy * w + xx] > 127:
				return 1.0
	return 0.0


## Paints the band onto `ci` (origin = the body's centre, already transformed).
static func draw(ci: CanvasItem, key: String, shape: PackedVector2Array, body: Vector2, k: float, tier: String, anchor_px: Vector2 = Vector2.ZERO) -> void:
	var img: Image = bake(key, shape, body, k, tier, anchor_px)
	if img == null:
		return
	if not _textures.has(img):
		_textures[img] = ImageTexture.create_from_image(img)
	var tex: ImageTexture = _textures[img] as ImageTexture
	var sz := Vector2(float(img.get_width()), float(img.get_height())) / float(SS)
	ci.draw_texture_rect(tex, Rect2(-sz * 0.5, sz), false)
