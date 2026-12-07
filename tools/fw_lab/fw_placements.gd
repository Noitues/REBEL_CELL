class_name FwPlacements
extends Node2D
## FW3 lab: the SEND IT event splats of one wheel still, drawn from `placements.list` in refs/wheel/<still>_state.json (recipe section
## 3.4: the splats, paint blobs and spark lines an attack leaves). Disc splats are circles, blobs are the polygon path of their
## atlas sprite (pivot, scale, rotation), spark lines are one-pixel-ish strokes. The wedge's own paint (under splats, blobs, specks)
## is NOT read from here: FwWedgePaint places those with the port's seeds. Rubber stamps, glyph shapes, rects and text of the top
## pass are not redrawn (FW3 report). Views never change state: this only draws.

const DRAWN_CLASSES: Array[String] = ["splat_disc", "blob", "spark_line", "stamp"]
const SPARK_WIDTH := 1.4

static var _shape_cache: Dictionary = {}
var _items: Array[Dictionary] = []


## Binds one still's placements of one role (drawn by this node as a child layer; additive roles get an add material).
func setup(state: Dictionary, role: String, additive: bool = false) -> void:
	_items = items(state, role)
	if additive:
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = mat
	queue_redraw()


## The drawable placements of one role of a still, in z order.
static func items(state: Dictionary, role: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for p: Variant in (state.get("placements", {}) as Dictionary).get("list", []):
		var d: Dictionary = p
		if String(d.get("role", "")) == role and DRAWN_CLASSES.has(String(d.get("class", ""))):
			out.append(d)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("z", 0)) < int(b.get("z", 0)))
	return out


func _draw() -> void:
	draw_items(self, _items)


## Draws a list from items() on any CanvasItem.
static func draw_items(ci: CanvasItem, list: Array[Dictionary]) -> void:
	for it: Dictionary in list:
		var col := Color(Color.from_string(String(it.get("colour", "#ffffff")), Color.WHITE), float(it.get("alpha", 1.0)))
		var pos := Vector2(float(it["x"]), float(it["y"]))
		var sc: float = float(it.get("scale", 1.0))
		match String(it["class"]):
			"splat_disc":
				ci.draw_circle(pos, sc, col)
			"spark_line":
				var a: float = deg_to_rad(float(it.get("rot_deg", 0.0)))
				ci.draw_line(pos, pos + Vector2(cos(a), sin(a)) * sc, col, SPARK_WIDTH, true)
			"stamp":
				# the rubber stamp's body (shape_01 = three full circles) filled and stroked in the stamp colour: a solid blob
				var half_w: float = float((it.get("outline", {}) as Dictionary).get("width_px", 0.0)) * 0.5
				var rot_s: float = deg_to_rad(float(it.get("rot_deg", 0.0)))
				var piv: Vector2 = _pivot(String(it.get("sprite", "")))
				for c: Vector3 in _circles(String(it.get("sprite", ""))):
					ci.draw_circle(pos + (Vector2(c.x, c.y) - piv).rotated(rot_s) * sc, c.z * sc + half_w, col)
			"blob":
				var poly: PackedVector2Array = _shape(String(it.get("sprite", "")))
				if poly.size() >= 3:
					var pivot: Vector2 = _pivot(String(it["sprite"]))
					var rot: float = deg_to_rad(float(it.get("rot_deg", 0.0)))
					var out := PackedVector2Array()
					for q in poly:
						out.append(pos + (q - pivot).rotated(rot) * sc)
					ci.draw_colored_polygon(out, col)


static func _atlas() -> Dictionary:
	return FwKit.json("atlas/atlas.json").get("sprites", {})


static func _pivot(sprite: String) -> Vector2:
	var pv: Array = (_atlas().get(sprite, {}) as Dictionary).get("pivot_local", [0, 0])
	return Vector2(float(pv[0]), float(pv[1]))


## The polygon of an atlas path sprite (M / L / Z commands only; arcs are not parsed: those shapes return empty).
static func _shape(sprite: String) -> PackedVector2Array:
	if _shape_cache.has(sprite):
		return _shape_cache[sprite]
	var pts := PackedVector2Array()
	var d: String = String((_atlas().get(sprite, {}) as Dictionary).get("d", ""))
	if d != "" and not d.contains("A"):
		var re := RegEx.new()
		re.compile("(-?[0-9.]+),(-?[0-9.]+)")
		for m in re.search_all(d):
			pts.append(Vector2(float(m.get_string(1)), float(m.get_string(2))))
	_shape_cache[sprite] = pts
	return pts


## The full circles (centre x, centre y, radius) of an arc-only atlas path: each `M x1,y1 A r,r 0 1 0 x2,y2` whose chord is a diameter.
static func _circles(sprite: String) -> Array[Vector3]:
	var key: String = "c:" + sprite
	if _shape_cache.has(key):
		return _shape_cache[key]
	var out: Array[Vector3] = []
	var d: String = String((_atlas().get(sprite, {}) as Dictionary).get("d", ""))
	var re := RegEx.new()
	re.compile("M(-?[0-9.]+),(-?[0-9.]+) A([0-9.]+),[0-9.]+ 0 1 0 (-?[0-9.]+),(-?[0-9.]+)")
	for m in re.search_all(d):
		var a := Vector2(float(m.get_string(1)), float(m.get_string(2)))
		var b := Vector2(float(m.get_string(4)), float(m.get_string(5)))
		var r: float = float(m.get_string(3))
		if absf(a.distance_to(b) - 2.0 * r) < 0.5:
			var mid: Vector2 = (a + b) * 0.5
			out.append(Vector3(mid.x, mid.y, r))
	_shape_cache[key] = out
	return out
