class_name FwSvgCanon
extends RefCounted
## FWB6: a normalized form of an SVG role layer for text parity (generated vs the kit's browser-serialized SVG). One line per drawn leaf
## (path, rect, circle, ellipse, line, polyline, polygon, text, image, use), in document order: tag, its attributes sorted, its text,
## and the attributes of every enclosing group. Normalized: whitespace, quote style, entities, numbers to 2 dp, the generator's data-*
## tags; groups with no attributes (the role split leaves them empty) vanish. defs / clipPath / filter / gradient bodies are skipped.

const LEAF: Array[String] = ["path", "rect", "circle", "ellipse", "line", "polyline", "polygon", "text", "image", "use"]
const SKIP: Array[String] = ["defs", "clipPath", "mask", "pattern", "filter", "linearGradient", "radialGradient", "symbol", "marker", "style", "title", "desc", "metadata"]

static var _num_re: RegEx = null


## The leaf lines of an SVG string.
static func leaves(svg: String) -> PackedStringArray:
	if _num_re == null:
		_num_re = RegEx.create_from_string("-?(\\d+\\.?\\d*|\\.\\d+)(e-?\\d+)?")
	var out := PackedStringArray()
	var p := XMLParser.new()
	if p.open_buffer(svg.to_utf8_buffer()) != OK:
		return out
	var stack: Array[String] = []   # enclosing group descriptors ("" = no attributes)
	var skip_depth: int = 0
	var leaf: String = ""
	var leaf_text: String = ""
	while p.read() == OK:
		var nt: int = p.get_node_type()
		if nt == XMLParser.NODE_ELEMENT:
			var name: String = p.get_node_name()
			var empty: bool = p.is_empty()
			if skip_depth > 0 or name in SKIP:
				if not empty:
					skip_depth += 1
				continue
			if name in LEAF:
				var d: String = name + "{" + _attrs(p) + "}"
				if empty:
					out.append(_line(stack, d, ""))
				else:
					leaf = d
					leaf_text = ""
				continue
			if name == "svg":
				if not empty:
					stack.append("")
				continue
			if not empty:
				var a: String = _attrs(p)
				stack.append("" if a == "" else name + "{" + a + "}")
		elif nt == XMLParser.NODE_TEXT or nt == XMLParser.NODE_CDATA:
			if leaf != "":
				leaf_text += p.get_node_data()
		elif nt == XMLParser.NODE_ELEMENT_END:
			var name2: String = p.get_node_name()
			if skip_depth > 0:
				skip_depth -= 1
				continue
			if name2 in LEAF:
				if leaf != "":
					out.append(_line(stack, leaf, _unescape(leaf_text).strip_edges()))
					leaf = ""
				continue
			if not stack.is_empty():
				stack.pop_back()
	return out


## Compares two SVGs leaf by leaf: {equal, a_count, b_count, first_diff (index or -1), a_line, b_line, mismatches, near}. With
## `tol` > 0 two lines that differ only in numbers each within `tol` count as equal (and are counted in `near`): the generator prints
## coordinates with toFixed(1) after cos / sin, and Godot's libm and V8's fdlibm differ in the last bit, which flips a value sitting on
## a .x5 boundary by one step (0.1).
static func compare(a_svg: String, b_svg: String, tol: float = 0.0) -> Dictionary:
	var a: PackedStringArray = leaves(a_svg)
	var b: PackedStringArray = leaves(b_svg)
	var first: int = -1
	var mism: int = 0
	var near: int = 0
	for i in maxi(a.size(), b.size()):
		var x: String = a[i] if i < a.size() else "<none>"
		var y: String = b[i] if i < b.size() else "<none>"
		if x != y and tol > 0.0 and _near(x, y, tol):
			near += 1
			continue
		if x != y:
			mism += 1
			if first < 0:
				first = i
	return {"equal": mism == 0, "a_count": a.size(), "b_count": b.size(), "first_diff": first, "mismatches": mism, "near": near,
			"a_line": a[first] if first >= 0 and first < a.size() else "", "b_line": b[first] if first >= 0 and first < b.size() else ""}


static func _near(x: String, y: String, tol: float) -> bool:
	if _num_re.sub(x, "#", true) != _num_re.sub(y, "#", true):
		return false
	var xs: Array[RegExMatch] = _num_re.search_all(x)
	var ys: Array[RegExMatch] = _num_re.search_all(y)
	for i in xs.size():
		if absf(float(xs[i].get_string()) - float(ys[i].get_string())) > tol:
			return false
	return true


static func _line(stack: Array[String], d: String, text: String) -> String:
	var chain := PackedStringArray()
	for s in stack:
		if s != "":
			chain.append(s)
	return ">".join(chain) + ">" + d + ("[" + text + "]" if text != "" else "")


static func _attrs(p: XMLParser) -> String:
	var kv := PackedStringArray()
	for i in p.get_attribute_count():
		var k: String = p.get_attribute_name(i)
		var v: String = _unescape(p.get_attribute_value(i)).strip_edges()
		if k.begins_with("data-") or v == "" or k == "xmlns":
			continue
		kv.append(k + "=" + _norm(v))
	IdSort.sort_ids(kv)
	return ",".join(kv)


static func _norm(v: String) -> String:
	var out := ""
	var at: int = 0
	for m in _num_re.search_all(v):
		var s: String = "%.2f" % float(m.get_string())
		if s == "-0.00":
			s = "0.00"
		out += v.substr(at, m.get_start() - at) + s
		at = m.get_end()
	out += v.substr(at)
	return " ".join(out.split(" ", false))


static func _unescape(s: String) -> String:
	return s.replace("&quot;", "\"").replace("&apos;", "'").replace("&lt;", "<").replace("&gt;", ">").replace("&amp;", "&")
