class_name FwSpraySplit
extends RefCounted
## KVG3: splits a kit / generated role SVG into its crisp part and its f14 spray-stencil part. The spray groups are the elements whose
## `filter` is `url(#f14_spN)` (the generator's spray14 wrapper: icons, value numbers, card icons and card digits). `crisp` is the
## document without them; `spray[N]` keeps every ancestor open tag (so camera / card transforms still apply) and only the spray
## elements of variant N. Pure string work, cached by the document's hash. Used by the wheel view and the card view; FwSprayStage
## draws the spray part through the f14 shader.

const VARIANTS: int = 3
const FILTER_MARK := "filter=\"url(#f14_sp"

static var _cache: Dictionary = {}
static var _tok_re: RegEx = null


## {"crisp": String, "spray": Array[String] (VARIANTS entries, "" when the variant has none), "count": int (spray elements)}.
static func split(svg: String) -> Dictionary:
	var key: int = svg.hash()
	if _cache.has(key):
		return _cache[key]
	var res: Dictionary = _split(svg)
	_cache[key] = res
	if _cache.size() > 96:
		_cache.erase(_cache.keys()[0])
	return res


## The variant (0..2) a tag carries, or -1.
static func variant_of(tag: String) -> int:
	var at: int = tag.find(FILTER_MARK)
	if at < 0:
		return -1
	return int(tag.substr(at + FILTER_MARK.length(), 1))


static func _split(svg: String) -> Dictionary:
	if not svg.contains(FILTER_MARK):
		return {"crisp": svg, "spray": ["", "", ""], "count": 0}
	if _tok_re == null:
		_tok_re = RegEx.new()
		_tok_re.compile("<[^>]+>|[^<]+")
	# element tree: node = {tag, kids: Array, text: String, variant: int, has: int mask of variants below}
	var root: Dictionary = {"tag": "", "kids": [], "variant": -1, "mask": 0, "leaf": false}
	var stack: Array[Dictionary] = [root]
	for m in _tok_re.search_all(svg):
		var t: String = m.get_string()
		var top: Dictionary = stack[stack.size() - 1]
		if t.begins_with("</"):
			if stack.size() > 1:
				var done: Dictionary = stack.pop_back()
				var par: Dictionary = stack[stack.size() - 1]
				par["mask"] = int(par["mask"]) | int(done["mask"])
			continue
		if t.begins_with("<"):
			var closed: bool = t.ends_with("/>")
			var v: int = variant_of(t) if not t.begins_with("<?") else -1
			var node: Dictionary = {"tag": t, "kids": [], "variant": v, "mask": (1 << v) if v >= 0 else 0, "leaf": closed}
			(top["kids"] as Array).append(node)
			if closed:
				top["mask"] = int(top["mask"]) | int(node["mask"])
			else:
				stack.append(node)
			continue
		(top["kids"] as Array).append({"tag": t, "kids": [], "variant": -1, "mask": 0, "leaf": true, "raw": true})
	while stack.size() > 1:
		var d2: Dictionary = stack.pop_back()
		var p2: Dictionary = stack[stack.size() - 1]
		p2["mask"] = int(p2["mask"]) | int(d2["mask"])
	var crisp := PackedStringArray()
	_emit_crisp(root, crisp)
	var spray: Array[String] = []
	var count: int = 0
	for v in VARIANTS:
		if (int(root["mask"]) >> v) & 1 == 0:
			spray.append("")
			continue
		var out := PackedStringArray()
		count += _emit_spray(root, v, false, out)
		spray.append("".join(out))
	return {"crisp": "".join(crisp), "spray": spray, "count": count}


static func _close_of(tag: String) -> String:
	var name: String = tag.substr(1).get_slice(" ", 0).get_slice(">", 0).get_slice("/", 0)
	return "</%s>" % name


static func _emit_crisp(n: Dictionary, out: PackedStringArray) -> void:
	if int(n["variant"]) >= 0:
		return
	if String(n["tag"]) != "":
		out.append(String(n["tag"]))
	for k: Dictionary in n["kids"]:
		_emit_crisp(k, out)
	if String(n["tag"]) != "" and not bool(n["leaf"]):
		out.append(_close_of(String(n["tag"])))


## One variant's spray part: ancestors of a spray element are kept (open + close tag), a spray element whole, <defs> whole, the rest dropped.
static func _emit_spray(n: Dictionary, v: int, inside: bool, out: PackedStringArray) -> int:
	var tag: String = String(n["tag"])
	var is_defs: bool = tag.begins_with("<defs")
	if n.has("raw"):
		if inside:
			out.append(tag)
		return 0
	var mine: bool = int(n["variant"]) == v
	if not inside and not mine and tag != "" and not is_defs and (int(n["mask"]) >> v) & 1 == 0:
		return 0   # a branch with nothing sprayed of this variant
	var emit_all: bool = inside or mine or is_defs
	var found: int = 1 if mine else 0
	if tag != "":
		out.append(tag)
	for k: Dictionary in n["kids"]:
		found += _emit_spray(k, v, emit_all, out)
	if tag != "" and not bool(n["leaf"]):
		out.append(_close_of(tag))
	return found


## Splits `svg` and registers the parts as generated kit files `<base>_crisp.svg` and `<base>_spray0..2.svg` (FwKit.kit_text / svg_texture /
## FwSvgText read them like any kit file). Returns {"crisp": rel, "spray": Array[String] of rels ("" for an unused variant), "count": int}.
static func register(base: String, svg: String) -> Dictionary:
	var parts: Dictionary = split(svg)
	var crisp_rel: String = base + "_crisp.svg"
	FwKit.generated[crisp_rel] = String(parts["crisp"])
	var rels: Array[String] = []
	for v in VARIANTS:
		var text: String = String((parts["spray"] as Array)[v])
		var rel: String = "%s_spray%d.svg" % [base, v]
		if text == "":
			FwKit.generated.erase(rel)
			rels.append("")
		else:
			FwKit.generated[rel] = text
			rels.append(rel)
	return {"crisp": crisp_rel, "spray": rels, "count": int(parts["count"])}
