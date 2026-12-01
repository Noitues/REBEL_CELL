class_name RaidRoute
extends RefCounted
## Prototype v47 raid routes (designer 2026-11-16, campaign lever routeRule; 0 = v46 exactly; ENGINE_ORDER section J =
## the prototype's section I; raids PROVISIONAL in numbers): every raid has its target site (chosen as in v46), then the
## claimed sites on the street path from it to our HQ, then our HQ. Stop 1 is the v46 site raid; a stop that holds ends
## the raid; a stop that falls sends the surviving corp units (plus routeLeakCarry percent of the units that breached its
## core in the falling round) and the waves not yet played on to the next stop. Pure functions on the plain campaign
## snapshot (BCampaignRaid.snapshot) and the raid state; the campaign side (BCampaignRaid) calls them.
##
## Golden mode (no real city): the page's path rule (`routePath`): from the target step west or toward our HQ's row (the
## two steps that shorten the way), the lower site id wins a tie, a site beats the Border Rd (column 0, no id); only
## claimed sites are listed. City mode (RC1): the real street walk between the target's door and our HQ's door; a
## claimed site is passed when its door lies within `route_pass_lots` (Chebyshev lots) of the walk, in walk order (ties
## by id). Both: routeMaxStops counts the target, the stops nearest HQ are kept, and the route ends at "HQ".

const HQ := "HQ"
const CLAIMED := "claimed"
## The page's step cap of routePath (a 40-step walk is far longer than any city grid).
const PATH_STEPS_MAX: int = 40
## The page's routeSeed constant (Math.imul(stopIdx, 0x9E3779B1)).
const STOP_SEED_MUL: int = 0x9E3779B1
const FALL_CORE := "core"
const FALL_CONTESTED := "contested"


## Page `routePath(C, tid)`: the claimed sites on the grid path from target `tid` to our HQ, in order from the target
## (target excluded). [] for "HQ" or an unknown site.
static func grid_path(snap: Dictionary, tid: String) -> Array:
	var t: Variant = RaidSiteBuilder.site_of(snap, tid)
	if t == null or tid == HQ:
		return []
	var o_r: int = int(snap["city"]["ourRow"])
	var c: int = int(t["col"])
	var r: int = int(t["row"])
	var out: Array = []
	var n: int = 0
	while not (c == 0 and r == o_r) and n < PATH_STEPS_MAX:
		n += 1
		var cand: Array[Vector2i] = []
		if c > 0:
			cand.append(Vector2i(c - 1, r))
		if r != o_r:
			cand.append(Vector2i(c, r + (1 if o_r > r else -1)))
		var pick: Vector2i = cand[0]
		if cand.size() == 2:
			var ia: Variant = _id_at(snap, cand[0])
			var ib: Variant = _id_at(snap, cand[1])
			# page sort: a site before no site; two sites by id; two empty cells keep their order (west first)
			if ia == null and ib != null:
				pick = cand[1]
			elif ia != null and ib != null and String(ib) < String(ia):
				pick = cand[1]
		c = pick.x
		r = pick.y
		var q: Variant = _id_at(snap, pick)
		if q != null and String(RaidSiteBuilder.site_of(snap, String(q))["state"]) == CLAIMED:
			out.append(q)
	return out


static func _id_at(snap: Dictionary, at: Vector2i) -> Variant:
	if at.x < 1:
		return null
	for s in snap["city"]["sites"]:
		if String(s["id"]) != HQ and int(s["col"]) == at.x and int(s["row"]) == at.y:
			return String(s["id"])
	return null


## City mode: the claimed sites (target excluded) whose door lies within `reach` lots of the real street walk from the
## target's door to our HQ's door, in walk order (the first walk lot within reach), ties by id.
static func city_path(city: BCityMap, snap: Dictionary, tid: String, reach: int) -> Array:
	if tid == HQ:
		return []
	var tp: Dictionary = city.site_place(tid)
	var home: Dictionary = city.place_at(0, int(snap["city"]["ourRow"]))
	if tp.is_empty() or home.is_empty():
		return []
	var walk: Array[Vector2i] = city.walk(int(tp["key"]), int(home["key"]))
	var ids: Array = []
	for s in snap["city"]["sites"]:
		if String(s["id"]) != tid and String(s["id"]) != HQ and String(s["state"]) == CLAIMED:
			ids.append(String(s["id"]))
	IdSort.sort_ids(ids)
	var hits: Array = []
	for id in ids:
		var pl: Dictionary = city.site_place(String(id))
		if pl.is_empty():
			continue
		var door: Vector2i = pl["door"]
		for i in walk.size():
			var l: Vector2i = walk[i]
			if maxi(absi(l.x - door.x), absi(l.y - door.y)) <= reach:
				hits.append({"id": id, "at": i})
				break
	hits.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["at"]) < int(b["at"]) or (int(a["at"]) == int(b["at"]) and IdSort.less(String(a["id"]), String(b["id"]))))
	return hits.map(func(h: Dictionary) -> String: return String(h["id"]))


## Page `routeStops(C, tid)`: [target, up to max_stops - 1 claimed sites of `via` (those nearest HQ), "HQ"]; ["HQ"]
## when the target is our HQ. max_stops 0 = no cap.
static func stops_of(tid: String, via: Array, max_stops: int) -> Array:
	if tid == HQ:
		return [HQ]
	var keep: Array = via.slice(maxi(0, via.size() - (max_stops - 1))) if max_stops > 0 else via.duplicate()
	return [tid] + keep + [HQ]


## The route in words: "B2 (FELL) > C1 > HQ" (page routeWords; `fell_word` is the view's word for a fallen stop).
static func words(stops: Array, fell: Array, fell_word: String) -> String:
	var parts: PackedStringArray = []
	for id in stops:
		parts.append(String(id) + (" (%s)" % fell_word if fell.has(id) else ""))
	return " > ".join(parts)


## Page `routeSeed(C)`: a later stop's raid state seed (shop rolls differ, the doctrine does not).
static func stop_seed(raid_seed: int, stop_idx: int) -> int:
	if stop_idx <= 0:
		return raid_seed
	return ProtoNum.to_int32(raid_seed ^ ProtoNum.imul(stop_idx, STOP_SEED_MUL))


## The index of the next stop after `idx` that can be fought (a later site that is still claimed, or "HQ"); -1 = none.
static func next_index(stops: Array, idx: int, snap: Dictionary) -> int:
	var ni: int = idx + 1
	while ni < stops.size() and String(stops[ni]) != HQ:
		var q: Variant = RaidSiteBuilder.site_of(snap, String(stops[ni]))
		if q != null and String(q["state"]) == CLAIMED:
			break
		ni += 1
	return ni if ni < stops.size() else -1


## V58b siteShield: the percent of the breachers that walk on from a fallen site: all of them (100) under siteShield 1
## (the sites are a shield: what they do not block goes on), else the routeLeakCarry share (v57).
static func leak_pct(site_shield: int, route_leak_carry: int) -> int:
	return 100 if site_shield != 0 else route_leak_carry


## V58b banner / preview: how many units go on if the stop falls: the units alive that are not flankers plus every unit
## of the waves not yet played (page `nU`). `waves_left` is `waves_left(s, round)`.
static func shield_units(s: BRaidState, K: RaidContent) -> int:
	var n: int = 0
	for u in s.d["corp"]:
		if not K.units[String(u["k"])].flank:
			n += 1
	return n + wave_units(waves_left(s, int(s.d["round"])))


## Page routeNext (a): the corp units that walk on from a fallen stop: every unit alive, then `leak_pct` percent of the
## units that breached the core in the falling round (lowest ids first; none after an evacuation). {k, hp, lane}.
static func carried_units(s: BRaidState, rev: Variant, leak_pct: int, evacd: bool) -> Array:
	var out: Array = []
	for u in s.d["corp"]:
		out.append({"k": u["k"], "hp": u["hp"], "lane": int(u["lane"]) if u.get("lane") != null and int(u["lane"]) != 0 else 1})
	if leak_pct > 0 and rev is Dictionary and not evacd:
		var br: Array = ((rev as Dictionary)["units"] as Array).filter(func(u: Dictionary) -> bool: return bool(u["breach"]))
		br.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))
		var m: int = ProtoNum.js_round(float(br.size() * leak_pct) / 100.0)
		for u in br.slice(0, m):
			out.append({"k": u["k"], "hp": maxi(1, int(u["hp0"])), "lane": int(u["path"]) + 1})
	return out


## The waves not yet played (page s.waves.slice(roundsPlayed)), copied.
static func waves_left(s: BRaidState, rounds_played: int) -> Array:
	return (s.d["waves"] as Array).slice(rounds_played).duplicate(true)


## Units in waves that are not cut.
static func wave_units(waves: Array) -> int:
	var n: int = 0
	for w in waves:
		for x in w:
			n += 0 if bool(x.get("cut", false)) else 1
	return n


## Page `applyCarry(C, s)`: a later stop's raid state starts with the carried units (health x carry_pct / 100, at least
## 1, at the start of their lane; the lane folded onto this stop's lanes) and the carried waves (each thinned to
## wave_pct percent, evenly picked; none left = one empty wave).
static func apply_carry(s: BRaidState, carry: Dictionary, carry_pct: int, wave_pct: int, K: RaidContent = null) -> void:
	var L2: int = maxi(1, int(s.d["lanes"]) if s.d.get("lanes") != null else 1)
	var corp: Array = []
	for u in carry["units"]:
		var ln: int = fold_lane(u.get("lane"), L2)
		var cu: Dictionary = {"id": s.d["uid"], "k": u["k"], "hp": maxi(1, ProtoNum.js_round(float(u["hp"]) * carry_pct / 100.0)), "pos": s.d["lf"][ln - 1], "lane": ln}
		if K != null and s.lv.r_shield != 0 and (K.units[String(u["k"])] as BUnitData).shield != "":
			# SY23 (C5, page applyCarry): a unit with a pool enters the next stop with it full
			var pool: int = RaidRoundResolver.shield_of(s, K, String(u["k"]))
			cu[RaidRoundResolver.K_SH] = pool
			cu[RaidRoundResolver.K_SHMAX] = pool
		corp.append(cu)
		s.d["uid"] = int(s.d["uid"]) + 1
	s.d["corp"] = corp
	var W: Array = []
	for w in carry["waves"]:
		var nw: Array = []
		for x in w:
			var y: Dictionary = (x as Dictionary).duplicate(true)
			y["lane"] = fold_lane(x.get("lane"), L2)
			nw.append(y)
		if wave_pct < 100:
			var n: int = nw.size()
			var k: int = maxi(1, ProtoNum.js_round(float(n * wave_pct) / 100.0))
			if n > 0 and k < n:
				var o: Array = []
				for i in k:
					o.append(nw[floori(float(i * n) / k)])
				nw = o
		W.append(nw)
	if W.is_empty():
		W = [[]]
	s.d["waves"] = W


## Page ln(x) = ((((x || 1) - 1) % L2) + L2) % L2 + 1: a lane folded onto L2 lanes.
static func fold_lane(lane: Variant, L2: int) -> int:
	var x: int = int(lane) if lane != null and int(lane) != 0 else 1
	return (((x - 1) % L2) + L2) % L2 + 1
