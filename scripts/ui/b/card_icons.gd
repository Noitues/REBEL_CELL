class_name CardIcons
extends RefCounted
## Draws a card's pictogram (CardIconLook): the 256 px white-on-transparent PNG named by the look's card -> icon map,
## with the plate's soft dark drop and, when asked, a dark keyline. Static and stateless (a texture cache only); callers
## draw inside their own `draw` callback and fall back to the kind silhouette when `draw` returns false. The drawn
## texture is a mipmapped copy made once per icon at load (like BHqLook.glyph_mipmapped: the .import files are not in
## git, so the import settings cannot carry mipmaps); a caller drawing it small sets its CanvasItem's texture_filter to
## TEXTURE_FILTER_LINEAR_WITH_MIPMAPS (`MIP_FILTER`).

const MIP_FILTER := CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

static var _cache: Dictionary = {}


## The pictogram texture of card `proto` with mipmaps (null when the look has no icon for it or the file is missing).
static func texture(look: CardIconLook, proto: String) -> Texture2D:
	if look == null:
		return null
	var id: String = look.icon_of(proto)
	if id == "":
		return null
	var p: String = look.icon_dir.path_join(id + ".png")
	if not _cache.has(p):
		_cache[p] = _mipmapped(load(p) as Texture2D) if ResourceLoader.exists(p) else null
	return _cache[p]


## A copy of `src` with mipmaps (`src` itself when its image cannot be read).
static func _mipmapped(src: Texture2D) -> Texture2D:
	var img: Image = src.get_image() if src != null else null
	if img == null or img.is_empty():
		return src
	img.decompress()
	if not img.has_mipmaps():
		img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## True when card `proto` has a pictogram.
static func has(look: CardIconLook, proto: String) -> bool:
	return texture(look, proto) != null


## Draws card `proto`'s pictogram in a square box of `box` px centred on `at` (current transform): the drop, the keyline
## (`keyline_share` of the box; 0 = none), then the fill. `tint` multiplies the fill (a greyed card passes its grey).
## False when the card has no pictogram (nothing drawn).
static func draw(ci: CanvasItem, look: CardIconLook, proto: String, at: Vector2, box: float, keyline_share: float = 0.0,
		tint: Color = Palette.NO_TINT) -> bool:
	var tex: Texture2D = texture(look, proto)
	if tex == null:
		return false
	var r := Rect2(at - Vector2(box, box) * 0.5, Vector2(box, box))
	var ink := Color(look.drop_ink, look.drop_ink.a * look.drop_alpha * tint.a)
	ci.draw_texture_rect(tex, Rect2(r.position + look.drop_offset * box, r.size), false, ink)
	if keyline_share > 0.0:
		var o: float = maxf(1.0, box * keyline_share)
		var key := Color(look.drop_ink, look.drop_ink.a * tint.a)
		for k in look.keyline_steps:
			ci.draw_texture_rect(tex, Rect2(r.position + Vector2.from_angle(TAU * k / look.keyline_steps) * o, r.size), false, key)
	ci.draw_texture_rect(tex, r, false, look.fill * tint)
	return true
