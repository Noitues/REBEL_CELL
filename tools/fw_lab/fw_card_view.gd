class_name FwCardView
extends Control
## FW1 lab: one four-wedge card face rebuilt from cards_layout.json + port_params.json at the reference size (the 288 px cell at
## 1x, transparent). The proof card is FORTIFY: stencil number 3, the DEFEND leaf, a NOW-yellow title and the NOW mark. Element
## centres, sizes, rotations and colours come from the layout's `elements`; the card art (one `art` element, bbox only in the
## kit) is rebuilt as a silver riveted shield with a halftone face. Views never change state: this one only draws.

const HALFTONE_PITCH_PX := 3.6
const HALFTONE_DOT_PX := 0.9
const RIVET_R_PX := 3.3
const RIVET_COUNT := 5
const SHADOW_OFFSET := Vector2(1.5, 3.0)
const SHADOW_ALPHA := 0.7
const OUTLINE_K := 0.16

var card_id: String = ""
var layout: Dictionary = {}
var _elements: Array = []
var _f_title: Font
var _f_num: Font


## Reads the card from the kit. Returns false when the id is not in cards_layout.json.
func build(p_id: String) -> bool:
	card_id = p_id
	layout = FwKit.card(p_id)
	if layout.is_empty():
		return false
	_elements = layout.get("elements", [])
	_f_title = FwKit.font("Anton-Regular")
	_f_num = FwKit.font("Anton-Regular")
	var cell: float = FwKit.f(["cards", "size", "card_cell_px_1x"], 288.0)
	size = Vector2(cell, cell)
	queue_redraw()
	return true


## The layout element of a kind (first match), empty when none.
func element(kind: String) -> Dictionary:
	for e: Dictionary in _elements:
		if String(e["kind"]) == kind:
			return e
	return {}


func _paper() -> Color:
	return Color(str(FwKit.v(["cards", "die_cut", "paper_colour"], "#f3f1ea")))


func _ink() -> Color:
	return Color(str(FwKit.v(["cards", "die_cut", "ink_colour"], "#14161c")))


func _border_px() -> float:
	return FwKit.f(["cards", "die_cut", "paper_border_px_1x"], 5.9)


func _keyline_px() -> float:
	return FwKit.f(["cards", "die_cut", "ink_keyline_sticker_units"], 3.2) * FwKit.f(["cards", "size", "sticker_scale_K13"], 1.36) * FwKit.f(["cards", "size", "scale_1x"], 0.62)


func _draw() -> void:
	if _elements.is_empty():
		return
	for e: Dictionary in _elements:
		match String(e["kind"]):
			"art":
				_draw_shield(e)
			"tokrow":
				pass
			"number":
				_draw_number(e)
			"leaf":
				_draw_leaf(e)
			"title":
				_draw_title(e)
			"mark":
				_draw_mark(e)
			"cost":
				_draw_cost(e)


func _bbox(e: Dictionary) -> Rect2:
	var b: Array = e["bbox"]
	return Rect2(float(b[0]), float(b[1]), float(b[2]), float(b[3]))


## A die-cut sticker under a polygon: soft shadow, ink keyline, paper border, then the fill (caller draws on top).
func _die_cut(poly: PackedVector2Array) -> void:
	var pad: float = _border_px()
	var key: float = _keyline_px()
	var sh: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in poly:
		sh.append(p + SHADOW_OFFSET)
	for pp in Geometry2D.offset_polygon(sh, pad + key, Geometry2D.JOIN_ROUND):
		draw_colored_polygon(pp, Color(0, 0, 0, SHADOW_ALPHA * 0.55))
	for pp in Geometry2D.offset_polygon(poly, pad + key, Geometry2D.JOIN_ROUND):
		draw_colored_polygon(pp, _ink())
	for pp in Geometry2D.offset_polygon(poly, pad, Geometry2D.JOIN_ROUND):
		draw_colored_polygon(pp, _paper())


func _shield_poly(bb: Rect2) -> PackedVector2Array:
	# a flat-topped heater shield filling the art bbox (inset by the die-cut so the sticker stays inside the bbox)
	var inset: float = _border_px() + _keyline_px()
	var r := bb.grow(-inset)
	var pts := PackedVector2Array()
	var shoulder: float = r.position.y + r.size.y * 0.32
	pts.append(Vector2(r.position.x, r.position.y))
	pts.append(Vector2(r.end.x, r.position.y))
	pts.append(Vector2(r.end.x, shoulder))
	var cx: float = r.position.x + r.size.x * 0.5
	var steps: int = 14
	for i in range(1, steps):
		var t: float = float(i) / float(steps)
		var x: float = lerpf(r.end.x, cx, t)
		var y: float = lerpf(shoulder, r.end.y, pow(t, 1.3))
		pts.append(Vector2(x, y))
	pts.append(Vector2(cx, r.end.y))
	for i in range(steps - 1, 0, -1):
		var t2: float = float(i) / float(steps)
		pts.append(Vector2(lerpf(r.position.x, cx, t2), lerpf(shoulder, r.end.y, pow(t2, 1.3))))
	pts.append(Vector2(r.position.x, shoulder))
	return pts


func _draw_shield(e: Dictionary) -> void:
	var bb: Rect2 = _bbox(e)
	var poly: PackedVector2Array = _shield_poly(bb)
	_die_cut(poly)
	var body: Color = Color(str(e.get("colour", "#e4e9ef")))
	draw_colored_polygon(poly, body.darkened(0.18))
	# halftone face: a dot grid clipped to the polygon (UNREACHABLE.md item 3, baked by drawing once)
	var r2 := Rect2(bb.position, bb.size)
	var y: float = r2.position.y
	var row: int = 0
	while y < r2.end.y:
		var x: float = r2.position.x + (HALFTONE_PITCH_PX * 0.5 if row % 2 == 1 else 0.0)
		while x < r2.end.x:
			var p := Vector2(x, y)
			if Geometry2D.is_point_in_polygon(p, poly):
				draw_circle(p, HALFTONE_DOT_PX, body.darkened(0.45))
			x += HALFTONE_PITCH_PX
		y += HALFTONE_PITCH_PX * 0.5
		row += 1
	# lighter bevel inside the edge
	var closed := PackedVector2Array(poly)
	closed.append(poly[0])
	draw_polyline(closed, Color(1, 1, 1, 0.85), 2.4, true)
	# rivets along the top
	var inset: float = _border_px() + _keyline_px() + 8.0
	for i in RIVET_COUNT:
		var t: float = float(i) / float(RIVET_COUNT - 1)
		var rp := Vector2(lerpf(bb.position.x + inset + 6.0, bb.end.x - inset - 6.0, t), bb.position.y + inset + 2.0)
		draw_circle(rp, RIVET_R_PX + 1.4, _ink())
		draw_circle(rp, RIVET_R_PX, Color.WHITE)


func _draw_outlined_text(font: Font, c: Vector2, txt: String, fs: int, fill: Color, outline_col: Color, outline_px: int, rot_deg: float) -> void:
	var ts: Vector2 = font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	var asc: float = font.get_ascent(fs)
	var desc: float = font.get_descent(fs)
	var base := Vector2(-ts.x * 0.5, (asc - desc) * 0.5)
	draw_set_transform(c, deg_to_rad(rot_deg), Vector2.ONE)
	draw_string_outline(font, base, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, outline_px, outline_col)
	draw_string(font, base, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, fill)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_number(e: Dictionary) -> void:
	var args: Dictionary = e["args"]
	var bb: Rect2 = _bbox(e)
	var txt: String = String(args["value"])
	# stencil number: font size from the layout's bbox height (cap height of the face ~ 0.73 of the em)
	var fs: int = int(roundf(bb.size.y * 0.72 * float(e.get("scale", 0.84)) / 0.62 * 0.78))
	var outline: int = int(roundf(float(fs) * OUTLINE_K))
	var c: Vector2 = Vector2(float(e["cx"]), float(e["cy"]))
	# white face with a heavy ink outline (the reference face); the kit's `col` (lime) is the die-cut keyline colour only
	_draw_outlined_text(_f_num, c, txt, fs, _paper(), _ink(), outline, float(e.get("rot_deg", 0.0)))


func _draw_leaf(e: Dictionary) -> void:
	var bb: Rect2 = _bbox(e)
	var col: Color = Color(str(e.get("colour", "#1fe0ff")))
	var c: Vector2 = bb.get_center()
	var hw: float = bb.size.x * 0.5 - 4.0
	var hh: float = bb.size.y * 0.5 - 4.0
	# a faceted gem: broad table, short crown, point down
	var poly := PackedVector2Array([c + Vector2(-hw * 0.78, -hh), c + Vector2(hw * 0.78, -hh), c + Vector2(hw, -hh * 0.4),
			c + Vector2(hw * 0.7, hh * 0.35), c + Vector2(0.0, hh), c + Vector2(-hw * 0.7, hh * 0.35), c + Vector2(-hw, -hh * 0.4)])
	_die_cut(poly)
	draw_colored_polygon(poly, col)
	var table := PackedVector2Array([c + Vector2(-hw * 0.62, -hh * 0.82), c + Vector2(hw * 0.62, -hh * 0.82), c + Vector2(hw * 0.84, -hh * 0.38), c + Vector2(-hw * 0.84, -hh * 0.38)])
	draw_colored_polygon(table, col.lightened(0.45))
	var closed := PackedVector2Array(poly)
	closed.append(poly[0])
	draw_polyline(closed, _ink(), 1.8, true)
	draw_polyline(PackedVector2Array([c + Vector2(-hw * 0.84, -hh * 0.38), c + Vector2(0, hh * 0.8), c + Vector2(hw * 0.84, -hh * 0.38)]), col.darkened(0.25), 1.6, true)


func _draw_title(e: Dictionary) -> void:
	var args: Dictionary = e["args"]
	var bb: Rect2 = _bbox(e)
	var txt: String = String(args["text"])
	var col: Color = Color(str(e.get("colour", "#e4ff1a")))
	# size the face so the string (plus outline and paper border) spans the layout's bbox width along its rotation
	var target_w: float = bb.size.x * 0.80
	var fs: int = 40
	var ts: Vector2 = _f_title.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	fs = int(floorf(float(fs) * target_w / maxf(ts.x, 1.0) * 1.0))
	var rot: float = float(e.get("rot_deg", 0.0))
	var c: Vector2 = Vector2(float(e["cx"]), float(e["cy"]))
	var pad: int = int(roundf(_border_px() + _keyline_px()))
	_draw_outlined_text(_f_title, c, txt, fs, _paper(), _paper(), pad * 2 + 2, rot)
	_draw_outlined_text(_f_title, c, txt, fs, col, _ink(), int(roundf(float(fs) * 0.1)), rot)


func _draw_mark(e: Dictionary) -> void:
	var bb: Rect2 = _bbox(e)
	var c: Vector2 = bb.get_center()
	var lime: Color = Color(str(FwKit.v(["cards", "palette"], [])[9]["hex"])) if (FwKit.v(["cards", "palette"], []) as Array).size() > 9 else Color("#d8ff3a")
	# NOW = two stacked chevrons pointing down (the activation mark), lime with ink keyline and paper border
	var w: float = bb.size.x * 0.40
	var th: float = bb.size.y * 0.18
	for k in 2:
		var y0: float = c.y - bb.size.y * 0.18 + float(k) * bb.size.y * 0.30
		var pts := PackedVector2Array([Vector2(c.x - w, y0), Vector2(c.x, y0 + w * 0.8), Vector2(c.x + w, y0)])
		draw_polyline(pts, _ink(), th + 2.0 * (_border_px() * 0.5 + _keyline_px()), true)
		draw_polyline(pts, _paper(), th + 2.0 * (_keyline_px()), true)
		draw_polyline(pts, lime, th, true)


func _draw_cost(e: Dictionary) -> void:
	var args: Dictionary = e["args"]
	var bb: Rect2 = _bbox(e)
	var col: Color = Color(str(e.get("colour", "#1f3c96")))
	var fs: int = int(roundf(bb.size.y * 1.12))
	var c: Vector2 = bb.get_center()
	_draw_outlined_text(_f_num, c, String(args["value"]), fs, col, _paper(), 8, 0.0)
