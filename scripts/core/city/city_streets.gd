class_name CityStreets
extends RefCounted
## PG3 (procgen S2, PROCGEN_REDESIGN 2.2, designer answers A-189): the street graph and the blocks of a city seed, from the
## A2 roads, the PG2 zone map, the terrain and the water. Pure data, no Node, no global RNG: every draw is
## `ArtSeed.derive(city_seed, CITY_STREETS_STREAM, [...])` per region / per line / per block, so nothing advances another stream.
##
## Streets run along the CENTRES of raster cells (a cell is 60.6 m at plan 1:2; the A2 road cells are already such lines), so a
## street is a band of its `row_m` inside its cell and a block is the open ground between two lines, bounded by the lines'
## edges (a block of k open cells is (k + 1) x cell - row long: 109 m for one cell). Per region (A2 district x land use) a
## seeded block size in cells (`city_streets.tres`) sets the line period and phase; every Nth line is a collector / arterial,
## the region borders are collectors. Hygiene as CityA2Streets.tidy: dead-end sweeps, islands joined or dropped, a street to
## every Site. Blocks are the maximal rectangles of open cells; lanes (informal / old-core splits, alleys), shore bands and the
## industrial service loop are edges INSIDE block cells (not K_STREET in the derived raster, which keeps motorway / arterial /
## collector cells). The grid bearing is a bounded smooth warp of the nodes and polygons (rotation about the neighbourhood
## centre, ramped in from its edge so borders stay on the lattice and polygons stay simple). Ties break by cell index.

const NONE := 255
const MOTORWAY := 0
const ARTERIAL := 1
const COLLECTOR := 2
const LOCAL := 3
const LANE := 4
const SERVICE := 5
const STAIR := 6
const DIRS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
## Block side order: 0 top, 1 right, 2 bottom, 3 left.

var rect: Rect2i = Rect2i()
var city_seed: int = 0
var cfg: CityStreetsConfigData = null
var zones: CityZoneMap = null
## Metres per cell, and BU per metre.
var mpc: float = 1.0
var bu_per_m: float = 1.0
## Per cell: the street class index (NONE = no street); the mean ground slope; 1 = open for a block.
var cls: PackedByteArray = PackedByteArray()
var slope: PackedFloat32Array = PackedFloat32Array()
var open: PackedByteArray = PackedByteArray()
var graph: StreetGraph = null
var blocks: CityBlocks = null
## Local streets turned into stair streets by the slope limit, and islands dropped / joined by the hygiene sweeps.
var stairs: int = 0
var islands_dropped: int = 0
var islands_joined: int = 0

var _w: int = 0
var _h: int = 0
var _terrain: CityA2Terrain = null
var _cell_id: StringName = &""
var _key: PackedInt32Array = PackedInt32Array()
var _road: PackedByteArray = PackedByteArray()
var _regions: Dictionary = {}
var _node_of: PackedInt32Array = PackedInt32Array()
var _e_east: PackedInt32Array = PackedInt32Array()
var _e_south: PackedInt32Array = PackedInt32Array()
var _row_cell: PackedFloat32Array = PackedFloat32Array()
var _warp_w: PackedFloat32Array = PackedFloat32Array()
var _comp_of: PackedInt32Array = PackedInt32Array()
var _comps: Array = []
var _hc: PackedFloat64Array = PackedFloat64Array()
## DENSE6: the cells painted local by a narrowed collector line, and a scratch flag of the cell being painted.
var _banded: Array[int] = []
var _banded_line := false


## The streets and blocks of `p_zones`' city. `p_terrain` may be null (flat); `sites`: Vector2i lot -> true (a street reaches each).
static func make(p_zones: CityZoneMap, p_terrain: CityA2Terrain, p_cfg: CityStreetsConfigData, p_seed: int, cell_id: StringName,
		sites: Dictionary = {}) -> CityStreets:
	var s := CityStreets.new()
	s.rect = p_zones.rect
	s.city_seed = p_seed
	s.cfg = p_cfg
	s.zones = p_zones
	s._terrain = p_terrain
	s._cell_id = cell_id
	s._w = s.rect.size.x
	s._h = s.rect.size.y
	# PG5: the stack's own metre per lot (a building plot at plate scale); the zone map's rules keep plan metres
	s.mpc = p_cfg.scale.stack_m_per_lot()
	s.bu_per_m = p_cfg.scale.stack_bu_per_m()
	s._cells()
	s._paint()
	if p_cfg.collector_band_share > 0.0:
		s._restore_site_collectors(sites)
	if p_cfg.deck_frontage_clear:
		s._clear_deck_frontage(sites)
	if p_cfg.parallel_local_clear:
		s._clear_parallel_locals(sites)
	s._hygiene(sites)
	s._graph()
	s._blocks()
	s._warp()
	return s


## 1 on every cell that is a street of the network classes (motorway, arterial, collector): the derived lot raster's K_STREET.
func network_cells() -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(cls.size())
	for k in cls.size():
		out[k] = 1 if cls[k] < CityStreetsConfigData.NETWORK_CLASSES else 0
	return out


## The street class index of lot (i, j) (NONE outside / no street).
func class_at(i: int, j: int) -> int:
	if not rect.has_point(Vector2i(i, j)):
		return NONE
	return cls[(j - rect.position.y) * _w + (i - rect.position.x)]


## PG6: lot (i, j) is block ground: open for a block (`open`) with no street class (false outside the rect).
func block_cell(i: int, j: int) -> bool:
	if not rect.has_point(Vector2i(i, j)):
		return false
	var k := (j - rect.position.y) * _w + (i - rect.position.x)
	return open[k] == 1 and cls[k] == NONE


## SHA-256 hex of the graph, the blocks and the cell classes.
func digest() -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(cls)
	ctx.update(graph.digest().to_utf8_buffer())
	ctx.update(blocks.digest().to_utf8_buffer())
	return ctx.finish().hex_encode()


# ---- stage 0: per-cell facts -------------------------------------------------------------------------------------------

func _cells() -> void:
	var n := _w * _h
	var ras := zones.raster
	cls.resize(n)
	cls.fill(NONE)
	slope.resize(n)
	open.resize(n)
	_key.resize(n)
	_road.resize(n)
	var slopes := _terrain.lot_slopes(rect) if _terrain != null else PackedFloat64Array()
	var open_slope := cfg.open_slope
	var x0 := rect.position.x
	var y0 := rect.position.y
	for k in n:
		var cx := x0 + k % _w
		var cy := y0 + k / _w
		var ri := ras.index(cx, cy)
		var lu := int(zones.land_use[k])
		var rr := int(ras.road[ri])
		_road[k] = rr
		slope[k] = slopes[k] if _terrain != null else 0.0
		open[k] = 1 if (lu != CityZoneMap.WATER and lu != CityZoneMap.PARK and slope[k] <= open_slope and rr == 0) else 0
		var core := 1 if (lu == CityZoneMap.CBD and ras.terr_ids[ras.terr[ri]] == _cell_id) else 0
		_key[k] = (lu << 16) | (int(ras.district[ri]) << 1) | core


## A draw in [0, 1) from the street stream: (sub-seed keys..., draw index).
func _u(keys: Array, i: int) -> float:
	var st := ArtSeed.derive(city_seed, String(RngStreams.CITY_STREETS_STREAM), keys)
	for _d in i + 1:
		var r := ArtSeed.splitmix64(st)
		st = r[0]
		if _d == i:
			return ArtSeed.uniform(r[1])
	return 0.0


## The seeded line grid and bearing of a region key (A2 district x land use x old core): period and phase per axis.
func _region(key: int) -> Dictionary:
	if _regions.has(key):
		return _regions[key]
	var lu := key >> 16
	var use: StringName = CityZoneMap.LAND_USES[lu]
	var core := (key & 1) == 1
	var bc: Vector4i = cfg.block_cells.get(use, Vector4i(1, 1, 1, 1))
	var ks := ["region", key]
	var kl := bc.x + mini(int(_u(ks, 0) * float(bc.y - bc.x + 1)), bc.y - bc.x)
	var kq := bc.z + mini(int(_u(ks, 1) * float(bc.w - bc.z + 1)), bc.w - bc.z)
	var swap := _u(ks, 2) < 0.5
	var px := (kl if swap else kq) + 1
	var py := (kq if swap else kl) + 1
	var deg: Vector2 = cfg.old_core_deg if core else cfg.rotation_deg.get(use, Vector2.ZERO)
	var theta := lerpf(deg.x, deg.y, _u(ks, 5)) * (1.0 if _u(ks, 6) < 0.5 else -1.0)
	var r := {"px": px, "py": py, "ox": mini(int(_u(ks, 3) * float(px)), px - 1), "oy": mini(int(_u(ks, 4) * float(py)), py - 1),
		"theta": theta, "use": use, "core": core}
	_regions[key] = r
	return r


## The collector skeleton of A2 district index `di`: a seeded line period (cells) and phase per axis.
func _skeleton(di: int) -> Dictionary:
	var sk_key := -1 - di
	if _regions.has(sk_key):
		return _regions[sk_key]
	var ks := ["skeleton", di]
	var span := cfg.collector_cells.y - cfg.collector_cells.x + 1
	var sx := cfg.collector_cells.x + mini(int(_u(ks, 0) * float(span)), span - 1)
	var sy := cfg.collector_cells.x + mini(int(_u(ks, 1) * float(span)), span - 1)
	var r := {"sx": sx, "sy": sy, "ox": mini(int(_u(ks, 2) * float(sx)), sx - 1), "oy": mini(int(_u(ks, 3) * float(sy)), sy - 1)}
	_regions[sk_key] = r
	return r


func _skeleton_class(idx: int, di: int, axis: int) -> int:
	if posmod(idx, cfg.arterial_every) == 0:
		return ARTERIAL
	# DENSE6: a share of the collector lines run as narrow local streets (a band inside the block cells, not a whole lot).
	if cfg.collector_band_share > 0.0 and _u(["collector_band", di, axis, idx], 0) < cfg.collector_band_share:
		_banded_line = true
		return LOCAL
	return COLLECTOR


## The class index of A2 road rank `rr` (ring / motorway / truck -> motorway, arterial, collector).
func _a2_class(rr: int) -> int:
	var name: StringName = CityPlanA2.ROAD_CLASSES[clampi(rr - 1, 0, CityPlanA2.ROAD_CLASSES.size() - 1)]
	if cfg.elevated_a2.has(String(name)):
		return MOTORWAY
	return ARTERIAL if name == &"arterial" else COLLECTOR


func _at(i: int, j: int) -> int:
	return (j - rect.position.y) * _w + (i - rect.position.x)


func _in(i: int, j: int) -> bool:
	return rect.has_point(Vector2i(i, j))


# ---- stage 1: the street cells -----------------------------------------------------------------------------------------

func _paint() -> void:
	for k in _w * _h:
		var c := zones.cell_at(k)
		if _road[k] > 0:
			cls[k] = _a2_class(_road[k])
			continue
		if open[k] == 0:
			continue
		var reg := _region(_key[k])
		var best := NONE
		_banded_line = false
		var px: int = reg["px"]
		var py: int = reg["py"]
		# The region's own lines are local streets.
		if posmod(c.x - int(reg["ox"]), px) == 0 or posmod(c.y - int(reg["oy"]), py) == 0:
			best = LOCAL
		# The district's collector skeleton crosses every land use of it (straight runs).
		var di := (_key[k] >> 1) & 0x7FFF
		var sk := _skeleton(di)
		if posmod(c.x - int(sk["ox"]), int(sk["sx"])) == 0:
			best = mini(best, _skeleton_class(floori(float(c.x - int(sk["ox"])) / float(sk["sx"])), di, 0))
		if posmod(c.y - int(sk["oy"]), int(sk["sy"])) == 0:
			best = mini(best, _skeleton_class(floori(float(c.y - int(sk["oy"])) / float(sk["sy"])), di, 1))
		# A region border is one street (the lower key's cell) so two blocks never touch without a street between; a district
		# border is a collector.
		for d in DIRS:
			if not _in(c.x + d.x, c.y + d.y):
				continue
			var q := _at(c.x + d.x, c.y + d.y)
			if open[q] == 1 and _key[q] != _key[k] and _key[k] < _key[q]:
				best = mini(best, COLLECTOR if ((_key[q] >> 1) & 0x7FFF) != di else LOCAL)
		cls[k] = best
		if _banded_line and best == LOCAL:
			_banded.append(k)


## DENSE6: the narrowed collector cells within `deck_frontage_site_keep` cells of a Site go back to whole collector lots (the Site's
## street run keeps its storefront frontage, the plate-parity street pose).
func _restore_site_collectors(sites: Dictionary) -> void:
	var keep := {}
	for l: Vector2i in sites:
		for dj in range(-cfg.deck_frontage_site_keep, cfg.deck_frontage_site_keep + 1):
			for di in range(-cfg.deck_frontage_site_keep, cfg.deck_frontage_site_keep + 1):
				if _in(l.x + di, l.y + dj):
					keep[_at(l.x + di, l.y + dj)] = true
	for k in _banded:
		if keep.has(k):
			cls[k] = COLLECTOR


## DENSE4: drops the collector / local cells that run parallel beside a motorway-class cell (the deck's road lot): a cell with a
## motorway cell on one side of an axis and street cells on both flanks along the other axis. Skeleton arterials stay. The dropped
## cells open to block ground (`block_cell`). One pass on the painted cells (no cascade), in row order.
func _clear_deck_frontage(sites: Dictionary) -> void:
	var drop: Array[int] = []
	var keep := {}
	var site_list: Array = sites.keys()
	site_list.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y if a.y != b.y else a.x < b.x)
	for l: Vector2i in site_list:
		for dj in range(-cfg.deck_frontage_site_keep, cfg.deck_frontage_site_keep + 1):
			for di in range(-cfg.deck_frontage_site_keep, cfg.deck_frontage_site_keep + 1):
				if _in(l.x + di, l.y + dj):
					keep[_at(l.x + di, l.y + dj)] = true
	for k in _w * _h:
		var cl := cls[k]
		if _road[k] > 0 or (cl != COLLECTOR and cl != LOCAL) or keep.has(k):
			continue
		var c := zones.cell_at(k)
		for ax in 2:
			var along := Vector2i(1, 0) if ax == 0 else Vector2i(0, 1)
			var across := Vector2i(0, 1) if ax == 0 else Vector2i(1, 0)
			if not (_in(c.x + along.x, c.y + along.y) and _in(c.x - along.x, c.y - along.y)):
				continue
			if cls[_at(c.x + along.x, c.y + along.y)] == NONE or cls[_at(c.x - along.x, c.y - along.y)] == NONE:
				continue
			var beside := false
			for sg: int in [-1, 1]:
				var q: Vector2i = c + across * sg
				var far: Vector2i = c - across * sg
				if _in(q.x, q.y) and _road[_at(q.x, q.y)] > 0 and cls[_at(q.x, q.y)] == MOTORWAY and _in(far.x, far.y) and cls[_at(far.x, far.y)] != NONE:
					beside = true  # a second street line (the far side is a street too) beside the deck's own road lot
			if beside:
				drop.append(k)
				break
	for k in drop:
		cls[k] = NONE


## COV1: drops each local cell (no A2 road, not within `deck_frontage_site_keep` of a Site) with street cells on both flanks along an
## axis and a street cell on one side across it: the first of two parallel lines one cell apart (row order, in place, so the second
## line stays). The cell opens to block ground.
func _clear_parallel_locals(sites: Dictionary) -> void:
	var keep := {}
	for l: Vector2i in sites:
		for dj in range(-cfg.deck_frontage_site_keep, cfg.deck_frontage_site_keep + 1):
			for di in range(-cfg.deck_frontage_site_keep, cfg.deck_frontage_site_keep + 1):
				if _in(l.x + di, l.y + dj):
					keep[_at(l.x + di, l.y + dj)] = true
	for k in _w * _h:
		if _road[k] > 0 or cls[k] != LOCAL or keep.has(k):
			continue
		var c := zones.cell_at(k)
		for ax in 2:
			var along := Vector2i(1, 0) if ax == 0 else Vector2i(0, 1)
			var across := Vector2i(0, 1) if ax == 0 else Vector2i(1, 0)
			if not (_in(c.x + along.x, c.y + along.y) and _in(c.x - along.x, c.y - along.y)):
				continue
			if cls[_at(c.x + along.x, c.y + along.y)] == NONE or cls[_at(c.x - along.x, c.y - along.y)] == NONE:
				continue
			var beside := false
			for sg: int in [-1, 1]:
				var q: Vector2i = c + across * sg
				if _in(q.x, q.y) and cls[_at(q.x, q.y)] != NONE:
					var q1: Vector2i = q + along
					var q0: Vector2i = q - along
					# the neighbour is a parallel line, not a crossing street: its own flanks along the axis are streets too
					if _in(q1.x, q1.y) and _in(q0.x, q0.y) and cls[_at(q1.x, q1.y)] != NONE and cls[_at(q0.x, q0.y)] != NONE:
						beside = true
			if beside:
				cls[k] = NONE
				break


# ---- stage 2: hygiene --------------------------------------------------------------------------------------------------

func _street_nbrs(k: int) -> int:
	var c := zones.cell_at(k)
	var m := 0
	for d in DIRS:
		if _in(c.x + d.x, c.y + d.y) and cls[_at(c.x + d.x, c.y + d.y)] != NONE:
			m += 1
	return m


func _hygiene(sites: Dictionary) -> void:
	var protect := {}
	var site_list: Array = sites.keys()
	site_list.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y if a.y != b.y else a.x < b.x)
	for l: Vector2i in site_list:
		for dj in range(-cfg.site_reach, cfg.site_reach + 1):
			for di in range(-cfg.site_reach, cfg.site_reach + 1):
				if _in(l.x + di, l.y + dj):
					protect[_at(l.x + di, l.y + dj)] = true
	for _s in cfg.dead_end_sweeps:
		var drop: Array[int] = []
		for k in _w * _h:
			if cls[k] == LOCAL and not protect.has(k) and _street_nbrs(k) <= 1:
				drop.append(k)
		if drop.is_empty():
			break
		for k in drop:
			cls[k] = NONE
	_join_islands()
	# A street to every Site (the nearest street within the sweep reach; else a link carved to the network).
	for l: Vector2i in site_list:
		if not _in(l.x, l.y):
			continue
		var near := false
		for dj in range(-cfg.site_reach, cfg.site_reach + 1):
			for di in range(-cfg.site_reach, cfg.site_reach + 1):
				if _in(l.x + di, l.y + dj) and cls[_at(l.x + di, l.y + dj)] != NONE:
					near = true
		if not near and zones.land_use[_at(l.x, l.y)] != CityZoneMap.WATER:
			var path := _path_to_street([_at(l.x, l.y)], cfg.join_max_cells * 2, {})
			for k in path:
				if cls[k] == NONE:
					cls[k] = LOCAL


## Labels the 4-connected street components; the largest (ties: the first cell) is the network. Another component is joined
## by a carved local street of at most `join_max_cells` cells, else dropped.
func _join_islands() -> void:
	var n := _w * _h
	var label := PackedInt32Array()
	label.resize(n)
	label.fill(-1)
	var comps: Array = []
	for k0 in n:
		if cls[k0] == NONE or label[k0] >= 0:
			continue
		var cells: Array[int] = [k0]
		label[k0] = comps.size()
		var qi := 0
		while qi < cells.size():
			var c := zones.cell_at(cells[qi])
			qi += 1
			for d in DIRS:
				if _in(c.x + d.x, c.y + d.y):
					var q := _at(c.x + d.x, c.y + d.y)
					if cls[q] != NONE and label[q] < 0:
						label[q] = comps.size()
						cells.append(q)
		comps.append(cells)
	if comps.size() <= 1:
		return
	var main := 0
	for i in comps.size():
		if (comps[i] as Array).size() > (comps[main] as Array).size():
			main = i
	var in_main := {}
	for k: int in comps[main]:
		in_main[k] = true
	for i in comps.size():
		if i == main:
			continue
		var cells: Array = comps[i]
		var path := _path_to_street(cells, cfg.join_max_cells, in_main)
		if path.is_empty():
			for k: int in cells:
				cls[k] = NONE
			islands_dropped += 1
		else:
			for k in path:
				if cls[k] == NONE:
					cls[k] = LOCAL
			for k: int in cells:
				in_main[k] = true
			islands_joined += 1


## The shortest 4-connected carve (cells to turn into streets) from `src` cells to the nearest street cell of the set `target`
## (every street cell when empty) over land, at most `max_len` cells; [] when none.
func _path_to_street(src: Array, max_len: int, target: Dictionary) -> Array[int]:
	var parent := {}
	var frontier: Array[int] = []
	for k: int in src:
		parent[k] = -1
		frontier.append(k)
	var src_set := {}
	for k: int in src:
		src_set[k] = true
	for _step in max_len:
		var nxt: Array[int] = []
		for k in frontier:
			var c := zones.cell_at(k)
			for d in DIRS:
				if not _in(c.x + d.x, c.y + d.y):
					continue
				var q := _at(c.x + d.x, c.y + d.y)
				if parent.has(q):
					continue
				if cls[q] != NONE and not src_set.has(q) and (target.is_empty() or target.has(q)):
					var out: Array[int] = []
					var cur := k
					while cur != -1 and not src_set.has(cur):
						out.append(cur)
						cur = int(parent[cur])
					if out.is_empty():
						out.append(q)
					return out
				if cls[q] != NONE or zones.land_use[q] == CityZoneMap.WATER:
					continue
				parent[q] = k
				nxt.append(q)
		frontier = nxt
		if frontier.is_empty():
			break
	return []


# ---- stage 3: the graph ------------------------------------------------------------------------------------------------

## A hash in [0, 1) of three ints and the city seed (per-line right-of-way draw).
func _h3(a: int, b: int, c: int) -> float:
	return ArtSeed.uniform(ArtSeed.splitmix64(a * 73856093 + b * 19349663 + c * 83492791 + city_seed)[1])


func _row_of(cl: int, u: float) -> float:
	var r: Vector2 = cfg.row_m[CityStreetsConfigData.CLASSES[cl]]
	return lerpf(r.x, r.y, u)


func _node_pos(k: int) -> Vector2:
	var c := zones.cell_at(k)
	return (Vector2(c) + Vector2(0.5, 0.5)) * mpc


func _add_street_edge(a: int, b: int, vertical: bool) -> int:
	var cl := maxi(cls[a], cls[b])
	var u := 0.5
	if not (_road[a] > 0 and _road[b] > 0):
		var c := zones.cell_at(a)
		u = _h3(1 if vertical else 0, c.x if vertical else c.y, cl)
	var pa := _node_pos(a)
	var pb := _node_pos(b)
	var grade := 0.0
	if _terrain != null:
		var ca := zones.cell_at(a)
		var cb := zones.cell_at(b)
		grade = absf(_centre_height(a, ca) - _centre_height(b, cb)) / (mpc * bu_per_m)
		if cl == LOCAL and grade > cfg.local_slope_max:
			cl = STAIR
			stairs += 1
	var cname: StringName = CityStreetsConfigData.CLASSES[cl]
	var elev := _road[a] > 0 and _road[b] > 0 and _a2_class(_road[a]) == MOTORWAY and _a2_class(_road[b]) == MOTORWAY
	return graph.add_edge(_node_of[a], _node_of[b], cl, _row_of(cl, u), float(cfg.sidewalk_m[cname]), cfg.median_classes.has(String(cname)), elev, false, grade)


## The ground height at the centre of cell `k` (`c` its lot), made once per cell (NaN = not made yet).
func _centre_height(k: int, c: Vector2i) -> float:
	var v := _hc[k]
	if is_nan(v):
		v = _terrain.height_at(c.x + 0.5, c.y + 0.5)
		_hc[k] = v
	return v


func _graph() -> void:
	_hc.resize(_w * _h)
	_hc.fill(NAN)
	var n := _w * _h
	graph = StreetGraph.new()
	_node_of.resize(n)
	_node_of.fill(-1)
	_e_east.resize(n)
	_e_east.fill(-1)
	_e_south.resize(n)
	_e_south.fill(-1)
	_row_cell.resize(n)
	for k in n:
		if cls[k] != NONE:
			_node_of[k] = graph.add_node(_node_pos(k))
	for k in n:
		if cls[k] == NONE:
			continue
		var c := zones.cell_at(k)
		if c.x + 1 < rect.end.x and cls[k + 1] != NONE:
			_e_east[k] = _add_street_edge(k, k + 1, false)
		if c.y + 1 < rect.end.y and cls[k + _w] != NONE:
			_e_south[k] = _add_street_edge(k, k + _w, true)
	# A street cell's drawn width: the widest edge on it (blocks keep off it by half).
	for k in n:
		if cls[k] == NONE:
			continue
		var c := zones.cell_at(k)
		var r := 0.0
		for e: int in _incident(k, c):
			r = maxf(r, graph.row_m[e])
		_row_cell[k] = r


func _incident(k: int, c: Vector2i) -> Array[int]:
	var out: Array[int] = []
	if _e_east[k] >= 0:
		out.append(_e_east[k])
	if _e_south[k] >= 0:
		out.append(_e_south[k])
	if c.x > rect.position.x and _e_east[k - 1] >= 0:
		out.append(_e_east[k - 1])
	if c.y > rect.position.y and _e_south[k - _w] >= 0:
		out.append(_e_south[k - _w])
	return out


# ---- stage 4: the blocks -----------------------------------------------------------------------------------------------

func _blocks() -> void:
	var n := _w * _h
	var bid := PackedInt32Array()
	bid.resize(n)
	bid.fill(-1)
	var rects: Array[Rect2i] = []
	for k in n:
		if open[k] == 0 or cls[k] != NONE or bid[k] >= 0:
			continue
		var c := zones.cell_at(k)
		var x1 := c.x + 1
		while _free(x1, c.y, _key[k], bid):
			x1 += 1
		var y1 := c.y + 1
		while true:
			var ok := true
			for i in range(c.x, x1):
				if not _free(i, y1, _key[k], bid):
					ok = false
					break
			if not ok:
				break
			y1 += 1
		var r := Rect2i(c, Vector2i(x1 - c.x, y1 - c.y))
		for j in range(r.position.y, r.end.y):
			for i in range(r.position.x, r.end.x):
				bid[_at(i, j)] = rects.size()
		rects.append(r)
	var lane_nodes := {}
	var out: Array = []
	for bi in rects.size():
		var r := rects[bi]
		var blk := _rect_block(r, bi, bid, rects, lane_nodes)
		for piece: Dictionary in _split_block(blk):
			out.append(piece)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ca: Vector2 = a["centre"]
		var cb: Vector2 = b["centre"]
		if ca.y != cb.y:
			return ca.y < cb.y
		return ca.x < cb.x if ca.x != cb.x else int(a["seq"]) < int(b["seq"]))
	blocks = CityBlocks.new()
	for b: Dictionary in out:
		var l: float = b["l"]
		var t: float = b["t"]
		var rr: float = b["r"]
		var bb: float = b["b"]
		blocks.polys.append(PackedVector2Array([Vector2(l, t), Vector2(rr, t), Vector2(rr, bb), Vector2(l, bb)]))
		blocks.centroid.append(b["centre"])
		blocks.district.append(b["district"])
		blocks.land_use.append(b["use"])
		var fl: Array = []
		for f: Dictionary in b["faces"]:
			# f0 / f1: the run's extent as fractions along the polygon side (in the side's vertex order).
			var side: int = f["side"]
			var lo := (l if side % 2 == 0 else t)
			var span := ((rr - l) if side % 2 == 0 else (bb - t))
			var a := (float(f["t0"]) - lo) / span
			var c := (float(f["t1"]) - lo) / span
			if side >= 2:
				var tmp := 1.0 - c
				c = 1.0 - a
				a = tmp
			fl.append({"edge": f["edge"], "class": graph.class_of(f["edge"]), "side": side, "len_m": absf(float(f["t1"]) - float(f["t0"])),
				"f0": clampf(a, 0.0, 1.0), "f1": clampf(c, 0.0, 1.0)})
		blocks.faces.append(fl)
		blocks.area_m2.append((rr - l) * (bb - t))
		blocks.slope.append(b["slope"])
		blocks.bearing_deg.append(b["bearing"])
		blocks.cells.append(b["cells"])


func _free(i: int, j: int, key: int, bid: PackedInt32Array) -> bool:
	if not _in(i, j):
		return false
	var k := _at(i, j)
	return open[k] == 1 and cls[k] == NONE and bid[k] < 0 and _key[k] == key


## The block of cell rect `r`: its polygon in metres (sides at the street edges, or the cell edge on a shore / next block)
## and its faces (one per run of a side that meets the same edge).
func _rect_block(r: Rect2i, bi: int, bid: PackedInt32Array, rects: Array[Rect2i], lane_nodes: Dictionary) -> Dictionary:
	var k0 := _at(r.position.x, r.position.y)
	var lane_half := _row_of(LANE, 0.5) * 0.5
	var shore_half := _row_of(SERVICE, 0.5) * 0.5
	var sides: Array = []
	for side in 4:
		var units: Array[int] = []
		var coords: Array[Vector2i] = []
		for t in (r.size.x if side % 2 == 0 else r.size.y):
			var cx := r.position.x + t if side % 2 == 0 else (r.end.x if side == 1 else r.position.x - 1)
			var cy := (r.position.y - 1 if side == 0 else r.end.y) if side % 2 == 0 else r.position.y + t
			coords.append(Vector2i(cx, cy))
			units.append(_at(cx, cy) if _in(cx, cy) else -1)
		var all_street := true
		var row := 0.0
		var any_block := false
		for u in units:
			if u < 0 or cls[u] == NONE:
				all_street = false
				if u >= 0 and bid[u] >= 0:
					any_block = true
			else:
				row = maxf(row, _row_cell[u])
		var lo := Vector2(r.position) * mpc
		var hi := Vector2(r.end) * mpc
		var pos: float
		match side:
			0: pos = (lo.y - 0.5 * mpc + row * 0.5) if all_street else lo.y + (lane_half if any_block else shore_half)
			1: pos = (hi.x + 0.5 * mpc - row * 0.5) if all_street else hi.x - (lane_half if any_block else shore_half)
			2: pos = (hi.y + 0.5 * mpc - row * 0.5) if all_street else hi.y - (lane_half if any_block else shore_half)
			_: pos = (lo.x - 0.5 * mpc + row * 0.5) if all_street else lo.x + (lane_half if any_block else shore_half)
		sides.append({"pos": pos, "units": units, "coords": coords})
	var L: float = sides[3]["pos"]
	var R: float = sides[1]["pos"]
	var T: float = sides[0]["pos"]
	var B: float = sides[2]["pos"]
	var faces: Array = []
	for side in 4:
		var units: Array = sides[side]["units"]
		var coords: Array = sides[side]["coords"]
		var run_start := 0
		for t in units.size() + 1:
			var desc := _descr(units, coords, t, side, bid) if t < units.size() else -3
			var prev := _descr(units, coords, run_start, side, bid)
			if t < units.size() and t > run_start and desc == prev:
				continue
			if t > run_start:
				var base := (r.position.x if side % 2 == 0 else r.position.y)
				var t0 := float(base + run_start) * mpc
				var t1 := float(base + t) * mpc
				var e := _run_edge(prev, side, t0, t1, sides[side]["pos"], units[run_start], bid, rects, lane_nodes, [L, T, R, B])
				faces.append({"side": side, "t0": t0, "t1": t1, "edge": e})
			run_start = t
	var use := int(zones.land_use[k0])
	var sl := 0.0
	for j in range(r.position.y, r.end.y):
		for i in range(r.position.x, r.end.x):
			sl += slope[_at(i, j)]
	var reg := _region(_key[k0])
	return {"l": L, "t": T, "r": R, "b": B, "faces": faces, "use": use, "cells": r, "seq": bi, "centre": Vector2((L + R) * 0.5, (T + B) * 0.5),
		"district": zones.raster.district_id(r.position.x, r.position.y), "slope": sl / float(r.size.x * r.size.y),
		"bearing": float(reg["theta"]), "core": bool(reg["core"]), "key": _key[k0]}


## A run descriptor: >= 0 the neighbour street cell's parallel edge id; -1 a shore; -2 - n the next block n.
func _descr(units: Array, coords: Array, t: int, side: int, bid: PackedInt32Array) -> int:
	var u: int = units[t]
	if u < 0:
		return -1
	if cls[u] != NONE:
		return _parallel_edge(u, side)
	if bid[u] >= 0:
		return -2 - bid[u]
	return -1


func _parallel_edge(u: int, side: int) -> int:
	var c := zones.cell_at(u)
	var cand: Array[int] = []
	if side % 2 == 0:
		cand = [_e_east[u], _e_east[u - 1] if c.x > rect.position.x else -1]
	else:
		cand = [_e_south[u], _e_south[u - _w] if c.y > rect.position.y else -1]
	for e in cand:
		if e >= 0:
			return e
	var inc := _incident(u, c)
	var best := -1
	for e in inc:
		if best < 0 or graph.edge_class[e] < graph.edge_class[best] or (graph.edge_class[e] == graph.edge_class[best] and e < best):
			best = e
	if best >= 0:
		return best
	return -1


## The edge of a run: a street cell's edge, a new shore (service) edge along the run, or the lane edge shared with the next block.
func _run_edge(desc: int, side: int, t0: float, t1: float, pos: float, unit: int, bid: PackedInt32Array, rects: Array[Rect2i],
		lane_nodes: Dictionary, box: Array) -> int:
	if desc >= 0:
		return desc
	var a: Vector2
	var b: Vector2
	var cl := SERVICE
	var key := ""
	if desc <= -2:
		cl = LANE
		# The shared boundary runs on the cell edge: one lane edge per (axis, boundary, run) whichever block makes it first.
		key = "%d|%d|%d|%d" % [side % 2, roundi(pos / mpc), roundi(t0), roundi(t1)]
		if lane_nodes.has(key):
			return lane_nodes[key]
	if side % 2 == 0:
		a = Vector2(t0, pos)
		b = Vector2(t1, pos)
	else:
		a = Vector2(pos, t0)
		b = Vector2(pos, t1)
	var cname: StringName = CityStreetsConfigData.CLASSES[cl]
	var e := graph.add_edge(graph.add_node(a), graph.add_node(b), cl, _row_of(cl, _h3(side % 2, roundi(pos), roundi(t0))), float(cfg.sidewalk_m[cname]), false, false)
	if key != "":
		lane_nodes[key] = e
	return e


## Splits a block by its land use: lane splits (informal, old core), the alley, and the industrial service loop.
func _split_block(blk: Dictionary) -> Array:
	var use: StringName = CityZoneMap.LAND_USES[int(blk["use"])]
	var cell: Rect2i = blk["cells"]
	var ks := ["block", cell.position.x, cell.position.y]
	var pieces: Array = [blk]
	var splits := int(cfg.lane_split_uses.get(use, 0))
	if bool(blk["core"]):
		splits = maxi(splits, cfg.old_core_splits)
	var di := 0
	for s in splits:
		var nxt: Array = []
		for p: Dictionary in pieces:
			var w := float(p["r"]) - float(p["l"])
			var h := float(p["b"]) - float(p["t"])
			var vertical := (w >= h) if splits == 1 else (s == 0)
			if splits == 1 and _u(ks, di) < 0.25:
				vertical = not vertical
			di += 1
			for q: Dictionary in _cut(p, vertical, _u(ks, 10 + s)):
				nxt.append(q)
		pieces = nxt
	if cfg.alley_uses.has(String(use)) and splits == 0:
		var short_m := minf(float(blk["r"]) - float(blk["l"]), float(blk["b"]) - float(blk["t"]))
		if short_m > cfg.alley_min_depth_m and _u(ks, 20) < cfg.alley_share:
			var vertical := (float(blk["r"]) - float(blk["l"])) < (float(blk["b"]) - float(blk["t"]))
			pieces = _cut(blk, not vertical, _u(ks, 21))
	if cfg.service_loop_uses.has(String(use)):
		var ins := cfg.service_inset_m
		var l := float(blk["l"]) + ins
		var t := float(blk["t"]) + ins
		var rr := float(blk["r"]) - ins
		var bb := float(blk["b"]) - ins
		if rr > l and bb > t:
			var ids: Array[int] = [graph.add_node(Vector2(l, t)), graph.add_node(Vector2(rr, t)), graph.add_node(Vector2(rr, bb)), graph.add_node(Vector2(l, bb))]
			var row := _row_of(SERVICE, 0.5)
			for i in 4:
				graph.add_edge(ids[i], ids[(i + 1) % 4], SERVICE, row, 0.0, false, false)
	return pieces


## Cuts block `p` with a lane through its middle (`vertical`: the lane runs north-south, splitting east-west); `u` jitters the
## cut position by up to a quarter of the span. Both children face the new lane edge; the other faces are clipped.
func _cut(p: Dictionary, vertical: bool, u: float) -> Array:
	var l: float = p["l"]
	var t: float = p["t"]
	var r: float = p["r"]
	var b: float = p["b"]
	var lane := _row_of(LANE, u)
	var span := (r - l) if vertical else (b - t)
	if span < lane * 4.0:
		return [p]
	var cut := ((l + r) if vertical else (t + b)) * 0.5 + (u - 0.5) * span * 0.25
	var a: Vector2
	var c: Vector2
	if vertical:
		a = Vector2(cut, t)
		c = Vector2(cut, b)
	else:
		a = Vector2(l, cut)
		c = Vector2(r, cut)
	var e := graph.add_edge(graph.add_node(a), graph.add_node(c), LANE, lane, 0.0, false, false)
	var lo := p.duplicate()
	var hi := p.duplicate()
	var fl_lo: Array = []
	var fl_hi: Array = []
	var g := lane * 0.5
	var s0 := l if vertical else t
	var s1 := r if vertical else b
	for f: Dictionary in p["faces"]:
		var side: int = f["side"]
		var along_x := side % 2 == 0
		if along_x == vertical:
			# a side the cut crosses: clip the run to each child's extent
			for half in 2:
				var t0 := maxf(float(f["t0"]), s0 if half == 0 else cut + g)
				var t1 := minf(float(f["t1"]), cut - g if half == 0 else s1)
				if t1 - t0 > 0.01:
					var nf: Dictionary = {"side": side, "t0": t0, "t1": t1, "edge": f["edge"]}
					(fl_lo if half == 0 else fl_hi).append(nf)
		else:
			# the sides parallel to the cut belong to one child each
			var first := (side == 3) if vertical else (side == 0)
			(fl_lo if first else fl_hi).append(f.duplicate())
	if vertical:
		lo["r"] = cut - g
		hi["l"] = cut + g
		fl_lo.append({"side": 1, "t0": t, "t1": b, "edge": e})
		fl_hi.append({"side": 3, "t0": t, "t1": b, "edge": e})
	else:
		lo["b"] = cut - g
		hi["t"] = cut + g
		fl_lo.append({"side": 2, "t0": l, "t1": r, "edge": e})
		fl_hi.append({"side": 0, "t0": l, "t1": r, "edge": e})
	lo["faces"] = fl_lo
	hi["faces"] = fl_hi
	for q: Dictionary in [lo, hi]:
		q["centre"] = Vector2((float(q["l"]) + float(q["r"])) * 0.5, (float(q["t"]) + float(q["b"])) * 0.5)
	return [lo, hi]


# ---- stage 5: the bearing warp -----------------------------------------------------------------------------------------

## Per neighbourhood (a connected group of cells of one region key) a rotation about its centre, by its bearing x a ramp that
## is 0 on the group's edge and 1 `warp_ramp_cells` inside; the angle is capped so the warp's gradient stays below
## `warp_max_gradient` + the angle, so polygons stay simple. Moves nodes and block polygons alike (a function of position).
func _warp() -> void:
	var n := _w * _h
	_warp_w.resize(n)
	_comp_of.resize(n)
	_comp_of.fill(-1)
	# components of region keys, and the distance of each cell to its component's edge (chamfer, cells)
	var dist := PackedFloat32Array()
	dist.resize(n)
	var w := _w
	var h := _h
	for k in n:
		var x := k % w
		var y := k / w
		var key := _key[k]
		var edge := x + 1 >= w or _key[k + 1] != key or x == 0 or _key[k - 1] != key or y + 1 >= h or _key[k + w] != key or y == 0 or _key[k - w] != key
		dist[k] = 0.0 if edge else 1.0e6
	for _pass in 2:
		for k in n:
			var x := k % w
			if x > 0:
				dist[k] = minf(dist[k], dist[k - 1] + 1.0)
			if k >= w:
				dist[k] = minf(dist[k], dist[k - w] + 1.0)
		for k in range(n - 1, -1, -1):
			var x := k % w
			if x + 1 < w:
				dist[k] = minf(dist[k], dist[k + 1] + 1.0)
			if k + w < n:
				dist[k] = minf(dist[k], dist[k + w] + 1.0)
	var ramp_cells := cfg.warp_ramp_cells
	for k in n:
		_warp_w[k] = clampf(dist[k] / ramp_cells, 0.0, 1.0)
	_comps = []
	var x0 := rect.position.x
	var y0 := rect.position.y
	for k0 in n:
		if _comp_of[k0] >= 0:
			continue
		var ci := _comps.size()
		var cells: Array[int] = [k0]
		_comp_of[k0] = ci
		var qi := 0
		var sum := Vector2.ZERO
		var key0 := _key[k0]
		while qi < cells.size():
			var kk := cells[qi]
			qi += 1
			var x := kk % w
			var y := kk / w
			sum += Vector2(x0 + x, y0 + y) + Vector2(0.5, 0.5)
			# neighbours in DIRS order: east, west, south, north
			if x + 1 < w:
				var q := kk + 1
				if _comp_of[q] < 0 and _key[q] == key0:
					_comp_of[q] = ci
					cells.append(q)
			if x > 0:
				var q := kk - 1
				if _comp_of[q] < 0 and _key[q] == key0:
					_comp_of[q] = ci
					cells.append(q)
			if y + 1 < h:
				var q := kk + w
				if _comp_of[q] < 0 and _key[q] == key0:
					_comp_of[q] = ci
					cells.append(q)
			if y > 0:
				var q := kk - w
				if _comp_of[q] < 0 and _key[q] == key0:
					_comp_of[q] = ci
					cells.append(q)
		var centre := sum / float(cells.size())
		var rmax := 1.0
		for kk in cells:
			rmax = maxf(rmax, (Vector2(x0 + kk % w, y0 + kk / w) + Vector2(0.5, 0.5)).distance_to(centre))
		var theta := deg_to_rad(float(_region(_key[k0])["theta"]))
		var cap := cfg.warp_max_gradient * cfg.warp_ramp_cells / rmax
		theta = clampf(theta, -cap, cap)
		_comps.append({"c": centre * mpc, "theta": theta})
	for i in graph.nodes.size():
		graph.nodes[i] = _warped(graph.nodes[i])
	for i in blocks.polys.size():
		var q := PackedVector2Array()
		for p in blocks.polys[i]:
			q.append(_warped(p))
		blocks.polys[i] = q
		blocks.centroid[i] = (q[0] + q[1] + q[2] + q[3]) * 0.25


func _warped(p: Vector2) -> Vector2:
	var cx := clampi(floori(p.x / mpc), rect.position.x, rect.end.x - 1)
	var cy := clampi(floori(p.y / mpc), rect.position.y, rect.end.y - 1)
	var comp: Dictionary = _comps[_comp_of[_at(cx, cy)]]
	if is_zero_approx(float(comp["theta"])):
		return p
	# bilinear ramp at the point (cell centres at +0.5)
	var fx := p.x / mpc - 0.5
	var fy := p.y / mpc - 0.5
	var ix := floori(fx)
	var iy := floori(fy)
	var tx := fx - float(ix)
	var ty := fy - float(iy)
	var w00 := _ramp_at(ix, iy)
	var w10 := _ramp_at(ix + 1, iy)
	var w01 := _ramp_at(ix, iy + 1)
	var w11 := _ramp_at(ix + 1, iy + 1)
	var wv := lerpf(lerpf(w00, w10, tx), lerpf(w01, w11, tx), ty)
	var centre: Vector2 = comp["c"]
	var ang := float(comp["theta"]) * wv
	return p + ((p - centre).rotated(ang) - (p - centre))


func _ramp_at(i: int, j: int) -> float:
	var ci := clampi(i, rect.position.x, rect.end.x - 1)
	var cj := clampi(j, rect.position.y, rect.end.y - 1)
	return _warp_w[_at(ci, cj)]
