class_name FwTornRing
extends RefCounted
## FW9: a stroked ring with the reference's torn edge (filter wvTornP k: feDisplacementMap scale 8 over the kit's tornp_disp_k map).
## The same technique as the wedge paint (FwWedgePaint): output(p) = ring(p + scale * (map(p) - .5)), the map read at the pixel's
## absolute frame position (an SVG turbulence is generated in user space), no SVG filter. The ring is analytic (1 px smoothstep).
## The biohazard glyph inside is a separate placement and is not touched. Views never change state: this only draws.

const TORNP_SCALE := 8.0   ## textures.json tornP.scale (FwWedgePaint.TORNP_SCALE)
const EDGE_PX := 1.0       ## anti-alias width of the analytic edge

static var _cache: Dictionary = {}


## The wvTornP wedge index of a placement's filter list (the digit after "wvTornP"), or -1 when it carries none.
static func filter_k(filters: Array) -> int:
	for f: Variant in filters:
		var s: String = String(f)
		if s.begins_with("wvTornP") and s.length() > 7 and s.substr(7).is_valid_int():
			return int(s.substr(7)) % 4
	return -1


## Draws the ring at `pos` (frame px), radius `r`, stroke `width` through the torn map `k`.
static func draw(ci: CanvasItem, pos: Vector2, r: float, width: float, col: Color, k: int) -> void:
	var key: String = "%.2f:%.2f:%.2f:%d" % [pos.x, pos.y, r, k] + ":%.2f" % width
	if not _cache.has(key):
		_cache[key] = _bake(pos, r, width, k)
	var e: Dictionary = _cache[key]
	ci.draw_texture(e["tex"] as Texture2D, e["off"] as Vector2, col)


static func _bake(pos: Vector2, r: float, width: float, k: int) -> Dictionary:
	var pad: float = TORNP_SCALE * 0.5 + 3.0
	var half: float = r + width * 0.5 + pad
	var x0: int = int(floorf(pos.x - half))
	var y0: int = int(floorf(pos.y - half))
	var n: int = int(ceilf(half * 2.0)) + 2
	var map: Dictionary = FwKit.pixels("textures/tornp_disp_%d.png" % k)
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var ux: int = x0 + x
			var uy: int = y0 + y
			var q := Vector2(float(ux) + 0.5 + TORNP_SCALE * (FwWedgePaint._px(map, ux, uy, 0) - 0.5),
					float(uy) + 0.5 + TORNP_SCALE * (FwWedgePaint._px(map, ux, uy, 1) - 0.5))
			var d: float = absf(q.distance_to(pos) - r) - width * 0.5
			var a: float = clampf(0.5 - d / EDGE_PX, 0.0, 1.0)
			if a > 0.0:
				img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	return {"tex": ImageTexture.create_from_image(img), "off": Vector2(float(x0), float(y0)) - Vector2.ZERO}
