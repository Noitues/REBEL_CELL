class_name FwPlacements
extends Node2D
## FW3 lab: the SEND IT event splats of one wheel still, drawn from `placements.list` in refs/wheel/<still>_state.json (recipe section
## 3.4: the splats, paint blobs and spark lines an attack leaves). Disc splats are circles, blobs are the polygon path of their
## atlas sprite (pivot, scale, rotation), spark lines are one-pixel-ish strokes. The wedge's own paint (under splats, blobs, specks)
## is NOT read from here: FwWedgePaint places those with the port's seeds. Rubber stamps, glyph shapes, rects and text of the top
## pass are not redrawn (FW3 report). Views never change state: this only draws.

const STENCIL_WEIGHT := 900   ## FONTS.md: the stencil stamps are wght 900
const VIRUS_STAMP_SPRITE := "shape_01"   ## the atlas path of the biohazard (filled)
const VIRUS_LINE_SPRITE := "shape_03"   ## the same glyph, stroked
const DRAWN_CLASSES: Array[String] = ["splat_disc", "blob", "spark_line", "stamp", "shape", "ring", "rect", "text"]
const RING_SEGMENTS := 64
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
			"stamp", "shape":
				_draw_path_sprite(ci, it, pos, sc, col)
			"ring":
				# disc_ring: a unit circle outline, scale = radius px (the stroke width is in px)
				ci.draw_arc(pos, sc, 0.0, TAU, RING_SEGMENTS, col, float(it.get("stroke_width_px", 1.0)), true)
			"rect":
				_draw_rect(ci, it, pos, col)
			"text":
				# FW5: the stamped numbers are the kit's stencil face (Big Shoulders Stencil Display at wght 900), turned by rot_deg
				var fam: String = _family(String(it.get("font_family", "")))
				var font: Font = FwKit.font_for(fam, STENCIL_WEIGHT if fam.contains("Stencil") else 700)
				var fs: int = int(roundf(float(it.get("font_size", 16.0)) * sc))
				var txt: String = String(it.get("text", ""))
				var w: float = font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
				ci.draw_set_transform(pos, deg_to_rad(float(it.get("rot_deg", 0.0))), Vector2.ONE)
				ci.draw_string(font, Vector2(-w * 0.5, 0.0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
				ci.draw_set_transform_matrix(Transform2D.IDENTITY)
			"blob":
				var poly: PackedVector2Array = _shape(String(it.get("sprite", "")))
				if poly.size() >= 3:
					var pivot: Vector2 = _pivot(String(it["sprite"]))
					var rot: float = deg_to_rad(float(it.get("rot_deg", 0.0)))
					var out := PackedVector2Array()
					for q in poly:
						out.append(pos + (q - pivot).rotated(rot) * sc)
					ci.draw_colored_polygon(out, col)


static func _family(raw: String) -> String:
	return raw.replace("\"", "").replace("&quot;", "").split(",")[0].strip_edges()


## A filled rect (scale_xy = w, h px about the centre, rot_deg) with its outline.
static func _draw_rect(ci: CanvasItem, it: Dictionary, pos: Vector2, col: Color) -> void:
	var sxy: Array = it.get("scale_xy", [1.0, 1.0])
	var wh := Vector2(float(sxy[0]), float(sxy[1]))
	ci.draw_set_transform(pos, deg_to_rad(float(it.get("rot_deg", 0.0))), Vector2.ONE)
	ci.draw_rect(Rect2(-wh * 0.5, wh), col)
	var ol: Dictionary = it.get("outline", {})
	if float(ol.get("width_px", 0.0)) > 0.0:
		ci.draw_rect(Rect2(-wh * 0.5, wh), Color(Color.from_string(String(ol.get("colour", "#fff")), Color.WHITE), float(ol.get("alpha", 1.0))), false, float(ol["width_px"]))
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)


## A path sprite (atlas shape_NN) drawn through Godot's SVG rasteriser so even-odd fills (the stamp's overlapping circles cut each
## other out), arcs and strokes come out as the kit draws them. Fill-mode sprites get a fill (the placement colour) and, when
## the placement has an outline, a stroke in the outline colour; stroke-mode sprites are stroked at stroke_width_px.
static func _draw_path_sprite(ci: CanvasItem, it: Dictionary, pos: Vector2, sc: float, col: Color) -> void:
	var sprite: String = String(it.get("sprite", ""))
	var spec: Dictionary = _atlas().get(sprite, {})
	if String(spec.get("kind", "")) != "path" or String(spec.get("d", "")) == "":
		return
	var rot: float = deg_to_rad(float(it.get("rot_deg", 0.0)))
	var piv: Vector2 = _pivot(sprite)
	ci.draw_set_transform(pos, rot, Vector2.ONE)
	var ol: Dictionary = it.get("outline", {})
	var fill_mode: bool = String(spec.get("mode", "")) == "fill"
	if sprite == VIRUS_STAMP_SPRITE or sprite == VIRUS_LINE_SPRITE:
		var ow2: float = float(ol.get("width_px", 0.0))
		if sprite == VIRUS_LINE_SPRITE:
			_draw_virus_pass(ci, piv, sc, col, FwBioGlyph.line_polygons())
		elif ow2 > 0.0:
			_draw_virus_pass(ci, piv, sc, Color(Color.from_string(String(ol.get("colour", "#000")), Color.BLACK), float(ol.get("alpha", 1.0))), FwBioGlyph.body_polygons())
		else:
			_draw_virus_pass(ci, piv, sc, col, FwBioGlyph.stamp_polygons())
	elif fill_mode:
		var ow: float = float(ol.get("width_px", 0.0))
		# a stamp is two passes: the inked outline of its circles (outline > 0), then the even-odd body whose overlaps are the
		# glyph's cut-outs (outline 0); filling the first pass too turned the glyph into a solid blob (FW4)
		if String(it.get("class", "")) != "stamp" or ow <= 0.0:
			_blit(ci, sprite, spec, sc, 0.0, piv, col)
		if ow > 0.0:
			_blit(ci, sprite, spec, sc, ow * sc, piv, Color(Color.from_string(String(ol.get("colour", "#fff")), Color.WHITE), float(ol.get("alpha", 1.0))), true)
	else:
		var sw: float = float(it.get("stroke_width_px", 1.0))
		_blit(ci, sprite, spec, sc, sw * sc, piv, col, true)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)


## FW5: the biohazard shapes of a SEND IT glyph (atlas shape_01 filled, shape_03 stroked) with the glyph's notches (FwBioGlyph): the
## ink pass (outline > 0), the colour pass and the line pass, not the atlas' bare circles.
static func _draw_virus_pass(ci: CanvasItem, piv: Vector2, sc: float, col: Color, polys: Array[PackedVector2Array]) -> void:
	for poly: PackedVector2Array in polys:
		var out := PackedVector2Array()
		for q in poly:
			out.append((q - piv) * sc)
		if out.size() >= 3:
			ci.draw_colored_polygon(out, col)


static func _blit(ci: CanvasItem, sprite: String, spec: Dictionary, sc: float, stroke_px: float, piv: Vector2, col: Color, stroke_only: bool = false) -> void:
	var key: String = "t:%s:%.3f:%.2f:%s" % [sprite, sc, stroke_px, stroke_only]
	if not _shape_cache.has(key):
		var bb: Array = spec["bbox_local"]
		var pad: float = stroke_px / sc * 0.5 + 2.0 / sc
		var x0: float = float(bb[0]) - pad
		var y0: float = float(bb[1]) - pad
		var w_u: float = float(bb[2]) - float(bb[0]) + 2.0 * pad
		var h_u: float = float(bb[3]) - float(bb[1]) + 2.0 * pad
		var wpx: int = maxi(int(ceilf(w_u * sc)), 1)
		var hpx: int = maxi(int(ceilf(h_u * sc)), 1)
		var paint: String = "fill=\"none\" stroke=\"#ffffff\" stroke-width=\"%f\" stroke-linejoin=\"round\" stroke-linecap=\"round\"" % (stroke_px / sc) if stroke_only else "fill=\"#ffffff\" fill-rule=\"evenodd\""
		var svg: String = "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"%d\" height=\"%d\" viewBox=\"%f %f %f %f\"><path d=\"%s\" %s/></svg>" % [wpx, hpx, x0, y0, w_u, h_u, String(spec["d"]), paint]
		var img := Image.new()
		var tex: ImageTexture = null
		if img.load_svg_from_string(svg, 1.0) == OK:
			img.convert(Image.FORMAT_RGBA8)
			tex = ImageTexture.create_from_image(img)
		_shape_cache[key] = {"tex": tex, "off": (Vector2(x0, y0) - piv) * sc}
	var e: Dictionary = _shape_cache[key]
	if e["tex"] != null:
		ci.draw_texture(e["tex"] as Texture2D, e["off"] as Vector2, col)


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
