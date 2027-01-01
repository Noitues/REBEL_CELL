class_name TalentWheelHighlight
extends RefCounted
## FWB44 (art NF32, designer 6B "a quick, bit outside the lines scribble"): the highlighter strokes on a valid slot, from ui.json
## `highlight`. Everything is a hash of the slot id (`u(slot, k) = crc32(utf8(slot + ':' + k)) % 10007 / 10007`): the same slot always gets
## the same strokes, no RNG state (a hash, not randomness). `strokes()` is the recipe (angle, width, pitch, the polygon's extent along each
## line, the short stop, the overshoot, the zigzag, the 14-point wobble); `mesh()` the ribbon the highlight shader draws (multiply, #D4FF00).
## Units: png px, origin the slot polygon's area centroid (the reference polygon x 2.24).

const PNG_PER_REF := 2.24
const SAMPLES := 700
const SPAN := 700.0
const MIN_INSIDE := 6
const SHORT_EVERY := 5
const SHORT_PHASE := 3
const WOBBLE_POINTS := 14
const CAP_SEGS := 8
## ui.json `highlight.stroke` is not in the kit: the half width the shader reads is stored in the vertex colour in 1/HW_SCALE units.
const HW_SCALE := 64.0

static var _crc_table: PackedInt64Array = PackedInt64Array()
static var _strokes: Dictionary = {}
static var _meshes: Dictionary = {}


static func _table() -> PackedInt64Array:
	if _crc_table.is_empty():
		_crc_table.resize(256)
		for n in 256:
			var c: int = n
			for _k in 8:
				c = (0xEDB88320 ^ (c >> 1)) if (c & 1) != 0 else (c >> 1)
			_crc_table[n] = c
	return _crc_table


## CRC-32 (zlib) of the UTF-8 bytes of `s`.
static func crc32(s: String) -> int:
	var tb: PackedInt64Array = _table()
	var c: int = 0xFFFFFFFF
	for b in s.to_utf8_buffer():
		c = tb[(c ^ b) & 0xFF] ^ (c >> 8)
	return (c ^ 0xFFFFFFFF) & 0xFFFFFFFF


## The recipe's hash: u(slot, k) in [0, 1).
static func u(slot_id: String, k: int) -> float:
	return float(crc32("%s:%d" % [slot_id, k]) % 10007) / 10007.0


static func recipe() -> Dictionary:
	return TalentWheelUi.data().get("highlight", {})


## The slot polygon in png px (centroid not removed).
static func slot_poly(slot_id: String) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in TalentWheelLook.poly_ref(slot_id):
		out.append(p * PNG_PER_REF)
	return out


## The polygon's area centroid (png px).
static func centroid(poly: PackedVector2Array) -> Vector2:
	var a: float = 0.0
	var c := Vector2.ZERO
	for i in poly.size():
		var p: Vector2 = poly[i]
		var q: Vector2 = poly[(i + 1) % poly.size()]
		var cr: float = p.x * q.y - q.x * p.y
		a += cr
		c += (p + q) * cr
	return c / (3.0 * a) if absf(a) > 0.000001 else Vector2.ZERO


## The slot's centroid in reference units (the wheel's own geometry); the view places the strokes there.
static func centroid_ref(slot_id: String) -> Vector2:
	return centroid(slot_poly(slot_id)) / PNG_PER_REF


## The strokes of one slot, in draw order: [{pts: PackedVector2Array (14, png px from the centroid), width, alpha, off_a, off_b, index,
## short, angle, dir}]. Empty for a slot the kit does not have.
static func strokes(slot_id: String) -> Array[Dictionary]:
	if _strokes.has(slot_id):
		return _strokes[slot_id]
	var out: Array[Dictionary] = []
	var poly: PackedVector2Array = slot_poly(slot_id)
	if poly.size() >= 3 and not recipe().is_empty():
		var ctr: Vector2 = centroid(poly)
		var local := PackedVector2Array()
		for p in poly:
			local.append(p - ctr)
		out = _build(slot_id, local)
	_strokes[slot_id] = out
	return out


static func _build(slot_id: String, poly: PackedVector2Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var ang_r: Array = recipe()["angle_deg"]["range"]
	var wid_r: Array = recipe()["width"]["range"]
	var ang: float = deg_to_rad((float(ang_r[0]) + (float(ang_r[1]) - float(ang_r[0])) * u(slot_id, 0)) * (-1.0 if u(slot_id, 1) < 0.5 else 1.0))
	var d := Vector2(cos(ang), sin(ang))
	var n := Vector2(-d.y, d.x)
	var lo: float = INF
	var hi: float = -INF
	for p in poly:
		var pe: float = p.dot(n)
		lo = minf(lo, pe)
		hi = maxf(hi, pe)
	lo -= 10.0
	hi += 10.0
	var wd: float = float(wid_r[0]) + (float(wid_r[1]) - float(wid_r[0])) * u(slot_id, 2)
	var pitch: float = wd * 0.88
	var o: float = lo + u(slot_id, 3) * pitch
	var over: float = 24.0
	var i: int = 0
	while o < hi:
		var b: int = 20 + 10 * i
		var t0: float = 0.0
		var t1: float = 0.0
		var inside: int = 0
		var seen: bool = false
		for s in SAMPLES:
			var t: float = -SPAN + 2.0 * SPAN * float(s) / float(SAMPLES - 1)
			if Geometry2D.is_point_in_polygon(n * o + d * t, poly):
				inside += 1
				if not seen:
					t0 = t
					seen = true
				t1 = t
		if inside >= MIN_INSIDE:
			var short: bool = i % SHORT_EVERY == SHORT_PHASE
			if short:
				t1 = t0 + (t1 - t0) * (0.35 + 0.20 * u(slot_id, b + 1))
			t0 -= over * u(slot_id, b + 2)
			t1 += over * u(slot_id, b + 3)
			if i % 2 == 1:
				var sw: float = t0
				t0 = t1
				t1 = sw
			var amp: float = 3.0 + 3.0 * u(slot_id, b + 4)
			var f: float = 0.7 + 0.8 * u(slot_id, b + 5)
			var ph: float = u(slot_id, b + 6)
			var pts := PackedVector2Array()
			for j in WOBBLE_POINTS:
				var tt: float = lerpf(t0, t1, float(j) / float(WOBBLE_POINTS - 1))
				var wob: float = amp * sin(TAU * (f * float(j) / 13.0 + ph))
				pts.append(n * (o + wob) + d * tt)
			out.append({
				"pts": pts, "width": wd * (0.85 + 0.30 * u(slot_id, b)), "alpha": 0.62 + 0.16 * u(slot_id, b + 8),
				"off_a": u(slot_id, b + 7), "off_b": u(slot_id, b + 9), "index": i, "short": short, "angle": rad_to_deg(ang), "dir": d,
				"overshoot": [maxf(0.0, over * u(slot_id, b + 2)), over * u(slot_id, b + 3)],
			})
		o += pitch
		i += 1
	return out


## The strokes of `slot_id` as one triangle mesh in png px from the slot centroid. Vertex: position, UV = the streak tile lookup
## ((across + 128 off) / 256, (along + 256 off) / 256), colour = (signed edge distance, stroke alpha, half width / HW_SCALE,
## second streak offset delta). Null for a slot with no strokes.
static func mesh(slot_id: String) -> ArrayMesh:
	if _meshes.has(slot_id):
		return _meshes[slot_id]
	var sk: Array[Dictionary] = strokes(slot_id)
	var m: ArrayMesh = null
	if not sk.is_empty():
		var pos := PackedVector2Array()
		var uvs := PackedVector2Array()
		var cols := PackedColorArray()
		for s in sk:
			_add_stroke(s, pos, uvs, cols)
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = pos
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		arrays[Mesh.ARRAY_COLOR] = cols
		m = ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_meshes[slot_id] = m
	return m


static func _vert(p: Vector2, e: float, s: Dictionary, pos: PackedVector2Array, uvs: PackedVector2Array, cols: PackedColorArray) -> void:
	var d: Vector2 = s["dir"]
	var n := Vector2(-d.y, d.x)
	var oa: float = float(s["off_a"])
	pos.append(p)
	uvs.append(Vector2((p.dot(n) + 128.0 * oa) / 256.0, (p.dot(d) + 256.0 * oa) / 256.0))
	cols.append(Color((e + 1.0) * 0.5, float(s["alpha"]), float(s["width"]) * 0.5 / HW_SCALE, (float(s["off_b"]) - oa + 1.0) * 0.5))


static func _add_stroke(s: Dictionary, pos: PackedVector2Array, uvs: PackedVector2Array, cols: PackedColorArray) -> void:
	var pts: PackedVector2Array = s["pts"]
	var hw: float = float(s["width"]) * 0.5
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for j in pts.size():
		var tg: Vector2 = (pts[mini(j + 1, pts.size() - 1)] - pts[maxi(j - 1, 0)]).normalized()
		var nn := Vector2(-tg.y, tg.x)
		left.append(pts[j] + nn * hw)
		right.append(pts[j] - nn * hw)
	for j in pts.size() - 1:
		for v in [[left[j], 1.0], [right[j], -1.0], [left[j + 1], 1.0], [right[j], -1.0], [right[j + 1], -1.0], [left[j + 1], 1.0]]:
			_vert(v[0], float(v[1]), s, pos, uvs, cols)
	for end in 2:  # round caps: a half disc beyond each end
		var p0: Vector2 = pts[0] if end == 0 else pts[pts.size() - 1]
		var tg2: Vector2 = (pts[0] - pts[1]).normalized() if end == 0 else (pts[pts.size() - 1] - pts[pts.size() - 2]).normalized()
		var base: float = tg2.angle() - PI * 0.5
		for q in CAP_SEGS:
			var a0: float = base + PI * float(q) / float(CAP_SEGS)
			var a1: float = base + PI * float(q + 1) / float(CAP_SEGS)
			_vert(p0, 0.0, s, pos, uvs, cols)
			_vert(p0 + Vector2(cos(a0), sin(a0)) * hw, 1.0, s, pos, uvs, cols)
			_vert(p0 + Vector2(cos(a1), sin(a1)) * hw, 1.0, s, pos, uvs, cols)


## Clears the caches (tests).
static func reset() -> void:
	_strokes = {}
	_meshes = {}
