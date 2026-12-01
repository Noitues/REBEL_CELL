class_name RaidSiteBuilder
extends RefCounted
## The raid side of a v38 site raid (prototype siteRaidRoute / siteRosterOf / smallTrim / smallHp / stnAutoPlace /
## smallEvacEnd and makeRaid's unit health; raids PROVISIONAL). Pure functions of a plain campaign-state snapshot:
## `{heat, st, purge, raidNo, away, city: {nCh, ourRow, sites: [{id, col, row, state, claimedAt}]}, launches: {site: n},
## at: {op id: site | "HQ"}, crew: [{id, cs}]}` and the campaign levers. When the raid fires (thresholds, the street
## wait, the PURGE recall) and its aftermath are the campaign's (slice S7).
##
## The fight is small and built from the streets around the target: a cross of lanes `siteRaidRadius` long meeting at
## the target's cell, a one-cell core behind it on the side of the first neighbor that is ours (west first), a lane from
## each side whose neighbor is not ours (or one from the nearest corp-held site), padded by `siteRaidPad`. Defenders: the
## target's operative and supporters stationed at claimed neighbors (each on its own side). Waves are cut to
## `siteRaidWavePct<tier>` percent, unit health scaled by `siteRaidHp<tier>`. Outcome facts: the site is lost or held;
## the operative and our HQ are never at stake.

const SIDES: Array[String] = ["W", "E", "N", "S"]
const STEP: Dictionary = {"W": Vector2i(-1, 0), "E": Vector2i(1, 0), "N": Vector2i(0, -1), "S": Vector2i(0, 1)}
## The core's side: the first neighbor that is ours in this order (west first).
const CORE_ORDER: Array[String] = ["W", "N", "S", "E"]
## The HQ raid's lane sides, in the order they are taken; the far-lane fallback order.
const HQ_LANE_ORDER: Array[String] = ["E", "N", "S"]
const ALT_ORDER: Array[String] = ["E", "N", "S", "W"]
const SIDE_WORD: Dictionary = {"W": "west", "E": "east", "N": "north", "S": "south"}
## The city's ids and states the builder reads (the city grid: our HQ west of column 1, the Corp HQ east of the last
## tier).
const HQ_ID := "HQ"
const OUR_HQ := "OUR HQ"
const OUR_HQ_COL: int = 0
const CLAIMED := "claimed"
const STATION_HQ := "HQ"
const T1_STREETS := "the T1 streets"
const THE_CORP := "the corp"
## Fewest cells a lane runs; the core is one cell behind the target.
const MIN_RADIUS: int = 3
const MAX_HQ_LANES: int = 3
## The place of the target along its route (the route's single site).
const TARGET_F: float = 0.9
const WHY_LAUNCHES := "launches"
const WHY_LATEST := "latest"
const WHY_HQ := "hq"
const OUTCOME_LOST := "lost"
## Heat tiers of the per-tier levers.
const TIERS: Array[int] = [25, 50, 75]
## v47: the Heat 100 tier of the site raid levers (routeRule 1).
const TIER_100: int = 100


## The address of the next site raid: the claimed site with the most netruns launched from it since the last raid
## (ties: the smaller id), else the most recently claimed site, else our HQ. {id, why, n}.
static func target(snap: Dictionary) -> Dictionary:
	var launches: Dictionary = snap.get("launches", {})
	var ids: Array = launches.keys()
	IdSort.sort_ids(ids)
	var best: Variant = null
	for id in ids:
		var s: Variant = site_of(snap, String(id))
		if s == null or String(s["state"]) != CLAIMED:
			continue
		var n: int = int(launches[id])
		if best == null or n > int(best["n"]):
			best = {"id": String(id), "why": WHY_LAUNCHES, "n": n}
	if best != null:
		return best
	var late: Variant = null
	for s in snap["city"]["sites"]:
		if String(s["id"]) == HQ_ID or String(s["state"]) != CLAIMED:
			continue
		var kk: int = int(s.get("claimedAt", 0))
		if late == null or kk > int(late["k"]) or (kk == int(late["k"]) and String(s["id"]) < String(late["id"])):
			late = {"id": String(s["id"]), "k": kk}
	if late != null:
		return {"id": late["id"], "why": WHY_LATEST, "n": 0}
	return {"id": HQ_ID, "why": WHY_HQ, "n": 0}


static func site_of(snap: Dictionary, id: String) -> Variant:
	for s in snap["city"]["sites"]:
		if String(s["id"]) == id:
			return s
	return null


static func _corp_col(snap: Dictionary) -> int:
	var hq: Variant = site_of(snap, HQ_ID)
	return int(hq["col"]) if hq != null else -1


## The neighbor of site `t` on `side`: {id, ours} (our HQ west of tier 1, the Corp HQ east of the last tier), null
## off the grid.
static func neighbor(snap: Dictionary, t: Dictionary, side: String) -> Variant:
	var d: Vector2i = STEP[side]
	var c: int = int(t["col"]) + d.x
	var r: int = int(t["row"]) + d.y
	if c == OUR_HQ_COL:
		return {"id": OUR_HQ, "ours": true} if d.y == 0 else null
	if c == _corp_col(snap):
		return {"id": HQ_ID, "ours": false} if d.y == 0 else null
	if r < 0 or r >= int(snap["city"]["nCh"]):
		return null
	for q in snap["city"]["sites"]:
		if String(q["id"]) != HQ_ID and int(q["col"]) == c and int(q["row"]) == r:
			return {"id": String(q["id"]), "ours": String(q["state"]) == CLAIMED}
	return null


## Sites next to `st` (a chain step or the next chain at the same tier; the last tier also neighbors the Corp HQ).
static func neighbor_ids(snap: Dictionary, st: String) -> Array:
	var out: Array = []
	if st == STATION_HQ:
		for s in snap["city"]["sites"]:
			if int(s["col"]) == OUR_HQ_COL + 1:
				out.append(String(s["id"]))
		return out
	var a: Variant = site_of(snap, st)
	if a == null or String(a["id"]) == HQ_ID:
		return out
	for s in snap["city"]["sites"]:
		if String(s["id"]) == HQ_ID:
			continue
		var dc: int = absi(int(s["col"]) - int(a["col"]))
		var dr: int = absi(int(s["row"]) - int(a["row"]))
		if (dc == 1 and dr == 0) or (dc == 0 and dr == 1):
			out.append(String(s["id"]))
	if int(a["col"]) == _corp_col(snap) - 1:
		out.append(HQ_ID)
	return out


## Who fights the site raid on `tid` and where (page siteRosterOf): {where: {op id: {kind, ...}}, fight: [op id]}.
## The target's operative fights at the site; with siteRaidSupport an operative stationed at a claimed neighbor
## supports from its side; the rest sit out (`out`), the operative away is `away`. `where` is keyed by the op id as a
## string (the page's object keys).
static func roster(snap: Dictionary, tid: String, cc: BCampaignConfigData) -> Dictionary:
	var hq: bool = tid == HQ_ID
	var t: Variant = null if hq else site_of(snap, tid)
	var where: Dictionary = {}
	var fight: Array = []
	var crew: Array = (snap["crew"] as Array).duplicate()
	crew.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))
	var at: Dictionary = snap.get("at", {})
	for o in crew:
		var id: int = int(o["id"])
		var key: String = str(id)
		if snap.get("away") != null and String(o["cs"]) == String(snap["away"]):
			where[key] = {"kind": "away"}
			continue
		var st: String = String(at.get(str(id), at.get(id, STATION_HQ)))
		if hq:
			if st == STATION_HQ:
				where[key] = {"kind": "hq"}
				fight.append(id)
			else:
				where[key] = {"kind": "out", "at": st}
			continue
		if st == tid:
			where[key] = {"kind": "site", "site": tid, "role": "target"}
			fight.append(id)
			continue
		# v47 (routeSupOnce): a supporter who fought at a fallen stop of this raid does not support again (`supUsed`)
		if cc.site_raid_support != 0 and st != STATION_HQ and neighbor_ids(snap, tid).has(st) and not _used(snap, id):
			var q: Variant = site_of(snap, st)
			if q != null and String(q["state"]) == CLAIMED:
				var dc: int = int(q["col"]) - int(t["col"])
				var dr: int = int(q["row"]) - int(t["row"])
				var side: String = "W" if dc < 0 else "E" if dc > 0 else "N" if dr < 0 else "S"
				where[key] = {"kind": "support", "site": tid, "from": st, "side": side}
				fight.append(id)
				continue
		where[key] = {"kind": "out", "at": st}
	return {"where": where, "fight": fight}


static func _used(snap: Dictionary, id: int) -> bool:
	for x in snap.get("supUsed", []):
		if int(x) == id:
			return true
	return false


## The small fight's route (page siteRaidRoute): {layout, sr, lanes, names, sites} — the layout is a plain layout
## object (W, H, hq, paths, sites), `sr` the facts (kind, target, why, n, core, lanes [{side, from, far}], neighbors).
## `tov` (v47 routes, page siteRaidRoute's target override): a later stop's target {id, why "route", n 0}; {} = the
## raid's own target.
static func route(snap: Dictionary, cc: BCampaignConfigData, tov: Dictionary = {}) -> Dictionary:
	var T: Dictionary = tov if not tov.is_empty() else target(snap)
	var hq: bool = String(T["id"]) == HQ_ID
	var t: Variant = null if hq else site_of(snap, String(T["id"]))
	var core: String = "W"
	var lanes: Array = []
	var nb: Dictionary = {}
	if hq:
		var n: int = maxi(1, mini(MAX_HQ_LANES, cc.site_raid_hq_lanes))
		var pick: Array = HQ_LANE_ORDER.slice(0, n)
		for sd in SIDES:
			if pick.has(sd):
				lanes.append(sd)
		for sd in lanes:
			nb[sd] = {"id": T1_STREETS, "ours": false}
	else:
		for sd in SIDES:
			nb[sd] = neighbor(snap, t, sd)
		core = "W"
		for sd in CORE_ORDER:
			if nb[sd] != null and bool(nb[sd]["ours"]):
				core = sd
				break
		for sd in SIDES:
			if sd != core and nb[sd] != null and not bool(nb[sd]["ours"]):
				lanes.append(sd)
		if lanes.is_empty():
			var best: Variant = null
			for q in snap["city"]["sites"]:
				if String(q["state"]) == CLAIMED:
					continue
				var dc: int = int(q["col"]) - int(t["col"])
				var dr: int = int(q["row"]) - int(t["row"])
				var dd: int = absi(dc) + absi(dr)
				if dd == 0:
					continue
				if best == null or dd < int(best["d"]) or (dd == int(best["d"]) and String(q["id"]) < String(best["id"])):
					best = {"id": String(q["id"]), "d": dd, "dc": dc, "dr": dr}
			var ax: String = "E"
			if best != null:
				if absi(int(best["dc"])) >= absi(int(best["dr"])):
					ax = "E" if int(best["dc"]) >= 0 else "W"
				else:
					ax = "S" if int(best["dr"]) > 0 else "N"
			var alt: Array = []
			for sd in ALT_ORDER:
				if sd != core:
					alt.append(sd)
			var sd2: String = ax if alt.has(ax) else String(alt[0])
			lanes = [sd2]
			nb[sd2] = {"id": best["id"] if best != null else THE_CORP, "ours": false, "far": true}
	var A: int = maxi(MIN_RADIUS, cc.site_raid_radius)
	var P: int = maxi(1, cc.site_raid_pad)
	var h0: Vector2i = STEP[core]
	var raw_paths: Array = []
	for sd in lanes:
		var d: Vector2i = STEP[sd]
		var cs: Array = []
		var kk: int = A
		while kk >= 1:
			cs.append(Vector2i(d.x * kk, d.y * kk))
			kk -= 1
		cs.append(Vector2i.ZERO)
		cs.append(h0)
		raw_paths.append(cs)
	var mn := Vector2i.ZERO
	var mx := Vector2i.ZERO
	for cs in raw_paths:
		for c in cs:
			mn = Vector2i(mini(mn.x, c.x), mini(mn.y, c.y))
			mx = Vector2i(maxi(mx.x, c.x), maxi(mx.y, c.y))
	var off := Vector2i(P - mn.x, P - mn.y)
	var paths: Array = []
	var names: Array = []
	for i in raw_paths.size():
		var cells: Array = []
		for c in raw_paths[i]:
			cells.append([c.x + off.x, c.y + off.y])
		var nm: String = _lane_name(nb, String(lanes[i]))
		paths.append({"name": nm, "cells": cells})
	var layout: Dictionary = {"id": "siteraid", "name": "Site raid", "note": "the streets around " + ("our HQ" if hq else String(T["id"])),
		"W": mx.x - mn.x + 1 + 2 * P, "H": mx.y - mn.y + 1 + 2 * P, "hq": [h0.x + off.x, h0.y + off.y], "paths": paths,
		"sites": [] if hq else [[off.x, off.y]], "noBuild": [], "spur": []}
	var sr_lanes: Array = []
	for sd in lanes:
		sr_lanes.append({"side": sd, "from": nb[sd]["id"] if nb.get(sd) != null else null, "far": nb.get(sd) != null and bool(nb[sd].get("far", false))})
	var nbt: Dictionary = {}
	for sd in SIDES:
		if nb.get(sd) != null:
			nbt[sd] = String(nb[sd]["id"]) + ("*" if bool(nb[sd]["ours"]) else "")
	var sr: Dictionary = {"small": true, "kind": "hq" if hq else "site", "target": T["id"], "why": T["why"], "n": int(T.get("n", 0)),
		"core": core, "lanes": sr_lanes, "neighbors": nbt}
	for p in paths:
		names.append(p["name"])
	var sites: Array = [] if hq else [{"id": T["id"], "idx": 0, "node": 1, "f": TARGET_F, "claimed": true, "source": false}]
	return {"layout": layout, "sr": sr, "lanes": lanes.size(), "names": [OUR_HQ if hq else String(T["id"])], "streets": names, "sites": sites}


static func _lane_name(nb: Dictionary, sd: String) -> String:
	var n: Variant = nb.get(sd)
	if n != null and n.get("id") != null and String(n["id"]) != T1_STREETS and String(n["id"]) != THE_CORP:
		return "from " + String(n["id"])
	return "from the " + String(SIDE_WORD.get(sd, "?"))


## V58b (page SHOLD / lvg): the six corp-side numbers siteShield moved read their v57 value while siteShield is 0 (the
## gap1129 0 values, v56, are set by the legacy table and win, as the page's GAPOLD does). Keys are the config fields.
const SHIELD_OFF: Dictionary = {"site_raid_hp50": 110, "site_raid_wave_pct50": 74, "site_raid_hp75": 120, "site_raid_wave_pct75": 80,
	"site_raid_hp100": 180, "site_raid_rounds100": 0}


## A site raid number (page lvg): the config's, or its v57 value under siteShield 0 (at gap1129 1).
static func site_num(cc: BCampaignConfigData, field: String) -> int:
	if cc.site_shield == 0 and cc.gap1129 != 0 and SHIELD_OFF.has(field):
		return int(SHIELD_OFF[field])
	return int(cc.get(field))


## The Heat tier of the per-tier levers (25 / 50 / 75).
static func tier(heat: int, cc: BCampaignConfigData) -> int:
	return TIERS[2] if heat >= cc.heat_raid3 else TIERS[1] if heat >= cc.heat_raid2 else TIERS[0]


## The Heat tier of the site raid's own levers (page srTier): v47 routeRule 1 adds the Heat 100 tier (the fourth raid of
## the 25 / 50 / 75 family, siteRaidWavePct100 / siteRaidHp100), else as `tier`. `rr` = the campaign's routeRule
## (-1 = the config's; the campaign passes its own lever).
static func small_tier(heat: int, cc: BCampaignConfigData, rr: int = -1) -> int:
	return TIER_100 if (cc.route_rule if rr < 0 else rr) != 0 and heat >= cc.heat_purge else tier(heat, cc)


## The raid levers of a site raid (page smallLv): rounds, core, income. v47 (routeRule 1): the Heat 100 raid plays
## siteRaidRounds100 rounds when that is set (0 = siteRaidRounds).
static func levers(cc: BCampaignConfigData, raid_cfg: BRaidConfigData, heat: int = 0, rr: int = -1) -> Dictionary:
	var r100: int = site_num(cc, "site_raid_rounds100")
	var rounds: int = r100 if (cc.route_rule if rr < 0 else rr) != 0 and heat >= cc.heat_purge and r100 > 0 else cc.site_raid_rounds
	return {"ROUNDS": rounds, "CORE": cc.site_raid_core, "INCOME": maxi(0, ProtoNum.js_round(float(raid_cfg.income) * cc.site_raid_income_pct / 100.0))}


## Waves cut to `pct` percent (page smallTrim): k = round(n * pct / 100) units of each wave, evenly picked.
static func trim(waves: Array, pct: int) -> Array:
	var out: Array = []
	for w in waves:
		var n: int = (w as Array).size()
		var k: int = maxi(1, ProtoNum.js_round(float(n * pct) / 100.0))
		if k >= n:
			out.append(w)
			continue
		var o: Array = []
		for i in k:
			o.append(w[floori(float(i * n) / k)])
		out.append(o)
	return out


static func wave_pct(heat: int, cc: BCampaignConfigData, rr: int = -1) -> int:
	return site_num(cc, "site_raid_wave_pct%d" % small_tier(heat, cc, rr))


## SY15 (page mixTier): the Heat tier of the corp unit mix: 100 from heatPurge, 75 from heatRaid3, 50 from heatRaid2, else 25
## (no routeRule test, unlike small_tier).
static func mix_tier(heat: int, cc: BCampaignConfigData) -> int:
	return TIER_100 if heat >= cc.heat_purge else 75 if heat >= cc.heat_raid3 else 50 if heat >= cc.heat_raid2 else 25


## SY15 (page mixApply, v58-3): the corp unit mix of a site raid, after the wave cut and before the unit health. With
## mixRule 1 the raid seed picks set (raidSeed >>> 4) % n of the Heat tier (no rng stream) and unit i of every wave takes
## type set[i % set.size()]; every other unit field is kept. soloSplit (tier >= 50, lanes > 1): unit i also goes to lane
## 1 + i % lanes. `raid_seed` = the page's raidSeed(C) (the campaign raid's, not the stop seed).
static func mix_apply(s: BRaidState, k: RaidContent, raid_seed: int, heat: int, cc: BCampaignConfigData) -> void:
	if cc.mix_rule == 0:
		return
	var tier: int = mix_tier(heat, cc)
	var sets: Array = k.mix_sets.get(tier, [])
	if sets.is_empty():
		push_error("RaidSiteBuilder: no corp unit mix set for Heat tier %d" % tier)
		return
	var si: int = (ProtoNum.to_uint32(raid_seed) >> 4) % sets.size()
	var set: Array = sets[si]
	if cc.behavior_rule != 0 and (k.mix_sets_c5.get(tier, {}) as Dictionary).has(si):  # SY23 (C5, page RAID_MIX_C5): one new unit in place of one old one
		set = (k.mix_sets_c5[tier] as Dictionary)[si]
	for w in s.d["waves"]:
		for i in (w as Array).size():
			w[i]["k"] = String(set[i % set.size()])
	if cc.solo_split != 0 and tier >= 50 and int(s.d["lanes"]) > 1:
		for w in s.d["waves"]:
			for i in (w as Array).size():
				w[i]["lane"] = 1 + (i % int(s.d["lanes"]))


## Unit health percent of a raid (page makeRaid after newState): street tier, Heat curve, the Heat 75 step, the PURGE,
## the Heat tier's raidHp, then the site raid's siteRaidHp when `small`.
static func hp_pct(base: int, snap: Dictionary, small: bool, cc: BCampaignConfigData) -> int:
	var heat: int = int(snap["heat"])
	var hp: int = base
	if cc.dist_hp_pct != 0:
		hp = ProtoNum.js_round(hp * (1.0 + float(cc.dist_hp_pct * (int(snap["st"]) - 1)) / 100.0))
	hp = maxi(1, ProtoNum.js_round(float(hp * (100 + heat_pct(heat, cc))) / 100.0))
	if heat >= cc.heat_raid3:
		hp = ProtoNum.js_round(float(hp * (100 + cc.heat75_pct)) / 100.0)
	if bool(snap.get("purge", false)):
		hp = ProtoNum.js_round(float(hp * (100 + cc.purge_pct)) / 100.0)
	var t: int = 100 if heat >= cc.heat_purge else tier(heat, cc)
	hp = maxi(1, ProtoNum.js_round(float(hp * int(cc.get("raid_hp%d" % t))) / 100.0))
	if small:
		hp = maxi(1, ProtoNum.js_round(float(hp * site_num(cc, "site_raid_hp%d" % small_tier(heat, cc, int(snap.get("routeRule", -1))))) / 100.0))
	return hp


## The Heat raid-strength curve (page heatPctOf): heatRaidPct0..5 at every heatUnit, steps capped at heatStepMax,
## linear between.
static func heat_pct(h: int, cc: BCampaignConfigData) -> int:
	var x: float = clampf(float(h) / cc.heat_unit, 0.0, 5.0)
	var T: Array = [cc.heat_raid_pct0]
	for i in range(1, 6):
		var d: int = int(cc.get("heat_raid_pct%d" % i)) - int(cc.get("heat_raid_pct%d" % (i - 1)))
		T.append(int(T[i - 1]) + maxi(-cc.heat_step_max, mini(cc.heat_step_max, d)))
	var i0: int = floori(x)
	var f: float = x - i0
	if i0 >= 5:
		return ProtoNum.js_round(float(T[5]))
	return ProtoNum.js_round(float(T[i0]) + float(int(T[i0 + 1]) - int(T[i0])) * f)


## Places every stationed operative without a cell on the open cell nearest its anchor (page stnAutoPlace): its site
## within stnSpread (a supporter within stnSupSpread of the target), or our HQ within stnHqSpread; ties by cell.
## A docking raid (v40) fixes every operative on its beacon instead (RaidDock.beacons).
static func auto_place(s: BRaidState, k: RaidContent) -> void:
	if RaidDock.on(s):
		RaidDock.beacons(s, k)
		return
	var g: RaidGrid = s.grid
	for o in s.d["ops"]:
		if not o.get("stn") is Dictionary or o.get("spot") != null:
			continue
		var a: int = g.hq
		var stn: Dictionary = o["stn"]
		if String(stn.get("kind", "")) in [RaidPlacement.STN_SITE, RaidPlacement.STN_SUPPORT]:
			for q in g.sites:
				if String(q["id"]) == String(stn.get("site", "")):
					a = int(q["cell"])
					break
		var cand: Array = []
		for c in g.spot_cells:
			if RaidPlacement.why_place(s, k, int(o["id"]), c) == null:
				cand.append(c)
		cand.sort_custom(func(p: int, q: int) -> bool: return g.cheb(p, a) < g.cheb(q, a) or (g.cheb(p, a) == g.cheb(q, a) and p < q))
		if not cand.is_empty():
			o["spot"] = cand[0]
			o["last"] = cand[0]


## The raid side of a site raid after newState (page makeRaid for a site raid): auto-place, the wave cut, unit health.
static func apply(s: BRaidState, k: RaidContent, snap: Dictionary, cc: BCampaignConfigData) -> void:
	auto_place(s, k)
	s.d["waves"] = trim(s.d["waves"], wave_pct(int(snap["heat"]), cc, int(snap.get("routeRule", -1))))
	mix_apply(s, k, int(snap.get("raidSeed", 0)), int(snap["heat"]), cc)
	s.d["hpPct"] = hp_pct(int(s.d["hpPct"]), snap, true, cc)


## Evacuating the target's operative ends the raid at once (page smallEvacEnd): no fight, no credits, the site lost.
static func evac_end(s: BRaidState) -> Dictionary:
	var units: int = 0
	for w in s.d["waves"]:
		for x in w:
			units += 0 if bool(x["cut"]) else 1
	s.d["credits"] = 0
	var res: Dictionary = {"outcome": OUTCOME_LOST, "units": units, "killed": 0, "leaked": 0, "leakK": {}, "kept": 0, "front": 0,
		"core": s.d["core"], "coreMax": s.lv.core, "rounds": 0, "fight": s.d["fight"], "seed": s.d["seed"], "doctrine": s.d["doctrine"]}
	s.d["result"] = res
	return res


## The site raid's outcome facts (page siteLostNow): the site is lost when the core fell or the front reached the
## target while nothing guarded it. The operative is never at stake; our HQ only in the raid on our HQ (kind "hq",
## no claimed site: HQ damage as in a road raid, if the corp reaches it).
static func outcome(s: BRaidState, sr: Dictionary) -> Dictionary:
	var r: Variant = s.d.get("result")
	var lost: bool = false
	if r is Dictionary:
		lost = String(r.get("outcome", "")) == OUTCOME_LOST or (String(sr.get("kind", "")) == "site" and bool((s.d.get("contested", {}) as Dictionary).get(String(sr["target"]), false)))
	return {"target": sr.get("target"), "kind": sr.get("kind"), "over": r is Dictionary, "site_lost": lost and String(sr.get("kind", "")) == "site", "hq_at_stake": String(sr.get("kind", "")) == "hq", "operative_at_stake": false}


## Whether the raid reached our HQ (page `reached`): the core took damage.
static func reached(result: Dictionary) -> bool:
	return int(result["core"]) < int(result["coreMax"])


## The flat HQ damage a raid's result asks for (page hqRaw, PORT_SPEC 7.4): the fight tier's hqHit when the raid
## reached the HQ (one unit or ten), nothing when held, never in a site raid (`kind` "site"). The campaign applies it
## (slice S7), capped by `hq_cap`.
## v47 (routeRule 1, routeHqPerUnit 1): the HQ stop of a route (`kind` "hq") costs routeHqDmg per unit that reached our
## HQ (at least one).
## `route` = the campaign's {rule, per_unit, dmg} (routeRule, routeHqPerUnit, routeHqDmg; {} = the config's).
static func hq_hit_raw(result: Dictionary, kind: String, fight: String, cc: BCampaignConfigData, route: Dictionary = {}) -> int:
	if not reached(result) or kind == "site":
		return 0
	if kind == "hq" and int(route.get("rule", cc.route_rule)) != 0 and int(route.get("per_unit", cc.route_hq_per_unit)) != 0:
		return int(route.get("dmg", cc.route_hq_dmg)) * maxi(1, int(result["leaked"]))
	return cc.hq_hit_hard if fight == "hard" else cc.hq_hit_med if fight == "medium" else cc.hq_hit_easy


## One raid's HQ damage cap (page hqCapOf): hqRaidCapPct percent of the HQ's max (at least 1), off at 0 or 100.
static func hq_cap(hq_max: int, cc: BCampaignConfigData) -> int:
	if cc.hq_raid_cap_pct > 0 and cc.hq_raid_cap_pct < 100:
		return maxi(1, floori(float(hq_max * cc.hq_raid_cap_pct) / 100.0 + 1e-9))
	return hq_max
