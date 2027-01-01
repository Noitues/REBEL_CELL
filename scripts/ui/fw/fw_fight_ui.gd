class_name FwFightUi
extends RefCounted
## FWB47: the combat plate's stickers (art-pass a5803569, refs/vector/wheel/idle/ui.svg): the tilted torn-paper SEND IT, the OPERATIVE panel with its
## heart and free-loss shields, and the energy pips. Every number is read from assets/fw/kit/fight_ui/fight_ui.json (transcribed from the svg).
## Godot's SVG importer drops filters, so the filtered pieces are redone as the filters define them: the torn edge is the quad read through the kit's
## own feDisplacementMap noise map (as FwTornRing / FwWedgePaint do), the drop shadow is a soft-edged copy offset by (dx, dy). Painters only.

const JSON_REL := "fight_ui/fight_ui.json"
const PAD := 14
const AA_PX := 1.0
const NF45 := "fight_ui/nf45/"   ## FWB48: the art-pass kit refs/fight_ui (NF45): png layers (@2x) + its json
const NF45_JSON := "fight_ui/nf45/fight_ui_nf45.json"
const PLATE_TEXT_SS := 2     ## FWB47: plate texts are laid out at 2x and scaled back
const PLATE_TEXT_BOX := 300.0   ## frame px of a centred plate text's box
## More energy than the plate has dots: its row goes up so far, the small ones stand so far under it, so far apart at most, in so much width.
const PIP_UP := 9.0
const MORE_DOWN := 29.0
const MORE_GAP := 19.0
const MORE_WIDE := 136.0
const MORE_R := 6.5
const MORE_RIM := 1.5
const SMALL_FAMILY := "Oxanium"   ## FREE LOSSES and ENERGY n / m, as the designer's kit has them; a variable font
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
	var f: Font = _small(weight) if family == SMALL_FAMILY else FwKit.font_for(family, weight)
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


static func _small(weight: int) -> Font:
	var fv := FontVariation.new()
	fv.base_font = FwKit.font("Oxanium-wght")
	fv.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("weight"): weight}
	return fv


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


## A plate text at the baseline of its row in the kit (`row` as in fight_ui.json; an empty one gives a bare label).
static func plate_label(row: Dictionary) -> Label:
	var l := Label.new()
	if row.is_empty():
		return l
	var px: int = int(row["size"])
	var fv: Font = font(String(row["family"]), int(row["weight"]), roundi(float(row["spacing"]) * PLATE_TEXT_SS))
	l.add_theme_font_override("font", fv)
	l.add_theme_font_size_override("font_size", px * PLATE_TEXT_SS)
	l.add_theme_color_override("font_color", FwKit.col(String(row["fill"])))
	if row.has("stroke"):
		l.add_theme_color_override("font_outline_color", FwKit.col(String(row["stroke"])))
		l.add_theme_constant_override("outline_size", roundi(float(row["stroke_w"]) * PLATE_TEXT_SS))
	l.scale = Vector2.ONE / float(PLATE_TEXT_SS)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var at: Vector2 = vec(row["at"])
	var top: float = at.y - fv.get_ascent(px * PLATE_TEXT_SS) / float(PLATE_TEXT_SS)
	if String(row["anchor"]) == "middle":
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.custom_minimum_size = Vector2(PLATE_TEXT_BOX * PLATE_TEXT_SS, 0.0)
		l.position = Vector2(at.x - PLATE_TEXT_BOX * 0.5, top)
	else:
		l.position = Vector2(at.x, top)
	return l


## The OPERATIVE panel's paper (frame px).
static func operative_rect() -> Rect2:
	var out := Rect2()
	for p: Array in data().get("operative", {}).get("shadow_quad", []):
		out = Rect2(vec(p), Vector2.ZERO) if out == Rect2() else out.expand(vec(p))
	return out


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


## Where the energy pips stand: {at, r, full, more}: `total` of them in the plate's row, filled as far as there is energy; what is above that in a second row of
## smaller ones, so that there is a dot for each (`more`).
static func pips(have: int, total: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var e: Dictionary = data().get("energy", {})
	if e.is_empty():
		return out
	var over := maxi(0, have - total)
	var at: Vector2 = vec(e["at"]) - Vector2(0.0, PIP_UP if over > 0 else 0.0)
	for i in total:
		out.append({"at": at + Vector2(float(i) * float(e["gap"]), 0.0), "r": float(e["r"]), "full": i < have, "more": false})
	var gap := minf(MORE_GAP, MORE_WIDE / maxf(1.0, over - 1))
	var mid := at + Vector2((total - 1) * float(e["gap"]) * 0.5, MORE_DOWN)
	for i in over:
		out.append({"at": mid + Vector2((i - (over - 1) * 0.5) * gap, 0.0), "r": minf(MORE_R, gap * 0.45), "full": true, "more": true})
	return out


## The energy pips (`pips`): the kit's ring png (r 13, stroke 3.4) over the kit's gaussian shadow.
static func draw_pips(ci: CanvasItem, have: int, total: int) -> void:
	var e: Dictionary = data().get("energy", {})
	if e.is_empty():
		return
	var col: Color = FwKit.col(String(e["color"]))
	var ring: Texture2D = nf_tex("energy_pip_ring")
	var rr: Rect2 = nf_rect("energy_pip")
	var ctr: Vector2 = vec(nf45().get("stickers", {}).get("energy_pip", {}).get("placement", {}).get("ring_png_centre", [610, 962]))
	for p in pips(have, total):
		var c: Vector2 = p["at"]
		if p["more"]:
			ci.draw_circle(c, float(p["r"]) + MORE_RIM, Palette.INK, true, -1.0, true)
			ci.draw_circle(c, float(p["r"]), col, true, -1.0, true)
			continue
		draw_pip_shadow(ci, c)
		if p["full"]:
			ci.draw_circle(c, float(e["r"]) + float(e["w"]) * 0.5, col)
		elif ring != null:
			ci.draw_texture_rect(ring, Rect2(rr.position + (c - ctr), rr.size), false)
		else:
			ci.draw_arc(c, float(e["r"]), 0.0, TAU, 32, col, float(e["w"]), true)


## The outward normals of the sides of a convex quad, side i from corner i.
static func quad_normals(q: PackedVector2Array) -> PackedVector2Array:
	var area: float = 0.0
	for i in q.size():
		area += q[i].cross(q[(i + 1) % q.size()])
	var sgn: float = 1.0 if area > 0.0 else -1.0
	var out := PackedVector2Array()
	for i in q.size():
		var e: Vector2 = q[(i + 1) % q.size()] - q[i]
		out.append(Vector2(e.y, -e.x).normalized() * sgn)
	return out


## Signed distance (px, negative inside) of `p` to a convex quad with `normals` (`quad_normals`).
static func quad_dist(q: PackedVector2Array, normals: PackedVector2Array, p: Vector2) -> float:
	return maxf(maxf((p - q[0]).dot(normals[0]), (p - q[1]).dot(normals[1])), maxf((p - q[2]).dot(normals[2]), (p - q[3]).dot(normals[3])))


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


## FWB48: the kit's NF45 json (stickers.<name>.rect = [x, y, w, h] in frame px).
static func nf45() -> Dictionary:
	return FwKit.json(NF45_JSON)


## FWB48: one NF45 layer png at 2x ("send_it_body", ...); drawn into its 1x rect.
static func nf_tex(layer: String) -> Texture2D:
	return FwKit.texture("%s%s@2x.png" % [NF45, layer])


## FWB48: a sticker's layer rect (frame px).
static func nf_rect(sticker: String) -> Rect2:
	var r: Array = nf45().get("stickers", {}).get(sticker, {}).get("rect", [0, 0, 0, 0])
	return Rect2(float(r[0]), float(r[1]), float(r[2]), float(r[3]))


## FWB48: the kit's gaussian drop shadow (dx 1.5, dy 3, std 2, opacity 0.6, baked into the png) of a pip ring centred on frame point `c`.
static func draw_pip_shadow(ci: CanvasItem, c: Vector2) -> void:
	var t: Texture2D = nf_tex("energy_pip_shadow")
	if t == null:
		return
	var r: Rect2 = nf_rect("energy_pip")
	var ctr: Vector2 = vec(nf45()["stickers"]["energy_pip"]["placement"]["ring_png_centre"])
	ci.draw_texture_rect(t, Rect2(r.position + (c - ctr), r.size), false)


## FWB48: the SEND IT sticker from the kit layers, in the sticker's own space (origin = its centre, unrotated):
## {"shadow", "body", "letters": Texture2D (2x), "rect": Rect2 (1x size, the three layers share it)}. The shadow png carries the drop
## (dx 1.5, dy 3, std 2, opacity .6); the letters carry the f14_sp1 spray mottle.
static func send_look() -> Dictionary:
	if _cache.has("send"):
		return _cache["send"]
	var s: Dictionary = data().get("send", {})
	if s.is_empty() or nf45().is_empty():
		return {}
	var r: Rect2 = nf_rect("send_it")
	var rect := Rect2(r.position - vec(s["at"]), r.size)
	_cache["send"] = {"shadow": nf_tex("send_it_shadow"), "body": nf_tex("send_it_body"), "letters": nf_tex("send_it_lettering"), "rect": rect}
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
	var rim_n := quad_normals(rim)
	var field_n := quad_normals(field)
	for y in rb.size.y:
		for x in rb.size.x:
			var p: Vector2 = Vector2(rb.position) + Vector2(x + 0.5, y + 0.5)
			var px: Color = Color(paper, clampf(0.5 - quad_dist(rim, rim_n, p) / AA_PX, 0.0, 1.0))
			var a: float = clampf(0.5 - quad_dist(field, field_n, p) / AA_PX, 0.0, 1.0)
			if a > 0.0:
				px = _over(px, Color(dark, a))
			if px.a > 0.0:
				img.set_pixel(x, y, px)
	_cache["op"] = {"shadow": nf_tex("operative_shadow"), "shadow_rect": nf_rect("operative"), "body": ImageTexture.create_from_image(img), "off": Vector2(rb.position)}
	return _cache["op"]
