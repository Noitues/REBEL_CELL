extends RefCounted
## CO2 scene lint (A-202: "extend PencilLint into a scene lint"). Reads a built screen's tree and changes nothing.
## Preload it (`const CohesionLint := preload("res://tools/cohesion/cohesion_lint.gd")`); tests run it on the capture
## fixtures (tests/unit/test_co2_cohesion.gd). Checks:
## - **duplicate labels** (A-210): the same words shown more than once on one screen (visible Labels, RichTextLabels,
##   Buttons and pencil words, compared trimmed and upper-cased; numbers and one- or two-letter words are not facts);
## - **non-kit lines** (5.6 pencil: one wax pencil): a visible Line2D that is not a stroke of the pencil kit
##   (GreasePencilMark / GreasePencilWord / GreasePencilArt);
## - **emissive route geometry** (A-214: no glowing route geometry in scenes): a visible 3D mesh whose name reads as a
##   route, path, lane or link and whose material emits (StandardMaterial3D emission on, or unshaded with additive
##   blending);
## - **pencil cover**: PencilLint's own violations (no UI over a stroke).

## Node-name words that make a 3D mesh a route piece.
const ROUTE_WORDS: PackedStringArray = ["route", "path", "lane", "link", "trail"]
## Words shorter than this are not counted as facts (chips like "A3", key caps like "Z").
const MIN_WORD_LEN := 3


## Every visible text on `root`'s screen as {text (as shown), key (compared), node}.
static func texts(root: Node) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	_texts(root, out)
	return out


static func _texts(n: Node, out: Array[Dictionary]) -> void:
	if n is CanvasItem and not (n as CanvasItem).is_visible_in_tree():
		return
	var t: String = ""
	if n is Label:
		t = (n as Label).text
	elif n is RichTextLabel:
		t = (n as RichTextLabel).get_parsed_text()
	elif n is Button:
		t = (n as Button).text
	elif n is GreasePencilWord:
		t = (n as GreasePencilWord).text
	var key: String = t.strip_edges().to_upper()
	if key.length() >= MIN_WORD_LEN and not key.is_valid_float():
		out.append({"text": t, "key": key, "node": n})
	for c in n.get_children():
		_texts(c, out)


## Words shown more than once: {key: count}, keys sorted (deterministic).
static func duplicate_labels(root: Node) -> Dictionary:
	var counts: Dictionary = {}
	for e in texts(root):
		counts[e["key"]] = int(counts.get(e["key"], 0)) + 1
	var keys: Array = counts.keys()
	IdSort.sort_ids(keys)
	var out: Dictionary = {}
	for k in keys:
		if int(counts[k]) > 1:
			out[k] = counts[k]
	return out


## True when `word` (any case) is shown on `root`'s screen.
static func shows(root: Node, word: String) -> bool:
	var key: String = word.strip_edges().to_upper()
	for e in texts(root):
		if e["key"] == key:
			return true
	return false


## Visible Line2D nodes that are not strokes of the pencil kit, as node paths (sorted).
static func non_kit_lines(root: Node) -> PackedStringArray:
	var out: PackedStringArray = []
	for n in root.find_children("*", "Line2D", true, false):
		var ln := n as Line2D
		if not ln.is_visible_in_tree() or _in_pencil_kit(ln):
			continue
		out.append(str(root.get_path_to(ln)))
	var ids: Array = Array(out)
	IdSort.sort_ids(ids)
	out = PackedStringArray(ids)
	return out


static func _in_pencil_kit(n: Node) -> bool:
	var p: Node = n.get_parent()
	while p != null:
		if p is GreasePencilMark or p is GreasePencilWord or p is GreasePencilArt:
			return true
		p = p.get_parent()
	return false


## Visible 3D route meshes whose material emits, as node paths (sorted).
static func emissive_routes(root: Node) -> PackedStringArray:
	var out: PackedStringArray = []
	for n in root.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		if not g.is_visible_in_tree() or not _is_route(String(g.name)):
			continue
		if _emits(g.material_override) or (g is MeshInstance3D and _mesh_emits(g as MeshInstance3D)):
			out.append(str(root.get_path_to(g)))
	var ids: Array = Array(out)
	IdSort.sort_ids(ids)
	out = PackedStringArray(ids)
	return out


static func _is_route(node_name: String) -> bool:
	var low: String = node_name.to_lower()
	for w in ROUTE_WORDS:
		if low.contains(w):
			return true
	return false


static func _mesh_emits(mi: MeshInstance3D) -> bool:
	if mi.mesh == null:
		return false
	for i in mi.mesh.get_surface_count():
		if _emits(mi.get_active_material(i)):
			return true
	return false


static func _emits(m: Material) -> bool:
	var sm := m as BaseMaterial3D
	if sm == null:
		return false
	if sm.emission_enabled:
		return true
	return sm.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED and sm.blend_mode == BaseMaterial3D.BLEND_MODE_ADD


## Every check on `root` in one report: {duplicates, non_kit_lines, emissive_routes, pencil_cover}.
static func report(root: Node) -> Dictionary:
	return {"duplicates": duplicate_labels(root), "non_kit_lines": non_kit_lines(root),
		"emissive_routes": emissive_routes(root), "pencil_cover": PencilLint.violations(root).size()}
