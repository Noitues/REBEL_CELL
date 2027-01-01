class_name CityParcels
extends RefCounted
## PG4 (procgen S4, PROCGEN_REDESIGN 2.4, designer answers A-189): the parcels (lots) of every block of a city seed. Per block the
## perimeter strips along each face, parcels of drawn frontage (log-normal per land use, the last absorbing a short remainder),
## corners on the top / bottom strips, an optional tower ASSEMBLY (two or three consecutive parcels merged), the interior court,
## and the special cases: HQ precinct blocks are campus superblocks (1..3 parcels with a plaza ring, only there: PG2's `campus`),
## industrial / port blocks hold 1..3 yard parcels, informal blocks fill their court with further rings (lane grain). Pure data in
## world metres, flat arrays parallel by parcel; the parcels of block `b` are `first[b] .. first[b] + count_of[b] - 1`, ids
## (`pid`) run clockwise from the block's north-west corner (side 0 first, then 1, 2, 3, then inner rings), ties by that order.
##
## Draws: `CityDraw.make(city_seed, CITY_PARCELS_STREAM, ["block", block id, attempt])`; nothing advances another stream. Parcels whose
## home cell is not buildable (`keep`: the final raster says open ground only) or that overlap a Site's lot are dropped; the Site's
## own parcel is added (`site` = 1, the lot inset) and keeps its footprint: the building on it is the lot's own (builder), S5 draws
## none. Block sides: 0 top (TL to TR), 1 right, 2 bottom (BR to BL), 3 left (BL to TL).

const NONE := 255
const USE_OFFICE := 0
const USE_RETAIL := 1
const USE_RESIDENTIAL := 2
const USE_INDUSTRIAL := 3
## Blocks per worker chunk of `make` (the split follows the block count only: the merge is in chunk order).
const CHUNK_BLOCKS := 96
## BASE2a: a footprint within this share of a lot of a cleared lot's edge only touches it (parcels abut block edges that lie on lot lines).
const CLEAR_EDGE_EPS := 0.001
## COV1: two parcels sharing more than this area (m2) overlap (test_city_parcels' threshold).
const OVERLAP_M2 := 0.5

var city_seed: int = 0
var cfg: CityParcelsConfigData = null
## Per parcel: the block id, the id inside the block (perimeter order), the polygon (4 corners, metres, clockwise).
var block: PackedInt32Array = PackedInt32Array()
var pid: PackedInt32Array = PackedInt32Array()
var polys: Array[PackedVector2Array] = []
## Per parcel: the graph edge of its front face (-1 = none: an inner-ring parcel), that edge's street class (NONE = none), the block side.
var front_edge: PackedInt32Array = PackedInt32Array()
var front_class: PackedByteArray = PackedByteArray()
var side: PackedByteArray = PackedByteArray()
var frontage_m: PackedFloat32Array = PackedFloat32Array()
var depth_m: PackedFloat32Array = PackedFloat32Array()
## Per parcel flags: corner (two fronts), site (a Site's lot: fixed first, nothing merges into it), campus (HQ precinct), assembled
## (a merged tower site), ring (0 = on the street, 1+ = inner ring).
var corner: PackedByteArray = PackedByteArray()
var site: PackedByteArray = PackedByteArray()
var campus: PackedByteArray = PackedByteArray()
var assembled: PackedByteArray = PackedByteArray()
var ring: PackedByteArray = PackedByteArray()
## Per parcel: the use class (USE_*: office, retail, residential, industrial) after the block's mix, and the home cell (the zone map's
## cell index of the raster lot the parcel's centroid falls in, clamped into its block's cells).
var use: PackedByteArray = PackedByteArray()
var home: PackedInt32Array = PackedInt32Array()
## Per block: the first parcel index, the parcel count, and the interior court polygon (empty = none).
var first: PackedInt32Array = PackedInt32Array()
var count_of: PackedInt32Array = PackedInt32Array()
var court: Array[PackedVector2Array] = []

var _blocks: CityBlocks = null
var _zones: CityZoneMap = null
var _mpc: float = 1.0
var _keep: PackedByteArray = PackedByteArray()
var _sites: Dictionary = {}
## BASE2a: lots the raster clears for an elevated road or wall (lot -> true); a parcel whose footprint touches one is dropped.
var _clear: Dictionary = {}
## COV1 (designer 2026-11-23, coverage-first city): the corridor capsules instead of whole lots: Vector4(ax, ay, bx, by) segments in lots
## with their clearance radius (lots) in `_seg_r`, bucketed by lot in `_seg_at` (lot -> Array of segment indexes). A parcel whose
## footprint comes within a segment's radius is dropped; the rest of a corridor lot is built.
var _segs: PackedVector4Array = PackedVector4Array()
var _seg_r: PackedFloat32Array = PackedFloat32Array()
var _seg_at: Dictionary = {}
## COV1: the first parcel index of the strip pass being laid (its inner rings are checked against it).
var _pass_start: int = 0


## The parcels of `p_blocks`. `p_zones` gives the land use mix and the campus precincts; `keep` (per zone cell, 1 = buildable) drops
## parcels on cells the raster leaves open (an empty array keeps all); `sites` (lot -> true) are the Site lots; `clear` (lot -> true) the lots the
## corridor rule clears (an elevated road, rail or wall runs over them: no building may stand on or reach into one); `mpc` the metres per lot.
## COV1: `clear_segs` (CityA2Corridors.capsules: Array of [a: Vector2, b: Vector2, r: float], lots) clears by the corridor's own
## footprint instead: a parcel within `r` of a segment is dropped, the rest of the lot is built.
static func make(p_blocks: CityBlocks, p_zones: CityZoneMap, p_cfg: CityParcelsConfigData, p_seed: int, mpc: float,
		keep: PackedByteArray = PackedByteArray(), sites: Dictionary = {}, clear: Dictionary = {}, clear_segs: Array = []) -> CityParcels:
	var out := CityParcels.new()
	out.city_seed = p_seed
	out.cfg = p_cfg
	out._blocks = p_blocks
	out._zones = p_zones
	out._mpc = mpc
	out._keep = keep
	out._sites = sites
	out._clear = clear
	out._set_segs(clear_segs)
	out.first.resize(p_blocks.count())
	out.count_of.resize(p_blocks.count())
	out.court.resize(p_blocks.count())
	# Blocks are independent (each draws from its own keyed stream): chunks of blocks build into their own CityParcels on worker
	# threads and merge here in block order, so the result is the same with threads on or off.
	var spans := CityParallel.ranges(p_blocks.count(), CHUNK_BLOCKS)
	var parts: Array = CityParallel.map(spans.size(), func(ci: int) -> CityParcels:
		var w := CityParcels.new()
		w.city_seed = p_seed
		w.cfg = p_cfg
		w._blocks = p_blocks
		w._zones = p_zones
		w._mpc = mpc
		w._keep = keep
		w._sites = sites
		w._clear = clear
		w._segs = out._segs
		w._seg_r = out._seg_r
		w._seg_at = out._seg_at
		w.first.resize(p_blocks.count())
		w.count_of.resize(p_blocks.count())
		w.court.resize(p_blocks.count())
		for bi in range(spans[ci].x, spans[ci].y):
			w.first[bi] = w.block.size()
			w._block(bi)
			w.count_of[bi] = w.block.size() - w.first[bi]
		return w, &"city parcels")
	for ci in spans.size():
		var w: CityParcels = parts[ci]
		var base := out.block.size()
		for bi in range(spans[ci].x, spans[ci].y):
			out.first[bi] = base + w.first[bi]
			out.count_of[bi] = w.count_of[bi]
			out.court[bi] = w.court[bi]
		out.block.append_array(w.block)
		out.pid.append_array(w.pid)
		out.polys.append_array(w.polys)
		out.front_edge.append_array(w.front_edge)
		out.front_class.append_array(w.front_class)
		out.side.append_array(w.side)
		out.frontage_m.append_array(w.frontage_m)
		out.depth_m.append_array(w.depth_m)
		out.corner.append_array(w.corner)
		out.site.append_array(w.site)
		out.campus.append_array(w.campus)
		out.assembled.append_array(w.assembled)
		out.ring.append_array(w.ring)
		out.use.append_array(w.use)
		out.home.append_array(w.home)
	return out


func count() -> int:
	return block.size()


## The centroid of parcel `i`.
func centre_of(i: int) -> Vector2:
	var c := Vector2.ZERO
	for p in polys[i]:
		c += p
	return c / float(polys[i].size())


## The area (m2) of parcel `i`.
func area_of(i: int) -> float:
	return absf(_area(polys[i]))


## The index of the greatest of `us` (ties: the lowest index): the rule that picks the assembly start. -1 when empty.
static func pick_candidate(us: Array) -> int:
	return CityDraw.argmax(us)


## SHA-256 hex of the data (the determinism digest).
func digest() -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	for i in polys.size():
		CityDraw.feed(ctx, polys[i].to_byte_array())
	for arr: PackedByteArray in [side, corner, site, campus, assembled, ring, use, front_class]:
		CityDraw.feed(ctx, arr)
	for ia: PackedInt32Array in [block, pid, front_edge, home, first, count_of]:
		CityDraw.feed(ctx, ia.to_byte_array())
	CityDraw.feed(ctx, frontage_m.to_byte_array())
	CityDraw.feed(ctx, depth_m.to_byte_array())
	return ctx.finish().hex_encode()


# ---------------------------------------------------------------------------------------------------------------------------

func _block(bi: int) -> void:
	var poly := _blocks.polys[bi]
	var area := _blocks.area_m2[bi]
	if poly.size() != 4 or area < cfg.min_block_area_m2:
		return
	var land := _blocks.use_of(bi)
	var cells := _blocks.cells[bi]
	var n_cells := 0
	var n_keep := 0
	var n_campus := 0
	for j in range(cells.position.y, cells.end.y):
		for i in range(cells.position.x, cells.end.x):
			var k := _zones.index(i, j)
			if k < 0:
				continue
			n_cells += 1
			if _keep.is_empty() or _keep[k] == 1:
				n_keep += 1
			if _zones.campus[k] > 0:
				n_campus += 1
	if n_keep == 0:
		return
	var is_campus := n_campus * 2 >= n_cells and n_campus > 0
	var mix := _zones.use_mix_of(int(_blocks.land_use[bi]))
	var start := block.size()
	if is_campus:
		_superblock(bi, cfg.campus_parcels, cfg.campus_inset_m, true, land, mix)
	elif land == &"industrial" or land == &"port":
		_superblock(bi, cfg.industrial_parcels, cfg.yard_m, false, land, mix)
	else:
		_strips(bi, land, mix)
	_filter(bi, start)
	_sites_in(bi)


## The perimeter strips (and inner rings for a fill-court land use) of block `bi`.
func _strips(bi: int, land: StringName, mix: Vector4) -> void:
	var fr: Vector4 = cfg.frontage_m[land]
	var dep: Vector2 = cfg.depth_m[land]
	var fill := cfg.fill_court.has(String(land))
	var widen := 1.0
	for attempt in 8:
		var save_n := block.size()
		var dr := CityDraw.make(city_seed, RngStreams.CITY_PARCELS_STREAM, ["block", bi, attempt])
		var n := _strip_pass(bi, land, mix, fr, dep, widen, fill, dr)
		if n <= cfg.max_parcels_per_block or attempt == 7:
			return
		_truncate(save_n)
		widen *= 1.3


func _strip_pass(bi: int, land: StringName, mix: Vector4, fr: Vector4, dep: Vector2, widen: float, fill: bool, dr: CityDraw) -> int:
	_pass_start = block.size()
	var quad := _blocks.polys[bi]
	var pcs := PackedVector2Array(quad)
	var rings := 0
	var total := 0
	var assembly_done := false
	var base_court := PackedVector2Array()
	while rings < (6 if fill else 1):
		var res := _ring(bi, land, mix, fr, dep, widen, pcs, rings, dr, not assembly_done)
		total += int(res["n"])
		assembly_done = assembly_done or bool(res["assembled"])
		var inner: PackedVector2Array = res["court"]
		if rings == 0:
			base_court = inner
		if inner.is_empty() or not fill:
			break
		pcs = inner
		rings += 1
	court[bi] = base_court if not fill else PackedVector2Array()
	return total


## One ring of parcels round quad `q`: returns {"n", "assembled", "court" (the quad inside the ring, empty when none)}.
func _ring(bi: int, land: StringName, mix: Vector4, fr: Vector4, dep: Vector2, widen: float, q: PackedVector2Array, r: int,
		dr: CityDraw, may_assemble: bool) -> Dictionary:
	var w_avg := 0.5 * (q[0].distance_to(q[1]) + q[3].distance_to(q[2]))
	var h_avg := 0.5 * (q[0].distance_to(q[3]) + q[1].distance_to(q[2]))
	var short := minf(w_avg, h_avg)
	var d: Array[float] = []
	for s in 4:
		d.append(minf(lerpf(dep.x, dep.y, dr.u()), short * cfg.depth_max_share))
	# Opposite strips never cross: their depths fit the room between the two (skewed) sides.
	for pair in [[0, 2], [1, 3]]:
		var s0: int = pair[0]
		var s2: int = pair[1]
		var n0 := _inward(q, s0)
		var room := minf((q[(s0 + 3) % 4] - q[s0]).dot(n0), (q[(s0 + 2) % 4] - q[(s0 + 1) % 4]).dot(n0))
		var sum: float = d[s0] + d[s2]
		var cap := 2.0 * cfg.depth_max_share * maxf(room, 0.0)
		if sum > cap and sum > 0.0:
			d[s0] *= cap / sum
			d[s2] *= cap / sum
	var lens: Array[float] = []
	for s in 4:
		lens.append(q[s].distance_to(q[(s + 1) % 4]))
	var spans: Array = []
	spans.append([0.0, lens[0]])
	spans.append(_side_span(q, 1, d, lens[1]))
	spans.append([0.0, lens[2]])
	spans.append(_side_span(q, 3, d, lens[3]))
	var widths: Array = []
	for s in 4:
		var lo: float = spans[s][0]
		var hi: float = spans[s][1]
		var ws: Array = []
		if hi - lo >= cfg.min_side_m:
			var med := fr.x * widen
			var t := lo
			var firstw := true
			while t < hi - 0.001:
				var rem := hi - t
				var w := _frontage(dr, fr, widen)
				if firstw:
					w = maxf(w, _frontage(dr, fr, widen))
					firstw = false
				if rem - w < cfg.absorb_share * med:
					w = rem
				w = minf(w, rem)
				ws.append([t, t + w])
				t += w
		widths.append(ws)
	var was_assembled := false
	var asm_at := Vector2i(-1, -1)
	var asm_n := 0
	if may_assemble and r == 0 and dr.u() < float(cfg.assembly_k.get(land, 0.0)):
		var cand: Array[Vector2i] = []
		var us: Array[float] = []
		for s in 4:
			var ws: Array = widths[s]
			for i in range(ws.size() - 1):
				if float(ws[i][1]) - float(ws[i][0]) >= cfg.tower_frontage_min_m:
					cand.append(Vector2i(s, i))
					us.append(dr.u())
		var pick := pick_candidate(us)
		if pick >= 0:
			asm_at = cand[pick]
			asm_n = mini(dr.range_i(cfg.assembly_merge.x, cfg.assembly_merge.y), (widths[asm_at.x] as Array).size() - asm_at.y)
			var ws2: Array = widths[asm_at.x]
			var merged := [ws2[asm_at.y][0], ws2[asm_at.y + asm_n - 1][1]]
			var nw: Array = []
			for i in ws2.size():
				if i == asm_at.y:
					nw.append(merged)
				elif i < asm_at.y or i >= asm_at.y + asm_n:
					nw.append(ws2[i])
			widths[asm_at.x] = nw
			was_assembled = true
	var n := 0
	for s in 4:
		var a := (q[(s + 1) % 4] - q[s]) / maxf(lens[s], 0.001)
		var nrm := Vector2(-a.y, a.x)
		var ws: Array = widths[s]
		for i in ws.size():
			var t0: float = ws[i][0]
			var t1: float = ws[i][1]
			var pa := q[s] + a * t0
			var pb := q[s] + a * t1
			var poly := PackedVector2Array([pa, pb, pb + nrm * d[s], pa + nrm * d[s]])
			var edge := -1
			var cls := NONE
			if r == 0:
				var f := _face_at(bi, s, 0.5 * (t0 + t1) / maxf(lens[s], 0.001))
				edge = f.x
				cls = f.y
			var u := _use_of(dr, mix, land)
			if r > 0 and _overlaps_pass(poly):
				continue  # COV1: an inner ring of a skewed block reaches past its court into an outer parcel: the outer one keeps it
			var is_asm := was_assembled and s == asm_at.x and i == asm_at.y
			if is_asm:
				u = USE_OFFICE if mix.x > 0.0 else (USE_RESIDENTIAL if mix.z > 0.0 else u)
			_add(bi, poly, edge, cls, s, t1 - t0, d[s], (s == 0 or s == 2) and (i == 0 or i == ws.size() - 1) and r == 0, false, false, is_asm, r, u)
			n += 1
	var skew := 0.0
	for s in 4:
		skew = maxf(skew, absf((q[(s + 1) % 4] - q[s]).normalized().dot((q[(s + 2) % 4] - q[(s + 1) % 4]).normalized())))
	var inner := _inner_quad(q, d, cfg.ring_gap_m + dep.y * skew)
	if not inner.is_empty():
		var iw := 0.5 * (inner[0].distance_to(inner[1]) + inner[3].distance_to(inner[2]))
		var ih := 0.5 * (inner[0].distance_to(inner[3]) + inner[1].distance_to(inner[2]))
		if iw < 2.0 * cfg.min_side_m or ih < 2.0 * cfg.min_side_m:
			inner = PackedVector2Array()
	return {"n": n, "assembled": was_assembled, "court": inner}


## COV1: `poly` overlaps (more than OVERLAP_M2) a parcel this strip pass has already added to the block.
func _overlaps_pass(poly: PackedVector2Array) -> bool:
	for j in range(_pass_start, block.size()):
		var area := 0.0
		for p in Geometry2D.intersect_polygons(poly, polys[j]):
			area += absf(_area(p))
		if area > OVERLAP_M2:
			return true
	return false


## The inward unit normal of side `s` of quad `q`.
static func _inward(q: PackedVector2Array, s: int) -> Vector2:
	var a := (q[(s + 1) % 4] - q[s]).normalized()
	return Vector2(-a.y, a.x)


## The span [t0, t1] (m along side `s`, 1 or 3) of its parcels: they start where the top / bottom strips' inner boundaries leave room
## for the whole parcel rectangle (a skewed block side is not square to them), so no two parcels of a ring overlap.
func _side_span(q: PackedVector2Array, s: int, d: Array[float], length: float) -> Array:
	var a := (q[(s + 1) % 4] - q[s]).normalized()
	var nrm := _inward(q, s)
	var lo := 0.0
	var hi := length
	for strip in [0, 2]:
		var big_n := _inward(q, strip)
		var o := q[strip]
		var dd: float = d[strip]
		for off: Vector2 in [Vector2.ZERO, nrm * d[s]]:
			var slope := a.dot(big_n)
			if absf(slope) < 0.0001:
				continue
			var base := (q[s] + off - o).dot(big_n) - dd
			var t := -base / slope
			if slope > 0.0:
				lo = maxf(lo, t)
			else:
				hi = minf(hi, t)
	return [lo, maxf(lo, hi)]


## The quad inside the four strips of quad `q` (their inner boundaries, depths `d`); empty when the strips leave none.
static func _inner_quad(q: PackedVector2Array, d: Array[float], gap: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for c in 4:
		var s0 := (c + 3) % 4
		var s1 := c
		var n0 := _inward(q, s0)
		var n1 := _inward(q, s1)
		var a0 := (q[(s0 + 1) % 4] - q[s0]).normalized()
		var a1 := (q[(s1 + 1) % 4] - q[s1]).normalized()
		var p0 := q[s0] + n0 * (d[s0] + gap)
		var p1 := q[s1] + n1 * (d[s1] + gap)
		var hit: Variant = Geometry2D.line_intersects_line(p0, a0, p1, a1)
		if not hit is Vector2:  # not `== null`: an untyped comparison is not safe on several threads (FirstRun)
			return PackedVector2Array()
		pts.append(hit)
	var area := _area(pts)
	if area <= 0.0:
		return PackedVector2Array()
	return pts


## A campus (HQ precinct) or yard (industrial / port) block: `n` parcels side by side along the block's long axis, the quad inset.
func _superblock(bi: int, range_n: Vector2i, inset: float, is_campus: bool, land: StringName, mix: Vector4) -> void:
	var q := _blocks.polys[bi]
	var dr := CityDraw.make(city_seed, RngStreams.CITY_PARCELS_STREAM, ["block", bi, 0])
	var n := dr.range_i(range_n.x, range_n.y)
	var w := 0.5 * (q[0].distance_to(q[1]) + q[3].distance_to(q[2]))
	var h := 0.5 * (q[0].distance_to(q[3]) + q[1].distance_to(q[2]))
	var along_x := w >= h
	var span := (w if along_x else h) - 2.0 * inset
	var cross := (h if along_x else w) - 2.0 * inset
	if cross < cfg.min_side_m * 2.0 or span < cfg.min_side_m * 2.0 * float(n):
		n = 1
		if cross < cfg.min_side_m * 2.0 or span < cfg.min_side_m * 2.0:
			return
	var gap := inset if n > 1 else 0.0
	var each := (span - gap * float(n - 1)) / float(n)
	for i in n:
		var a0 := inset + float(i) * (each + gap)
		var a1 := a0 + each
		var b0 := inset
		var b1 := inset + cross
		var u0 := (a0 if along_x else b0) / maxf(w, 0.001)
		var u1 := (a1 if along_x else b1) / maxf(w, 0.001)
		var v0 := (b0 if along_x else a0) / maxf(h, 0.001)
		var v1 := (b1 if along_x else a1) / maxf(h, 0.001)
		var poly := PackedVector2Array([_uv(q, u0, v0), _uv(q, u1, v0), _uv(q, u1, v1), _uv(q, u0, v1)])
		var si := _longest_side(bi)
		var f := _face_at(bi, si, 0.5)
		var u := USE_OFFICE if is_campus else USE_INDUSTRIAL
		if not is_campus and mix.w <= 0.0:
			u = _use_of(dr, mix, land)
		_add(bi, poly, f.x, f.y, si, each if along_x else cross, cross if along_x else each, false, false, is_campus, false, 0, u)


func _add(bi: int, poly: PackedVector2Array, edge: int, cls: int, s: int, fr: float, dp: float, is_corner: bool, is_site: bool,
		is_campus: bool, is_asm: bool, r: int, u: int) -> void:
	block.append(bi)
	pid.append(block.size() - first[bi] - 1)
	polys.append(poly)
	front_edge.append(edge)
	front_class.append(cls)
	side.append(s)
	frontage_m.append(fr)
	depth_m.append(dp)
	corner.append(1 if is_corner else 0)
	site.append(1 if is_site else 0)
	campus.append(1 if is_campus else 0)
	assembled.append(1 if is_asm else 0)
	ring.append(r)
	use.append(u)
	home.append(-1)


## Drops the parcels of block `bi` from index `start` that stand on cells the raster does not build on or that overlap a Site's lot;
## sets the home cell of the rest and renumbers the ids.
func _filter(bi: int, start: int) -> void:
	var cells := _blocks.cells[bi]
	var keep_idx: Array[int] = []
	for i in range(start, block.size()):
		var c := centre_of(i)
		var hi := clampi(floori(c.x / _mpc), cells.position.x, cells.end.x - 1)
		var hj := clampi(floori(c.y / _mpc), cells.position.y, cells.end.y - 1)
		var k := _zones.index(hi, hj)
		if k < 0 or (not _keep.is_empty() and _keep[k] == 0):
			continue
		if _hits_site(polys[i]) or _hits_clear(polys[i]):
			continue
		home[i] = k
		keep_idx.append(i)
	if keep_idx.size() == block.size() - start:
		return
	var kept: Array[Dictionary] = []
	for i in keep_idx:
		kept.append(_row(i))
	_truncate(start)
	for row in kept:
		_push(row)
	for i in range(start, block.size()):
		pid[i] = i - first[bi]


func _hits_site(poly: PackedVector2Array) -> bool:
	if _sites.is_empty():
		return false
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p in poly:
		lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.y))
		hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.y))
	for j in range(floori(lo.y / _mpc), floori(hi.y / _mpc) + 1):
		for i in range(floori(lo.x / _mpc), floori(hi.x / _mpc) + 1):
			if _sites.has(Vector2i(i, j)):
				return true
	return false


## COV1: buckets the corridor capsules by the lots their clearance reaches.
func _set_segs(segs: Array) -> void:
	for sg: Array in segs:
		var a: Vector2 = sg[0]
		var b: Vector2 = sg[1]
		var r: float = sg[2]
		var si := _segs.size()
		_segs.append(Vector4(a.x, a.y, b.x, b.y))
		_seg_r.append(r)
		for j in range(floori(minf(a.y, b.y) - r), floori(maxf(a.y, b.y) + r) + 1):
			for i in range(floori(minf(a.x, b.x) - r), floori(maxf(a.x, b.x) + r) + 1):
				var l := Vector2i(i, j)
				if not _seg_at.has(l):
					_seg_at[l] = []
				(_seg_at[l] as Array).append(si)


## COV1: the footprint (metres) comes within a corridor capsule's radius: a segment crosses it, or an end of either lies within the radius.
func _hits_segs(poly: PackedVector2Array) -> bool:
	var q := PackedVector2Array()
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p in poly:
		var pl := p / _mpc
		q.append(pl)
		lo = lo.min(pl)
		hi = hi.max(pl)
	var seen := {}
	for j in range(floori(lo.y), floori(hi.y) + 1):
		for i in range(floori(lo.x), floori(hi.x) + 1):
			for si: int in _seg_at.get(Vector2i(i, j), []):
				if seen.has(si):
					continue
				seen[si] = true
				var sg := _segs[si]
				var a := Vector2(sg.x, sg.y)
				var b := Vector2(sg.z, sg.w)
				if seg_poly_dist(a, b, q) < _seg_r[si]:
					return true
	return false


## COV1: the distance (polygon units) from segment a-b to the convex or simple polygon `q`; 0 when they touch or the segment is inside.
static func seg_poly_dist(a: Vector2, b: Vector2, q: PackedVector2Array) -> float:
	if point_in_poly(a, q) or point_in_poly(b, q):
		return 0.0
	var best := INF
	for e in q.size():
		var c := q[e]
		var d := q[(e + 1) % q.size()]
		if segs_cross(a, b, c, d):
			return 0.0
		best = minf(best, a.distance_to(Geometry2D.get_closest_point_to_segment(a, c, d)))
		best = minf(best, b.distance_to(Geometry2D.get_closest_point_to_segment(b, c, d)))
		best = minf(best, c.distance_to(Geometry2D.get_closest_point_to_segment(c, a, b)))
	return best


## COV4: `p` lies inside polygon `q` (even-odd ray cast). Geometry2D.is_point_in_polygon triangulates, and on a snapped (parallelogram)
## footprint a few centimetres off square it answered true for a point 30 lots away (seed 1 lots (44, 55) and (-19, 62): the wall
## distance read 0, the corridor test and the parcel clip saw a hit that was not there).
static func point_in_poly(p: Vector2, q: PackedVector2Array) -> bool:
	var inside := false
	var n := q.size()
	var j := n - 1
	for i in n:
		var qi := q[i]
		var qj := q[j]
		if (qi.y > p.y) != (qj.y > p.y) and p.x < (qj.x - qi.x) * (p.y - qi.y) / (qj.y - qi.y) + qi.x:
			inside = not inside
		j = i
	return inside


## COV2: segments a-b and c-d share a point (orientation signs; touching counts). Geometry2D.segment_intersects_segment is not used:
## it reports false hits for a short segment far from a footprint edge (seed 1: a parcel at lot (-59, 17) "crossed" a deck segment at
## (-65, -6)), which made seg_poly_dist 0 for parcels nowhere near a corridor.
static func segs_cross(a: Vector2, b: Vector2, c: Vector2, d: Vector2) -> bool:
	var d1 := (b - a).cross(c - a)
	var d2 := (b - a).cross(d - a)
	var d3 := (d - c).cross(a - c)
	var d4 := (d - c).cross(b - c)
	if ((d1 > 0.0 and d2 < 0.0) or (d1 < 0.0 and d2 > 0.0)) and ((d3 > 0.0 and d4 < 0.0) or (d3 < 0.0 and d4 > 0.0)):
		return true
	return (d1 == 0.0 and _on_seg(a, b, c)) or (d2 == 0.0 and _on_seg(a, b, d)) or (d3 == 0.0 and _on_seg(c, d, a)) \
		or (d4 == 0.0 and _on_seg(c, d, b))


## COV2: `p` (collinear with a-b) lies within the segment's box.
static func _on_seg(a: Vector2, b: Vector2, p: Vector2) -> bool:
	return p.x >= minf(a.x, b.x) and p.x <= maxf(a.x, b.x) and p.y >= minf(a.y, b.y) and p.y <= maxf(a.y, b.y)


## BASE2a: the footprint reaches a lot of `_clear` (a corridor lot: a deck, rail or wall runs over it). A footprint that only touches the lot's edge does not.
## COV1: with corridor capsules set, their footprint test instead.
func _hits_clear(poly: PackedVector2Array) -> bool:
	if not _segs.is_empty():
		return _hits_segs(poly)
	if _clear.is_empty():
		return false
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p in poly:
		lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.y))
		hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.y))
	var eps := _mpc * CLEAR_EDGE_EPS
	for j in range(floori((lo.y + eps) / _mpc), floori((hi.y - eps) / _mpc) + 1):
		for i in range(floori((lo.x + eps) / _mpc), floori((hi.x - eps) / _mpc) + 1):
			if _clear.has(Vector2i(i, j)):
				return true
	return false


## The Site lots inside block `bi`: each is a fixed parcel (the lot inset), added after the drawn ones.
func _sites_in(bi: int) -> void:
	if _sites.is_empty():
		return
	var cells := _blocks.cells[bi]
	for j in range(cells.position.y, cells.end.y):
		for i in range(cells.position.x, cells.end.x):
			if not _sites.has(Vector2i(i, j)):
				continue
			var k := _zones.index(i, j)
			if k < 0:
				continue
			var lo := Vector2(float(i), float(j)) * _mpc + Vector2.ONE * cfg.site_inset_m
			var hi := Vector2(float(i + 1), float(j + 1)) * _mpc - Vector2.ONE * cfg.site_inset_m
			var poly := PackedVector2Array([lo, Vector2(hi.x, lo.y), hi, Vector2(lo.x, hi.y)])
			var c := (lo + hi) * 0.5
			var si := _nearest_side(bi, c)
			var f := _face_at(bi, si, 0.5)
			_add(bi, poly, f.x, f.y, si, hi.x - lo.x, hi.y - lo.y, false, true, false, false, 0, USE_OFFICE)
			home[block.size() - 1] = k


func _row(i: int) -> Dictionary:
	return {"poly": polys[i], "edge": front_edge[i], "cls": front_class[i], "side": side[i], "fr": frontage_m[i], "dp": depth_m[i],
		"corner": corner[i], "site": site[i], "campus": campus[i], "asm": assembled[i], "ring": ring[i], "use": use[i], "home": home[i],
		"block": block[i]}


func _push(row: Dictionary) -> void:
	block.append(int(row["block"]))
	pid.append(0)
	polys.append(row["poly"])
	front_edge.append(int(row["edge"]))
	front_class.append(int(row["cls"]))
	side.append(int(row["side"]))
	frontage_m.append(float(row["fr"]))
	depth_m.append(float(row["dp"]))
	corner.append(int(row["corner"]))
	site.append(int(row["site"]))
	campus.append(int(row["campus"]))
	assembled.append(int(row["asm"]))
	ring.append(int(row["ring"]))
	use.append(int(row["use"]))
	home.append(int(row["home"]))


func _truncate(n: int) -> void:
	for arr: Variant in [block, pid, front_edge, side, frontage_m, depth_m, corner, site, campus, assembled, ring, use, home, front_class]:
		arr.resize(n)
	polys.resize(n)


## One log-normal frontage draw (m): median x DetMath.exp_f(sigma z), clipped to the land use's band (scaled by `widen`).
func _frontage(dr: CityDraw, fr: Vector4, widen: float) -> float:
	return clampf(fr.x * widen * DetMath.exp_f(fr.w * dr.normal()), fr.y * widen, fr.z * widen)


## The use class of a parcel: one draw against the block's mix weights (office, retail, residential, industrial).
func _use_of(dr: CityDraw, mix: Vector4, _land: StringName) -> int:
	var tot := mix.x + mix.y + mix.z + mix.w
	if tot <= 0.0:
		return USE_RESIDENTIAL
	var x := dr.u() * tot
	if x < mix.x:
		return USE_OFFICE
	x -= mix.x
	if x < mix.y:
		return USE_RETAIL
	x -= mix.y
	if x < mix.z:
		return USE_RESIDENTIAL
	return USE_INDUSTRIAL


## The (edge id, class) of the face of block `bi`'s side `s` at fraction `f` along it; (-1, NONE) when it has none.
func _face_at(bi: int, s: int, f: float) -> Vector2i:
	var best := Vector2i(-1, NONE)
	for fc: Dictionary in _blocks.faces[bi]:
		if int(fc["side"]) != s:
			continue
		if best.x < 0:
			best = Vector2i(int(fc["edge"]), CityStreetsConfigData.CLASSES.find(fc["class"]))
		if f >= float(fc["f0"]) and f <= float(fc["f1"]):
			return Vector2i(int(fc["edge"]), CityStreetsConfigData.CLASSES.find(fc["class"]))
	return best


func _longest_side(bi: int) -> int:
	var q := _blocks.polys[bi]
	var best := 0
	var bl := -1.0
	for s in 4:
		var l := q[s].distance_to(q[(s + 1) % 4])
		if l > bl:
			bl = l
			best = s
	return best


func _nearest_side(bi: int, p: Vector2) -> int:
	var q := _blocks.polys[bi]
	var best := 0
	var bd := INF
	for s in 4:
		var m := (q[s] + q[(s + 1) % 4]) * 0.5
		var dd := p.distance_squared_to(m)
		if dd < bd:
			bd = dd
			best = s
	return best


## The bilinear point of quad `q` (TL, TR, BR, BL) at (u, v) in [0, 1].
static func _uv(q: PackedVector2Array, u: float, v: float) -> Vector2:
	return q[0] * ((1.0 - u) * (1.0 - v)) + q[1] * (u * (1.0 - v)) + q[2] * (u * v) + q[3] * ((1.0 - u) * v)


static func _area(p: PackedVector2Array) -> float:
	var a := 0.0
	for i in p.size():
		var j := (i + 1) % p.size()
		a += p[i].x * p[j].y - p[j].x * p[i].y
	return 0.5 * a
