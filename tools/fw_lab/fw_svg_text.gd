class_name FwSvgText
extends RefCounted
## FW2 lab: the text that Godot's SVG importer drops. Reads the <text> elements (position, anchor, size, fill, stroke, letter
## spacing, enclosing group transforms) from a kit role SVG and draws them on a CanvasItem with repo fonts. Kit families that are
## not in the repo are substituted (FONTS.md): Big Shoulders Stencil -> Anton, IBM Plex Mono -> Share Tech Mono, Bungee -> Anton,
## Oxanium -> IBM Plex Sans Condensed. Views never change state: this only draws.

const FAMILY_FONT: Dictionary = {
	"Big Shoulders Stencil Display": "Anton-Regular",
	"IBM Plex Mono": "ShareTechMono-Regular",
	"Bungee": "Anton-Regular",
	"Oxanium": "IBMPlexSansCondensed-Medium",
	"Anton": "Anton-Regular",
	"Permanent Marker": "PermanentMarker-Regular",
}
## Horizontal stretch for substitutes much narrower than the kit family (Anton for Bungee).
const WIDTH_SCALE: Dictionary = {"Bungee": 1.45}
const DEFAULT_FONT := "IBMPlexSansCondensed-Medium"
const FAUX_BOLD_WEIGHT := 600
const FAUX_BOLD_HEAVY_WEIGHT := 900
const FAUX_BOLD := 0.04       ## outline px per font px for weights 600-800
const FAUX_BOLD_HEAVY := 0.05

static var _tag_re: RegEx = null
static var _attr_re: RegEx = null
static var _cache: Dictionary = {}


## Parsed text items of one kit role SVG: Array of {text, x, y, anchor, family, size, fill, stroke, stroke_w, spacing, opacity, xf}.
## xf is the accumulated group Transform2D (identity when the text is not inside a transformed group).
static func items(still: String, role: String) -> Array[Dictionary]:
	return items_at("vector/wheel/%s/%s.svg" % [still, role])


## Parsed text items of any kit SVG (path relative to the kit folder), cached.
static func items_at(rel: String) -> Array[Dictionary]:
	if _cache.has(rel):
		return _cache[rel]
	var out: Array[Dictionary] = []
	var f := FileAccess.open("%s/%s" % [FwKit.KIT_DIR, rel], FileAccess.READ)
	if f != null:
		out = parse(f.get_as_text())
	_cache[rel] = out
	return out


## Draws a list of parsed items.
static func draw_items(ci: CanvasItem, list: Array[Dictionary]) -> void:
	for it: Dictionary in list:
		draw_item(ci, it)


## Parses the <text> elements of an SVG string (see items()).
static func parse(svg: String) -> Array[Dictionary]:
	_ensure_re()
	var out: Array[Dictionary] = []
	var stack: Array[Transform2D] = [Transform2D.IDENTITY]
	var clipped: Array[bool] = [false]   ## inside a clip-path group (highlight bands the importer cannot clip): not drawn
	var in_defs: int = 0
	for m in _tag_re.search_all(svg):
		var tag: String = m.get_string()
		if tag.begins_with("<defs"):
			in_defs += 1
		elif tag.begins_with("</defs"):
			in_defs -= 1
		elif in_defs > 0:
			continue
		elif tag.begins_with("</g"):
			if stack.size() > 1:
				stack.pop_back()
				clipped.pop_back()
		elif tag.begins_with("<g"):
			var a: Dictionary = _attrs(tag)
			var xf: Transform2D = stack[stack.size() - 1] * _transform(String(a.get("transform", "")))
			if tag.ends_with("/>"):
				continue
			stack.append(xf)
			clipped.append(clipped[clipped.size() - 1] or a.has("clip-path") or String(a.get("filter", "")).contains("f9_sh"))
		elif tag.begins_with("<text"):
			if clipped[clipped.size() - 1]:
				continue
			var a2: Dictionary = _attrs(tag)
			var body: String = tag.substr(tag.find(">") + 1)
			body = body.substr(0, body.rfind("</text>"))
			var own: Transform2D = _transform(String(a2.get("transform", "")))
			out.append({
				"text": _unescape(body),
				"x": float(a2.get("x", "0")), "y": float(a2.get("y", "0")),
				"anchor": String(a2.get("text-anchor", "start")),
				"family": _first_family(String(a2.get("font-family", ""))),
				"size": float(a2.get("font-size", "16")),
				"fill": String(a2.get("fill", "#000000")),
				"stroke": String(a2.get("stroke", "")),
				"stroke_w": float(a2.get("stroke-width", "0")),
				"spacing": float(a2.get("letter-spacing", "0")),
				"weight": int(a2.get("font-weight", "400")),
				"opacity": float(a2.get("opacity", "1")),
				"xf": stack[stack.size() - 1] * own,
			})
	return out


## Draws the items of one role on `ci` (call from its _draw). `skip` filters by text (Callable(item) -> bool, true = skip).
static func draw_role(ci: CanvasItem, still: String, role: String, skip: Callable = Callable()) -> void:
	for it: Dictionary in items(still, role):
		if skip.is_valid() and bool(skip.call(it)):
			continue
		draw_item(ci, it)


## Draws one parsed item.
static func draw_item(ci: CanvasItem, it: Dictionary) -> void:
	var font: Font = FwKit.font(String(FAMILY_FONT.get(String(it["family"]), DEFAULT_FONT)))
	if font == null:
		return
	var fs: int = int(roundf(float(it["size"])))
	var txt: String = String(it["text"])
	var sp: float = float(it["spacing"])
	var w: float = font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + sp * float(maxi(txt.length() - 1, 0))
	var x0: float = 0.0
	match String(it["anchor"]):
		"middle":
			x0 = -w * 0.5
		"end":
			x0 = -w
	var xf: Transform2D = it["xf"]
	var sx: float = float(WIDTH_SCALE.get(String(it["family"]), 1.0))
	if sx != 1.0:
		# the substitute is narrower than the kit family: stretch about the anchor x so the word spans what the layout spans
		var px: float = float(it["x"])
		xf = xf * Transform2D(0.0, Vector2(px, 0.0)) * Transform2D(Vector2(sx, 0.0), Vector2(0.0, 1.0), Vector2.ZERO) * Transform2D(0.0, Vector2(-px, 0.0))
	ci.draw_set_transform_matrix(xf)
	var pos := Vector2(float(it["x"]) + x0, float(it["y"]))
	var fill: Color = _colour(String(it["fill"]), float(it["opacity"]))
	var stroke_w: float = float(it["stroke_w"])
	if String(it["stroke"]) != "" and String(it["stroke"]) != "none" and stroke_w > 0.0:
		ci.draw_string_outline(font, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, int(stroke_w), _colour(String(it["stroke"]), float(it["opacity"])))
	# the substitutes have one weight: fake the missing bold with a same-colour outline (FONTS.md substitutes)
	var bold_px: int = 0
	if int(it["weight"]) >= FAUX_BOLD_HEAVY_WEIGHT:
		bold_px = int(roundf(fs * FAUX_BOLD_HEAVY))
	elif int(it["weight"]) >= FAUX_BOLD_WEIGHT:
		bold_px = int(roundf(fs * FAUX_BOLD))
	if bold_px > 0 and String(it["family"]) != "Permanent Marker":
		ci.draw_string_outline(font, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, bold_px, fill)
	ci.draw_string(font, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, fill)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)


static func _ensure_re() -> void:
	if _tag_re != null:
		return
	_tag_re = RegEx.new()
	_tag_re.compile("<defs[^>]*>|</defs>|<g[^>]*>|</g>|<text[^>]*>[^<]*</text>")
	_attr_re = RegEx.new()
	_attr_re.compile("([a-zA-Z:-]+)=\"([^\"]*)\"")


static func _attrs(tag: String) -> Dictionary:
	var open: String = tag.substr(0, tag.find(">") + 1)
	var out: Dictionary = {}
	for m in _attr_re.search_all(open):
		out[m.get_string(1)] = m.get_string(2)
	return out


static func _first_family(raw: String) -> String:
	var s: String = raw.replace("&quot;", "").replace("'", "")
	return s.split(",")[0].strip_edges()


static func _unescape(s: String) -> String:
	return s.replace("&amp;", "&").replace("&lt;", "<").replace("&gt;", ">").replace("&quot;", "\"").replace("&#183;", "·").replace("&apos;", "'")


static func _colour(s: String, a: float) -> Color:
	if s == "" or s == "none":
		return Color(0, 0, 0, 0)
	var c: Color = Color.from_string(s, Color.WHITE)
	c.a *= a
	return c


## SVG transform list (translate, rotate, scale, matrix) to a Transform2D.
static func _transform(s: String) -> Transform2D:
	var xf: Transform2D = Transform2D.IDENTITY
	if s == "":
		return xf
	var re := RegEx.new()
	re.compile("(translate|rotate|scale|matrix)\\(([^)]*)\\)")
	for m in re.search_all(s):
		var nums: PackedFloat64Array = PackedFloat64Array()
		for p in m.get_string(2).replace(",", " ").split(" ", false):
			nums.append(float(p))
		var t: Transform2D = Transform2D.IDENTITY
		match m.get_string(1):
			"translate":
				t = Transform2D(0.0, Vector2(nums[0], nums[1] if nums.size() > 1 else 0.0))
			"scale":
				t = Transform2D(0.0, Vector2(nums[0], nums[1] if nums.size() > 1 else nums[0]), 0.0, Vector2.ZERO)
			"rotate":
				t = Transform2D(deg_to_rad(nums[0]), Vector2.ZERO)
				if nums.size() >= 3:
					var c := Vector2(nums[1], nums[2])
					t = Transform2D(0.0, c) * t * Transform2D(0.0, -c)
			"matrix":
				if nums.size() >= 6:
					t = Transform2D(Vector2(nums[0], nums[1]), Vector2(nums[2], nums[3]), Vector2(nums[4], nums[5]))
		xf = xf * t
	return xf
