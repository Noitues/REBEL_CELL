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
