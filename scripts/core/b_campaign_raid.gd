class_name BCampaignRaid
extends RefCounted
## The raid side of the Campaign B campaign (ENGINE_ORDER C, G; slice S7 part 2; raids PROVISIONAL): a fired Heat mark
## opens the briefing (page beginRaid: the road or the site raid's route, the defense slots, the raid context), the
## briefing moves (slot kinds, evacuation, deploy), the raid hand-over (page raidCfg / makeRaid / deploy: tier,
## doctrine, assets, kit, levers, roster, slots, layout spec, then RaidSetup / RaidSiteBuilder), the raid rounds, the
## aftermath (grade, Heat, HQ damage, credits, the crew's carry-over incl. PACK RAT, retakes, relics, stations) and
## its moves. The raid context is a Dictionary with the page's own keys so it compares and saves one to one; no
## content id in code: kinds, relics, tiers, doctrines, builds and device stars come from BCampaignRulesData.

## Page fixed engine numbers (not levers): the ground nodes of a road (page AM.L: 0 = corp entry .. L = the core),
## the raid number at which the PURGE fires (page beginRaid: idx 3), the stations of the city grid (columns 0..TIERS).
const NODES_L: int = 24
const PURGE_IDX: int = 3
## Page road names (the raid's lane names and the route's node names; the raid state keeps them as the page writes).
const BORDER_RD := "Border Rd (ours)"
const OUR_HQ := "OUR HQ"
const JUNCTION := "junction"
const KIND_HQ := "hq"
const KIND_SITE := "site"
const KIND_SUPPORT := "support"
const KIND_AWAY := "away"
const KIND_OUT := "out"
const KIND_RECALL := "recall"
const GRADE_OVERRUN := "overrun"
const GRADE_HELD := "held"
const GRADE_REACHED := "reached"
const OUTCOME_LOST := "lost"
const RULE_KEEP_EXTRA := "r_keep_extra"
## v43 page field names: a weapon's locker owner (`w.lk`; a keep entry's locker flag) and a weapon that came from
## the shared inventory (`w.cy`). Field names, not content ids (one of them reads like a plan step id).
const F_LK := "lk"
const F_CY := "cy"
const SKIP := "skip"
const WHY_NO_RAID := "no_raid"
const WHY_SLOT := "slot_refused"
const WHY_EVAC := "evac_refused"
const WHY_DEPLOY := "deploy_refused"
const WHY_ROUND := "round_refused"
const WHY_RELIC := "relic_refused"
const WHY_TALENT := "talent_refused"
const WHY_NOT_OVER := "raid_not_over"
const WHY_UNDO := "nothing_to_undo"
## Page dockLv: the campaign dock levers a docking raid copies onto its own levers (lever ids, not numbers).
const DOCK_LEVERS: Array[String] = ["dockRadius", "dockRadiusHq", "dockPerSocket", "dockMin", "dockMax", "dockMaxHq", "dockGap", "dockOverrun", "dockHit", "dockSupSide", "dockSupReach", "dockSupMax", "dockSupPct", "dockSupKeep", "supOverride", "slotRule", "slotShare"]
## Page rAct: the raid's undo stack keeps this many planning moves.
const UNDO_MAX: int = 300

## The session this raid side belongs to, held weakly (the session holds this object: no reference cycle).
var _w: WeakRef = null
## RR1: every stop's layout spec of the running raid by stop id, fixed at raid start (kept here, not in `rctx`, which
## stays the page's own keys); empty outside a routed raid.
var _stop_gspecs: Dictionary = {}
## RB1: the home credits when the raid's first stop deployed (-1 = not deployed yet); see aftermath's `credKeptRaid`.
var _home0: int = -1
## RB1: each fallen stop's core pool when it fell, {stop id: [core, coreMax]} (a member for the same reason as `_home0`).
var _core_log: Dictionary = {}
var g: BCampaignSession:
	get:
		return _w.get_ref() as BCampaignSession


static func make(p_g: BCampaignSession) -> BCampaignRaid:
	var r := BCampaignRaid.new()
	r._w = weakref(p_g)
	return r


func _c() -> BCampaignState:
	return g.c


## A raid lever (page AM.LVDEF) by its page id.
func rl(id: String) -> int:
	return g.RK.lever(g.RK.cfg, id)


func lv(id: String) -> int:
	return g.K.lv(id)


func site_raid_on() -> bool:
	return g.stationing() and lv("siteRaid") != 0


func is_purge_thr(thr: int) -> bool:
	return thr == lv("heatPurge")


## Page `routeOn(C)` (v47): raids route through the claimed sites to our HQ (lever routeRule; 0 = v46 exactly).
func route_on() -> bool:
	return lv("routeRule") != 0 and site_raid_on()


## The route's stops for target `tid` (page routeStops): golden mode walks the page's street grid, city mode (RC1) the
## real street walk to our HQ (RaidRoute.city_path, BCityConfigData.route_pass_lots).
func route_stops(tid: String) -> Array:
	var snap: Dictionary = snapshot()
	var via: Array = RaidRoute.city_path(g.city, snap, tid, g.city.cfg.route_pass_lots) if g.city != null else RaidRoute.grid_path(snap, tid)
	return RaidRoute.stops_of(tid, via, lv("routeMaxStops"))


## Page `stnActive(C)`: the stationed roster rules apply (a campaign raid with a route).
func stn_active() -> bool:
	return g.stationing() and not _c().rctx.is_empty() and _c().rctx.get("route") != null


## The Heat marks in order (page thrList).
func thr_list() -> Array:
	var out: Array = []
	for l in g.cr.heat_mark_levers:
		out.append(lv(l))
	return out


## SY29 (page `nextThr(C)`): the first Heat mark not fired yet, {mark, idx}; {} = none.
func next_thr() -> Dictionary:
	var t: Array = thr_list()
	for i in t.size():
		if not _c().fired.has(int(t[i])):
			return {"mark": int(t[i]), "idx": i}
	return {}


## Page `raidSeed(C)`.
func raid_seed() -> int:
	return ProtoRng.raid_seed_of(_c().seed, int(_c().rctx["seed"]), int(_c().rctx["st"]))


# ---------------------------------------------------------------- the briefing (page beginRaid)

## Page `beginRaid(C, thr)`: the raid context, the route, the layout spec, the slots, the turret sites; screen brief.
func begin_raid(thr: int) -> void:
	_home0 = -1
	_core_log = {}
	var C := _c()
	_stop_gspecs = {}
	var idx: int = thr_list().find(thr)
	# v47 (routeRule 1): Heat 100 is a routed raid like 25 / 50 / 75, no PURGE and no recall
	var purge: bool = idx == PURGE_IDX and not (lv("routeRule") != 0 and site_raid_on())
	var away: BOperativeState = C.op(C.street.op) if C.street != null else null
	var st: int = mini(3, idx + 1)
	C.rctx = {"thr": thr, "idx": idx + 1, "purge": purge, "st": st, "interlude": C.street != null,
		"awayCs": away.cs if away != null and C.crew.size() > 1 else null, "seed": thr * 131 + C.raids.size(),
		"name": "The PURGE (Heat %d)" % thr if purge else "Raid %d (Heat %d)" % [idx + 1, thr], "lanes": 1, "route": null}
	if bool(C.boss_retry.get("go", false)):
		C.rctx["retry"] = int(C.boss_retry["n"])  # SY34 (page rctx.retry): the retry raid after a lost boss fight
	var rt: Dictionary = route_for(thr)
	_set_route(rt)
	if route_on() and bool(rt.get("small", false)):
		C.rctx["stops"] = (rt["stops"] as Array).duplicate()
		C.rctx["stopIdx"] = 0
		C.rctx["fell"] = []
		C.rctx["supUsed"] = []
		C.rctx["carry"] = null
		C.rctx["slog"] = []
		_fix_stop_gspecs(thr)
	C.offer = null
	C.screen = BCampaignState.SCREEN_BRIEF


## Page beginRaid's second half / `setupStop(C, rt)`: the route, its layout spec (the city cut in city mode), the
## slots and the turret sites.
func _set_route(rt: Dictionary) -> void:
	var C := _c()
	C.rctx["route"] = rt
	C.rctx["lanes"] = rt["lanes"]
	C.rctx["sr"] = rt.get("sr")
	var fixed: Variant = _fixed_gspec(rt)
	var gs: Dictionary = (fixed as Dictionary).duplicate(true) if fixed is Dictionary else _gspec_of(rt)
	C.rctx["lanes"] = int(gs["np"])
	C.rctx["gspec"] = gs
	init_slots()
	C.rctx.merge(route_track(), true)


## The layout spec of route `rt` (page beginRaid's gs): its lanes, the layout (the city cut in city mode) and the sites.
## Pure: the seed is the raid's own (raid_seed), the layout a hash of that seed and the city; no stream is drawn.
func _gspec_of(rt: Dictionary) -> Dictionary:
	var gs: Dictionary = {"seed": raid_seed(), "np": rt["lanes"], "names": (rt["streets"] as Array).slice(0, int(rt["lanes"]))}
	if bool(rt.get("small", false)):
		gs["layout"] = rt["layout"]
	if g.city != null:
		# RC1 city mode: the layout is cut from the campaign's real city (road and site raids alike); the rules read it
		# like any page-form layout. `city` = where the board lies on the city's lots (the view's).
		var at: Vector2i = BCityMap.NO_LOT
		if bool(rt.get("small", false)) and rt.get("stops") is Array:
			# RS1b: a compact raid cuts each stop's board at its place on the local graph, not at its far-away door
			var cl: Dictionary = g.city.compact_lots(rt["stops"], g.city.our_row)
			if cl.has(String(rt["sourceId"])):
				at = cl[String(rt["sourceId"])]
		var cut: Dictionary = g.city.raid_layout(rt, int(rt["lanes"]), g.RK.cfg.grid_w, g.RK.cfg.grid_h, g.RK.cfg, at)
		gs["layout"] = cut["layout"]
		gs["city"] = cut["city"]
	var gsites: Array = []
	for x in rt["sites"]:
		gsites.append({"id": x["id"], "f": x["f"], "claimed": x["claimed"], "source": x["source"]})
	gs["sites"] = gsites
	return gs


## RR1 (designer 2026-11-17): the layout spec fixed at raid start for route `rt`'s stop, or null (no route, or this
## stop is being built by the raid start itself).
func _fixed_gspec(rt: Dictionary) -> Variant:
	if _stop_gspecs.is_empty() or not rt.get("sr") is Dictionary:
		return null
	return _stop_gspecs.get(String(rt["sr"]["target"]))


## RR1 (designer 2026-11-17, "build right away"): the layout spec of EVERY stop of the route, built once when the raid
## starts, in stop order, each as the stop will find the campaign when the raid reaches it (the stops before it fallen,
## their sites taken). Nothing the player does later (card plays, buys, undo) changes them: `_set_route` reads these.
## The campaign's site states are set for the build and restored; ids are unique, so the map is keyed by stop id.
func _fix_stop_gspecs(thr: int) -> void:
	var C := _c()
	var stops: Array = C.rctx["stops"]
	var fixed: Dictionary = {}
	var first: Dictionary = C.rctx["gspec"]
	var swapped: Array = []
	for i in stops.size():
		var id: String = String(stops[i])
		if i == 0:
			fixed[id] = first.duplicate(true)
		else:
			var prev: Dictionary = C.site(String(stops[i - 1]))
			if not prev.is_empty() and String(prev["state"]) == "claimed":
				swapped.append(prev)
				prev["state"] = "taken"
			fixed[id] = _gspec_of(site_route(thr, {"id": id, "why": "route", "n": 0}))
	for sw in swapped:
		(sw as Dictionary)["state"] = "claimed"
	_stop_gspecs = fixed


## RR1: the raid grid every stop of the raid will play on, read-only (a new grid per call): `stop_i` 0 = the first stop.
## Fixed when the raid starts, so the view / art can show a later stop's exact slots before the raid reaches it. Null
## when the raid has no route or `stop_i` is outside it.
func stop_grid(stop_i: int) -> RaidGrid:
	var R: Dictionary = _c().rctx
	if not R.get("stops") is Array or _stop_gspecs.is_empty() or stop_i < 0 or stop_i >= (R["stops"] as Array).size():
		return null
	var gs: Variant = _stop_gspecs.get(String(R["stops"][stop_i]))
	return grid_of(gs) if gs is Dictionary else null


## RS1b: the route's two off-map ends, read-only, for the view / art: {corp: {lot, dir}, home: {lot, dir}} (the compact
## graph's end lots and the direction each edge path leaves toward the real corporation HQ / our real HQ). {} when the
## raid has no route, golden mode, or compact is off.
func route_ends() -> Dictionary:
	var R: Dictionary = _c().rctx
	if g.city == null or not R.get("stops") is Array:
		return {}
	return g.city.route_ends(R["stops"], g.city.our_row)


## RR2: the dock sockets of route stop `stop_i` (0 = the first stop) as the stop will find them, for the view / art to
## draw a later stop's slots before the raid reaches it: operative id -> its socket cells (Array[int], ascending), the
## operative ids ascending. Pure: a throwaway raid state on the stop's fixed grid (stop_grid) with the operatives
## stationed at that stop's site NOW (HQ for the HQ stop; the crew member away excluded), beacons placed and sockets
## read by RaidDock, the same rules the raid uses. Nothing is mutated and no stream is drawn. Empty when the dock is
## off, nobody is stationed there, or `stop_i` is outside the route. Supporters (stationed beside the stop) are not
## counted: they depend on the stops that fall before this one.
func stop_sockets(stop_i: int) -> Dictionary:
	var C := _c()
	var out: Dictionary = {}
	var grid: RaidGrid = stop_grid(stop_i)
	if grid == null or not g.stationing() or lv("dockRule") == 0:
		return out
	var id: String = String((C.rctx["stops"] as Array)[stop_i])
	var away: Variant = C.rctx.get("awayCs")
	var crew: Array = g.active_crew()
	crew.sort_custom(func(a: BOperativeState, b: BOperativeState) -> bool: return a.id < b.id)
	var ops: Array = []
	for o in crew:
		if away != null and o.cs == String(away):
			continue
		if C.station_of(o.id) != id:
			continue
		var r: Dictionary = op_record(o)
		r["spot"] = null
		r["stn"] = {"kind": "hq"} if id == BCampaignState.HQ else {"kind": KIND_SITE, "site": id}
		ops.append(r)
	if ops.is_empty():
		return out
	var s := BRaidState.new()
	s.lv = g.RK.cfg.duplicate()
	var levers: Dictionary = {"dockRule": 1}
	for l in DOCK_LEVERS:
		levers[l] = lv(l)
	levers["dockHq"] = 1 if id == BCampaignState.HQ else 0
	BRaidState.apply_levers(s.lv, levers)
	s.grid = grid
	var lf: Array = []
	lf.resize(grid.np)
	lf.fill(0)
	s.d = {"ops": ops, "wpns": [], "walls": [], "dev": [], "turrets": [], "corp": [], "slots": [], "round": 1, "front": 0, "lf": lf}
	RaidDock.beacons(s, g.RK)
	for o in ops:
		var cells: Array[int] = []
		for c in RaidDock.sockets_of(s, o):
			cells.append(int(c))
		out[int(o["id"])] = cells
	return out


## The plain campaign snapshot the raid side reads (RaidSiteBuilder; site_raids.json `input`).
func snapshot() -> Dictionary:
	var C := _c()
	g.stn()
	var sites: Array = []
	for s in C.sites:
		sites.append({"id": s["id"], "col": s["col"], "row": s["row"], "state": s["state"], "claimedAt": s.get("claimedAt", 0)})
	var at: Dictionary = {}
	for k in C.stn_at:
		at[str(k)] = C.stn_at[k]
	var crew: Array = []
	for o in g.active_crew():
		crew.append({"id": o.id, "cs": o.cs})
	var rc: Dictionary = C.rctx
	return {"heat": C.heat, "st": rc.get("st", 1), "purge": bool(rc.get("purge", false)), "raidNo": rc.get("raidNo", C.raids.size() + 1),
		"away": rc.get("awayCs"), "city": {"nCh": C.n_ch, "ourRow": C.our_row, "sites": sites}, "launches": C.stn_launches.duplicate(),
		"at": at, "crew": crew, "routeRule": lv("routeRule"), "raidSeed": raid_seed() if rc.has("seed") else 0, "supUsed": (rc.get("supUsed", []) as Array).duplicate() if route_on() and lv("routeSupOnce") != 0 else []}


func _site_at(col: int, row: int) -> Dictionary:
	if col < 1 or col > BCampaignSession.TIERS:
		return {}
	for s in _c().sites:
		if int(s["col"]) == col and int(s["row"]) == row and String(s["id"]) != BCampaignState.HQ:
			return s
	return {}


func _claimed_at(col: int, row: int) -> bool:
	var s: Dictionary = _site_at(col, row)
	return not s.is_empty() and String(s["state"]) == "claimed"


func _nb(col: int, row: int) -> Array:
	var out: Array = []
	for p in [[col - 1, row], [col + 1, row], [col, row - 1], [col, row + 1]]:
		if p[0] >= 0 and p[0] <= BCampaignSession.TIERS and p[1] >= 0 and p[1] < _c().n_ch:
			out.append(p)
	return out


func _cost(col: int, row: int) -> int:
	return lv("routeCostOwn") if col == 0 or _claimed_at(col, row) else lv("routeCostCorp")


## The smallest unsettled key of `dist` (keys walked in numeric order, the first smallest distance wins).
static func _pick(dist: Dictionary, done: Dictionary) -> Variant:
	var ks: Array = dist.keys()
	IdSort.sort_ids(ks)
	var bk: Variant = null
	for k in ks:
		if not done.has(k) and (bk == null or int(dist[k]) < int(dist[bk])):
			bk = k
	return bk


## Page `routeFor(C, thr)`: a site raid's route (RaidSiteBuilder), else the road from the raid source (the trace road
## or one draw of the raid-source stream among the corp cells next to our ground) to our HQ, cheapest first.
func route_for(thr: int) -> Dictionary:
	var C := _c()
	if C.rctx.has("retry") and site_raid_on():  # SY34 (page routeFor): the retry raid hits our HQ
		return site_route(thr, {"id": BCampaignState.HQ, "why": "hq", "n": 0})
	if site_raid_on() and (not is_purge_thr(thr) or lv("routeRule") != 0):
		return site_route(thr)
	var recall: bool = site_raid_on() and lv("purgeRecall") != 0 and is_purge_thr(thr)
	var tr: Variant = trace_road() if g.stationing() and lv("raidToTrace") != 0 and not recall else null
	var R: int = C.n_ch
	var o_r: int = C.our_row
	var any_claimed: bool = false
	for s in C.sites:
		if String(s["state"]) == "claimed":
			any_claimed = true
	var cands: Array = []
	for col in range(1, BCampaignSession.TIERS + 1):
		for row in R:
			if _claimed_at(col, row):
				continue
			for p in _nb(col, row):
				if (_claimed_at(p[0], p[1]) if any_claimed else p[0] == 0):
					cands.append([col, row])
					break
	var rr := ProtoRng.from_state(ProtoRng.raid_source_seed(C.seed, thr, C.raids.size()))
	var src: Array = (tr as Dictionary)["src"] if tr != null else (cands[int(floor(rr.next_float() * cands.size()))] if not cands.is_empty() else [1, o_r])
	var dist: Dictionary = {}
	var prev: Dictionary = {}
	var done: Dictionary = {}
	var sk: int = int(src[0]) * 100 + int(src[1])
	dist[sk] = 0
	var hq: int = o_r
	while true:
		var bk: Variant = _pick(dist, done)
		if bk == null or int(bk) == hq:
			break
		done[bk] = true
		for p in _nb(int(bk) / 100, int(bk) % 100):
			var k: int = int(p[0]) * 100 + int(p[1])
			var d: int = int(dist[bk]) + _cost(p[0], p[1])
			if not dist.has(k) or d < int(dist[k]):
				dist[k] = d
				prev[k] = bk
	var path: Array = []
	if tr != null:
		for p in (tr as Dictionary)["path"]:
			path.append([int(p[0]), int(p[1])])
	else:
		var k: Variant = hq
		while k != null:
			path.push_front([int(k) / 100, int(k) % 100])
			if int(k) == sk:
				break
			k = prev.get(k)
	var streets: Array = []
	for i in range(1, path.size()):
		var a: Array = path[i - 1]
		var b: Array = path[i]
		var nm: String = C.ave[int(a[1])] if int(a[1]) == int(b[1]) else (BORDER_RD if int(a[0]) == 0 else C.xs[int(a[0]) - 1])
		if not streets.has(nm):
			streets.append(nm)
	var n: int = maxi(1, path.size() - 1)
	var sites: Array = []
	var used: Dictionary = {}
	for i in path.size():
		var s: Dictionary = _site_at(int(path[i][0]), int(path[i][1]))
		if s.is_empty():
			continue
		var node: int = clampi(ProtoNum.js_round(1.0 + float(i) / n * (NODES_L - 3)), 1, NODES_L - 2)
		while used.has(node) and node < NODES_L - 2:
			node += 1
		used[node] = true
		sites.append({"id": s["id"], "idx": i, "node": node, "f": float(i) / n, "claimed": String(s["state"]) == "claimed", "source": i == 0})
	var names: Array = []
	for p in path:
		var s: Dictionary = _site_at(int(p[0]), int(p[1]))
		names.append(String(s["id"]) if not s.is_empty() else (OUR_HQ if int(p[0]) == 0 and int(p[1]) == o_r else JUNCTION))
	var src_site: Dictionary = _site_at(int(src[0]), int(src[1]))
	var out: Dictionary = {"thr": thr, "source": src, "sourceId": String(src_site["id"]) if not src_site.is_empty() else "?", "path": path,
		"streets": streets, "sites": sites, "names": names, "lanes": clampi(streets.size(), 1, 3)}
	if recall:
		out["recall"] = true
	return out


## A site raid's route (page siteRaidRoute = RaidSiteBuilder.route) with the page's road facts (source, path).
func site_route(thr: int, tov: Dictionary = {}) -> Dictionary:
	var C := _c()
	var rt: Dictionary = RaidSiteBuilder.route(snapshot(), g.cc, tov)
	var t: Dictionary = C.site(String(rt["sr"]["target"]))
	var hq: bool = String(rt["sr"]["target"]) == BCampaignState.HQ
	var src: Array = [0 if hq else int(t["col"]), C.our_row if hq else int(t["row"])]
	rt["thr"] = thr
	rt["small"] = true
	rt["source"] = src
	rt["sourceId"] = rt["sr"]["target"]
	rt["path"] = [src.duplicate()]
	if route_on():
		rt["stops"] = (C.rctx["stops"] as Array).duplicate() if C.rctx.get("stops") is Array else route_stops(String(rt["sr"]["target"]))
	return rt


## Page `traceSite` + `traceRoad(C)`: the cheapest road home that passes the claimed site with the most launches since
## the last raid (layered Dijkstra: the second layer once the road has passed it); null = no such road.
func trace_road() -> Variant:
	var C := _c()
	var ids: Array = C.stn_launches.keys()
	IdSort.sort_ids(ids)
	var tb: Variant = null
	for id in ids:
		var s: Dictionary = C.site(String(id))
		if s.is_empty() or String(s["state"]) != "claimed":
			continue
		if tb == null or int(C.stn_launches[id]) > int(tb["n"]):
			tb = {"id": String(id), "n": int(C.stn_launches[id])}
	if tb == null:
		return null
	var T: Dictionary = C.site(String(tb["id"]))
	var tk: int = int(T["col"]) * 100 + int(T["row"])
	var cands: Array = []
	for col in range(1, BCampaignSession.TIERS + 1):
		for row in C.n_ch:
			if _claimed_at(col, row):
				continue
			for p in _nb(col, row):
				if _claimed_at(p[0], p[1]):
					cands.append([col, row])
					break
	if cands.is_empty():
		return null
	var dist: Dictionary = {}
	var prev: Dictionary = {}
	var done: Dictionary = {}
	for p in cands:
		dist[(int(p[0]) * 100 + int(p[1])) * 2] = 0
	var hq: int = C.our_row
	var goal: Variant = null
	while true:
		var bk: Variant = _pick(dist, done)
		if bk == null:
			break
		if int(bk) / 2 == hq and int(bk) % 2 == 1:
			goal = bk
			break
		done[bk] = true
		var cell: int = int(bk) / 2
		var f: int = int(bk) % 2
		if cell == hq:
			continue
		for p in _nb(cell / 100, cell % 100):
			var key: int = int(p[0]) * 100 + int(p[1])
			var nk: int = key * 2 + (1 if f == 1 or key == tk else 0)
			var d: int = int(dist[bk]) + _cost(p[0], p[1])
			if not dist.has(nk) or d < int(dist[nk]):
				dist[nk] = d
				prev[nk] = bk
	if goal == null:
		return null
	var path: Array = []
	var k: Variant = goal
	var seen: Dictionary = {}
	while k != null:
		var cell: int = int(k) / 2
		path.push_front([cell / 100, cell % 100])
		seen[cell] = true
		k = prev.get(k)
	if seen.size() != path.size():
		return null
	return {"src": path[0], "path": path}


# ---------------------------------------------------------------- defense slots and the road's emplacements

## Page `initSlots(C)`: one slot per claimed site on the route (not the source): its own kind (the site's asset kind,
## else the default kind), level by the site tier; the supply bonus.
func init_slots() -> void:
	var C := _c()
	var slots: Array = []
	C.rctx["slots"] = slots
	if rl("siteSlots") == 0:
		return
	for x in C.rctx["route"]["sites"]:
		if not bool(x["claimed"]) or bool(x["source"]):
			continue
		var st: Dictionary = C.site(String(x["id"]))
		var own: String = String(st["kind"]) if not st.is_empty() and st["kind"] != null and K_assets().has(String(st["kind"])) else g.cr.slot_default
		var tier: int = int(st["tier"]) if not st.is_empty() else 1
		var lvl: int = rl("slotLv%d" % mini(3, tier))
		slots.append({"id": x["id"], "kind": own, "own": own, "lv": maxi(1, lvl if lvl != 0 else 1), "tier": tier})
	C.rctx["supply"] = supply_of() if not slots.is_empty() else 0


func K_assets() -> PackedStringArray:
	return g.K.street_rules.asset_keys


## Page `offRouteClaimed` / `supplyOf(C)`: one supply unit per supplyEvery claimed sites off the route, capped.
func supply_of() -> int:
	var e: int = rl("supplyEvery")
	if e <= 0:
		return 0
	var on: Dictionary = {}
	for x in _c().rctx["route"]["sites"]:
		on[x["id"]] = true
	var n: int = 0
	for s in _c().sites:
		if String(s["state"]) == "claimed" and String(s["id"]) != BCampaignState.HQ and not on.has(s["id"]):
			n += 1
	return mini(rl("supplyCap"), n / e)


## Page `slotN(sl)`: the slot's level plus the matching-kind bonus.
func slot_n(sl: Dictionary) -> int:
	return maxi(1, int(sl.get("lv", 1))) + (rl("slotMatch") if String(sl["kind"]) == String(sl["own"]) else 0)


## Page `slotCostTotal(C)`: every slot off its own kind costs slotCost after the first slotFree.
func slot_cost_total() -> int:
	var slots: Variant = _c().rctx.get("slots")
	if not slots is Array:
		return 0
	var free: int = rl("slotFree")
	var tot: int = 0
	for sl in slots:
		if String(sl["kind"]) == String(sl["own"]):
			continue
		if free > 0:
			free -= 1
		else:
			tot += rl("slotCost")
	return tot


## The raid grid of the context's layout spec (page AM.buildGrid).
func grid_of(gs: Dictionary) -> RaidGrid:
	var s := BRaidState.new()
	s.lv = g.RK.cfg
	s.d = {"gspec": BRaidState.normalize(gs.duplicate(true))}
	s.build_grid(g.RK)
	return s.grid


## Page `slotUnitsOf(C, id)`: null = no slots (the site's assets count), else {kind: units} ({} = not a slot).
func slot_units_of(id: String) -> Variant:
	var slots: Variant = _c().rctx.get("slots")
	if rl("siteSlots") == 0 or not slots is Array:
		return null
	for sl in slots:
		if String(sl["id"]) == id:
			return {String(sl["kind"]): slot_n(sl)}
	return {}


## Page `routeTrack(C, rt, gs)`: turret cells beside every claimed route site with turret units (most paths first),
## and one barricade node per firewall unit.
func route_track() -> Dictionary:
	var C := _c()
	var grid: RaidGrid = grid_of(C.rctx["gspec"])
	var ta: String = RaidSetup._asset_of(g.RK, RaidSetup.R_TURRET)
	var fa: String = RaidSetup._asset_of(g.RK, RaidSetup.R_BARRICADE)
	var ts: Array = []
	var fw: Array = []
	for x in C.rctx["route"]["sites"]:
		if not bool(x["claimed"]):
			continue
		var sc: Dictionary = {}
		for q in grid.sites:
			if String(q["id"]) == String(x["id"]):
				sc = q
				break
		if sc.is_empty():
			continue
		var a: Variant = slot_units_of(String(x["id"]))
		if a == null:
			var st: Dictionary = C.site(String(x["id"]))
			a = st["assets"] if st["assets"] is Dictionary else {}
		var cand: Array = []
		for cl in grid.cells:
			if not cl.road and grid.cheb(cl.id, int(sc["cell"])) <= 1 and grid.spot_cells.has(cl.id):
				cand.append(cl)
		cand.sort_custom(func(p: RaidGrid.Cell, q: RaidGrid.Cell) -> bool: return p.paths.size() > q.paths.size() or (p.paths.size() == q.paths.size() and p.id < q.id))
		for u in int((a as Dictionary).get(ta, 0)):
			var cl: RaidGrid.Cell = cand[u % maxi(1, cand.size())] if not cand.is_empty() else null
			if cl != null and not ts.has(cl.id):
				ts.append(cl.id)
		for u in int((a as Dictionary).get(fa, 0)):
			fw.append(int(sc["cell"]))
	return {"turretSites": ts, "fwNodes": fw}


## Page `refreshSlots(C)`.
func refresh_slots() -> void:
	_c().rctx.merge(route_track(), true)


## Page `slotCfg(C)`: the slots the raid builds (cell, kind, matching, units).
func slot_cfg() -> Array:
	var slots: Variant = _c().rctx.get("slots")
	if rl("siteSlots") == 0 or not slots is Array:
		return []
	var grid: RaidGrid = grid_of(_c().rctx["gspec"])
	var out: Array = []
	for sl in slots:
		for q in grid.sites:
			if String(q["id"]) == String(sl["id"]):
				out.append({"id": sl["id"], "cell": q["cell"], "kind": sl["kind"], "match": String(sl["kind"]) == String(sl["own"]), "units": slot_n(sl)})
				break
	return out


## Page `raidAssets(C)`: the slots' units plus supply (capped per kind), else the claimed route sites' assets.
func raid_assets() -> Dictionary:
	var C := _c()
	var t: Dictionary = {}
	if rl("siteSlots") != 0 and C.rctx.get("slots") is Array:
		for sl in C.rctx["slots"]:
			t[sl["kind"]] = int(t.get(sl["kind"], 0)) + slot_n(sl)
		var sp: int = int(C.rctx.get("supply", 0))
		if sp > 0 and not (C.rctx["slots"] as Array).is_empty():
			for k in K_assets():
				t[k] = int(t.get(k, 0)) + sp
		var fa: String = RaidSetup._asset_of(g.RK, RaidSetup.R_BARRICADE)
		for k in t.keys():
			t[k] = mini(int(t[k]), rl("slotFwMax") if k == fa else rl("slotKindMax"))
		return t
	for x in C.rctx["route"]["sites"]:
		if not bool(x["claimed"]):
			continue
		var s: Dictionary = C.site(String(x["id"]))
		if s["assets"] is Dictionary:
			for k in s["assets"]:
				t[k] = mini(g.K.street_rules.asset_cap, int(t.get(k, 0)) + int(s["assets"][k]))
	return t


# ---------------------------------------------------------------- the hand-over (page raidCfg / makeRaid)

## Page `tierFor(st, heat)`: the base tier of the raid's street tier, one step down at low Heat or up at high Heat.
func tier_for(st: int, heat: int) -> Dictionary:
	var tiers: PackedStringArray = g.cr.raid_tiers
	var bk: String = String(g.K.lever("tierHQ")) if st >= 4 else String(g.K.lever("tierD%d" % st))
	var b: int = tiers.find(bk)
	if b < 0:
		b = 1
	var raw: int = -1 if heat <= lv("heatDown") else (1 if heat >= lv("heatUp") else 0)
	var i: int = clampi(b + raw, 0, tiers.size() - 1)
	var hp: int = RaidSiteBuilder.heat_pct(heat, g.cc)
	var nm := func(t: String) -> String: return (g.RK.levels[t] as BRaidLevelData).display_name
	var why: String = "%s base %s" % ["Corp HQ" if st >= 4 else "Raid %d" % st, nm.call(tiers[b])]
	if raw != 0:
		why += "; Heat %d %s → %s" % [heat, "is low: one step down" if raw < 0 else "is high: one step up", nm.call(tiers[i])]
	else:
		why += "; Heat %d scales every unit hp %s%d%%" % [heat, "+" if hp >= 0 else "", hp]
	return {"tier": tiers[i], "base": tiers[b], "raw": raw, "why": why, "hp": hp}


## Page `AM.buildOf(ops)`: the raid build the roster most resembles (class 1, weapons / traits / talents 2 each).
func build_of(ops: Array) -> BRBuildData:
	var best: BRBuildData = null
	var bv: int = 0
	for id in g.cr.rbuild_order:
		var b: BRBuildData = load("res://content/b/rbuild/b_rbuild_%s.tres" % String(id).to_lower())
		var v: int = 0
		for o in ops:
			if String(o["cls"]) == b.class_id:
				v += 1
			# a copy: Array(an Array) is the same array, and appending the kept weapons to it grew the record's starters
			# once per build row (SY5c: seed 2 raid 3 scored TALL over BRAWLER)
			var ws: Array = Array(o.get("starters", [])).duplicate()
			for e in o.get("keep", []):
				ws.append(e["k"])
			for k in ws:
				if b.weapons.has(String(k)):
					v += 2
			for t in o.get("traits", []):
				if b.traits.has(String(t)):
					v += 2
			for t in o.get("tal", []):
				if b.talents.has(String(t)):
					v += 2
		if v > bv:
			bv = v
			best = b
	return best


## Page `doctrineOf(C, tier)`: STANDARD below doctrineFrom; else one draw for the counter roll and one for the pool
## (the counter doctrines join from raidCounterFrom); the counter of the crew's build with raidCounterPct.
func doctrine_of(tier: String) -> String:
	var C := _c()
	if g.cc.mix_rule != 0 and C.rctx.get("sr") != null:  # SY15 (v58-3): a site raid plays its unit mix; no doctrine, no stream draw
		return RaidSetup.DEFAULT_DOCTRINE
	var tiers: PackedStringArray = g.cr.raid_tiers
	if tiers.find(tier) < tiers.find(String(g.K.lever("doctrineFrom"))):
		return RaidSetup.DEFAULT_DOCTRINE
	var r := ProtoRng.from_state(ProtoRng.raid_doctrine_pick_seed(raid_seed()))
	var n: int = int(C.rctx.get("raidNo", C.raids.size() + 1))
	var pool: Array = Array(g.cr.doctrine_shape)
	if n >= lv("raidCounterFrom"):
		pool.append_array(Array(g.cr.doctrine_counter))
	var u: float = r.next_float()
	var pk: String = String(pool[int(floor(r.next_float() * pool.size()))])
	if n >= lv("raidCounterFrom") and u * 100.0 < lv("raidCounterPct"):
		var b: BRBuildData = build_of(raid_crew())
		if b != null and pool.has(b.counter):
			return b.counter
	return pk


## SY29 (G2, page `wsLv`: `o.wavePre`): the rounds EARLY WARNING lets the wave preview show further ahead (0 = none). Read only by the
## preview (RaidSetup.peek_last_round), never by the raid engine.
func wave_pre() -> int:
	return g.cc.early_warn_rounds if _c().doc_on(BCellDoctrine.PID_EARLY_WARNING) else 0


## Page `wsLv(C)`: the workshop's raid levers (inventory, depot, Vault, device stars).
func ws_lv() -> Dictionary:
	var up: Dictionary = _c().up
	var o: Dictionary = {"ARMORY": rl("ARMORY") + int(up.get("inv", 0)), "SHOP": rl("SHOP") + int(up.get("depot", 0))}
	if int(up.get("vault", 0)) != 0:
		o["interestMax"] = rl("interestMax") + int(up["vault"]) * lv("vaultInt")
	var d: Dictionary = up.get("dev", {})
	for dk in g.cr.device_stars:
		if d.has(dk):
			for pair in g.cr.device_stars[dk]:
				o[String(pair[0])] = rl(String(pair[0])) + lv(String(pair[1]))
	# PCW1: a doctrine's raid lever (HARDLINE: barricade hp) on top (empty outside city mode)
	var fx: Dictionary = _c().doc_fx
	var fk: Array = fx.keys()
	IdSort.sort_ids(fk)
	for k in fk:
		if String(k).begins_with("lever:"):
			var name: String = String(k).trim_prefix("lever:")
			o[name] = int(o.get(name, rl(name))) + int(fx[k])
	# SY21 (C2, page wsLv): the benched operatives' talents pay a percent of their active value as percent damage (talBenchTenths);
	# talentBand moves the three raid levers the band proposal names
	# SY23 (C5, page wsLv): the three unit and damage rules reach the raid engine as raid levers
	if g.cc.dmg_type_rule != 0:
		o["rDmgType"] = 1
	if g.cc.shield_rule != 0:
		o["rShield"] = 1
	if g.cc.behavior_rule != 0:
		o["rBehavior"] = 1
	if g.cc.weapon_c6 != 0:  # SY24 (C6, page wsLv): the new weapons are offered, a turret reveals STEALTH units, the roles TRAP and RATE count
		o["rWeapon6"] = 1
	if g.cc.weapon_c6b != 0:  # SY33 (C6b, page wsLv): the Micro-Missile Pod and the Strike Marker are offered
		o["rWeapon6b"] = 1
	if g.cc.talent_both != 0:
		var talents: Dictionary = g.RK.talents
		if g.cc.c2_raid != 0 and _c().w2 == 0:  # SY28: page `CL.c2Raid && !C.w2`
			var tenths: int = BTalentBoth.bench_tenths(_c(), talents, g.cc.bench_talent_pct, g.cc.talent_band)
			if tenths > 0:
				o["talBenchTenths"] = tenths
		if g.cc.talent_band != 0:
			var tids: Array = talents.keys()
			IdSort.sort_ids(tids)
			for tid in tids:
				var t: BTalentData = talents[tid] as BTalentData
				var lever_id: String = String(t.grows.get("proposal_lever", "")) if t.grows.get("proposal_lever") != null else ""
				if lever_id != "":
					o[lever_id] = BTalentBoth.raid_value(t, g.cc.talent_band)
	return o


## Page `rosterOf(C, rt, away)`: who fights and where (a site raid: RaidSiteBuilder.roster; the PURGE recall: all at
## HQ; a road raid: HQ, a claimed road site, or a reinforcement from a site within `reinforce`).
func roster_of() -> Dictionary:
	var C := _c()
	var rt: Dictionary = C.rctx["route"]
	var away: Variant = C.rctx.get("awayCs")
	var crew: Array = g.active_crew()
	crew.sort_custom(func(a: BOperativeState, b: BOperativeState) -> bool: return a.id < b.id)
	if rt.get("sr") != null:
		return RaidSiteBuilder.roster(snapshot(), String(rt["sr"]["target"]), g.cc)
	var where: Dictionary = {}
	var fight: Array = []
	if bool(rt.get("recall", false)):
		for o in crew:
			if away != null and o.cs == String(away):
				where[str(o.id)] = {"kind": KIND_AWAY}
				continue
			where[str(o.id)] = {"kind": KIND_RECALL}
			fight.append(o.id)
		return {"where": where, "fight": fight}
	g.stn()
	var on_road: Array = []
	for x in rt["sites"]:
		if bool(x["claimed"]):
			on_road.append(String(x["id"]))
	IdSort.sort_ids(on_road)
	for o in crew:
		if away != null and o.cs == String(away):
			where[str(o.id)] = {"kind": KIND_AWAY}
			continue
		var st: String = C.station_of(o.id)
		if st == BCampaignState.HQ:
			where[str(o.id)] = {"kind": KIND_HQ}
			fight.append(o.id)
		elif on_road.has(st):
			where[str(o.id)] = {"kind": KIND_SITE, "site": st}
			fight.append(o.id)
		else:
			var jn: String = ""
			if lv("reinforce") > 0:
				var a: Dictionary = C.site(st)
				var bd: int = 1000000000
				for id in on_road:
					var q: Dictionary = C.site(id)
					var dd: int = absi(int(q["col"]) - int(a["col"])) + absi(int(q["row"]) - int(a["row"]))
					if dd <= lv("reinforce") and dd < bd:
						bd = dd
						jn = id
			if jn != "":
				where[str(o.id)] = {"kind": KIND_SITE, "site": jn, "from": st}
				fight.append(o.id)
			else:
				where[str(o.id)] = {"kind": KIND_OUT, "at": st}
	return {"where": where, "fight": fight}


## The page record of a campaign operative the raid takes (page AM.clone(o); the deck stays in the campaign).
func op_record(o: BOperativeState) -> Dictionary:
	var r: Dictionary = {"id": o.id, "cs": o.cs, "cls": o.cls, "lv": o.lv, "xp": o.xp, "traits": Array(o.traits), "tal": Array(o.tal),
		"offers": o.offers.duplicate(true), "vet": o.vet, "starters": Array(o.starters), "home": o.home, "keep": o.keep.duplicate(true)}
	if o.sst != null:
		r["sst"] = (o.sst as Array).duplicate()
	if o.smod != null:
		r["smod"] = (o.smod as Array).duplicate()
	if g.wheel_on():
		wheel_of(o)
		r["wheel"] = o.wheel.duplicate(true)
	return r


## PTT2a: the talent wheel of `o`, given at first need (city mode): talents it already holds land as MAJORs, inner ring first
## (TalentWheel.adopt, the old-save default).
func wheel_of(o: BOperativeState) -> Dictionary:
	if o.wheel.is_empty():  # SY28: a wheel2 campaign adopts a wheel2 wheel (page wAdopt(tal, lv.wheel2))
		o.wheel = TalentWheel2.adopt(Array(o.tal)) if _c().w2 != 0 else TalentWheel.adopt(Array(o.tal))
	return o.wheel


## PK1 (T2) HQ move `tal:OPID@A@B`: refused, rule `sticker_fixed` (a placed sticker never moves; a new sheet may replace one).
func tal_move(b: String) -> Dictionary:
	var C := _c()
	var q: PackedStringArray = b.split("@")
	if not g.wheel_on() or q.size() != 3 or not q[0].is_valid_int() or not q[1].is_valid_int() or not q[2].is_valid_int():
		return g._no(WHY_TALENT, {"rule": "syntax"})
	var o: BOperativeState = C.op(int(q[0]))
	if o == null:
		return g._no(BCampaignSession.WHY_NO_OP, {"op": int(q[0])})
	var x: Dictionary = {"wheel": wheel_of(o), "offers": o.offers, "tal": Array(o.tal)}
	var why: Dictionary = TalentWheel.why_move(x, int(q[1]), int(q[2]))
	if not why.is_empty():
		return g._no(WHY_TALENT, {"rule": String(why["why"])})
	return g._no(WHY_TALENT, {"rule": TalentWheel.WHY_FIXED})


## Page `raidCrew(C)`: the crew that fights (not the one away; with stations, the roster's fighters), each with its
## workshop slots and its station.
func raid_crew() -> Array:
	var C := _c()
	var away: Variant = C.rctx.get("awayCs")
	var R: Variant = roster_of() if stn_active() else null
	var out: Array = []
	for o in g.active_crew():
		if away != null and o.cs == String(away):
			continue
		if R != null and not ((R as Dictionary)["fight"] as Array).has(o.id):
			continue
		var r: Dictionary = op_record(o)
		r["spot"] = null
		r["xslot"] = int((C.up["slots"] as Dictionary).get(o.id, 0))
		r.merge(BImplantRaid.roster_fields(Array(C.imps), g.K))  # SY22 (C4): the raid halves of the implants (cell-wide, carrier rule held)
		if R != null:
			var w: Dictionary = (R as Dictionary)["where"].get(str(o.id), {})
			if [KIND_HQ, KIND_SITE, KIND_SUPPORT].has(String(w.get("kind", ""))):
				r["stn"] = w.duplicate(true)
		out.append(r)
	out.append_array(bot_records())
	return out


## PRS1 (CY3, designer 2026-11-24 6B): the raid bots, weak operatives that fill empty crew places for one raid. Count =
## min(bot_count, crew places - crew alive); strength and weapons from BStartConfigData (placeholders: the raid balancing session
## sets them). A bot is a plain raid record flagged `bot`, never in the crew: the aftermath settles real crew members only
## (by callsign), so a bot is gone when the raid ends. It stands where the raid's first fight is (the target site of a site
## raid, else our HQ). Only the game's rules (`paired`) and only with stations.
func bot_records() -> Array:
	var out: Array = []
	var C := _c()
	if not g.paired() or not stn_active() or g.sc.bot_count <= 0:
		return out
	var n: int = mini(g.sc.bot_count, maxi(0, g.active_max() - g.active_crew().size()))
	var sr: Variant = (C.rctx["route"] as Dictionary).get("sr")
	for i in n:
		var stars: Array = []
		for w in g.sc.bot_weapons:
			stars.append(bot_weapon_stars())
		var r: Dictionary = {"id": -1 - i, "cs": "%s-%d" % [g.sc.bot_prefix, i + 1], "cls": g.sc.bot_class, "lv": g.sc.bot_level, "xp": 0, "traits": [], "tal": [],
			"offers": [], "vet": false, "starters": Array(g.sc.bot_weapons), "home": null, "keep": [], "sst": stars, "bot": true, "spot": null, "xslot": 0}
		r["stn"] = {"kind": KIND_SITE, "site": String((sr as Dictionary)["target"])} if sr != null else {"kind": KIND_HQ}
		out.append(r)
	return out


## V56 botLevelStar: a bot weapon's star = bot_weapon_star, plus (bot_level - 1) when the lever is on, at most 3 (the page's literal,
## read from the raid lever sellStarCap, also 3: the port has no separate cap field). Lever 0 = v55, the level changes nothing.
func bot_weapon_stars() -> int:
	var st: int = g.sc.bot_weapon_star
	if g.cc.bot_level_star != 0:
		st += maxi(0, g.sc.bot_level - 1)
	return mini(rl("sellStarCap"), st)


## Page `dockActive(C)` (v40): this raid docks: stationing on, the campaign lever dockRule set, and the raid is a
## site raid or the recalled PURGE.
func dock_active() -> bool:
	if not stn_active() or lv("dockRule") == 0:
		return false
	var rt: Variant = _c().rctx.get("route")
	return rt is Dictionary and ((rt as Dictionary).get("sr") != null or bool((rt as Dictionary).get("recall", false)))


## Page `dockLv(C)`: the campaign's dock levers onto the raid's own copy (dockHq 1 = the PURGE, the larger radius).
func dock_lv() -> Dictionary:
	if not dock_active():
		return {}
	var out: Dictionary = {"dockRule": 1}
	for id in DOCK_LEVERS:
		out[id] = lv(id)
	var sr: Variant = _c().rctx.get("sr")
	var hq_stop: bool = route_on() and sr is Dictionary and String(sr["kind"]) == KIND_HQ
	out["dockHq"] = 1 if bool((_c().rctx["route"] as Dictionary).get("recall", false)) or hq_stop else 0
	return out


## Page `raidCfg(C)`: the option record the raid is built from.
func raid_cfg() -> Dictionary:
	var C := _c()
	var T: Dictionary = tier_for(int(C.rctx["st"]), C.heat)
	var assets: Dictionary = {}
	for k in RaidSetup.ASSET_KEYS:
		assets[k] = 0
	assets.merge(raid_assets(), true)
	var l: Dictionary = {"ROUNDS": lv("raidRounds2") if C.heat >= lv("heatRaid2") else lv("raidRounds")}
	if g.wheel_on():  # page raidCfg: `...(C.wheelOn?{wheelRule:1}:{})` (SY11: first seen once the campaign goldens reach a deploy)
		l["wheelRule"] = 1
		if C.w2 != 0:  # SY28 (page raidCfg: `lv.wheel2` from C.w2)
			l["wheel2"] = 1
	if g.cc.assist2 != 0 and g.cc.assist_raid != 0:  # SY31 (G4: lever assistRaid) + SY30 (G3, page raidCfg): the bench assists of the raid, the campaign numbers onto the raid's own copy
		l.merge({"assist2": 1, "asJam": g.cc.assist_jam, "asShot": g.cc.assist_raid_hit, "asBank": g.cc.assist_bank_off, "asMend": g.cc.assist_mend,
			"asAct": g.cc.assist_act}, true)
	if C.heat >= lv("heatRaid2"):
		l.merge({"jamCap": lv("raidJamCap"), "tarCap": lv("raidTarCap"), "wallErode": lv("raidWallErode"), "wallErodeFrom": lv("raidWallErodeFrom")}, true)
	if C.rctx.get("sr") != null:
		l.merge(RaidSiteBuilder.levers(g.cc, g.RK.cfg, C.heat, lv("routeRule")), true)
	l.merge(ws_lv(), true)
	l.merge(dock_lv(), true)
	if later_stop() and C.rctx.get("carry") is Dictionary:
		# page routeLv: a later stop plays the rounds the raid has not played yet (at least routeMinRounds)
		l["ROUNDS"] = int(C.rctx["carry"]["rounds"])
	if C.rctx.has("retry"):  # SY34 (page raidCfg): the retry raid plays retryWaveAdd (x the losses with retryStack) more rounds
		l["ROUNDS"] = int(l["ROUNDS"]) + BossRetry.add_of(g.K, int(C.boss_retry.get("n", 1)))
	l["armoryRule"] = 1 if lv("armoryRule") != 0 else 0
	return {"fight": T["tier"], "doctrine": doctrine_of(String(T["tier"])), "why": T["why"], "assets": assets, "kit": C.kit.duplicate(true), "lv": l,
		"roster": raid_crew(), "emptyRoster": stn_active(), "slots": slot_cfg(), "raidNo": C.rctx.get("raidNo", C.raids.size() + 1),
		"lanes": C.rctx["lanes"], "turretSites": C.rctx.get("turretSites", []), "gspec": C.rctx["gspec"]}


## Page `makeRaid(C)`: the option record, the opening state, then the campaign side (auto-place, a site raid's wave
## cut, unit health by street tier and Heat).
func make_raid() -> Dictionary:
	var C := _c()
	var cfg: Dictionary = raid_cfg()
	var s: BRaidState = RaidSetup.new_state(RaidRoute.stop_seed(raid_seed(), int(C.rctx.get("stopIdx", 0)) if route_on() else 0), cfg, g.RK)
	if g.cc.assist2 != 0 and g.cc.assist_raid != 0:  # SY31 (G4: lever assistRaid) + SY30 (G3, page makeRaid): the crew that is not in the raid and not away offers its class assist
		var roster_cs: Array = []
		for r in cfg["roster"]:
			roster_cs.append(String((r as Dictionary)["cs"]))
		var away: Variant = C.rctx.get("awayCs")
		var bench: Array = BenchAssist.raid_bench(C.crew, roster_cs, String(away) if away != null else "")
		if not bench.is_empty():
			s.d["asB"] = bench
	s.gap1129 = g.cc.gap1129  # SY12: the raid's level-ups may offer the 1129 talents (page wNewOff reads CL.gap1129)
	s.sheet_full = sheet_full_on()
	s.sticker_fixed = g.cc.sticker_fixed
	s.tag_hooks = g.cc.tag_hooks
	s.tag_reads2 = g.cc.tag_reads2
	g.armory.stock_into(s)
	var snap: Dictionary = snapshot()
	if C.rctx.get("sr") != null:
		RaidSiteBuilder.apply(s, g.RK, snap, g.cc)
	else:
		if stn_active():
			RaidSiteBuilder.auto_place(s, g.RK)
		s.d["hpPct"] = RaidSiteBuilder.hp_pct(int(s.d["hpPct"]), snap, false, g.cc)
	if later_stop() and C.rctx.get("carry") is Dictionary:
		RaidRoute.apply_carry(s, C.rctx["carry"], lv("routeCarryPct"), lv("routeNextWavePct"), g.RK)
	elif C.rctx.has("retry"):  # SY34 (page makeRaid): every wave of the retry raid is bigger
		BossRetry.scale_waves(s, BossRetry.pct_of(g.K, int(C.boss_retry.get("n", 1))))
	return {"cfg": cfg, "s": s}


## The campaign's HQ-stop damage levers for RaidSiteBuilder.hq_hit_raw (routeRule, routeHqPerUnit, routeHqDmg).
func route_hq() -> Dictionary:
	return {"rule": lv("routeRule"), "per_unit": lv("routeHqPerUnit"), "dmg": lv("routeHqDmg")}


## v47: the raid is at a later stop of its route (the target fell; page `C.rctx.stopIdx > 0`).
func later_stop() -> bool:
	return route_on() and int(_c().rctx.get("stopIdx", 0)) > 0


## The raid the briefing would deploy now (page makeRaid), for the briefing board: pure (a new raid state; the
## campaign is not changed, the same campaign gives the same raid).
func brief_preview() -> BRaidState:
	return make_raid()["s"]


# ---------------------------------------------------------------- briefing moves

## Why claimed-site slot `id` may not take kind `kind` now (the `slot:ID@KIND` move): {} = legal, else the move's
## refusal (WHY_SLOT with rule no_slot / no_kind / already, or not_enough_credits with need / have). Pure.
func slot_why(id: String, kind: String) -> Dictionary:
	var C := _c()
	var sl: Dictionary = _slot_of(id) if kind != "" else {}
	if sl.is_empty():
		return g._no(WHY_SLOT, {"rule": "no_slot", "slot": id})
	if not g.cr.slot_kinds.has(kind):
		return g._no(WHY_SLOT, {"rule": "no_kind", "kind": kind})
	if String(sl["kind"]) == kind:
		return g._no(WHY_SLOT, {"rule": "already", "kind": kind})
	var old: String = String(sl["kind"])
	sl["kind"] = kind
	var need: int = slot_cost_total()
	sl["kind"] = old
	if need > C.credits:
		return g._no(BCampaignSession.WHY_CREDITS, {"need": need, "have": C.credits})
	return {}


func _slot_of(id: String) -> Dictionary:
	for x in _c().rctx.get("slots", []):
		if String(x["id"]) == id:
			return x
	return {}


## The briefing (screen brief): `slot:ID@KIND`, `evac:OPID`, `deploy[:n]`.
func brief_move(a: String, b: String) -> Dictionary:
	var C := _c()
	if a == "slot":
		var parts: PackedStringArray = b.split("@")
		var why: Dictionary = slot_why(parts[0] if parts.size() > 0 else "", parts[1] if parts.size() == 2 else "")
		if not why.is_empty():
			return why
		_slot_of(parts[0])["kind"] = parts[1]
		refresh_slots()
		return g._ok()
	if a == "bench" or a == "field" or a == "sell":
		var cmv: Dictionary = g.crew_move(a, b)  # PRS2: the raid setup picks the active crew
		if bool(cmv.get("ok", false)):
			refresh_slots()
		return cmv
	if a == "evac":
		return evac_move(b)
	if a == "deploy":
		var room: int = C.credits - slot_cost_total()
		if b != "" and not b.is_valid_int():
			return g._no(WHY_DEPLOY, {"rule": "syntax"})
		var n: int = room if b == "" else int(b)
		if n < 0 or n > room:
			return g._no(WHY_DEPLOY, {"rule": "bring", "most": room, "asked": n})
		return deploy(n)
	return g._no(BCampaignSession.WHY_UNKNOWN, {"move": a})


## Page `evacWhy(C, opId)`: {} = the operative may evacuate its site.
func evac_why(op_id: int) -> Dictionary:
	var C := _c()
	if not g.stationing() or lv("evacuate") == 0:
		return g._no(WHY_EVAC, {"rule": "off"})
	if C.screen != BCampaignState.SCREEN_BRIEF or C.rctx.is_empty():
		return g._no(WHY_EVAC, {"rule": "brief_only"})
	if later_stop():
		return g._no(WHY_EVAC, {"rule": "later_stop"})
	var o: BOperativeState = C.op(op_id)
	if o == null:
		return g._no(BCampaignSession.WHY_NO_OP, {"op": op_id})
	if C.rctx.get("awayCs") != null and o.cs == String(C.rctx["awayCs"]):
		return g._no(WHY_EVAC, {"rule": "away", "op": o.cs})
	var st: String = C.station_of(o.id)
	if st == BCampaignState.HQ:
		return g._no(WHY_EVAC, {"rule": "at_hq", "op": o.cs})
	var rt: Dictionary = C.rctx["route"]
	if bool(rt.get("recall", false)):
		return g._no(WHY_EVAC, {"rule": "recall"})
	for x in rt["sites"]:
		if bool(x["claimed"]) and String(x["id"]) == st:
			return {}
	return g._no(WHY_EVAC, {"rule": "not_target" if bool(rt.get("small", false)) else "not_on_road", "op": o.cs, "site": st})


## Page `evacMove(C, b)`: the site is lost without a fight and the operative goes to HQ; a site raid ends at once.
func evac_move(b: String) -> Dictionary:
	var C := _c()
	if not b.is_valid_int():
		return g._no(WHY_EVAC, {"rule": "syntax"})
	var why: Dictionary = evac_why(int(b))
	if not why.is_empty():
		return why
	var o: BOperativeState = C.op(int(b))
	g.stn()
	var sid: String = C.station_of(o.id)
	var ts: Dictionary = C.site(sid)
	_take(ts, true)
	C.stn_at[o.id] = BCampaignState.HQ
	for x in C.rctx["route"]["sites"]:
		if String(x["id"]) == sid:
			x["claimed"] = false
			break
	for x in C.rctx["gspec"]["sites"]:
		if String(x["id"]) == sid:
			x["claimed"] = false
			break
	var keep: Array = []
	for q in C.rctx.get("slots", []):
		if String(q["id"]) != sid:
			keep.append(q)
	C.rctx["slots"] = keep
	C.rctx["supply"] = supply_of() if not keep.is_empty() else 0
	refresh_slots()
	C.stn_n["evac"] = int(C.stn_n["evac"]) + 1
	C.rctx["evacs"] = int(C.rctx.get("evacs", 0)) + 1
	if C.rctx.get("sr") != null:
		var mr: Dictionary = make_raid()
		var s: BRaidState = mr["s"]
		s.d["result"] = RaidSiteBuilder.evac_end(s)
		C.rs = s
		C.rcfg = mr["cfg"]
		C.rstat = {"kills": {}, "syn": {}, "procs": {}}
		C.bring = 0
		C.rev = null
		C.rundo.clear()
		C.rctx["evacd"] = true
		if not route_next():
			aftermath()
	return g._ok()


## A claimed site is taken by the corp (page: state taken, assets kept as lostAssets, taken count; `retook` marks a
## retake / an evacuation, the easier reclaim).
func _take(ts: Dictionary, retook: bool) -> void:
	ts["state"] = "taken"
	ts["lostAssets"] = ts["assets"]
	ts["assets"] = null
	ts["takenCount"] = int(ts["takenCount"]) + 1
	if retook:
		ts["retook"] = true


## Page `deploy(C, bring)`: the slot cost, the raid built, the credits brought, the carried weapons, the order, the
## workshop notes, the FIREWALL barricades on their nodes; screen raid.
func deploy(bring: int) -> Dictionary:
	var C := _c()
	C.credits -= slot_cost_total()
	bring = mini(bring, C.credits)
	var mr: Dictionary = make_raid()
	C.rcfg = mr["cfg"]
	var s: BRaidState = mr["s"]
	g.armory.stock_out()
	C.credits -= bring
	s.d["credits"] = int(s.d["credits"]) + bring
	C.bring = bring
	if _home0 < 0:
		# RB1: the credits left at home when the raid's first stop deploys; every cash settle after it comes home above this
		# (a plain member, not in rctx: the goldens and saves hold rctx; a save inside a later stop falls back to the last stop's cash)
		_home0 = C.credits
	var locker: bool = lv("lockerRule") != 0
	if (C.kit.has(g.cr.carry_relic) or locker) and not C.carry.is_empty():
		for w in C.carry:
			var cw: Dictionary = {"id": int(s.d["wid"]), "k": w["k"], "st": w["st"], "hold": null}
			if locker:
				cw[F_CY] = 1
			(s.d["wpns"] as Array).append(cw)
			s.d["wid"] = int(s.d["wid"]) + 1
	var log: Array = s.d["startLog"]
	var od: Dictionary = C.up.get("order", {}) if C.up.get("order") is Dictionary else {}
	if not od.is_empty():
		var wn: String = (g.RK.weapons[String(od["k"])] as BWeaponData).display_name
		if int(od["st"]) <= 1:
			if not (s.d["shop"] as Array).has(od["k"]):
				s.d["shop"][0] = od["k"]
			log.append("Ordered: a %s is in the first shop." % wn)
		else:
			(s.d["wpns"] as Array).append({"id": int(s.d["wid"]), "k": od["k"], "st": od["st"], "hold": null})
			s.d["wid"] = int(s.d["wid"]) + 1
			log.append("Ordered: a %s%s is in your inventory." % [wn, RaidActs._stars(int(od["st"]))])
		C.up["order"] = {}
	var ds: Array = (C.up.get("dev", {}) as Dictionary).keys()
	if not ds.is_empty():
		var nm: Array = []
		for k in ds:
			nm.append((g.RK.devices[String(k)] as BDeviceData).display_name)
		log.append("Device stars (campaign): %s." % ", ".join(nm))
	if int(C.up.get("inv", 0)) != 0:
		log.append("Bought inventory slots: +%d." % int(C.up["inv"]))
	var bar: String = ""
	for dk in g.RK.raid_rules().device_order:
		if g.RK.device_has(dk, RaidSetup.R_DEV_WALL):
			bar = dk
			break
	for nd in C.rctx.get("fwNodes", []):
		var d: Variant = null
		for x in s.d["dinv"]:
			if String(x["k"]) == bar:
				d = x
				break
		if d == null:
			break
		if RaidPlacement.why_dev(s, g.RK, int(d["id"]), int(nd)) == null:
			RaidPlacement.place_dev(s, g.RK, int(d["id"]), int(nd))
			log.append("FIREWALL site: a BARRICADE stands on %s." % RaidLayout.cell_name(int(nd), s.grid.w))
	C.rs = s
	C.rev = null
	C.rundo.clear()
	C.rstat = {"kills": {}, "syn": {}, "procs": {}}
	C.screen = BCampaignState.SCREEN_RAID
	return g._ok()


# ---------------------------------------------------------------- the raid screen

## Page `AM.canStart(s)`: the plan phase, no result, no talent offer waiting.
static func can_start(s: BRaidState) -> bool:
	if s.d.get("result") != null or String(s.d.get("phase", "")) != RaidSetup.PHASE_PLAN:
		return false
	for o in s.d["ops"]:
		if not (o.get("offers", []) as Array).is_empty():
			return false
	return true


## Page `liveSyn(s)`: the synergies of every fielded operative's weapons in hand.
func live_syn(s: BRaidState) -> Array:
	var A := RaidActs.make(s, g.RK)
	var out: Array = []
	for o in A.fielded():
		for w in A.in_hand(o):
			for y in A.synergies_of(o, w["k"]):
				out.append((y as BTraitSynergyData).proto_id)
	return out


## The raid screen: `round`, `continue` (after the result: the aftermath), `undo` (the last planning move; a round is
## a checkpoint: undo never goes back past it), and every planning move (RaidPlan.move).
func raid_move(a: String, b: String) -> Dictionary:
	var C := _c()
	var s: BRaidState = C.rs
	if s == null:
		return g._no(WHY_NO_RAID)
	s.gap1129 = g.cc.gap1129  # SY12: the campaign lever for the level-up offers (a state injected from the page has none)
	s.sheet_full = sheet_full_on()
	s.sticker_fixed = g.cc.sticker_fixed
	s.tag_hooks = g.cc.tag_hooks
	s.tag_reads2 = g.cc.tag_reads2
	if a == "continue":
		if s.d.get("result") == null:
			return g._no(WHY_NOT_OVER)
		if not route_next():
			aftermath()
		return g._ok()
	if a == "round":
		if not can_start(s):
			return g._no(WHY_ROUND, {"rule": "result" if s.d.get("result") != null else "pending"})
		if RaidDock.on(s):
			# page rRound: the raid record carries each round's sockets (C.rdocks; kept here in the raid's stats)
			if not C.rstat.has("docks"):
				C.rstat["docks"] = []
			C.rstat["docks"].append(RaidDock.round_line(s, g.RK))
		for y in live_syn(s):
			C.rstat["syn"][y] = int(C.rstat["syn"].get(y, 0)) + 1
		var ev: Variant = RaidRoundResolver.resolve(s, g.RK)
		if ev == null:
			return g._no(WHY_ROUND, {"rule": "refused"})
		for x in ev["xp"]:
			C.rstat["kills"][x["cs"]] = int(C.rstat["kills"].get(x["cs"], 0)) + int(x["kills"])
		for k in ev["procs"]:
			C.rstat["procs"][k] = int(C.rstat["procs"].get(k, 0)) + int(ev["procs"][k])
		_route_fall_check(s)
		C.rev = ev
		C.rundo.clear()
		return g._ok()
	if a == "undo":
		if C.rundo.is_empty():
			return g._no(WHY_UNDO, {"text": "Nothing to undo since the round started."})
		C.rs = C.rundo.pop_back()
		return g._ok()
	var before: BRaidState = s.clone()
	var r: Dictionary = RaidPlan.move(s, g.RK, a, b)
	if bool(r["ok"]):
		C.rundo.append(before)
		if C.rundo.size() > UNDO_MAX:
			C.rundo.remove_at(0)
	return r


## The bot's slot kinds (golden pseudo-move `bot:brief_slots`, page botSlots not ported): each slot takes the kind
## the page's bot chose ([{id, kind}]), then the slots refresh.
func bot_slots(kinds: Array) -> void:
	for k in kinds:
		for sl in _c().rctx.get("slots", []):
			if String(sl["id"]) == String(k["id"]):
				sl["kind"] = String(k["kind"])
	refresh_slots()


## The bot's raid setup (golden pseudo-move `bot:raid_setup`, AMR_BOT not ported): the raid state the page has after
## the bot replaces the port's (the caller proves the port's state equals the page's before it).
func inject(rec: Dictionary) -> void:
	var C := _c()
	var r: Dictionary = rec.duplicate(true)
	# a fixture's generated layout is a test aid: the port builds the road raid's layout with its own generator
	if r.get("gspec") is Dictionary:
		(r["gspec"] as Dictionary).erase("generated")
	C.rs = BRaidState.from_page(r, g.RK.cfg, g.RK)


# ---------------------------------------------------------------- v47 routes (page routeNext, rRound hook)

## Page rRound's v47 hook: at a site stop of a route, a target the front reached with nothing guarding it (contested)
## falls at once (result lost, `fall` 1), even before the last round.
func _route_fall_check(s: BRaidState) -> void:
	var C := _c()
	if not route_on() or not C.rctx.get("stops") is Array:
		return
	var sr: Variant = C.rctx.get("sr")
	if not sr is Dictionary or String(sr["kind"]) != KIND_SITE:
		return
	if not (s.d.get("contested", {}) as Dictionary).has(sr["target"]):
		return
	if s.d.get("result") == null:
		s.d["result"] = RaidRoundResolver.make_result(s, OUTCOME_LOST)
	s.d["result"]["fall"] = 1


## Page `siteLostNow(C)`: the stop's raid is over and the corp took the site (the core fell, or the target is contested).
func site_lost_now() -> bool:
	var C := _c()
	var sr: Variant = C.rctx.get("sr")
	var s: BRaidState = C.rs
	if not sr is Dictionary or s == null or not s.d.get("result") is Dictionary:
		return false
	return String(s.d["result"]["outcome"]) == OUTCOME_LOST or (String(sr["kind"]) == KIND_SITE and (s.d.get("contested", {}) as Dictionary).has(sr["target"]))


## Page `routeNext(C)`: a site stop that FELL and has a next stop: the units alive (plus routeLeakCarry percent of the
## round's breachers) and the waves not yet played move on; the raid credits, the crew's XP / levels / weapons and the
## site stock settle as at a raid end; the site is taken; its supporters are used up (routeSupOnce); the next stop's
## briefing opens (no Armory, no evacuation). false = no move on (the raid's aftermath follows).
func route_next() -> bool:
	var C := _c()
	if not route_on() or not C.rctx.get("stops") is Array or C.rs == null or not C.rs.d.get("result") is Dictionary:
		return false
	var sr: Variant = C.rctx.get("sr")
	if not sr is Dictionary or String(sr["kind"]) != KIND_SITE or not site_lost_now():
		return false
	var R: Dictionary = C.rctx
	var s: BRaidState = C.rs
	var r: Dictionary = s.d["result"]
	var ni: int = RaidRoute.next_index(R["stops"], int(R["stopIdx"]), snapshot())
	if ni < 0:
		return false
	var nxt: String = String(R["stops"][ni])
	var evacd: bool = bool(R.get("evacd", false))
	var units: Array = RaidRoute.carried_units(s, C.rev, RaidRoute.leak_pct(g.cc.site_shield, lv("routeLeakCarry")), evacd)
	var waves: Array = RaidRoute.waves_left(s, int(r["rounds"]))
	var roster_now: Dictionary = roster_of()
	_settle_cash(s)
	_settle_crew(s)
	g.armory.stock_back(s)
	var ts: Dictionary = C.site(String(sr["target"]))
	if not ts.is_empty() and String(ts["state"]) == "claimed":
		_take(ts, true)
	(R["fell"] as Array).append(sr["target"])
	_core_log[String(sr["target"])] = [int(r["core"]), int(r["coreMax"])]
	for o in C.crew:
		var w: Variant = (roster_now["where"] as Dictionary).get(str(o.id))
		if w is Dictionary and String(w["kind"]) == KIND_SUPPORT:
			(R["supUsed"] as Array).append(o.id)
	(R["slog"] as Array).append({"id": sr["target"], "kind": KIND_SITE, "ops": (s.d["ops"] as Array).size(), "lost": 1, "round": r["rounds"],
		"fall": RaidRoute.FALL_CONTESTED if r.get("fall") != null and int(r["fall"]) != 0 else RaidRoute.FALL_CORE, "killed": r["killed"], "leaked": r["leaked"],
		"units": r["units"], "carried": units.size(), "waves": RaidRoute.wave_units(waves), "evac": evacd})
	if lv("routeFallbackFight") != 0:
		stn_fallback()
	var min_r: int = lv("routeMinRounds") if lv("routeMinRounds") != 0 else 1
	R["carry"] = {"units": units, "waves": waves, "rounds": maxi(min_r, s.lv.rounds - int(r["rounds"])), "from": sr["target"]}
	R["stopIdx"] = ni
	R["evacd"] = false
	_set_route(site_route(int(R["thr"]), {"id": nxt, "why": "route", "n": 0}))
	C.rs = null
	C.rcfg = {}
	C.rundo.clear()
	C.rev = null
	C.rstat = {"kills": {}, "syn": {}, "procs": {}}
	C.bring = 0
	C.offer = null
	C.screen = BCampaignState.SCREEN_BRIEF
	return true


## Whether the raid's current route stop is our HQ (read only; false without a route).
func at_hq_stop() -> bool:
	var R: Dictionary = _c().rctx
	if not route_on() or R.is_empty() or not R.get("sr") is Dictionary:
		return false
	return String(R["sr"]["kind"]) == KIND_HQ


## RB1: the one round counter of the raid screen: `round` (the round being planned or played, 1-based), `total` (the
## rounds this stop plans: the lever ROUNDS, which at a later stop is what the raid has not played yet), `waves_left`
## (the waves still holding units; may be fewer than `total` after a carry-over), `played` (rounds the result recorded,
## 0 while no result). A stop ends early when its target falls, so `played` can be below `total`. {} without a raid.
func round_plan() -> Dictionary:
	var s: BRaidState = _c().rs
	if s == null:
		return {}
	var rd: int = int(s.d.get("round", 1))
	var played: int = int((s.d["result"] as Dictionary).get("rounds", 0)) if s.d.get("result") is Dictionary else 0
	var left: int = 0
	for w in s.d.get("waves", []):
		if not (w as Array).is_empty():
			left += 1
	return {"round": mini(rd, maxi(1, s.lv.rounds)), "total": s.lv.rounds, "waves_left": left, "played": played}


## RB1: the HQ damage `n` units reaching our HQ would cost at the HQ stop (the per-unit rule, then the per-raid cap), so a
## "HQ -n" chip can show the damage and not the raw unit count (`leaked` x per-unit damage can pass the cap).
func hq_hit_for(n: int) -> int:
	if n <= 0:
		return 0
	var C := _c()
	return mini(RaidSiteBuilder.hq_hit_raw({"core": 0, "coreMax": 1, "leaked": n}, KIND_HQ, "easy" if C.rs == null else String(C.rs.d["fight"]), g.cc, route_hq()),
		RaidSiteBuilder.hq_cap(C.hq_max, g.cc))


## RB1: each stop of the route with its fate for the breadcrumb: {id, fate} where fate is "fell" (the corp took the
## site, also a site whose last round was won but the front stood on it unguarded), "held" (the stop was fought and
## stands: only the raid's last stop can be), "cur" (being fought) or "next". With the aftermath record `after` the
## last stop reads its own record. [] without a route.
func stop_fates(after: Dictionary = {}) -> Array:
	var R: Dictionary = _c().rctx
	var stops: Variant = after.get("stops") if not after.is_empty() and after.get("stops") is Array else null
	if stops != null:
		var out: Array = []
		for x in stops:
			out.append({"id": String(x["id"]) if x["id"] != null else RaidRoute.HQ, "fate": "fell" if int(x["lost"]) != 0 else "held"})
		return out
	if not route_on() or not R.get("stops") is Array:
		return []
	var out2: Array = []
	for i in (R["stops"] as Array).size():
		var id: String = String(R["stops"][i])
		var fate: String = "next"
		if (R["fell"] as Array).has(id):
			fate = "fell"
		elif i == int(R["stopIdx"]):
			fate = "cur"
		out2.append({"id": id, "fate": fate})
	return out2


## Page `routeBannerHtml` / `routeFallTx` as facts for the view's banner (BWords.route_banner words them): the stop,
## the route, what was carried over, and (raid screen, planning) what this round's forecast does: the stop falls and the
## raid moves on, or at the HQ stop how many units reach our HQ and the HQ damage. {} when the raid has no route.
func route_banner() -> Dictionary:
	var C := _c()
	var R: Dictionary = C.rctx
	if not route_on() or R.is_empty() or not R.get("stops") is Array or not R.get("sr") is Dictionary:
		return {}
	var sr: Dictionary = R["sr"]
	var out: Dictionary = {"stop": int(R["stopIdx"]) + 1, "of": (R["stops"] as Array).size(), "hq_stop": String(sr["kind"]) == KIND_HQ,
		"stops": (R["stops"] as Array).duplicate(), "fell": (R["fell"] as Array).duplicate()}
	if int(R["stopIdx"]) > 0 and R.get("carry") is Dictionary:
		var cy: Dictionary = R["carry"]
		out["carry"] = {"from": cy["from"], "units": (cy["units"] as Array).size(), "waves": RaidRoute.wave_units(cy["waves"]), "rounds": cy["rounds"]}
	var s: BRaidState = C.rs
	if C.screen == BCampaignState.SCREEN_RAID and s != null and s.d.get("result") == null:
		var f: Variant = RaidRoundResolver.forecast(s, g.RK)
		if f is Dictionary:
			if bool(out["hq_stop"]):
				var k: int = (f["breaches"] as Array).size()
				out["reach_hq"] = k
				out["hq_minus"] = mini(RaidSiteBuilder.hq_hit_raw({"core": 0, "coreMax": 1, "leaked": k}, KIND_HQ, String(s.d["fight"]), g.cc, route_hq()), RaidSiteBuilder.hq_cap(C.hq_max, g.cc))
			elif int(f["coreTo"]) <= 0 or (f["contested"] as Array).has(sr["target"]):
				var nx: int = RaidRoute.next_index(R["stops"], int(R["stopIdx"]), snapshot())
				var surv: int = 0
				for u in f["units"]:
					if not bool(u["dead"]) and not bool(u["breach"]) and not g.RK.units[String(u["k"])].flank:
						surv += 1
				out["falls"] = {"next": String(R["stops"][nx]) if nx >= 0 else "", "units": surv, "waves": RaidRoute.wave_units((s.d["waves"] as Array).slice(int(f["round"]))),
					"rounds": maxi(0, s.lv.rounds - int(f["round"]))}
		if g.cc.site_shield != 0 and not bool(out["hq_stop"]):
			var nx2: int = RaidRoute.next_index(R["stops"], int(R["stopIdx"]), snapshot())
			if nx2 >= 0:  # V58b: what the site does not block goes on (the unit count is the most that can)
				out["shield"] = {"units": RaidRoute.shield_units(s, g.RK), "next": String(R["stops"][nx2])}
	return out


# ---------------------------------------------------------------- the aftermath (page aftermath)

## Page `AM.keptOf(s, o)`: the best merged drafted weapons held (keepSlots), one more with a keep-extra talent.
func kept_of(s: BRaidState, o: Dictionary) -> Array:
	var A := RaidActs.make(s, g.RK)
	var h: Array = []
	for w in A.held(o):
		if w.get("own") == null:
			h.append(w)
	h.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["st"]) > int(b["st"]) or (int(a["st"]) == int(b["st"]) and int(a["id"]) < int(b["id"])))
	var out: Array = []
	for w in h:
		if int(w["st"]) >= 2 and out.size() < s.lv.keep_slots:
			out.append(w)
	var extra: bool = false
	for t in o.get("tal", []):
		if RaidActs._rule_in(RaidActs._ops(g.RK.talents.get(String(t))), RULE_KEEP_EXTRA):
			extra = true
	if extra:
		for w in h:
			if not out.has(w):
				out.append(w)
				break
	var r: Array = []
	for w in out:
		r.append({"k": w["k"], "st": w["st"]})
	return r


## Page `lockerOf(s, x, taken)` (v43, lockerRule 1): the drafted weapons operative `x` holds when the raid ends (any
## star, with its mod) are its weapon locker and start its next raid equipped; a locker weapon of `x` left in the
## inventory stays in the locker as a spare (eq 0); with lockerPackSpare a keep-extra talent (PACK RAT) adds the best
## unequipped weapon no one claimed as a spare. `taken` (weapon ids) is shared across the crew so no weapon is kept twice.
func locker_of(s: BRaidState, x: Dictionary, taken: Dictionary) -> Array:
	var A := RaidActs.make(s, g.RK)
	var out: Array = []
	for w in A.held(x):
		if w.get("own") == null:
			taken[int(w["id"])] = true
			out.append(_locker_entry(w, 1))
	var inv: Array = (s.d["wpns"] as Array).filter(func(w: Dictionary) -> bool:
		return w.get("hold") == null and w.get(F_LK) != null and int(w[F_LK]) == int(x["id"]) and not taken.has(int(w["id"])))
	inv.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))
	for w in inv:
		taken[int(w["id"])] = true
		out.append(_locker_entry(w, 0))
	if lv("lockerPackSpare") != 0 and _keep_extra(x) and not out.any(func(e: Dictionary) -> bool: return int(e["eq"]) == 0):
		var free: Array = (s.d["wpns"] as Array).filter(func(w: Dictionary) -> bool:
			return w.get("own") == null and w.get("hold") == null and not taken.has(int(w["id"])))
		free.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["st"]) > int(b["st"]) or (int(a["st"]) == int(b["st"]) and int(a["id"]) < int(b["id"])))
		if not free.is_empty():
			taken[int(free[0]["id"])] = true
			out.append(_locker_entry(free[0], 0))
	return out


## One locker entry (page {k, st, mod: w.mod || null, lk: 1, eq}).
static func _locker_entry(w: Dictionary, eq: int) -> Dictionary:
	return {"k": w["k"], "st": w["st"], "mod": w["mod"] if w.get("mod") != null and String(w["mod"]) != "" else null, F_LK: 1, "eq": eq}


## True when the raid operative `x` has a talent with the keep-extra rule (page `x.tal.includes("PACK")`).
func _keep_extra(x: Dictionary) -> bool:
	for t in x.get("tal", []):
		if RaidActs._rule_in(RaidActs._ops(g.RK.talents.get(String(t))), RULE_KEEP_EXTRA):
			return true
	return false


## Page `retakeBar(C, reached)`: why the corp retakes nothing ("" = it may).
func retake_bar(reached: bool) -> String:
	var C := _c()
	if rl("retakeUnclean") != 0 and not reached:
		return "the raid was held clean, so nothing is retaken"
	var cd: int = rl("retakeCooldown")
	if cd > 0:
		for r in C.raids.slice(maxi(0, C.raids.size() - cd)):
			if r.get("retaken") != null:
				return "the corp retook a site in the previous raid and does not retake in two raids in a row"
	var n: int = 0
	for s in C.sites:
		if String(s["state"]) == "claimed" and String(s["id"]) != BCampaignState.HQ:
			n += 1
	if n - 1 < rl("retakeFloor"):
		return "it would leave fewer than %d claimed sites (you hold %d)" % [rl("retakeFloor"), n]
	return ""


## Page `gradeOf(r)`.
static func grade_of(r: Dictionary) -> String:
	if String(r["outcome"]) == OUTCOME_LOST:
		return GRADE_OVERRUN
	return GRADE_HELD if int(r["core"]) >= int(r["coreMax"]) else GRADE_REACHED


## Page `aftermath(C)`: grade, Heat vent, HQ damage (flat, capped), credits, the crew's carry-over, the take-back and
## the retake, the record, the relic offer, the stations after the raid; screen after.
func aftermath() -> void:
	var C := _c()
	var s: BRaidState = C.rs
	var r: Dictionary = s.d["result"]
	var sr: Variant = C.rctx.get("sr")
	var s_site: bool = sr != null and String(sr["kind"]) == KIND_SITE
	var s_lost: bool = sr != null and (String(r["outcome"]) == OUTCOME_LOST or (s_site and (s.d.get("contested", {}) as Dictionary).has(sr["target"])))
	# v47: any stop of the route that fell makes the raid an overrun
	var fell_n: int = (C.rctx.get("fell", []) as Array).size() if route_on() else 0
	var grade: String = GRADE_OVERRUN if (sr != null and s_lost) or fell_n > 0 else grade_of(r)
	var h0: int = C.heat
	var dh: int = -lv("raidVentLost") if grade == GRADE_OVERRUN else -lv("raidVent")
	var held: bool = grade != GRADE_OVERRUN
	var reached: bool = int(r["core"]) < int(r["coreMax"])
	var hq_kind: String = KIND_SITE if s_site else (KIND_HQ if route_on() and sr != null and String(sr["kind"]) == KIND_HQ else "")
	var hq_raw: int = RaidSiteBuilder.hq_hit_raw(r, hq_kind, String(s.d["fight"]), g.cc, route_hq())
	var hq_dmg: int = mini(hq_raw, RaidSiteBuilder.hq_cap(C.hq_max, g.cc))
	var hq0: int = C.hq_hp
	C.hq_hp = clampi(C.hq_hp - hq_dmg + (lv("hqRepair") if held else 0), 0, C.hq_max)
	var cred_clean: int = lv("creditsClean") if held else 0
	C.credits += cred_clean
	var left: int = int(s.d["credits"])
	var kp: int = _settle_cash(s)
	if dh != 0:
		g.heat_add(dh)
	var xp0: Dictionary = {}
	for o in C.crew:
		xp0[o.id] = o.xp
	var settled: Dictionary = _settle_crew(s)
	var lv0: Dictionary = settled["lv0"]
	var crew_stats: Array = []
	for o in s.d["ops"]:
		crew_stats.append({"k": o["cs"], "cls": o["cls"], "kills": int(C.rstat["kills"].get(o["cs"], 0)), "lv": o["lv"],
			"up": int(o["lv"]) - int(lv0[o["cs"]]) if lv0.has(o["cs"]) else 0})
	_aftermath_tail(s, r, sr, s_site, s_lost, grade, h0, held, reached, hq_raw, hq_dmg, hq0, cred_clean, left, kp, crew_stats)
	# PCW1: a held site raid counts toward a milestone, SCORCHED EARTH and CELL DISCIPLINE (city mode only; the record gains `cell`)
	if g.cell.on():
		var took: Array = []  # SY28d (page cellBenchPay: C.rs.ops): the operatives of the raid
		for o in s.d["ops"]:
			took.append(int(o["id"]))
		C.after["cell"] = g.cell.after_raid(s_site, held, s_lost, xp0, took)


## Page `settleCash(C, s)`: the raid credits an operative did not spend come home (raidCreditsKeep, raidKeepMax), at the
## end of a raid or of a fallen stop. Returns the credits kept.
func _settle_cash(s: BRaidState) -> int:
	var left: int = int(s.d["credits"])
	var kp: int = (mini(left, lv("raidKeepMax")) if lv("raidKeepMax") > 0 else left) if lv("raidCreditsKeep") != 0 else 0
	_c().credits += kp
	return kp


## Page `settleCrew(C, s)`: the crew keeps what it learned (level, XP, talents) and its weapons (locker, PACK RAT, the
## shared carry), at the end of a raid or of a fallen stop. {lv0: levels before, lk_taken: locker weapon ids}.
func _settle_crew(s: BRaidState) -> Dictionary:
	var C := _c()
	var carry_on: bool = C.kit.has(g.cr.carry_relic)
	var locker: bool = lv("lockerRule") != 0
	var lk_taken: Dictionary = {}
	var lv0: Dictionary = {}
	for o in C.crew:
		lv0[o.cs] = o.lv
	for o in C.crew:
		var x: Dictionary = {}
		for q in s.d["ops"]:
			if String(q["cs"]) == o.cs:
				x = q
				break
		if x.is_empty():
			continue
		o.lv = int(x["lv"])
		o.xp = int(x["xp"])
		o.tal = PackedStringArray(x["tal"])
		o.traits = PackedStringArray(x["traits"])
		o.offers = (x.get("offers", []) as Array).duplicate(true)
		if x.get("wheel") is Dictionary:
			o.wheel = (x["wheel"] as Dictionary).duplicate(true)
		o.home = x["spot"] if x.get("spot") != null else x.get("last")
		var own: Array = []
		for w in s.d["wpns"]:
			if w.get("own") != null and int(w["own"]) == int(x["id"]):
				own.append(w)
		own.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))
		var sst: Array = []
		var smod: Array = []
		for w in own:
			sst.append(w["st"])
			smod.append(w.get("mod"))
		o.sst = sst
		o.smod = smod
		o.keep = locker_of(s, x, lk_taken) if locker else ([] if carry_on else kept_of(s, x))
	g.armory.keep_after(s, lk_taken)
	C.carry = []
	if locker:
		# v43: the shared inventory keeps the unequipped weapons no locker claimed: all of them with the Quartermaster,
		# else only those that came from the shared inventory (cy).
		for w in s.d["wpns"]:
			if w.get("own") == null and w.get("hold") == null and not lk_taken.has(int(w["id"])) and (carry_on or w.get(F_CY)):
				C.carry.append({"k": w["k"], "st": w["st"]})
		C.carry.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["st"]) > int(b["st"]) or (int(a["st"]) == int(b["st"]) and String(a["k"]) < String(b["k"])))
		C.carry = C.carry.slice(0, s.lv.armory)
	elif carry_on:
		for w in s.d["wpns"]:
			if w.get("own") == null:
				C.carry.append({"k": w["k"], "st": w["st"]})
		C.carry.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["st"]) > int(b["st"]) or (int(a["st"]) == int(b["st"]) and String(a["k"]) < String(b["k"])))
		C.carry = C.carry.slice(0, s.lv.armory)
	return {"lv0": lv0, "lk_taken": lk_taken}


func _aftermath_tail(s: BRaidState, r: Dictionary, sr: Variant, s_site: bool, s_lost: bool, grade: String, h0: int, held: bool, reached: bool,
		hq_raw: int, hq_dmg: int, hq0: int, cred_clean: int, left: int, kp: int, crew_stats: Array) -> void:
	var C := _c()
	var rt: Dictionary = C.rctx["route"]
	var taken_id: Variant = null
	if s_site and s_lost:
		var ts: Dictionary = C.site(String(sr["target"]))
		if not ts.is_empty() and String(ts["state"]) == "claimed":
			_take(ts, true)
			taken_id = ts["id"]
		elif bool(C.rctx.get("evacd", false)):
			taken_id = sr["target"]
	if sr == null and reached and lv("raidTakeBack") != 0:
		var cl: Array = (rt["sites"] as Array).filter(func(x: Dictionary) -> bool: return bool(x["claimed"]))
		if not cl.is_empty():
			var ts: Dictionary = C.site(String(cl[-1]["id"]))
			if not ts.is_empty() and String(ts["state"]) == "claimed":
				_take(ts, false)
				taken_id = ts["id"]
	var contested: Array = (s.d.get("contested", {}) as Dictionary).keys()
	var retaken_id: Variant = null
	var kept_why: String = ""
	var rbar: String = retake_bar(reached)
	if sr == null and rl("siteRetake") != 0 and not contested.is_empty() and rbar != "":
		kept_why = rbar
	if sr == null and rl("siteRetake") != 0 and not contested.is_empty() and rbar == "" and (1 if taken_id != null else 0) < rl("retakeMax"):
		var cl: Array = (rt["sites"] as Array).filter(func(x: Dictionary) -> bool: return bool(x["claimed"]) and not bool(x["source"]))
		var last_id: Variant = cl[-1]["id"] if not cl.is_empty() else null
		var cand: Array = cl.filter(func(x: Dictionary) -> bool:
			return contested.has(x["id"]) and x["id"] != last_id and not C.site(String(x["id"])).is_empty() and String(C.site(String(x["id"]))["state"]) == "claimed")
		cand.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["idx"]) < int(b["idx"]) or (int(a["idx"]) == int(b["idx"]) and String(a["id"]) < String(b["id"])))
		if not cand.is_empty():
			var ts: Dictionary = C.site(String(cand[0]["id"]))
			_take(ts, true)
			retaken_id = ts["id"]
			g.heat_add(-rl("retakeHeat"))
	g.armory.stock_back(s)
	var route_sites: Array = []
	for x in rt["sites"]:
		if bool(x["claimed"]):
			route_sites.append(x["id"])
	var ops_line: Array = []
	for o in s.d["ops"]:
		ops_line.append("%s L%d" % [o["cs"], int(o["lv"])])
	var rec: Dictionary = {"docks": (C.rstat.get("docks", []) as Array).duplicate(), "small": sr != null, "taken": taken_id if taken_id != null else retaken_id, "retaken": retaken_id, "keptWhy": kept_why,
		"retakeHeat": rl("retakeHeat") if retaken_id != null else 0, "contested": contested.duplicate(), "slotPicks": (C.rctx.get("slots", []) as Array).map(func(x: Dictionary) -> String: return "%s:%s" % [x["id"], x["kind"]]),
		"sourceId": rt.get("sourceId"), "routeSites": route_sites, "lanes": C.rctx["lanes"], "st": C.rctx["st"], "thr": C.rctx["thr"], "purge": C.rctx["purge"],
		"interlude": C.rctx["interlude"], "dist": C.rctx["name"], "tier": s.d["fight"], "doctrine": s.d["doctrine"], "heat": h0, "grade": grade,
		"killed": r["killed"], "leaked": r["leaked"], "front": r["front"], "core": r["core"], "coreMax": r["coreMax"], "rounds": r["rounds"],
		"crew": ops_line, "crewStats": crew_stats, "syn": (C.rstat["syn"] as Dictionary).keys(), "procs": (C.rstat["procs"] as Dictionary).duplicate(),
		"hq0": hq0, "hqDmg": hq_dmg, "hqRaw": hq_raw, "reached": reached, "hqCapped": hq_raw > hq_dmg, "hqAfter": C.hq_hp, "credClean": cred_clean,
		"left": left, "credKept": kp, "credNow": C.credits, "bring": C.bring, "dh": C.heat - h0, "heatAfter": C.heat,
		"recruit": grade != GRADE_OVERRUN or (lv("recruitAfterOverrun") != 0 and C.crew.size() < g.roster_cap()), "relics": [], "relicTaken": false}
	# v47 routes: the sites that fell on the way (rec.fell) and one record per stop (rec.stops; the last is this stop)
	var fell: Array = (C.rctx.get("fell", []) as Array) if route_on() else []
	rec["fell"] = fell.duplicate()
	# RB1: every site the raid cost us (stops that fell on the way, the final stop, the take-back, the retake), one id once
	var lost_ids: Array = fell.duplicate()
	for x in [rec["taken"], rec["retaken"]]:
		if x != null and not lost_ids.has(x):
			lost_ids.append(x)
	rec["sitesLost"] = lost_ids
	# RB1: the credits the whole raid brought home (all its stops' settles), not only the last stop's `credKept`
	rec["credKeptRaid"] = C.credits - _home0 if _home0 >= 0 else kp
	rec["credBefore"] = _home0 if _home0 >= 0 else C.credits - kp
	_home0 = -1
	rec["stops"] = null
	if route_on() and C.rctx.get("stops") is Array:
		var st: Array = (C.rctx.get("slog", []) as Array).duplicate(true)
		st.append({"id": sr["target"] if sr != null else null, "kind": sr["kind"] if sr != null else null, "ops": (s.d["ops"] as Array).size(), "lost": 1 if s_lost else 0,
			"round": r.get("rounds", 0), "killed": r.get("killed", 0), "leaked": r.get("leaked", 0), "units": r.get("units", 0), "hq": hq_dmg})
		for x in st:
			var cl: Array = _core_log.get(String(x["id"]), [int(r.get("core", 0)), int(r.get("coreMax", 0))])
			x["core"] = cl[0]
			x["coreMax"] = cl[1]
		rec["stops"] = st
	if held and lv("relicOffer") > 0:
		var pool: Array = []
		for k in g.cr.relic_order:
			if not C.kit.has(k):
				pool.append(k)
		for i in range(pool.size() - 1, 0, -1):
			var j: int = int(floor(C.orng.next_float() * (i + 1)))
			var t: Variant = pool[i]
			pool[i] = pool[j]
			pool[j] = t
		rec["relics"] = pool.slice(0, lv("relicOffer"))
	stn_after_raid()
	C.raids.append(rec)
	C.done.append({"st": C.rctx["st"], "name": C.rctx["name"], "grade": grade})
	C.after = rec
	C.rs = null
	C.rcfg = {}
	C.rev = null
	C.screen = BCampaignState.SCREEN_AFTER


## Page `stnAfterRaid(C)`: the pins and counters reset, every operative may regroup for free, an operative whose site
## the raid took falls back to HQ.
func stn_after_raid() -> void:
	var C := _c()
	if not g.stationing():
		return
	g.stn()
	C.stn_last = -1
	C.stn_paid = 0
	C.stn_launches = {}
	var rg: Array[int] = []
	for o in C.crew:
		rg.append(o.id)
	C.stn_regroup = rg
	stn_fallback()


## Page `stnFallback(C)` (v47): an operative whose site is no longer claimed falls back to HQ alive.
func stn_fallback() -> void:
	var C := _c()
	if not g.stationing():
		return
	g.stn()
	for o in C.crew:
		var at: String = C.station_of(o.id)
		if at != BCampaignState.HQ:
			var st: Dictionary = C.site(at)
			var held: bool = not st.is_empty() and (String(st["state"]) == "claimed" \
				or (String(st["state"]) == "taken" and C.doc_on(BCellDoctrine.PID_SCORCHED)))  # SY29 (G2): SCORCHED EARTH keeps a cell on a disabled site
			if not held:
				C.stn_at[o.id] = BCampaignState.HQ
				C.stn_n["fallback"] = int(C.stn_n["fallback"]) + 1


## The aftermath screen: `relic:ID|skip`, `continue` (page afterDone).
func after_move(a: String, b: String) -> Dictionary:
	var C := _c()
	var r: Dictionary = C.after
	if a == "continue":
		return after_done()
	if a == "relic":
		if bool(r["relicTaken"]) or (r["relics"] as Array).is_empty():
			return g._no(WHY_RELIC, {"rule": "none_offered" if (r["relics"] as Array).is_empty() else "taken"})
		if b != SKIP:
			if not (r["relics"] as Array).has(b):
				return g._no(BCampaignSession.WHY_NOT_OFFERED, {"relic": b})
			C.kit[b] = true
		r["relicTaken"] = true
		return g._ok()
	if a == "talent":
		return after_talent(b)
	return g._no(BCampaignSession.WHY_UNKNOWN, {"move": a})


## SY17 (page `sheetFullOn`): the campaign lever sheetFull, live only with stickerFixed (a legacy golden pins both at 0).
func sheet_full_on() -> int:
	return TalentWheel.sheet_full_of(g.cc)


## Page after `talent:OPID@I`(AM.pickTalent on a stand-in raid of the crew): a talent offer left from the raid.
func after_talent(b: String) -> Dictionary:
	var C := _c()
	var xy: PackedStringArray = b.split("@")
	var skip: bool = xy.size() == 2 and xy[1] == "skip"
	if (xy.size() != 2 and xy.size() != 3) or not xy[0].is_valid_int() or (not xy[1].is_valid_int() and not skip):
		return g._no(WHY_TALENT, {"rule": "syntax"})
	var o: BOperativeState = C.op(int(xy[0]))
	if o == null:
		return g._no(BCampaignSession.WHY_NO_OP, {"op": int(xy[0])})
	var s := BRaidState.new()
	s.lv = g.RK.cfg
	s.gap1129 = g.cc.gap1129
	s.sheet_full = sheet_full_on()
	s.sticker_fixed = g.cc.sticker_fixed
	s.tag_hooks = g.cc.tag_hooks
	s.tag_reads2 = g.cc.tag_reads2
	s.d = {"ops": [op_record(o)], "wpns": [], "noTraits": false, "tOnly": null, "result": null}
	var r: Dictionary
	if skip:  # SY17: the sheet of a full ring is discarded
		r = RaidPlan.skip_talent(s, g.RK, o.id, false)
	else:
		r = RaidPlan.pick_talent(s, g.RK, o.id, int(xy[1]), false, xy[2] if xy.size() > 2 else "")
	if not bool(r["ok"]):
		return r
	var x: Dictionary = s.d["ops"][0]
	o.tal = PackedStringArray(x["tal"])
	o.traits = PackedStringArray(x["traits"])
	o.offers = x["offers"]
	if x.get("wheel") is Dictionary:
		o.wheel = x["wheel"]
	return g._ok()


## Page `afterDone(C)`: HQ integrity 0 loses the campaign; else back to the street (an interlude) or the city, and a
## queued raid starts.
func after_done() -> Dictionary:
	var C := _c()
	if C.hq_hp <= 0:
		C.result = "lost"
		C.end_kind = "hq"
		C.screen = BCampaignState.SCREEN_END
		return g._ok()
	var ctx: Dictionary = C.rctx
	C.rctx = {}
	if ctx.has("retry") and int(C.boss_retry.get("heat0", -1)) >= 0:  # SY34 (page afterDone): the Heat goes back, one more retry raid survived
		C.heat = int(C.boss_retry["heat0"])
		C.boss_retry["heat0"] = -1
		C.boss_retry["held"] = int(C.boss_retry.get("held", 0)) + 1
	if bool(ctx.get("interlude", false)) and C.street != null:
		C.offer = null
		C.screen = BCampaignState.SCREEN_NETRUN
	else:
		g.to_city(false)
	g.maybe_raid()
	return g._ok()


## The aftermath digest (data/golden/README "Raid digest", replay_golden.js afterDigest).
func after_digest() -> Dictionary:
	var C := _c()
	var a: Dictionary = C.after
	var pool: Variant = null
	if C.rcand_on:
		pool = []
		for o in C.rcand:
			pool.append(o.cls)
	var d: Dictionary = g.digest()
	d.erase("last")
	return {"screen": C.screen, "aftermath": {"grade": a["grade"], "tier": a["tier"], "doctrine": a["doctrine"], "rounds": a["rounds"], "reached": a["reached"],
		"killed": a["killed"], "leaked": a["leaked"], "front": a["front"], "core": a["core"], "core_max": a["coreMax"], "heat_before": a["heat"],
		"heat_delta": a["dh"], "heat_after": a["heatAfter"], "hq_before": a["hq0"], "hq_damage": a["hqDmg"], "hq_raw": a["hqRaw"], "hq_capped": a["hqCapped"],
		"hq_after": a["hqAfter"], "taken_back": a["taken"] if a["taken"] != null and a["retaken"] == null else null, "retaken": a["retaken"],
		"retake_blocked_why": a["keptWhy"], "retake_heat": a["retakeHeat"], "contested": a["contested"], "route_sites": a["routeSites"],
		"route_fell": a.get("fell", []), "route_stops": a.get("stops"),
		"credits_clean": a["credClean"], "credits_kept": a["credKept"], "credits_now": a["credNow"], "recruit_offered": a["recruit"],
		"relics_offered": a["relics"], "relic_taken": a["relicTaken"], "crew": a["crew"], "crew_stats": a["crewStats"], "syn": a["syn"], "procs": a["procs"]},
		"campaign": d, "recruit_pool": pool}
