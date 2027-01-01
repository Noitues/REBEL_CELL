class_name RaidBPicture
extends RefCounted
## A raid as the board draws it (RaidBoardModel): its ground once, and a frame for each thing that happened, in the board's
## words. It reads the rules and changes nothing. Ask for a frame after every move: it says who did it from what is new.
## A frame looks ahead: make it on RaidB.beside(), off the main thread, when the picture must not stop.

const Phase := RaidBState.Phase
const Kind := RaidBUnit.Kind
const PHASES: Dictionary[Phase, String] = {Phase.CREW: "crew", Phase.PLAN: "plan", Phase.RUN: "run", Phase.STAY: "stay", Phase.DONE: "done"}
const KINDS: Array[String] = ["street", "avenue", "alley", "bridge", "overpass", "tunnel"]
const NONE := RaidBMap.NONE
## The two that throw somebody through the air.
const _THROWN: Array[String] = ["BACKFIRE", "WIPEOUT"]

## The board says which pieces may be placed, moved and set off by hand.
var by_hand: bool = true
## What was used up at the last frame: mended, gunned, rearmed, moved, thrown, yard, shut.
var _was: Dictionary[StringName, int] = {}


## The ground and who holds it. `known`: the named combos this campaign has seen.
func ground(s: RaidBState, hold: RaidBHold, known: PackedStringArray = []) -> Dictionary:
	var m := s.map
	var order := s.order
	var world := order.world
	var low := m.spots[0]
	var high := m.spots[0]
	for p in m.spots:
		low = low.min(p)
		high = high.max(p)
	var ours := _ours(s)
	var name_of := func(d: int) -> String: return RaidBNames.site(s.rules, world, d)
	var start := ""
	for d in world.districts:
		if d.site == m.city_corner[m.entry]:
			start = name_of.call(d.id)
	return {
		"name": "live", "seed": order.seed_number, "raid": order.raid, "hard": order.hard, "last": s.is_last(),
		"box": [low.x, low.y, high.x, high.y], "blocks": Array(hold.blocks),
		"corners": range(m.spots.size()).map(func(n: int) -> Array: return [m.spots[n].x, m.spots[n].y, m.zone[n], 1 if m.tunnel_of[n] >= 0 else 0]),
		"streets": range(m.ends.size()).map(func(e: int) -> Dictionary: return {"a": m.ends[e].x, "b": m.ends[e].y, "kind": "dead" if m.dead[e] else "works" if m.closed[e] else KINDS[m.kinds[e]], "city": m.city_street[e], "zone": m.lane[e]}),
		"entry": m.entry, "joins": Array(m.joins), "start": start, "targets": _targets(s),
		"sites": ours.map(func(d: int) -> Dictionary: return {"x": world.at(d).x, "y": world.at(d).y, "kind": RaidBDistrict.HQ if d == world.home else world.at(d).kind, "name": name_of.call(d)}),
		"places": s.posts.map(func(p: RaidBPost) -> Dictionary: return {"site": ours.find(p.district), "must": p.must}),
		"works": {
			"dead": _ones(m.dead), "rubble": _ones(m.slow), "grid": Array(m.jam), "steel": m.leaves.map(func(l: PackedInt32Array) -> Array: return Array(l)),
			"oneway": range(m.one.size()).filter(func(e: int) -> bool: return m.one[e] >= 0).map(func(e: int) -> Array: return [e, m.one[e]]),
		},
		"crew": s.crew.map(func(q: RaidBPerson) -> Dictionary: return {"sign": q.sign, "cls": q.kind}),
		"features": Array(m.spans).map(func(e: int) -> Dictionary: return {"type": "BRIDGE" if m.kinds[e] == RaidBoardCity.Kind.BRIDGE else "OVERPASS", "street": e}),
		"steel": _ones(m.steel), "evidence": s.start, "bands": Array(RaidBFate.bands(s)), "carried": _carried(s), "known": Array(known),
		"trap_words": _trap_words(s),
	}


## How it stands now. `events`: what the step returned, or the combos of an act; `did`: what was done, in the board's words.
func frame(s: RaidBState, events: Array[Dictionary] = [], did: String = "") -> Dictionary:
	var m := s.map
	var run := s.phase == Phase.RUN
	var free_blocks := run and by_hand and RaidBPlacing.has_one(s)
	var free_traps := run and by_hand and RaidBLaying.has_one(s)
	var ours := _ours(s)
	var f := {
		"phase": PHASES[s.phase], "round": s.round, "step": s.steps, "evidence": s.evidence, "did": did,
		"stock": RaidBCrew.in_hand(s),
		"groups_known": _groups_known(s), "routes": _routes(s), "units": s.units.map(_unit.bind(s)),
		"roadblocks": Array(s.blocks), "traps": s.traps.map(_trap),
		"used": Array(s.used), "wrecks": Array(s.wrecks), "containers": Array(s.shut),
		"closed_corners": _shut(s.shut_corners), "closed_streets": _shut(s.shut_streets),
		"jams": _zones(s.jams + s.doors), "foams": _zones(s.foams), "fires": _zones(s.fires), "dark": _zones(s.dark),
		"slots": _slots(s) if s.phase == Phase.PLAN or free_traps else [], "open_streets": _open_streets(s) if s.phase == Phase.PLAN or free_blocks else [],
		"gates": s.gates.map(func(g: RaidBGate) -> Dictionary: return {"streets": Array(g.streets), "open": g.open, "may": RaidBPlacing.no_gate(s, g.streets[0]) == ""}),
		"posts": s.crew.filter(func(q: RaidBPerson) -> bool: return s.at.has(q.sign)).map(func(q: RaidBPerson) -> Array: return [q.sign, ours.find(s.at[q.sign])]),
		"ask": _ask(s), "reaches": _reaches(s) if run else [],
		"used_up": {"roadblock": run and not RaidBPlacing.has_one(s), "trap": run and not RaidBLaying.has_one(s)},
		"fell": s.goals.map(func(g: RaidBGoal) -> int: return 1 if g.fell else 0), "combos": _combos(s, events), "result": _result(s),
	}
	if s.phase == Phase.CREW:
		f["would"] = _would(s, ours)
	if by_hand:
		f.merge(RaidBHand.of(s))
	_add_events(s, events, f)
	return f


## The districts that are ours, the HQ first.
static func _ours(s: RaidBState) -> Array:
	return [s.order.world.home] + Array(s.order.held)


static func _targets(s: RaidBState) -> Array:
	var world := s.order.world
	if not s.is_last():
		var d := s.order.streets.target
		return [{"corner": s.map.exit, "kind": world.at(d).kind, "name": RaidBNames.site(s.rules, world, d), "id": d}]
	var out := s.goals.map(func(g: RaidBGoal) -> Dictionary: return {"corner": g.corner, "kind": g.kind, "name": RaidBNames.site(s.rules, world, g.district), "id": g.district})
	out.append({"corner": s.map.exit, "kind": RaidBDistrict.HQ, "name": RaidBDistrict.HQ, "id": world.home})
	return out


static func _carried(s: RaidBState) -> Array:
	var out := []
	var seen := PackedStringArray()
	for k in s.order.upgrades:
		if not seen.has(k):
			seen.append(k)
			out.append({"id": k, "rank": s.rank(k)})
	return out


static func _trap_words(s: RaidBState) -> Dictionary:
	var out := {}
	for k in RaidBState.TRAPS:
		out[k] = RaidBTrapWords.of(s, k)
	return out


## The numbers whose entry is 1.
static func _ones(l: PackedByteArray) -> Array:
	return range(l.size()).filter(func(i: int) -> bool: return l[i] == 1)


static func _shut(what: Dictionary[int, int]) -> Array:
	var keys := what.keys().filter(func(k: int) -> bool: return what[k] > 0)
	keys.sort()
	return keys.map(func(k: int) -> Array: return [k, what[k]])


static func _zones(l: Array[RaidBZone]) -> Array:
	return l.filter(func(z: RaidBZone) -> bool: return z.length > 0).map(func(z: RaidBZone) -> Dictionary: return {"at": z.corner, "area": Array(z.area), "left": z.length - z.age})


static func _unit(u: RaidBUnit, s: RaidBState) -> Dictionary:
	# all burned: they still run on to the site
	var rush := s.phase == Phase.DONE and s.safe and not u.out and u.corner >= 0
	var way := RaidBAhead.route(s, u) if not u.out and u.corner >= 0 else PackedInt32Array()
	var o := {
		"id": u.id, "kind": Kind.find_key(u.kind), "group": u.group, "corner": s.map.exit if rush else u.corner,
		"came": u.trail.before.corner if u.trail != null and u.trail.before != null else NONE,
		"wait": 0 if u.corner >= 0 else NONE if u.group > s.round else u.wait, "out": u.out, "hold": u.hold, "by": u.held_by, "back": u.back, "slow": u.goo,
		"smash": u.smash_street, "dark": u.corner >= 0 and RaidBTraps.in_dark(s, u.corner), "cuts": u.cut > 0, "next": way[1] if way.size() > 1 else NONE,
	}
	if u.back > 0:
		o["way_back"] = _way_back(u)
	if rush:
		o["way_in"] = Array(way.slice(1))
	if u.smash_street >= 0:
		o["smash_left"] = u.smash_left
	if u.jam > 0:
		o["stuck"] = u.jam
	if u.cut:
		o["cut"] = u.cut
	return o


## The corners a unit that was sent back still walks, nearest first.
static func _way_back(u: RaidBUnit) -> Array:
	var out := []
	var t := u.trail.before if u.trail != null else null
	while t != null and out.size() < u.back:
		out.append(t.corner)
		t = t.before
	return out


static func _groups_known(s: RaidBState) -> Array:
	var out := []
	for u in s.units:
		if (s.order.early or u.group <= s.round + 1) and not out.has(u.group):
			out.append(u.group)
	out.sort()
	return out


## The way of whoever gets there first, and in the last raid of the first of each later group.
static func _routes(s: RaidBState) -> Array:
	var heads: Array[RaidBUnit] = []
	var lead := RaidBCards.first(s)
	if lead != null:
		heads.append(lead)
	if s.is_last():
		for g in [1, 2]:
			for u in s.on_map():
				if u.group == g:
					if not heads.has(u):
						heads.append(u)
					break
	return heads.map(func(u: RaidBUnit) -> Array: return Array(RaidBAhead.route(s, u)))


static func _slots(s: RaidBState) -> Array:
	return range(s.map.zone.size()).filter(func(n: int) -> bool: return RaidBTraps.at(s, n) == null and RaidBLaying.no_trap(s, n, "FOAM") == "")


static func _open_streets(s: RaidBState) -> Array:
	return range(s.map.ends.size()).filter(func(e: int) -> bool: return RaidBPlacing.no_room(s, e) == "")


static func _reaches(s: RaidBState) -> Array:
	return RaidBWatch.all(s).map(func(w: RaidBStop) -> Dictionary: return {["trap", "feature", "yard"][w.use.what] if w.use != null else "trap": w.use.number if w.use != null else w.corner, "us": Array(w.units)})


## What would be in hand with somebody of us at another post, as it comes out when they are sent there: {call sign: {site: stock}}, only where it is not
## what is in hand now.
static func _would(s: RaidBState, ours: Array) -> Dictionary:
	var out := {}
	var now := RaidBCrew.in_hand(s)
	for q in s.crew:
		var there := {}
		for p in s.posts:
			if s.at.get(q.sign, NONE) == p.district:
				continue
			var then := s.copy()
			if RaidBCrew.post(then, p.district, q.sign) == "":
				var stock := RaidBCrew.in_hand(then)
				if stock != now:
					there[str(ours.find(p.district))] = stock
		if not there.is_empty():
			out[q.sign] = there
	return out


## The question when they stand at a site: who may stay, what it burns, and whether they are caught in any case.
static func _ask(s: RaidBState) -> Dictionary:
	if s.phase != Phase.STAY:
		return {}
	var burns := mini(s.evidence, RaidBFate.stay_burns(s))
	if not s.asks.is_empty() and s.person(s.asks[0].who) != null:
		return {"who": s.asks[0].who, "target": s.asks[0].place, "burns": burns, "lost_anyway": false}
	return {"who": s.who, "target": s.goals.size(), "burns": burns, "lost_anyway": RaidBFate.of(s, s.evidence).gone}


static func _combos(s: RaidBState, events: Array[Dictionary]) -> Array:
	var out := []
	for e in events:
		if e["type"] == "combo":
			var c: RaidBCombo = e["combo"]
			var data := s.rules.combo_of(c.kind)
			out.append({"kind": c.kind, "word": data.title if data.hint != "" else "", "corner": c.corner, "street": c.street, "us": Array(c.units)})
	return out


## How it ended. What that does to the campaign (the HQ, what is lost there) is added by the campaign.
static func _result(s: RaidBState) -> Dictionary:
	if s.phase != Phase.DONE:
		return {}
	var r := s.result
	return {"left": s.evidence, "share": r.cost, "back": r.back, "clean": r.clean, "late": r.late, "stayed": r.stayed, "who": s.who, "gone": r.gone}


func _add_events(s: RaidBState, events: Array[Dictionary], f: Dictionary) -> void:
	var by := _doers(s, events)
	if not by.is_empty():
		f["by"] = by
	if not s.thrown.is_empty():
		f["stalls"] = Array(s.thrown)
	for e in events:
		match e["type"]:
			"along":
				_add(f, "along", {"by": e["u"], "us": Array(e["us"])})
			"loose":
				_add(f, "freed", [e["u"], e["by"]])
			"boat":
				f["boat"] = {"took": e["by"], "round": s.round}
			"combo":
				var c: RaidBCombo = e["combo"]
				for i in c.units if _THROWN.has(c.kind) else PackedInt32Array():
					var u := s.units[i]
					_add(f, "thrown", {"unit": i, "combo": c.kind, "corner": u.corner, "came": u.trail.before.corner if u.trail != null and u.trail.before != null else NONE, "street": u.smash_street})


static func _add(f: Dictionary, key: String, what: Variant) -> void:
	if not f.has(key):
		f[key] = []
	f[key].append(what)


## Who did what since the last frame, from what the rules noted.
func _doers(s: RaidBState, events: Array[Dictionary]) -> Array:
	var now: Dictionary[StringName, int] = {
		&"mended": s.mended.size(), &"gunned": s.gunned.size(), &"rearmed": 1 if s.rearmed else 0, &"moved": s.moved, &"thrown": s.thrown.size(), &"yard": s.yard, &"shut": s.shut.size(),
	}
	var was := _was
	_was = now
	var out := []
	if events.any(func(e: Dictionary) -> bool: return e["type"] == "boat"):
		out.append(_site(s, "boat", "HARBOR"))
	if was.is_empty():
		return out
	var fixer := _first_of(s, "FIXER")
	var gunner := _first_of(s, "GUNNER")
	if now[&"mended"] > was[&"mended"]:
		out.append({"act": "again", "who": s.mended[-1]})
	elif now[&"rearmed"] > was[&"rearmed"] and fixer != "":
		out.append({"act": "again", "who": fixer})
	if now[&"gunned"] > was[&"gunned"]:
		out.append({"act": "moved", "who": s.gunned[-1]})
	elif now[&"moved"] > was[&"moved"] and not s.is_last() and gunner != "":
		out.append({"act": "moved", "who": gunner})
	if now[&"thrown"] > was[&"thrown"]:
		out.append(_site(s, "stall", "MARKET"))
	if now[&"yard"] < was[&"yard"] and now[&"shut"] > was[&"shut"]:
		out.append(_site(s, "container", "FREIGHT"))
	return out


static func _first_of(s: RaidBState, kind: String) -> String:
	for q in s.crew:
		if q.kind == kind:
			return q.sign
	return ""


static func _site(s: RaidBState, act: String, kind: String) -> Dictionary:
	var names := s.posts.filter(func(p: RaidBPost) -> bool: return p.kind == kind and s.posted(p.district) != "").map(func(p: RaidBPost) -> String: return RaidBNames.site(s.rules, s.order.world, p.district))
	return {"act": act, "site": kind, "names": names}


## `free`: it was laid with one of the RADIO MAST's.
static func _trap(t: RaidBTrap) -> Dictionary:
	var out := {"corner": t.corner, "kind": t.kind, "wired": t.wired, "cool": t.cool, "twin": t.twin, "found": t.found}
	if t.free:
		out["free"] = true
	return out
