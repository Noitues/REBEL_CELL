class_name FwCardTex
extends RefCounted
## FWB17 (B3d): the card face filters ThorVG cannot run (feTurbulence zine toner, f12_wax skips and displacement), rebuilt from the art-pass
## NF3 tiles (kit/textures/card_*, recipe kit/CARD_TEXTURES.md). Everything here runs once per card layer inside the card bake (FwKit.svg_texture
## caches the result, FwCardView.baked_texture bakes the card once): no per-frame cost. Tile phase is free (CARD_TEXTURES.md): each card takes
## its own offset from its id, so two cards never share grain.
##   - zine toner (item 1): the full-size `<rect filter="url(#f11tn...)">` becomes an `<image>` of the grain tile (#5d6370, alpha = speckle,
##     streak under at .25) with the rect's own box, so the clip, the dots and the paint order stay the SVG's;
##   - newsprint ground (item 2): the dark `#0d0e12` ground rect of a zine disc becomes the pre-composited card_newsprint tile (ground + toner),
##     and the toner rect on top is dropped (its colour is the dot colour, so it only ever painted the ground and the wash);
##   - wax (item 3): a `<g filter="url(#f12_wax)">` group is rendered alone, multiplied by card_wax_skip and displaced by card_wax_disp
##     (3.2 local units x (RG - .5)), then laid over the layer rendered without it.

const TILE_DIR := "textures/"
const ZINE_NAME := "card_zine_grain"
const NEWSPRINT_NAME := "card_newsprint"
const WAX_SKIP_NAME := "card_wax_skip"
const WAX_DISP_NAME := "card_wax_disp"
const WAX_ID := "f12_wax"
const TONER_RE := '<rect ([^>]*)filter="url\\(#f11tn\\w+\\)"([^>]*)/>'
const GROUND_RE := '<rect x="-144" y="-144" width="288" height="288" fill="#0d0e12"/>'
const ROOT_XF_RE := 'translate\\(([-0-9.]+),([-0-9.]+)\\) scale\\(([0-9.]+)\\)'
const SPECK_TONE := "#5d6370"
const PHASE_MIX := 40503

static var _tile_cache: Dictionary = {}
## The capture tool switches the passes off to draw the "before" face; the game never does.
static var enabled: bool = true


## True when the layer text carries something this class repairs.
static func wants(svg: String) -> bool:
	return svg.contains("filter=\"url(#f11tn") or svg.contains("filter=\"url(#%s)\"><" % WAX_ID) or svg.contains("filter=\"url(#%s)\">\n" % WAX_ID)


## The layer text with the zine toner and the newsprint ground replaced by `<image>` tiles. `card_id` seeds the tile phase.
static func zine_svg(svg: String, card_id: String) -> String:
	if not enabled or not svg.contains("filter=\"url(#f11tn"):
		return svg
	var unit_px: float = _root_scale(svg)
	var toner := RegEx.new()
	toner.compile(TONER_RE)
	var m: RegExMatch = toner.search(svg)
	if m == null:
		return svg
	var box: Dictionary = _box(m.get_string())
	var ground_at: int = svg.find(GROUND_RE)
	if ground_at >= 0:
		# newsprint: ground + toner pre-composited; the radial wash and the dot circles above it stay vector, the toner rect is dropped
		var g_box: Dictionary = {"x": -144.0, "y": -144.0, "w": 288.0, "h": 288.0}
		var uri: String = _uri(_crop(NEWSPRINT_NAME, card_id, g_box, unit_px, false))
		svg = svg.replace(GROUND_RE, _image_tag(g_box, uri))
		return toner.sub(svg, "", true)
	var gb: String = _uri(_crop(ZINE_NAME, card_id, box, unit_px, true))
	return toner.sub(svg, _image_tag(box, gb), true)


## The pieces of a layer's wax group, if any: {"rest": layer text without the group, "iso": the group alone with its ancestors, "m": local->card
## px Transform2D}. Empty Dictionary when the layer has no non-empty wax group.
static func wax_split(svg: String) -> Dictionary:
	if not enabled:
		return {}
	var open_at: int = svg.find("<g filter=\"url(#%s)\">" % WAX_ID)
	if open_at < 0:
		return {}
	var tag := RegEx.new()
	tag.compile("<(/?)(g)(\\s[^>]*?)?(/?)>")
	var stack: Array[String] = []
	var xf: Array[Transform2D] = []
	var end_at: int = -1
	var depth_at_open: int = -1
	var anc: Array[String] = []
	var m_total := Transform2D.IDENTITY
	for t in tag.search_all(svg):
		var s: int = t.get_start()
		if s < open_at:
			if t.get_string(4) == "/":
				continue
			if t.get_string(1) == "/":
				stack.pop_back()
				xf.pop_back()
			else:
				stack.append(t.get_string())
				xf.append(_xf_of(t.get_string(3)))
			continue
		if s == open_at:
			depth_at_open = stack.size()
			anc = stack.duplicate()
			for x in xf:
				m_total = m_total * x
			stack.append(t.get_string())
			xf.append(Transform2D.IDENTITY)
			continue
		if t.get_string(4) == "/":
			continue
		if t.get_string(1) == "/":
			stack.pop_back()
			if stack.size() == depth_at_open:
				end_at = t.get_end()
				break
		else:
			stack.append(t.get_string())
	if end_at < 0:
		return {}
	var group: String = svg.substr(open_at, end_at - open_at).replace(" filter=\"url(#%s)\"" % WAX_ID, "")
	var head_end: int = svg.find("</defs>") + 7
	var iso: String = svg.substr(0, head_end)
	var clips := RegEx.new()
	clips.compile("(?s)<clipPath.*?</clipPath>")
	for c in clips.search_all(svg):
		iso += c.get_string()
	iso += "".join(anc) + group + "</g>".repeat(anc.size()) + "</svg>"
	return {"rest": svg.substr(0, open_at) + svg.substr(end_at), "iso": iso, "m": m_total}


## Lays the wax group `w` (an Image rendered alone) over `base`: skip mask then displacement, both in the group's local space `m`.
static func wax_over(base: Image, w: Image, m: Transform2D, card_id: String) -> void:
	var skip: Dictionary = _tile(WAX_SKIP_NAME + "@2x")
	var disp: Dictionary = _tile(WAX_DISP_NAME + "@2x")
	if skip.is_empty() or disp.is_empty():
		return
	var unit_px: float = m.get_scale().x
	if unit_px <= 0.0:
		return
	var inv: Transform2D = m.affine_inverse()
	var lin := Transform2D(m.x, m.y, Vector2.ZERO)
	var amp: float = _meta(WAX_DISP_NAME, "scale", 3.2)
	var ph: Vector2 = _phase(card_id, 1)
	var wid: int = w.get_width()
	var hei: int = w.get_height()
	var out := Image.create(wid, hei, false, Image.FORMAT_RGBA8)
	# a pixel takes its colour from no farther than `amp` away: off the group there is nothing to move
	var px: PackedByteArray = w.get_data()
	var off: int = ceili(absf(amp) * 0.75 * (lin.x.length() + lin.y.length())) + 2
	var used: Rect2i = w.get_used_rect().grow(off).intersection(Rect2i(0, 0, wid, hei))
	for y in range(used.position.y, used.end.y):
		for x in range(used.position.x, used.end.x):
			var p := Vector2(x + 0.5, y + 0.5)
			var q: Vector2 = inv * p
			var d: Color = _sample(disp, q + ph)
			var src_p: Vector2 = p + lin * (amp * Vector2(d.r - 0.5, d.g - 0.5))
			if src_p.x < 0.0 or src_p.y < 0.0 or src_p.x >= wid or src_p.y >= hei:
				continue
			var x0: int = clampi(int(floor(src_p.x - 0.5)), 0, wid - 1)
			var x1: int = mini(x0 + 1, wid - 1)
			var row0: int = clampi(int(floor(src_p.y - 0.5)), 0, hei - 1)
			var row1: int = mini(row0 + 1, hei - 1) * wid
			row0 *= wid
			if px[(row0 + x0) * 4 + 3] + px[(row0 + x1) * 4 + 3] + px[(row1 + x0) * 4 + 3] + px[(row1 + x1) * 4 + 3] == 0:
				continue
			var c: Color = _bilinear(w, src_p)
			if c.a <= 0.0:
				continue
			var q_src: Vector2 = inv * src_p
			c.a *= _sample(skip, q_src + ph).r
			out.set_pixel(x, y, c)
	base.blend_rect(out, Rect2i(0, 0, wid, hei), Vector2i.ZERO)


## One number of a tile's entry in kit/textures/textures.json.
static func _meta(name: String, key: String, fallback: float) -> float:
	var e: Dictionary = FwKit.json("textures/textures.json").get("textures", {}).get(name, {})
	return float(e.get(key, fallback))


static func _bilinear(img: Image, p: Vector2) -> Color:
	var fx: float = p.x - 0.5
	var fy: float = p.y - 0.5
	var x0: int = clampi(int(floor(fx)), 0, img.get_width() - 1)
	var y0: int = clampi(int(floor(fy)), 0, img.get_height() - 1)
	var x1: int = mini(x0 + 1, img.get_width() - 1)
	var y1: int = mini(y0 + 1, img.get_height() - 1)
	var tx: float = clampf(fx - x0, 0.0, 1.0)
	var ty: float = clampf(fy - y0, 0.0, 1.0)
	var top: Color = img.get_pixel(x0, y0).lerp(img.get_pixel(x1, y0), tx)
	var bot: Color = img.get_pixel(x0, y1).lerp(img.get_pixel(x1, y1), tx)
	return top.lerp(bot, ty)


## One texel of an @2x tile at a card-local position (2 texels per local unit, repeating).
static func _sample(tile: Dictionary, local: Vector2) -> Color:
	var img: Image = tile["img"]
	var n: int = img.get_width()
	var per_unit: float = float(n) / float(tile["units"])
	var x: int = posmod(int(floor(local.x * per_unit)), n)
	var y: int = posmod(int(floor(local.y * per_unit)), n)
	return img.get_pixel(x, y)


## {"img": Image, "units": local units the tile spans} for a tile file name without extension (cached). Empty when missing.
static func _tile(name: String) -> Dictionary:
	if _tile_cache.has(name):
		return _tile_cache[name]
	var out: Dictionary = {}
	var img := FwKit.load_png("%s/%s%s.png" % [FwKit.KIT_DIR, TILE_DIR, name])
	if img != null and not img.is_empty():
		img.convert(Image.FORMAT_RGBA8)
		var base: String = name.trim_suffix("@2x")
		out = {"img": img, "units": int(_meta(base, "size_1x", 512.0))}
	_tile_cache[name] = out
	return out


## The card's tile phase in local units: a stable hash of the id, one value per tile family.
static func _phase(card_id: String, family: int) -> Vector2:
	var h: int = absi(("%s:%d" % [card_id, family]).hash())
	return Vector2(float(h % 509), float((h / 509 + PHASE_MIX) % 503))


## The tile region over `box` (local units) at the device resolution, as an RGBA image. `toner` builds the grain tile's alpha mask in the
## toner colour; otherwise the tile is used as it is (opaque ground).
static func _crop(name: String, card_id: String, box: Dictionary, unit_px: float, toner: bool) -> Image:
	var t: Dictionary = _tile(name + "@2x")
	if t.is_empty():
		return Image.create(1, 1, false, Image.FORMAT_RGBA8)
	var src: Image = t["img"]
	var n: int = src.get_width()
	var per_unit: float = float(n) / float(t["units"])
	var ph: Vector2 = _phase(card_id, 0)
	var w_t: int = int(round(float(box["w"]) * per_unit))
	var h_t: int = int(round(float(box["h"]) * per_unit))
	var ox: int = posmod(int(round((float(box["x"]) + ph.x) * per_unit)), n)
	var oy: int = posmod(int(round((float(box["y"]) + ph.y) * per_unit)), n)
	var crop := Image.create(w_t, h_t, false, Image.FORMAT_RGBA8)
	var y: int = 0
	while y < h_t:
		var run_h: int = mini(h_t - y, n - (oy + y) % n)
		var x: int = 0
		while x < w_t:
			var run_w: int = mini(w_t - x, n - (ox + x) % n)
			crop.blit_rect(src, Rect2i((ox + x) % n, (oy + y) % n, run_w, run_h), Vector2i(x, y))
			x += run_w
		y += run_h
	if toner:
		var tone: Color = Color(SPECK_TONE)
		var streak_a: float = _meta(ZINE_NAME, "streak_opacity", 0.25)
		for yy in h_t:
			for xx in w_t:
				var c: Color = crop.get_pixel(xx, yy)
				var a: float = c.r + c.g * streak_a * (1.0 - c.r)
				crop.set_pixel(xx, yy, Color(tone.r, tone.g, tone.b, a))
	var dw: int = maxi(1, int(round(float(box["w"]) * unit_px)))
	var dh: int = maxi(1, int(round(float(box["h"]) * unit_px)))
	crop.resize(dw, dh, Image.INTERPOLATE_LANCZOS)
	return crop


static func _uri(img: Image) -> String:
	return "data:image/png;base64," + Marshalls.raw_to_base64(img.save_png_to_buffer())


static func _image_tag(box: Dictionary, uri: String) -> String:
	return "<image x=\"%s\" y=\"%s\" width=\"%s\" height=\"%s\" preserveAspectRatio=\"none\" href=\"%s\"/>" % [box["x"], box["y"], box["w"], box["h"], uri]


static func _box(rect_tag: String) -> Dictionary:
	var out: Dictionary = {}
	for k in ["x", "y", "width", "height"]:
		var re := RegEx.new()
		re.compile(" %s=\"([-0-9.]+)\"" % k)
		var m: RegExMatch = re.search(rect_tag)
		out[{"width": "w", "height": "h"}.get(k, k)] = float(m.get_string(1)) if m != null else 0.0
	return out


static func _root_scale(svg: String) -> float:
	var re := RegEx.new()
	re.compile(ROOT_XF_RE)
	var m: RegExMatch = re.search(svg)
	return float(m.get_string(3)) if m != null else 1.0


## The transform attribute of a `<g ...>` attribute string as a Transform2D (SVG order: the list applies right to left to a point).
static func _xf_of(attrs: String) -> Transform2D:
	var re := RegEx.new()
	re.compile("transform=\"([^\"]*)\"")
	var m: RegExMatch = re.search(attrs)
	if m == null:
		return Transform2D.IDENTITY
	var fn := RegEx.new()
	fn.compile("(translate|rotate|scale|matrix)\\(([^)]*)\\)")
	var out := Transform2D.IDENTITY
	for f in fn.search_all(m.get_string(1)):
		var v := PackedFloat64Array()
		for p in f.get_string(2).replace(",", " ").split(" ", false):
			v.append(float(p))
		var t := Transform2D.IDENTITY
		match f.get_string(1):
			"translate":
				t = Transform2D(0.0, Vector2(v[0], v[1] if v.size() > 1 else 0.0))
			"rotate":
				t = Transform2D(deg_to_rad(v[0]), Vector2.ZERO)
			"scale":
				t = Transform2D(0.0, Vector2(v[0], v[1] if v.size() > 1 else v[0]), 0.0, Vector2.ZERO)
			"matrix":
				if v.size() >= 6:
					t = Transform2D(Vector2(v[0], v[1]), Vector2(v[2], v[3]), Vector2(v[4], v[5]))
		out = out * t
	return out
