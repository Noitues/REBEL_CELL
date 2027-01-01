class_name RaidBWatch
extends RefCounted
## Our pieces that would do something to somebody now, and which of that is new since RUN last told. RAID_RULES.md, "RUN".

const Kind := RaidBUnit.Kind
const What := RaidBUse.What
const NONE := RaidBMap.NONE
const _WORDS: Dictionary[String, String] = {"JAM": "hold", "FOAM": "hold", "ORDERS": "turn back", "FIRE": "stop", "DARK": "slow"}


## Every piece that would do something now. Not the wired trap: that one is not ours to spring.
static func all(s: RaidBState) -> Array[RaidBStop]:
	var out: Array[RaidBStop] = []
	if s.phase != RaidBState.Phase.RUN:
		return out
	var next: RaidBState = null
	for x in RaidBTargets.ready(s):
		var box := _is_overpass(s, x)
		if box and RaidBTargets.victims(s, s.map.spans[x.number]).is_empty() or RaidBTargets.why(s, x) != "":
			continue
		var hit := _once(RaidBTargets.affected(s, x))
		if hit.is_empty():
			continue
		if next == null:
			next = s.copy()
			RaidBWalk.advance(next)
		out.append(_piece(s, x, hit, next, box))
	var yard := _yard(s)
	if yard != null:
		out.append(yard)
	return out


## What is new, the traps a scout is about to cut among it. `list`: all() if it is known.
static func news(s: RaidBState, list: Array[RaidBStop]) -> Array[RaidBStop]:
	var out := list.filter(func(w: RaidBStop) -> bool: return _is_fresh(s, w))
	for w: RaidBStop in out:
		w.text = _line(s, w)
	for t in _cutting(s):
		var w := RaidBStop.at_piece(RaidBStop.What.CUT, RaidBUse.trap(t.corner), "The scout cuts %s next step." % _this(s, t))
		var was: RaidBNote = s.notes.pieces.get(w.key())
		if (was == null or was.cut_at != s.steps) and not out.any(func(q: RaidBStop) -> bool: return q.use.what == What.TRAP and q.use.number == t.corner):
			out.append(w)
	return out


## Notes these as told.
static func tell(s: RaidBState, list: Array[RaidBStop]) -> void:
	for w in list:
		var was: RaidBNote = s.notes.pieces.get(w.key())
		var t := was.copy() if was != null else RaidBNote.new()
		s.notes.pieces[w.key()] = t
		if w.what == RaidBStop.What.CUT:
			t.cut_at = s.steps
			continue
		t.most = maxi(t.most, w.units.size())
		var told := t.told.duplicate()
		for i in w.units:
			if not told.has(i):
				told.append(i)
		t.told = told
		if w.less:
			var off := t.off.duplicate()
			off.append_array(w.leaves)
			t.off = off
			t.less = t.less or _is_last(s, w)
		if w.cut:
			t.cut_at = s.steps
		t.worth = worth(s, w.use) if w.later != null else null


## Whether piece `x` would do something to one of these units at some later step of raid `s`, if nothing is done.
static func comes_back(s: RaidBState, x: RaidBUse, units: PackedInt32Array) -> bool:
	var c := s.copy()
	for k in s.rules.watch_far:
		if c.phase != RaidBState.Phase.RUN or x.what == What.TRAP and RaidBTraps.at(c, x.number) == null:
			return false
		if RaidBTargets.affected(c, x).any(func(u: RaidBUnit) -> bool: return units.has(u.id)):
			return true
		if c.on_map().any(func(u: RaidBUnit) -> bool: return RaidBWalk.in_place(c.map, u)):
			return false
		RaidBWalk.advance(c)
	return false


## What piece `x` is worth now, seen by playing the raid on.
static func worth(s: RaidBState, x: RaidBUse) -> RaidBWorth:
	var before := RaidBAhead.arrivals(s)
	var c := s.copy()
	var units := c.walking()
	RaidBSpring.spring(c, x)
	var after := RaidBAhead.arrivals(c)
	var end := soonest(c, after)
	var lost := PackedInt32Array()
	for u in units:
		lost.append(s.rules.out_worth if u.out or after[u.id] < 0 else later(before, after, u.id))
	lost.sort()
	var v := RaidBWorth.new()
	v.first = end - soonest(s, before)
	v.one = lost[-1] if not lost.is_empty() else 0
	v.two = lost[-2] if lost.size() > 1 else 0
	v.band = RaidBFate.band(s, maxi(0, s.evidence - end))
	return v


## Steps unit `i` comes later; 0 when it never does.
static func later(before: PackedInt32Array, after: PackedInt32Array, i: int) -> int:
	return after[i] - before[i] if before[i] >= 0 and after[i] >= 0 else 0


## When the first one is there, from what `arrivals` said; in the last raid what burns until then.
static func soonest(s: RaidBState, reach: PackedInt32Array) -> int:
	if s.is_last():
		return RaidBAhead.prospect(s).value
	var least := s.rules.horizon
	for t in reach:
		if t >= 0:
			least = mini(least, t)
	return least


static func _is_overpass(s: RaidBState, x: RaidBUse) -> bool:
	return x.what == What.SPAN and s.map.kinds[s.map.spans[x.number]] == RaidBoardCity.Kind.OVERPASS


static func _piece(s: RaidBState, x: RaidBUse, hit: Array[RaidBUnit], next: RaidBState, box: bool) -> RaidBStop:
	var w := RaidBStop.at_piece(RaidBStop.What.PIECE, x, "")
	w.later = next
	var then: Array[RaidBUnit] = []
	if x.what == What.TRAP:
		var t := RaidBTraps.at(s, x.number)
		if RaidBTraps.is_door(s, t.kind):
			var area := RaidBTraps.reach(s, t)
			w.near = hit.any(func(u: RaidBUnit) -> bool: return area.has(u.corner)) or RaidBTargets.walkers(s, 1, area).any(func(u: RaidBUnit) -> bool: return hit.has(u))
		w.cut = RaidBTraps.at(next, x.number) == null
	if not w.cut:
		then = _once(RaidBTargets.affected(next, x))
	for u in hit:
		w.units.append(u.id)
		if not then.any(func(q: RaidBUnit) -> bool: return q.id == u.id):
			w.leaves.append(u.id)
	w.less = then.size() < hit.size()
	var word := "hit" if box else "stop"
	if x.what == What.TRAP:
		var kind := RaidBTraps.at(s, x.number).kind
		word = "turn back" if RaidBTraps.is_door(s, kind) else _WORDS[kind]
	w.text = "would %s %s." % [word, RaidBNames.units(RaidBTargets.victims(s, s.map.spans[x.number]) if box else hit)]
	return w


## The FREIGHT YARD's container, where it would hit a truck, a bike, a commander or a crowd.
static func _yard(s: RaidBState) -> RaidBStop:
	if s.yard < 1:
		return null
	var m := s.map
	var by: Dictionary[int, Array] = {}
	var plans: Dictionary[int, RaidBPlanner] = {}
	for u in s.on_map():
		if u.back or u.cut or not range(m.first[u.corner], m.first[u.corner + 1]).any(func(i: int) -> bool: return RaidBTargets.in_yard(s, m.by[i])):
			continue
		var e := u.smash_street
		if e < 0:
			var way := RaidBTargets.strides(s, plans, u)
			e = m.by[way[0]] if not way.is_empty() else NONE
		if e >= 0 and RaidBTargets.in_yard(s, e):
			if not by.has(e):
				by[e] = []
			by[e].append(u)
	# streets as (nobody special, how many, number), the best first
	var hits: Array[Vector3i] = []
	for e in by:
		if RaidBTargets.why(s, RaidBUse.yard(e)) == "" or not RaidBTargets.openers(s, e).is_empty() and RaidBTargets.why(s, RaidBUse.yard(e, RaidBTargets.openers(s, e)[0])) == "":
			hits.append(Vector3i(0 if by[e].any(RaidBTargets.is_special) else 1, -by[e].size(), e))
	if hits.is_empty():
		return null
	hits.sort()
	var e := hits[0].z
	var units := PackedInt32Array()
	for h in hits:
		for u: RaidBUnit in by[h.z]:
			if RaidBTargets.is_special(u) or by[h.z].size() >= s.rules.bunch:
				units.append(u.id)
	if units.is_empty():
		units.append(by[e][0].id)
	var w := RaidBStop.at_piece(RaidBStop.What.PIECE, RaidBUse.yard(e), "would hit %s." % RaidBNames.units(RaidBTargets.victims(s, e)))
	w.units = units
	return w


## Whether this is new: the scout is about to cut it, a truck or commander is in its reach for the last time, somebody is in reach who was not before, or it is the last time it does anything to more than a few.
static func _is_fresh(s: RaidBState, w: RaidBStop) -> bool:
	var r := s.rules
	var t: RaidBNote = s.notes.pieces.get(w.key())
	if w.cut:
		return t == null or t.cut_at != s.steps
	if not w.near:
		return w.less and not (t != null and t.less) and _is_last(s, w) and (t == null or not _is_dull(s, w))
	if not _leaving(s, w, t).is_empty():
		return true
	if t == null:
		return true
	var more := false
	if w.use.what == What.YARD:
		more = w.units.size() >= t.most + r.more_units or t.told.is_empty() and Array(w.units).any(func(i: int) -> bool: return RaidBTargets.is_special(s.units[i]))
	else:
		more = Array(w.units).any(func(i: int) -> bool: return not t.told.has(i))
	if more:
		return not _is_dull(s, w)
	return w.less and not t.less and w.units.size() > r.few and _is_last(s, w) and not _is_dull(s, w) or _is_better(s, w, t)


## The trucks and commanders it reaches now and never again, not told before.
static func _leaving(s: RaidBState, w: RaidBStop, t: RaidBNote) -> PackedInt32Array:
	var out := PackedInt32Array()
	if not w.less:
		return out
	for i in w.leaves:
		if s.units[i].kind in [Kind.TRUCK, Kind.COMMANDER] and not (t != null and t.off.has(i)) and not comes_back(w.later, w.use, [i]):
			out.append(i)
	return out


## Stragglers: a few units at most, and nothing would change: nobody out, nobody much later, the first one as soon as before.
static func _is_dull(s: RaidBState, w: RaidBStop) -> bool:
	if w.units.size() > s.rules.few or w.use.what == What.YARD:
		return false
	var v := worth(s, w.use)
	return v.first <= 0 and v.two < s.rules.better and v.one < s.rules.round_steps


## Whether a piece told before is clearly better now, and would be worth less with the next step.
static func _is_better(s: RaidBState, w: RaidBStop, t: RaidBNote) -> bool:
	if t.worth == null or w.later == null:
		return false
	var more := s.rules.better
	var v := worth(s, w.use)
	if v.first < t.worth.first + more and v.two < t.worth.two + more and not (v.band > t.worth.band and v.first > t.worth.first):
		return false
	var n := worth(w.later, w.use) if RaidBTargets.why(w.later, w.use) == "" else RaidBWorth.new()
	if n.first >= v.first and n.two >= v.two:
		return false
	w.best = true
	return true


## Whether it is the last time it would do anything to anybody.
static func _is_last(s: RaidBState, w: RaidBStop) -> bool:
	if w.cut or w.later == null:
		return w.cut
	var units := PackedInt32Array()
	for u in s.units:
		if not u.out:
			units.append(u.id)
	return not comes_back(w.later, w.use, units)


static func _line(s: RaidBState, w: RaidBStop) -> String:
	var name := RaidBNames.whose(s, w.use)
	if w.best:
		return name + " at its best now."
	if w.cut:
		return "The scout cuts %s next step. It %s" % [_this(s, RaidBTraps.at(s, w.use.number)), w.text]
	if w.less and not w.leaves.is_empty() and not _is_overpass(s, w.use):
		name = ("Fewer next step: " if comes_back(w.later, w.use, w.units) else "Last chance: ") + name
	return "%s %s" % [name, w.text]


## The traps a scout will have cut after the next step.
static func _cutting(s: RaidBState) -> Array[RaidBTrap]:
	if not s.units.any(func(u: RaidBUnit) -> bool: return not u.out and u.cut == 1):
		return []
	var events: Array[Dictionary] = []
	RaidBWalk.advance(s.copy(), events)
	return s.traps.filter(func(t: RaidBTrap) -> bool: return events.any(func(e: Dictionary) -> bool: return e["type"] == "gone" and e["n"] == t.corner))


static func _this(s: RaidBState, t: RaidBTrap) -> String:
	return ("%s's " % t.who if t.who != "" else "this ") + s.rules.trap_titles[t.kind]


## A unit two pieces of one kind reach counts once.
static func _once(list: Array[RaidBUnit]) -> Array[RaidBUnit]:
	var out: Array[RaidBUnit] = []
	for u in list:
		if not out.has(u):
			out.append(u)
	return out
