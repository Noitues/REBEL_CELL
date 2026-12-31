class_name RaidGrid
extends RefCounted
## The engine's view of a raid layout (prototype `gridFromLayout`): cells with their paths and path indices,
## entries, crossings (`inter`), chokepoints (`choke`), the cells an operative may stand on (`spot_cells`), the
## ranked turret cells and the city sites placed on road cells. Derived data, rebuilt from the layout; never saved.

## One grid cell. `idx` maps path id -> index of this cell on that path.
class Cell:
	extends RefCounted
	var id: int = 0
	var x: int = 0
	var y: int = 0
	var road: bool = false
	var paths: Array[int] = []
	var idx: Dictionary = {}
	## The first path that starts here (-1 = no entry).
	var entry: int = -1
	var entries: Array[int] = []
	var hq: bool = false
	var water: bool = false
	var spur: bool = false

## One path: its cells (ids, entry first, HQ last) and `n` = steps to the HQ (cells - 1).
class Path:
	extends RefCounted
	var id: int = 0
	var name: String = ""
	var cells: PackedInt32Array = PackedInt32Array()
	var n: int = 0

var layout_id: String = ""
var w: int = 0
var h: int = 0
var np: int = 0
var hq: int = 0
var manhattan: bool = false
var cells: Array[Cell] = []
var paths: Array[Path] = []
var inter: Array[int] = []
var choke: Array[int] = []
var spot_cells: Array[int] = []
var turret_cells: Array[int] = []
## {id: String, cell, path, idx, claimed: bool, source: bool}, in the order of the spec's sites.
var sites: Array[Dictionary] = []
## RC1 city mode: where the grid lies on the city ({"origin": [i, j], "cell_lots"}, gspec.city), {} otherwise. Derived.
var city: Dictionary = {}
## Road cells that are not the HQ.
var road_all: Array[int] = []


## The grid of `layout`. `spec_sites` = the city sites of the route ({id, f, claimed, source}; f = place 0..1 along
## the route; a layout with its own site cells uses them in order). `spot_beside` = lever spotBeside.
static func build(layout: RaidLayout, spec_sites: Array, is_manhattan: bool, spot_beside: int, names: Array = []) -> RaidGrid:
	var g := RaidGrid.new()
	g.layout_id = layout.id
	g.w = layout.w
	g.h = layout.h
	g.np = layout.paths.size()
	g.manhattan = is_manhattan
	g.hq = layout.cell_of(layout.hq)
	var no_b: Dictionary = {}
	for c in layout.no_build:
		no_b[layout.cell_of(c)] = true
	var spur_d: Dictionary = {}
	for c in layout.spur:
		spur_d[layout.cell_of(c)] = true
	for y in g.h:
		for x in g.w:
			var cl := Cell.new()
			cl.id = y * g.w + x
			cl.x = x
			cl.y = y
			cl.hq = cl.id == g.hq
			cl.water = no_b.has(cl.id)
			cl.spur = spur_d.has(cl.id)
			g.cells.append(cl)
	for i in g.np:
		var pp := Path.new()
		pp.id = i
		pp.name = str(names[i]) if i < names.size() and str(names[i]) != "" else "Path " + RaidLayoutValidator.PATH_LET[i % 6]
		for c in layout.paths[i]:
			pp.cells.append(layout.cell_of(c))
		pp.n = pp.cells.size() - 1
		g.paths.append(pp)
	for pp in g.paths:
		for i in pp.cells.size():
			var cl: Cell = g.cells[pp.cells[i]]
			cl.road = true
			cl.paths.append(pp.id)
			cl.idx[pp.id] = i
			if i == 0:
				if cl.entry < 0:
					cl.entry = pp.id
				cl.entries.append(pp.id)
	var need: int = maxi(2, g.np - 1)
	for cl in g.cells:
		if not cl.road or cl.hq or cl.entry >= 0:
			continue
		if cl.paths.size() >= 2:
			g.inter.append(cl.id)
		if g.np >= 2 and cl.paths.size() >= need:
			g.choke.append(cl.id)
	if g.np == 1:
		for cl in g.cells:
			if cl.road and not cl.hq and cl.entry < 0 and int(cl.idx.get(0, -99)) == g.paths[0].n - 1:
				g.choke.append(cl.id)
	for cl in g.cells:
		if cl.road or cl.water:
			continue
		for o in g.near(cl.id, spot_beside):
			if g.cells[o].road:
				g.spot_cells.append(cl.id)
				break
	var scored: Array = []
	for cl in g.cells:
		if cl.road or cl.water:
			continue
		var rn: Array[int] = g.road_neighbors(cl.id)
		var path_set: Dictionary = {}
		var n_inter: int = 0
		for o in rn:
			for p in g.cells[o].paths:
				path_set[p] = true
			if g.inter.has(o):
				n_inter += 1
		var sc: int = rn.size() + path_set.size() * 2 + n_inter * 3
		if sc >= 2:
			scored.append([sc, cl.id])
	scored.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0] or (a[0] == b[0] and a[1] < b[1]))
	for t in scored:
		g.turret_cells.append(t[1])
	var used_c: Dictionary = {g.hq: true}
	for pp in g.paths:
		used_c[pp.cells[0]] = true
	var fixed: Array[int] = []
	for c in layout.sites:
		fixed.append(layout.cell_of(c) if c.x >= 0 and c.y >= 0 else -1)
	for k in spec_sites.size():
		var st: Dictionary = spec_sites[k]
		var c: int = -1
		var p: int = 0
		var i: int = 0
		if k < fixed.size() and fixed[k] >= 0 and not used_c.has(fixed[k]) and g.cells[fixed[k]].road:
			c = fixed[k]
			p = g.cells[c].paths[0]
			i = int(g.cells[c].idx[p])
		else:
			p = k % g.paths.size()
			var pp: Path = g.paths[p]
			i = maxi(2, mini(pp.n - 2, ProtoNum.js_round(float(st.get("f", 0.0)) * pp.n)))
			if pp.n < 4:
				i = maxi(1, mini(pp.n - 1, i))
			var d: int = 0
			while d < pp.n and c < 0:
				for j in [i + d, i - d]:
					if j >= 1 and j <= pp.n - 1 and not used_c.has(pp.cells[j]):
						c = pp.cells[j]
						i = j
						break
				d += 1
		if c < 0:
			continue
		used_c[c] = true
		g.sites.append({"id": str(st.get("id", "")), "cell": c, "path": p, "idx": i,
			"claimed": bool(st.get("claimed", false)), "source": bool(st.get("source", false))})
	for cl in g.cells:
		if cl.road and not cl.hq:
			g.road_all.append(cl.id)
	return g


## Chebyshev distance between two cells.
func cheb(a: int, b: int) -> int:
	return maxi(absi(cells[a].x - cells[b].x), absi(cells[a].y - cells[b].y))


## Cells within Chebyshev `r` of `c` (itself included), in id order.
func near(c: int, r: int) -> Array[int]:
	var out: Array[int] = []
	var cx: int = cells[c].x
	var cy: int = cells[c].y
	for y in range(maxi(0, cy - r), mini(h - 1, cy + r) + 1):
		for x in range(maxi(0, cx - r), mini(w - 1, cx + r) + 1):
			out.append(y * w + x)
	return out


## Road cells next to `c` (8 directions), not `c` itself.
func road_neighbors(c: int) -> Array[int]:
	var out: Array[int] = []
	for o in near(c, 1):
		if o != c and cells[o].road:
			out.append(o)
	return out


## The page's `inShape`: is `c2` within reach `r` of `c1` in `shape` ("row", "diamond", else the square).
func in_shape(c1: int, c2: int, r: int, shape: String) -> bool:
	var dx: int = absi(cells[c1].x - cells[c2].x)
	var dy: int = absi(cells[c1].y - cells[c2].y)
	if shape == "row":
		return dy == 0 and dx <= r
	if shape == "diamond" or (manhattan and shape == ""):
		return dx + dy <= r
	return maxi(dx, dy) <= r
