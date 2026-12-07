class_name FwKit
extends RefCounted
## FW1 param loader: reads the PK1 port kit (copied under tools/fw_lab/kit/, art-pass @ 438cf24c) as data. Nothing in the
## lab types a kit value; geometry, palette, sizes and drip knobs come from port_params.json, the card layout from
## cards_layout.json, each wheel still from <still>_state.json. Pure reads, no state.

const KIT_DIR := "res://tools/fw_lab/kit"
const STILLS: Array[String] = ["idle", "idle_clean", "mid_sendit_corp_attack", "mid_sendit_ours_attack", "spin_end"]

static var _json_cache: Dictionary = {}
static var _tex_cache: Dictionary = {}
static var _font_cache: Dictionary = {}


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


## A texture from a kit PNG (read as a raw image, so no import step is needed).
static func texture(rel: String) -> Texture2D:
	if _tex_cache.has(rel):
		return _tex_cache[rel]
	var img := Image.load_from_file(ProjectSettings.globalize_path("%s/%s" % [KIT_DIR, rel]))
	var tex: Texture2D = null
	if img != null and not img.is_empty():
		img.generate_mipmaps()
		tex = ImageTexture.create_from_image(img)
	_tex_cache[rel] = tex
	return tex


## One role layer of a wheel still (kit/vector/wheel/<still>/<role>.svg) rasterised by Godot's SVG importer at 1x
## (geometry and flat fills only: Godot drops text and filters). Null when the file is missing or fails to load.
static func layer(still: String, role: String) -> Texture2D:
	return svg_texture("vector/wheel/%s/%s.svg" % [still, role])


## One role layer of a card (kit/vector/<ID>/<role>.svg), same rasteriser as layer().
static func card_layer(card_id: String, role: String) -> Texture2D:
	return svg_texture("vector/%s/%s.svg" % [card_id, role])


## A kit SVG (path relative to the kit folder) rasterised at 1x, cached. Null when missing or unloadable.
static func svg_texture(rel: String) -> Texture2D:
	var key: String = "svg:%s" % rel
	if _tex_cache.has(key):
		return _tex_cache[key]
	var f := FileAccess.open("%s/%s" % [KIT_DIR, rel], FileAccess.READ)
	var tex: Texture2D = null
	if f != null:
		var img := Image.new()
		# ThorVG blurs the wvMist halo hard and cannot run the f14 spray stencil: drop the halo and the spray so the ink icons stay crisp
		var svg: String = _flatten_patterns(f.get_as_text()).replace("opacity=\".42\" filter=\"url(#wvMist)\"", "opacity=\"0\"")
		for sp in ["f14_sp0", "f14_sp1", "f14_sp2"]:
			svg = svg.replace("filter=\"url(#%s)\"" % sp, "")
		if img.load_svg_from_string(svg, 1.0) == OK:
			img.convert(Image.FORMAT_RGBA8)
			tex = ImageTexture.create_from_image(img)
	_tex_cache[key] = tex
	return tex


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


## An icon PNG from refs/icons (kit/icons/<name>.png, 256 px = 2x of the 128 px 1x icon, viewBox 128 for size 100).
static func icon(name_: String) -> Texture2D:
	return texture("icons/%s.png" % name_)


## A repo font by name (assets/fonts). The kit's stencil / block families are not in the repo: see FW1 report (substituted).
static func font(name_: String) -> Font:
	if _font_cache.has(name_):
		return _font_cache[name_]
	var ft: Font = load("res://assets/fonts/%s.ttf" % name_) as Font
	_font_cache[name_] = ft
	return ft


## Type colour for a wedge / card type (ATTACK, DEFEND, HEAL, STATUS).
static func type_colour(type_: String) -> Color:
	var s: String = str(v(["wheel", "type_colours", type_], v(["cards", "type_colours", type_], "#ffffff")))
	return Color(s)
