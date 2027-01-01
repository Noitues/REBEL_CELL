class_name FwKit
extends RefCounted
## FW1 param loader: reads the PK1 port kit (copied under assets/fw/kit/, art-pass @ 438cf24c) as data. Nothing in the
## lab types a kit value; geometry, palette, sizes and drip knobs come from port_params.json, the card layout from
## cards_layout.json, each wheel still from <still>_state.json. Pure reads, no state.

const KIT_DIR := "res://assets/fw/kit"
const DIE_CUT_PX := 5.0          ## designer 2026-12-06: card die-cut paper border, px at 1x
const DIE_CUT_SW_UNITS := "16.4" ## the generator's paper stroke on die_cut.svg / shadow.svg (kit/vector/<card>/)
const KNOCK_SIGMA := "2.4"   ## wvKnock halo: dilate 3.6 + blur 1.8 of the generator, as one drop-shadow blur
## The plain white / black the ported lab pieces mix toward (the visual lint keeps named Color constants out of scripts/ui).
const WHITE := Palette.NO_TINT
const BLACK := Palette.HC_BG
const STILLS: Array[String] = ["idle", "idle_clean", "mid_sendit_corp_attack", "mid_sendit_ours_attack", "spin_end"]

static var _json_cache: Dictionary = {}
static var _tex_cache: Dictionary = {}
## What a generated picture was drawn from (its role and text) -> the texture, while anybody holds it.
static var _drawn: Dictionary[String, WeakRef] = {}
static var _font_cache: Dictionary = {}
## FWB6: generated wheel role layers (kit-relative path -> SVG text) that stand in for the kit's files. FwWheelView fills it from
## FwWheelSvg; every reader of a wheel layer (svg_texture, FwSvgText, the camera) goes through kit_text().
static var generated: Dictionary = {}


## The text of a kit file (path relative to the kit folder), or its generated stand-in. Empty when neither exists.
static func kit_text(rel: String) -> String:
	if generated.has(rel):
		return String(generated[rel])
	return FileAccess.get_file_as_string("%s/%s" % [KIT_DIR, rel])


## FWB7: drops the cached rasters of generated layers under `prefix` whose text is no longer the generated one (a live wheel re-generates
## its layers on every change; without this each old state's 1920x1080 textures would stay cached). Unchanged layers keep their raster.
static func prune_generated(prefix: String) -> void:
	var keep: Dictionary = {}
	for rel in generated.keys():
		if String(rel).begins_with(prefix):
			keep[":gen%d" % String(generated[rel]).hash()] = true
	for k in _tex_cache.keys():
		var ks: String = String(k)
		if not ks.begins_with("svg:" + prefix):
			continue
		var at: int = ks.rfind(":gen")
		if at >= 0 and not keep.has(ks.substr(at)):
			_tex_cache.erase(k)
	for k: String in _drawn.keys():
		if _drawn[k].get_ref() == null:
			_drawn.erase(k)


## A parsed kit JSON file (path relative to the kit folder). Empty Dictionary when missing.
static func json(rel: String) -> Dictionary:
	if _json_cache.has(rel):
		return _json_cache[rel]
	var f := FileAccess.open("%s/%s" % [KIT_DIR, rel], FileAccess.READ)
	var out: Dictionary = {}
	if f != null:
		var parsed: Variant = JSON.parse_string(f.get_as_text())
		if parsed is Dictionary:
			out = parsed
	_json_cache[rel] = out
	return out


## port_params.json.
static func params() -> Dictionary:
	return json("port_params.json")


## One wheel still's state (12 wedges, needles, tags, drips, anim time).
static func still_state(still: String) -> Dictionary:
	return json("wheel/%s_state.json" % still)


## One card's layout entry from cards_layout.json (Dictionary with `elements`), empty when unknown.
static func card(id: String) -> Dictionary:
	for c: Variant in json("cards_layout.json").get("cards", []):
		if c is Dictionary and String((c as Dictionary).get("id", "")) == id:
			return c
	return {}


## `{"value": x, "src": ...}` entries read through: p(["wheel","radii","R1_outer"]) style path lookup returns x.
static func v(path: Array, fallback: Variant = null) -> Variant:
	var cur: Variant = params()
	for k: Variant in path:
		if cur is Dictionary and not (cur as Dictionary).has(k) and (cur as Dictionary).has("value"):
			cur = (cur as Dictionary)["value"]
		if cur is Dictionary and (cur as Dictionary).has(k):
			cur = (cur as Dictionary)[k]
		else:
			return fallback
	if cur is Dictionary and (cur as Dictionary).has("value"):
		return (cur as Dictionary)["value"]
	return cur


## A float kit value at a path.
static func f(path: Array, fallback: float = 0.0) -> float:
	return float(v(path, fallback))


## A colour from a "#rrggbb" string.
static func col(hex: String) -> Color:
	return Color(hex)


## A PNG as an Image from a res:// path, read through FileAccess + load_png_from_buffer so it works inside a .pck (no import step,
## no globalize_path). Null when the file is missing or not a PNG.
static func load_png(path: String) -> Image:
	if not FileAccess.file_exists(path):
		return imported(path)
	var img := Image.new()
	if img.load_png_from_buffer(FileAccess.get_file_as_bytes(path)) != OK:
		return null
	return img


## The picture at `path` as the engine imported it: an exported game has no other for a PNG that is not imported as "keep". The kit's are imported
## without loss. Null when there is none.
static func imported(path: String) -> Image:
	var tex: Texture2D = load(path) as Texture2D if ResourceLoader.exists(path) else null
	return tex.get_image() if tex != null else null


## A texture from a kit PNG (read as a raw image, so no import step is needed).
static func texture(rel: String) -> Texture2D:
	if _tex_cache.has(rel):
		return _tex_cache[rel]
	var img := load_png("%s/%s" % [KIT_DIR, rel])
	var tex: Texture2D = null
	if img != null and not img.is_empty():
		img.generate_mipmaps()
		tex = ImageTexture.create_from_image(img)
	_tex_cache[rel] = tex
	return tex


## A kit PNG as raw pixels for CPU sampling: {"w": int, "h": int, "d": PackedByteArray RGBA8}. Empty Dictionary when missing.
static func pixels(rel: String) -> Dictionary:
	var key: String = "px:%s" % rel
	if _tex_cache.has(key):
		return _tex_cache[key]
	var out: Dictionary = {}
	var img := load_png("%s/%s" % [KIT_DIR, rel])
	if img != null and not img.is_empty():
		img.convert(Image.FORMAT_RGBA8)
		out = {"w": img.get_width(), "h": img.get_height(), "d": img.get_data()}
	_tex_cache[key] = out
	return out


## One role layer of a wheel still (kit/vector/wheel/<still>/<role>.svg) rasterised by Godot's SVG importer at 1x
## (geometry and flat fills only: Godot drops text and filters). Null when the file is missing or fails to load.
static func layer(still: String, role: String) -> Texture2D:
	return svg_texture("vector/wheel/%s/%s.svg" % [still, role])


## One role layer of a card (kit/vector/<ID>/<role>.svg), same rasteriser as layer(). The die cut (and its shadow silhouette) is
## re-stroked so the paper border is DIE_CUT_PX wide (designer ruling 2026-12-06: 5 px, not the generator's 5.9).
static func card_layer(card_id: String, role: String) -> Texture2D:
	if role == "halftone":
		var ht: Texture2D = halftone_texture("vector/%s/%s.svg" % [card_id, role])
		if ht != null:
			return ht
	elif FileAccess.get_file_as_string("%s/vector/%s/%s.svg" % [KIT_DIR, card_id, role]).contains("<pattern"):
		var dotted: Texture2D = dotted_layer("vector/%s/%s.svg" % [card_id, role])
		if dotted != null:
			return dotted
	return svg_texture("vector/%s/%s.svg" % [card_id, role], DIE_CUT_PX if role == "die_cut" or role == "shadow" else 0.0)


## A kit SVG (path relative to the kit folder) rasterised at 1x, cached. Null when missing or unloadable.
static func svg_texture(rel: String, die_cut_px: float = 0.0) -> Texture2D:
	var key: String = "svg:%s:%s" % [rel, die_cut_px]
	if generated.has(rel):
		key += ":gen%d" % String(generated[rel]).hash()
	if _tex_cache.has(key):
		return _tex_cache[key]
	var text: String = kit_text(rel)
	var tex: Texture2D = null
	# the ring on the door and the ring of the fight screen are one ring under two names: drawn once
	var same: String = "%s:%s" % [rel.get_file(), text.hash()] if generated.has(rel) else ""
	if _drawn.has(same):
		tex = _drawn[same].get_ref() as Texture2D
	if tex == null and text != "":
		var img := Image.new()
		# ThorVG blurs the wvMist halo hard and cannot run the f14 spray stencil: drop the halo and the spray so the ink icons stay crisp
		var raw: String = text
		if die_cut_px > 0.0:
			raw = _restroke_die_cut(raw, die_cut_px)
		if rel.begins_with("vector/wheel/"):
			raw = _simplify_ink_filters(raw)
			if rel.ends_with("/wedge_st.svg"):
				raw = _fill_empty_glyphs(raw, rel)
		var wax: Dictionary = {}
		var card_id: String = ""
		if not rel.begins_with("vector/wheel/"):
			card_id = rel.get_slice("/", 1)
			raw = FwCardTex.zine_svg(raw, card_id)   # FWB17: zine toner / newsprint ground from the NF3 tiles
			raw = _drop_grain_rects(raw)
			wax = FwCardTex.wax_split(raw)           # FWB17: the f12_wax group is drawn apart (skip mask + displacement)
			if not wax.is_empty():
				raw = String(wax["rest"])
		if _rasterise(raw, img):
			if not wax.is_empty():
				var wax_img := Image.new()
				if _rasterise(String(wax["iso"]), wax_img):
					FwCardTex.wax_over(img, wax_img, wax["m"], card_id)
			tex = ImageTexture.create_from_image(img)
			if same != "":
				_drawn[same] = weakref(tex)
	_tex_cache[key] = tex
	return tex


## Flattens patterns, drops the spray / mist filters ThorVG cannot run and rasterises one layer text at 1x into `img`.
static func _rasterise(raw: String, img: Image) -> bool:
	var svg: String = _flatten_patterns(raw).replace("opacity=\".42\" filter=\"url(#wvMist)\"", "opacity=\"0\"")
	for sp in ["f14_sp0", "f14_sp1", "f14_sp2"]:
		svg = svg.replace("filter=\"url(#%s)\"" % sp, "")
	if img.load_svg_from_string(svg, 1.0) != OK:
		return false
	img.convert(Image.FORMAT_RGBA8)
	return true


## FWB15b: the zine disc of a clover card ends in a full-size `<rect fill="#fff" filter="url(#f11tn...)">` (feTurbulence grain over the black
## halftone). ThorVG runs no feTurbulence and paints the bare white rect over the whole disc: the plain white centre of the clover cards.
## The grain rects are dropped, so the black halftone disc shows (the CARD_LOCK zine centre).
static func _drop_grain_rects(svg: String) -> String:
	if not svg.contains("filter=\"url(#f11tn"):
		return svg
	var rx := RegEx.new()
	rx.compile('<rect [^>]*filter="url\\(#f11tn\\w+\\)"[^>]*/>')
	return rx.sub(svg, "", true)


## FW6 item b: the ink glyphs (wedge icons, tags, numbers) sit in `wvKnock` (feMorphology dilate + blur halo) over `wvWax` (feTurbulence
## displacement and grain). ThorVG runs neither, and what it does with them is a soft blurred smear of the glyph (or nothing): that was
## the blurry virus glyph. The cause is the filter, not the raster scale, so the wax group is drawn without its filter (the glyph stays
## a crisp path) and the knock halo becomes a zero-offset drop shadow (blur + flood), which ThorVG does run.
static func _simplify_ink_filters(svg: String) -> String:
	var s: String = svg.replace("filter=\"url(#wvWax)\"", "")
	var re := RegEx.new()
	re.compile("(?s)<filter id=\"wvKnock\"[^>]*>.*?</filter>")
	for m in re.search_all(s):
		s = s.replace(m.get_string(), "<filter id=\"wvKnock\" x=\"-20%\" y=\"-20%\" width=\"140%\" height=\"140%\"><feDropShadow dx=\"0\" dy=\"0\" stdDeviation=\"" + KNOCK_SIGMA + "\" flood-color=\"#07060b\" flood-opacity=\"1\"/></filter>")
	return s


## FW6: the role export leaves the wedge-icon biohazard (and any other glyph group whose paths the role split dropped) as an empty
## `<g transform="..."/>`. Each empty group is filled from the still's full.svg group with the same transform (BIO1: two plain paths,
## outline then body, so no mask and no colour rebuild is needed).
static func _fill_empty_glyphs(svg: String, rel: String) -> String:
	var f := FileAccess.open("%s/%s/full.svg" % [KIT_DIR, rel.get_base_dir()], FileAccess.READ)
	if f == null:
		return svg
	var re := RegEx.new()
	re.compile("<g transform=\"([^\"]+)\">(<path d=\"M-32[.]71,[^>]*/><path d=\"M24[.]03,[^>]*/>)</g>")
	var out: String = svg
	for m in re.search_all(f.get_as_text()):
		out = out.replace("<g transform=\"%s\"/>" % m.get_string(1), "<g transform=\"%s\">%s</g>" % [m.get_string(1), m.get_string(2)])
	return out


## The die-cut SVGs stroke the sticker outline with the paper colour at DIE_CUT_SW_UNITS (sticker units); the border beyond the ink
## keyline (beyond the ink keyline, which reaches ink_keyline_sticker_units past the outline) is then (sw/2 - keyline) units x the card's unit scale. Re-stroke to `px`.
static func _restroke_die_cut(svg: String, px: float) -> String:
	var unit_px: float = f(["cards", "die_cut", "paper_border_px_1x"], 5.9) / f(["cards", "die_cut", "paper_border_sticker_units"], 7.0)
	var keyline_half: float = f(["cards", "die_cut", "ink_keyline_sticker_units"], 3.2)
	var sw: float = 2.0 * (keyline_half + px / unit_px)
	return svg.replace("stroke-width=\"%s\"" % DIE_CUT_SW_UNITS, "stroke-width=\"%s\"" % snappedf(sw, 0.01))


## ThorVG does not paint <pattern> fills (the halftone dots on the cards): each `url(#pattern)` becomes the pattern's mean colour
## (base rect colour mixed toward the dot colour by the dot's area share), so the face keeps its tone; the dots themselves are
## the gap FW2 reports.
static func _flatten_patterns(svg: String) -> String:
	var re := RegEx.new()
	re.compile("<pattern id=\"([^\"]+)\" width=\"([0-9.]+)\" height=\"([0-9.]+)\"[^>]*><rect[^>]*fill=\"(#[0-9a-fA-F]+)\"/><circle[^>]*r=\"([0-9.]+)\" fill=\"(#[0-9a-fA-F]+)\"/></pattern>")
	for m in re.search_all(svg):
		var share: float = PI * pow(float(m.get_string(5)), 2.0) / (float(m.get_string(2)) * float(m.get_string(3)))
		var mean: Color = Color(m.get_string(4)).lerp(Color(m.get_string(6)), clampf(share, 0.0, 1.0))
		svg = svg.replace("url(#%s)" % m.get_string(1), "#" + mean.to_html(false))
	return svg


## The halftone layer with its dots (UNREACHABLE item 3: the dots are a texture sampled in the sticker's own UV, not a flat tone).
## ThorVG paints no <pattern>, so each pattern is rebuilt here: the layer is rasterised once per pattern with only that pattern's
## shapes kept (flat white = coverage), then every covered pixel is coloured by the pattern cell it falls in: the sticker group's
## scale carries the pattern from user space (cell units) to pixels, patternTransform rotates the grid. Null when the file has no pattern.
static func halftone_texture(rel: String) -> Texture2D:
	var key: String = "halftone:" + rel
	if _tex_cache.has(key):
		return _tex_cache[key]
	var f := FileAccess.open("%s/%s" % [KIT_DIR, rel], FileAccess.READ)
	if f == null:
		return null
	var raw: String = f.get_as_text()
	var pre := RegEx.new()
	pre.compile("<pattern id=\"([^\"]+)\" width=\"([0-9.]+)\" height=\"([0-9.]+)\"[^>]*rotate\\(([-0-9.]+)\\)\"><rect[^>]*fill=\"(#[0-9a-fA-F]+)\"/><circle cx=\"([0-9.]+)\" cy=\"([0-9.]+)\" r=\"([0-9.]+)\" fill=\"(#[0-9a-fA-F]+)\"/></pattern>")
	var pats: Array[RegExMatch] = pre.search_all(raw)
	if pats.is_empty():
		return null
	var body_at: int = raw.find("</defs>")
	var scale_re := RegEx.new()
	scale_re.compile("<g transform=\"[^\"]*?scale\\(([0-9.]+)\\)[^\"]*\">")
	var first_use: int = raw.find("=\"url(#", body_at)
	var unit: float = 1.0   # the user-space unit in px at the pattern: every scale on the open groups above the first patterned shape
	var origin := Vector2(144.0, 144.0)
	for m in scale_re.search_all(raw.substr(body_at, first_use - body_at)):
		unit *= float(m.get_string(1))
	var tr_re := RegEx.new()
	tr_re.compile("<g transform=\"translate\\(([-0-9.]+),([-0-9.]+)\\)")
	var tm: RegExMatch = tr_re.search(raw.substr(body_at))
	if tm != null:
		origin = Vector2(float(tm.get_string(1)), float(tm.get_string(2)))
	var out: Image = null
	for pm in pats:
		var id: String = pm.get_string(1)
		var svg: String = raw
		for other in pats:
			var oid: String = other.get_string(1)
			svg = svg.replace("fill=\"url(#%s)\"" % oid, "fill=\"#ffffff\"" if oid == id else "fill=\"none\"")
			svg = svg.replace("stroke=\"url(#%s)\"" % oid, "stroke=\"#ffffff\"" if oid == id else "stroke=\"none\"")   # FW7: patterned strokes (the CARRIER power ring)
		var img := Image.new()
		if img.load_svg_from_string(svg, 1.0) != OK:
			continue
		img.convert(Image.FORMAT_RGBA8)
		if out == null:
			out = Image.create(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8)
		var cell := Vector2(float(pm.get_string(2)), float(pm.get_string(3)))
		var rot: float = deg_to_rad(float(pm.get_string(4)))
		var dot_c := Vector2(float(pm.get_string(6)), float(pm.get_string(7)))
		var dot_r: float = float(pm.get_string(8))
		var base := Color(pm.get_string(5))
		var dot := Color(pm.get_string(9))
		var used: Rect2i = img.get_used_rect()
		for y in range(used.position.y, used.end.y):
			for x in range(used.position.x, used.end.x):
				var cov: float = img.get_pixel(x, y).a
				if cov <= 0.0:
					continue
				var u: Vector2 = (Vector2(float(x) + 0.5, float(y) + 0.5) - origin) / unit
				var q: Vector2 = u.rotated(-rot)
				var l := Vector2(fposmod(q.x, cell.x), fposmod(q.y, cell.y))
				var d: float = l.distance_to(dot_c)
				var dc: float = clampf((dot_r - d) * unit + 0.5, 0.0, 1.0)
				var col: Color = base.lerp(dot, dc)
				col.a = cov
				var under: Color = out.get_pixel(x, y)
				out.set_pixel(x, y, under.blend(col) if under.a > 0.0 else col)
	if out == null:
		return null
	var tex: ImageTexture = ImageTexture.create_from_image(out)
	_tex_cache[key] = tex
	return tex


## FW6 item a: a card layer that carries a pattern fill among other shapes (the FORTIFY gem in icons.svg). The layer is rasterised
## normally (patterns flattened to their mean colour, so the face keeps its tone), then each pattern's own coverage is found as the
## difference between the layer with that pattern white and with it black (anything painted above the pattern is the same in both,
## so it stays on top); those pixels take the pattern cell colour from the sticker UV, as halftone_texture does.
static func dotted_layer(rel: String) -> Texture2D:
	var key: String = "dotted:" + rel
	if _tex_cache.has(key):
		return _tex_cache[key]
	var f := FileAccess.open("%s/%s" % [KIT_DIR, rel], FileAccess.READ)
	if f == null:
		return null
	var raw: String = f.get_as_text()
	var pre := RegEx.new()
	pre.compile("<pattern id=\"([^\"]+)\" width=\"([0-9.]+)\" height=\"([0-9.]+)\"[^>]*rotate\\(([-0-9.]+)\\)\"><rect[^>]*fill=\"(#[0-9a-fA-F]+)\"/><circle cx=\"([0-9.]+)\" cy=\"([0-9.]+)\" r=\"([0-9.]+)\" fill=\"(#[0-9a-fA-F]+)\"/></pattern>")
	var pats: Array[RegExMatch] = pre.search_all(raw)
	var base_tex: Texture2D = svg_texture(rel)
	if pats.is_empty() or base_tex == null:
		return base_tex
	var out: Image = base_tex.get_image()
	var body_at: int = raw.find("</defs>")
	var scale_re := RegEx.new()
	scale_re.compile("<g transform=\"[^\"]*?scale\\(([0-9.]+)\\)[^\"]*\">")
	var first_use: int = raw.find("=\"url(#", body_at)
	var unit: float = 1.0
	for m in scale_re.search_all(raw.substr(body_at, first_use - body_at)):
		unit *= float(m.get_string(1))
	var origin := Vector2(144.0, 144.0)
	var tr_re := RegEx.new()
	tr_re.compile("<g transform=\"translate\\(([-0-9.]+),([-0-9.]+)\\)")
	var tm: RegExMatch = tr_re.search(raw.substr(body_at))
	if tm != null:
		origin = Vector2(float(tm.get_string(1)), float(tm.get_string(2)))
	for pm in pats:
		var id: String = pm.get_string(1)
		var with_p: String = raw
		var without_p: String = raw
		for other in pats:
			var oid: String = other.get_string(1)
			with_p = with_p.replace("fill=\"url(#%s)\"" % oid, "fill=\"#ffffff\"" if oid == id else "fill=\"none\"")
			without_p = without_p.replace("fill=\"url(#%s)\"" % oid, "fill=\"#000000\"" if oid == id else "fill=\"none\"")
			with_p = with_p.replace("stroke=\"url(#%s)\"" % oid, "stroke=\"#ffffff\"" if oid == id else "stroke=\"none\"")
			without_p = without_p.replace("stroke=\"url(#%s)\"" % oid, "stroke=\"#000000\"" if oid == id else "stroke=\"none\"")
		var wi := Image.new()
		var wo := Image.new()
		if wi.load_svg_from_string(_strip_filters(with_p), 1.0) != OK or wo.load_svg_from_string(_strip_filters(without_p), 1.0) != OK:
			continue
		wi.convert(Image.FORMAT_RGBA8)
		wo.convert(Image.FORMAT_RGBA8)
		var cell := Vector2(float(pm.get_string(2)), float(pm.get_string(3)))
		var rot: float = deg_to_rad(float(pm.get_string(4)))
		var dot_c := Vector2(float(pm.get_string(6)), float(pm.get_string(7)))
		var dot_r: float = float(pm.get_string(8))
		var base := Color(pm.get_string(5))
		var dot := Color(pm.get_string(9))
		var used: Rect2i = wi.get_used_rect()  # white where the pattern is: outside it both are empty
		for y in range(used.position.y, used.end.y):
			for x in range(used.position.x, used.end.x):
				var pw: Color = wi.get_pixel(x, y)
				var pk: Color = wo.get_pixel(x, y)
				var cov: float = ((pw.r - pk.r) + (pw.g - pk.g) + (pw.b - pk.b)) / 3.0
				if cov <= 0.02:
					continue
				var u: Vector2 = (Vector2(float(x) + 0.5, float(y) + 0.5) - origin) / unit
				var q: Vector2 = u.rotated(-rot)
				var l := Vector2(fposmod(q.x, cell.x), fposmod(q.y, cell.y))
				var dc: float = clampf((dot_r - l.distance_to(dot_c)) * unit + 0.5, 0.0, 1.0)
				var under: Color = out.get_pixel(x, y)
				out.set_pixel(x, y, under.lerp(base.lerp(dot, dc), minf(cov, 1.0)))
	var tex: ImageTexture = ImageTexture.create_from_image(out)
	_tex_cache[key] = tex
	return tex


## The pattern flattening and filter removal svg_texture applies, as one step.
static func _strip_filters(svg: String) -> String:
	var s: String = _flatten_patterns(svg).replace("opacity=\".42\" filter=\"url(#wvMist)\"", "opacity=\"0\"")
	for sp in ["f14_sp0", "f14_sp1", "f14_sp2"]:
		s = s.replace("filter=\"url(#%s)\"" % sp, "")
	return s


## An icon PNG from refs/icons (kit/icons/<name>.png, 256 px = 2x of the 128 px 1x icon, viewBox 128 for size 100).
static func icon(name_: String) -> Texture2D:
	return texture("icons/%s.png" % name_)


## A repo font by name (assets/fonts).
static func font(name_: String) -> Font:
	if _font_cache.has(name_):
		return _font_cache[name_]
	var ft: Font = load("res://assets/fonts/%s.ttf" % name_) as Font
	_font_cache[name_] = ft
	return ft


## The kit's family at a weight (FONTS.md): Bungee, Big Shoulders Stencil Display (variable font, wght axis), IBM Plex Mono 500 / 600 / 700,
## Anton, Permanent Marker; Oxanium (UI outside the wheel box) falls back to IBM Plex Sans Condensed.
static func font_for(family: String, weight: int = 400, letter_spacing_px: int = 0) -> Font:
	var key: String = "%s@%d+%d" % [family, weight, letter_spacing_px]
	if _font_cache.has(key):
		return _font_cache[key]
	var ft: Font = null
	match family:
		"Bungee":
			ft = font("Bungee-Regular")
		"Big Shoulders Stencil Display":
			var fv := FontVariation.new()
			fv.base_font = font("BigShouldersStencilDisplay-wght")
			fv.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("weight"): clampi(weight, 100, 900)}
			ft = fv
		"IBM Plex Mono":
			ft = font("IBMPlexMono-Bold" if weight >= 700 else ("IBMPlexMono-SemiBold" if weight >= 600 else "IBMPlexMono-Medium"))
		"Anton":
			ft = font("Anton-Regular")
		"Permanent Marker":
			ft = font("PermanentMarker-Regular")
		_:
			ft = font("IBMPlexSansCondensed-Medium")
	if letter_spacing_px != 0 and ft != null:
		var sp := FontVariation.new()
		sp.base_font = ft
		sp.spacing_glyph = letter_spacing_px
		ft = sp
	_font_cache[key] = ft
	return ft


## Type colour for a wedge / card type (ATTACK, DEFEND, HEAL, STATUS).
static func type_colour(type_: String) -> Color:
	var s: String = str(v(["wheel", "type_colours", type_], v(["cards", "type_colours", type_], "#ffffff")))
	return Color(s)
