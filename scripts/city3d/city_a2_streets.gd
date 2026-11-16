class_name CityA2Streets
extends RefCounted
## City layout P0 (CITY_GEN_EVAL section 3, rules 2-4 and 17): street hygiene over a seed's lot kinds, run by
## CityA2Builder._subdivide after the local grid, the open-land passes and the corridors, before any building is placed.
##  1. A2 stations become flagged plaza lots (a street lot every route can reach).
##  2. Local street lots that touch the sea are given back to the land (no street ends in the bay or runs along the shore).
##  3. Dead ends are pruned to a fixed point: a local street lot with at most one street neighbour goes, and so on along the stub.
##  4. Street islands are joined to the main network by a carved street (at most `city_a2_connect_reach` lots), or dropped.
##  5. Every Site gets a street: a carved street ending at the lot beside it, flagged a cul-de-sac (Solace's Sites stand in its lawn).
## A2 road lots are the plan's and never move. Flags (lot -> kind) mark the ends that are allowed: "plaza", "cul_de_sac", "quay"
## (an A2 road on the water or along the shore), "site_street" (a Site's carved street) and "plan_end" (an A2 road ending on its own, the plan's choice). All passes are
## deterministic (row order, DIRS order) and draw no random number. Streets inside the Solace district's interior are ignored:
## CitySolaceDistrict re-lays them as lawn after this pass.

const FLAG_PLAZA := "plaza"
const FLAG_CUL := "cul_de_sac"
const FLAG_RAMP := "ramp_end"
const FLAG_SITE := "site_street"
const FLAG_SOLACE := "solace_border"
const FLAG_QUAY := "quay"
const FLAG_PLAN_END := "plan_end"


## Tidies `kind` / `rank` in place. `base`: the lot kinds before the local grid was painted (what a given-back lot returns to);
## `corr`: the corridor lots (CityA2Corridors.lot_set); `zone`: CityA2Builder._site_zone. Returns {"flagged": lot -> String,
## "info": counts}.
static func tidy(plan: CityPlan, cfg: CampaignConfigData, kind: PackedByteArray, rank: PackedByteArray, base: PackedByteArray,
		corr: Dictionary, zone: Dictionary) -> Dictionary:
	var R := plan.rect
	var ras: CityA2Raster = plan.a2
	var n := R.size.x * R.size.y
	var ign := PackedByteArray()
	ign.resize(n)
	var sol := plan.has_territory(CitySolaceDistrict.TERR)  # whatever the layout flag: outside Solace the result must not depend on it
	if sol:
		for k in n:
			if kind[k] == CityA2Builder.K_STREET and rank[k] == 0:
				var l := _lot(R, k)
				if ras.territory(l.x, l.y) == CitySolaceDistrict.TERR and not CitySolaceDistrict._border(ras, R, l):
					ign[k] = 1
	var flagged := {}
	if sol:
		# The Solace park's outline runs over its border streets (CitySolacePark): they stay whatever the hygiene rules say.
		for k in n:
			if kind[k] == CityA2Builder.K_STREET and rank[k] == 0 and ign[k] == 0:
				var l := _lot(R, k)
				if ras.territory(l.x, l.y) == CitySolaceDistrict.TERR:
					flagged[l] = FLAG_SOLACE
	var info := {"stations": 0, "sea_trimmed": 0, "pruned": 0, "joined": 0, "dropped": 0, "site_streets": 0, "site_unresolved": 0, "plan_ends": 0, "quays": 0}
	# 0. P1 rule 6: the lot under a ramp end is a street lot (ground, bare and park lots become one; water and A2 road lots stay).
	if cfg.city_a2_ramp_land:
		for l in CityA2Corridors.ramp_ends(plan, CityView3D.CONFIG, R):
			var kr := _idx(R, l)
			if kind[kr] == CityA2Builder.K_GROUND or kind[kr] == CityA2Builder.K_BARE or kind[kr] == CityA2Builder.K_PARK:
				kind[kr] = CityA2Builder.K_STREET
				rank[kr] = 0
				flagged[l] = FLAG_RAMP
				info["ramp_ends"] = int(info.get("ramp_ends", 0)) + 1
	# 1. Stations.
	for sl in CityA2Corridors.station_lots(plan, R):
		var pick := Vector2i(1 << 30, 1 << 30)
		var cands: Array[Vector2i] = [sl]
		for dj in range(-1, 2):
			for di in range(-1, 2):
				if di != 0 or dj != 0:
					cands.append(sl + Vector2i(di, dj))
		for c in cands:
			if not R.has_point(c) or plan.a2_sites.has(c):
				continue
			var kc := kind[_idx(R, c)]
			if kc == CityA2Builder.K_STREET or ((kc == CityA2Builder.K_GROUND or kc == CityA2Builder.K_BARE) and not _touches_sea(ras, c)):
				pick = c
				break
		if pick.x != 1 << 30:
			var kp := _idx(R, pick)
			if kind[kp] != CityA2Builder.K_STREET:
				kind[kp] = CityA2Builder.K_STREET
				rank[kp] = 0
			flagged[pick] = FLAG_PLAZA
			info["stations"] += 1
	# 2. Local streets touching the sea: one that ends in the water is trimmed back to the land (to a fixed point); the runs that
	# remain along the shore (two street neighbours) are the quay / promenade and are flagged.
	for _round in maxi(cfg.city_a2_hygiene_sweeps, 1):
		var trimmed := false
		for k in n:
			if kind[k] == CityA2Builder.K_STREET and rank[k] == 0 and ign[k] == 0:
				var l := _lot(R, k)
				if not flagged.has(l) and _touches_sea(ras, l) and _road_count(R, kind, ign, l) < 2:
					_revert(plan, cfg, kind, rank, base, corr, zone, k)
					info["sea_trimmed"] += 1
					trimmed = true
		if not trimmed:
			break
	for k in n:
		if kind[k] == CityA2Builder.K_STREET and rank[k] == 0 and ign[k] == 0:
			var l := _lot(R, k)
			if not flagged.has(l) and _touches_sea(ras, l):
				flagged[l] = FLAG_QUAY
				info["quays"] += 1
	# 3. Dead ends, to a fixed point.
	info["pruned"] += _prune(R, kind, rank, base, ign, flagged, plan, cfg, corr, zone, info)
	# 4. Islands.
	_join(plan, cfg, kind, rank, base, ign, flagged, corr, zone, info)
	# 5. Sites.
	_site_streets(plan, cfg, kind, rank, ign, flagged, info)
	# Flags for A2 road ends the plan owns.
	for k in n:
		if kind[k] != CityA2Builder.K_STREET or rank[k] == 0 or ign[k] != 0:
			continue
		var l := _lot(R, k)
		if flagged.has(l):
			continue
		# An A2 road that runs on the water or along the shore is the plan's quay / waterfront road (the plan JSON owns it).
		if ras.is_water(l.x, l.y) or _touches_sea(ras, l):
			flagged[l] = FLAG_QUAY
			info["quays"] += 1
		elif _road_count(R, kind, ign, l) <= 1:
			flagged[l] = FLAG_PLAN_END
			info["plan_ends"] += 1
	return {"flagged": flagged, "info": info}


static func _lot(R: Rect2i, k: int) -> Vector2i:
	return Vector2i(R.position.x + k % R.size.x, R.position.y + k / R.size.x)


static func _idx(R: Rect2i, l: Vector2i) -> int:
	return (l.y - R.position.y) * R.size.x + (l.x - R.position.x)


static func _touches_sea(ras: CityA2Raster, l: Vector2i) -> bool:
	for d in CityA2Builder.DIRS:
		var q := l + d
		if ras.is_water(q.x, q.y) and not ras.is_river(q.x, q.y):
			return true
	return false


static func _all_streets(kind: PackedByteArray, n: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	for k in n:
		if kind[k] == CityA2Builder.K_STREET:
			out.append(k)
	return out


## Street / plaza neighbours of `l` that count as joined: streets (not the Solace interior's), plazas, and anything past the rect.
static func _road_count(R: Rect2i, kind: PackedByteArray, ign: PackedByteArray, l: Vector2i) -> int:
	var c := 0
	for d in CityA2Builder.DIRS:
		var q := l + d
		if not R.has_point(q):
			c += 1
			continue
		var kq := _idx(R, q)
		if (kind[kq] == CityA2Builder.K_STREET and ign[kq] == 0) or kind[kq] == CityA2Builder.K_PLAZA:
			c += 1
	return c


## The kind a given-back street lot returns to: its pre-grid kind, bare where the open-land, corridor or coast rules would have
## kept a building off it.
static func _revert(plan: CityPlan, cfg: CampaignConfigData, kind: PackedByteArray, rank: PackedByteArray, base: PackedByteArray,
		corr: Dictionary, zone: Dictionary, k: int) -> void:
	var R := plan.rect
	var l := _lot(R, k)
	var b := base[k]
	rank[k] = 0
	if b != CityA2Builder.K_GROUND:
		kind[k] = b
		return
	if plan.terrain != null and CityA2Builder._bare(plan.terrain, cfg, l, zone) and not CityA2Builder._near_site(plan, l):
		kind[k] = CityA2Corridors.open_kind(plan, cfg, l)  # high or steep ground, the sprawl edge
		return
	var open := corr.has(l)
	var sb := cfg.city_a2_coast_setback
	if not open and sb > 0 and not plan.a2_sites.has(l):
		var ras: CityA2Raster = plan.a2
		for dj in range(-sb, sb + 1):
			for di in range(-sb, sb + 1):
				if ras.is_water(l.x + di, l.y + dj) and not ras.is_river(l.x + di, l.y + dj):
					open = true
	# Open land under a deck or on the shore: a park strip in the dense zone (CityA2Corridors.open_kind), else bare.
	kind[k] = CityA2Corridors.open_kind(plan, cfg, l) if open else CityA2Builder.K_GROUND


## Prunes dead-end local street runs to a fixed point (at most `city_a2_hygiene_sweeps` rounds); returns how many lots went.
## A run of at most `city_a2_cul_de_sac_max` lots that joins the network stays: its end lot is flagged a cul-de-sac.
static func _prune(R: Rect2i, kind: PackedByteArray, rank: PackedByteArray, base: PackedByteArray, ign: PackedByteArray, flagged: Dictionary,
		plan: CityPlan, cfg: CampaignConfigData, corr: Dictionary, zone: Dictionary, info: Dictionary) -> int:
	var gone := 0
	var n := kind.size()
	for _round in maxi(cfg.city_a2_hygiene_sweeps, 1):
		var changed := false
		for k in n:
			if kind[k] != CityA2Builder.K_STREET or rank[k] != 0 or ign[k] != 0:
				continue
			var l := _lot(R, k)
			if flagged.has(l) or _road_count(R, kind, ign, l) > 1:
				continue
			var run := _run_from(R, kind, rank, ign, flagged, l)
			changed = true
			if bool(run["joined"]) and (run["lots"] as Array).size() <= cfg.city_a2_cul_de_sac_max:
				flagged[l] = FLAG_CUL
				info["culs"] = int(info.get("culs", 0)) + 1
				continue
			for q: Vector2i in run["lots"]:
				_revert(plan, cfg, kind, rank, base, corr, zone, _idx(R, q))
				gone += 1
		if not changed:
			break
	return gone


## The dead-end run that starts at lot `e` (road count <= 1): {"lots": the run's local street lots from the end inward, "joined": true
## when it ends at a junction (a lot with three or more street neighbours, an A2 road, a plaza or a flagged lot)}.
static func _run_from(R: Rect2i, kind: PackedByteArray, rank: PackedByteArray, ign: PackedByteArray, flagged: Dictionary, e: Vector2i) -> Dictionary:
	var lots: Array[Vector2i] = [e]
	var prev := Vector2i(1 << 30, 1 << 30)
	var cur := e
	var joined := false
	for _step in 64:
		var next := Vector2i(1 << 30, 1 << 30)
		var outside := false
		for d in CityA2Builder.DIRS:
			var q := cur + d
			if not R.has_point(q):
				outside = true
				continue
			var kq := _idx(R, q)
			if q != prev and ((kind[kq] == CityA2Builder.K_STREET and ign[kq] == 0) or kind[kq] == CityA2Builder.K_PLAZA):
				next = q
				break
		if next.x == 1 << 30:
			joined = outside and cur != e  # a run that leaves the grid joins what lies beyond
			break
		var kn := _idx(R, next)
		if kind[kn] == CityA2Builder.K_PLAZA or rank[kn] != 0 or flagged.has(next) or _road_count(R, kind, ign, next) >= 3:
			joined = true
			break
		lots.append(next)
		prev = cur
		cur = next
	return {"lots": lots, "joined": joined}


## Joins street islands to the main network, or drops them.
static func _join(plan: CityPlan, cfg: CampaignConfigData, kind: PackedByteArray, rank: PackedByteArray, base: PackedByteArray,
		ign: PackedByteArray, flagged: Dictionary, corr: Dictionary, zone: Dictionary, info: Dictionary) -> void:
	var R := plan.rect
	var ras: CityA2Raster = plan.a2
	var w := R.size.x
	var hgt := R.size.y
	var n := w * hgt
	var label := PackedInt32Array()
	label.resize(n)
	label.fill(-1)
	var comps: Array = []  # PackedInt32Array of lot indices
	for s in n:
		if label[s] >= 0 or not _is_road(kind, ign, s):
			continue
		var id := comps.size()
		var members := PackedInt32Array()
		var stack := PackedInt32Array([s])
		label[s] = id
		while not stack.is_empty():
			var k := stack[stack.size() - 1]
			stack.remove_at(stack.size() - 1)
			members.append(k)
			var x := k % w
			var y := k / w
			for d in CityA2Builder.DIRS:
				var nx := x + d.x
				var ny := y + d.y
				if nx < 0 or ny < 0 or nx >= w or ny >= hgt:
					continue
				var q := ny * w + nx
				if label[q] < 0 and _is_road(kind, ign, q):
					label[q] = id
					stack.append(q)
		comps.append(members)
	if comps.size() <= 1:
		return
	var main := 0
	for ci in comps.size():
		if (comps[ci] as PackedInt32Array).size() > (comps[main] as PackedInt32Array).size():
			main = ci
	var is_main := PackedByteArray()
	is_main.resize(comps.size())
	is_main[main] = 1
	# Smallest islands first (ties by first lot): a small one may be joined through a bigger one's neighbour later.
	var order: Array = []
	for ci in comps.size():
		if ci != main:
			order.append(ci)
	order.sort_custom(func(a: int, b: int) -> bool:
		var sa := (comps[a] as PackedInt32Array).size()
		var sb := (comps[b] as PackedInt32Array).size()
		return (comps[a] as PackedInt32Array)[0] < (comps[b] as PackedInt32Array)[0] if sa == sb else sa > sb)
	var reach := cfg.city_a2_connect_reach
	for ci: int in order:
		if is_main[ci] != 0:
			continue
		var members: PackedInt32Array = comps[ci]
		if _exempt_island(plan, R, members, ras):
			continue
		# An island holding a flagged lot (a station plaza, a Site street) may cross park lots; its connector is flagged too.
		var has_flag := false
		for k in members:
			if flagged.has(_lot(R, k)):
				has_flag = true
				break
		var path := _bfs(plan, kind, ign, label, is_main, members, reach, has_flag, {}, ci)
		if path.is_empty():
			var droppable := true
			for k in members:
				if rank[k] != 0 or flagged.has(_lot(R, k)):
					droppable = false
					break
			if droppable:
				for k in members:
					_revert(plan, cfg, kind, rank, base, corr, zone, k)
				info["dropped"] += 1
			continue
		for k in path:
			kind[k] = CityA2Builder.K_STREET
			rank[k] = 0
			label[k] = main
			if has_flag:
				flagged[_lot(R, k)] = FLAG_SITE
		is_main[ci] = 1
		for k in members:
			label[k] = main
		# A path that runs beside another island makes it part of the network too.
		for k in path:
			var l := _lot(R, k)
			for d in CityA2Builder.DIRS:
				var q := l + d
				if R.has_point(q):
					var lq := label[_idx(R, q)]
					if lq >= 0 and lq != main:
						is_main[lq] = 1
		info["joined"] += 1


static func _is_road(kind: PackedByteArray, ign: PackedByteArray, k: int) -> bool:
	return (kind[k] == CityA2Builder.K_STREET and ign[k] == 0) or kind[k] == CityA2Builder.K_PLAZA


## An island that reaches the rect's edge continues beyond it, one with a lot over water is a bridge: both are left alone.
static func _exempt_island(plan: CityPlan, R: Rect2i, members: PackedInt32Array, ras: CityA2Raster) -> bool:
	for k in members:
		var l := _lot(R, k)
		if l.x == R.position.x or l.y == R.position.y or l.x == R.end.x - 1 or l.y == R.end.y - 1:
			return true
		if ras.is_water(l.x, l.y):
			return true
	return false


## Shortest carve (lot indices, from the lot beside `from` to the lot beside the network) from the sources `from` through
## passable lots to a lot with a 4-neighbour in the main network (`is_main` labels); [] when none within `reach` lots.
## `for_site`: allow park lots (a Site's own street) and stop at the first lot beside any street.
static func _bfs(plan: CityPlan, kind: PackedByteArray, ign: PackedByteArray, label: PackedInt32Array, is_main: PackedByteArray,
		from: PackedInt32Array, reach: int, allow_park: bool, avoid: Dictionary, own: int) -> PackedInt32Array:
	var R := plan.rect
	var ras: CityA2Raster = plan.a2
	var w := R.size.x
	var parent := {}
	var dist := {}
	var queue: Array[int] = []
	for k in from:
		dist[k] = 0
		parent[k] = -1
		queue.append(k)
	var head := 0
	while head < queue.size():
		var k := queue[head]
		head += 1
		var dk: int = dist[k]
		var l := _lot(R, k)
		if dk > 0:
			# A passable lot: done when it lies beside the network.
			for d in CityA2Builder.DIRS:
				var q := l + d
				if R.has_point(q):
					var kq := _idx(R, q)
					if _is_road(kind, ign, kq) and label[kq] >= 0 and is_main[label[kq]] != 0 and label[kq] != own:
						var path := PackedInt32Array()
						var c := k
						while c >= 0 and not (dist[c] == 0):
							path.append(c)
							c = parent[c]
						return path
		if dk >= reach:
			continue
		for d in CityA2Builder.DIRS:
			var q := l + d
			if not R.has_point(q):
				continue
			var kq := _idx(R, q)
			if dist.has(kq):
				continue
			var kk := kind[kq]
			if not (kk == CityA2Builder.K_GROUND or kk == CityA2Builder.K_BARE or (allow_park and kk == CityA2Builder.K_PARK)):
				continue
			if plan.a2_sites.has(q) or avoid.has(q) or _touches_sea(ras, q) or (not allow_park and ras.is_park(q.x, q.y)):
				continue
			dist[kq] = dk + 1
			parent[kq] = k
			queue.append(kq)
	return PackedInt32Array()


## Rule 17: every Site (outside the Solace lawn) has a street beside its lot.
static func _site_streets(plan: CityPlan, cfg: CampaignConfigData, kind: PackedByteArray, rank: PackedByteArray, ign: PackedByteArray,
		flagged: Dictionary, info: Dictionary) -> void:
	var R := plan.rect
	var sites: Array = plan.a2_sites.keys()
	sites.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y if a.y != b.y else a.x < b.x)
	var main := _main_mask(R, kind, ign)
	var sol := plan.has_territory(CitySolaceDistrict.TERR)
	var ras: CityA2Raster = plan.a2
	for s: Vector2i in sites:
		if not R.has_point(s) or (sol and ras.territory(s.x, s.y) == CitySolaceDistrict.TERR):
			continue
		var ks := _idx(R, s)
		if kind[ks] == CityA2Builder.K_STREET or kind[ks] == CityA2Builder.K_PLAZA or kind[ks] == CityA2Builder.K_WATER:
			continue
		var fronted := false
		var srcs := PackedInt32Array()
		for d in CityA2Builder.DIRS:
			var q := s + d
			if not R.has_point(q):
				continue
			var kq := _idx(R, q)
			if _is_road(kind, ign, kq):
				fronted = true
				break
			var kk := kind[kq]
			if (kk == CityA2Builder.K_GROUND or kk == CityA2Builder.K_BARE or kk == CityA2Builder.K_PARK) and not plan.a2_sites.has(q) and not _touches_sea(ras, q):
				srcs.append(kq)
		if fronted:
			continue
		# BFS from the lots beside the Site: their own distance is 0, so a path starts one lot out; give the sources distance 1 by
		# treating them as the first carve lots.
		var path := _bfs_site(plan, kind, ign, main, srcs, cfg.city_a2_site_street_reach)
		if path.is_empty():
			info["site_unresolved"] += 1
			continue
		for k in path:
			kind[k] = CityA2Builder.K_STREET
			rank[k] = 0
			main[k] = 1
			flagged[_lot(R, k)] = FLAG_SITE
		flagged[_lot(R, path[path.size() - 1])] = FLAG_CUL
		info["site_streets"] += 1


## 1 for every lot of the largest street component (4-connected street and plaza lots).
static func _main_mask(R: Rect2i, kind: PackedByteArray, ign: PackedByteArray) -> PackedByteArray:
	var w := R.size.x
	var hgt := R.size.y
	var n := w * hgt
	var seen := PackedByteArray()
	seen.resize(n)
	var best := PackedInt32Array()
	for s in n:
		if seen[s] != 0 or not _is_road(kind, ign, s):
			continue
		var members := PackedInt32Array()
		var stack := PackedInt32Array([s])
		seen[s] = 1
		while not stack.is_empty():
			var k := stack[stack.size() - 1]
			stack.remove_at(stack.size() - 1)
			members.append(k)
			var x := k % w
			var y := k / w
			for d in CityA2Builder.DIRS:
				var nx := x + d.x
				var ny := y + d.y
				if nx < 0 or ny < 0 or nx >= w or ny >= hgt:
					continue
				var q := ny * w + nx
				if seen[q] == 0 and _is_road(kind, ign, q):
					seen[q] = 1
					stack.append(q)
		if members.size() > best.size():
			best = members
	var out := PackedByteArray()
	out.resize(n)
	for k in best:
		out[k] = 1
	return out


## Site variant of `_bfs`: the sources are themselves carve candidates (the lots beside the Site); the first reached lot beside
## any street ends the path. The path runs from that lot back to the source, so its LAST element is the lot beside the Site.
static func _bfs_site(plan: CityPlan, kind: PackedByteArray, ign: PackedByteArray, main: PackedByteArray, srcs: PackedInt32Array,
		reach: int) -> PackedInt32Array:
	var R := plan.rect
	var ras: CityA2Raster = plan.a2
	var parent := {}
	var dist := {}
	var queue: Array[int] = []
	for k in srcs:
		dist[k] = 1
		parent[k] = -1
		queue.append(k)
	var head := 0
	while head < queue.size():
		var k := queue[head]
		head += 1
		var l := _lot(R, k)
		for d in CityA2Builder.DIRS:
			var q := l + d
			if R.has_point(q) and main[_idx(R, q)] != 0:
				var path := PackedInt32Array()
				var c := k
				while c >= 0:
					path.append(c)
					c = parent[c]
				return path
		if int(dist[k]) >= reach:
			continue
		for d in CityA2Builder.DIRS:
			var q := l + d
			if not R.has_point(q):
				continue
			var kq := _idx(R, q)
			if dist.has(kq):
				continue
			var kk := kind[kq]
			if not (kk == CityA2Builder.K_GROUND or kk == CityA2Builder.K_BARE or kk == CityA2Builder.K_PARK):
				continue
			if plan.a2_sites.has(q) or _touches_sea(ras, q):
				continue
			dist[kq] = int(dist[k]) + 1
			parent[kq] = k
			queue.append(kq)
	return PackedInt32Array()
