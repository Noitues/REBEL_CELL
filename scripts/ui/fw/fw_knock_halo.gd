class_name FwKnockHalo
extends RefCounted
## FW7 lab: the wide soft dark halo behind the pen glyphs and their words (forecast biohazard glyphs, +n arrows, forecast numbers). The
## reference draws them inside `wvKnock` (a dilated, blurred dark copy under the ink); the lab's rasteriser does not run that filter
## the way the reference browser does (FW6 dropped it, the glyph kept only a tight outline). The halo is rebuilt here as soft shapes:
## one pre-baked radial sprite (a plateau and a smooth falloff, made once as an Image, no SVG filter) stamped under every glyph and
## every character of the knock group's own words. The glyph itself stays crisp: this only draws under it. Sites are read from the
## still's full.svg (the first `wvKnock` group), so they follow the kit. Views never change state: this only draws.

const SPRITE_PX := 128
const PLATEAU := 0.45           ## share of the radius that stays at full strength
const GLYPH_UNITS := 62.0       ## visible glyph radius in glyph units (the biohazard, scale 0.5, reads about 31 px)
const MARGIN_PX := 9.0          ## the halo's reach beyond the glyph / character, px at 1x
const CHAR_R_SHARE := 0.55      ## character disc radius as a share of the font size
const STRENGTH := 0.9
const INK := "#07060b"
const FONT := "Permanent Marker"

static var _sprite: ImageTexture = null
static var _sites: Dictionary = {}   ## still -> Array[Dictionary] {pos: Vector2, r: float}


## The soft sprite (ink colour, alpha = plateau then smoothstep falloff), cached.
static func sprite() -> ImageTexture:
	if _sprite != null:
		return _sprite
	var img := Image.create(SPRITE_PX, SPRITE_PX, false, Image.FORMAT_RGBA8)
	var c := Color(INK)
	var half: float = float(SPRITE_PX) * 0.5
	for y in SPRITE_PX:
		for x in SPRITE_PX:
			var d: float = Vector2(float(x) + 0.5 - half, float(y) + 0.5 - half).length() / half
			var a: float = 1.0 - smoothstep(PLATEAU, 1.0, d)
			img.set_pixel(x, y, Color(c.r, c.g, c.b, a))
	_sprite = ImageTexture.create_from_image(img)
	return _sprite


## The halo discs of one still: Array of {pos, r, a} in frame px (glyph sites, then one per character of each word in the knock group);
## `a` is the product of the enclosing groups' opacity attributes (a faded forecast item keeps a faded halo).
static func sites(still: String) -> Array[Dictionary]:
	if _sites.has(still):
		return _sites[still]
	_sites[still] = sites_of(_knock_group(still))
	return _sites[still]


## FWB7: the halo discs of a knock group given as text (a live wheel's generated pen, FwWheelPen.build()["svg"]), cached by its hash
## (one entry: a live wheel keeps only its current pen).
static func sites_of(seg: String) -> Array[Dictionary]:
	var hkey: String = "gen:%d" % seg.hash()
	if _sites.has(hkey):
		return _sites[hkey]
	for k in _sites.keys():
		if String(k).begins_with("gen:"):
			_sites.erase(k)
	var out: Array[Dictionary] = []
	var tok := RegEx.new()
	tok.compile("<g\\b([^>]*?)(/?)>|</g>|<text x=\"([-0-9.]+)\" y=\"([-0-9.]+)\" text-anchor=\"(\\w+)\"[^>]*font-size=\"([0-9.]+)\"[^>]*>([^<]*)</text>")
	var glyph_re := RegEx.new()
	glyph_re.compile("transform=\"translate\\(([-0-9.]+),([-0-9.]+)\\) scale\\(([0-9.]+)\\)\"")
	var op_re := RegEx.new()
	op_re.compile("\\bopacity=\"([0-9.]+)\"")
	var stack: Array[float] = []
	var font: Font = FwKit.font_for(FONT)
	for m in tok.search_all(seg):
		var whole: String = m.get_string()
		if whole.begins_with("</g"):
			if not stack.is_empty():
				stack.pop_back()
			continue
		if whole.begins_with("<g"):
			var attrs: String = m.get_string(1)
			var om: RegExMatch = op_re.search(attrs)
			var own: float = float(om.get_string(1)) if om != null else 1.0
			var cur: float = own * (stack[stack.size() - 1] if not stack.is_empty() else 1.0)
			if m.get_string(2) != "/":
				stack.append(cur)
			var gm: RegExMatch = glyph_re.search(attrs)
			if gm != null and seg.substr(m.get_end(), 5) == "<path":
				out.append({"pos": Vector2(float(gm.get_string(1)), float(gm.get_string(2))), "r": GLYPH_UNITS * float(gm.get_string(3)) + MARGIN_PX, "a": cur})
			continue
		var fs: int = int(roundf(float(m.get_string(6))))
		var txt: String = m.get_string(7)
		var w: float = font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var x0: float = float(m.get_string(3)) - (w * 0.5 if m.get_string(5) == "middle" else 0.0)
		var y: float = float(m.get_string(4)) - float(fs) * 0.32
		var alpha: float = stack[stack.size() - 1] if not stack.is_empty() else 1.0
		for i in txt.length():
			var pre: float = font.get_string_size(txt.substr(0, i), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			var cw: float = font.get_string_size(txt.substr(i, 1), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			out.append({"pos": Vector2(x0 + pre + cw * 0.5, y), "r": float(fs) * CHAR_R_SHARE + MARGIN_PX, "a": alpha})
	_sites[hkey] = out
	return out


## Stamps the halos of `still` onto `ci` (identity transform expected: the sites are in frame px). Call before the ink layers. `pen_svg`
## (FWB7): a live wheel's generated pen group; when given, the halos come from it, not from the kit's full.svg.
static func draw(ci: CanvasItem, still: String, pen_svg: String = "") -> void:
	var tex: ImageTexture = sprite()
	var list: Array[Dictionary] = sites_of(pen_svg) if pen_svg != "" else sites(still)
	for s: Dictionary in list:
		var r: float = float(s["r"])
		ci.draw_texture_rect(tex, Rect2((s["pos"] as Vector2) - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(1, 1, 1, STRENGTH * float(s["a"])))


## The first `wvKnock` group of the still's full.svg (the pen's glyphs and words), balanced on <g> / </g>. Empty when absent.
static func _knock_group(still: String) -> String:
	var f := FileAccess.open("%s/vector/wheel/%s/full.svg" % [FwKit.KIT_DIR, still], FileAccess.READ)
	if f == null:
		return ""
	var s: String = f.get_as_text()
	var start: int = s.find("<g filter=\"url(#wvKnock)\">")
	if start < 0:
		return ""
	var tag := RegEx.new()
	tag.compile("<g\\b[^>]*?(/?)>|</g>")
	var depth: int = 0
	for t in tag.search_all(s, start):
		var txt: String = t.get_string()
		if txt.begins_with("</g"):
			depth -= 1
		elif t.get_string(1) != "/":
			depth += 1
		if depth == 0:
			return s.substr(start, t.get_end() - start)
	return ""
