class_name BStreetRun
extends RefCounted
## RC3 (designer 2026-11-16: "Netruns should be a single straight street. We should be looking at the buildings on that
## street. ... Our netrun should look like the golden plate of the netrun street."; "I think we can use underground rooms
## for normal buildings as well as for areas without buildings. Things like basements, subway stations, utility rooms,
## etc."): a netrun's ONE straight run of main-network street lots near the site's door, its frontage (the side with more
## drawn buildings, the side the camera looks at) and its rooms, each on a frontage building at a storey or underground.
## Pure functions of the city map (`BCityMap`) and the street web; ties by lot (row, then column) and node id (rule 7).
## The web (layers, forks, kinds) stays StreetGenerator's. Contract: BCityMap.street_run (docs/handoff/STATE_screens.md RC3).

const PLACE_FRONTAGE := "frontage"
const PLACE_UNDERGROUND := "underground"
## The last resort (no frontage building or underground room within reach of the layer, even widened): the run's street
## lot itself, above grade. Counted in the run's "street" stat.
const PLACE_STREET := "street"
const UNDER_BASEMENT := "basement"
const UNDER_SUBWAY := "subway"
const UNDER_UTILITY := "utility"
const UNDER_PLAZA := "plaza"
const OPEN_NAMES: Dictionary = {BCityMap.OPEN_PARK: "park", BCityMap.OPEN_PLAZA: "plaza", BCityMap.OPEN_LAWN: "lawn"}
## Underground tiers (art A-147): 0 = under the road (subway and utility rooms, the street-level tunnel wall); 1 = the lower
## drop (basements under frontage buildings, plazas under open lots). A room above grade has no tier (TIER_NONE).
const TIER_STREET := 0
const TIER_LOWER := 1
const TIER_NONE := -1
## RC4 end classes (the last room against the site's own building), best first.
const END_AT := 0
const END_ADJACENT := 1
const END_ACROSS := 2
const END_NONE := 3
const END_NAMES: PackedStringArray = ["at", "adjacent", "across", "none"]
## StreetGenerator's cap on the first and the next-to-last layer (`mini(3, smax)` in its layer loop; the rack layer may
## raise one middle layer to it): not a tuning number, the generator's structure (synth_web).
const WEB_EDGE_ROWS := 3


## The run of netrun `id` with `layers` layers (see BCityMap.street_run for the fields), plus the pick's internals:
## "seats" (a full web, BCityMap.ROOM_ROWS nodes a layer, finds a room within the step reach for every node), "park" (the
## frontage has no drawn building: every room underground), "own_i" (the run index whose frontage lot is the site's own
## building, -1 = not on the frontage), "door_d" (Chebyshev lots from the door to the run), "reach" (the door reach used).
## Candidates: every `layers` x room_pitch_lots + 1 lots of straight main-network street (one row or one column) with a lot
## within `run_door_reach_lots` of the door (widening x2, x3 .. run_reach_steps while none seats); the best that seats
## wins: the most usable drawn buildings on its frontage, then the site's own building on it, then nearer the door, then a
## row before a column, then its first lot (row, then column). None seats: the best. {} when the site has no place.
## RC4 (`run_end_at_site`): candidates run both ways along the street, each frontage side carries its end slot (end_slot)
## and the side whose end is better wins before the building count (the frontage follows the site); the first candidate
## that seats AND ends at the site wins, in the order: the end class (at, adjacent, across), then RC3's order, then RC3's
## way along the street (the end nearer the door) first. Extra: "end" (end_slot's record, {} = no end at the site),
## "end_cls", "walk_n" (lots of the walk; the run may extend run_end_extend_lots past it). No run in reach ends at the
## site: RC3's pick with "end" {} (the failure, counted by the tests).
## RC4b: `web` (the real web, [node id, row] pairs a layer, `layers` of them) replaces the fullest web in the seat check
## when `run_seat_real_web` is on (the measured candidate; off = synth_web). Stacked floors (`run_stack_storeys`) are
## place_rooms' and count in the seat check either way.
static func pick(m: BCityMap, id: String, layers: int, web: Array = []) -> Dictionary:
	var place: Dictionary = m.site_place(id)
	if place.is_empty() or layers <= 0:
		return {}
	var own_k: int = int(place.get("cell_idx", -1)) if String(place.get("kind", "")) == BCityMap.KIND_SITE else -1
	var door: Vector2i = place["door"]
	var need: int = ceili(float(layers) * m.cfg.room_pitch_lots) + 1
	var own: Dictionary = own_of(m, place)
	# RC4b: the HQ netrun keeps RC4's seat check (designer 2026-11-16: the HQ netrun gets its own pass later)
	var real: bool = m.cfg.run_seat_real_web and web.size() == layers and not bool(own.get("hq", false))
	var synth: Array = web if real else synth_web(layers, m.cfg.run_end_at_site)
	var first: Dictionary = {}
	var seated_free: Dictionary = {}  # RC4: the first run that seats without an end at the site (the failure's run)
	for step in range(1, m.cfg.run_reach_steps + 1):
		var reach: int = m.cfg.run_door_reach_lots * step
		var cands: Array = _candidates(m, door, need, reach, own_k, own, layers)
		if cands.is_empty():
			continue
		if m.cfg.run_end_at_site:
			cands.sort_custom(_better_end_own if m.cfg.run_own_first else _better_end)
		else:
			cands.sort_custom(_better if not m.cfg.run_own_first else _better_own)
		for c in cands:
			var ended: bool = int(c["end_cls"]) < END_NONE
			if m.cfg.run_end_at_site and not ended and not seated_free.is_empty():
				continue
			var run: Dictionary = describe(m, c, own_k)
			run["door_d"] = int(c["door_d"])
			run["reach"] = reach
			var got: Dictionary = place_rooms(m, run, synth, false)
			if int(got["widened"]) == 0 and int(got["street"]) == 0:
				run["seats"] = true
				if not m.cfg.run_end_at_site or ended:
					return run
				seated_free = run
			if first.is_empty():
				first = run
	if not seated_free.is_empty():
		return seated_free  # no run in reach seats and ends at the site: RC3's pick, run["end"] empty (a failure)
	if not first.is_empty():
		first["seats"] = false
	return first


## The web a run must seat ([node id, row] pairs a layer). RC3: BCityMap.ROOM_ROWS nodes in every layer. RC4 (`web`):
## the fullest web StreetGenerator can lay (its layer counts: the first and the next-to-last layer at most
## WEB_EDGE_ROWS, the last layer one node, the others ROOM_ROWS), so the end constraint does not refuse a run over rooms
## no web ever has.
static func synth_web(layers: int, web: bool) -> Array:
	var out: Array = []
	var nid: int = 0
	for l in layers:
		var k: int = BCityMap.ROOM_ROWS
		if web and l == layers - 1:
			k = 1
		elif web and (l == 0 or l == layers - 2):
			k = mini(WEB_EDGE_ROWS, BCityMap.ROOM_ROWS)
		var row: Array = []
		for r in k:
			row.append([nid, r])
			nid += 1
		out.append(row)
	return out


static func _cheb(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x - b.x), absi(a.y - b.y))


## A frontage lot's usable drawn building (a room may stand in it): drawn, not another station's building; -1 = none.
static func _usable(m: BCityMap, lot: Vector2i, own_k: int) -> int:
	var k: int = m.cell_index_at(lot)
	if k < 0 or not m.drawn_building(k) or (m._taken.has(k) and k != own_k):
		return -1
	return k


static func _candidates(m: BCityMap, door: Vector2i, need: int, reach: int, own_k: int, own: Dictionary = {}, layers: int = 0) -> Array:
	var out: Array = []
	var ends: bool = m.cfg.run_end_at_site and not own.is_empty() and layers > 0
	for h in [true, false]:
		var along := Vector2i(1, 0) if h else Vector2i(0, 1)
		var across := Vector2i(0, 1) if h else Vector2i(1, 0)
		for k in range(-reach, reach + 1):
			var base: Vector2i = door + across * k
			var lo: int = -reach - need + 1
			var hi: int = reach + need - 1
			var len: int = 0
			for t in range(lo, hi + 1):
				var l: Vector2i = base + along * t
				len = len + 1 if m._is_street(l) else 0
				if len < need:
					continue
				var t0: int = t - need + 1
				var near: int = absi(k) if t0 <= 0 and t >= 0 else maxi(absi(k), mini(absi(t0), absi(t)))
				if near > reach:
					continue
				var walk: Array[Vector2i] = []
				for q in range(t0, t + 1):
					walk.append(base + along * q)
				var rc3_dir: Vector2i = along
				if _cheb(door, walk[0]) < _cheb(door, walk[-1]):
					rc3_dir = -along  # RC3: the run ends at the door's end
				# RC4: both ways along the street (the site may stand at either end); RC3's way first on ties
				for dir in ([rc3_dir, -rc3_dir] if ends else [rc3_dir]):
					var cells: Array[Vector2i] = walk.duplicate()
					if dir != along:
						cells.reverse()
					for e in (m.cfg.run_end_extend_lots if ends else 0):
						var nx: Vector2i = cells[-1] + dir
						if not m._is_street(nx):
							break
						cells.append(nx)
					var perp := Vector2i(-dir.y, dir.x)
					var best_side: int = 1
					var best: Array = []
					var best_end: Dictionary = {}
					for side in [1, -1]:
						var seen: Dictionary = {}
						var open: int = 0
						var own_on: bool = false
						for c in cells:
							var f: Vector2i = c + perp * side
							var bk: int = _usable(m, f, own_k)
							if bk >= 0:
								seen[bk] = true
								own_on = own_on or bk == own_k
							elif m.open_lot(f):
								open += 1
						var end: Dictionary = end_slot(m, cells, need, dir, side, own, layers) if ends else {}
						var ecls: int = int(end.get("cls", END_NONE))
						var sc: Array = [seen.size(), open, own_on, ecls]
						var better: bool = best.is_empty()
						if not better and ecls != int(best[3]):
							better = ecls < int(best[3])  # RC4: the frontage side follows the site
						elif not better:
							better = int(sc[0]) > int(best[0]) or (int(sc[0]) == int(best[0]) and int(sc[1]) > int(best[1]))
							# NS1: a tie of the frontage quality goes to the preferred side (0 = off: the first side, 1)
							if not better and int(sc[0]) == int(best[0]) and int(sc[1]) == int(best[1]) and side == m.cfg.run_prefer_side:
								better = true
						if better:
							best = sc
							best_side = side
							best_end = end
					out.append({"cells": cells, "dir": dir, "side": best_side, "bld": int(best[0]), "own": bool(best[2]), "door_d": near,
						"h": h, "start": base + along * t0, "end": best_end, "end_cls": int(best[3]), "rev": dir != rc3_dir, "walk_n": need,
							# RC4b: the HQ netrun stays RC4's (deferred): no stacked floors
							"stack": 0 if bool(own.get("hq", false)) else m.cfg.run_stack_storeys,
							"stack_under": m.cfg.run_stack_under and not bool(own.get("hq", false)),
							"pref": m.cfg.run_prefer_side != 0 and best_side == m.cfg.run_prefer_side})
	return out


## RC4: the site's own place for the end constraint: {"rect": its footprint (the site's building cell; the Solace HQ's
## rect for the HQ netrun), "k": its building cell (-1 for the HQ), "hq": the Solace HQ, "park": the site's cell is not
## drawn as a building (open land: its last room goes underground)}; {} for any other place.
static func own_of(m: BCityMap, place: Dictionary) -> Dictionary:
	var kind: String = String(place.get("kind", ""))
	if kind == BCityMap.KIND_SITE:
		var k: int = int(place.get("cell_idx", -1))
		if k < 0:
			return {}
		return {"rect": m.cells[k], "k": k, "hq": false, "park": not m.drawn_building(k)}
	if kind == BCityMap.KIND_CORP and m.corp_rect.size != Vector2i.ZERO:
		return {"rect": m.corp_rect, "k": -1, "hq": true, "park": false}
	return {}


## Lots between the nearest lots of cells `a` and `b` (Manhattan; 0 = they overlap, 1 = they share a lot edge).
static func cell_gap(a: Rect2i, b: Rect2i) -> int:
	var dx: int = maxi(0, maxi(b.position.x - (a.end.x - 1), a.position.x - (b.end.x - 1)))
	var dy: int = maxi(0, maxi(b.position.y - (a.end.y - 1), a.position.y - (b.end.y - 1)))
	return dx + dy


## Lots between the nearest lots of cells `a` and `b` (Chebyshev: the larger axis gap).
static func cell_gap_cheb(a: Rect2i, b: Rect2i) -> int:
	var dx: int = maxi(0, maxi(b.position.x - (a.end.x - 1), a.position.x - (b.end.x - 1)))
	var dy: int = maxi(0, maxi(b.position.y - (a.end.y - 1), a.position.y - (b.end.y - 1)))
	return maxi(dx, dy)


## RC4: the last room's slot on a run (`cells`, the walk its first `walk_n` lots, frontage side `side`) for a site of
## `layers` layers: among the run indices within the step reach of the last layer's point (nearest first, ties: the lower
## index), the best class: END_AT (the frontage lot is the site's own building: above grade at its top storey; the Solace
## HQ; a park site: underground under its lot), END_ADJACENT (a usable frontage building, that may take a room (room_ok),
## within run_end_adjacent_lots of the site's cell; a park site: also the basement / plaza under such a lot), END_ACROSS
## (`run_end_across`: the frontage building at an index whose opposite lot across the street is the site's). {"cls", "i",
## "k" (the building, -1 = none), "under" (an underground slot)}; {} when none.
static func end_slot(m: BCityMap, cells: Array[Vector2i], walk_n: int, dir: Vector2i, side: int, own: Dictionary, layers: int) -> Dictionary:
	if own.is_empty() or layers <= 0 or cells.is_empty():
		return {}
	var perp := Vector2i(-dir.y, dir.x)
	var rect: Rect2i = own["rect"]
	var own_k: int = int(own["k"])
	var park: bool = bool(own["park"])
	var t: float = (float(layers) - 0.5) / float(layers) * float(maxi(walk_n, 1) - 1)
	var order: Array[int] = _window(t, step_reach(m), cells.size())
	var best: Dictionary = {}
	for i in order:
		var f: Vector2i = cells[i] + perp * side
		var k: int = m.cell_index_at(f)
		var e: Dictionary = {}
		if bool(own["hq"]):
			# the Solace HQ stands in its own grounds (no street lot touches its rect): the walk ends at it when the frontage
			# lot is within run_end_hq_lots of its rect; the last room is the HQ itself
			if cell_gap_cheb(Rect2i(f, Vector2i.ONE), rect) <= m.cfg.run_end_hq_lots:
				e = {"cls": END_AT, "i": i, "k": -1, "under": false}
		elif rect.has_point(f):
			if park or (k == own_k and m.drawn_building(k)):
				e = {"cls": END_AT, "i": i, "k": own_k if not park else -1, "under": park}
		else:
			var uk: int = _usable(m, f, own_k)
			var near: bool = cell_gap(Rect2i(f, Vector2i.ONE) if uk < 0 else m.cells[uk], rect) <= m.cfg.run_end_adjacent_lots
			if near and uk >= 0 and room_ok(m, uk):
				e = {"cls": END_ADJACENT, "i": i, "k": uk, "under": false}
			elif near and park and (uk >= 0 or m.open_lot(f)):
				e = {"cls": END_ADJACENT, "i": i, "k": -1, "under": true}
			elif m.cfg.run_end_across and _across(m, cells[i], -perp * side, rect):
				if uk >= 0 and room_ok(m, uk):
					e = {"cls": END_ACROSS, "i": i, "k": uk, "under": false}
				elif park and m.open_lot(f):
					e = {"cls": END_ACROSS, "i": i, "k": -1, "under": true}
		if not e.is_empty() and (best.is_empty() or int(e["cls"]) < int(best["cls"])):
			best = e
	return best


## True when the first non-street lot from run lot `at` going `away` (at most run_end_across_lots lots) lies in `rect`.
static func _across(m: BCityMap, at: Vector2i, away: Vector2i, rect: Rect2i) -> bool:
	for d in range(1, m.cfg.run_end_across_lots + 1):
		var l: Vector2i = at + away * d
		if m._is_street(l):
			continue
		return rect.has_point(l)
	return false


## RC4: the end class first (at, adjacent, across, none), then RC3's order, then RC3's way along the street first.
static func _better_end(a: Dictionary, b: Dictionary) -> bool:
	if int(a["end_cls"]) != int(b["end_cls"]):
		return int(a["end_cls"]) < int(b["end_cls"])
	if _better(a, b) != _better(b, a):
		return _better(a, b)
	return not bool(a["rev"]) and bool(b["rev"])


static func _better_end_own(a: Dictionary, b: Dictionary) -> bool:
	if int(a["end_cls"]) != int(b["end_cls"]):
		return int(a["end_cls"]) < int(b["end_cls"])
	if _better_own(a, b) != _better_own(b, a):
		return _better_own(a, b)
	return not bool(a["rev"]) and bool(b["rev"])


## `run_own_first`: a run whose frontage holds the site's own building first, then as _better.
static func _better_own(a: Dictionary, b: Dictionary) -> bool:
	if bool(a["own"]) != bool(b["own"]):
		return bool(a["own"])
	return _better(a, b)


static func _better(a: Dictionary, b: Dictionary) -> bool:
	if int(a["bld"]) != int(b["bld"]):
		return int(a["bld"]) > int(b["bld"])
	if bool(a["own"]) != bool(b["own"]):
		return bool(a["own"])
	# NS1 look rule: among runs of the same frontage quality, the preferred side first (never over the quality)
	if bool(a.get("pref", false)) != bool(b.get("pref", false)):
		return bool(a.get("pref", false))
	if int(a["door_d"]) != int(b["door_d"]):
		return int(a["door_d"]) < int(b["door_d"])
	if bool(a["h"]) != bool(b["h"]):
		return bool(a["h"])
	var sa: Vector2i = a["start"]
	var sb: Vector2i = b["start"]
	return sa.y < sb.y or (sa.y == sb.y and sa.x < sb.x)


## The contract fields of candidate `c` (cells, dir, frontage_side, frontage, near_side) and the placement's per-index
## slots ("front_k": usable building cell or -1, "base": a basement can stand under the frontage lot, "plaza": the frontage
## lot is open land, "junction": the street lot meets a cross street, "own_i").
static func describe(m: BCityMap, c: Dictionary, own_k: int) -> Dictionary:
	var cells: Array[Vector2i] = c["cells"]
	var dir: Vector2i = c["dir"]
	var side: int = int(c["side"])
	var perp := Vector2i(-dir.y, dir.x)
	var bu: float = m.lot_bu if m.lot_bu > 0.0 else 1.0
	var frontage: Array = []
	var front_k := PackedInt32Array()
	var base := PackedByteArray()
	var plaza := PackedByteArray()
	var junction := PackedByteArray()
	var own_i: int = -1
	var front_ks: Dictionary = {}
	for i in cells.size():
		var f: Vector2i = cells[i] + perp * side
		var k: int = m.cell_index_at(f)
		var drawn: bool = k >= 0 and m.drawn_building(k)
		var top: float = m._top(k) if k >= 0 else 0.0
		var open_kind: String = ""
		if not drawn and m.open_lot(f):
			open_kind = "lawn" if k >= 0 else String(OPEN_NAMES.get(m.open_kind_at(f), "lawn"))
		elif not drawn and k >= 0 and k == own_k and m.cfg.run_end_at_site:
			open_kind = "lawn"  # RC4: a park site's own lot (open land; its last room goes under it)
		frontage.append({"lot": f, "x_along_bu": float(i) * bu, "width_bu": bu, "ground_z_bu": m.ground_z(f, k if drawn else -1),
			"top_bu": top if drawn else 0.0, "floors": maxi(1, floori(top / m.cfg.storey_bu + 0.0001)) if drawn else 0, "drawn": drawn,
			"open_kind": open_kind, "bid": "%d:%d" % [m.cells[k].position.x, m.cells[k].position.y] if drawn else "",
			"prism_key": m.prism_keys[k] if drawn and k < m.prism_keys.size() else -1,
			"base_y_bu": m.base_ys[k] if drawn and k < m.base_ys.size() else m.ground_z(f, k if drawn else -1)})
		var uk: int = _usable(m, f, own_k)
		front_k.append(uk)
		if k >= 0:
			front_ks[k] = true
		if uk >= 0 and uk == own_k and own_i < 0:
			own_i = i
		base.append(1 if drawn else 0)
		plaza.append(1 if open_kind != "" else 0)
		var j: bool = m._is_street(cells[i] + perp) or m._is_street(cells[i] - perp)
		junction.append(1 if j else 0)
	# the near side: the lots between the camera side and the street (art flattens them), and the building cells on them
	var near_lots: Array[Vector2i] = []
	var near_ks: Dictionary = {}
	var front_lots: Dictionary = {}
	for e in frontage:
		front_lots[e["lot"]] = true
	for i in cells.size():
		for d in range(1, m.cfg.near_side_lots + 1):
			var l: Vector2i = cells[i] - perp * side * d
			if m._is_street(l) or front_lots.has(l) or not m.rect.has_point(l):
				continue
			near_lots.append(l)
			var k: int = m.cell_index_at(l)
			if k >= 0 and not front_ks.has(k):
				near_ks[k] = true
	var ks: Array = near_ks.keys()
	IdSort.sort_ids(ks)
	var near_cells: Array[Rect2i] = []
	for k in ks:
		near_cells.append(m.cells[int(k)])
	# the section (art A-147): the grade at the near curb per run lot (the edge between the run lot and its near-side
	# neighbor: the mean of their lot grounds), and the flattened near-side lots
	var grade := PackedFloat32Array()
	for i in cells.size():
		var near: Vector2i = cells[i] - perp * side
		var g0: float = m.ground_z(cells[i])
		grade.append((g0 + (m.ground_z(near) if m.rect.has_point(near) else g0)) * 0.5)
	var first: Vector2i = cells[0]
	return {"cells": cells, "dir": dir, "frontage_side": side, "frontage": frontage, "near_side": {"lots": near_lots, "cells": near_cells},
		"section": {"grade_bu": grade, "near_lots": near_lots},
		"run_id": "%d:%d/%d:%d/%+d" % [first.x, first.y, dir.x, dir.y, side], "center_lot": cells[(cells.size() - 1) >> 1],
		"front_k": front_k, "base": base, "plaza": plaza, "junction": junction, "own_i": own_i, "own_k": own_k,
		"park": int(c["bld"]) == 0, "end": c.get("end", {}), "end_cls": int(c.get("end_cls", END_NONE)), "walk_n": int(c.get("walk_n", cells.size())),
		"stack": int(c.get("stack", m.cfg.run_stack_storeys)), "stack_under": bool(c.get("stack_under", m.cfg.run_stack_under))}


## The step reach (lots either side of a layer's point on the run): every room of a layer within it keeps a node and its
## options inside `step_span_max_bu` (span <= pitch + 2 x reach); room_search_lots when the span rule is off.
static func step_reach(m: BCityMap) -> float:
	if m.cfg.step_span_max_bu <= 0.0 or m.lot_bu <= 0.0:
		return float(m.cfg.room_search_lots)
	var w: int = floori(m.cfg.step_span_max_bu / m.lot_bu + 0.0001)
	return maxf(0.0, floorf((float(w) - m.cfg.room_pitch_lots) * 0.5))


## The storey of a layer-`l` room (of `depth` layers) on a building of `floors` floors: spread 0 .. min(floors - 1,
## storey_max) over the layers (the first layer at street level, the last at the top).
## RC4 (designer 2026-11-16, tall buildings take rooms on their bottom floors): `tall` caps the spread at
## `tall_room_max_storey` instead.
static func storey_of(m: BCityMap, l: int, depth: int, floors: int, tall: bool = false) -> int:
	var top: int = mini(maxi(floors - 1, 0), m.cfg.tall_room_max_storey if tall else m.cfg.storey_max)
	return roundi(float(l) * float(top) / float(maxi(depth - 1, 1)))


## RC4: building cell `k` is a tall building (its roof above room_top_max) and `tall_rooms` is on: it takes rooms on its
## bottom floors only (storey_of's `tall`).
static func is_tall(m: BCityMap, k: int) -> bool:
	return m.cfg.tall_rooms and k >= 0 and m._top(k) > room_top_max(m)


## True when a (non-own) room may stand on frontage building `k`: any drawn building with `tall_rooms` (RC4), else (RC3)
## one no taller than room_top_max.
static func room_ok(m: BCityMap, k: int) -> bool:
	return m.cfg.tall_rooms or m._top(k) <= room_top_max(m)


## RC4: the last room's record for end slot `end` (end_slot) at layer `l` of `depth`: the site's own building (its top
## storey, bottom floors when tall; "own" set), the Solace HQ (a frontage room on the HQ's lot, storey 0: the HQ landmark
## is art's, so no height), an adjacent building, or an underground room (basement or plaza, tier 1) under the slot's
## frontage lot for a park site. Carries "end": the class name (END_NAMES).
static func _end_room(m: BCityMap, run: Dictionary, end: Dictionary, l: int, depth: int, ug: Underground = null) -> Dictionary:
	var i: int = int(end["i"])
	var k: int = int(end["k"])
	var f: Vector2i = run["frontage"][i]["lot"]
	var rec: Dictionary = {}
	if bool(end["under"]):
		var kind: String = UNDER_BASEMENT if int(run["base"][i]) == 1 else UNDER_PLAZA
		rec = {"lot": f, "cell": Rect2i(f, Vector2i.ONE), "pos": Vector2(f) + Vector2(0.5, 0.5), "bid": "u:%d:%d" % [f.x, f.y],
			"building": false, "underground": true, "depth_bu": m.cfg.underground_depth_bu, "height_bu": 0.0, "place": PLACE_UNDERGROUND,
			"storey": 0, "under_kind": kind, "tier": TIER_LOWER, "run_i": i}
	elif k < 0:
		var r: Rect2i = m.corp_rect
		rec = {"lot": r.position, "cell": r, "pos": Vector2(f) + Vector2(0.5, 0.5), "bid": "%d:%d" % [r.position.x, r.position.y],
			"building": true, "underground": false, "depth_bu": 0.0, "height_bu": 0.0, "place": PLACE_FRONTAGE, "storey": 0,
			"under_kind": "", "tier": TIER_NONE, "run_i": i, "front_lot": f, "hq": true, "frame_bu": 0.0}
	else:
		rec = _above(m, run, i, k, storey_of(m, l, depth, int(run["frontage"][i]["floors"]), is_tall(m, k)))
	_seat_rec(m, ug, rec)
	rec["own"] = int(end["cls"]) == END_AT
	rec["end"] = END_NAMES[int(end["cls"])]
	return rec


## Lays the rooms of `layers` (per layer, in the web's order, [node id, row] pairs) on `run`. Per layer l of D its point
## is (l + 0.5) / D along the run; its nodes in row order (ties by id); the running underground share
## (`run_underground_share`, rounded) sends the layer's last rows below grade (the site's own building, the last layer's
## first node when the frontage holds it, never). A frontage room takes the nearest frontage building within the step reach
## that may take a room (room_ok; RC4 tall buildings on their bottom floors)
## that has no room at its storey yet (nearest lot first, ties: the lower run index); an underground room the nearest free
## slot (the basement or plaza under the frontage lot before the subway / utility room under the street lot; ties: the
## lower index). No slot of the wanted kind: the other kind; none at all: the reach widens (x2 .. run_reach_steps, counted
## in "widened"), last the street lot (PLACE_STREET, counted in "street"). RC4b: before widening, stacked floors
## (`run_stack_storeys`, _take_above's `stack`: a second room on a frontage building of the layer a storey up or down,
## counted in "stacked"). `bound`: apply the frame rule (clamps tier 2
## depths so tallest frontage room + deepest underground room stays within `frame_span_max_bu` per street frame).
## Returns {"recs": node id -> room record (BCityMap.room_lot's fields + the contract's), "widened", "street", "under"}.
## PZ2B: on a map in final-stretch mode (BCityMap.final_stretch) the rooms go on the final stretch instead (place_final).
static func place_rooms(m: BCityMap, run: Dictionary, layers: Array, bound: bool) -> Dictionary:
	if m.final_stretch:
		return place_final(m, run, layers, bound)
	var cells: Array[Vector2i] = run["cells"]
	var n: int = cells.size()
	var depth: int = layers.size()
	var reach: float = step_reach(m)
	var front_k: PackedInt32Array = run["front_k"]
	var frontage: Array = run["frontage"]
	var used_above: Dictionary = {}  # "k/storey" -> true
	var lot_rooms: Dictionary = {}  # run index -> above-grade rooms on its frontage lot
	var used_under: Dictionary = {}  # "f/i" (basement / plaza) or "s/i" (under the street) -> true
	var recs: Dictionary = {}
	var widened: int = 0
	var street: int = 0
	var stacked: int = 0
	var stack: int = int(run.get("stack", m.cfg.run_stack_storeys))
	var stack_under: bool = bool(run.get("stack_under", m.cfg.run_stack_under))
	var under_n: int = 0
	var seen_n: int = 0
	var ug: Underground = m.underground_for(run)  # PG8a: the underground planner of this run (null = off)
	var bu: float = m.lot_bu if m.lot_bu > 0.0 else 1.0
	var walk_n: int = mini(int(run.get("walk_n", n)), n)
	# RC4: the last room's slot (end_slot) is reserved before any other room is laid
	var end: Dictionary = run.get("end", {})
	var end_rec: Dictionary = {}
	if not end.is_empty() and depth > 0:
		end_rec = _end_room(m, run, end, depth - 1, depth, ug)
		if bool(end["under"]):
			used_under["f/%d" % int(end["i"])] = true
		elif int(end["k"]) >= 0:
			used_above["%d/%d" % [int(end["k"]), int(end_rec["storey"])]] = true
			lot_rooms[int(end["i"])] = int(lot_rooms.get(int(end["i"]), 0)) + 1
	for l in depth:
		var t: float = (float(l) + 0.5) / float(depth) * float(walk_n - 1)
		var nodes: Array = (layers[l] as Array).duplicate()
		var own_id: int = -1
		var own_ok: bool = int(run["own_i"]) >= 0
		if own_ok and m.cfg.run_end_at_site:
			# RC4: RC3's "own building on the frontage" only inside the last layer's step reach (else the step span breaks)
			own_ok = absf(float(int(run["own_i"])) - t) <= reach + 0.0001
		if l == depth - 1 and not nodes.is_empty() and (not end_rec.is_empty() or own_ok):
			own_id = int(nodes[0][0])
		nodes.sort_custom(func(a: Array, b: Array) -> bool: return int(a[1]) < int(b[1]) or (int(a[1]) == int(b[1]) and int(a[0]) < int(b[0])))
		seen_n += nodes.size()
		var u_want: int = clampi(roundi(float(seen_n) * m.cfg.run_underground_share) - under_n, 0, nodes.size() - (1 if own_id >= 0 else 0))
		var below_from: int = nodes.size() - u_want
		var at: int = clampi(roundi(t), 0, n - 1)
		for idx in nodes.size():
			var id: int = int(nodes[idx][0])
			var rec: Dictionary = {}
			if id == own_id and not end_rec.is_empty():
				rec = end_rec
			elif id == own_id:
				var oi: int = int(run["own_i"])
				var ok: int = int(run["own_k"])
				var fl: int = int(frontage[oi]["floors"])
				var sto: int = storey_of(m, l, depth, fl, is_tall(m, ok))
				used_above["%d/%d" % [ok, sto]] = true
				lot_rooms[oi] = int(lot_rooms.get(oi, 0)) + 1
				rec = _above(m, run, oi, ok, sto)
				rec["own"] = true
			else:
				var want_under: bool = idx >= below_from
				for stp in range(1, m.cfg.run_reach_steps + 1):
					var r: float = reach * float(stp)
					var order: Array[int] = _window(t, r, n)
					for kind in ([true, false] if want_under else [false, true]):
						rec = _take_under(m, run, order, used_under, false, ug) if kind else _take_above(m, run, order, l, depth, used_above, lot_rooms)
						if not rec.is_empty():
							break
					if rec.is_empty() and stp == 1 and stack > 0:
						# RC4b stacked floors: a second room on a frontage building of the layer, a storey up (then down)
						rec = _take_above(m, run, order, l, depth, used_above, lot_rooms, stack)
					if rec.is_empty() and stp == 1 and stack_under:
						# RC4b stacked floors below grade: the lower level under a taken road-level room
						rec = _take_under(m, run, order, used_under, true, ug)
					if not rec.is_empty() and rec.has("stacked"):
						stacked += 1
					if not rec.is_empty():
						if stp > 1:
							widened += 1
						break
				if rec.is_empty():
					street += 1
					rec = {"lot": cells[at], "cell": Rect2i(cells[at], Vector2i.ONE), "pos": Vector2(cells[at]) + Vector2(0.5, 0.5),
						"bid": "%d:%d" % [cells[at].x, cells[at].y], "building": false, "underground": false, "depth_bu": 0.0, "height_bu": 0.0,
						"place": PLACE_STREET, "storey": 0, "under_kind": "", "tier": TIER_NONE, "run_i": at}
			if bool(rec["underground"]):
				under_n += 1
			rec["street"] = cells[at]
			rec["along"] = at
			rec["anchor"] = int(rec["run_i"])
			rec["x_along_bu"] = float(int(rec["run_i"])) * bu
			rec["run_cell"] = cells[int(rec["run_i"])]
			rec["layer"] = l
			rec["slot_x_bu"] = null  # reserved: a later slot within an underground tier (art), not laid yet
			recs[id] = rec
	if bound:
		_bound_frames(m, layers, recs, ug)
	return {"recs": recs, "widened": widened, "street": street, "under": under_n, "stacked": stacked}


## PZ2B (designer 2026-11-28, "the netrun is the final stretch of real street before the target"): the column lots of a
## `depth`-layer netrun on `run`: one run lot per layer, the last `depth` lots leading up to the end lot (the end slot's
## lot, else the site's own frontage lot, else the walk's last lot), first layer first. A run too short for them keeps
## its first lots and the end lot ("short"). {"cols": Array[int], "end_i", "short"}. Pure.
static func final_columns(run: Dictionary, depth: int) -> Dictionary:
	var n: int = (run["cells"] as Array).size()
	var e: int = mini(int(run.get("walk_n", n)), n) - 1
	var end: Dictionary = run.get("end", {})
	if not end.is_empty():
		e = int(end["i"])
	elif int(run.get("own_i", -1)) >= 0:
		e = int(run["own_i"])
	var short: bool = e - (depth - 1) < 0
	var cols: Array[int] = []
	for l in depth:
		cols.append(mini(l, n - 1) if short else e - (depth - 1 - l))
	if short and depth > 0:
		cols[depth - 1] = e
	return {"cols": cols, "end_i": e, "short": short}


## PZ2E (designer 2026-11-28, "netrun spacing (shorter stretch, no shared columns)"): the rooms of `layers` (per layer,
## [node id, row] pairs) on the final stretch of `run`, as short as the real buildings allow. Every run lot i up to the end
## lot (final_columns' end_i) has `final_lot_slots` sub-columns along its frontage (final_slot_step_lots apart, centred on
## the lot); each layer takes one sub-column, so several layers share a lot. A sub-column's seats are the rows band
## (PZ2D, 1A): the lot's real frontage building's storeys band_top .. 0 (top first; never the site's own building; the
## storey cap as RC4) and the one underground level (the shallowest seated slot of s / f / s2 under the lot,
## final_under_rooms of them), each sub-column at its own x (a room cut into the building's storey there, side by side with
## its neighbours'). The layers go back from the end lot (the last layer, the end room, on it) to the first sub-column
## that holds every room of the layer (the fewest lots: a lot too small for the layer is passed, empty), so a later layer
## never stands before an earlier one; a lot's layers then take adjacent sub-columns placed so the widest step between two
## layers is the least (_justify). As PZ2D the running underground share (run_underground_share) sends a layer's last rows
## to the under level, the rest take the building's lowest band storeys; a layer's rooms go top seat down in row order
## (ties by id): each layer one vertical line, the layers left to right, so the
## generator's links (non-crossing in row order) never cross on screen (PNB1). No sub-column left for a layer in the band:
## the deeper under slots count too (counted in "deep"); none at all: the street lot (PLACE_STREET, "street") and "short".
## The last layer's first node is the end room (_end_room; the site's own building on the end lot), held in the band
## (_in_band). `bound`: the frame rule. Returns place_rooms' record plus "columns" (per layer its lot), "short", "deep".
static func place_final(m: BCityMap, run: Dictionary, layers: Array, bound: bool) -> Dictionary:
	var cells: Array[Vector2i] = run["cells"]
	var depth: int = layers.size()
	var front_k: PackedInt32Array = run["front_k"]
	var frontage: Array = run["frontage"]
	var recs: Dictionary = {}
	var under_n: int = 0
	var seen_n: int = 0
	var street: int = 0
	var ug: Underground = m.underground_for(run)
	var bu: float = m.lot_bu if m.lot_bu > 0.0 else 1.0
	var e: int = int(final_columns(run, 1)["end_i"])
	var end: Dictionary = run.get("end", {})
	var n_sub: int = maxi(m.cfg.final_lot_slots, 1)
	var used_above: Dictionary = {}  # "k/storey" -> true (the end room's)
	var used_under: Dictionary = {}  # "slot/i" -> true (the end room's)
	var own_id: int = -1
	var own_rec: Dictionary = {}
	if depth > 0 and not (layers[depth - 1] as Array).is_empty():
		var first_id: int = int((layers[depth - 1] as Array)[0][0])
		if not end.is_empty():
			own_id = first_id
			own_rec = _end_room(m, run, end, depth - 1, depth, ug)
		elif int(run["own_i"]) >= 0 and int(run["own_i"]) == e:
			own_id = first_id
			var ok: int = int(run["own_k"])
			own_rec = _above(m, run, e, ok, storey_of(m, depth - 1, depth, int(frontage[e]["floors"]), is_tall(m, ok)))
			own_rec["own"] = true
		own_rec = _in_band(m, run, own_rec)
		if own_rec.is_empty():
			own_id = -1
		elif bool(own_rec["underground"]):
			used_under["f/%d" % int(own_rec["run_i"])] = true
		elif int(own_rec["run_i"]) >= 0 and int(own_rec["run_i"]) < front_k.size():
			used_above["%d/%d" % [int(front_k[int(own_rec["run_i"])]), int(own_rec["storey"])]] = true
	# each layer's rooms but the end room, in row order (ties by id)
	var rest: Array = []
	for l in depth:
		var nodes: Array = (layers[l] as Array).filter(func(nd: Array) -> bool: return int(nd[0]) != own_id)
		nodes.sort_custom(func(a: Array, b: Array) -> bool: return int(a[1]) < int(b[1]) or (int(a[1]) == int(b[1]) and int(a[0]) < int(b[0])))
		rest.append(nodes)
	# the seats of every lot up to the end lot (each of its sub-columns has the same seats)
	var seats: Array[Dictionary] = []
	for i in e + 1:
		seats.append(_lot_seats(m, run, i, used_above, used_under))
	# back from the end lot: each layer on the first sub-column that holds it (pass 2: the deeper under slots count too)
	var place: Array[Vector2i] = []
	var deep_on: bool = false
	var short: bool = false
	for pass_i in 2:
		deep_on = pass_i == 1
		place.clear()
		var i: int = e
		var sub: int = n_sub - 1
		var ok_all: bool = true
		for l in range(depth - 1, -1, -1):
			var need: int = (rest[l] as Array).size()
			if l == depth - 1 and own_id >= 0:
				place.push_front(Vector2i(e, sub))  # the end room's sub-column (its other rooms, if any, share its seats)
			else:
				while i >= 0 and need > _seat_n(seats[i], deep_on):
					i -= 1
					sub = n_sub - 1
				if i < 0:
					ok_all = false
					break
				place.push_front(Vector2i(i, sub))
			sub -= 1
			if sub < 0:
				i -= 1
				sub = n_sub - 1
		if ok_all:
			break
	if place.size() < depth:  # the run is too short even with the deeper slots: the rest on the first lot ("short")
		short = true
		while place.size() < depth:
			place.push_front(Vector2i(0, 0))
	_justify(m, place, n_sub)
	var deep: int = 0
	var cols: Array[int] = []
	for l in depth:
		var i: int = place[l].x
		var sub: int = place[l].y
		cols.append(i)
		var st: Dictionary = seats[i] if i < seats.size() else _lot_seats(m, run, i, used_above, used_under)
		var k: int = front_k[i]
		var nodes: Array = rest[l]
		# as PZ2D: the running underground share sends the layer's last rows to the under level, the rest take the
		# building's lowest band storeys (top first); what fits neither: the deeper slots
		var ups: Array = st["above"]
		var lvl: Array = st["under"]
		seen_n += (layers[l] as Array).size()
		var u: int = clampi(roundi(float(seen_n) * m.cfg.run_underground_share) - under_n, 0, mini(nodes.size(), lvl.size()))
		var a: int = mini(nodes.size() - u, ups.size())
		u = mini(nodes.size() - a, lvl.size())
		var col: Array[Dictionary] = []
		for s: int in ups.slice(ups.size() - a):
			col.append(_above(m, run, i, k, s))
		for sl: String in lvl.slice(0, u):
			col.append(_under_at(m, run, i, sl, ug))
		var level_n: int = col.size()
		for sl: String in st["deep"]:
			col.append(_under_at(m, run, i, sl, ug))
		for j in nodes.size():
			var rec: Dictionary = {}
			if j < col.size():
				rec = col[j]
				if j >= level_n:
					deep += 1
			else:
				street += 1
				rec = {"lot": cells[i], "cell": Rect2i(cells[i], Vector2i.ONE), "pos": Vector2(cells[i]) + Vector2(0.5, 0.5),
					"bid": "%d:%d" % [cells[i].x, cells[i].y], "building": false, "underground": false, "depth_bu": 0.0, "height_bu": 0.0,
					"place": PLACE_STREET, "storey": 0, "under_kind": "", "tier": TIER_NONE, "run_i": i}
			recs[int(nodes[j][0])] = rec
		if l == depth - 1 and own_id >= 0:
			recs[own_id] = own_rec
		for nd: Array in layers[l]:
			var rec2: Dictionary = recs[int(nd[0])]
			if bool(rec2["underground"]):
				under_n += 1
			rec2["street"] = cells[i]
			rec2["along"] = i
			rec2["anchor"] = int(rec2["run_i"])
			rec2["x_along_bu"] = (float(i) + sub_offset(m, sub)) * bu
			rec2["run_cell"] = cells[int(rec2["run_i"])]
			rec2["layer"] = l
			rec2["column"] = i
			rec2["sub"] = sub
			rec2["slot_x_bu"] = null
	if bound:
		_bound_frames(m, layers, recs, ug)
	return {"recs": recs, "widened": 0, "street": street, "under": under_n, "stacked": 0, "columns": cols, "short": short, "deep": deep}


## PZ2E: the layers of each lot of `place` (per layer Vector2i(lot, sub-column), lots non-decreasing) moved to a run of
## adjacent sub-columns of that lot, its first one chosen so the widest step between two consecutive layers along the
## street is the least it can be (what the focus framing of two layers has to hold), ties: the smaller sum of steps, then
## the leftmost first sub-columns. Changed in place. Pure.
static func _justify(m: BCityMap, place: Array[Vector2i], n_sub: int) -> void:
	var lots: Array[int] = []
	var size: Dictionary = {}
	for p: Vector2i in place:
		if not size.has(p.x):
			lots.append(p.x)
		size[p.x] = int(size.get(p.x, 0)) + 1
	# best[s0] for the lots so far: [widest step, sum of steps, the first sub-columns chosen]
	var best: Dictionary = {}
	for li in lots.size():
		var lot: int = lots[li]
		var j: int = mini(int(size[lot]), n_sub)
		var nxt: Dictionary = {}
		for s0 in range(0, n_sub - j + 1):
			var first_x: float = float(lot) + sub_offset(m, s0)
			if li == 0:
				nxt[s0] = [0.0, 0.0, [s0]]
				continue
			var pick: Array = []
			for q: int in best:
				var prev: Array = best[q]
				var pl: int = lots[li - 1]
				var last_x: float = float(pl) + sub_offset(m, q + mini(int(size[pl]), n_sub) - 1)
				var g: float = first_x - last_x
				var cand: Array = [maxf(float(prev[0]), g), float(prev[1]) + g, (prev[2] as Array) + [s0]]
				if pick.is_empty() or float(cand[0]) < float(pick[0]) - 0.0001 or (absf(float(cand[0]) - float(pick[0])) <= 0.0001 and float(cand[1]) < float(pick[1]) - 0.0001):
					pick = cand
			nxt[s0] = pick
		best = nxt
	var win: Array = []
	for s0: int in best:
		var c: Array = best[s0]
		if win.is_empty() or float(c[0]) < float(win[0]) - 0.0001 or (absf(float(c[0]) - float(win[0])) <= 0.0001 and float(c[1]) < float(win[1]) - 0.0001):
			win = c
	if win.is_empty():
		return
	var starts: Array = win[2]
	var seen: Dictionary = {}
	for l in place.size():
		var lot2: int = place[l].x
		var li2: int = lots.find(lot2)
		var at: int = int(seen.get(lot2, 0))
		seen[lot2] = at + 1
		place[l] = Vector2i(lot2, mini(int(starts[li2]) + at, n_sub - 1))


## PZ2E: the offset (lots, from the lot's centre) of sub-column `sub` of a final-stretch lot: final_lot_slots of them,
## final_slot_step_lots apart, centred on the lot. Pure.
static func sub_offset(m: BCityMap, sub: int) -> float:
	var n: int = maxi(m.cfg.final_lot_slots, 1)
	return (float(clampi(sub, 0, n - 1)) - float(n - 1) * 0.5) * m.cfg.final_slot_step_lots


## PZ2E: the seats of one sub-column of final-stretch run lot `i`: {"above": the frontage building's free band storeys, top
## first (none on the site's own building, an open lot or a building rooms may not take), "under": the one underground
## level (the shallowest seated free slots of s / f / s2, final_under_rooms of them), "deep": the deeper free slots}.
## `used_above` / `used_under`: the end room's seats. Pure.
static func _lot_seats(m: BCityMap, run: Dictionary, i: int, used_above: Dictionary, used_under: Dictionary) -> Dictionary:
	var front_k: PackedInt32Array = run["front_k"]
	var k: int = front_k[i]
	var above: Array[int] = []
	if k >= 0 and k != int(run["own_k"]) and room_ok(m, k):
		var cap: int = mini(band_top(m), mini(maxi(int(run["frontage"][i]["floors"]) - 1, 0), m.cfg.tall_room_max_storey if is_tall(m, k) else m.cfg.storey_max))
		for s in range(cap, -1, -1):
			if not used_above.has("%d/%d" % [k, s]):
				above.append(s)
	var ug: Underground = m.underground_for(run)
	var cands: Array[Dictionary] = []
	for sl: String in ["s", "f", "s2"]:
		if sl == "f" and int(run["base"][i]) == 0 and int(run["plaza"][i]) == 0:
			continue
		if sl == "s2" and not bool(run.get("stack_under", m.cfg.run_stack_under)):
			continue
		if not used_under.has("%s/%d" % [sl, i]):
			cands.append({"sl": sl, "mid": _under_mid(m, _under_at(m, run, i, sl, ug))})
	cands.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return float(p["mid"]) < float(q["mid"]))
	var level: Array[String] = []
	var deeper: Array[String] = []
	for j in cands.size():
		if j < maxi(m.cfg.final_under_rooms, 0):
			level.append(String(cands[j]["sl"]))
		else:
			deeper.append(String(cands[j]["sl"]))
	return {"above": above, "under": level, "deep": deeper}


## PZ2E: how many rooms one sub-column of a lot with seats `st` (_lot_seats) holds (the band; `deep`: the deeper slots too).
static func _seat_n(st: Dictionary, deep: bool) -> int:
	return (st["above"] as Array).size() + (st["under"] as Array).size() + ((st["deep"] as Array).size() if deep else 0)


## PZ2D: the highest storey a final-stretch room stands at (final_band_storeys - 1). Pure.
static func band_top(m: BCityMap) -> int:
	return maxi(m.cfg.final_band_storeys, 1) - 1


## PZ2D: end room `rec` (_end_room or the site's own building) held inside the rows band: a frontage room on a storey over
## band_top moves down to it (its other fields kept). The Solace HQ and underground rooms as they are. Pure.
static func _in_band(m: BCityMap, run: Dictionary, rec: Dictionary) -> Dictionary:
	if rec.is_empty() or bool(rec.get("underground", false)) or bool(rec.get("hq", false)) or int(rec.get("storey", 0)) <= band_top(m):
		return rec
	var k: int = m.cell_index_at((rec["cell"] as Rect2i).position)
	if k < 0:
		return rec
	var out: Dictionary = _above(m, run, int(rec["run_i"]), k, band_top(m))
	for key: String in ["own", "end", "slot", "unit"]:
		if rec.has(key):
			out[key] = rec[key]
	out["bid"] = rec["bid"] if k == int(run["own_k"]) else out["bid"]
	return out


## PZ2B: how deep (BU) underground room `rec` stands for the row order: its seated box's middle (PG8a slot, metres), else
## its depth.
static func _under_mid(m: BCityMap, rec: Dictionary) -> float:
	var sl: Dictionary = rec.get("slot", {})
	if not sl.is_empty() and m.m_per_bu > 0.0:
		return (float(sl["z0"]) + float(sl["z1"])) * 0.5 / m.m_per_bu
	return float(rec["depth_bu"])


## PZ2B: the underground room of slot `slot` under run lot `i` ("s": under the road, tier 0; "f": the basement / plaza under
## the frontage lot, tier 1; "s2": the lower drop under the road, tier 1), seated in the planner's volumes when `ug` is given.
static func _under_at(m: BCityMap, run: Dictionary, i: int, slot: String, ug: Underground) -> Dictionary:
	var c: Vector2i = (run["cells"] as Array)[i]
	var rec: Dictionary = {}
	if slot == "f":
		var f: Vector2i = run["frontage"][i]["lot"]
		rec = {"lot": f, "cell": Rect2i(f, Vector2i.ONE), "pos": Vector2(f) + Vector2(0.5, 0.5), "bid": "u:%d:%d" % [f.x, f.y],
			"building": false, "underground": true, "depth_bu": m.cfg.underground_depth_bu, "height_bu": 0.0, "place": PLACE_UNDERGROUND,
			"storey": 0, "under_kind": UNDER_BASEMENT if int(run["base"][i]) == 1 else UNDER_PLAZA, "tier": TIER_LOWER, "run_i": i}
	elif slot == "s2":
		rec = {"lot": c, "cell": Rect2i(c, Vector2i.ONE), "pos": Vector2(c) + Vector2(0.5, 0.5), "bid": "s2:%d:%d" % [c.x, c.y],
			"building": false, "underground": true, "depth_bu": m.cfg.underground_depth_bu, "height_bu": 0.0, "place": PLACE_UNDERGROUND,
			"storey": 0, "under_kind": under_road_kind(m, c), "tier": TIER_LOWER, "run_i": i, "stacked": -1}
	else:
		rec = {"lot": c, "cell": Rect2i(c, Vector2i.ONE), "pos": Vector2(c) + Vector2(0.5, 0.5), "bid": "s:%d:%d" % [c.x, c.y],
			"building": false, "underground": true, "depth_bu": m.cfg.under_street_depth_bu, "height_bu": 0.0, "place": PLACE_UNDERGROUND,
			"storey": 0, "under_kind": under_road_kind(m, c), "tier": TIER_STREET, "run_i": i}
	_seat_rec(m, ug, rec)
	return rec


## The run indices within `r` of point `t` (at least the nearest), nearest first, ties: the lower index.
static func _window(t: float, r: float, n: int) -> Array[int]:
	var lo: int = maxi(0, mini(ceili(t - r - 0.0001), roundi(t)))
	var hi: int = mini(n - 1, maxi(floori(t + r + 0.0001), roundi(t)))
	var out: Array[int] = []
	for i in range(lo, hi + 1):
		out.append(i)
	out.sort_custom(func(a: int, b: int) -> bool: return absf(float(a) - t) < absf(float(b) - t) or (absf(float(a) - t) == absf(float(b) - t) and a < b))
	return out


static func _above(m: BCityMap, run: Dictionary, i: int, k: int, sto: int) -> Dictionary:
	var f: Vector2i = run["frontage"][i]["lot"]
	var r: Rect2i = m.cells[k]
	var bid: String = "%d:%d" % [r.position.x, r.position.y]
	return {"lot": r.position, "cell": r, "pos": Vector2(f) + Vector2(0.5, 0.5), "bid": bid if k == int(run["own_k"]) else "%s/%d" % [bid, sto],
		"building": true, "underground": false, "depth_bu": 0.0, "height_bu": m._top(k), "place": PLACE_FRONTAGE, "storey": sto,
		"under_kind": "", "tier": TIER_NONE, "run_i": i, "front_lot": f, "frame_bu": frame_bu(m, k, sto)}


## RC4 (designer 2026-11-16: "just let it go off screen and we only keep its netrun room nodes in frame"): what a room on
## building `k` at storey `sto` holds the street frame to (BU above grade): a tall building (is_tall) only up to its room's
## storey top ((sto + 1) x storey_bu; the tower runs off the top of the frame), any other building its roof.
static func frame_bu(m: BCityMap, k: int, sto: int) -> float:
	if is_tall(m, k):
		return minf(m._top(k), float(sto + 1) * m.cfg.storey_bu)
	return m._top(k)


## The tall-building threshold (BU): a roof above it leaves the shallowest underground tier room no room under
## `frame_span_max_bu` (cap - the tier floor). RC3: no room on such a building (it stays drawn); RC4 (`tall_rooms`): rooms
## on its bottom floors (storey_of's `tall`), framed only up to them (frame_bu).
static func room_top_max(m: BCityMap) -> float:
	return m.cfg.frame_span_max_bu - maxf(m.cfg.underground_min_bu, m.cfg.under_street_depth_bu)


## A frontage room for layer `l`: the nearest building in `order` with no room at the layer's storey (a lot without a room
## first). RC4b `stack` > 0 (stacked floors): instead the layer's storey + 1 .. + stack, then - 1 .. - stack, on the
## nearest building in `order` where that storey is free and inside 0 .. min(floors - 1, the storey cap) (nearest storey
## offset first, up before down, then nearest lot); the record carries "stacked" (the offset).
static func _take_above(m: BCityMap, run: Dictionary, order: Array[int], l: int, depth: int, used: Dictionary, lot_rooms: Dictionary, stack: int = 0) -> Dictionary:
	var front_k: PackedInt32Array = run["front_k"]
	if stack > 0:
		var offs: Array[int] = []
		for d in range(1, stack + 1):
			offs.append(d)
			offs.append(-d)
		for d in offs:
			for i in order:
				var k: int = front_k[i]
				if k < 0 or k == int(run["own_k"]) or not room_ok(m, k):
					continue
				var fl: int = int(run["frontage"][i]["floors"])
				var tall: bool = is_tall(m, k)
				var sto: int = storey_of(m, l, depth, fl, tall) + d
				var cap: int = mini(maxi(fl - 1, 0), m.cfg.tall_room_max_storey if tall else m.cfg.storey_max)
				if sto < 0 or sto > cap or used.has("%d/%d" % [k, sto]):
					continue
				used["%d/%d" % [k, sto]] = true
				lot_rooms[i] = int(lot_rooms.get(i, 0)) + 1
				var rec: Dictionary = _above(m, run, i, k, sto)
				rec["stacked"] = d
				return rec
		return {}
	var best: int = -1
	for pass_i in 2:  # a frontage lot with no room yet first, then any
		for i in order:
			var k: int = front_k[i]
			if k < 0 or k == int(run["own_k"]) or not room_ok(m, k):
				continue
			if pass_i == 0 and lot_rooms.has(i):
				continue
			var sto: int = storey_of(m, l, depth, int(run["frontage"][i]["floors"]), is_tall(m, k))
			if used.has("%d/%d" % [k, sto]):
				continue
			best = i
			break
		if best >= 0:
			break
	if best < 0:
		return {}
	var bk: int = front_k[best]
	var s: int = storey_of(m, l, depth, int(run["frontage"][best]["floors"]), is_tall(m, bk))
	used["%d/%d" % [bk, s]] = true
	lot_rooms[best] = int(lot_rooms.get(best, 0)) + 1
	return _above(m, run, best, bk, s)


## An underground room: the nearest free basement / plaza under a frontage lot, else the room under the street lot.
## RC4b `stack` (stacked floors below grade, `run_stack_under`): instead the lower level under a street lot whose road-level
## room is taken (the lower drop, tier 1, `underground_depth_bu`, clamped by the frame rule; same subway / utility kind),
## nearest first; the record carries "stacked" -1.
static func _take_under_plain(m: BCityMap, run: Dictionary, order: Array[int], used: Dictionary, stack: bool = false) -> Dictionary:
	var cells: Array[Vector2i] = run["cells"]
	if stack:
		for i in order:
			if used.has("s/%d" % i) and not used.has("s2/%d" % i):
				used["s2/%d" % i] = true
				var c2: Vector2i = cells[i]
				return {"lot": c2, "cell": Rect2i(c2, Vector2i.ONE), "pos": Vector2(c2) + Vector2(0.5, 0.5), "bid": "s2:%d:%d" % [c2.x, c2.y],
					"building": false, "underground": true, "depth_bu": m.cfg.underground_depth_bu, "height_bu": 0.0, "place": PLACE_UNDERGROUND,
					"storey": 0, "under_kind": under_road_kind(m, c2), "tier": TIER_LOWER, "run_i": i,
					"stacked": -1}
		return {}
	for i in order:
		var f: Vector2i = run["frontage"][i]["lot"]
		if not used.has("f/%d" % i) and (int(run["base"][i]) == 1 or int(run["plaza"][i]) == 1):
			used["f/%d" % i] = true
			var kind: String = UNDER_BASEMENT if int(run["base"][i]) == 1 else UNDER_PLAZA
			return {"lot": f, "cell": Rect2i(f, Vector2i.ONE), "pos": Vector2(f) + Vector2(0.5, 0.5), "bid": "u:%d:%d" % [f.x, f.y],
				"building": false, "underground": true, "depth_bu": m.cfg.underground_depth_bu, "height_bu": 0.0, "place": PLACE_UNDERGROUND,
				"storey": 0, "under_kind": kind, "tier": TIER_LOWER, "run_i": i}
		if not used.has("s/%d" % i):
			used["s/%d" % i] = true
			var c: Vector2i = cells[i]
			return {"lot": c, "cell": Rect2i(c, Vector2i.ONE), "pos": Vector2(c) + Vector2(0.5, 0.5), "bid": "s:%d:%d" % [c.x, c.y],
				"building": false, "underground": true, "depth_bu": m.cfg.under_street_depth_bu, "height_bu": 0.0, "place": PLACE_UNDERGROUND,
				"storey": 0, "under_kind": under_road_kind(m, c), "tier": TIER_STREET, "run_i": i}
	return {}


## S8R (designer 2026-11-18 PM, procgen plan: subway only under rail): the kind of a room under the road at street lot `l`:
## a subway room only where a metro line, rail tunnel or station runs under it (BCityMap.metro_at > 0), every other one a
## utility room. Before S8R a cross street made a subway; the kind is a look (art's room kit), no rule reads it.
static func under_road_kind(m: BCityMap, l: Vector2i) -> String:
	return UNDER_SUBWAY if m.metro_at(l) > 0 else UNDER_UTILITY


## An underground room (see _take_under_plain), seated in the underground planner's volumes when `ug` is given.
static func _take_under(m: BCityMap, run: Dictionary, order: Array[int], used: Dictionary, stack: bool = false, ug: Underground = null) -> Dictionary:
	var rec: Dictionary = _take_under_plain(m, run, order, used, stack)
	_seat_rec(m, ug, rec)
	return rec


## PG8a (designer A-195): seats underground room `rec` in a legal room box of the planner `ug` (Underground.slots_at) on its
## run lot: a basement under its building's footprint, a plaza's undercroft, under the street the metro box (a station,
## a rail tunnel) or the utility gallery, the lower drop under the street the undercity tunnel or the deep service corridor.
## The room's depth_bu becomes the box's bottom (metres through Underground.bu_of); rec["slot"] is the box. Nothing else
## of the record changes (kinds, tiers, lots: the rules outcome is the planner's own to not touch). No `ug`, no room
## volume there: the record keeps its configured depth and has no "slot".
static func _seat_rec(m: BCityMap, ug: Underground, rec: Dictionary) -> void:
	if ug == null or rec.is_empty() or not bool(rec.get("underground", false)):
		return
	var kinds: Array[StringName] = []
	var zone: StringName = Underground.ZONE_CARRIAGEWAY
	if int(rec["tier"]) == TIER_STREET:
		kinds = [Underground.K_METRO, Underground.K_UTILITY]
	elif rec.has("stacked"):
		kinds = [Underground.K_TUNNEL, Underground.K_SERVICE]
	else:
		zone = Underground.ZONE_FRONTAGE
		kinds = [Underground.K_BASEMENT, Underground.K_SERVICE]
	var c: Array[Dictionary] = ug.slots_at(int(rec["run_i"]), zone, kinds)
	if c.is_empty():
		return
	rec["slot"] = level_slot(ug, c[0])
	rec["depth_bu"] = Underground.bu_of(float(rec["slot"]["z1"]), m.m_per_bu)


## S8R (PROCGEN_REDESIGN 5.3 "rooms are storeys of units"; the Street / Close row: storeys, ground_h, basements from S5):
## every frontage room of `recs` on a building with an S5 unit (BCityMap.cell_units) takes a real storey of that unit as
## its box, rec["unit"] = {"storey" (the real storey, 0 = the ground storey), "storeys", "z0_m", "z1_m" (metres over the
## building's ground: the ground storey [0, ground_h], storey r [ground_h + (r - 1) storey_h, ground_h + r storey_h]),
## "h_m" (the unit's roof)}. The rules' storey (a spread over the layers, record "storey") is kept; the real storey is it
## clamped under the unit's top, and rooms of one building keep distinct storeys from the top down (by rules storey,
## then node id) while the unit has storeys left. No unit (golden mode, a cell with no S5 building, the HQ landmark):
## no "unit", and the view keeps the zr_room_* constants. Nothing else of a record changes (a box only).
static func seat_units(m: BCityMap, recs: Dictionary) -> void:
	if m.cell_units.is_empty():
		return
	var by_k: Dictionary = {}
	for nid in recs:
		var r: Dictionary = recs[nid]
		if String(r.get("place", "")) != PLACE_FRONTAGE or not bool(r.get("building", false)) or bool(r.get("hq", false)):
			continue
		var k: int = m.cell_index_at((r["cell"] as Rect2i).position)
		if k < 0 or k >= m.cell_units.size() or int((m.cell_units[k] as Dictionary).get("storeys", 0)) <= 0:
			continue
		if not by_k.has(k):
			by_k[k] = []
		(by_k[k] as Array).append(int(nid))
	var ks: Array = by_k.keys()
	IdSort.sort_ids(ks)
	for k in ks:
		var u: Dictionary = m.cell_units[int(k)]
		var n: int = int(u["storeys"])
		var ids: Array = by_k[k]
		ids.sort_custom(func(a: int, b: int) -> bool:
			var sa: int = int(recs[a]["storey"])
			var sb: int = int(recs[b]["storey"])
			return sa > sb or (sa == sb and a < b))
		var prev: int = n
		for nid in ids:
			var r: Dictionary = recs[nid]
			var real: int = mini(int(r["storey"]), prev - 1)
			real = maxi(real, 0)
			prev = real if real > 0 else 1
			r["unit"] = unit_storey(u, real)


## S8R: the box of storey `real` of S5 unit `u` (seat_units' "unit" record), metres over the building's ground.
static func unit_storey(u: Dictionary, real: int) -> Dictionary:
	var gh: float = float(u["ground_h_m"])
	var sh: float = float(u["storey_h_m"])
	var z0: float = 0.0 if real == 0 else gh + float(real - 1) * sh
	var z1: float = gh if real == 0 else z0 + sh
	return {"storey": real, "storeys": int(u["storeys"]), "z0_m": z0, "z1_m": z1, "h_m": float(u["h_m"])}


## S8R (PROCGEN_REDESIGN 5.3, rooms are storeys of units): slot `s` (a copy) as the box a room takes in it. A basement
## slot spans every level of its building's basement; the room takes its first level (B1: from the basement's top down
## one `level_m`), with "level" 0 and "levels" (the basement's count). Any other kind keeps its whole box.
static func level_slot(ug: Underground, s: Dictionary) -> Dictionary:
	var out: Dictionary = s.duplicate()
	if out.get("kind", &"") != Underground.K_BASEMENT or ug.cfg.level_m <= 0.0:
		return out
	var z0: float = float(out["z0"])
	out["levels"] = maxi(1, roundi((float(out["z1"]) - z0) / ug.cfg.level_m))
	out["level"] = 0
	out["z1"] = minf(float(out["z1"]), z0 + ug.cfg.level_m)
	return out


## The frame rule on the run (RC2's, reduced to the frame windows along the run): per street frame (BCityMap.frames), the
## tallest frontage room (its frame_bu: the roof, or a tall building's room storey, RC4) plus the deepest underground room
## stays within `frame_span_max_bu`: the frame's tier 2 rooms are clamped (never shallower than under_street_depth_bu, the
## tier 1 depth, nor underground_min_bu). The frontage is the street's own, so nothing moves.
static func _bound_frames(m: BCityMap, layers: Array, recs: Dictionary, ug: Underground = null) -> void:
	var floor_bu: float = maxf(m.cfg.underground_min_bu, m.cfg.under_street_depth_bu)
	for w in m.frames(layers.size()):
		var above: float = 0.0
		for li in w:
			for nd in layers[li]:
				var r: Dictionary = recs[int(nd[0])]
				if bool(r["building"]):
					above = maxf(above, float(r.get("frame_bu", r["height_bu"])))
		for li in w:
			for nd in layers[li]:
				var r: Dictionary = recs[int(nd[0])]
				if r.has("slot"):
					_clamp_slot(m, ug, r, above, floor_bu)
				elif bool(r["underground"]) and int(r["tier"]) == TIER_LOWER and above + float(r["depth_bu"]) > m.cfg.frame_span_max_bu:
					r["depth_bu"] = maxf(floor_bu, minf(float(r["depth_bu"]), m.cfg.frame_span_max_bu - above))


## PG8a: the frame rule for a seated room: its depth stays within what the frame leaves (cap - above, never under the tier
## floor), its box cut to that depth. A box no longer holding a room of `underground_planner room_min_m` at that depth is
## re-seated in the shallowest room box of its lot (still a legal volume), else the room loses its slot and keeps the
## depth (reported by the planner's test, never silent).
static func _clamp_slot(m: BCityMap, ug: Underground, r: Dictionary, above: float, floor_bu: float) -> void:
	var allowed_bu: float = maxf(floor_bu, m.cfg.frame_span_max_bu - above)
	if float(r["depth_bu"]) <= allowed_bu + 0.0001:
		return
	var allowed_m: float = allowed_bu * m.m_per_bu
	var s: Dictionary = r["slot"]
	if float(s["z0"]) + ug.cfg.room_min_m > allowed_m:
		var zone := StringName(s["zone"])
		s = {}
		for c in ug.slots_at(int(r["run_i"]), zone):
			if float(c["z0"]) + ug.cfg.room_min_m <= allowed_m and (s.is_empty() or float(c["z0"]) < float(s["z0"])):
				s = level_slot(ug, c)
		if s.is_empty():
			r.erase("slot")
			r["depth_bu"] = allowed_bu
			return
	s = s.duplicate()
	s["z1"] = minf(float(s["z1"]), allowed_m)
	r["slot"] = s
	r["depth_bu"] = Underground.bu_of(float(s["z1"]), m.m_per_bu)
