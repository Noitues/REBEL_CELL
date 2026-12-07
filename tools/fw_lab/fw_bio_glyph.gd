class_name FwBioGlyph
extends RefCounted
## FW5 lab: the biohazard (VIRUS) glyph of the wheel kit as plain vector paths. The kit draws it as three groups under luminance masks
## (bio13m16 / bio13m0); Godot's SVG rasteriser does not honour them the way the reference browser does, so the glyph came out with
## fill and ink swapped (white body with black lines, where the reference has a black body with light details). The same shapes are
## rebuilt here with polygon booleans (Geometry2D) and written as mask-free paths in the glyph's own units (what sits inside the kit's
## `translate(0,4) scale(0.56)` group). Numbers are the kit generator's (bio13: lobe circles r54, ring r64, hole sets m16 / m0).
## Layer 1 = black body (lobes grown by 16 + the ring band, which the lobes' growth covers up to r86) minus the m16 holes; layer 2 =
## the colour (lobes + ring r58..70, covered up to r70) minus the m0 holes; layer 3 = the lobe outlines (stroke 6) minus the m0 holes.

const SEGMENTS := 72
const LOBE_R := 54.0
const LOBE_CENTRES: Array[Vector2] = [Vector2(0.0, -38.0), Vector2(32.909, 19.0), Vector2(-32.909, 19.0)]
const GROW := 16.0
const BLACK_OUTER_R := 86.0
const FILL_OUTER_R := 70.0
const LINE_W := 6.0
const ARM_CENTRES: Array[Vector2] = [Vector2(0.0, -62.0), Vector2(53.7, 31.0), Vector2(-53.7, 31.0)]
const ARM_FAR: Array[Vector2] = [Vector2(0.0, -200.0), Vector2(173.2, 100.0), Vector2(-173.2, 100.0)]
const M16_R := 24.0
const M16_LINE_W := 28.0
const M0_R := 40.0
const M0_LINE_W := 60.0
const HUB_R := 12.0
const HUB_LINE_W := 7.0
static var HUB_LINES: Array[PackedVector2Array] = [
	PackedVector2Array([Vector2(0.0, -24.0), Vector2(0.0, -4.0)]),
	PackedVector2Array([Vector2(20.8, 12.0), Vector2(3.5, 2.0)]),
	PackedVector2Array([Vector2(-20.8, 12.0), Vector2(-3.5, 2.0)]),
]

static var _cache: Dictionary = {}
static var _stamp: Array[PackedVector2Array] = []
static var _body: Array[PackedVector2Array] = []
static var _lines: Array[PackedVector2Array] = []


## The glyph body (path elements) for the outline colour, the fill colour and the line colour of one instance.
static func body(outline: String, fill: String, line: String) -> String:
	var key: String = "%s|%s|%s" % [outline, fill, line]
	if _cache.has(key):
		return _cache[key]
	var lobes: Array[PackedVector2Array] = []
	for c in LOBE_CENTRES:
		lobes = _merge_all(lobes, [_circle(c, LOBE_R)] as Array[PackedVector2Array])
	var holes16: Array[PackedVector2Array] = _hole_pieces(M16_R, M16_LINE_W, false)
	var holes0: Array[PackedVector2Array] = _hole_pieces(M0_R, M0_LINE_W, true)
	var grown: Array[PackedVector2Array] = []
	for p in lobes:
		for q in Geometry2D.offset_polygon(p, GROW, Geometry2D.JOIN_ROUND):
			grown.append(q)
	var l1: Array[PackedVector2Array] = _minus(_merge_all(grown, [_circle(Vector2.ZERO, BLACK_OUTER_R)] as Array[PackedVector2Array]), holes16)
	var l2: Array[PackedVector2Array] = _minus(_merge_all(lobes, [_circle(Vector2.ZERO, FILL_OUTER_R)] as Array[PackedVector2Array]), holes0)
	var s: String = "<path d=\"%s\" fill=\"%s\" fill-rule=\"evenodd\"/><path d=\"%s\" fill=\"%s\" fill-rule=\"evenodd\"/>" % [_d(l1), outline, _d(l2), fill]
	for c in LOBE_CENTRES:
		var ring := _circle(c, LOBE_R)
		ring.append(ring[0])
		var pieces: Array[PackedVector2Array] = [ring]
		for h in holes0:
			var next: Array[PackedVector2Array] = []
			for pl in pieces:
				for r in Geometry2D.clip_polyline_with_polygon(pl, h):
					next.append(r)
			pieces = next
		for pl in pieces:
			for q in Geometry2D.offset_polyline(pl, LINE_W * 0.5, Geometry2D.JOIN_ROUND, Geometry2D.END_BUTT):
				s += "<path d=\"%s\" fill=\"%s\"/>" % [_d([q] as Array[PackedVector2Array]), line]
	_cache[key] = s
	return s


## The glyph's colour body alone (the three lobes minus the m0 holes), as polygons in glyph units: what a SEND IT virus stamp
## (atlas shape_01) is filled with. The atlas' own path is the bare lobe union; the reference stamp has the glyph's notches cut out.
static func stamp_polygons() -> Array[PackedVector2Array]:
	if _stamp.is_empty():
		var lobes: Array[PackedVector2Array] = []
		for c in LOBE_CENTRES:
			lobes = _merge_all(lobes, [_circle(c, LOBE_R)] as Array[PackedVector2Array])
		_stamp = _minus(lobes, _hole_pieces(M0_R, M0_LINE_W, true))
	return _stamp


## Layer 1 alone (the ink body: lobes grown by half the 32-unit stroke plus the ring band, minus the m16 holes): the outline pass of a
## SEND IT glyph shape.
static func body_polygons() -> Array[PackedVector2Array]:
	if _body.is_empty():
		var lobes: Array[PackedVector2Array] = []
		for c in LOBE_CENTRES:
			lobes = _merge_all(lobes, [_circle(c, LOBE_R)] as Array[PackedVector2Array])
		var grown: Array[PackedVector2Array] = []
		for p in lobes:
			for q in Geometry2D.offset_polygon(p, GROW, Geometry2D.JOIN_ROUND):
				grown.append(q)
		_body = _minus(_merge_all(grown, [_circle(Vector2.ZERO, BLACK_OUTER_R)] as Array[PackedVector2Array]), _hole_pieces(M16_R, M16_LINE_W, false))
	return _body


## Layer 3 alone: the lobe outlines (stroke 6 units) minus the m0 holes, as strip polygons (the atlas stroke sprite shape_03).
static func line_polygons() -> Array[PackedVector2Array]:
	if _lines.is_empty():
		var holes0: Array[PackedVector2Array] = _hole_pieces(M0_R, M0_LINE_W, true)
		for c in LOBE_CENTRES:
			var ring := _circle(c, LOBE_R)
			ring.append(ring[0])
			var pieces: Array[PackedVector2Array] = [ring]
			for h in holes0:
				var next: Array[PackedVector2Array] = []
				for pl in pieces:
					for r in Geometry2D.clip_polyline_with_polygon(pl, h):
						next.append(r)
				pieces = next
			for pl in pieces:
				for q in Geometry2D.offset_polyline(pl, LINE_W * 0.5, Geometry2D.JOIN_ROUND, Geometry2D.END_BUTT):
					_lines.append(q)
	return _lines


static func _circle(c: Vector2, r: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in SEGMENTS:
		var a: float = TAU * float(i) / float(SEGMENTS)
		p.append(c + Vector2(cos(a), sin(a)) * r)
	return p


## The hole shapes of one mask, merged so overlapping pieces are one simple polygon (a mask hole set is: a circle and a thick line
## per arm, plus - m0 only - a hub circle and three hub lines).
static func _hole_pieces(arm_r: float, line_w: float, hub: bool) -> Array[PackedVector2Array]:
	var pieces: Array[PackedVector2Array] = []
	for i in ARM_CENTRES.size():
		pieces.append(_circle(ARM_CENTRES[i], arm_r))
		for q in Geometry2D.offset_polyline(PackedVector2Array([ARM_CENTRES[i], ARM_FAR[i]]), line_w * 0.5, Geometry2D.JOIN_SQUARE, Geometry2D.END_BUTT):
			pieces.append(q)
	if hub:
		pieces.append(_circle(Vector2.ZERO, HUB_R))
		for l in HUB_LINES:
			for q in Geometry2D.offset_polyline(l, HUB_LINE_W * 0.5, Geometry2D.JOIN_SQUARE, Geometry2D.END_BUTT):
				pieces.append(q)
	var out: Array[PackedVector2Array] = []
	return _merge_all(out, pieces)


## Folds simple polygons into a set of disjoint simple polygons: two that overlap merge into one outer polygon.
static func _merge_all(into: Array[PackedVector2Array], more: Array[PackedVector2Array]) -> Array[PackedVector2Array]:
	var set_: Array[PackedVector2Array] = into.duplicate()
	var queue: Array[PackedVector2Array] = more.duplicate()
	var guard: int = 0
	while not queue.is_empty() and guard < 400:
		guard += 1
		var p: PackedVector2Array = queue.pop_front()
		var merged: bool = false
		for i in set_.size():
			var m: Array[PackedVector2Array] = Geometry2D.merge_polygons(p, set_[i])
			if m.size() == 1:
				set_.remove_at(i)
				queue.append(m[0])
				merged = true
				break
		if not merged:
			set_.append(p)
	return set_


static func _minus(a: Array[PackedVector2Array], holes: Array[PackedVector2Array]) -> Array[PackedVector2Array]:
	var cur: Array[PackedVector2Array] = a.duplicate()
	for h in holes:
		var next: Array[PackedVector2Array] = []
		for p in cur:
			for r in Geometry2D.clip_polygons(p, h):
				next.append(r)
		cur = next
	return cur


static func _d(polys: Array[PackedVector2Array]) -> String:
	var s: String = ""
	for p in polys:
		for i in p.size():
			s += "%s%.2f,%.2f" % ["M" if i == 0 else "L", p[i].x, p[i].y]
		s += "Z"
	return s
