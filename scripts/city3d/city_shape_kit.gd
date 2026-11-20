class_name CityShapeKit
extends RefCounted
## G1 round 10: building shape variety. The layout gives every building a square footprint; this picks, per building, a seeded shape (a hash of the building's own layout key, weighted by its corporation / district and
## its height) and draws it as another unit-prism family (same vertex layout as CityMeshKit.unit_prism, so the building shader, window lattice and ink work unchanged): setback and stepped towers, L and T footprints,
## chamfered and rounded corners, cylinders, a slender tower on a podium, slanted tops, and roof features (spire, bare antenna mast, rooftop units). All shapes stay inside the lot's unit square, so the lot footprints,
## the streets and the roads are unchanged. Pure: hashes only (no RNG, no global randoms). A shape is a family key BASE + (kind * 4 + roof) * 16 + height class; the rotation (0..3 quarter turns) is carried by the instance transform.

const BASE := 4096
const KEY_SPAN := 44 * 16
const SALT := 8800
enum Kind { PLAIN, SETBACK, L, T, CHAMFER, ROUND, CYL, PODIUM, SLANT, HEX, OCT }
const KINDS := 11
## Roof feature: 0 none, 1 spire, 2 antenna mast, 3 rooftop units.
const ROOFS := 4
## The share of the full height a building of this kind counts for in the roof height field (the sky visibility reads it): the slender tower on its podium and the stepped / slanted tops are lower over most of the lot.
const FIELD_SCALE: Array[float] = [1.0, 0.93, 1.0, 1.0, 1.0, 1.0, 1.0, 0.62, 0.93, 1.0, 1.0]
## The least height (BU) a kind is chosen at.
const MIN_H: Array[float] = [0.0, 12.0, 3.0, 3.0, 3.0, 3.0, 18.0, 36.0, 5.0, 3.0, 3.0]  # round 41: low-rise variants from 3 BU
const SPIRE_H := 0.2
const MAST_H := 0.10
static var _cache: Dictionary = {}


static func is_shape_key(key: int) -> bool:
	return key >= BASE and key < BASE + KEY_SPAN


static func key_of(kind: int, roof: int, hc: int) -> int:
	return BASE + (kind * ROOFS + roof) * 16 + hc


## The shape of prism `pr` ({"kind", "roof", "rot"}), or {} when it keeps the plain square family (not a four-corner footprint, a layout HQ tier, or the plain square with no roof feature).
static func pick(cfg: CityConfig, pr: Dictionary) -> Dictionary:
	if cfg.shape_weights.is_empty() or (pr["poly"] as PackedVector2Array).size() != 4:
		return {}
	var key := int(pr["key"])
	if key >= 7919 and key < 7919 + 64:
		return {}
	var h := float(pr["h"])
	var terr := String(pr["terr"])
	var w: Array = cfg.shape_weights.get(terr, cfg.shape_weights.get("", []))
	if w.size() < KINDS:
		return {}
	var total := 0.0
	var ws: Array[float] = []
	for k in KINDS:
		var v := float(w[k]) if h >= MIN_H[k] else 0.0
		ws.append(v)
		total += v
	var kind := 0
	if total > 0.0:
		var u := CityMeshKit.hash01(key, SALT, 1) * total
		for k in KINDS:
			if u < ws[k]:
				kind = k
				break
			u -= ws[k]
	var ur := CityMeshKit.hash01(key, SALT, 2)
	var roof := 0
	var rs: Vector3 = cfg.shape_roof_share_tall if h >= cfg.shape_roof_tall_from else cfg.shape_roof_share_low
	if ur < rs.x:
		roof = 1 if h >= cfg.shape_roof_tall_from else 3
	elif ur < rs.x + rs.y:
		roof = 2 if h >= cfg.shape_roof_tall_from * 0.6 else 3
	elif ur < rs.x + rs.y + rs.z:
		roof = 3
	if kind == 0 and roof == 0:
		return {}
	return {"kind": kind, "roof": roof, "rot": int(CityMeshKit.hash01(key, SALT, 3) * 4.0) % 4}


## The prism's roof height (BU) the sky-visibility height field uses.
static func field_height(cfg: CityConfig, pr: Dictionary) -> float:
	var sh := pick(cfg, pr)
	var f := 1.0 if sh.is_empty() else FIELD_SCALE[int(sh["kind"])]
	return float(pr["y0"]) + float(pr["h"]) * f


## The unit mesh of shape family `key` at building LOD `lod` (cached).
static func mesh(cfg: CityConfig, key: int, lod: int) -> ArrayMesh:
	var kr := (key - BASE) / 16
	var hc := (key - BASE) % 16
	var rows := CityMeshKit.lod_rows(cfg, hc, lod)
	var cols: int = cfg.lod_cols[clampi(lod, 0, cfg.lod_cols.size() - 1)]
	var ck := "%d|%d|%d|%d|%s" % [key, lod, rows, cols, cfg.resource_path]
	if _cache.has(ck):
		return _cache[ck]
	var b := _Builder.new()
	b.rows = rows
	b.cols = cols
	b.jitter = cfg.facet_jitter if rows > 1 else 0.0
	b.njitter = cfg.facet_normal_jitter * CityMeshKit.NORMAL_JITTER_SCALE if rows > 1 else 0.0
	b.salt = key
	var kind := kr / ROOFS
	var roof := kr % ROOFS
	var steps := _steps(kind)
	for st: Dictionary in steps:
		b.step(st)
	var top: Dictionary = steps[steps.size() - 1]
	if roof > 0:
		b.roof_feature(roof, top)
	var m := b.commit()
	_cache[ck] = m
	return m


static func _scaled(poly: PackedVector2Array, s: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in poly:
		out.append(p * s)
	return out


static func _square() -> PackedVector2Array:
	return PackedVector2Array([Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)])


static func _chamfer(c: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(-0.5 + c, -0.5), Vector2(0.5 - c, -0.5), Vector2(0.5, -0.5 + c), Vector2(0.5, 0.5 - c),
		Vector2(0.5 - c, 0.5), Vector2(-0.5 + c, 0.5), Vector2(-0.5, 0.5 - c), Vector2(-0.5, -0.5 + c)])


static func _rounded(r: float, n: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	var corners: Array[Vector2] = [Vector2(0.5 - r, 0.5 - r), Vector2(-0.5 + r, 0.5 - r), Vector2(-0.5 + r, -0.5 + r), Vector2(0.5 - r, -0.5 + r)]
	for ci in 4:
		for k in n + 1:
			var a := (float(ci) + float(k) / float(n)) * PI * 0.5
			out.append(corners[ci] + Vector2(cos(a), sin(a)) * r)
	return out


## The footprint steps of a kind, bottom to top: {"poly", "y0", "y1", "centre", "slope" (top height of the low side, 0 = flat)}.
static func _steps(kind: int) -> Array[Dictionary]:
	var sq := _square()
	var out: Array[Dictionary] = []
	match kind:
		Kind.SETBACK:
			out.append({"poly": sq, "y0": 0.0, "y1": 0.55, "centre": Vector2.ZERO, "slope": 0.0})
			out.append({"poly": _scaled(sq, 0.74), "y0": 0.55, "y1": 0.82, "centre": Vector2.ZERO, "slope": 0.0})
			out.append({"poly": _scaled(sq, 0.50), "y0": 0.82, "y1": 1.0, "centre": Vector2.ZERO, "slope": 0.0})
		Kind.L:
			out.append({"poly": PackedVector2Array([Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, -0.12), Vector2(-0.12, -0.12), Vector2(-0.12, 0.5), Vector2(-0.5, 0.5)]),
				"y0": 0.0, "y1": 1.0, "centre": Vector2(-0.3, -0.3), "slope": 0.0})
		Kind.T:
			out.append({"poly": PackedVector2Array([Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, -0.1), Vector2(0.18, -0.1), Vector2(0.18, 0.5), Vector2(-0.18, 0.5),
				Vector2(-0.18, -0.1), Vector2(-0.5, -0.1)]), "y0": 0.0, "y1": 1.0, "centre": Vector2(0.0, -0.2), "slope": 0.0})
		Kind.CHAMFER:
			out.append({"poly": _chamfer(0.17), "y0": 0.0, "y1": 1.0, "centre": Vector2.ZERO, "slope": 0.0})
		Kind.ROUND:
			out.append({"poly": _rounded(0.2, 3), "y0": 0.0, "y1": 1.0, "centre": Vector2.ZERO, "slope": 0.0})
		Kind.CYL:
			var c := PackedVector2Array()
			for k in 20:
				c.append(Vector2(cos(TAU * float(k) / 20.0), sin(TAU * float(k) / 20.0)) * 0.5)
			out.append({"poly": c, "y0": 0.0, "y1": 1.0, "centre": Vector2.ZERO, "slope": 0.0})
		Kind.HEX, Kind.OCT:
			# Round 28 / 29 (round-6 look): hexagon and octagon towers inside the lot's unit square.
			var ns := 6 if kind == Kind.HEX else 8
			var hp := PackedVector2Array()
			for k in ns:
				hp.append(Vector2(cos(TAU * (float(k) + 0.5) / float(ns)), sin(TAU * (float(k) + 0.5) / float(ns))) * 0.5)
			out.append({"poly": hp, "y0": 0.0, "y1": 1.0, "centre": Vector2.ZERO, "slope": 0.0})
		Kind.PODIUM:
			out.append({"poly": sq, "y0": 0.0, "y1": 0.16, "centre": Vector2.ZERO, "slope": 0.0})
			out.append({"poly": _scaled(sq, 0.50), "y0": 0.16, "y1": 1.0, "centre": Vector2.ZERO, "slope": 0.0})
		Kind.SLANT:
			out.append({"poly": sq, "y0": 0.0, "y1": 1.0, "centre": Vector2.ZERO, "slope": 0.84})
		_:
			out.append({"poly": sq, "y0": 0.0, "y1": 1.0, "centre": Vector2.ZERO, "slope": 0.0})
	return out


class _Builder:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var cust := PackedFloat32Array()
	var rows: int = 1
	var cols: int = 1
	var jitter: float = 0.0
	var njitter: float = 0.0
	var salt: int = 0
	var tri: int = 0

	func _top(st: Dictionary, p: Vector2) -> float:
		var s: float = st["slope"]
		if s <= 0.0:
			return st["y1"]
		return lerpf(s, 1.0, p.y + 0.5)

	func _push(p: Vector3, a: Vector2, e: Vector2, tone: float, roof: float, rim: float) -> void:
		verts.append(p)
		uvs.append(a)
		uv2s.append(e)
		cust.append_array([tone, roof, rim, 0.0])

	func step(st: Dictionary) -> void:
		var poly: PackedVector2Array = st["poly"]
		var n := poly.size()
		var y0: float = st["y0"]
		var y1: float = st["y1"]
		var nrows := maxi(1, roundi(float(rows) * (y1 - y0))) if st["slope"] <= 0.0 else rows
		for k in n:
			var a := poly[k]
			var b := poly[(k + 1) % n]
			var e := b - a
			var ncols := cols if e.length() > 0.3 else 1
			var grid: Array[PackedVector3Array] = []
			for j in nrows + 1:
				var row := PackedVector3Array()
				for i in ncols + 1:
					var u := float(i) / float(ncols)
					var v := float(j) / float(nrows)
					var p := a.lerp(b, u)
					var top := _top(st, p)
					var y := lerpf(y0, top, v)
					if i > 0 and i < ncols and j > 0 and j < nrows:
						var ju := (CityMeshKit.hash01(k * 131 + i, j, salt) - 0.5) * 2.0 * jitter / float(ncols)
						var jv := (CityMeshKit.hash01(k * 131 + i, j, salt + 1) - 0.5) * 2.0 * jitter / float(nrows) * (top - y0)
						p += e * ju
						y += jv
					row.append(Vector3(p.x, y, p.y))
				grid.append(row)
			for j in nrows:
				for i in ncols:
					var p00 := grid[j][i]
					var p10 := grid[j][i + 1]
					var p11 := grid[j + 1][i + 1]
					var p01 := grid[j + 1][i]
					var quads: Array = [[p00, p11, p10], [p00, p01, p11]] if (i + j) % 2 == 0 else [[p00, p01, p10], [p10, p01, p11]]
					for t3: Array in quads:
						var tone := CityMeshKit.hash01(tri, salt, 7)
						tri += 1
						for q: Vector3 in t3:
							_push(q, a, e, tone, 0.0, 0.0)
		# The roof: a fan from the step's centre to its boundary (rim 0 at the centre, 1 on the edge).
		var c: Vector2 = st["centre"]
		var cy := _top(st, c)
		for k in n:
			var a := poly[k]
			var b := poly[(k + 1) % n]
			var tone := CityMeshKit.hash01(tri, salt, 9)
			tri += 1
			_push(Vector3(c.x, cy, c.y), Vector2.ZERO, Vector2.ZERO, tone, 1.0, 0.0)
			_push(Vector3(b.x, _top(st, b), b.y), Vector2.ZERO, Vector2.ZERO, tone, 1.0, 1.0)
			_push(Vector3(a.x, _top(st, a), a.y), Vector2.ZERO, Vector2.ZERO, tone, 1.0, 1.0)

	## A roof feature on the top step: 1 spire (a thin four-sided pyramid), 2 mast (a bare thin box: art city kit 1, A-213, dropped its
	## cross arm, which read at the street pose as a figure with its arms out), 3 rooftop units (two low boxes). All faces carry the roof flag.
	func roof_feature(kind: int, st: Dictionary) -> void:
		var top: float = st["y1"]
		var sc := 1.0
		var poly: PackedVector2Array = st["poly"]
		var r := 0.0
		for p in poly:
			r = maxf(r, p.length())
		sc = clampf(r * 1.4, 0.4, 1.0)
		var base_y := top if st["slope"] <= 0.0 else lerpf(st["slope"], 1.0, 0.5)
		var c: Vector2 = st["centre"] if st["centre"] != Vector2.ZERO else Vector2.ZERO
		match kind:
			1:
				var w := 0.07 * sc
				_pyramid(c, w, base_y, base_y + SPIRE_H)
			2:
				_box(c, 0.012, 0.012, base_y, base_y + MAST_H)
			3:
				_box(c + Vector2(-0.16, -0.1) * sc, 0.1 * sc, 0.08 * sc, base_y, base_y + 0.025)
				_box(c + Vector2(0.14, 0.12) * sc, 0.07 * sc, 0.07 * sc, base_y, base_y + 0.04)

	func _tri_roof(a: Vector3, b: Vector3, c: Vector3) -> void:
		var tone := CityMeshKit.hash01(tri, salt, 11)
		tri += 1
		for q: Vector3 in [a, b, c]:
			_push(q, Vector2.ZERO, Vector2.ZERO, tone, 1.0, 0.0)

	func _pyramid(c: Vector2, w: float, y0: float, y1: float) -> void:
		var corners: Array[Vector3] = [Vector3(c.x - w, y0, c.y - w), Vector3(c.x + w, y0, c.y - w), Vector3(c.x + w, y0, c.y + w), Vector3(c.x - w, y0, c.y + w)]
		var apex := Vector3(c.x, y1, c.y)
		for k in 4:
			_tri_roof(corners[k], corners[(k + 1) % 4], apex)

	func _box(c0: Vector2, hx: float, hz: float, y0: float, y1: float) -> void:
		var c := Vector2(clampf(c0.x, -0.49 + hx, 0.49 - hx), clampf(c0.y, -0.49 + hz, 0.49 - hz))
		var lo := Vector3(c.x - hx, y0, c.y - hz)
		var hi := Vector3(c.x + hx, y1, c.y + hz)
		var p: Array[Vector3] = [Vector3(lo.x, y0, lo.z), Vector3(hi.x, y0, lo.z), Vector3(hi.x, y0, hi.z), Vector3(lo.x, y0, hi.z),
			Vector3(lo.x, y1, lo.z), Vector3(hi.x, y1, lo.z), Vector3(hi.x, y1, hi.z), Vector3(lo.x, y1, hi.z)]
		var faces: Array = [[4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]]
		for f: Array in faces:
			_tri_roof(p[f[0]], p[f[1]], p[f[2]])
			_tri_roof(p[f[0]], p[f[2]], p[f[3]])

	func commit() -> ArrayMesh:
		return CityMeshKit._mesh(verts, uvs, uv2s, cust)
