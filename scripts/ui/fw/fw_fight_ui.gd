class_name FwFightUi
extends RefCounted
## FWB47: the combat plate's stickers (art-pass a5803569, refs/vector/wheel/idle/ui.svg): the tilted torn-paper SEND IT, the OPERATIVE panel with its
## heart and free-loss shields, and the energy pips. Every number is read from assets/fw/kit/fight_ui/fight_ui.json (transcribed from the svg).
## Godot's SVG importer drops filters, so the filtered pieces are redone as the filters define them: the torn edge is the quad read through the kit's
## own feDisplacementMap noise map (as FwTornRing / FwWedgePaint do), the drop shadow is a soft-edged copy offset by (dx, dy). Painters only.

const JSON_REL := "fight_ui/fight_ui.json"
const PAD := 14
const AA_PX := 1.0
const SHADOW_RAMP_K := 2.5   ## a gaussian edge of sigma s climbs from 0 to 1 over about 2.5 s: the linear ramp that stands in for it
const BEZIER_STEPS := 14

static var _cache: Dictionary = {}


## The kit file (empty Dictionary when missing).
static func data() -> Dictionary:
	return FwKit.json(JSON_REL)


## A kit [[x, y], ...] list as points.
static func points(a: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p: Variant in a:
		out.append(Vector2(float((p as Array)[0]), float((p as Array)[1])))
	return out


## A kit font with `spacing` px between glyphs. FwKit.font_for wraps a FontVariation in another one (which drops the weight axis), so this copies it.
static func font(family: String, weight: int, spacing: int) -> Font:
	var f: Font = FwKit.font_for(family, weight)
	if spacing == 0 or f == null:
		return f
	var key: String = "font:%s:%d:%d" % [family, weight, spacing]
	if not _cache.has(key):
		var fv: FontVariation = (f as FontVariation).duplicate() as FontVariation if f is FontVariation else null
		if fv == null:
			fv = FontVariation.new()
			fv.base_font = f
		fv.spacing_glyph = spacing
		_cache[key] = fv
	return _cache[key]


## A kit [x, y] as a Vector2.
static func vec(a: Array) -> Vector2:
	return Vector2(float(a[0]), float(a[1]))


## An SVG path (M L H V C Z, absolute) flattened to a polygon (the first sub-path only).
static func path_points(d: String) -> PackedVector2Array:
	var rx := RegEx.new()
	rx.compile("[MLHVCZ]|-?[0-9]*\\.?[0-9]+(?:e-?[0-9]+)?")
	var toks: Array[String] = []
	for m: RegExMatch in rx.search_all(d):
		toks.append(m.get_string())
	var out := PackedVector2Array()
	var cur := Vector2.ZERO
	var i: int = 0
	var cmd: String = ""
	while i < toks.size():
		var t: String = toks[i]
		if t.length() == 1 and "MLHVCZ".contains(t):
			cmd = t
			i += 1
			if cmd == "Z":
				continue
		match cmd:
			"M", "L":
				cur = Vector2(float(toks[i]), float(toks[i + 1]))
				out.append(cur)
				i += 2
			"H":
				cur.x = float(toks[i])
				out.append(cur)
				i += 1
			"V":
				cur.y = float(toks[i])
				out.append(cur)
				i += 1
			"C":
				var c1 := Vector2(float(toks[i]), float(toks[i + 1]))
				var c2 := Vector2(float(toks[i + 2]), float(toks[i + 3]))
				var e := Vector2(float(toks[i + 4]), float(toks[i + 5]))
				for k in range(1, BEZIER_STEPS + 1):
					out.append(cur.bezier_interpolate(c1, c2, e, float(k) / BEZIER_STEPS))
				cur = e
				i += 6
			_:
				i += 1
	return out


## `poly` scaled by `s` (after a `dy` shift in its own units) and moved to `at`.
static func place(poly: PackedVector2Array, at: Vector2, s: float, dy: float = 0.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p: Vector2 in poly:
		out.append(at + (p + Vector2(0.0, dy)) * s)
	return out


## Fills `poly` with an ink outline of half-width `grow` (the svg's fill + round-joined stroke of twice that width).
static func draw_inked(ci: CanvasItem, poly: PackedVector2Array, fill: Color, ink: Color, grow: float) -> void:
	for ring: PackedVector2Array in Geometry2D.offset_polygon(poly, grow, Geometry2D.JOIN_ROUND):
		ci.draw_colored_polygon(ring, ink)
	ci.draw_colored_polygon(poly, fill)


## The operative's heart, centred on `at` (frame px).
static func draw_heart(ci: CanvasItem, at: Vector2) -> void:
	var h: Dictionary = data().get("operative", {}).get("heart", {})
	if h.is_empty():
		return
	var s: float = float(h["scale"])
	draw_inked(ci, place(path_points(String(h["path"])), at, s), FwKit.col(String(h["fill"])), FwKit.col(String(h["ink"])), float(h["stroke_w"]) * 0.5 * s)


## One free-loss shield with its fist, centred on `at` (frame px).
static func draw_shield(ci: CanvasItem, at: Vector2) -> void:
	var sh: Dictionary = data().get("operative", {}).get("shield", {})
	if sh.is_empty():
		return
	var s: float = float(sh["scale"])
	var inner: float = float(sh["inner"])
	var ink: Color = FwKit.col(String(sh["ink"]))
	draw_inked(ci, place(path_points(String(sh["path"])), at, s * inner), FwKit.col(String(sh["fill"])), ink, float(sh["stroke_w"]) * 0.5 * s * inner)
	var f: Dictionary = sh["fist"]
	for d: Variant in f["paths"]:
		var out := PackedVector2Array()
		for p: Vector2 in path_points(String(d)):
			out.append(at + (p * float(f["scale"]) + Vector2(0.0, float(f["dy"]))) * s)
		ci.draw_colored_polygon(out, ink)


## The energy pips: `have` filled of `total`, rings in the plate's pip style.
static func draw_pips(ci: CanvasItem, have: int, total: int) -> void:
	var e: Dictionary = data().get("energy", {})
	if e.is_empty():
		return
	var col: Color = FwKit.col(String(e["color"]))
	var at: Vector2 = vec(e["at"])
	for i in total:
		var c: Vector2 = at + Vector2(float(i) * float(e["gap"]), 0.0)
		if i < have:
			ci.draw_circle(c, float(e["r"]), col)
		else:
			ci.draw_arc(c, float(e["r"]), 0.0, TAU, 32, col, float(e["w"]), true)


## Signed distance (px, negative inside) of `p` to a convex quad.
static func quad_dist(q: PackedVector2Array, p: Vector2) -> float:
	var area: float = 0.0
	for i in q.size():
		area += q[i].cross(q[(i + 1) % q.size()])
	var sgn: float = 1.0 if area > 0.0 else -1.0
	var d: float = -INF
	for i in q.size():
		var a: Vector2 = q[i]
		var e: Vector2 = q[(i + 1) % q.size()] - a
		d = maxf(d, (p - a).dot(Vector2(e.y, -e.x).normalized() * sgn))
	return d


static func _over(dst: Color, src: Color) -> Color:
	var a: float = src.a + dst.a * (1.0 - src.a)
	if a <= 0.0:
		return Color(FwKit.BLACK, 0.0)
	var rgb: Vector3 = (Vector3(src.r, src.g, src.b) * src.a + Vector3(dst.r, dst.g, dst.b) * dst.a * (1.0 - src.a)) / a
	return Color(rgb.x, rgb.y, rgb.z, a)


static func _bounds(q: PackedVector2Array, extra: float) -> Rect2i:
	var r := Rect2(q[0], Vector2.ZERO)
	for p: Vector2 in q:
		r = r.expand(p)
	r = r.grow(extra)
	return Rect2i(Vector2i(floori(r.position.x), floori(r.position.y)), Vector2i(ceili(r.size.x), ceili(r.size.y)))


## The soft drop shadow of a quad as a black texture (not yet offset): {"tex", "off"} (off = the texture's top-left in the quad's space).
static func shadow_tex(q: PackedVector2Array, drop: Dictionary) -> Dictionary:
	var blur: float = float(drop["blur"])
	var rb: Rect2i = _bounds(q, float(PAD) + blur * SHADOW_RAMP_K * 2.0)
	var img := Image.create(rb.size.x, rb.size.y, false, Image.FORMAT_RGBA8)
	for y in rb.size.y:
		for x in rb.size.x:
			var d: float = quad_dist(q, Vector2(rb.position) + Vector2(x + 0.5, y + 0.5))
			var a: float = clampf(0.5 - d / (blur * SHADOW_RAMP_K), 0.0, 1.0) * float(drop["alpha"])
			if a > 0.0:
				img.set_pixel(x, y, Color(FwKit.BLACK, a))
	return {"tex": ImageTexture.create_from_image(img), "off": Vector2(rb.position)}


## The SEND IT sticker, baked once: {"shadow": Texture2D, "shadow_off": Vector2, "body": Texture2D, "off": Vector2} in the sticker's own space
## (origin = its centre, unrotated). The body is the cream paper rim, the yellow torn quad (read through the kit's displacement map at its
## frame position) and the spray dots clipped to the quad.
static func send_look() -> Dictionary:
	if _cache.has("send"):
		return _cache["send"]
	var s: Dictionary = data().get("send", {})
	if s.is_empty():
		return {}
	var rim: PackedVector2Array = points(s["shadow_quad"])
	var quad: PackedVector2Array = points(s["quad"])
	var tn: Dictionary = s["torn"]
	var tscale: float = float(tn["scale"])
	var map: Dictionary = FwKit.pixels(String(tn["map"]))
	var at: Vector2 = vec(s["at"])
	var rb: Rect2i = _bounds(rim, float(PAD) + tscale)
	var img := Image.create(rb.size.x, rb.size.y, false, Image.FORMAT_RGBA8)
	var rim_col: Color = FwKit.col(String(s["shadow_fill"]))
	var fill: Color = FwKit.col(String(s["fill"]))
	for y in rb.size.y:
		for x in rb.size.x:
			var p: Vector2 = Vector2(rb.position) + Vector2(x + 0.5, y + 0.5)
			var px: Color = Color(rim_col, clampf(0.5 - quad_dist(rim, p) / AA_PX, 0.0, 1.0))
			var fx: int = int(at.x + p.x)
			var fy: int = int(at.y + p.y)
			var pd := Vector2(p.x + tscale * (FwWedgePaint._px(map, fx, fy, 0) - 0.5), p.y + tscale * (FwWedgePaint._px(map, fx, fy, 1) - 0.5))
			var a: float = clampf(0.5 - quad_dist(quad, pd) / AA_PX, 0.0, 1.0)
			if a > 0.0:
				px = _over(px, Color(fill, a))
			if px.a > 0.0:
				img.set_pixel(x, y, px)
	for d: Variant in s["dots"]:
		var dot: Array = d
		var c := Vector2(float(dot[0]), float(dot[1]))
		var r: float = float(dot[2])
		var col: Color = FwKit.col(String(dot[3]))
		for y in range(maxi(floori(c.y - r - 1.0) - rb.position.y, 0), mini(ceili(c.y + r + 1.0) - rb.position.y, rb.size.y)):
			for x in range(maxi(floori(c.x - r - 1.0) - rb.position.x, 0), mini(ceili(c.x + r + 1.0) - rb.position.x, rb.size.x)):
				var p: Vector2 = Vector2(rb.position) + Vector2(x + 0.5, y + 0.5)
				var a: float = clampf(0.5 - (p.distance_to(c) - r) / AA_PX, 0.0, 1.0) * float(dot[4]) * clampf(0.5 - quad_dist(quad, p) / AA_PX, 0.0, 1.0)
				if a > 0.0:
					img.set_pixel(x, y, _over(img.get_pixel(x, y), Color(col, a)))
	var sh: Dictionary = shadow_tex(rim, s["drop"])
	_cache["send"] = {"shadow": sh["tex"], "shadow_off": sh["off"], "body": ImageTexture.create_from_image(img), "off": Vector2(rb.position)}
	return _cache["send"]


## The OPERATIVE panel's paper, dark field and shadow, baked once: {"shadow", "shadow_off", "body", "off"} in frame px.
static func operative_look() -> Dictionary:
	if _cache.has("op"):
		return _cache["op"]
	var o: Dictionary = data().get("operative", {})
	if o.is_empty():
		return {}
	var rim: PackedVector2Array = points(o["shadow_quad"])
	var field: PackedVector2Array = points(o["panel_quad"])
	var rb: Rect2i = _bounds(rim, float(PAD))
	var img := Image.create(rb.size.x, rb.size.y, false, Image.FORMAT_RGBA8)
	var paper: Color = FwKit.col(String(o["paper"]))
	var dark: Color = FwKit.col(String(o["panel"]))
	for y in rb.size.y:
		for x in rb.size.x:
			var p: Vector2 = Vector2(rb.position) + Vector2(x + 0.5, y + 0.5)
			var px: Color = Color(paper, clampf(0.5 - quad_dist(rim, p) / AA_PX, 0.0, 1.0))
			var a: float = clampf(0.5 - quad_dist(field, p) / AA_PX, 0.0, 1.0)
			if a > 0.0:
				px = _over(px, Color(dark, a))
			if px.a > 0.0:
				img.set_pixel(x, y, px)
	var sh: Dictionary = shadow_tex(rim, o["drop"])
	_cache["op"] = {"shadow": sh["tex"], "shadow_off": sh["off"], "body": ImageTexture.create_from_image(img), "off": Vector2(rb.position)}
	return _cache["op"]
