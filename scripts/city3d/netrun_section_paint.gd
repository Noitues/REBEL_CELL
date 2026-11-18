class_name NetrunSectionPaint
extends RefCounted
## Art lane A (netrun E12, the section stage): the section face under grade painted as alt_E5-E7 paint it
## (D:/rc_tmp/critic/alts/netrun_E/src/e5_scene.py section_ground / infrastructure, e6_scene.py infrastructure6, e7_scene.py
## infrastructure7), as one vertex-coloured mesh on the stage's section face (NetrunSectionStage; stage metres, x along,
## y up from grade, the face at z `face_z`). Banded poster strata (paving, fill, clay, rock, deep) with pebbles, cracks
## and strata lines; under every grid column a cell per band row, dressed by the PG8a stratum found there (a basement in
## brick / concrete / steel with its vignette, a pipe gallery, a service gallery stack, a cable vault, a sewer main or
## METRO LINE 1 as a ribbed bored ring, an undercity tunnel as a ribbed bore along the street) or, with none, a seeded
## filler (plant, sumps, a pump room, a valve chamber, a cable vault): no bare ground between the voids. A cut-off room
## is a plain built wall; an open room is a void in its cell's wall with a bright poché edge. Piles, the raft, a
## conduit run, the shallow services scatter, the stair shafts of the open links, and METRO LINE 2 along the bottom (the
## train at half light, figures). Layers stand LAYER_Z apart toward the camera, each drawn in order. Seeded only by the
## `seed` handed in (hash arithmetic, no global RNG). View only.

## The distance between two paint layers toward the camera (m).
const LAYER_Z := 0.012
enum L { GROUND, STREAK, WALL, WALL_D, CAV, BODY, DETAIL, TOP, EDGE }
## Ground strips' width (m) and the wave of each band's top (m; paving, fill, clay, rock, deep).
const STRIP := 0.4
const WAVE: Array[float] = [0.0, 0.08, 0.28, 0.4, 0.32]
## A cavity's wall and slab (m) and the share of its edge line.
const WALL_T := 0.32
const EDGE_W := 0.035
const EDGE_MIX := 0.35
const CIRCLE_N := 24
## The share of stratum-less cells split into two fillers of different widths.
const SPLIT_SHARE := 0.6
## The share of cut-off rooms beside the route drawn as built walls (the rest ordinary cells: no repeated doors).
const BUILT_SHARE := 0.45
## A room owns a cell it covers this share of (across, and up of the smaller height).
const OWN_K := 0.4
## E12 round 7, a stair core in its building: the core's width (share of the shaft gap), the slot onto the flights, the
## core's reach past the flights (m), its landing slabs (m thick, their tone).
const CORE_K := 1.35
const CORE_SLOT_K := 0.62
const CORE_PAD_M := 0.25
const CORE_SLAB_M := 0.18
const CORE_SLAB_K := 1.4
## The share of cavities with ceiling clutter (pipes, a tray, a duct).
const CLUTTER_SHARE := 0.5
## E12 round 6 composition: a pocket's width (m; min, max), its least width and the least gap of ground round it (m), the
## share of stretches left plain ground, the least height share of its band, the share of basements on piles; the sewer
## main's least length and its length (columns).
const POCKET_W_M := Vector2(2.6, 8.0)
const POCKET_MIN_M := 1.8
const POCKET_GAP_M := 0.5
const GROUND_SHARE := 0.22
const POCKET_H_K := 0.6
const PILE_SHARE := 0.5
const SEWER_MIN_COLS := 1.6
const SEWER_COLS := Vector2(2.4, 4.0)
## The rib joints on each of the sewer main's end caps.
const PORTAL_RIBS := 7
## The seeded fillers of a cell no stratum dresses: band -1 (shallow), band -2 (deep).
const POOL_UP: Array[String] = ["basement", "plant", "basement", "pump_room"]
const POOL_DEEP: Array[String] = ["sump", "mains", "valves", "pump_room", "mains", "sump"]

var cfg: CityConfig = null
var face_z: float = 0.0
var seed: int = 0
var _v := PackedVector3Array()
var _c := PackedColorArray()
var _voids: Array[Rect2] = []
var _edge: Color = Color.WHITE


## Paints the section on the face at `p_face_z` (E12 round 6: composed by `_compose`, seeded by `p_seed`; the layout, the
## PG8a plan and its mapping are kept in the signature for the stage, unused): the open rooms under grade
## `voids` (their face rects) cut through, the cut-off rooms under grade `closed` (face rects) as built walls, `plan`
## (PG8a to_dict shape) mapped by `kx` / `kz` from its metres onto the grid (x = gx0 + x_m kx; y = -z_m kz), the stairs of
## `stairs` ([{x, y0, y1}]: a shaft at x between two levels). The mesh (null when empty).
static func paint(p_cfg: CityConfig, _lay: Dictionary, p_face_z: float, voids: Array[Rect2], closed: Array[Rect2], _plan: Dictionary,
		_gx0: float, _kx: float, _kz: float, stairs: Array, p_seed: int, x_lo: float, x_hi: float) -> ArrayMesh:
	var p := NetrunSectionPaint.new()
	p.cfg = p_cfg
	p.face_z = p_face_z
	p.seed = p_seed
	p._voids = voids
	var e: Color = Palette.TEXT_MID * p_cfg.zr_e_cut_edge_gain
	e.a = 1.0
	p._edge = e
	p._ground(x_lo, x_hi)
	p._services(x_lo, x_hi)
	p._compose(closed, x_lo, x_hi)
	p._conduit(x_lo, x_hi)
	p._metro2(x_lo, x_hi)
	for st: Dictionary in stairs:
		p._stair(float(st["x"]), float(st["y0"]), float(st["y1"]), p.col("conc"))
	p._void_edges()
	p._grade_line(x_lo, x_hi)
	return p.mesh()


## The stair shafts `stairs` ([{x, y0, y1}]) alone on a face at `p_face_z` (the frontage's); null with none.
static func paint_stairs(p_cfg: CityConfig, p_face_z: float, stairs: Array, wall: Color = Color(0, 0, 0, 0)) -> ArrayMesh:
	var p := NetrunSectionPaint.new()
	p.cfg = p_cfg
	p.face_z = p_face_z
	var e: Color = Palette.TEXT_MID * p_cfg.zr_e_cut_edge_gain
	e.a = 1.0
	p._edge = e
	for st: Dictionary in stairs:
		p._stair(float(st["x"]), float(st["y0"]), float(st["y1"]), wall)
	return p.mesh()


# ---------------------------------------------------------------- primitives

func col(nm: String) -> Color:
	# E12 value: graded darker and deeper (zr_e_stage_sec_grade: brightness, saturation)
	var c: Color = cfg.zr_e_stage_sec_cols.get(nm, Palette.NIGHT_BLOCK)
	var k: Vector2 = cfg.zr_e_stage_sec_grade
	var g: float = (c.r + c.g + c.b) / 3.0
	return Color(clampf((g + (c.r - g) * k.y) * k.x, 0.0, 1.0), clampf((g + (c.g - g) * k.y) * k.x, 0.0, 1.0),
		clampf((g + (c.b - g) * k.y) * k.x, 0.0, 1.0))


func _z(layer: int) -> float:
	return face_z + float(layer) * LAYER_Z


func _tri(a: Vector2, b: Vector2, c: Vector2, ca: Color, cb: Color, cc: Color, layer: int) -> void:
	var z: float = _z(layer)
	_v.append(Vector3(a.x, a.y, z))
	_v.append(Vector3(b.x, b.y, z))
	_v.append(Vector3(c.x, c.y, z))
	_c.append(ca.srgb_to_linear())
	_c.append(cb.srgb_to_linear())
	_c.append(cc.srgb_to_linear())


## An axis rect x0..x1, y0..y1 (y0 the bottom) in `c` (top colour `ct` when given).
func rect(x0: float, x1: float, y0: float, y1: float, c: Color, layer: int, ct: Color = Color(0, 0, 0, 0)) -> void:
	if x1 - x0 <= 0.0001 or y1 - y0 <= 0.0001:
		return
	var top: Color = ct if ct.a > 0.0 else c
	_tri(Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), c, c, top, layer)
	_tri(Vector2(x0, y0), Vector2(x1, y1), Vector2(x0, y1), c, top, top, layer)


## A rect less the voids (big fills: the voids stay open).
func rect_cut(x0: float, x1: float, y0: float, y1: float, c: Color, layer: int) -> void:
	for r: Rect2 in CityStreetRooms.sub_rects(Rect2(x0, y0, x1 - x0, y1 - y0), _voids):
		rect(r.position.x, r.end.x, r.position.y, r.end.y, c, layer)


## True when rect x0..x1, y0..y1 (grown `pad`) meets a void (details skip it).
func hits(x0: float, x1: float, y0: float, y1: float, pad: float = 0.1) -> bool:
	var r := Rect2(x0 - pad, y0 - pad, x1 - x0 + pad * 2.0, y1 - y0 + pad * 2.0)
	for v: Rect2 in _voids:
		if v.intersects(r):
			return true
	return false


func poly(pts: PackedVector2Array, c: Color, layer: int) -> void:
	for i in range(1, pts.size() - 1):
		_tri(pts[0], pts[i], pts[i + 1], c, c, c, layer)


func circle(cx: float, cy: float, r: float, c: Color, layer: int, n: int = CIRCLE_N) -> void:
	var pts := PackedVector2Array()
	for i in n:
		var t: float = TAU * float(i) / float(n)
		pts.append(Vector2(cx + r * cos(t), cy + r * sin(t)))
	poly(pts, c, layer)


func ring(cx: float, cy: float, r0: float, r1: float, c: Color, layer: int, n: int = CIRCLE_N) -> void:
	for i in n:
		var t0: float = TAU * float(i) / float(n)
		var t1: float = TAU * float(i + 1) / float(n)
		var a := Vector2(cx + r0 * cos(t0), cy + r0 * sin(t0))
		var b := Vector2(cx + r1 * cos(t0), cy + r1 * sin(t0))
		var c2 := Vector2(cx + r1 * cos(t1), cy + r1 * sin(t1))
		var d := Vector2(cx + r0 * cos(t1), cy + r0 * sin(t1))
		_tri(a, b, c2, c, c, c, layer)
		_tri(a, c2, d, c, c, c, layer)


func line(a: Vector2, b: Vector2, w: float, c: Color, layer: int) -> void:
	var d: Vector2 = b - a
	if d.length() < 0.0001:
		return
	var n: Vector2 = Vector2(-d.y, d.x).normalized() * (w * 0.5)
	_tri(a - n, b - n, b + n, c, c, c, layer)
	_tri(a - n, b + n, a + n, c, c, c, layer)


func polyline(pts: PackedVector2Array, w: float, c: Color, layer: int) -> void:
	for i in range(pts.size() - 1):
		line(pts[i], pts[i + 1], w, c, layer)


## A seeded 0..1 of the painter's seed and `a`, `b`, `k` (pure arithmetic).
func h(a: int, b: int = 0, k: int = 0) -> float:
	return float(hash([seed, a, b, k]) & 0xFFFF) / 65535.0


static func mixc(a: Color, b: Color, t: float) -> Color:
	var o: Color = a.lerp(b, t)
	o.a = 1.0
	return o


static func adj(c: Color, k: float) -> Color:
	return Color(minf(c.r * k, 1.0), minf(c.g * k, 1.0), minf(c.b * k, 1.0))


func mesh() -> ArrayMesh:
	if _v.is_empty():
		return null
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = _v
	arr[Mesh.ARRAY_COLOR] = _c
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


# ---------------------------------------------------------------- the ground

func _wavy(y: float, x: float, amp: float) -> float:
	return y + amp * (sin(x * 0.37) * 0.6 + sin(x * 0.91 + 1.3) * 0.4)


## The banded poster strata (e5 section_ground): each band's top a gentle wave, its colour top to bottom, cut round the
## voids; banding lines inside the clay and rock, pebbles in the fill and clay, cracks in the rock, the strata lines and
## the hatched cut edge along the pavement.
func _ground(x0: float, x1: float) -> void:
	var b: PackedFloat32Array = cfg.zr_e_stage_bands_m
	var tops: Array[float] = [0.0]
	for d in b:
		tops.append(-d)
	var names: Array[String] = ["paving", "fill", "clay", "rock", "deep"]
	var bottom: float = -cfg.zr_e_stage_depth_m - 1.0
	var x: float = x0
	while x < x1:
		var xm: float = x + STRIP * 0.5
		for i in names.size():
			var yt: float = _wavy(tops[i], xm, WAVE[i]) if i > 0 else 0.0
			var yb: float = _wavy(tops[i + 1], xm, WAVE[i + 1]) if i + 1 < tops.size() else bottom
			var ct: Color = col(names[i] + "_t")
			var cb: Color = col(names[i] + "_b")
			# the strip less the voids over it
			var spans: Array[Vector2] = [Vector2(yb, yt)]
			for v: Rect2 in _voids:
				if xm < v.position.x or xm > v.end.x:
					continue
				var nxt: Array[Vector2] = []
				for s: Vector2 in spans:
					if v.end.y <= s.x or v.position.y >= s.y:
						nxt.append(s)
						continue
					if v.position.y > s.x:
						nxt.append(Vector2(s.x, v.position.y))
					if v.end.y < s.y:
						nxt.append(Vector2(v.end.y, s.y))
				spans = nxt
			for s: Vector2 in spans:
				var k0: float = clampf((yt - s.x) / maxf(yt - yb, 0.01), 0.0, 1.0)
				var k1: float = clampf((yt - s.y) / maxf(yt - yb, 0.01), 0.0, 1.0)
				rect(x, x + STRIP, s.x, s.y, ct.lerp(cb, k0), L.GROUND, ct.lerp(cb, k1))
		x += STRIP
	# banding inside the clay and rock (the poster's layered look)
	var bands: Array = [[0.3, "band_clay_hi", tops[2] - (tops[2] - tops[3]) * 0.3, 0.3], [0.6, "band_clay_lo", tops[2] - (tops[2] - tops[3]) * 0.7, 0.3],
		[0.5, "band_rock_hi", tops[3] - (tops[3] - tops[4]) * 0.35, 0.4], [0.6, "band_rock_lo", tops[3] - (tops[3] - tops[4]) * 0.75, 0.4]]
	for bd: Array in bands:
		var pts := PackedVector2Array()
		var xx: float = x0
		while xx <= x1:
			pts.append(Vector2(xx, _wavy(float(bd[2]), xx * 1.3 + 4.0, float(bd[3]))))
			xx += 1.0
		_cut_polyline(pts, 0.09, col(String(bd[1])), L.STREAK)
	# pebbles in the fill and clay, cracks in the rock
	var n_peb: int = int((x1 - x0) * 5.0)
	for i in n_peb:
		var px: float = lerpf(x0, x1, h(i, 1))
		var py: float = lerpf(tops[1] - 0.2, tops[3] + 0.3, h(i, 2))
		var pr: float = lerpf(0.05, 0.16, h(i, 3))
		if hits(px - pr, px + pr, py - pr, py + pr, 0.05):
			continue
		circle(px, py, pr, col("pebble_hi" if h(i, 4) < 0.5 else "pebble_lo"), L.STREAK, 8)
	var n_cr: int = int((x1 - x0) * 0.8)
	for i in n_cr:
		var cx: float = lerpf(x0, x1, h(i, 11))
		var cy: float = lerpf(tops[3] - 0.4, -cfg.zr_e_stage_depth_m, h(i, 12))
		var pts2 := PackedVector2Array([Vector2(cx, cy)])
		for j in 3 + int(h(i, 13) * 4.0):
			cx += lerpf(0.3, 1.2, h(i, 14, j)) * (1.0 if h(i, 15, j) < 0.5 else -1.0)
			cy += lerpf(-0.45, 0.45, h(i, 16, j))
			pts2.append(Vector2(cx, cy))
		_cut_polyline(pts2, 0.04, col("crack_hi" if h(i, 17) < 0.6 else "crack_lo"), L.STREAK)
	# the strata lines and the hatched cut edge along the pavement
	for i in range(1, tops.size()):
		var pts3 := PackedVector2Array()
		var xx2: float = x0
		while xx2 <= x1:
			pts3.append(Vector2(xx2, _wavy(tops[i], xx2, WAVE[i])))
			xx2 += 1.0
		_cut_polyline(pts3, 0.035, mixc(col(names[i] + "_t"), col("strata_line"), 0.45), L.STREAK)
	var hx: float = x0
	while hx < x1:
		if not hits(hx, hx + 0.4, -0.6, 0.0, 0.0):
			line(Vector2(hx, -0.04), Vector2(hx + 0.4, -0.55), 0.03, mixc(col("paving_t"), col("hatch"), 0.55), L.STREAK)
		hx += 0.36


## A polyline drawn only where it stays clear of the voids.
func _cut_polyline(pts: PackedVector2Array, w: float, c: Color, layer: int) -> void:
	for i in range(pts.size() - 1):
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		if hits(minf(a.x, b.x), maxf(a.x, b.x), minf(a.y, b.y), maxf(a.y, b.y), w):
			continue
		line(a, b, w, c, layer)


# ---------------------------------------------------------------- the shallow services (e6 shallow_services, e7's finer scatter)

func _services(x0: float, x1: float) -> void:
	var sv: Vector2 = cfg.zr_e_stage_services_m
	var pipe_cols: Array[String] = ["pipe_a", "pipe_b", "cable_a", "pipe_c"]
	var x: float = x0
	var i: int = 0
	while x < x1:
		var kind: int = int(h(i, 31) * 6.0)
		var y: float = -lerpf(sv.x + 0.25, sv.y - 0.25, h(i, 32))
		var w: float = 0.8
		match kind:
			0, 1:
				var r: float = lerpf(0.09, 0.3, h(i, 33))
				w = r * 2.0
				if not hits(x, x + w, y - r, y + r):
					var c: Color = col(pipe_cols[int(h(i, 34) * 4.0) % 4])
					circle(x + r, y, r + 0.05, c, L.BODY)
					circle(x + r, y, r, adj(c, 0.5), L.DETAIL)
			2:
				w = 0.7
				if not hits(x, x + w, y - 0.3, y + 0.3):
					var n: int = 3 + int(h(i, 35) * 5.0)
					for j in n:
						var a: float = TAU * float(j) / float(n)
						var cc: Color = col(["cable_a", "edge_strip", "cable_c"][j % 3])
						circle(x + 0.35 + 0.18 * cos(a), y + 0.18 * sin(a), 0.08, cc, L.BODY, 8)
						circle(x + 0.35 + 0.18 * cos(a), y + 0.18 * sin(a), 0.05, col("cav"), L.DETAIL, 8)
			3:
				var nx: int = 2 + int(h(i, 36) * 3.0)
				w = float(nx) * 0.32 + 0.24
				if not hits(x, x + w, y - 0.3, y + 0.3):
					rect(x, x + w, y - 0.26, y + 0.26, col("conc"), L.BODY)
					for j in nx:
						circle(x + 0.28 + float(j) * 0.32, y, 0.1, col("cable_a"), L.DETAIL, 10)
						circle(x + 0.28 + float(j) * 0.32, y, 0.065, col("wheel"), L.TOP, 10)
			4:
				w = lerpf(1.0, 1.6, h(i, 37))
				if not hits(x, x + w, y - 0.36, y + 0.34):
					rect(x, x + w, y - 0.36, y + 0.34, col("conc"), L.BODY)
					rect(x + 0.12, x + w - 0.12, y - 0.24, y + 0.22, col("cav"), L.DETAIL)
			_:
				w = 0.8
				if not hits(x, x + w, y - 0.4, y + 0.4):
					_egg(x + 0.4, y, 0.36, 0.42, col("brick"), L.BODY)
					_egg(x + 0.4, y, 0.25, 0.3, col("bore"), L.DETAIL)
		x += w + lerpf(0.3, 1.6, h(i, 38))
		i += 1


func _egg(cx: float, cy: float, rx: float, ry: float, c: Color, layer: int) -> void:
	var pts := PackedVector2Array()
	for k in CIRCLE_N:
		var t: float = TAU * float(k) / float(CIRCLE_N)
		pts.append(Vector2(cx + rx * cos(t), cy + (ry if sin(t) > 0.0 else ry * 0.7) * sin(t)))
	poly(pts, c, layer)


# ---------------------------------------------------------------- the cells under every column

## The band rows' cells (x0, x1 the column; y0 bottom, y1 top): band -1 from the services' bottom to its rooms' base, band
## -2 from under the raft to its rooms' base, each zr_e_stage_cell_wall_m round its rooms.
func _band(row: int) -> Vector2:
	var sp: Vector2 = NetrunSectionLayout.row_span(cfg, row)
	var wt: float = cfg.zr_e_stage_cell_wall_m
	if row == -1:
		return Vector2(sp.x - wt, -cfg.zr_e_stage_services_m.y)
	return Vector2(sp.x - wt, sp.y + wt)


func _cells(lay: Dictionary, plan: Dictionary, gx0: float, kx: float, kz: float, closed: Array[Rect2]) -> void:
	var cols: int = int(lay.get("cols", 1))
	var cw: float = cfg.zr_e_stage_col_m
	var strata: Array = plan.get("strata", [])
	var basement_cols: Dictionary = {}
	for li in range(-1, cols + 1):
		var xc: float = NetrunSectionLayout.col_x(cfg, cols, li)
		var x0: float = xc - cw * 0.5
		var x1: float = xc + cw * 0.5
		for row: int in [-1, -2]:
			var bd: Vector2 = _band(row)
			var st: Dictionary = _stratum_at(strata, (xc - gx0) / maxf(kx, 0.0001), -bd.y / maxf(kz, 0.0001), -bd.x / maxf(kz, 0.0001))
			var kind: String = String(st.get("kind", ""))
			var mat: String = _mat(String(st.get("material", "")), li)
			var cell := Rect2(x0, bd.x, cw, bd.y - bd.x)
			var shut := false
			for r: Rect2 in closed:
				if _owns(cell, r):
					shut = true
			var open := false
			var near := false  # e7: only a cut-off room beside the route is a built wall; the rest are ordinary cells
			for v: Rect2 in _voids:
				if _owns(cell, v):
					open = true
				if absf(v.get_center().x - xc) <= cw * 0.5:
					near = true
			if shut and near and h(li, 47, row) < BUILT_SHARE:
				_built_wall(x0, x1, bd.x, bd.y)
			elif open:
				_open_cell(x0, x1, bd.x, bd.y, mat)
			elif kind == "" and row == -1 and h(li, 44, row) < SPLIT_SHARE:
				# no stratum here: two fillers of different widths (the section is no regular grid)
				var xm: float = lerpf(x0 + cw * 0.32, x1 - cw * 0.32, h(li, 45, row))
				var k1: String = _filler("", row, li)
				var k2: String = _filler("", row, li + 101)
				if k2 == k1:
					k2 = (POOL_UP if row == -1 else POOL_DEEP)[(int(h(li, 46, row) * 7.0) + 1) % (POOL_UP if row == -1 else POOL_DEEP).size()]
				_fill(k1, x0, xm, bd.x, bd.y, mat, li * 7 + row)
				_fill(k2, xm, x1, bd.x, bd.y, _mat("", li + 57), li * 7 + row + 3)
			else:
				var k: String = _filler(kind, row, li)
				_fill(k, x0, x1, bd.x, bd.y, mat, li * 7 + row)
				if k == "basement" or k == "plant":
					basement_cols[li * 10 + (-row)] = mat
		# the raft under band -1's basements, piles under band -2's
		if basement_cols.has(li * 10 + 1):
			var b1: Vector2 = _band(-1)
			var b2: Vector2 = _band(-2)
			rect_cut(x0, x1, b2.y, b1.x, col("conc_d" if basement_cols[li * 10 + 1] != "brick" else "brick_l"), L.WALL)
		if basement_cols.has(li * 10 + 2) or basement_cols.has(li * 10 + 1):
			var pm: String = basement_cols.get(li * 10 + 2, basement_cols.get(li * 10 + 1, "conc"))
			_piles(x0, x1, _band(-2).x, -cfg.zr_e_stage_metro2_m.x, pm)


# ---------------------------------------------------------------- E12 round 6: a few big continuous features

## The section as alt_E7 composes it (not a cell per column): the rooms under grade as voids in their own concrete or brick
## shells (a cut-off one a built wall or a dark basement); one pipe gallery band right across between the two room rows;
## in the deep row ONE sewer main bore along the street (the longest stretch free of rooms), then irregular pockets (pump
## rooms, sumps, valve chambers, mains) with plain ground between; in the shallow row irregular basements of varied widths
## and depths, piles under some. Seeded by `seed` (the street): the same street, the same section.
func _compose(closed: Array[Rect2], x_lo: float, x_hi: float) -> void:
	var wt: float = cfg.zr_e_stage_cell_wall_m
	var shells: Array[Rect2] = []
	for v: Rect2 in _voids:
		shells.append(v.grow(wt))
	for r: Rect2 in closed:
		shells.append(r.grow(wt))
	var r1: Vector2 = NetrunSectionLayout.row_span(cfg, -1)
	var r2: Vector2 = NetrunSectionLayout.row_span(cfg, -2)
	# the pipe gallery band between the two rows, right across
	var gb := Vector2(r2.y + wt * 0.6, r1.x - wt * 0.6)
	_gallery_band(x_lo, x_hi, gb.x, gb.y, shells)
	# the room shells
	for v: Rect2 in _voids:
		var mat: String = _mat("", int(v.position.x * 3.0))
		var g: Rect2 = v.grow(wt)
		if mat == "brick":
			_bricks(g.position.x, g.end.x, g.position.y, g.end.y)
		else:
			rect_cut(g.position.x, g.end.x, g.position.y, g.end.y, _mat_col(mat), L.WALL)
	for i in closed.size():
		var r: Rect2 = closed[i]
		var g2: Rect2 = r.grow(wt)
		if h(seed, 121, i) < BUILT_SHARE:
			_built_wall(g2.position.x, g2.end.x, g2.position.y, g2.end.y)
		else:
			_basement(g2.position.x, g2.end.x, g2.position.y, g2.end.y, _mat("", i + 31))
	# the deep row: one sewer main along the longest free stretch, then pockets
	var deep := Vector2(r2.x - wt, r2.y + wt)
	var free2: Array[Vector2] = _free_spans(x_lo, x_hi, deep.x, deep.y, shells, POCKET_GAP_M)
	var best: int = -1
	for i in free2.size():
		if best < 0 or free2[i].y - free2[i].x > free2[best].y - free2[best].x + 0.001:
			best = i
	var cw: float = cfg.zr_e_stage_col_m
	if best >= 0 and free2[best].y - free2[best].x > cw * SEWER_MIN_COLS:
		var sp: Vector2 = free2[best]
		var ln: float = minf(sp.y - sp.x, cw * lerpf(SEWER_COLS.x, SEWER_COLS.y, h(seed, 122)))
		var sx: float = lerpf(sp.x, sp.y - ln, h(seed, 123))
		_sewer_main(sx, sx + ln, deep.x, deep.y)
		var rest: Array[Vector2] = []
		for i in free2.size():
			if i != best:
				rest.append(free2[i])
		if sx - sp.x > POCKET_MIN_M:
			rest.append(Vector2(sp.x, sx - POCKET_GAP_M))
		if sp.y - (sx + ln) > POCKET_MIN_M:
			rest.append(Vector2(sx + ln + POCKET_GAP_M, sp.y))
		free2 = rest
	var n: int = 0
	for sp2: Vector2 in free2:
		n = _pockets(sp2.x, sp2.y, deep.x, deep.y, POOL_DEEP, n, false)
	# the shallow row: irregular basements under the buildings
	var shallow := Vector2(r1.x - wt, -cfg.zr_e_stage_services_m.y)
	for sp3: Vector2 in _free_spans(x_lo, x_hi, shallow.x, shallow.y, shells, POCKET_GAP_M):
		n = _pockets(sp3.x, sp3.y, shallow.x, shallow.y, POOL_UP, n, true)


## The stretches of x_lo..x_hi at depths y0..y1 clear of `shells` (each kept `gap` off them), left to right.
func _free_spans(x_lo: float, x_hi: float, y0: float, y1: float, shells: Array[Rect2], gap: float) -> Array[Vector2]:
	var cuts: Array[Vector2] = []
	for s: Rect2 in shells:
		if s.end.y > y0 and s.position.y < y1:
			cuts.append(Vector2(s.position.x - gap, s.end.x + gap))
	cuts.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	var out: Array[Vector2] = []
	var x: float = x_lo
	for c: Vector2 in cuts:
		if c.x > x + POCKET_MIN_M:
			out.append(Vector2(x, c.x))
		x = maxf(x, c.y)
	if x_hi > x + POCKET_MIN_M:
		out.append(Vector2(x, x_hi))
	return out


## Irregular pockets along x0..x1 in a band y0 (bottom) .. y1 (top): seeded widths and gaps, some stretches plain ground;
## each a dressing of `pool`; `shallow`: hung from the band's top with a seeded depth (and piles under a basement), else
## standing on its floor with a seeded height. Returns the next seed index.
func _pockets(x0: float, x1: float, y0: float, y1: float, pool: Array[String], n: int, shallow: bool) -> int:
	var x: float = x0 + lerpf(0.0, POCKET_GAP_M * 2.0, h(seed, 131, n))
	while x1 - x > POCKET_MIN_M:
		var w: float = minf(lerpf(POCKET_W_M.x, POCKET_W_M.y, h(seed, 132, n)), x1 - x)
		if x1 - (x + w) < POCKET_MIN_M:
			w = x1 - x  # no sliver left over
		if h(seed, 133, n) >= GROUND_SHARE:
			var k: String = pool[int(h(seed, 134, n) * float(pool.size())) % pool.size()]
			var hh: float = (y1 - y0) * lerpf(POCKET_H_K, 1.0, h(seed, 135, n))
			var pa: float = y1 - hh if shallow else y0
			var pb: float = y1 if shallow else y0 + hh
			_fill(k, x, x + w, pa, pb, _mat("", n + 7), n)
			if shallow and (k == "basement" or k == "plant") and h(seed, 136, n) < PILE_SHARE:
				_piles(x, x + w, pa, NetrunSectionLayout.row_span(cfg, -2).y, _mat("", n + 7))
		x += w + lerpf(POCKET_GAP_M, POCKET_GAP_M * 4.0, h(seed, 137, n))
		n += 1
	return n


## The pipe gallery band right across (y0..y1): its concrete box cut round the room shells, four pipe runs with their
## highlights, brackets, the amber marker line.
func _gallery_band(x0: float, x1: float, y0: float, y1: float, shells: Array[Rect2]) -> void:
	for sp: Vector2 in _free_spans(x0, x1, y0, y1, shells, 0.0):
		rect(sp.x, sp.y, y0, y1, col("conc_d"), L.WALL)
		rect(sp.x, sp.y, y0 + 0.08, y1 - 0.08, col("cav"), L.CAV)
		var hh: float = y1 - y0
		var pcs: Array[String] = ["pipe_a", "pipe_b", "pipe_d", "cable_a"]
		for i in 4:
			var y: float = y0 + hh * (0.2 + 0.2 * float(i))
			var r: float = hh * lerpf(0.05, 0.09, h(i, 141))
			var c: Color = col(pcs[i])
			rect(sp.x, sp.y, y - r, y + r, c, L.BODY)
			rect(sp.x, sp.y, y + r * 0.3, y + r * 0.7, adj(c, 1.4), L.DETAIL)
		var xx: float = sp.x + 0.5
		while xx < sp.y - 0.2:
			line(Vector2(xx, y0 + 0.08), Vector2(xx, y1 - 0.08), 0.04, col("bracket"), L.DETAIL)
			xx += 1.3
		line(Vector2(sp.x, y0 + 0.12), Vector2(sp.x, y0 + 0.12) + Vector2(sp.y - sp.x, 0.0), 0.04, col("edge_strip"), L.TOP)


## THE sewer main along the street (x0..x1, in the band y0..y1): a bored tube, its brick lining top and bottom with rib
## joints, the dark bore, the water in its invert with a lit line, a walkway ledge, round portals at both ends.
func _sewer_main(x0: float, x1: float, y0: float, y1: float) -> void:
	var cy: float = (y0 + y1) * 0.5
	var r: float = (y1 - y0) * 0.42
	var lt: float = r * 0.22
	rect(x0 + r, x1 - r, cy - r - lt, cy + r + lt, col("brick"), L.WALL)
	poly(_stadium(x0 + r, x1 - r, cy, r + lt), col("brick"), L.WALL)
	poly(_stadium(x0 + r, x1 - r, cy, r), col("bore"), L.CAV)
	var xx: float = x0 + r
	while xx < x1 - r:
		for yy: float in [cy - r - lt, cy + r]:
			line(Vector2(xx, yy), Vector2(xx, yy + lt), 0.06, col("rib"), L.DETAIL)
		xx += 0.8
	var wl: float = cy - r * 0.45
	rect(x0 + r * 0.4, x1 - r * 0.4, cy - r * 0.92, wl, col("water"), L.BODY)
	line(Vector2(x0 + r * 0.4, wl), Vector2(x1 - r * 0.4, wl), 0.05, col("water_l"), L.DETAIL)
	rect(x0 + r, x1 - r, wl + 0.05, wl + 0.2, col("conc"), L.DETAIL)  # the ledge
	line(Vector2(x0 + r, cy + r * 0.7), Vector2(x1 - r, cy + r * 0.7), 0.06, adj(col("lamp"), 0.7), L.DETAIL)
	var outline: PackedVector2Array = _stadium(x0 + r, x1 - r, cy, r)
	outline.append(outline[0])
	polyline(outline, 0.05, col("ring_in"), L.TOP)
	# the portals: where the main turns away at each end, its lining's joints as rings on the caps
	for side: float in [-1.0, 1.0]:
		var ex3: float = x0 + r if side < 0.0 else x1 - r
		for k in PORTAL_RIBS:
			var t: float = PI * 0.5 + PI * (float(k) + 0.5) / float(PORTAL_RIBS)
			var dx: float = cos(t) * -side
			line(Vector2(ex3 + dx * r, cy + sin(t) * r), Vector2(ex3 + dx * (r + lt), cy + sin(t) * (r + lt)), 0.06, col("rib"), L.DETAIL)


## A stadium (a band x0..x1 at cy, half-height r, round ends) as a convex outline, counter-clockwise.
func _stadium(x0: float, x1: float, cy: float, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in CIRCLE_N + 1:
		var t: float = -PI * 0.5 + PI * float(k) / float(CIRCLE_N)
		pts.append(Vector2(x1 + cos(t) * r, cy + sin(t) * r))
	for k in CIRCLE_N + 1:
		var t2: float = PI * 0.5 + PI * float(k) / float(CIRCLE_N)
		pts.append(Vector2(x0 + cos(t2) * r, cy + sin(t2) * r))
	return pts


## True when room face `r` takes a good part of cell `cell` (a hall or a two-storey room owns each cell it fills).
static func _owns(cell: Rect2, r: Rect2) -> bool:
	if not cell.intersects(r):
		return false
	var i: Rect2 = cell.intersection(r)
	return i.size.x >= cell.size.x * OWN_K and i.size.y >= minf(cell.size.y, r.size.y) * OWN_K


## The PG8a stratum (not a band) over planner x `xm` most overlapping depths z0..z1 (m); ties by id. {} none.
static func _stratum_at(strata: Array, xm: float, z0: float, z1: float) -> Dictionary:
	var best: Dictionary = {}
	var best_o: float = 0.0
	for st: Dictionary in strata:
		if bool(st.get("band", false)):
			continue
		if xm < float(st["x0"]) or xm > float(st["x1"]):
			continue
		var o: float = minf(z1, float(st["z1"])) - maxf(z0, float(st["z0"]))
		if o > best_o + 0.0001 or (absf(o - best_o) <= 0.0001 and o > 0.0 and String(st.get("id", "")) < String(best.get("id", ""))):
			best_o = o
			best = st
	return best


## The cell material: the stratum's (brick / steel / concrete), else seeded by column.
func _mat(m: String, li: int) -> String:
	if m.contains("brick"):
		return "brick"
	if m.contains("steel"):
		return "steel"
	if m.contains("concrete") or m == "lining":
		return "conc"
	var r: float = h(li, 41)
	return "brick" if r < 0.35 else ("conc" if r < 0.75 else "steel")


## The dressing of a cell holding PG8a kind `kind` in band `row` (else a seeded filler: no bare ground).
func _filler(kind: String, row: int, li: int) -> String:
	if row <= -2 and (kind == "utility" or kind == "service_corridor" or kind == "data_vault"):
		return "mains"  # the deep row: one big readable feature, not a stack of thin stripes
	match kind:
		"basement":
			return "basement" if h(li, 42, row) < 0.7 else "plant"
		"utility":
			return "gallery"
		"service_corridor":
			return "galleries"
		"data_vault":
			return "cable_vault"
		"sewer", "storm":
			return "sewer"
		"metro":
			return "metro1"
		"tunnel":
			return "tunnel"
	var pool: Array[String] = POOL_UP if row == -1 else POOL_DEEP
	return pool[int(h(li, 43, row) * float(pool.size())) % pool.size()]


func _fill(k: String, x0: float, x1: float, y0: float, y1: float, mat: String, s: int) -> void:
	match k:
		"basement":
			_basement(x0, x1, y0, y1, mat)
		"plant":
			_basement_shell(x0, x1, y0, y1, mat)
			_plant(x0 + WALL_T, x1 - WALL_T, y0, s)
		"gallery":
			_gallery(x0, x1, y0, y1, 3, s)
		"galleries":
			var ym: float = (y0 + y1) * 0.5
			_gallery(x0, x1, y0, ym, 2, s)
			_gallery(x0, x1, ym, y1, 3, s + 1)
		"cable_vault":
			_cable_vault(x0, x1, y0, y1)
		"mains":
			_mains(x0, x1, y0, y1, s)
		"sump":
			_shell(x0, x1, y0, y1, "conc")
			var w: float = (x1 - x0 - WALL_T * 2.0) * 0.4
			_tank(x0 + WALL_T + 0.3, x0 + WALL_T + 0.3 + w, y0 + WALL_T, y1 - WALL_T - 0.6)
			_tank(x1 - WALL_T - 0.3 - w, x1 - WALL_T - 0.3, y0 + WALL_T, y1 - WALL_T - 0.6)
			line(Vector2(x0 + WALL_T + 0.3 + w, y1 - WALL_T - 1.2), Vector2(x1 - WALL_T - 0.3 - w, y1 - WALL_T - 1.2), 0.14, col("pipe_c"), L.DETAIL)
		"pump_room":
			_pump_room(x0, x1, y0, y1)
		"valves":
			_valves(x0, x1, y0, y1)
		"sewer":
			_bore_ring(x0, x1, y0, y1, "brick", true, false)
		"metro1":
			_bore_ring(x0, x1, y0, y1, "conc", false, true)
		"tunnel":
			_tunnel(x0, x1, y0, y1)
		_:
			_basement(x0, x1, y0, y1, mat)


func _mat_col(mat: String) -> Color:
	return col("brick" if mat == "brick" else ("steel" if mat == "steel" else "conc"))


## A shell (the cell's wall, cut round the voids) and its cavity with a thin edge.
func _shell(x0: float, x1: float, y0: float, y1: float, mat: String, busy: bool = true) -> void:
	if mat == "brick":
		_bricks(x0, x1, y0, y1)
	else:
		rect_cut(x0, x1, y0, y1, _mat_col(mat), L.WALL)
	_cav(x0 + WALL_T, x1 - WALL_T, y0 + WALL_T, y1 - WALL_T, busy)


func _cav(x0: float, x1: float, y0: float, y1: float, busy: bool = true) -> void:
	if hits(x0, x1, y0, y1, 0.0):
		return
	var e: Color = mixc(col("cav"), col("edge_hi"), EDGE_MIX)
	rect(x0 - EDGE_W, x1 + EDGE_W, y0 - EDGE_W, y1 + EDGE_W, e, L.WALL_D)
	rect(x0, x1, y0, y1, col("cav"), L.CAV)
	var cs: int = int(x0 * 37.0) ^ int(y0 * 53.0)
	if busy and h(cs, 80) < CLUTTER_SHARE:
		_clutter(x0, x1, y0, y1, cs)


## e7's packed services in a cavity's ceiling zone: pipes of several bores with flanges, a cable tray, a duct, a valve on a
## drop, small lit panels; a ladder or a riser on one side. Seeded by `s`.
func _clutter(x0: float, x1: float, y0: float, y1: float, s: int) -> void:
	var w: float = x1 - x0
	var hh: float = y1 - y0
	if w < 1.0 or hh < 1.2:
		return
	var pcs: Array[String] = ["pipe_a", "pipe_b", "pipe_c", "pipe_d"]
	var y: float = y1 - 0.12
	var n: int = 1 + int(h(s, 81) * 2.0)
	for i in n:
		var r: float = lerpf(0.05, 0.17, h(s, 82, i))
		y -= r + 0.05
		if y - r < y0 + hh * 0.55:
			break
		var c: Color = col(pcs[int(h(s, 83, i) * 4.0) % 4])
		var p0: float = x0 + w * lerpf(0.0, 0.25, h(s, 84, i))
		var p1: float = x1 - w * lerpf(0.0, 0.25, h(s, 85, i))
		rect(p0, p1, y - r, y + r, adj(c, 0.7), L.BODY)
		rect(p0, p1, y + r * 0.25, y + r * 0.65, adj(c, 1.3), L.DETAIL)
		var fx: float = p0 + 0.4
		while fx < p1 - 0.2:
			rect(fx, fx + 0.07, y - r - 0.03, y + r + 0.03, adj(c, 1.1), L.DETAIL)  # a flange
			fx += lerpf(0.9, 1.6, h(s, 86, i))
		y -= r
	# a cable tray along the ceiling, three cables on it
	if h(s, 87) < 0.6:
		var ty: float = y - 0.12
		if ty > y0 + hh * 0.45:
			rect(x0 + 0.1, x1 - 0.1, ty, ty + 0.05, col("tray"), L.BODY)
			for k in 3:
				line(Vector2(x0 + 0.1, ty + 0.08 + float(k) * 0.04), Vector2(x1 - 0.1, ty + 0.08 + float(k) * 0.04), 0.025,
					col(["cable_a", "cable_b", "cable_c"][k]), L.DETAIL)
	# a valve on a drop, or a duct with its grille
	var vx: float = x0 + w * lerpf(0.25, 0.75, h(s, 88))
	if h(s, 89) < 0.5:
		line(Vector2(vx, y1), Vector2(vx, y0 + hh * 0.45), 0.08, col("pipe_c"), L.BODY)
		circle(vx, y0 + hh * 0.55, 0.2, col("cable_b"), L.DETAIL, 14)
		circle(vx, y0 + hh * 0.55, 0.14, col("fan"), L.TOP, 14)
	else:
		var dw: float = minf(1.4, w * 0.4)
		rect(vx - dw * 0.5, vx + dw * 0.5, y1 - 0.75, y1 - 0.3, col("duct"), L.BODY)
		var gx: float = vx - dw * 0.5 + 0.1
		while gx < vx + dw * 0.5 - 0.05:
			line(Vector2(gx, y1 - 0.7), Vector2(gx, y1 - 0.35), 0.025, col("duct_l"), L.DETAIL)
			gx += 0.14
	# small lit panels (amber / cyan indicators)
	for k in 1 + int(h(s, 90) * 3.0):
		var lx: float = x0 + w * lerpf(0.1, 0.85, h(s, 91, k))
		var ly: float = y0 + hh * lerpf(0.25, 0.5, h(s, 92, k))
		rect(lx, lx + 0.22, ly, ly + 0.16, col("door_top"), L.BODY)
		rect(lx + 0.04, lx + 0.18, ly + 0.04, ly + 0.12, col("sign_cyan" if h(s, 93, k) < 0.5 else "edge_strip"), L.DETAIL)
	# a ladder or a riser on one side
	var sx: float = x0 + 0.15 if h(s, 94) < 0.5 else x1 - 0.55
	if h(s, 95) < 0.55:
		line(Vector2(sx, y0), Vector2(sx, y1), 0.04, col("bracket"), L.BODY)
		line(Vector2(sx + 0.4, y0), Vector2(sx + 0.4, y1), 0.04, col("bracket"), L.BODY)
		var ry: float = y0 + 0.25
		while ry < y1:
			line(Vector2(sx, ry), Vector2(sx + 0.4, ry), 0.03, col("bracket"), L.DETAIL)
			ry += 0.3
	else:
		for k in 3:
			line(Vector2(sx + 0.1 + float(k) * 0.12, y0), Vector2(sx + 0.1 + float(k) * 0.12, y1), 0.06,
				col(["cable_a", "cable_b", "pipe_d"][k]), L.BODY)


func _bricks(x0: float, x1: float, y0: float, y1: float) -> void:
	rect_cut(x0, x1, y0, y1, col("brick"), L.WALL)
	var y: float = y0 + 0.24
	var rowi: int = 0
	while y < y1:
		if not hits(x0, x1, y - 0.02, y + 0.02, 0.0):
			line(Vector2(x0, y), Vector2(x1, y), 0.03, col("brick_l"), L.WALL_D)
		var off: float = 0.36 if rowi % 2 == 1 else 0.0
		var x: float = x0 + off
		while x < x1:
			if not hits(x - 0.02, x + 0.02, y - 0.24, y, 0.0):
				line(Vector2(x, y - 0.24), Vector2(x, y), 0.025, col("brick_l"), L.WALL_D)
			x += 0.72
		y += 0.24
		rowi += 1


## e6 basement: walls and slab in the material, the cell with its vignette (a parked car / crates and a drum / server
## racks), steel's ribs along the slab.
func _basement(x0: float, x1: float, y0: float, y1: float, mat: String) -> void:
	_basement_shell(x0, x1, y0, y1, mat)
	var a: float = x0 + WALL_T
	var b: float = x1 - WALL_T
	var zb: float = y0 + WALL_T
	if hits(a, b, zb, y1 - WALL_T, 0.0):
		return
	if mat == "steel":
		var xx: float = a + 0.4
		while xx + 0.6 < b - 0.3:
			rect(xx, xx + 0.55, zb, zb + 2.2, col("rack"), L.BODY)
			for q in 6:
				rect(xx + 0.1, xx + 0.18, zb + 0.3 + float(q) * 0.3, zb + 0.38 + float(q) * 0.3, col("rack_led"), L.DETAIL)
			xx += 0.85
	elif mat == "brick":
		rect(a + 0.4, a + 1.4, zb, zb + 0.75, col("crate"), L.BODY)
		rect(a + 0.55, a + 1.25, zb + 0.75, zb + 1.25, col("crate_l"), L.BODY)
		circle(b - 0.8, zb + 0.42, 0.42, col("drum_l"), L.BODY)
		circle(b - 0.8, zb + 0.42, 0.35, col("drum"), L.DETAIL)
	else:
		rect(a + 0.35, a + 2.6, zb + 0.2, zb + 0.8, col("car"), L.BODY)
		rect(a + 0.85, a + 2.1, zb + 0.8, zb + 1.15, col("car_top"), L.BODY)
		for wx: float in [a + 0.7, a + 2.25]:
			circle(wx, zb + 0.22, 0.22, col("wheel"), L.DETAIL, 12)
		rect(b - 1.3, b - 0.4, zb, zb + 1.6, col("conc_d"), L.BODY)  # a column
	rect(a, b, y1 - WALL_T - 0.2, y1 - WALL_T - 0.12, adj(col("lamp"), 0.6), L.DETAIL)  # the ceiling light strip


func _basement_shell(x0: float, x1: float, y0: float, y1: float, mat: String) -> void:
	_shell(x0, x1, y0, y1, mat)
	if mat == "steel":
		var xx: float = x0
		while xx < x1:
			if not hits(xx, xx + 0.04, y1 - WALL_T, y1, 0.0):
				line(Vector2(xx, y1 - WALL_T), Vector2(xx, y1), 0.04, col("steel_l"), L.DETAIL)
			xx += 0.9


## An open room's cell: the wall in the material round its void (the void's edge is drawn later).
func _open_cell(x0: float, x1: float, y0: float, y1: float, mat: String) -> void:
	if mat == "brick":
		_bricks(x0, x1, y0, y1)
	else:
		rect_cut(x0, x1, y0, y1, _mat_col(mat), L.WALL)


func _piles(x0: float, x1: float, ytop: float, ytip: float, mat: String) -> void:
	var c: Color = col("brick_l" if mat == "brick" else ("steel" if mat == "steel" else "conc_d"))
	var xx: float = x0 + 0.9
	while xx < x1 - 0.4:
		if not hits(xx - 0.3, xx + 0.3, ytip, ytop):
			rect(xx - 0.16, xx + 0.16, ytip + 0.4, ytop, c, L.BODY)
			poly(PackedVector2Array([Vector2(xx - 0.36, ytip + 0.4), Vector2(xx + 0.36, ytip + 0.4), Vector2(xx, ytip)]), c, L.BODY)
		xx += 2.4


## e6 gallery: a concrete box, pipes along it with their highlight, brackets, the amber marker line.
func _gallery(x0: float, x1: float, y0: float, y1: float, n: int, s: int) -> void:
	_shell(x0, x1, y0, y1, "conc", false)
	var a: float = x0 + WALL_T
	var b: float = x1 - WALL_T
	var g0: float = y0 + WALL_T
	var g1: float = y1 - WALL_T
	if hits(a, b, g0, g1, 0.0):
		return
	var hh: float = g1 - g0
	var pcs: Array[String] = ["pipe_a", "pipe_b", "pipe_c", "pipe_d"]
	for i in n:
		var y: float = g0 + hh * (float(i) + 0.7) / (float(n) + 0.6)
		var r: float = lerpf(0.09, 0.2, h(s, 51, i))
		var c: Color = col(pcs[int(h(s, 52, i) * 4.0) % 4])
		rect(a, b, y - r, y + r, c, L.BODY)
		rect(a, b, y + r * 0.3, y + r * 0.7, adj(c, 1.4), L.DETAIL)
	var xx: float = a + 0.6
	while xx < b - 0.2:
		line(Vector2(xx, g0), Vector2(xx, g1), 0.035, col("bracket"), L.DETAIL)
		xx += 1.0
	line(Vector2(a, g0 + 0.18), Vector2(b, g0 + 0.18), 0.04, col("cable_b"), L.TOP)


## The deep row's mains: a lit service hall with two big pipes on brackets (flanged), a catwalk with its lit edge and a
## worker on it, a lamp line under the slab. Seeded by `s`.
func _mains(x0: float, x1: float, y0: float, y1: float, s: int) -> void:
	_shell(x0, x1, y0, y1, "conc", false)
	var a: float = x0 + WALL_T
	var b: float = x1 - WALL_T
	var g0: float = y0 + WALL_T
	var g1: float = y1 - WALL_T
	if hits(a, b, g0, g1, 0.0):
		return
	var hh: float = g1 - g0
	rect(a, b, g1 - 0.5, g1, adj(col("lamp"), 0.3), L.BODY)  # the lit soffit
	line(Vector2(a + 0.2, g1 - 0.35), Vector2(b - 0.2, g1 - 0.35), 0.1, col("lamp"), L.DETAIL)
	var pcs: Array[String] = ["pipe_a", "pipe_b", "pipe_d"]
	for i in 2:
		var r: float = lerpf(0.32, 0.48, h(s, 111, i))
		var y: float = g0 + hh * (0.62 - 0.32 * float(i))
		var c: Color = col(pcs[int(h(s, 112, i) * 3.0) % 3])
		rect(a, b, y - r, y + r, adj(c, 0.8), L.BODY)
		rect(a, b, y + r * 0.3, y + r * 0.62, adj(c, 1.45), L.DETAIL)
		var fx: float = a + 0.5
		while fx < b - 0.3:
			rect(fx, fx + 0.12, y - r - 0.05, y + r + 0.05, adj(c, 1.15), L.DETAIL)
			fx += lerpf(1.2, 1.8, h(s, 113, i))
	var cw_y: float = g0 + hh * 0.12
	rect(a, b, cw_y, cw_y + 0.1, col("tray"), L.DETAIL)
	line(Vector2(a, cw_y + 0.12), Vector2(b, cw_y + 0.12), 0.04, col("edge_strip"), L.TOP)
	if h(s, 114) < 0.6:
		_figure(lerpf(a + 0.6, b - 0.6, h(s, 115)), cw_y + 0.1, 1.5, adj(col("figure"), 0.7), L.TOP)


## e6 cable vault: trays every so often, three cables on each.
func _cable_vault(x0: float, x1: float, y0: float, y1: float) -> void:
	_shell(x0, x1, y0, y1, "conc", false)
	var a: float = x0 + WALL_T
	var b: float = x1 - WALL_T
	if hits(a, b, y0 + WALL_T, y1 - WALL_T, 0.0):
		return
	var y: float = y0 + WALL_T + 0.4
	while y < y1 - WALL_T - 0.35:
		rect(a + 0.08, b - 0.08, y, y + 0.06, col("tray"), L.BODY)
		for i in 3:
			line(Vector2(a + 0.08, y + 0.11 + float(i) * 0.055), Vector2(b - 0.08, y + 0.11 + float(i) * 0.055), 0.035,
				col(["cable_a", "cable_b", "cable_c"][i]), L.DETAIL)
		y += 0.55


## e6 tank (a sump): steel shell, the water to its level with a lit line, a pump on top.
func _tank(x0: float, x1: float, y0: float, y1: float) -> void:
	if hits(x0, x1, y0, y1 + 0.4, 0.0):
		return
	rect(x0, x1, y0 + 0.1, y1, col("steel"), L.BODY)
	rect(x0 + 0.18, x1 - 0.18, y0 + 0.2, y1 - 0.12, col("tank_in"), L.DETAIL)
	var wl: float = y0 + (y1 - y0) * 0.45
	rect(x0 + 0.18, x1 - 0.18, y0 + 0.2, wl, col("water"), L.TOP)
	line(Vector2(x0 + 0.18, wl), Vector2(x1 - 0.18, wl), 0.04, col("water_l"), L.EDGE)
	rect((x0 + x1) * 0.5 - 0.28, (x0 + x1) * 0.5 + 0.28, y1, y1 + 0.38, col("pump"), L.BODY)


## e7 plant: a chiller, a duct with a fan box, a pump pair, a pressure tank.
func _plant(x0: float, x1: float, zb: float, _s: int) -> void:
	var w: float = x1 - x0
	if hits(x0, x1, zb, zb + 2.6, 0.0):
		return
	rect(x0 + 0.15, x0 + w * 0.42, zb, zb + 1.3, col("chiller"), L.BODY)
	for i in 5:
		rect(x0 + 0.28 + float(i) * w * 0.065, x0 + 0.36 + float(i) * w * 0.065, zb + 0.25, zb + 1.05, col("chiller_fin"), L.DETAIL)
	rect(x0 + 0.08, x1 - 0.08, zb + 1.95, zb + 2.35, col("duct"), L.BODY)
	var xx: float = x0 + 0.4
	while xx < x1 - 0.15:
		line(Vector2(xx, zb + 1.95), Vector2(xx, zb + 2.35), 0.03, col("duct_l"), L.DETAIL)
		xx += 0.72
	rect(x0 + w * 0.55, x0 + w * 0.8, zb + 1.6, zb + 2.6, col("fanbox"), L.DETAIL)
	circle(x0 + w * 0.675, zb + 2.1, 0.34, col("fan_ring" if cfg.zr_e_stage_sec_cols.has("fan_ring") else "fanbox"), L.TOP, 16)
	circle(x0 + w * 0.675, zb + 2.1, 0.28, col("fan"), L.EDGE, 16)
	for k in 2:
		var px: float = x0 + w * 0.5 + float(k) * 0.72
		rect(px, px + 0.48, zb, zb + 0.4, col("pump"), L.BODY)
		circle(px + 0.24, zb + 0.6, 0.21, col("pump"), L.BODY, 12)
	rect(x1 - 0.9, x1 - 0.2, zb, zb + 1.5, col("ptank"), L.BODY)
	line(Vector2(x0 + w * 0.5, zb + 0.8), Vector2(x1 - 0.9, zb + 0.8), 0.05, col("cable_b"), L.DETAIL)


## e7 pump room: three pumps, their risers and the header.
func _pump_room(x0: float, x1: float, y0: float, y1: float) -> void:
	_shell(x0, x1, y0, y1, "conc")
	var a: float = x0 + WALL_T
	var b: float = x1 - WALL_T
	var zb: float = y0 + WALL_T
	var zt: float = y1 - WALL_T
	if hits(a, b, zb, zt, 0.0):
		return
	var step: float = (b - a) / 3.0
	for i in 3:
		var px: float = a + step * (float(i) + 0.2)
		rect(px, px + step * 0.55, zb, zb + 0.65, col("pump"), L.BODY)
		circle(px + step * 0.275, zb + 0.98, 0.32, col("pump_l"), L.BODY, 16)
		circle(px + step * 0.275, zb + 0.98, 0.26, col("pump"), L.DETAIL, 16)
		line(Vector2(px + step * 0.275, zb + 1.3), Vector2(px + step * 0.275, zt - 0.3), 0.1, col("pump_l"), L.DETAIL)
	line(Vector2(a, zt - 0.3), Vector2(b, zt - 0.3), 0.13, col("pump_l"), L.TOP)


## e7 valve chamber: a valve wheel on a pipe run, a vent riser with its louvres.
func _valves(x0: float, x1: float, y0: float, y1: float) -> void:
	_shell(x0, x1, y0, y1, "conc")
	var a: float = x0 + WALL_T
	var b: float = x1 - WALL_T
	var zb: float = y0 + WALL_T
	var zt: float = y1 - WALL_T
	if hits(a, b, zb, zt, 0.0):
		return
	var ym: float = zb + (zt - zb) * 0.4
	line(Vector2(a, ym), Vector2(b, ym), 0.24, col("pipe_c"), L.BODY)
	for vx: float in [a + (b - a) * 0.3, a + (b - a) * 0.62]:
		circle(vx, ym, 0.48, col("cable_b"), L.DETAIL, 20)
		circle(vx, ym, 0.4, col("fan"), L.TOP, 20)
		for t in 6:
			var ang: float = TAU * float(t) / 6.0
			line(Vector2(vx, ym), Vector2(vx + 0.4 * cos(ang), ym + 0.4 * sin(ang)), 0.04, col("cable_b"), L.EDGE)
	rect(b - 0.9, b - 0.15, ym + 0.5, zt, col("rib"), L.BODY)
	var yy: float = ym + 0.65
	while yy < zt - 0.1:
		line(Vector2(b - 0.9, yy), Vector2(b - 0.15, yy), 0.035, col("bracket"), L.DETAIL)
		yy += 0.26


## A cut-off room under grade: a plain built wall (e7's closed utility vault: panels, a steel service door, conduit, a box).
func _built_wall(x0: float, x1: float, y0: float, y1: float) -> void:
	rect_cut(x0, x1, y0, y1, col("conc"), L.WALL)
	var a: float = x0 + WALL_T
	var b: float = x1 - WALL_T
	var zb: float = y0 + WALL_T
	var zt: float = y1 - WALL_T
	rect(a, b, zb, zt, col("wall_panel"), L.CAV)
	var s: int = int(x0 * 41.0) ^ int(y0 * 29.0)
	var pitch: float = lerpf(0.8, 1.5, h(s, 101))
	var xx: float = a + pitch
	while xx < b:
		line(Vector2(xx, zb), Vector2(xx, zt), 0.03, col("wall_line"), L.BODY)
		xx += pitch
	line(Vector2(a, zb + 1.9), Vector2(b, zb + 1.9), 0.03, col("wall_line"), L.BODY)
	var dx: float = a + (b - a - 1.1) * lerpf(0.1, 0.9, h(s, 102))
	if h(s, 103) < 0.6:
		# a vent grille
		var gx0: float = a + (b - a) * (0.75 if dx < a + (b - a) * 0.5 else 0.1)
		rect(gx0, gx0 + 0.9, zt - 1.6, zt - 1.0, col("door_top"), L.DETAIL)
		var gy: float = zt - 1.55
		while gy < zt - 1.05:
			line(Vector2(gx0 + 0.06, gy), Vector2(gx0 + 0.84, gy), 0.03, col("bracket"), L.TOP)
			gy += 0.1
	rect(dx, dx + 1.1, zb, zb + 1.9, col("door_steel"), L.DETAIL)
	rect(dx, dx + 1.1, zb + 1.82, zb + 1.9, col("door_top"), L.TOP)
	rect(dx + 0.86, dx + 0.98, zb + 0.85, zb + 1.0, col("knob"), L.TOP)
	rect(dx + 0.3, dx + 0.8, zb + 1.35, zb + 1.6, col("cable_b"), L.TOP)
	for i in 3:
		line(Vector2(a, zt - 0.4 - float(i) * 0.17), Vector2(b, zt - 0.4 - float(i) * 0.17), 0.06, col(["cable_a", "cable_b", "cable_c"][i]), L.DETAIL)
	rect(b - 1.2, b - 0.4, zt - 1.7, zt - 1.0, col("junction"), L.DETAIL)
	line(Vector2(b - 0.8, zt - 1.0), Vector2(b - 0.8, zt - 0.4), 0.05, col("cable_c"), L.TOP)


## The sewer main (brick ring, water in the invert) or METRO LINE 1 (concrete ring, track bed, the train end-on) cut across,
## with e7's ribbed segmental lining; a gallery stack beside it in the cell's rest.
func _bore_ring(x0: float, x1: float, y0: float, y1: float, mat: String, water: bool, train: bool) -> void:
	var hh: float = y1 - y0
	var r: float = minf(hh * 0.43, (x1 - x0) * 0.36)
	var cx: float = x0 + r + 0.45
	var cy: float = (y0 + y1) * 0.5
	if hits(cx - r - 0.5, cx + r + 0.5, cy - r - 0.5, cy + r + 0.5, 0.0):
		_basement(x0, x1, y0, y1, "conc")
		return
	var rw: float = r * 0.2
	ring(cx, cy, r, r + rw, col("brick" if mat == "brick" else "conc"), L.WALL, 36)
	circle(cx, cy, r, col("bore"), L.CAV, 36)
	if water:
		var pts := PackedVector2Array()
		for k in 17:
			var t: float = PI * 1.08 + PI * 0.84 * float(k) / 16.0
			pts.append(Vector2(cx + r * 0.97 * cos(t), cy + r * 0.97 * sin(t)))
		poly(pts, col("water"), L.BODY)
		line(pts[0], pts[pts.size() - 1], 0.04, col("water_l"), L.DETAIL)
	if train:
		rect(cx - r * 0.8, cx + r * 0.8, cy - r * 0.72, cy - r * 0.58, col("track"), L.BODY)
		poly(PackedVector2Array([Vector2(cx - r * 0.62, cy - r * 0.58), Vector2(cx + r * 0.62, cy - r * 0.58),
			Vector2(cx + r * 0.55, cy + r * 0.5), Vector2(cx, cy + r * 0.66), Vector2(cx - r * 0.55, cy + r * 0.5)]), col("train"), L.DETAIL)
		rect(cx - r * 0.42, cx + r * 0.42, cy + r * 0.05, cy + r * 0.32, adj(col("train_win"), cfg.zr_e_stage_train_k * 2.0), L.TOP)
	# e7 ribbed lining: ribs, bolts, the inner and outer rings
	for k in 16:
		var t2: float = TAU * float(k) / 16.0
		line(Vector2(cx + r * cos(t2), cy + r * sin(t2)), Vector2(cx + (r + rw) * cos(t2), cy + (r + rw) * sin(t2)), 0.06, col("rib"), L.DETAIL)
		circle(cx + (r + rw * 0.5) * cos(t2 + 0.1), cy + (r + rw * 0.5) * sin(t2 + 0.1), 0.045, col("bolt"), L.TOP, 6)
	ring(cx, cy, r, r + 0.04, col("ring_in"), L.TOP, 36)
	ring(cx, cy, r + rw - 0.05, r + rw - 0.01, col("pipe_c"), L.TOP, 36)
	var gx0: float = cx + r + rw + 0.25
	if x1 - gx0 > 1.4:
		var ym: float = (y0 + y1) * 0.5
		_gallery(gx0, x1, y0, ym, 2, int(cx * 10.0))
		_gallery(gx0, x1, ym, y1, 3, int(cx * 10.0) + 1)


## An undercity tunnel along the street: a bored tube band (lining top and bottom with rib joints, the invert, a lamp line).
func _tunnel(x0: float, x1: float, y0: float, y1: float) -> void:
	var lt: float = 0.42
	var t0: float = y0 + 0.5
	var t1: float = y1 - 0.5
	rect_cut(x0, x1, t0 - lt, t1 + lt, col("conc"), L.WALL)
	if hits(x0, x1, t0, t1, 0.0):
		return
	rect(x0, x1, t0, t1, col("bore"), L.CAV)
	var xx: float = x0
	while xx < x1:
		for yy: float in [t0 - lt, t1]:
			line(Vector2(xx, yy), Vector2(xx, yy + lt), 0.06, col("conc_d"), L.DETAIL)
		xx += 0.9
	rect(x0, x1, t0, t0 + 0.3, col("track"), L.BODY)
	line(Vector2(x0, t0 + 0.34), Vector2(x1, t0 + 0.34), 0.05, col("ring_in"), L.DETAIL)
	line(Vector2(x0, t1 - 0.25), Vector2(x1, t1 - 0.25), 0.05, adj(col("lamp"), 0.55), L.DETAIL)


## e6 conduit run under the band rows, with its brackets.
func _conduit(x0: float, x1: float) -> void:
	var y: float = _band(-2).x - 0.35
	for i in 4:
		var c: Color = col(["cable_a", "cable_b", "cable_c", "pipe_d"][int(h(i, 61) * 4.0) % 4])
		_cut_polyline(PackedVector2Array([Vector2(x0, y - float(i) * 0.13), Vector2(x1, y - float(i) * 0.13)]), 0.05, c, L.BODY)
	var xx: float = x0 + 0.4
	while xx < x1:
		if not hits(xx, xx + 0.1, y - 0.5, y + 0.1, 0.0):
			rect(xx, xx + 0.09, y - 0.5, y + 0.08, col("bracket"), L.DETAIL)
		xx += 1.6


## e6 METRO LINE 2 along the bottom: the lining, the tiled station wall and lamp line, the platform with figures and
## benches, a train of cars cut open at zr_e_stage_train_k light, seats, poles and riders.
func _metro2(x0: float, x1: float) -> void:
	var m: Vector2 = cfg.zr_e_stage_metro2_m
	var z1: float = -m.x
	var z0: float = -m.y
	var lt: float = 0.36
	rect_cut(x0, x1, z0 - lt, z1 + lt, col("conc"), L.WALL)
	var xx: float = x0
	while xx < x1:
		for yy: float in [z0 - lt, z1]:
			if not hits(xx, xx + 0.05, yy, yy + lt, 0.0):
				line(Vector2(xx, yy), Vector2(xx, yy + lt), 0.06, col("conc_d"), L.DETAIL)
		xx += 0.95
	rect_cut(x0, x1, z0, z1, col("tile"), L.CAV)
	var yy2: float = z0 + 1.0
	while yy2 < z1:
		_cut_polyline(PackedVector2Array([Vector2(x0, yy2), Vector2(x1, yy2)]), 0.025, col("tile_l"), L.BODY)
		yy2 += 0.32
	_cut_polyline(PackedVector2Array([Vector2(x0, z1 - 0.32), Vector2(x1, z1 - 0.32)]), 0.16, col("lamp"), L.DETAIL)
	rect_cut(x0, x1, z0, z0 + 0.95, col("platform"), L.BODY)
	_cut_polyline(PackedVector2Array([Vector2(x0, z0 + 0.92), Vector2(x1, z0 + 0.92)]), 0.08, col("edge_strip"), L.DETAIL)
	# cars along the platform, a platform stretch with riders between trains
	var car_l: float = cfg.zr_e_stage_col_m * 1.8
	var bz0: float = z0 + 0.95
	var bz1: float = z1 - 0.55
	var x: float = x0 + 1.0
	var i: int = 0
	var tk: float = cfg.zr_e_stage_train_k
	while x + car_l < x1:
		if h(i, 71) < 0.22:
			# a platform stretch: columns, a bench, riders
			for f in 3:
				var fx: float = x + car_l * (0.2 + 0.3 * float(f))
				_figure(fx, bz0, lerpf(1.35, 1.6, h(i, 72, f)), adj(col("figure"), 0.8))
			rect(x + car_l * 0.05, x + car_l * 0.05 + 1.4, bz0, bz0 + 0.36, col("bench"), L.DETAIL)
			rect(x + car_l * 0.92, x + car_l * 0.92 + 0.36, bz0, bz1, col("column"), L.DETAIL)
		else:
			var cx0: float = x
			var cx1: float = x + car_l - 0.5
			if not hits(cx0, cx1, bz0, bz1 + 0.3, 0.0):
				rect(cx0, cx1, bz0, bz1, col("car_body"), L.DETAIL)
				poly(PackedVector2Array([Vector2(cx0 + 0.3, bz1), Vector2(cx1 - 0.3, bz1), Vector2(cx1 - 0.8, bz1 + 0.28),
					Vector2(cx0 + 0.8, bz1 + 0.28)]), col("car_roof"), L.DETAIL)
				var ix0: float = cx0 + 0.28
				var ix1: float = cx1 - 0.28
				var iz0: float = bz0 + 0.25
				var iz1: float = bz1 - 0.25
				rect(ix0, ix1, iz0, iz1, adj(col("car_in_b"), tk), L.TOP, adj(col("car_in_t"), tk))
				var sx: float = ix0 + 0.45
				while sx < ix1 - 0.6:
					rect(sx, sx + 0.62, iz0, iz0 + 0.4, col("seat"), L.EDGE)
					rect(sx + 0.48, sx + 0.62, iz0 + 0.4, iz0 + 0.85, col("seat"), L.EDGE)
					sx += 0.9
				var px: float = ix0 + 1.6
				while px < ix1:
					line(Vector2(px, iz0), Vector2(px, iz1), 0.04, adj(col("pole"), maxf(tk, 0.6)), L.EDGE)
					px += 2.4
				for f2 in 3:
					_figure(lerpf(ix0 + 0.4, ix1 - 0.4, h(i, 73, f2)), iz0, lerpf(1.1, 1.4, h(i, 74, f2)), col("wheel"), L.EDGE)
				line(Vector2(cx0, bz0 + 0.16), Vector2(cx1, bz0 + 0.16), 0.05, col("sign_cyan"), L.EDGE)
		x += car_l
		i += 1


## A rider's silhouette standing on `y` (e5 figure, simplified): legs, body, head.
func _figure(x: float, y: float, hgt: float, c: Color, layer: int = L.DETAIL) -> void:
	rect(x - hgt * 0.07, x - hgt * 0.01, y, y + hgt * 0.45, c, layer)
	rect(x + hgt * 0.01, x + hgt * 0.07, y, y + hgt * 0.45, c, layer)
	rect(x - hgt * 0.11, x + hgt * 0.11, y + hgt * 0.43, y + hgt * 0.82, c, layer)
	circle(x, y + hgt * 0.9, hgt * 0.085, c, layer, 10)


## A stair shaft at x between levels y0 and y1 (the links run along floors and stairs): a dark shaft with flights.
func _stair(x: float, y0: float, y1: float, wall: Color = Color(0, 0, 0, 0)) -> void:
	var lo: float = minf(y0, y1)
	var hi: float = maxf(y0, y1)
	var w: float = cfg.zr_e_stage_col_m - cfg.zr_e_stage_room_m.x - 0.2
	if wall.a > 0.0:
		# E12 round 7: the building's stair core (not scaffolding): its wall in the building's tone round the shaft, the
		# flights seen through a slot, a landing slab at every storey
		var cw2: float = w * CORE_K
		rect(x - cw2 * 0.5, x + cw2 * 0.5, lo - CORE_PAD_M, hi + CORE_PAD_M, wall, L.DETAIL)
		var sw: float = w * CORE_SLOT_K
		rect(x - sw * 0.5, x + sw * 0.5, lo, hi, col("stair"), L.TOP)
		var ly: float = lo
		while ly < hi:
			rect(x - cw2 * 0.5, x + cw2 * 0.5, ly - CORE_SLAB_M, ly, adj(wall, CORE_SLAB_K), L.EDGE)
			ly += cfg.zr_e_stage_up_pitch_m
		w = sw
	else:
		rect(x - w * 0.5 - EDGE_W, x + w * 0.5 + EDGE_W, lo - EDGE_W, hi + EDGE_W, _edge, L.DETAIL)
		rect(x - w * 0.5, x + w * 0.5, lo, hi, col("stair"), L.TOP)
	var fl: float = 0.9
	var y: float = lo
	var left := true
	while y < hi - 0.05:
		var y2: float = minf(y + fl, hi)
		var a := Vector2(x - w * 0.42 if left else x + w * 0.42, y)
		var b := Vector2(x + w * 0.42 if left else x - w * 0.42, y2)
		var n: int = 5
		for k in n:
			var p0: Vector2 = a.lerp(b, float(k) / float(n))
			var p1: Vector2 = a.lerp(b, float(k + 1) / float(n))
			line(p0, Vector2(p1.x, p0.y), 0.04, col("stair_nose"), L.EDGE)
			line(Vector2(p1.x, p0.y), p1, 0.04, col("stair_nose"), L.EDGE)
		y = y2
		left = not left


func _void_edges() -> void:
	var ew: float = cfg.zr_e_ug_edge_bu
	for r2: Rect2 in _voids:
		rect(r2.position.x - ew, r2.end.x + ew, r2.position.y - ew, r2.position.y, _edge, L.EDGE)
		rect(r2.position.x - ew, r2.end.x + ew, r2.end.y, r2.end.y + ew, _edge, L.EDGE)
		rect(r2.position.x - ew, r2.position.x, r2.position.y, r2.end.y, _edge, L.EDGE)
		rect(r2.end.x, r2.end.x + ew, r2.position.y, r2.end.y, _edge, L.EDGE)


func _grade_line(x0: float, x1: float) -> void:
	var ew: float = cfg.zr_e_ug_edge_bu
	rect(x0, x1, -ew, ew * 0.5, _edge, L.EDGE)
