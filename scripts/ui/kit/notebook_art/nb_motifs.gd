class_name NbMotifs
extends RefCounted
## NB1e / NB1h: the painted cyberpunk motif library of the notebook cover, all made by code (no image files, no people: heads are
## skulls and robot / mech heads). NB1h: each motif is an illustration painted by `NbPainter` (layered silhouette, region shading,
## rim light and glints, recesses, heavy outer and thin inner ink, seams / bolts / vents / cracks / circuit traces, spray grit; see
## `NbMotifArt`, `NbMotifSmall`), rendered once per (motif, key, pixel size, colours) at TEX_SCALE x its on-screen size into a cached
## texture, then drawn with a couple of running drips on top.
##
## `NbMotifs.draw(ci, id, s, col, col2, key)` paints motif `id` (an `Id`) centred on the canvas item's current origin, within about
## +-s * REACH px (call under `draw_set_transform`). `col` is the main paint, `col2` the accent (eyes, lights, traces). Pure function
## of its arguments (the scatter uses NbHash with `key`). Legal inside any draw callback.

enum Id { SKULL, GEAR, CHIP, BOLT, ROBOT, MECH, EYE, CIRCUIT, CAN, LOCK, TERMINAL, ANTENNA }
const COUNT := 12
const NAMES: Array[String] = ["skull", "gear", "chip", "bolt", "robot", "mech", "eye", "circuit", "can", "lock", "terminal", "antenna"]
const INK := NbPainter.INK
## The painted image reaches this many half-sizes from the centre (overspray included).
const REACH := 1.15
## The texture is painted at this multiple of the motif's on-screen size, its pixel half-size rounded up to QUANT_PX steps (so a
## cover drawn at nearly the same size reuses the texture) and kept within HALF_PX.
const TEX_SCALE := 2.0
const QUANT_PX := 4
const HALF_PX := Vector2i(8, 480)
const CACHE_MAX := 160
## Each texture is painted at this multiple of its pixel size and filtered down (smooth edges).
const SUPERSAMPLE := 2
## Drips under the motif: the longest share of s.
const DRIP_LEN_K := Vector2(0.18, 0.55)
## Motifs that let no drip run off their bottom (the spray can and the antenna).
const NO_DRIPS: Array[int] = [Id.CAN, Id.ANTENNA]

static var _cache: Dictionary = {}
static var _hits: int = 0
static var _misses: int = 0


## Paints motif `id` of half-size `s` (px) at the origin of the canvas item's current transform.
## NB1i: `hero` paints the cover's one extra-large image with its hero-scale detail layers.
static func draw(ci: CanvasItem, id: int, s: float, col: Color, col2: Color, key: int, hero: bool = false) -> void:
	var tex: ImageTexture = texture(id, half_px_for(s * screen_scale(ci)), col, col2, key, hero)
	var r: float = s * REACH
	ci.draw_texture_rect(tex, Rect2(-r, -r, r * 2.0, r * 2.0), false)
	if not NO_DRIPS.has(id):
		var n: int = 1 + NbHash.index(key, 5, 2)
		for i in n:
			var x: float = NbHash.range_f(key, 11 + i, -0.4, 0.4) * s
			var l: float = NbHash.range_f(key, 21 + i, DRIP_LEN_K.x, DRIP_LEN_K.y) * s
			GraffitiTitle.draw_drip(ci, Vector2(x, s * 0.82), l, int(s * 0.7), col)


## The bounding half-extent factor of every motif (they all stay inside s * this).
static func reach() -> float:
	return REACH


## The canvas item's on-screen scale (1 outside the tree).
static func screen_scale(ci: CanvasItem) -> float:
	if ci == null or not ci.is_inside_tree():
		return 1.0
	var sc: Vector2 = ci.get_global_transform_with_canvas().get_scale().abs()
	return maxf(maxf(sc.x, sc.y), 0.01)


## The texture's pixel half-size for a motif of on-screen half-size `screen_s` px.
static func half_px_for(screen_s: float) -> int:
	var px: int = int(ceil(screen_s * TEX_SCALE / float(QUANT_PX))) * QUANT_PX
	return clampi(px, HALF_PX.x, HALF_PX.y)


## The cached painted texture of a motif (painted on the first call).
static func texture(id: int, half_px: int, col: Color, col2: Color, key: int, hero: bool = false) -> ImageTexture:
	var ck: String = "%d|%d|%d|%s|%s|%d" % [id, half_px, key, col.to_html(), col2.to_html(), 1 if hero else 0]
	if _cache.has(ck):
		_hits += 1
		return _cache[ck]
	_misses += 1
	var tex := ImageTexture.create_from_image(render(id, half_px, col, col2, key, hero))
	if _cache.size() >= CACHE_MAX:
		_cache.clear()
	_cache[ck] = tex
	return tex


## Cache counters: {"size", "hits", "misses"}.
static func cache_stats() -> Dictionary:
	return {"size": _cache.size(), "hits": _hits, "misses": _misses}


static func clear_cache() -> void:
	_cache.clear()
	_hits = 0
	_misses = 0


## Paints motif `id` at pixel half-size `half_px` into a new image (uncached; pure).
static func render(id: int, half_px: int, col: Color, col2: Color, key: int, hero: bool = false) -> Image:
	var p := NbPainter.new(float(half_px), REACH, SUPERSAMPLE)
	p.hero = hero and float(half_px) >= NbMotifArt.HERO_PX  # NB1i: the hero layers only where the size holds them
	match id:
		Id.SKULL:
			NbMotifArt.skull(p, col, col2, key)
		Id.ROBOT:
			NbMotifArt.robot(p, col, col2, key)
		Id.MECH:
			NbMotifArt.mech(p, col, col2, key)
		Id.GEAR:
			NbMotifSmall.gear(p, col, col2, key)
		Id.CHIP:
			NbMotifSmall.chip(p, col, col2, key)
		Id.BOLT:
			NbMotifSmall.bolt(p, col, col2, key)
		Id.EYE:
			NbMotifSmall.eye(p, col, col2, key)
		Id.CIRCUIT:
			NbMotifSmall.circuit(p, col, col2, key)
		Id.CAN:
			NbMotifSmall.can(p, col, col2, key)
		Id.LOCK:
			NbMotifSmall.lock(p, col, col2, key)
		Id.TERMINAL:
			NbMotifSmall.terminal(p, col, col2, key)
		_:
			NbMotifSmall.antenna(p, col, col2, key)
	return p.result()
