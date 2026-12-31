class_name CityLint
extends RefCounted
## CityLint (CITY_GEN_EVAL section 5, layer 1): a pure, deterministic audit of a generated city layout. It reads the lot
## grid and the plan's geometry (as plain data) and never changes them; it draws no random number. `run` maps each rule id
## to a result: {"count": int, "budget": int, "ok": bool, "lots": Array[Vector2i] (every offender, row order),
## "worst": Array[Dictionary] (the `worst_n` highest scores: {"lot", "score", "note"}), "population": int (what the count
## is measured against), "info": Dictionary (rule-specific numbers)}.
##
## `inputs` (all lots are in the city rect, row order; lot (i, j) covers [i, i+1] x [j, j+1] in lot coordinates):
##   "rect": Rect2i                      the grid
##   "kind": PackedByteArray             K_* per lot (the builder's codes, mirrored below)
##   "water": PackedByteArray            0 land, 1 sea, 2 river
##   "park": PackedByteArray             1 = lot lies in an A2 park polygon (kept when a grid line turns it into a street)
##   "road": PackedByteArray             A2 road rank + 1 over the lot, 0 none
##   "dense": PackedByteArray            1 = dense zone (a district that is not sprawl, away from the shore)
##   "in_ring": PackedByteArray          1 = inside the outer ring (the city proper)
##   "cells": Array of {"cell": Rect2i, "h": float (BU, roof top), optional "bases": Array of PackedVector2Array (ground footprints, lots:
##                      the corridor rules then measure them instead of the lot square)}
##   "sites": Dictionary Vector2i -> true
##   "bridge_lots": Dictionary Vector2i -> true   street lots allowed to touch the sea (bridges, quays)
##   "flagged": Dictionary Vector2i -> String     street ends the layout declares (plaza, cul_de_sac, quay, plan_end): exempt from
##                                                the sea, park and dead-end rules
##   "site_exempt": Dictionary Vector2i -> true   Site lots that need no street (the Solace lawn)
##   "corridor_kept": Dictionary Vector2i -> true  corridor lots the layout left built for a Site (their cells are exempt)
##   "lawn": PackedByteArray                      1 = lot in the Solace lawn, whose blocks stand apart by design (singleton rule)
##   "corridors": Array of {"class": &"highway"|&"rail"|&"ramp"|&"wall", "id": StringName, "points": PackedVector2Array (lots)}
##   "ramps": Array of {"id": StringName, "src": String, "a": Vector2, "b": Vector2} (lot coordinates of both ends)
##   "interchanges": Array of {"id": StringName, "at": Vector2} (lot coordinates)
##   "skip_lots": Dictionary name -> Array of Vector2i (the view's skip lists), "config": Dictionary of overrides.
## Any optional input left out reads as zeros / empty.
##
## Budgets and thresholds: CampaignConfigData has no lint section and the lint is tooling, not a game rule, so they sit in
## `DEFAULTS` below (a `config` input overrides any key). Fractions are of each rule's `population`.

const K_GROUND := 0
const K_STREET := 1
const K_PLAZA := 2
const K_BUILDING := 3
const K_WATER := 4
const K_PARK := 5
const K_BARE := 6

const SEA := 1
const RIVER := 2

const DIRS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]

## Every rule id, in report order.
const RULES: Array[StringName] = [
	&"street_touches_sea", &"street_in_park", &"dead_end", &"street_components",
	&"corridor_highway", &"corridor_rail", &"corridor_ramp", &"corridor_wall",
	&"ramp_end_off_land", &"interchange_off_land", &"park_street_both_sides", &"bare_in_dense",
	&"singleton_building", &"height_cliff", &"low_rise_share", &"no_frontage",
	&"site_on_road_or_park", &"site_without_street", &"apron_singleton", &"view_skip_lists",
]

## Tuning. Clearances are lots from the polyline to the building's lot square (a 40 m deck is 0.33 lot wide).
const DEFAULTS: Dictionary = {
	"worst_n": 10,
	"dead_end_budget_frac": 0.02,
	"clearance_lots": {&"highway": 0.35, &"rail": 0.25, &"ramp": 0.3, &"wall": 0.3},
	"corridor_budget": 0,
	"bare_dense_budget_frac": 0.02,
	"singleton_radius": 2,
	"singleton_budget_frac": 0.01,
	"apron_lots": 8,
	"cliff_ratio": 2.5,
	"cliff_min_delta_bu": 25.0,
	"cliff_budget_frac": 0.02,
	"low_rise_frac": 0.5,
	"low_rise_band": Vector2(0.03, 0.04),
	"median_block_lots": 8,
	"low_rise_exclude_lots": 4,
	"no_frontage_budget_frac": 0.0,
	"skip_budget": 0,
}

## Checks from CITY_GEN_EVAL section 5 the lint reads no data for (listed in the report).
const NOT_IMPLEMENTED: Array[String] = [
	"View skip list `_in_cleared` (landmark / HQ compound footprints): it is built by the scene-side CityView3D from node meshes; no headless data. wall_skip and pocket_lots are computed.",
	"Quay / bridge exemption for street-touches-sea and dead ends: the plan declares no quays or cul-de-sacs; only A2 road `bridges` polylines exempt a lot. Dead ends have no 'declared end' flag, so every end counts.",
]


## Runs every rule over `inputs` (see the class doc); returns rule id -> result.
static func run(inputs: Dictionary) -> Dictionary:
	var cfg := DEFAULTS.duplicate(true)
	var over: Dictionary = inputs.get("config", {})
	for k: Variant in over:
		cfg[k] = over[k]
	var g := _context(inputs)
	var out := {}
	out[&"street_touches_sea"] = _street_touches_sea(g, inputs, cfg)
	out[&"street_in_park"] = _street_in_park(g, inputs, cfg)
	out[&"dead_end"] = _dead_end(g, inputs, cfg)
	out[&"street_components"] = _components(g, inputs, cfg)
	for cls: StringName in [&"highway", &"rail", &"ramp", &"wall"]:
		out[StringName("corridor_%s" % cls)] = _corridor(g, inputs, cfg, cls)
	out[&"ramp_end_off_land"] = _ramp_ends(g, inputs, cfg)
	out[&"interchange_off_land"] = _interchange_centres(g, inputs, cfg)
	out[&"park_street_both_sides"] = _park_both_sides(g, cfg)
	out[&"bare_in_dense"] = _bare_dense(g, cfg)
	out[&"singleton_building"] = _singletons(g, inputs, cfg)
	out[&"height_cliff"] = _height_cliffs(g, cfg)
	out[&"low_rise_share"] = _low_rise(g, inputs, cfg)
	out[&"no_frontage"] = _no_frontage(g, cfg)
	out[&"site_on_road_or_park"] = _sites(g, inputs, cfg)
	out[&"site_without_street"] = _site_frontage(g, inputs, cfg)
	out[&"apron_singleton"] = _apron_singletons(g, inputs, cfg)
	out[&"view_skip_lists"] = _skip_lists(inputs, cfg)
	return out


# --- Context ------------------------------------------------------------------------------------

static func _context(inp: Dictionary) -> Dictionary:
	var r: Rect2i = inp["rect"]
	var n := r.size.x * r.size.y
	var g := {"rect": r, "w": r.size.x, "h": r.size.y, "n": n, "kind": inp["kind"]}
	for key: String in ["water", "park", "road", "dense", "in_ring"]:
		var a: PackedByteArray = inp.get(key, PackedByteArray())
		if a.size() != n:
			a = PackedByteArray()
			a.resize(n)
		g[key] = a
	var owner := PackedInt32Array()
	owner.resize(n)
	owner.fill(-1)
	var cells: Array = inp.get("cells", [])
	for ci in cells.size():
		var c: Rect2i = (cells[ci] as Dictionary)["cell"]
		for j in range(c.position.y, c.end.y):
			for i in range(c.position.x, c.end.x):
				if r.has_point(Vector2i(i, j)):
					owner[(j - r.position.y) * r.size.x + (i - r.position.x)] = ci
	g["owner"] = owner
	g["cells"] = cells
	return g


static func _idx(g: Dictionary, x: int, y: int) -> int:
	var r: Rect2i = g["rect"]
	return (y - r.position.y) * int(g["w"]) + (x - r.position.x)


static func _in(g: Dictionary, x: int, y: int) -> bool:
	return (g["rect"] as Rect2i).has_point(Vector2i(x, y))


## The kind at lot (x, y), or -1 outside the grid.
static func _kind(g: Dictionary, x: int, y: int) -> int:
	if not _in(g, x, y):
		return -1
	return (g["kind"] as PackedByteArray)[_idx(g, x, y)]


static func _flag(g: Dictionary, key: String, x: int, y: int) -> bool:
	return _in(g, x, y) and (g[key] as PackedByteArray)[_idx(g, x, y)] != 0


static func _lot_at(g: Dictionary, k: int) -> Vector2i:
	var r: Rect2i = g["rect"]
	var w: int = g["w"]
	return Vector2i(r.position.x + k % w, r.position.y + k / w)


static func _is_road_kind(k: int) -> bool:
	return k == K_STREET or k == K_PLAZA


static func _cell_front(c: Rect2i) -> Vector2i:
	return c.end - Vector2i.ONE


## Builds a rule result from `offenders` ({"lot", "score", "note"}).
static func _result(offenders: Array, population: int, budget: int, info: Dictionary, cfg: Dictionary) -> Dictionary:
	offenders.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var sa: float = a["score"]
		var sb: float = b["score"]
		if sa != sb:
			return sa > sb
		var la: Vector2i = a["lot"]
		var lb: Vector2i = b["lot"]
		if la.y != lb.y:
			return la.y < lb.y
		if la.x != lb.x:
			return la.x < lb.x
		return String(a["note"]) < String(b["note"]))
	var worst: Array[Dictionary] = []
	for k in mini(int(cfg["worst_n"]), offenders.size()):
		worst.append(offenders[k])
	var lots: Array[Vector2i] = []
	for o: Dictionary in offenders:
		lots.append(o["lot"])
	lots.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y if a.y != b.y else a.x < b.x)
	return {"count": offenders.size(), "budget": budget, "ok": offenders.size() <= budget, "lots": lots, "worst": worst,
		"population": population, "info": info}


static func _off(lot: Vector2i, score: float, note: String) -> Dictionary:
	return {"lot": lot, "score": score, "note": note}


static func _budget(frac_key: String, population: int, cfg: Dictionary) -> int:
	return int(floor(float(cfg[frac_key]) * float(population)))


static func _count_kind(g: Dictionary, want: int) -> int:
	var c := 0
	for b: int in (g["kind"] as PackedByteArray):
		if b == want:
			c += 1
	return c


# --- Street rules ---------------------------------------------------------------------------------

## Check 1: a street lot that is sea or has a sea lot as a 4-neighbour, unless it is declared a bridge or quay lot.
static func _street_touches_sea(g: Dictionary, inp: Dictionary, cfg: Dictionary) -> Dictionary:
	var bridge: Dictionary = inp.get("bridge_lots", {})
	var flagged: Dictionary = inp.get("flagged", {})
	var out: Array = []
	var streets := 0
	var kind: PackedByteArray = g["kind"]
	for k in int(g["n"]):
		if kind[k] != K_STREET:
			continue
		streets += 1
		var l := _lot_at(g, k)
		if bridge.has(l) or flagged.has(l):
			continue
		var sides := 0
		for d in DIRS:
			if _flag_eq(g, "water", l.x + d.x, l.y + d.y, SEA):
				sides += 1
		var on_sea := _flag_eq(g, "water", l.x, l.y, SEA)
		if sides > 0 or on_sea:
			out.append(_off(l, float(sides) + (4.0 if on_sea else 0.0), "on sea" if on_sea else "%d sea side(s)" % sides))
	return _result(out, streets, 0, {}, cfg)


static func _flag_eq(g: Dictionary, key: String, x: int, y: int, v: int) -> bool:
	return _in(g, x, y) and (g[key] as PackedByteArray)[_idx(g, x, y)] == v


## Check 2: a street lot strictly inside a park polygon (its park flag and all four neighbours'); `info.touching` counts the lenient test.
static func _street_in_park(g: Dictionary, inp: Dictionary, cfg: Dictionary) -> Dictionary:
	var flagged: Dictionary = inp.get("flagged", {})
	var out: Array = []
	var touching := 0
	var streets := 0
	var kind: PackedByteArray = g["kind"]
	for k in int(g["n"]):
		if kind[k] != K_STREET:
			continue
		streets += 1
		var l := _lot_at(g, k)
		if not _flag(g, "park", l.x, l.y):
			continue
		touching += 1
		if (g["road"] as PackedByteArray)[k] != 0 or flagged.has(l):
			continue  # an A2 road crosses the park by the plan; a flagged end is a declared one
		var inside := true
		for d in DIRS:
			if _in(g, l.x + d.x, l.y + d.y) and not _flag(g, "park", l.x + d.x, l.y + d.y):
				inside = false
				break
		if inside:
			out.append(_off(l, 1.0, "interior"))
	return _result(out, streets, 0, {"touching": touching}, cfg)


## Street neighbours of lot l (streets and plazas count; a neighbour outside the grid is unknown and counts as joined).
static func _road_neighbours(g: Dictionary, l: Vector2i) -> int:
	var n := 0
	for d in DIRS:
		var k := _kind(g, l.x + d.x, l.y + d.y)
		if k == -1 or _is_road_kind(k):
			n += 1
	return n


## Check 3: a street lot with at most one street / plaza neighbour. Score 2 for a lone lot, 1 for a stub end.
static func _dead_end(g: Dictionary, inp: Dictionary, cfg: Dictionary) -> Dictionary:
	var flagged: Dictionary = inp.get("flagged", {})
	var out: Array = []
	var streets := 0
	var kind: PackedByteArray = g["kind"]
	for k in int(g["n"]):
		if kind[k] != K_STREET:
			continue
		streets += 1
		var l := _lot_at(g, k)
		var n := _road_neighbours(g, l)
		if n <= 1 and not flagged.has(l):
			out.append(_off(l, 2.0 if n == 0 else 1.0, "isolated" if n == 0 else "stub end"))
	return _result(out, streets, _budget("dead_end_budget_frac", streets, cfg), {"streets": streets}, cfg)


## Check 4: 4-connected components of street + plaza lots. Offenders: one lot per component beyond the largest (score = its size).
static func _components(g: Dictionary, inp: Dictionary, cfg: Dictionary) -> Dictionary:
	var bridge: Dictionary = inp.get("bridge_lots", {})
	var n: int = g["n"]
	var kind: PackedByteArray = g["kind"]
	var label := PackedInt32Array()
	label.resize(n)
	label.fill(-1)
	var comps: Array = []  # {"size", "first"}
	var w: int = g["w"]
	for s in n:
		if not _is_road_kind(kind[s]) or label[s] >= 0:
			continue
		var id := comps.size()
		var stack := PackedInt32Array([s])
		label[s] = id
		var size := 0
		var exempt := false
		var has_street := false
		while not stack.is_empty():
			var k := stack[stack.size() - 1]
			stack.remove_at(stack.size() - 1)
			size += 1
			has_street = has_street or kind[k] == K_STREET
			var x := k % w
			var y := k / w
			# An island that reaches the grid edge goes on beyond it; one over water or a declared bridge is a bridge island.
			if x == 0 or y == 0 or x == w - 1 or y == int(g["h"]) - 1 or (g["water"] as PackedByteArray)[k] != 0 or bridge.has(_lot_at(g, k)):
				exempt = true
			for d in DIRS:
				var nx := x + d.x
				var ny := y + d.y
				if nx < 0 or ny < 0 or nx >= w or ny >= int(g["h"]):
					continue
				var q := ny * w + nx
				if label[q] < 0 and _is_road_kind(kind[q]):
					label[q] = id
					stack.append(q)
		comps.append({"size": size, "first": s, "exempt": exempt or not has_street})  # a plaza with no street (the Solace HQ in its lawn) is no network
	var main := -1
	var main_size := -1
	for ci in comps.size():
		if int(comps[ci]["size"]) > main_size:
			main_size = int(comps[ci]["size"])
			main = ci
	var out: Array = []
	var sizes: Array[int] = []
	for ci in comps.size():
		sizes.append(int(comps[ci]["size"]))
		if ci != main and not bool(comps[ci]["exempt"]):
			out.append(_off(_lot_at(g, int(comps[ci]["first"])), float(comps[ci]["size"]), "island of %d lots" % int(comps[ci]["size"])))
	sizes.sort_custom(func(a: int, b: int) -> bool: return a > b)
	return _result(out, comps.size(), 0, {"components": comps.size(), "main_size": maxi(main_size, 0), "sizes": sizes.slice(0, 12)}, cfg)


# --- Corridors, ramps -------------------------------------------------------------------------------

## Distance (lots) from segment a-b to the square [x0, x0+1] x [y0, y0+1]; 0 when they touch.
static func _seg_square_dist(a: Vector2, b: Vector2, x0: int, y0: int) -> float:
	var fx := float(x0)
	var fy := float(y0)
	var sq := Rect2(fx, fy, 1.0, 1.0)
	if sq.has_point(a) or sq.has_point(b):
		return 0.0
	var c: Array[Vector2] = [Vector2(fx, fy), Vector2(fx + 1.0, fy), Vector2(fx + 1.0, fy + 1.0), Vector2(fx, fy + 1.0)]
	for k in 4:
		if Geometry2D.segment_intersects_segment(a, b, c[k], c[(k + 1) % 4]) != null:
			return 0.0
	var best := INF
	for p: Vector2 in [a, b]:
		var dx := maxf(maxf(fx - p.x, 0.0), p.x - (fx + 1.0))
		var dy := maxf(maxf(fy - p.y, 0.0), p.y - (fy + 1.0))
		best = minf(best, sqrt(dx * dx + dy * dy))
	for q in c:
		best = minf(best, Geometry2D.get_closest_point_to_segment(q, a, b).distance_to(q))
	return best


## Check 5 (one rule per class): a building cell whose lot square lies within the class's clearance of a polyline of that class.
## Score = clearance - distance (how far into the corridor); the offender lot is the cell's closest lot.
static func _corridor(g: Dictionary, inp: Dictionary, cfg: Dictionary, cls: StringName) -> Dictionary:
	var clr: float = float((cfg["clearance_lots"] as Dictionary)[cls])
	var owner: PackedInt32Array = g["owner"]
	var sites: Dictionary = inp.get("sites", {})
	var best := {}  # cell index -> [dist, lot]
	var segs := 0
	for cor: Dictionary in inp.get("corridors", []):
		if cor["class"] != cls:
			continue
		var pts: PackedVector2Array = cor["points"]
		for s in pts.size() - 1:
			var a := pts[s]
			var b := pts[s + 1]
			segs += 1
			var x0 := floori(minf(a.x, b.x) - clr) - 1  # COV4: a footprint spills up to a lot past its home lot
			var x1 := floori(maxf(a.x, b.x) + clr) + 1
			var y0 := floori(minf(a.y, b.y) - clr) - 1
			var y1 := floori(maxf(a.y, b.y) + clr) + 1
			var seen := {}
			for j in range(y0, y1 + 1):
				for i in range(x0, x1 + 1):
					if not _in(g, i, j):
						continue
					var ci := owner[_idx(g, i, j)]
					if ci < 0:
						continue
					var cell_rec: Dictionary = (g["cells"] as Array)[ci]
					var d := INF
					var l := Vector2i(i, j)
					if cell_rec.has("bases"):
						# COV4 (coordinator ruling 2026-11-24, "Corridor lint by footprint"): the building's own ground footprints against
						# the line, as the corridor clip (CityParcels) measures them, not the lot squares.
						if seen.has(ci):
							continue
						seen[ci] = true
						l = (cell_rec["cell"] as Rect2i).position
						for base: PackedVector2Array in cell_rec["bases"]:
							d = minf(d, CityParcels.seg_poly_dist(a, b, base))
					else:
						if i < floori(minf(a.x, b.x) - clr) or i > floori(maxf(a.x, b.x) + clr) or j < floori(minf(a.y, b.y) - clr) or j > floori(maxf(a.y, b.y) + clr):
							continue
						d = _seg_square_dist(a, b, i, j)
					if d >= clr:
						continue
					var cur: Array = best.get(ci, [])
					if cur.is_empty() or d < float(cur[0]) or (d == float(cur[0]) and _lot_less(l, cur[1])):
						best[ci] = [d, l]
	var ids: Array = best.keys()
	ids.sort_custom(func(a: int, b: int) -> bool: return a < b)
	var out: Array = []
	for ci: int in ids:
		var e: Array = best[ci]
		if _cell_kept(g, ci, inp.get("corridor_kept", {})):
			continue  # a Site's building stays where the plan put it
		out.append(_off(e[1], clr - float(e[0]), "%.2f lots from the %s line" % [float(e[0]), cls]))
	return _result(out, (g["cells"] as Array).size(), int(cfg["corridor_budget"]), {"segments": segs, "clearance_lots": clr}, cfg)


static func _cell_has_site(g: Dictionary, ci: int, sites: Dictionary) -> bool:
	if sites.is_empty():
		return false
	var c: Rect2i = (((g["cells"] as Array)[ci] as Dictionary)["cell"] as Rect2i).grow(1)  # a Site and its 8 neighbours are exempt
	for j in range(c.position.y, c.end.y):
		for i in range(c.position.x, c.end.x):
			if sites.has(Vector2i(i, j)):
				return true
	return false


static func _cell_kept(g: Dictionary, ci: int, kept: Dictionary) -> bool:
	if kept.is_empty():
		return false
	var c: Rect2i = ((g["cells"] as Array)[ci] as Dictionary)["cell"]
	for j in range(c.position.y, c.end.y):
		for i in range(c.position.x, c.end.x):
			if kept.has(Vector2i(i, j)):
				return true
	return false


static func _lot_less(a: Vector2i, b: Vector2i) -> bool:
	return a.y < b.y if a.y != b.y else a.x < b.x


static func _end_bad(g: Dictionary, p: Vector2) -> String:
	var l := Vector2i(floori(p.x), floori(p.y))
	var k := _kind(g, l.x, l.y)
	if k == -1:
		return ""
	if k == K_WATER or k == K_BUILDING or k == K_PARK:
		return ["ground", "street", "plaza", "building", "water", "park", "bare"][k]
	return ""


## Check 6: a ramp end whose lot is water, a building or a park (it must land on a road or on open land).
static func _ramp_ends(g: Dictionary, inp: Dictionary, cfg: Dictionary) -> Dictionary:
	var out: Array = []
	var ends := 0
	var off_road := 0
	for rp: Dictionary in inp.get("ramps", []):
		for key: String in ["a", "b"]:
			var p: Vector2 = rp[key]
			var l := Vector2i(floori(p.x), floori(p.y))
			var k := _kind(g, l.x, l.y)
			if k == -1:
				continue
			ends += 1
			if not _is_road_kind(k):
				off_road += 1
			var bad := _end_bad(g, p)
			if bad != "":
				out.append(_off(l, 1.0, "%s %s end on %s" % [rp.get("src", ""), rp.get("id", ""), bad]))
	return _result(out, ends, 0, {"ends": ends, "not_on_road": off_road}, cfg)


## Check 6b: an interchange centre on water, a building or a park.
static func _interchange_centres(g: Dictionary, inp: Dictionary, cfg: Dictionary) -> Dictionary:
	var out: Array = []
	var total := 0
	for ix: Dictionary in inp.get("interchanges", []):
		var p: Vector2 = ix["at"]
		var l := Vector2i(floori(p.x), floori(p.y))
		if _kind(g, l.x, l.y) == -1:
			continue
		total += 1
		var bad := _end_bad(g, p)
		if bad != "":
			out.append(_off(l, 1.0, "%s on %s" % [ix.get("id", ""), bad]))
	return _result(out, total, 0, {}, cfg)


# --- Parks, density, heights ------------------------------------------------------------------------

## Check 7: a park lot with a street on both lateral sides (W and E, or N and S).
static func _park_both_sides(g: Dictionary, cfg: Dictionary) -> Dictionary:
	var out: Array = []
	var parks := 0
	var kind: PackedByteArray = g["kind"]
	for k in int(g["n"]):
		if kind[k] != K_PARK:
			continue
		parks += 1
		var l := _lot_at(g, k)
		var we := _kind(g, l.x - 1, l.y) == K_STREET and _kind(g, l.x + 1, l.y) == K_STREET
		var ns := _kind(g, l.x, l.y - 1) == K_STREET and _kind(g, l.x, l.y + 1) == K_STREET
		if we or ns:
			out.append(_off(l, 2.0 if (we and ns) else 1.0, "streets W+E and N+S" if (we and ns) else ("streets W+E" if we else "streets N+S")))
	return _result(out, parks, 0, {"park_lots": parks}, cfg)


## Check 8: a bare lot in the dense zone.
static func _bare_dense(g: Dictionary, cfg: Dictionary) -> Dictionary:
	var out: Array = []
	var dense := 0
	var kind: PackedByteArray = g["kind"]
	var dn: PackedByteArray = g["dense"]
	for k in int(g["n"]):
		if dn[k] == 0:
			continue
		dense += 1
		if kind[k] == K_BARE:
			out.append(_off(_lot_at(g, k), 1.0, "bare"))
	return _result(out, dense, _budget("bare_dense_budget_frac", dense, cfg), {"dense_lots": dense}, cfg)


## Check 9: a building cell inside the ring with no other building lot within `singleton_radius` lots.
static func _singletons(g: Dictionary, inp: Dictionary, cfg: Dictionary) -> Dictionary:
	var rad: int = int(cfg["singleton_radius"])
	var sites: Dictionary = inp.get("sites", {})
	var lawn: PackedByteArray = inp.get("lawn", PackedByteArray())
	var owner: PackedInt32Array = g["owner"]
	var cells: Array = g["cells"]
	var out: Array = []
	var pop := 0
	var ring: PackedByteArray = g["in_ring"]
	for ci in cells.size():
		var c: Rect2i = (cells[ci] as Dictionary)["cell"]
		var f := _cell_front(c)
		if not _in(g, f.x, f.y) or ring[_idx(g, f.x, f.y)] == 0:
			continue
		if (lawn.size() == ring.size() and lawn[_idx(g, f.x, f.y)] != 0) or _cell_has_site(g, ci, sites):
			continue  # the Solace lawn blocks and a Site's building stand alone by design
		pop += 1
		var alone := true
		for j in range(c.position.y - rad, c.end.y + rad):
			for i in range(c.position.x - rad, c.end.x + rad):
				if _in(g, i, j):
					var o := owner[_idx(g, i, j)]
					if o >= 0 and o != ci:
						alone = false
						break
			if not alone:
				break
		if alone:
			out.append(_off(f, 1.0, "no building within %d lots" % rad))
	return _result(out, pop, _budget("singleton_budget_frac", pop, cfg), {"in_ring_buildings": pop}, cfg)


static func _cell_h(cells: Array, ci: int) -> float:
	return float((cells[ci] as Dictionary)["h"])


## Check 10a: two 4-adjacent building cells whose heights differ by more than `cliff_ratio` and `cliff_min_delta_bu`.
## The offender lot is the taller cell's lot at the shared edge; score = the height difference.
static func _height_cliffs(g: Dictionary, cfg: Dictionary) -> Dictionary:
	var owner: PackedInt32Array = g["owner"]
	var cells: Array = g["cells"]
	var ratio: float = cfg["cliff_ratio"]
	var min_d: float = cfg["cliff_min_delta_bu"]
	var seen := {}
	var out: Array = []
	var pairs := 0
	var w: int = g["w"]
	var hh: int = g["h"]
	for k in int(g["n"]):
		var a := owner[k]
		if a < 0:
			continue
		var x := k % w
		var y := k / w
		for d: Vector2i in [Vector2i(1, 0), Vector2i(0, 1)]:
			if x + d.x >= w or y + d.y >= hh:
				continue
			var b := owner[(y + d.y) * w + x + d.x]
			if b < 0 or b == a:
				continue
			var key := mini(a, b) * 1000003 + maxi(a, b)
			if seen.has(key):
				continue
			seen[key] = true
			pairs += 1
			var ha := _cell_h(cells, a)
			var hb := _cell_h(cells, b)
			var hi := maxf(ha, hb)
			var lo := maxf(minf(ha, hb), 0.01)
			if hi / lo > ratio and hi - lo > min_d:
				var tall := Vector2i(x, y) if ha >= hb else Vector2i(x + d.x, y + d.y)
				out.append(_off(tall, hi - lo, "%.1f vs %.1f BU (x%.1f)" % [hi, minf(ha, hb), hi / lo]))
	return _result(out, pairs, _budget("cliff_budget_frac", pairs, cfg), {"adjacent_pairs": pairs}, cfg)


## Check 10b: the share of dense-core buildings (the dense zone, `low_rise_exclude_lots` or more from the water and any park, where low
## rise is by rule) under `low_rise_frac` of their local median height (the median over the 3 x 3 blocks of `median_block_lots`
## round them). Passes inside `low_rise_band`. `lots` stays empty; the share is in info.
static func _low_rise(g: Dictionary, inp: Dictionary, cfg: Dictionary) -> Dictionary:
	var dense: PackedByteArray = (g["dense"] as PackedByteArray).duplicate()
	var lawn: PackedByteArray = inp.get("lawn", PackedByteArray())
	if lawn.size() == dense.size():
		for k in dense.size():
			if lawn[k] != 0:
				dense[k] = 0  # the Solace lawn has its own heights
	var core := CityLowRise.core_mask(g["rect"], g["kind"], g["water"], dense, K_PARK, int(cfg["low_rise_exclude_lots"]))
	var res := CityLowRise.analyse(g["rect"], g["cells"], core, int(cfg["median_block_lots"]), float(cfg["low_rise_frac"]))
	var members: Array = res["members"]
	var low: Array = res["low"]
	var share := float(low.size()) / float(members.size()) if not members.is_empty() else 0.0
	var band: Vector2 = cfg["low_rise_band"]
	var ok := members.is_empty() or (share >= band.x and share <= band.y)
	var out := _result([], members.size(), 0, {"share": share, "low": low.size(), "band": band}, cfg)
	out["count"] = 0 if ok else 1
	out["ok"] = ok
	return out


# --- Frontage, sites, view ---------------------------------------------------------------------------

## A lone building on the shore apron: a building cell within `apron_lots` of the sea (any zone) with no other building within
## `singleton_radius` lots. Sites' cells and the Solace lawn are exempt as for `singleton_building`.
static func _apron_singletons(g: Dictionary, inp: Dictionary, cfg: Dictionary) -> Dictionary:
	var rad: int = int(cfg["singleton_radius"])
	var sites: Dictionary = inp.get("sites", {})
	var lawn: PackedByteArray = inp.get("lawn", PackedByteArray())
	var water: PackedByteArray = g["water"]
	var sea := PackedByteArray()
	sea.resize(int(g["n"]))
	for k in int(g["n"]):
		if water[k] == SEA:
			sea[k] = 1
	var dist := CityLowRise.dist_field(g["rect"], sea, int(cfg["apron_lots"]) + 1)
	var owner: PackedInt32Array = g["owner"]
	var cells: Array = g["cells"]
	var out: Array = []
	var pop := 0
	for ci in cells.size():
		var c: Rect2i = (cells[ci] as Dictionary)["cell"]
		var f := _cell_front(c)
		if not _in(g, f.x, f.y) or dist[_idx(g, f.x, f.y)] > int(cfg["apron_lots"]):
			continue
		if (lawn.size() == owner.size() and lawn[_idx(g, f.x, f.y)] != 0) or _cell_has_site(g, ci, sites):
			continue
		pop += 1
		var alone := true
		for j in range(c.position.y - rad, c.end.y + rad):
			for i in range(c.position.x - rad, c.end.x + rad):
				if _in(g, i, j):
					var o := owner[_idx(g, i, j)]
					if o >= 0 and o != ci:
						alone = false
						break
			if not alone:
				break
		if alone:
			out.append(_off(f, 1.0, "no building within %d lots on the shore apron" % rad))
	return _result(out, pop, 0, {}, cfg)


## Check 11: a building cell none of whose lots has a street / plaza 4-neighbour outside the cell.
static func _no_frontage(g: Dictionary, cfg: Dictionary) -> Dictionary:
	var cells: Array = g["cells"]
	var out: Array = []
	for ci in cells.size():
		var c: Rect2i = (cells[ci] as Dictionary)["cell"]
		var fronted := false
		for j in range(c.position.y, c.end.y):
			for i in range(c.position.x, c.end.x):
				for d in DIRS:
					var q := Vector2i(i + d.x, j + d.y)
					if not c.has_point(q) and _is_road_kind(_kind(g, q.x, q.y)):
						fronted = true
						break
				if fronted:
					break
			if fronted:
				break
		if not fronted:
			out.append(_off(_cell_front(c), 1.0, "no street neighbour"))
	return _result(out, cells.size(), _budget("no_frontage_budget_frac", cells.size(), cfg), {}, cfg)


## Check 12: a Site lot on an A2 road, in an A2 park (the Solace lawn, `site_exempt`, aside) or on water. A Site on a LOCAL street lot is
## not an offender: Sites are laid out from the corporation's Site layout before the street grid exists, the grid then runs through
## them and the Site's building stands beside it (A2 `_aim`, `art_site_bid_reach_lots`); `info.on_local_street` counts them.
static func _sites(g: Dictionary, inp: Dictionary, cfg: Dictionary) -> Dictionary:
	var sites: Dictionary = inp.get("sites", {})
	var exempt: Dictionary = inp.get("site_exempt", {})
	var keys: Array = sites.keys()
	keys.sort_custom(_lot_less)
	var out: Array = []
	var on_local := 0
	for l: Vector2i in keys:
		if not _in(g, l.x, l.y):
			continue
		var why: Array[String] = []
		if (g["road"] as PackedByteArray)[_idx(g, l.x, l.y)] != 0:
			why.append("A2 road")
		if _flag(g, "park", l.x, l.y) and not exempt.has(l):
			why.append("A2 park")
		var k := _kind(g, l.x, l.y)
		if k == K_WATER:
			why.append("water")
		elif k == K_STREET and why.is_empty():
			on_local += 1
		if not why.is_empty():
			out.append(_off(l, float(why.size()), ", ".join(why)))
	return _result(out, keys.size(), 0, {"on_local_street": on_local}, cfg)


## Check 17 (CITY_GEN_EVAL rule 17): a Site lot with no street / plaza 4-neighbour (and not itself a street), unless `site_exempt`.
static func _site_frontage(g: Dictionary, inp: Dictionary, cfg: Dictionary) -> Dictionary:
	var sites: Dictionary = inp.get("sites", {})
	var exempt: Dictionary = inp.get("site_exempt", {})
	var keys: Array = sites.keys()
	keys.sort_custom(_lot_less)
	var out: Array = []
	var pop := 0
	for l: Vector2i in keys:
		if not _in(g, l.x, l.y) or exempt.has(l):
			continue
		pop += 1
		var ok := _is_road_kind(_kind(g, l.x, l.y))
		for d in DIRS:
			if _is_road_kind(_kind(g, l.x + d.x, l.y + d.y)):
				ok = true
		if not ok:
			out.append(_off(l, 1.0, "no street beside the Site"))
	return _result(out, pop, 0, {}, cfg)


## Check 13: the view's skip lists (wall_skip, pocket_lots; `skip_lots`): every lot in them is an offender.
static func _skip_lists(inp: Dictionary, cfg: Dictionary) -> Dictionary:
	var skip: Dictionary = inp.get("skip_lots", {})
	var names: Array = skip.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return a < b)
	var out: Array = []
	var sizes := {}
	for nm: String in names:
		var lots: Array = skip[nm]
		sizes[nm] = lots.size()
		for l: Vector2i in lots:
			out.append(_off(l, 1.0, nm))
	return _result(out, out.size(), int(cfg["skip_budget"]), {"sizes": sizes}, cfg)
