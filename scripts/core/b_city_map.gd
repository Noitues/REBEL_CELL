class_name BCityMap
extends RefCounted
## Campaign B on the real city (slice RC1, designer rulings 2026-11-16; docs/design/campaign_b/REAL_CITY.md). Lays the
## campaign's street grid (the rules' [col, row] stations: our HQ at col 0, the Solace HQ at col TIERS + 1, a site per
## chain and tier, the border-road junctions at col 0) on the real lots and streets of the campaign's seeded city, and
## derives from it, in city mode: the raid layouts (cut from the street lots between the route's stations and our HQ,
## or round a site's own building), the netrun street of each site (the real street walk into its building) and one
## real building per netrun room along that street. Derived data only: a pure function of the city (plain data from
## `BCitySource`), the campaign's street grid and `BCityConfigData`; no RNG stream is read; never saved (the city seed
## is, in the campaign state). The rules never read it except through the layout dictionary a raid is given.
##
## City input (plain): {"seed": int, "rect": Rect2i (lots), "street": PackedByteArray (1 = street lot, row order over
## rect), "cells": Array of Rect2i (building cells, row order of their top-left lot), "hqs": {territory id (String):
## Rect2i}, "open" (optional, RC2): PackedByteArray (1 = open land, row order over rect)}. Lots: +i east, +j south (CityPlan's lot grid).
##
## A place: {"key": col * 100 + row, "col", "row", "kind": "home" / "corp" / "site" / "junction", "id": site id
## ("" for a junction), "lot": Vector2i (the building cell's top-left lot), "cell": Rect2i, "pos": Vector2 (its center,
## lots), "door": Vector2i (the street lot in front of it, on the city's main street network), "bid": "i:j"}.

const KIND_HOME := "home"
const KIND_CORP := "corp"
const KIND_SITE := "site"
const KIND_JUNCTION := "junction"
## Lot neighbors in increasing lot index order (N, W, E, S): ties break by lot.
const NBRS: Array[Vector2i] = [Vector2i(0, -1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, 1)]
## Rows per netrun layer (StreetGenerator.ROWS): rows 0-1 stand on one side of the street, 2-3 on the other.
const ROOM_ROWS := 4
## No lot (lots can be negative: the city rect starts west and north of lot 0).
const NO_LOT := Vector2i(1 << 30, 1 << 30)
## RC3: open-land kinds per lot (BCitySource "open_kind"): not open land, park (and the Solace lawn), plaza, lawn (plain
## or bare ground).
const OPEN_NONE := 0
const OPEN_PARK := 1
const OPEN_PLAZA := 2
const OPEN_LAWN := 3

var cfg: BCityConfigData = null
var city_seed: int = 0
var rect: Rect2i = Rect2i()
## 1 = a street lot on the main network (the largest connected street network; the rest is not walkable).
var street: PackedByteArray = PackedByteArray()
var cells: Array[Rect2i] = []
## Each cell's roof height in BU as the 3D city draws it (BCitySource "tops"; empty = not known: every cell counts as drawn).
var tops: PackedFloat32Array = PackedFloat32Array()
## RC2b: BU per lot (BCitySource "lot_bu"; 0 = not known: the step span rule is off).
var lot_bu: float = 0.0
## PG8a: metres in one BU (the one metre seam of the underground planner; BCitySource reads it from the facade's single metre
## field, CityConfig.fr_m_per_bu, and PG0's CityScaleConfig repoints that read); 0 = not known: the planner is off and rooms
## keep `underground_depth_bu`.
var m_per_bu: float = 0.0
## PG8a: per lot (row order over `rect`) what runs under it: metro (0 none, 1 line, 2 station) and an undercity tunnel (1).
var metro_lots: PackedByteArray = PackedByteArray()
var tunnel_lots: PackedByteArray = PackedByteArray()
## PG8a: the underground planner's config (CityUndergroundConfigData; null = the shipped one, loaded on first use).
var underground_cfg: CityUndergroundConfigData = null
var _undergrounds: Dictionary = {}
## RC2b: rooms the step span rule could place on no building or open lot (a street lot, the last resort); read by the tests.
var step_fallbacks: int = 0
## RC2: 1 = open land (BCitySource "open": park, lawn, plaza, bare or plain ground), row order over rect; empty = none.
var open: PackedByteArray = PackedByteArray()
## RC3: OPEN_* per lot, row order over rect (empty = not known).
var open_kinds: PackedByteArray = PackedByteArray()
## RC3: the ground (BU) under each lot's center, row order over rect, and the ground each building cell stands on (empty
## = flat at 0).
var ground: PackedFloat32Array = PackedFloat32Array()
var cell_ground: PackedFloat32Array = PackedFloat32Array()
## PG4: each building cell's deepest S5 basement (levels; BCitySource "cell_basements", aligned with `cells`; empty = unknown: PG8a's guess).
var cell_basements: PackedInt32Array = PackedInt32Array()
## S8R: each building cell's S5 unit (BCitySource "cell_units", aligned with `cells`: {storeys, ground_h_m, storey_h_m, h_m,
## basements, basement_m}; {} or empty = no S5 data (golden mode): a room's storey box falls back to the view's constants).
var cell_units: Array[Dictionary] = []
## RC3 (art A-147): each building cell's base prism key in the city view's model and its base y (world BU); empty = not
## known.
var prism_keys: PackedInt32Array = PackedInt32Array()
var base_ys: PackedFloat32Array = PackedFloat32Array()
## RC3: rooms the straight run could seat only by widening the step reach; read by the tests.
var run_widened: int = 0
## RC4b: rooms the straight run seated on a stacked floor (run_stack_storeys); read by the tests.
var run_stacked: int = 0
## PZ2B (designer 2026-11-28, "the netrun is the final stretch of real street before the target"): true = every netrun's
## rooms stand on the run's final stretch, one lot per layer, a layer's rows top storey down to the deepest room
## (BStreetRun.place_final); false = the RC4b placement (every golden). Set once, right after make() and before any room is
## asked for (the caches do not key on it); BCitySource.map_for sets it from the view's zr_pz2_on. Never saved.
var final_stretch: bool = false
## PZ2B: final-stretch runs too short for one lot per layer (BStreetRun.final_columns "short"); read by the tests.
var final_short: int = 0
var home_rect: Rect2i = Rect2i()
var corp_rect: Rect2i = Rect2i()
var n_ch: int = 0
var our_row: int = 0
var tiers: int = 0
## key -> place.
var places: Dictionary = {}
## site id -> key.
var site_keys: Dictionary = {}
## Why a place could not be laid (empty when sound).
var problems: PackedStringArray = PackedStringArray()

var _cell_at: Dictionary = {}  # lot -> cell index
var _alias_at: Dictionary = {}  # PG4: a street's side lot with no building of its own -> the cell index of the parcel record it seats on (cell_index_at only)
var _taken: Dictionary = {}  # cell index -> place key (station buildings)
var _walks: Dictionary = {}
var _rooms: Dictionary = {}
var _runs: Dictionary = {}  # "id/layers" -> BStreetRun.pick
var _street_runs: Dictionary = {}  # rooms cache key -> street_run


## The campaign street grid of `c` (BCampaignState): {"n_ch", "our_row", "tiers", "sites": [{id, col, row}]}.
static func graph_of(c: BCampaignState, p_tiers: int) -> Dictionary:
	var sites: Array = []
	for s in c.sites:
		sites.append({"id": String(s["id"]), "col": int(s["col"]), "row": int(s["row"])})
	return {"n_ch": c.n_ch, "our_row": c.our_row, "tiers": p_tiers, "sites": sites}


## The map of `city` (plain city data) for campaign street grid `graph` (graph_of).
static func make(city: Dictionary, graph: Dictionary, p_cfg: BCityConfigData) -> BCityMap:
	var m := BCityMap.new()
	m.cfg = p_cfg
	m.city_seed = int(city.get("seed", 0))
	m.rect = city["rect"]
	m.cells.assign(city.get("cells", []))
	m.tops = city.get("tops", PackedFloat32Array())
	m.open = city.get("open", PackedByteArray())
	m.lot_bu = float(city.get("lot_bu", 0.0))
	m.m_per_bu = float(city.get("m_per_bu", 0.0))
	m.metro_lots = city.get("metro", PackedByteArray())
	m.tunnel_lots = city.get("tunnel", PackedByteArray())
	m.open_kinds = city.get("open_kind", PackedByteArray())
	m.ground = city.get("ground", PackedFloat32Array())
	m.cell_ground = city.get("cell_ground", PackedFloat32Array())
	m.cell_basements = city.get("cell_basements", PackedInt32Array())
	m.cell_units.assign(city.get("cell_units", []))
	m.prism_keys = city.get("prism_key", PackedInt32Array())
	m.base_ys = city.get("base_y", PackedFloat32Array())
	var hqs: Dictionary = city.get("hqs", {})
	m.home_rect = hqs.get(String(p_cfg.home_territory), Rect2i())
	m.corp_rect = hqs.get(String(p_cfg.corp_territory), Rect2i())
	m.n_ch = int(graph["n_ch"])
	m.our_row = int(graph["our_row"])
	m.tiers = int(graph["tiers"])
	m.street = _main_network(city["street"], m.rect)
	for k in m.cells.size():
		var r: Rect2i = m.cells[k]
		for j in range(r.position.y, r.end.y):
			for i in range(r.position.x, r.end.x):
				m._cell_at[Vector2i(i, j)] = k
	# PG4: a street's side lot with no building of its own seats on the parcel building of its alias (lot -> that building's home lot)
	var alias: Dictionary = city.get("frontage_alias", {})
	var alias_lots: Array = alias.keys()
	alias_lots.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x))
	for l: Vector2i in alias_lots:
		var hk: int = int(m._cell_at.get(alias[l], -1))
		if hk >= 0 and not m._cell_at.has(l):
			m._alias_at[l] = hk
	m._lay_stations(graph.get("sites", []))
	return m


## The drawn-building predicate (RC1b, art A-142; the one place it lives): true when the city view draws building cell
## `k` as a building a room can stand in: a footprint of at least `room_min_lots` lots and a roof at least `room_min_bu`
## BU high (lower or smaller cells draw as garden pods, lawn or nothing). Every cell passes when the heights are not known.
func drawn_building(k: int) -> bool:
	if k < 0 or k >= cells.size():
		return false
	if tops.size() != cells.size():
		return true
	return cells[k].get_area() >= cfg.room_min_lots and tops[k] >= cfg.room_min_bu


## The building cell index holding lot `lot` (-1 = none).
func cell_index_at(lot: Vector2i) -> int:
	return int(_cell_at.get(lot, _alias_at.get(lot, -1)))


# ---------------------------------------------------------------- stations

## The place of station (col, row), or {} when the grid has none there.
func place_at(col: int, row: int) -> Dictionary:
	return places.get(col * 100 + row, {})


## The place of campaign site `id` (the Corp HQ site is the Solace HQ), or {}.
func site_place(id: String) -> Dictionary:
	return places.get(site_keys.get(id, -1), {})


## PERF2: the lots of the campaign's site network: every station place's cell, our HQ and the corp HQ (empty rect: none).
func network_box() -> Rect2i:
	var box := Rect2i()
	var keys: Array = places.keys()
	keys.sort_custom(func(a: int, b: int) -> bool: return a < b)
	for k in keys:
		var cell: Rect2i = (places[k] as Dictionary).get("cell", Rect2i())
		if cell.size != Vector2i.ZERO:
			box = cell if box.size == Vector2i.ZERO else box.merge(cell)
	for r: Rect2i in [home_rect, corp_rect]:
		if r.size != Vector2i.ZERO:
			box = r if box.size == Vector2i.ZERO else box.merge(r)
	return box


func _lay_stations(sites: Array) -> void:
	var home_c: Vector2 = Vector2(home_rect.position) + Vector2(home_rect.size) * 0.5
	var corp_c: Vector2 = Vector2(corp_rect.position) + Vector2(corp_rect.size) * 0.5
	if home_rect.size == Vector2i.ZERO or corp_rect.size == Vector2i.ZERO:
		problems.append("the city has no %s or no %s HQ" % [cfg.home_territory, cfg.corp_territory])
		return
	_add_hq(KIND_HOME, 0, our_row, home_rect, corp_c)
	var by_key: Dictionary = {}
	for s in sites:
		by_key[int(s["col"]) * 100 + int(s["row"])] = String(s["id"])
	var keys: Array = by_key.keys()
	IdSort.sort_ids(keys)
	for k in keys:
		var col: int = int(k) / 100
		var row: int = int(k) % 100
		if col == tiers + 1:
			_add_hq(KIND_CORP, col, row, corp_rect, home_c)
			site_keys[by_key[k]] = int(k)
			places[int(k)]["id"] = by_key[k]
			continue
		var aim: Vector2 = _aim(home_c, corp_c, float(col), float(row))
		var p: Dictionary = _building_near(aim, cfg.station_search_lots, {})
		if p.is_empty():
			problems.append("site %s: no building within %d lots of %s" % [by_key[k], cfg.station_search_lots, aim.floor()])
			continue
		p.merge({"key": int(k), "col": col, "row": row, "kind": KIND_SITE, "id": by_key[k]}, true)
		places[int(k)] = p
		site_keys[by_key[k]] = int(k)
		_taken[int(p["cell_idx"])] = int(k)
	for row in n_ch:
		if row == our_row:
			continue
		var aim2: Vector2 = _aim(home_c, corp_c, 0.0, float(row))
		var d: Vector2i = _street_near(aim2.floor(), cfg.station_search_lots * 2)
		if not _is_street(d):
			problems.append("junction row %d: no street within %d lots" % [row, cfg.station_search_lots * 2])
			continue
		places[row] = {"key": row, "col": 0, "row": row, "kind": KIND_JUNCTION, "id": "", "lot": d, "cell": Rect2i(d, Vector2i.ONE),
			"pos": Vector2(d) + Vector2(0.5, 0.5), "door": d, "bid": "%d:%d" % [d.x, d.y], "cell_idx": -1}


## The aim point of station (col, row): on the line from our HQ (col 0, row our_row) to the corp HQ (col tiers + 1, the
## middle row), avenues `station_row_lots` apart across it (BRaidStage.station_lot's form).
func _aim(home: Vector2, corp: Vector2, col: float, row: float) -> Vector2:
	var f: float = col / float(maxi(1, tiers + 1))
	var ax: Vector2 = corp - home
	var across: Vector2 = ax.orthogonal().normalized() if ax.length() > 0.0 else Vector2.DOWN
	var mid: float = lerpf(float(our_row), float(n_ch / 2), f)
	return home.lerp(corp, f) + across * (row - mid) * cfg.station_row_lots


func _add_hq(kind: String, col: int, row: int, r: Rect2i, toward: Vector2) -> void:
	var d: Vector2i = _door_of(r, toward, cfg.station_search_lots)
	if not _is_street(d):
		problems.append("%s HQ: no street round its lots" % kind)
	places[col * 100 + row] = {"key": col * 100 + row, "col": col, "row": row, "kind": kind, "id": "", "lot": r.position, "cell": r,
		"pos": Vector2(r.position) + Vector2(r.size) * 0.5, "door": d, "bid": "%d:%d" % [r.position.x, r.position.y], "cell_idx": -1}


## The nearest free building cell to `aim` (cell centers by squared distance, ties by top-left lot j then i) whose door
## is on the main network and which keeps off both HQs; `skip` = cell indices not to take. {} when none in `reach`.
func _building_near(aim: Vector2, reach: int, skip: Dictionary) -> Dictionary:
	var a: Vector2i = Vector2i(aim.floor())
	var seen: Dictionary = {}
	var best: Dictionary = {}
	var best_s: float = INF
	for j in range(a.y - reach, a.y + reach + 1):
		for i in range(a.x - reach, a.x + reach + 1):
			var k: int = int(_cell_at.get(Vector2i(i, j), -1))
			if k < 0 or seen.has(k) or _taken.has(k) or skip.has(k):
				continue
			seen[k] = true
			var r: Rect2i = cells[k]
			if r.grow(1).intersects(home_rect) or r.grow(1).intersects(corp_rect):
				continue
			var c: Vector2 = Vector2(r.position) + Vector2(r.size) * 0.5
			var s: float = c.distance_squared_to(aim)
			# whether it is the nearest comes first: the street beside it takes far longer to look at
			if s > best_s or (s == best_s and not (r.position.y < (best["lot"] as Vector2i).y or (r.position.y == (best["lot"] as Vector2i).y and r.position.x < (best["lot"] as Vector2i).x))):
				continue
			var d: Vector2i = _door_of(r, c, 1)
			if not _is_street(d):
				continue
			if cfg.site_on_straight_run and not fronts_run(r, cfg.site_run_layers):
				continue
			best_s = s
			best = {"lot": r.position, "cell": r, "pos": c, "door": d, "bid": "%d:%d" % [r.position.x, r.position.y], "cell_idx": k}
	return best


## RC4 (`site_on_straight_run`): true when building cell `r` stands beside a straight main-network street long enough
## for a `layers`-layer netrun walk (layers x room_pitch_lots + 1 lots) that ends at it: a street lot sharing an edge with
## `r`, along that edge's axis, with at least i straight street lots behind it and walk - 1 - i ahead, for an index i of
## the last layer's step window (BStreetRun.end_slot's), either way along the street.
func fronts_run(r: Rect2i, layers: int) -> bool:
	var need: int = ceili(float(layers) * cfg.room_pitch_lots) + 1
	var t: float = (float(layers) - 0.5) / float(maxi(layers, 1)) * float(need - 1)
	var lo: int = maxi(0, ceili(t - BStreetRun.step_reach(self) - 0.0001))
	for j in range(r.position.y - 1, r.end.y + 1):
		for i in range(r.position.x - 1, r.end.x + 1):
			var l := Vector2i(i, j)
			if r.has_point(l) or not _is_street(l):
				continue
			var axes: Array[Vector2i] = []
			if j >= r.position.y and j < r.end.y:
				axes.append(Vector2i(0, 1))
			if i >= r.position.x and i < r.end.x:
				axes.append(Vector2i(1, 0))
			for ax in axes:
				var back: int = 0
				var q: Vector2i = l - ax
				while _is_street(q) and back < need:
					back += 1
					q -= ax
				var ahead: int = 0
				q = l + ax
				while _is_street(q) and ahead < need:
					ahead += 1
					q += ax
				for at in range(lo, need):
					if (back >= at and ahead >= need - 1 - at) or (ahead >= at and back >= need - 1 - at):
						return true
	return false


## The street lot of the main network on the rings round `r` (out to `reach` lots) nearest `toward`, ties by lot (j,
## then i); NO_LOT when none.
func _door_of(r: Rect2i, toward: Vector2, reach: int) -> Vector2i:
	for g in range(1, reach + 1):
		var gr: Rect2i = r.grow(g)
		var best := NO_LOT
		var best_s: float = INF
		for j in range(gr.position.y, gr.end.y):
			for i in range(gr.position.x, gr.end.x):
				if j != gr.position.y and j != gr.end.y - 1 and i != gr.position.x and i != gr.end.x - 1:
					continue
				var l := Vector2i(i, j)
				if not _is_street(l):
					continue
				var s: float = (Vector2(l) + Vector2(0.5, 0.5)).distance_squared_to(toward)
				if s < best_s:
					best_s = s
					best = l
		if _is_street(best):
			return best
	return NO_LOT


## The main-network street lot nearest `at` (rings outward, row order inside a ring); NO_LOT when none in `reach`.
func _street_near(at: Vector2, reach: int) -> Vector2i:
	var a := Vector2i(at)
	for g in reach + 1:
		for j in range(a.y - g, a.y + g + 1):
			for i in range(a.x - g, a.x + g + 1):
				if maxi(absi(i - a.x), absi(j - a.y)) != g:
					continue
				if _is_street(Vector2i(i, j)):
					return Vector2i(i, j)
	return NO_LOT


func _is_street(l: Vector2i) -> bool:
	if not rect.has_point(l):
		return false
	return street[(l.y - rect.position.y) * rect.size.x + (l.x - rect.position.x)] == 1


## `kind` reduced to its largest 4-connected street network (ties: the one holding the lowest lot index).
static func _main_network(kind: PackedByteArray, r: Rect2i) -> PackedByteArray:
	var n: int = r.size.x * r.size.y
	var label := PackedInt32Array()
	label.resize(n)
	label.fill(-1)
	var best: int = -1
	var best_n: int = 0
	var lab: int = 0
	for k in n:
		if kind[k] != 1 or label[k] >= 0:
			continue
		var cnt: int = 0
		var queue: Array[int] = [k]
		label[k] = lab
		var head: int = 0
		while head < queue.size():
			var c: int = queue[head]
			head += 1
			cnt += 1
			var x: int = c % r.size.x
			var y: int = c / r.size.x
			for d in NBRS:
				var nx: int = x + d.x
				var ny: int = y + d.y
				if nx < 0 or ny < 0 or nx >= r.size.x or ny >= r.size.y:
					continue
				var q: int = ny * r.size.x + nx
				if kind[q] == 1 and label[q] < 0:
					label[q] = lab
					queue.append(q)
		if cnt > best_n:
			best_n = cnt
			best = lab
		lab += 1
	var out := PackedByteArray()
	out.resize(n)
	for k in n:
		out[k] = 1 if label[k] == best and best >= 0 else 0
	return out


# ---------------------------------------------------------------- walks

## The real street walk (lots, door to door) from station key `a` to station key `b` (shortest by street steps;
## lowest-index neighbor first on ties); [] when either has no place.
func walk(a: int, b: int) -> Array[Vector2i]:
	var key: String = "%d>%d" % [a, b]
	if _walks.has(key):
		return _walks[key]
	var out: Array[Vector2i] = []
	if not places.has(a) or not places.has(b):
		return out
	var from: Vector2i = places[a]["door"]
	var to: Vector2i = places[b]["door"]
	out = _lot_walk(from, to)
	_walks[key] = out
	return out


## The route's real street walk: the walks between its stations ([[col, row], ...], first to last) joined.
func route_walk(path: Array) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for i in range(1, path.size()):
		var seg: Array[Vector2i] = walk(int(path[i - 1][0]) * 100 + int(path[i - 1][1]), int(path[i][0]) * 100 + int(path[i][1]))
		for k in seg.size():
			if k == 0 and not out.is_empty():
				continue
			out.append(seg[k])
	return out


## RS1b (compact raids): the lot each stop of route `stops` (ids, "HQ" last) is raided at on the compact local graph:
## the real street walk from the first stop's door to our HQ's door, stop i at walk step i x `raid_stop_spacing_lots`
## (the first stop at its real door; a walk shorter than the route puts the last stops on its end). Pure and
## deterministic (the walk is cached, ties break lowest neighbor first). id -> Vector2i; {} when compact is off, the
## route is only the HQ, or either end has no place (the stops then keep their real doors).
func compact_lots(stops: Array, our_row: int) -> Dictionary:
	var out: Dictionary = {}
	if not cfg.raid_compact or stops.size() < 2:
		return out
	var tp: Dictionary = site_place(String(stops[0]))
	var home: Dictionary = place_at(0, our_row)
	if tp.is_empty() or home.is_empty():
		return out
	var w: Array[Vector2i] = walk(int(tp["key"]), int(home["key"]))
	if w.is_empty():
		return out
	var idx: Array[int] = compact_steps(stops, w)
	for i in stops.size():
		out[String(stops[i])] = w[idx[i]]
	return out


## RS1b: the walk step of each stop on the compact graph: stop i's real step along `w` (the first walk lot within
## `route_pass_lots` of its door; our HQ = the walk's end), pulled in so it lies at most `raid_stop_spacing_lots` and at
## least 1 step after the stop before it (the first stop at step 0), never past the walk's end. A compact leg is never
## longer than the real one. Pure.
func compact_steps(stops: Array, w: Array[Vector2i]) -> Array[int]:
	var out: Array[int] = []
	var last: int = w.size() - 1
	for i in stops.size():
		if i == 0:
			out.append(0)
			continue
		var real: int = last
		if i < stops.size() - 1:
			var pl: Dictionary = site_place(String(stops[i]))
			real = last
			if not pl.is_empty():
				var door: Vector2i = pl["door"]
				for k in w.size():
					if maxi(absi(w[k].x - door.x), absi(w[k].y - door.y)) <= cfg.route_pass_lots:
						real = k
						break
		out.append(mini(last, maxi(out[i - 1] + 1, mini(real, out[i - 1] + cfg.raid_stop_spacing_lots))))
	return out


## RS1b: the route's two off-map ends as seams for the view / art: {corp: {lot, dir}, home: {lot, dir}}. `lot` is the
## compact graph's end lot on that side (the first stop's lot, the last stop's lot), `dir` the unit vector from it
## toward the real corporation HQ / our real HQ (the way the edge path leaves the map). {} when the stops are not on a
## compact graph (`compact_lots` empty).
func route_ends(stops: Array, our_row: int) -> Dictionary:
	var lots: Dictionary = compact_lots(stops, our_row)
	if lots.is_empty():
		return {}
	var a: Vector2i = lots[String(stops[0])]
	var b: Vector2i = lots[String(stops[-1])]
	return {
		"corp": {"lot": a, "dir": _toward(a, corp_rect)},
		"home": {"lot": b, "dir": _toward(b, home_rect)},
	}


func _toward(from: Vector2i, r: Rect2i) -> Vector2:
	var d: Vector2 = Vector2(r.position) + Vector2(r.size) * 0.5 - (Vector2(from) + Vector2(0.5, 0.5))
	return d.normalized() if d.length() > 0.0 else Vector2.ZERO


func _lot_walk(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if not _is_street(from) or not _is_street(to):
		return out
	var dist: Dictionary = {to: 0}
	var queue: Array[Vector2i] = [to]
	var head: int = 0
	while head < queue.size() and not dist.has(from):
		var c: Vector2i = queue[head]
		head += 1
		for d in NBRS:
			var nb: Vector2i = c + d
			if _is_street(nb) and not dist.has(nb):
				dist[nb] = int(dist[c]) + 1
				queue.append(nb)
	if not dist.has(from):
		return out
	var at: Vector2i = from
	out.append(at)
	while at != to:
		for d in NBRS:
			var nb: Vector2i = at + d
			if dist.has(nb) and int(dist[nb]) == int(dist[at]) - 1:
				at = nb
				break
		out.append(at)
	return out


# ---------------------------------------------------------------- raids

## The city-mode layout of raid route `rt` (BCampaignRaid.route_for / site_route: `path` of stations, `small`, `sites`
## with their route `idx`) with `lanes` paths on a `w` x `h` grid; `rcfg` = the raid levers (the validator's). A road raid
## cuts the window holding the route's real walk (cells grow from `raid_cell_lots_min` until it fits) with path A through
## the route's stations; a site raid cuts the window of `site_raid_cell_lots` round the target's building. Refused cuts
## are retried coarser (`raid_cut_retries` lots more), then with fewer lanes, then as a plain farthest-entry cut; the
## result is always real city. `at_lot` (RS1b, compact raids): a real street lot the board is cut round instead of the
## target's own door (NO_LOT = the door). Returns {"layout": page form, "city": {"origin": [i, j], "cell_lots": int}, "errors":
## the validator's refusals of the returned layout ([] = legal), "tries": [reason per refused try]}.
func raid_layout(rt: Dictionary, lanes: int, w: int, h: int, rcfg: BRaidConfigData, at_lot: Vector2i = NO_LOT) -> Dictionary:
	var path: Array = rt.get("path", [])
	var small: bool = bool(rt.get("small", false))
	var stops: Array = []
	for p in path:
		var pl: Dictionary = place_at(int(p[0]), int(p[1]))
		stops.append(pl["door"] if not pl.is_empty() else NO_LOT)
	var target: Dictionary = place_at(int(path[-1][0]), int(path[-1][1])) if not path.is_empty() else {}
	var hq_lot: Vector2i = target["door"] if not target.is_empty() else NO_LOT
	if at_lot != NO_LOT:
		hq_lot = at_lot  # RS1b: the board is cut at its compact position
	var lots: Array[Vector2i] = []
	if not small:
		lots = route_walk(path)
	if lots.is_empty():
		lots.append(hq_lot)
	var lo := Vector2i(1 << 30, 1 << 30)
	var hi := Vector2i(-(1 << 30), -(1 << 30))
	for l in lots:
		lo = Vector2i(mini(lo.x, l.x), mini(lo.y, l.y))
		hi = Vector2i(maxi(hi.x, l.x), maxi(hi.y, l.y))
	var span: Vector2i = hi - lo + Vector2i.ONE
	var stretch: bool = not small and cfg.road_cut == BCityConfigData.CUT_LAST_STRETCH
	var cl0: int = cfg.site_raid_cell_lots if small else (cfg.raid_cell_lots_min if stretch else maxi(cfg.raid_cell_lots_min,
		maxi(ceili(float(span.x) / float(maxi(1, w - 1))), ceili(float(span.y) / float(maxi(1, h - 1))))))
	var mid: Vector2i = (lo + hi + Vector2i.ONE) / 2
	var tries: Array = []
	var plan: Array = []  # [cell lots, lanes, stops?, back (last stretch: lots walked back from the HQ to the window's middle), entry gap]
	# RB2 (designer 2026-11-20, "Entry gap 3 to 4 lots"): the whole ladder is tried at `raid_entry_gap`. Only where it leaves
	# no path (the window cannot hold the gap: an off-center HQ, no street cell far enough out on the border) is the gap
	# clamped, one lower at a time down to 1, and the ladder tried again.
	for gap in range(cfg.raid_entry_gap, 0, -1):
		if stretch:
			var back0: int = (w * cl0) / 2
			for k in cfg.raid_cut_retries + 1:
				plan.append([cl0, lanes, true, back0 + k * cl0, gap])
		else:
			for k in cfg.raid_cut_retries + 1:
				plan.append([cl0 + k, lanes, true, 0, gap])
		for n in range(lanes - 1, 0, -1):
			plan.append([cl0, n, true, (w * cl0) / 2, gap])
		plan.append([cl0, 1, false, (w * cl0) / 2, gap])
	var last: Dictionary = {}
	for t in plan:
		var cl: int = int(t[0])
		var cut_stops: Array = [] if small else stops
		if stretch:
			mid = _stretch_mid(lots, hq_lot, int(t[3]), cl, w, h)
		var origin := Vector2i(mid.x - (w * cl) / 2, mid.y - (h * cl) / 2)
		if stretch:
			cut_stops = _stretch_stops(lots, origin, cl, w, h)
		var lay: Dictionary = RaidCityCut.cut_lots(street, rect, origin, cl, w, h, hq_lot, cut_stops if bool(t[2]) else [], int(t[1]), int(t[4]),
			"city_%d_%s" % [city_seed, "_".join(PackedStringArray(path.map(func(p: Array) -> String: return "%d.%d" % [int(p[0]), int(p[1])])))], stretch or small)
		var stop_cells: Array = []
		for s in stops:
			stop_cells.append(RaidCityCut._lot_cell(s as Vector2i, origin, cl, w, h))
		lay.erase("stop_cells")
		if not small:
			lay["sites"] = _site_cells(rt, lay, stop_cells)
		var errs: Array[Dictionary] = RaidLayoutValidator.errors(lay, rcfg)
		last = {"layout": lay, "city": {"origin": [origin.x, origin.y], "cell_lots": cl}, "errors": errs, "tries": tries, "stop_cells": stop_cells}
		if errs.is_empty():
			return last
		tries.append("%d lots x %d lanes%s: %s" % [cl, int(t[1]), "" if bool(t[2]) else " (no stops)", ", ".join(PackedStringArray(RaidLayoutValidator.rule_ids(errs)))])
	return last


## The fixed road cells of the route's sites on cut `lay` (RaidGrid.build takes them over the `f` places): each route site
## on the cell of its station where that cell is on path A and is neither the HQ nor an entry, distinct; [] (the `f`
## places) when any site has no such cell.
## The whole route's real street walk as a polyline (lot centers, source first), for the city map's route line.
func route_polyline(path: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for l in route_walk(path):
		out.append(Vector2(l) + Vector2(0.5, 0.5))
	return out


## Last stretch: the window's middle lot, `back` lots walked back from the HQ along the route walk `lots`, kept so the
## HQ stands at least one cell inside the `w` x `h` window of `cl`-lot cells.
func _stretch_mid(lots: Array[Vector2i], hq: Vector2i, back: int, cl: int, w: int, h: int) -> Vector2i:
	var m: Vector2i = lots[maxi(0, lots.size() - 1 - back)]
	var hw: int = (w * cl) / 2
	var hh: int = (h * cl) / 2
	# COV2: the HQ's cell index along an axis is (hq - mid + half) / cl and must lie in [1, n - 2], so the low bound is
	# hq + half - (n - 1) x cl + 1. The old hq - half + cl + 1 equals it only for an even n: an odd board never let the HQ sit
	# on its second-to-last row, so a route coming straight down a 5-row board entered 2 cells from the HQ (entry_in_camp).
	return Vector2i(clampi(m.x, hq.x + hw - (w - 1) * cl + 1, hq.x + hw - cl), clampi(m.y, hq.y + hh - (h - 1) * cl + 1, hq.y + hh - cl))


## Last stretch: the route walk's lots from where it last enters the window (on the board edge) to the HQ: path A follows
## the real route there; the whole walk when it never leaves the window.
func _stretch_stops(lots: Array[Vector2i], origin: Vector2i, cl: int, w: int, h: int) -> Array:
	var from: int = 0
	for i in lots.size():
		if RaidCityCut._lot_cell(lots[i], origin, cl, w, h) < 0:
			from = i + 1
	var out: Array = []
	for i in range(from, lots.size()):
		out.append(lots[i])
	return out


func _site_cells(rt: Dictionary, lay: Dictionary, stop_cells: Array) -> Array:
	var ps: Array = lay["paths"]
	if ps.is_empty():
		return []
	var w: int = int(lay["W"])
	var a: Dictionary = {}
	for c in (ps[0] as Dictionary)["cells"]:
		a[int(c[1]) * w + int(c[0])] = true
	var bad: Dictionary = {int(lay["hq"][1]) * w + int(lay["hq"][0]): true}
	for p in ps:
		var e: Array = (p as Dictionary)["cells"][0]
		bad[int(e[1]) * w + int(e[0])] = true
	var out: Array = []
	for s in rt.get("sites", []):
		var i: int = int((s as Dictionary).get("idx", -1))
		if i < 0 or i >= stop_cells.size():
			return []
		var c: int = int(stop_cells[i])
		if c < 0 or not a.has(c) or bad.has(c):
			return []
		bad[c] = true
		out.append([c % w, c / w])
	return out


# ---------------------------------------------------------------- netrun streets and rooms

## The netrun street of site `id` for a street of `layers` layers: the real street walk (lots) into the site's building
## from the station before it on its avenue (col - 1, the junction / our HQ at col 0), walked further back along the
## avenue while it is shorter than `layers` x `room_pitch_lots` + 1 lots, then cut to that length (ending at the site's
## door). The Solace HQ's street comes in from the last tier's middle station. [] when the site has no place.
## RC3 (`straight_run`): the run's street lots instead (BStreetRun.pick, start to end).
func netrun_street(id: String, layers: int) -> Array[Vector2i]:
	var key: int = int(site_keys.get(id, -1))
	var out: Array[Vector2i] = []
	if key < 0:
		return out
	if cfg.straight_run:
		out.assign(run_of(id, layers).get("cells", []))
		return out
	var need: int = ceili(float(layers) * cfg.room_pitch_lots) + 1
	var row: int = key % 100
	var chain: Array[int] = [key]  # the site, then the stations back along its avenue to our HQ
	for col in range(key / 100 - 1, 0, -1):
		if places.has(col * 100 + row):
			chain.append(col * 100 + row)
	if row != our_row and places.has(row):
		chain.append(row)  # the junction of its avenue on the border road
	chain.append(our_row)  # our HQ (col 0)
	for i in range(1, chain.size()):
		if out.size() >= need:
			break
		var seg: Array[Vector2i] = walk(chain[i], chain[i - 1]).duplicate()  # the walk is cached: never append to it
		if seg.is_empty():
			break
		for k in range(1, out.size()):
			seg.append(out[k])
		out = seg
	if out.size() > need:
		out = out.slice(out.size() - need)
	return out


## The netrun street's polyline for the camera (lot centers, first layer first).
func street_polyline(id: String, layers: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for l in netrun_street(id, layers):
		out.append(Vector2(l) + Vector2(0.5, 0.5))
	return out


## The room of node `node` of `s` (a StreetState of site `id`): {"lot": Vector2i (its cell's top-left lot), "cell":
## Rect2i (its footprint), "pos": Vector2 (center, lots), "street": Vector2i (the street lot of the netrun street in
## front), "along": int (that lot's index on the street), "bid": "i:j" (an underground room: "u:i:j"), "building": bool
## (a drawn building above grade), "underground": bool (RC2: a room below grade under open land), "depth_bu": float (how
## far below grade an underground room reaches, BU; 0 above grade), "height_bu": float (an above-grade room's roof, BU;
## 0 below grade), "anchor": int (RC2b: the index on the netrun street of the lot the room stands by, among the lots within
## `room_search_lots` of its `along`; the step span is measured between anchors)}; {} when the node or the site is unknown. Neither flag set: nothing in reach, the street lot itself.
func room_lot(id: String, s: StreetState, node: int) -> Dictionary:
	return rooms(id, s).get(node, {})


## Every room of street `s` of site `id` (node id -> room_lot's record). Layer l (1-based) of D stands at
## (l - 0.5) / D along the netrun street; rows 0-1 on its left, 2-3 on its right (facing the site), odd rows a lot
## further on; each room takes the nearest free drawn building on its side within `room_search_lots` (centers by
## squared distance, ties by top-left lot), else (RC2, `underground_rooms`) an underground room under the nearest free
## open lot in that reach (ties by lot), else the search widens (`room_search_steps`). The last layer's first node is the
## site's own building. No building or open lot is shared. Then the frame rule (`_bound_frames`) bounds every street
## frame's combined span.
func rooms(id: String, s: StreetState) -> Dictionary:
	var ck: String = "%s/%d/%d/%d" % [id, s.seed, s.st, s.layers.size()]
	if _rooms.has(ck):
		return _rooms[ck]
	if cfg.straight_run:
		return _run_rooms(id, s, ck)
	var out: Dictionary = {}
	var D: int = s.layers.size()
	var st: Array[Vector2i] = netrun_street(id, D)
	var own: Dictionary = site_place(id)
	if st.is_empty() or D == 0:
		return out
	var used: Dictionary = {}  # cell index -> true (buildings)
	var used_lots: Dictionary = {}  # lot -> true (underground rooms)
	var seek: Dictionary = {}  # node id -> [aim, at, side_dir] (the frame rule's re-pick)
	for layer_i in D:
		var a: int = clampi(roundi((float(layer_i) + 0.5) / float(D) * float(st.size() - 1)), 0, st.size() - 1)
		var nodes: Array = s.layers[layer_i]
		for n in nodes:
			var nd: StreetNodeState = n
			if layer_i == D - 1 and nd == nodes[0] and not own.is_empty() and own["kind"] == KIND_SITE:
				out[nd.id] = {"lot": own["lot"], "cell": own["cell"], "pos": own["pos"], "street": st[-1], "along": st.size() - 1, "bid": own["bid"],
					"building": true, "underground": false, "depth_bu": 0.0, "height_bu": _top(int(own["cell_idx"])), "own": true,
					"anchor": _anchor_near(st, own["pos"], st.size() - 1)}
				used[int(own["cell_idx"])] = true
				continue
			var ai: int = clampi(a + (nd.row % 2), 0, st.size() - 1)
			var here: Vector2i = st[ai]
			var dir: Vector2i = st[mini(ai + 1, st.size() - 1)] - st[maxi(ai - 1, 0)]
			var left := Vector2(dir.y, -dir.x).normalized() if dir != Vector2i.ZERO else Vector2.UP
			var side: float = -1.0 if nd.row < ROOM_ROWS / 2 else 1.0
			var aim: Vector2 = Vector2(here) + Vector2(0.5, 0.5) - left * side * 1.5
			var at: Vector2 = Vector2(here) + Vector2(0.5, 0.5)
			seek[nd.id] = [aim, at, -left * side]
			var rec: Dictionary = {}
			for step in range(1, cfg.room_search_steps + 1):
				rec = _room_building(aim, at, -left * side, used, cfg.room_search_lots * step)
				if rec.is_empty() and cfg.underground_rooms:
					rec = _room_open(aim, at, -left * side, used_lots, cfg.room_search_lots * step)
				if not rec.is_empty():
					break
			if rec.is_empty():
				rec = {"lot": here, "cell": Rect2i(here, Vector2i.ONE), "pos": at, "bid": "%d:%d" % [here.x, here.y], "building": false,
					"underground": false, "depth_bu": 0.0, "height_bu": 0.0}
			elif bool(rec["underground"]):
				_mark_lots(used_lots, rec["cell"], true)
			else:
				used[int(rec["cell_idx"])] = true
			rec["street"] = here
			rec["along"] = ai
			rec["anchor"] = _anchor_near(st, rec["pos"], ai)
			out[nd.id] = rec
	var ctx: Dictionary = _step_ctx(s, st)
	_bound_steps(ctx, out, seek, used, used_lots)
	_bound_frames(s, out, seek, used, ctx)
	for nid in out:
		(out[nid] as Dictionary).erase("cell_idx")
		(out[nid] as Dictionary).erase("own")
	_rooms[ck] = out
	return out


# ---------------------------------------------------------------- RC3: the straight street run

## RC3: the straight run of netrun `id` for `layers` layers (BStreetRun.pick: the contract's cells, dir, frontage_side,
## frontage, near_side, plus "seats", "park", "own_i", "door_d", "reach"); cached; {} when the site has no place.
## RC4b: `web` ([node id, row] pairs a layer, web_of) is the real web the seat check uses when `run_seat_real_web` is on
## (the measured candidate; the run then depends on the web, so every caller must pass it); ignored otherwise.
func run_of(id: String, layers: int, web: Array = []) -> Dictionary:
	var key: String = "%s/%d" % [id, layers]
	if cfg.run_seat_real_web and web.size() == layers:
		key += "/" + var_to_str(web).sha256_text()
	if not _runs.has(key):
		_runs[key] = BStreetRun.pick(self, id, layers, web)
	return _runs[key]


## RC4b: street `s`'s web as BStreetRun reads it: per layer [node id, row] pairs in the layer's order.
static func web_of(s: StreetState) -> Array:
	var layers: Array = []
	for nodes in s.layers:
		var row: Array = []
		for n in nodes:
			row.append([(n as StreetNodeState).id, (n as StreetNodeState).row])
		layers.append(row)
	return layers


## RC3: the OPEN_* kind of lot `l` (OPEN_NONE when not known).
func open_kind_at(l: Vector2i) -> int:
	if open_kinds.size() != street.size() or not rect.has_point(l):
		return OPEN_NONE
	return open_kinds[(l.y - rect.position.y) * rect.size.x + (l.x - rect.position.x)]


## RC3: the ground (BU) at lot `l`: building cell `k`'s ground when k >= 0 (what the building stands on), else the ground
## under the lot's center; 0 when not known.
func ground_z(l: Vector2i, k: int = -1) -> float:
	if k >= 0 and k < cell_ground.size():
		return cell_ground[k]
	if ground.size() != street.size() or not rect.has_point(l):
		return 0.0
	return ground[(l.y - rect.position.y) * rect.size.x + (l.x - rect.position.x)]


func _run_rooms(id: String, s: StreetState, ck: String) -> Dictionary:
	var out: Dictionary = {}
	var layers: Array = web_of(s)
	var run: Dictionary = run_of(id, s.layers.size(), layers)
	if run.is_empty() or s.layers.is_empty():
		return out
	var got: Dictionary = BStreetRun.place_rooms(self, run, layers, true)
	run_widened += int(got["widened"])
	step_fallbacks += int(got["street"])
	run_stacked += int(got["stacked"])
	if bool(got.get("short", false)):
		final_short += 1
	out = got["recs"]
	for nid in out:
		(out[nid] as Dictionary).erase("own")
	BStreetRun.seat_units(self, out)
	_rooms[ck] = out
	return out


## RC3, the street contract art's plate view builds on (art's draft, docs/handoff/STATE_screens.md RC3) for street `s` of
## netrun `id` ({} in RC2b mode or when the site has no place):
## - "cells": Array[Vector2i], the run's street lots in order (start -> end, the end nearer the site's door);
## - "dir": Vector2i, the unit step along the run; "frontage_side": +1 / -1, the frontage lies at cell + side x
##   Vector2i(-dir.y, dir.x);
## - "frontage": per run lot in order {lot, x_along_bu (run index x lot_bu), width_bu, ground_z_bu (the building's ground,
##   else the lot's), top_bu (the drawn roof above that ground, 0 = no building), floors, drawn, open_kind ("" | park |
##   plaza | lawn), bid (the building's "i:j", "" = none), prism_key (the building's base prism in the city view's model,
##   -1 = none), base_y_bu (that prism's world y0; else ground_z_bu)};
## - "rooms": per node in id order {node, lot (the frontage lot of a frontage room or basement / plaza; the street lot of a
##   subway / utility room or a street fallback), x_along_bu (on the frontage axis: run index x lot_bu, underground rooms
##   too), place (frontage | underground | street), storey (frontage rooms, always < the building's floors; 0 otherwise),
##   under_kind ("" | basement | subway | utility | plaza; art maps it to a room kit), depth_bu (0 above grade), tier (-1
##   above grade; 0 subway / utility under the road; 1 the lower drop: basements and plazas), cell (the run street lot it
##   stands by), slot_x_bu (reserved for art's slots within a tier: null), slot (PG8a's box, {} above grade), unit (S8R:
##   a frontage room's real S5 storey box, BStreetRun.seat_units; {} without S5 data)};
## - "links": [[node, option], ...] along the walk (by node id, then option id);
## - "near_side": {"lots": the lots between the camera side and the street (`near_side_lots` deep, no street lots),
##   "cells": the building cells on them (Rect2i, by cell index)};
## - "section": {"grade_bu": per run lot the grade at the near curb (mean of the run lot's and its near-side neighbor's
##   ground), "near_lots": the flattened near-side lots}; the view derives the cut extents;
## - "run_id": "i:j/dx:dy/side" (first lot, dir, frontage side: stable while roofs change); "center_lot": the run's middle
##   lot (the frame center);
## - "junction": PackedByteArray per run lot, 1 where the street lot meets a cross street (what underground_edge reads, so
##   `underground_for(street_run(id, s))` equals `underground_of(id, s)`).
func street_run(id: String, s: StreetState) -> Dictionary:
	if not cfg.straight_run or s == null:
		return {}
	var ck: String = "%s/%d/%d/%d" % [id, s.seed, s.st, s.layers.size()]
	if _street_runs.has(ck):
		return _street_runs[ck]
	var run: Dictionary = run_of(id, s.layers.size(), web_of(s))
	if run.is_empty():
		return {}
	var recs: Dictionary = rooms(id, s)
	var ids: Array = recs.keys()
	IdSort.sort_ids(ids)
	var rooms_out: Array = []
	for nid in ids:
		var r: Dictionary = recs[nid]
		rooms_out.append({"node": int(nid), "lot": r.get("front_lot", r["lot"]) if String(r["place"]) == BStreetRun.PLACE_FRONTAGE else r["lot"],
			"x_along_bu": r["x_along_bu"], "place": r["place"], "storey": r["storey"], "under_kind": r["under_kind"], "depth_bu": r["depth_bu"],
			"tier": r["tier"], "cell": r["run_cell"], "slot_x_bu": null, "slot": r.get("slot", {}), "unit": r.get("unit", {})})
	var links: Array = []
	for n in s.nodes():
		var opts: Array[int] = []
		for l in n.links:
			if s.node(l) != null:
				opts.append(l)
		IdSort.sort_ids(opts)
		for o in opts:
			links.append([n.id, o])
	links.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) < int(b[0]) or (int(a[0]) == int(b[0]) and int(a[1]) < int(b[1])))
	var out: Dictionary = {"cells": run["cells"], "dir": run["dir"], "frontage_side": run["frontage_side"], "frontage": run["frontage"],
		"rooms": rooms_out, "links": links, "near_side": run["near_side"], "section": run["section"], "run_id": run["run_id"],
		"center_lot": run["center_lot"], "junction": run["junction"]}
	if final_stretch:
		# PZ2B: the run lot of each layer (first layer first), what the view frames; PZ2E: several layers may share a lot
		# (place_final's sub-columns), so each layer's lot comes from its rooms ("column")
		var cols: Array = BStreetRun.final_columns(run, s.layers.size())["cols"]
		var got: Array = []
		got.resize(cols.size())
		got.fill(-1)
		for nid in ids:
			var r2: Dictionary = recs[nid]
			if r2.has("column") and int(r2.get("layer", -1)) >= 0 and int(r2["layer"]) < got.size():
				got[int(r2["layer"])] = maxi(int(got[int(r2["layer"])]), int(r2["column"]))
		for l in got.size():
			if int(got[l]) < 0:
				got[l] = cols[l]
		out["columns"] = got
	_street_runs[ck] = out
	return out


## PG8a: the underground planner's edge (Underground's contract) for street run `run`: per run lot the frontage building, its
## roof and floors, open land, a cross street, the corp precinct, and the metro / undercity tunnel under it.
func underground_edge(run: Dictionary) -> Dictionary:
	var cells: Array[Vector2i] = run["cells"]
	var lots: Array = []
	for i in cells.size():
		var fr: Dictionary = run["frontage"][i]
		var lot_rec := {"bid": String(fr["bid"]), "top_bu": float(fr["top_bu"]), "floors": int(fr["floors"]), "open": String(fr["open_kind"]) != "",
			"junction": int(run["junction"][i]) == 1, "corp": corp_rect.has_point(fr["lot"]), "metro": _lot_byte(metro_lots, cells[i]),
			"tunnel": _lot_byte(tunnel_lots, cells[i]) == 1}
		var ci := cell_index_at(fr["lot"])
		if String(fr["bid"]) != "" and ci >= 0 and ci < cell_basements.size():
			lot_rec["basements"] = int(cell_basements[ci])
		lots.append(lot_rec)
	return {"key": "%s/%d" % [run["run_id"], cells.size()], "lot_m": lot_bu * m_per_bu, "lots": lots}


## S8R: what runs under lot `l` from the A2 rails (`metro_lots`: 0 none, 1 a metro line or rail tunnel, 2 a station; 0 when
## the city gave no raster, golden mode).
func metro_at(l: Vector2i) -> int:
	return _lot_byte(metro_lots, l)


func _lot_byte(raster: PackedByteArray, l: Vector2i) -> int:
	if raster.size() != street.size() or not rect.has_point(l):
		return 0
	return raster[(l.y - rect.position.y) * rect.size.x + (l.x - rect.position.x)]


## PG8a: the underground planner of street run `run` (cached), or null when it is off (metre scale or lot size unknown, or
## `enabled` false in city_underground.tres).
func underground_for(run: Dictionary) -> Underground:
	if m_per_bu <= 0.0 or lot_bu <= 0.0 or run.is_empty():
		return null
	var c: CityUndergroundConfigData = underground_cfg if underground_cfg != null else load(CityUndergroundConfigData.CONFIG_PATH)
	if not c.enabled:
		return null
	var edge: Dictionary = underground_edge(run)
	var key: String = "%s/%d" % [edge["key"], c.get_instance_id()]
	if not _undergrounds.has(key):
		_undergrounds[key] = Underground.make(edge, c, city_seed)
	return _undergrounds[key]


## PG8a, for art's section view (read-only): the strata and room boxes (Underground) under street `s` of netrun `id`;
## null in golden mode, with no run, or with the planner off. `to_dict()` gives them as plain data.
func underground_of(id: String, s: StreetState) -> Underground:
	if not cfg.straight_run or s == null:
		return null
	return underground_for(run_of(id, s.layers.size(), web_of(s)))


## RC2: the street frames of a `depth`-layer street, each the layer indices (0-based, ascending) one frame shows: the
## frame centered as BStreetStage.focus_layer centers it for every current layer, `frame_layers` wide; no duplicates.
func frames(depth: int) -> Array[PackedInt32Array]:
	var out: Array[PackedInt32Array] = []
	var seen: Dictionary = {}
	var half: float = cfg.frame_layers * 0.5
	var lead: float = half - 0.5
	var hi: float = maxf(lead, float(depth - 1) - lead)
	for cur in range(-1, depth):
		var focus: float = clampf(float(cur) + lead, lead, hi)
		var w := PackedInt32Array()
		for li in depth:
			if absf(float(li) - focus) <= half:
				w.append(li)
		var key: String = str(w)
		if not w.is_empty() and not seen.has(key):
			seen[key] = true
			out.append(w)
	return out


## RC2: the span of every street frame of `s` (site `id`): [{"layers": PackedInt32Array, "above": the tallest
## above-grade room (BU), "below": the deepest underground room (BU), "span": above + below}], frames in order.
func frame_spans(id: String, s: StreetState) -> Array:
	return _spans(s, rooms(id, s))


func _spans(s: StreetState, recs: Dictionary) -> Array:
	var out: Array = []
	for w in frames(s.layers.size()):
		var above: float = 0.0
		var below: float = 0.0
		for li in w:
			for n in s.layers[li]:
				var r: Dictionary = recs.get((n as StreetNodeState).id, {})
				if r.is_empty():
					continue
				if bool(r["underground"]):
					below = maxf(below, float(r["depth_bu"]))
				elif bool(r["building"]):
					above = maxf(above, float(r.get("frame_bu", r["height_bu"])))
		out.append({"layers": w, "above": above, "below": below, "span": above + below})
	return out


## RC2, the height-frame rule (designer 2026-11-16: "If we find we get too much blank area because we have tall above
## ground building and tall below ground building ... build a rule to keep that sort of thing from happening"): in every
## frame holding an underground room whose span passes `frame_span_max_bu`, the frame's tallest above-grade room (not the
## site's own building; ties by node id) moves to the nearest free drawn building in reach low enough to fit (the lower
## candidate), as long as one exists; then the frame's underground rooms are clamped to the room left (never shallower
## than `underground_min_bu`). Rooms only ever get lower or shallower, so a frame fixed stays fixed.
func _bound_frames(s: StreetState, recs: Dictionary, seek: Dictionary, used: Dictionary, ctx: Dictionary) -> void:
	var cap: float = cfg.frame_span_max_bu
	for w in frames(s.layers.size()):
		var ids: Array[int] = []
		for li in w:
			for n in s.layers[li]:
				if recs.has((n as StreetNodeState).id):
					ids.append((n as StreetNodeState).id)
		IdSort.sort_ids(ids)
		while true:
			var below: float = 0.0
			for nid in ids:
				if bool(recs[nid]["underground"]):
					below = maxf(below, float(recs[nid]["depth_bu"]))
			if below <= 0.0:
				break
			var tall: int = -1
			var above: float = 0.0
			for nid in ids:
				var r: Dictionary = recs[nid]
				if bool(r["building"]) and float(r["height_bu"]) > above:
					above = float(r["height_bu"])
					tall = nid
			if above + below <= cap:
				break
			# The lower candidate: first one that fits beside the frame's underground rooms as they are, else one that fits
			# once they are clamped to the floor (only when the clamp alone cannot hold the bound).
			var fits: Array[float] = [cap - below]
			if above > cap - cfg.underground_min_bu:
				fits.append(cap - cfg.underground_min_bu)
			var moved: bool = false
			if tall >= 0 and not bool(recs[tall].get("own", false)) and seek.has(tall):
				var sk: Array = seek[tall]
				for room_for in fits:
					for step in range(1, cfg.room_search_steps + 1):
						var alt: Dictionary = _room_building(sk[0], sk[1], sk[2], used, cfg.room_search_lots * step, room_for,
							_anchor_filter(ctx, _allowed(ctx, recs, tall), int(recs[tall]["along"])))
						if not alt.is_empty():
							used.erase(int(recs[tall]["cell_idx"]))
							used[int(alt["cell_idx"])] = true
							alt["street"] = recs[tall]["street"]
							alt["along"] = recs[tall]["along"]
							alt["anchor"] = _anchor_near(ctx["st"], alt["pos"], int(alt["along"]))
							recs[tall] = alt
							moved = true
							break
					if moved:
						break
			if moved:
				continue
			for nid in ids:
				var r: Dictionary = recs[nid]
				if bool(r["underground"]):
					r["depth_bu"] = maxf(cfg.underground_min_bu, minf(float(r["depth_bu"]), cap - above))
			break


func _top(k: int) -> float:
	return tops[k] if k >= 0 and k < tops.size() else 0.0


func _mark_lots(d: Dictionary, r: Rect2i, v: bool) -> void:
	for j in range(r.position.y, r.end.y):
		for i in range(r.position.x, r.end.x):
			if v:
				d[Vector2i(i, j)] = true
			else:
				d.erase(Vector2i(i, j))


## The nearest free building to `aim` on the side `side_dir` of street point `at` (falls back to either side), not a
## station's building and not in `used`, whose roof is at most `max_top` BU.
func _room_building(aim: Vector2, at: Vector2, side_dir: Vector2, used: Dictionary, reach: int, max_top: float = INF, fits: Callable = Callable()) -> Dictionary:
	var a: Vector2i = Vector2i(aim.floor())
	var best: Dictionary = {}
	var best_s: float = INF
	var seen: Dictionary = {}
	for j in range(a.y - reach, a.y + reach + 1):
		for i in range(a.x - reach, a.x + reach + 1):
			var k: int = int(_cell_at.get(Vector2i(i, j), -1))
			if k < 0 or seen.has(k) or used.has(k) or _taken.has(k) or not drawn_building(k) or _top(k) > max_top:
				continue
			seen[k] = true
			var r: Rect2i = cells[k]
			var c: Vector2 = Vector2(r.position) + Vector2(r.size) * 0.5
			if fits.is_valid() and not bool(fits.call(c)):
				continue
			var s: float = c.distance_squared_to(aim)
			if (c - at).dot(side_dir) < 0.0:
				s += float(reach * reach * 4)  # the wrong side of the street only when this side has none
			if s < best_s or (s == best_s and (r.position.y < (best["lot"] as Vector2i).y or (r.position.y == (best["lot"] as Vector2i).y and r.position.x < (best["lot"] as Vector2i).x))):
				best_s = s
				best = {"lot": r.position, "cell": r, "pos": c, "bid": "%d:%d" % [r.position.x, r.position.y], "cell_idx": k, "building": true,
					"underground": false, "depth_bu": 0.0, "height_bu": _top(k)}
	return best


## RC2: true when lot `l` is open land an underground room may stand under: open in the city data (BCitySource
## OPEN_KINDS: park, lawn, plaza, bare or plain ground) or in a cell the view does not draw as a building (a garden pod,
## a low or small cell), never a street, an HQ or a station's building.
func open_lot(l: Vector2i) -> bool:
	if not rect.has_point(l) or home_rect.has_point(l) or corp_rect.has_point(l) or _is_street(l):
		return false
	var k: int = int(_cell_at.get(l, -1))
	if k >= 0:
		return not _taken.has(k) and not drawn_building(k)
	return open.size() == street.size() and open[(l.y - rect.position.y) * rect.size.x + (l.x - rect.position.x)] == 1


## RC2: the underground room under the nearest free open lot to `aim` within `reach` (Chebyshev), on the side `side_dir`
## of street point `at` first (lot centers by squared distance, ties by lot: row, then column). Its footprint is the
## `underground_lots` square from that lot east and south when all of it is open and free, else smaller (at least the
## lot). {} when no open lot is in reach.
func _room_open(aim: Vector2, at: Vector2, side_dir: Vector2, used_lots: Dictionary, reach: int, fits: Callable = Callable()) -> Dictionary:
	var a: Vector2i = Vector2i(aim.floor())
	var best := NO_LOT
	var best_s: float = INF
	for j in range(a.y - reach, a.y + reach + 1):
		for i in range(a.x - reach, a.x + reach + 1):
			var l := Vector2i(i, j)
			if used_lots.has(l) or not open_lot(l):
				continue
			var c: Vector2 = Vector2(l) + Vector2(0.5, 0.5)
			if fits.is_valid() and not (bool(fits.call(c)) and bool(fits.call(Vector2(l) + Vector2(float(cfg.underground_lots), float(cfg.underground_lots)) * 0.5))):
				continue
			var s: float = c.distance_squared_to(aim)
			if (c - at).dot(side_dir) < 0.0:
				s += float(reach * reach * 4)
			if s < best_s:
				best_s = s
				best = l
	if best == NO_LOT:
		return {}
	var n: int = cfg.underground_lots
	while n > 1:
		var ok: bool = true
		for j in range(best.y, best.y + n):
			for i in range(best.x, best.x + n):
				if used_lots.has(Vector2i(i, j)) or not open_lot(Vector2i(i, j)):
					ok = false
		if ok:
			break
		n -= 1
	var r := Rect2i(best, Vector2i(n, n))
	return {"lot": best, "cell": r, "pos": Vector2(r.position) + Vector2(r.size) * 0.5, "bid": "u:%d:%d" % [best.x, best.y], "building": false,
		"underground": true, "depth_bu": cfg.underground_depth_bu, "height_bu": 0.0}


# ---------------------------------------------------------------- RC2b: the step span

## The most sweeps `_bound_steps` makes.
const STEP_PASSES := 24
## Extra reach steps (x `room_search_lots`) the step span rule tries when nothing is in the normal reach.
const STEP_WIDEN := 2


## The step span rule's inputs for street `s` over its lots `st`: {"st", "w" (the most lots apart two anchors of a step may
## stand; -1 = off), "groups" (each step: a node and its options, node ids; the first layer's nodes are the first step), "of"
## (node id -> the group indices holding it)}.
func _step_ctx(s: StreetState, st: Array[Vector2i]) -> Dictionary:
	var w: int = -1
	if cfg.step_span_max_bu > 0.0 and lot_bu > 0.0:
		w = floori(cfg.step_span_max_bu / lot_bu + 0.0001)
	var groups: Array = []
	if not s.layers.is_empty():
		var first: Array[int] = []
		for n in s.layers[0]:
			first.append((n as StreetNodeState).id)
		groups.append(first)
	for n in s.nodes():
		var g: Array[int] = [n.id]
		for l in n.links:
			if s.node(l) != null:
				g.append(l)
		if g.size() > 1:
			groups.append(g)
	var of: Dictionary = {}
	for gi in groups.size():
		for nid in groups[gi]:
			if not of.has(nid):
				of[nid] = []
			(of[nid] as Array).append(gi)
	return {"st": st, "w": w, "groups": groups, "of": of}


## A room's anchor: the index in street lots `st` of the lot nearest to `pos` (the room's center) among the lots within
## `room_search_lots` of index `center` (the street point the room was looked for at; a street that folds back on itself has
## a lot near the room at the far end, which is not the one the room stands by); ties: the lower index.
func _anchor_near(st: Array[Vector2i], pos: Vector2, center: int) -> int:
	var best: int = clampi(center, 0, st.size() - 1)
	var best_d: float = INF
	for i in range(maxi(center - cfg.room_search_lots, 0), mini(center + cfg.room_search_lots, st.size() - 1) + 1):
		var d: float = (Vector2(st[i]) + Vector2(0.5, 0.5)).distance_squared_to(pos)
		if d < best_d:
			best_d = d
			best = i
	return best


## The anchors (street lot indices) room `nid` may take so every step holding it (only step `only`, when given) stays within
## the step span beside the other rooms as they are: Vector2i(low, high); low > high when no anchor can.
func _allowed(ctx: Dictionary, recs: Dictionary, nid: int, only: int = -1) -> Vector2i:
	var lo_t: int = -(1 << 20)
	var hi_t: int = 1 << 20
	var w: int = int(ctx["w"])
	if w < 0:
		return Vector2i(lo_t, hi_t)
	for gi in ctx["of"].get(nid, []):
		if only >= 0 and gi != only:
			continue
		var lo: int = 1 << 20
		var hi: int = -(1 << 20)
		for m in ctx["groups"][gi]:
			if m == nid or not recs.has(m):
				continue
			var a: int = int(recs[m]["anchor"])
			lo = mini(lo, a)
			hi = maxi(hi, a)
		if hi >= lo:
			lo_t = maxi(lo_t, hi - w)
			hi_t = mini(hi_t, lo + w)
	return Vector2i(lo_t, hi_t)


## A filter (room center in lots -> bool) for rooms looked for at street index `center` whose anchor lies within `allowed`
## (_allowed); invalid when the rule is off.
func _anchor_filter(ctx: Dictionary, allowed: Vector2i, center: int) -> Callable:
	if int(ctx["w"]) < 0:
		return Callable()
	var st: Array[Vector2i] = ctx["st"]
	return func(c: Vector2) -> bool:
		var a: int = _anchor_near(st, c, center)
		return a >= allowed.x and a <= allowed.y


## RC2b (art A-145; designer 2026-11-16 "nothing faked"): a node and all its options (a step) must fit within
## `step_span_max_bu` measured along the netrun street between their rooms' anchors. A step over it moves one of its rooms
## (never the site's own building), the one farthest from the step's median anchor first (ties: the lower node id), to the
## nearest free drawn building, else underground room, whose anchor lies where every step holding it still fits (the search
## first from the room's own aim, then re-aimed on the allowed street lots nearest its layer's, ties as in the first
## placement, the reach widening by STEP_WIDEN steps when nothing is in it). When no room can move so, the room may leave
## the other steps it is in (they are fixed in a later sweep); last, the street lot itself (counted in `step_fallbacks`).
## Repeats until every step fits (at most STEP_PASSES sweeps; steps and nodes in id order: a pure function of the seed).
func _bound_steps(ctx: Dictionary, recs: Dictionary, seek: Dictionary, used: Dictionary, used_lots: Dictionary) -> void:
	if int(ctx["w"]) < 0:
		return
	for _pass in STEP_PASSES:
		var changed: bool = false
		for gi in ctx["groups"].size():
			var ids: Array[int] = []
			for nid in ctx["groups"][gi]:
				if recs.has(nid):
					ids.append(nid)
			IdSort.sort_ids(ids)
			var anchors: Array[int] = []
			for nid in ids:
				anchors.append(int(recs[nid]["anchor"]))
			var sorted: Array[int] = anchors.duplicate()
			IdSort.sort_ids(sorted)
			if sorted.is_empty() or sorted[-1] - sorted[0] <= int(ctx["w"]):
				continue
			var median: int = sorted[(sorted.size() - 1) >> 1]
			var order: Array[int] = []  # movable rooms, the farthest from the median first, ties by id
			var dist: Dictionary = {}
			for k in ids.size():
				if bool(recs[ids[k]].get("own", false)) or not seek.has(ids[k]):
					continue
				order.append(ids[k])
				dist[ids[k]] = absi(anchors[k] - median)
			order.sort_custom(func(a: int, b: int) -> bool: return dist[a] > dist[b] or (dist[a] == dist[b] and a < b))
			var done: bool = false
			for mode in [[-1, false], [-1, true], [gi, false], [gi, true]]:  # [step bounding the search (-1 = all), street lot allowed]
				for nid in order:
					if _replace(ctx, recs, seek, used, used_lots, nid, int(mode[0]), bool(mode[1])):
						done = true
						break
				if done:
					break
			changed = changed or done
		if not changed:
			break


## Re-places room `nid` where its steps fit (see _bound_steps; `only` >= 0: just that step bounds it; `street`: a bare street
## lot is the last resort); false, with nothing changed, when it found no place that is not where it already stands.
func _replace(ctx: Dictionary, recs: Dictionary, seek: Dictionary, used: Dictionary, used_lots: Dictionary, nid: int, only: int, street: bool) -> bool:
	var al: Vector2i = _allowed(ctx, recs, nid, only)
	if al.x > al.y:
		return false
	var st: Array[Vector2i] = ctx["st"]
	var old: Dictionary = recs[nid]
	var sk: Array = seek[nid]
	# the room's own footprint is free while it looks (the anchor window excludes it unless it already fits)
	if bool(old["underground"]):
		_mark_lots(used_lots, old["cell"], false)
	elif old.has("cell_idx"):
		used.erase(int(old["cell_idx"]))
	var rec: Dictionary = {}
	var along: int = int(old["along"])
	var targets: Array[int] = []
	for t in range(maxi(al.x, 0), mini(al.y, st.size() - 1) + 1):
		targets.append(t)
	targets.sort_custom(func(a: int, b: int) -> bool: return absi(a - along) < absi(b - along) or (absi(a - along) == absi(b - along) and a < b))
	var tries: Array = [[sk[0], sk[1], along]]
	for t in targets:
		var shift: Vector2 = Vector2(st[t] - st[along])
		tries.append([sk[0] + shift, sk[1] + shift, t])
	for step in range(1, cfg.room_search_steps + STEP_WIDEN + 1):
		for tr in tries:
			var fits: Callable = _anchor_filter(ctx, al, int(tr[2]))
			rec = _room_building(tr[0], tr[1], sk[2], used, cfg.room_search_lots * step, INF, fits)
			if rec.is_empty() and cfg.underground_rooms:
				rec = _room_open(tr[0], tr[1], sk[2], used_lots, cfg.room_search_lots * step, fits)
			if not rec.is_empty():
				rec["anchor"] = _anchor_near(st, rec["pos"], int(tr[2]))
				break
		if not rec.is_empty():
			break
	if rec.is_empty():
		if not street or (not bool(old["building"]) and not bool(old["underground"])):
			if bool(old["underground"]):
				_mark_lots(used_lots, old["cell"], true)
			elif old.has("cell_idx"):
				used[int(old["cell_idx"])] = true
			return false
		var t: int = clampi(along, maxi(al.x, 0), mini(al.y, st.size() - 1))
		var here: Vector2i = st[t]
		rec = {"lot": here, "cell": Rect2i(here, Vector2i.ONE), "pos": Vector2(here) + Vector2(0.5, 0.5), "bid": "%d:%d" % [here.x, here.y],
			"building": false, "underground": false, "depth_bu": 0.0, "height_bu": 0.0, "anchor": t}
		step_fallbacks += 1
	if bool(rec["underground"]):
		_mark_lots(used_lots, rec["cell"], true)
	elif rec.has("cell_idx"):
		used[int(rec["cell_idx"])] = true
	rec["street"] = old["street"]
	rec["along"] = old["along"]
	recs[nid] = rec
	return true
