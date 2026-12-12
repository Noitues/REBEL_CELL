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
	var tile: Image = _tile(tier)
	if tile == null:
		return null
	var w: int = int(ceil(body.x)) * SS
	var h: int = int(ceil(body.y)) * SS
	var band: PackedByteArray = band_mask(shape, body, k, 0.0)
	var clip: PackedByteArray = band_mask(shape, body, k, outline_px(k))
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
	_cache[ck] = img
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
