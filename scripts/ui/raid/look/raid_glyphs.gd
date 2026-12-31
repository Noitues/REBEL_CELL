class_name RaidGlyphs
extends RefCounted
## The raid glyph set (set 7, `icons_key.png`: the LOCKED glyphs reused where one exists, new proposals where not),
## copied unchanged into `assets/raid/glyphs/` (its manifest.json names the source). Each PNG is a white silhouette
## on transparent; this draws it in the bible 3.5 grammar: the fill over a dark rounded outline of
## RaidLook.outline_share x the box. Static and stateless; callers draw inside their own `draw` callback.

## The outline is the silhouette drawn this many times round its centre, in the ink.
const OUTLINE_STEPS := 12

static var _cache: Dictionary = {}


## The texture of glyph `id` (null when the set has no such file).
static func texture(look: RaidLook, id: String) -> Texture2D:
	if id == "":
		return null
	var p: String = look.glyph_dir.path_join(id + ".png")
	if not _cache.has(p):
		_cache[p] = load(p) if ResourceLoader.exists(p) else null
	return _cache[p]


## True when the set has glyph `id`.
static func has(look: RaidLook, id: String) -> bool:
	return texture(look, id) != null


## Draws glyph `id` in a square box of `box` px centred on `at`: the ink outline, then `fill`. `alpha` scales both.
## False when the glyph is missing (nothing drawn).
static func draw(ci: CanvasItem, look: RaidLook, id: String, at: Vector2, box: float, fill: Color, alpha: float = 1.0) -> bool:
	var tex: Texture2D = texture(look, id)
	if tex == null:
		return false
	var r := Rect2(at - Vector2(box, box) * 0.5, Vector2(box, box))
	var o: float = maxf(1.0, box * look.outline_share)
	var ink := Color(look.glyph_ink, look.glyph_ink.a * alpha)
	for k in OUTLINE_STEPS:
		var d: Vector2 = Vector2.from_angle(TAU * k / OUTLINE_STEPS) * o
		ci.draw_texture_rect(tex, Rect2(r.position + d, r.size), false, ink)
	ci.draw_texture_rect(tex, r, false, Color(fill, fill.a * alpha))
	return true
