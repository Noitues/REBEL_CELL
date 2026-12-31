class_name RaidBTargets
extends RefCounted
## Whom a piece would do something to if it were set off now, and why it would do nothing: the one rule for what can be
## used, what RUN stops for and what TRIPWIRES spring on. RAID_RULES.md 6.

const Kind := RaidBUnit.Kind
const What := RaidBUse.What
const NONE := RaidBMap.NONE
const FAR := RaidBWays.FAR
const _SPECIAL: Array[Kind] = [Kind.TRUCK, Kind.BIKE, Kind.COMMANDER]
## A trap that shuts its corner springs by itself on somebody so near at most.
const _LOOK := 5


## Everything of ours that can still be set off, the FREIGHT YARD apart.
static func ready(s: RaidBState) -> Array[RaidBUse]:
	var out: Array[RaidBUse] = []
	for t in s.traps:
		if not t.wired:
			out.append(RaidBUse.trap(t.corner))
	for i in s.map.spans.size():
		if not is_spent(s, i):
			out.append(RaidBUse.span(i))
	return out


## Whether bridge or overpass `i` has been used up.
static func is_spent(s: RaidBState, i: int) -> bool:
	var e := s.map.spans[i]
	if s.map.kinds[e] == RaidBoardCity.Kind.OVERPASS:
		return s.dropped >= s.drops or s.shut.has(e)
	return s.used.has(i)


## Why setting `x` off now would do nothing, or "".
static func why(s: RaidBState, x: RaidBUse) -> String:
	if s.phase != RaidBState.Phase.RUN:
		return "Not now."
	match x.what:
		What.YARD:
			return _why_yard(s, x)
		What.SPAN:
			return _why_span(s, x)
	return _why_trap(s, x)


## The units `x` would do something to now: those a trap catches, or who would walk into what it shuts or into its dark; those who would cross a bridge meanwhile; those a container could hit, or shuts in.
static func affected(s: RaidBState, x: RaidBUse) -> Array[RaidBUnit]:
	if x.what == What.YARD:
		return _boxed_or_hit(s, x.number)
	if x.what == What.SPAN:
		if x.number < 0 or x.number >= s.map.spans.size():
			return []
		var e := s.map.spans[x.number]
		if s.map.kinds[e] == RaidBoardCity.Kind.OVERPASS:
			return _boxed_or_hit(s, e)
		return walkers(s, raising(s, e), [], e)
	var t := RaidBTraps.at(s, x.number)
	if t == null:
		return []
	var mates := RaidBShapes.mates(s, t)
	if mates.is_empty():
		return reached(s, t)
	var wide := RaidBTraps.reach(s, t)
	var all: Array[RaidBUnit] = []
	for q: RaidBTrap in [t] + mates:
		all.append_array(reached(s, q.covering(wide)))
	return _in_order(s, all)


## The same for one trap alone. `lit`: its fuse has burned down.
static func reached(s: RaidBState, t: RaidBTrap, lit: bool = false) -> Array[RaidBUnit]:
	if not lit and RaidBShapes.is_fused(s, t):
		# SHRAPNEL: those it reaches when it starts to burn
		var later := s.copy()
		later.traps = later.traps.filter(func(q: RaidBTrap) -> bool: return q.corner != t.corner)
		for k in s.rules.fuse:
			RaidBWalk.advance(later)
		var there := reached(later, t, true)
		return s.units.filter(func(u: RaidBUnit) -> bool: return there.has(later.units[u.id]))
	var c := RaidBCast.of(s, t)
	var out := c.units()
	match t.kind:
		"DARK":
			var k := c.dark.length - 1
			while k % c.dark.every >= c.dark.skip:
				k -= 1
			if k > 0:
				out.append_array(walkers(s, k, c.dark.area, NONE, true).filter(func(u: RaidBUnit) -> bool: return not RaidBTraps.in_dark(s, u.corner)))
		"FIRE":
			out.append_array(walkers(s, c.fire_length, c.fire))
			out.append_array(c.balked)
			for e in c.streets:
				out.append_array(walkers(s, c.fire_length, [], e))
		"JAM":
			if RaidBShapes.is_open(s, t) and not RaidBTalents.at(s, "PIERCE", t.corner):
				return out
			var door := RaidBTraps.is_door(s, t.kind)
			out.append_array(walkers(s, c.length, c.corners).filter(func(u: RaidBUnit) -> bool: return not (door and (u.kind == Kind.TRUCK or RaidBWalk.hears(s, u) != null))))
	return _in_order(s, out)


## The units a container on street `e` takes out: the one it hits, and everybody held there or near (CRUSH), the nearest first.
static func victims(s: RaidBState, e: int) -> Array[RaidBUnit]:
	var one := _hit(s, e)
	var h := s.map.hop(s.map.ends[e].x)
	var k := s.map.hop(s.map.ends[e].y)
	var r := RaidBCombos.number(s, "CRUSH", &"r")
	var out: Array[RaidBUnit] = s.on_map().filter(func(u: RaidBUnit) -> bool:
		return u == one or u.is_stuck() and not u.back and mini(h[u.corner], k[u.corner]) <= r)
	if out.size() <= s.rules.crushed:
		return out
	out.sort_custom(func(a: RaidBUnit, b: RaidBUnit) -> bool:
		if (a == one) != (b == one):
			return a == one
		var p := mini(h[a.corner], k[a.corner])
		var q := mini(h[b.corner], k[b.corner])
		return p < q if p != q else a.id < b.id)
	return _in_order(s, out.slice(0, s.rules.crushed))


## Those between a container on street `e` and a roadblock ahead of it: any, or only the one on street `wall`.
static func boxed(s: RaidBState, e: int, wall: int = NONE) -> Array[RaidBUnit]:
	var r := RaidBCombos.number(s, "BOXED", &"r")
	var there := PackedInt32Array()
	for b in s.blocks if wall < 0 else PackedInt32Array([wall]):
		there.append_array(_between(s, e, b, r))
	if there.is_empty():
		return []
	return s.on_map().filter(func(u: RaidBUnit) -> bool: return not u.back and there.has(u.corner))


## The steps a bridge on street `e` stays up; longer when it cuts off somebody who ran back over it (CUT OFF).
static func raising(s: RaidBState, e: int) -> int:
	return s.rules.bridge + (RaidBCombos.number(s, "CUTOFF", &"n") if not cut_off(s, e).is_empty() else 0)


## Those who ran back over the bridge on street `e` and would cross it again while it is up.
static func cut_off(s: RaidBState, e: int) -> Array[RaidBUnit]:
	var ran := s.on_map().filter(func(u: RaidBUnit) -> bool: return u.ran_over.has(e))
	if ran.is_empty():
		return []
	return walkers(s, s.rules.bridge + RaidBCombos.number(s, "CUTOFF", &"n"), [], e).filter(func(u: RaidBUnit) -> bool: return ran.has(u))


## The units that walk onto one of the corners `there`, or over `street`, in the next steps if nothing is done. `stand`: only those who stand there at the end of a step. Read off the raid itself, played on.
static func walkers(s: RaidBState, steps: int, there: PackedInt32Array, street: int = NONE, stand: bool = false) -> Array[RaidBUnit]:
	var m := s.map
	var ends := there if street < 0 else PackedInt32Array([m.ends[street].x, m.ends[street].y])
	var near := s.walking().filter(func(u: RaidBUnit) -> bool:
		for n in ends:
			if m.hop(n)[u.spot()] <= (steps + 1) * u.pace():
				return true
		return false)
	if near.is_empty():
		return []
	var got := PackedInt32Array()
	var c := s.copy()
	for k in steps:
		var trails: Array[RaidBTrail] = []
		var backwards: Array[bool] = []
		for u in c.units:
			trails.append(u.trail)
			backwards.append(u.back > 0)
		RaidBWalk.advance(c)
		for u: RaidBUnit in near:
			var q := c.units[u.id]
			var was := trails[u.id]
			if got.has(u.id) or q.out or q.trail == was:
				continue
			var hit := false
			if stand:
				hit = there.has(q.corner) and not RaidBWalk.in_place(m, q)
			elif backwards[u.id]:
				hit = _passes(was, q.trail, ends, street >= 0, true)
			else:
				hit = _passes(q.trail, was, ends, street >= 0, false)
			if hit:
				got.append(u.id)
	return near.filter(func(u: RaidBUnit) -> bool: return got.has(u.id))


## Whether shutting street `e` for good would leave somebody no way; `off`: with that roadblock removed.
static func seals(s: RaidBState, e: int, off: int = NONE) -> bool:
	var blocks := s.blocks
	var shut := s.shut
	s.blocks = PackedInt32Array(Array(blocks).filter(func(x: int) -> bool: return x != e and x != off))
	var more := shut.duplicate()
	more.append(e)
	s.shut = more
	var out := RaidBPlacing.sealed(s) != null
	s.blocks = blocks
	s.shut = shut
	return out


## The roadblocks of which one has to go before a container may shut street `e`; empty when none is in the way, or none would help.
static func openers(s: RaidBState, e: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	if seals(s, e):
		for x in s.blocks:
			if x != e and not s.map.steel[x] and not seals(s, e, x):
				out.append(x)
	return out


## Whether the wired trap springs now: on somebody it catches, or, when it shuts its corner, on somebody who walks in with the next step.
static func trips(s: RaidBState, t: RaidBTrap) -> bool:
	var c := RaidBCast.of(s, t)
	if not c.touches.is_empty():
		return true
	if not RaidBTraps.shuts(s, t.kind):
		return false
	var there := c.fire if t.kind == "FIRE" else c.corners
	var h := s.map.hop(t.corner)
	var plans: Dictionary[int, RaidBPlanner] = {}
	for u in s.on_map():
		if h[u.corner] > _LOOK or u.hold or u.back or u.cut or u.smash_street >= 0 or u.jam or there.has(u.corner):
			continue
		if t.kind == "JAM" and (u.kind == Kind.TRUCK or RaidBWalk.hears(s, u) != null):
			continue
		for i in strides(s, plans, u):
			if (there.has(s.map.to[i]) or c.streets.has(s.map.by[i])) and not s.blocks.has(s.map.by[i]):
				return true
	return false


## The street the first unit on corner `n` would take from there, or -1.
static func onward(s: RaidBState, n: int) -> int:
	var us := s.walking().filter(func(u: RaidBUnit) -> bool: return not u.back)
	if us.is_empty():
		return NONE
	var best: RaidBUnit = us[0]
	var there := us.filter(func(u: RaidBUnit) -> bool: return u.corner == n)
	if there.is_empty():
		there = us.filter(func(u: RaidBUnit) -> bool: return _usual(s, u).has(n))
	if not there.is_empty():
		best = there[0]
	var i := s.map.field(s, best.way_key()).next(n)
	return s.map.by[i] if i >= 0 else NONE


static func _why_yard(s: RaidBState, x: RaidBUse) -> String:
	var m := s.map
	var e := x.number
	if not s.sites.has("FREIGHT"):
		for p in s.posts:
			if p.kind == "FREIGHT":
				return "Nobody stands at your FREIGHT YARD."
		return "You hold no FREIGHT YARD."
	if s.yard < 1:
		return "Your FREIGHT YARD has dropped its container."
	if e < 0 or e >= m.ends.size():
		return "No such street."
	if m.closed[e]:
		return "Nobody gets through here anyway."
	if s.shut.has(e):
		return "A container shuts this street already."
	if not in_yard(s, e):
		return "Out of reach of the FREIGHT YARD."
	if victims(s, e).is_empty() and not _is_heading(s, e):
		return "Nobody is heading down this street."
	if not seals(s, e):
		return ""
	var l := openers(s, e)
	if l.is_empty():
		return "That would leave them no way through, whatever you remove."
	return "" if l.has(x.off) else "Choose a roadblock to remove first, or they have no way through."


static func _why_span(s: RaidBState, x: RaidBUse) -> String:
	if x.number < 0 or x.number >= s.map.spans.size():
		return "Nothing here."
	var e := s.map.spans[x.number]
	if s.map.kinds[e] == RaidBoardCity.Kind.OVERPASS:
		if is_spent(s, x.number):
			return "The container is down here." if s.shut.has(e) else "No container left."
		if victims(s, e).is_empty() and not _is_heading(s, e):
			return "Nobody is heading down this street."
		return "That would leave them no way through." if seals(s, e) else ""
	if s.used.has(x.number):
		return "This bridge has been raised this round." if s.sites.has("HARBOR") else "This bridge has been raised once already."
	if not affected(s, x).is_empty():
		return ""
	return "Too early: it would be down again before they get there." if _is_heading(s, e) else "Nobody is heading for this bridge."


static func _why_trap(s: RaidBState, x: RaidBUse) -> String:
	var t := RaidBTraps.at(s, x.number)
	if t == null:
		return "Nothing here."
	if t.wired:
		return "Set again in %s." % RaidBNames.steps(t.cool) if t.cool else "TRIPWIRES: it springs by itself."
	if not affected(s, x).is_empty():
		return ""
	var a := RaidBTraps.reach(s, t)
	var on := s.on_map().filter(func(u: RaidBUnit) -> bool: return a.has(u.corner))
	var door := RaidBTraps.is_door(s, t.kind)
	if on.is_empty():
		if not RaidBTraps.shuts(s, t.kind):
			return "Nobody is in reach yet." if a.size() > 1 else "Nobody is on this corner yet."
		for u in s.walking():
			for n in RaidBAhead.route(s, u):
				if a.has(n):
					return "Too early: it would be open again before they get there."
		return "Nobody is heading through here."
	if t.kind == "DARK":
		return "They are in the dark already."
	if t.kind == "JAM" and not door or t.kind == "FOAM":
		return "They are held that long already."
	if t.kind == "FIRE":
		return "They are past it. Nobody else walks in."
	if door and on.all(func(u: RaidBUnit) -> bool: return u.kind == Kind.TRUCK):
		return "The truck is too heavy for a REVOLVING DOOR."
	if on.any(func(u: RaidBUnit) -> bool: return (t.kind == "ORDERS" or u.kind != Kind.TRUCK) and RaidBWalk.hears(s, u) != null):
		return "They hear the commander and will not turn back. Hold it first."
	return "They are walking back already."


static func _boxed_or_hit(s: RaidBState, e: int) -> Array[RaidBUnit]:
	var under := _under(s, e)
	var out := victims(s, e)
	if under.is_empty():
		return out
	var n := RaidBCombos.number(s, "BOXED", &"n")
	out.append_array(under)
	out.append_array(boxed(s, e).filter(func(u: RaidBUnit) -> bool: return u.hold < n))
	return _in_order(s, out)


## The unit a container on street `e` would hit: a truck, bike or commander first; null: nobody.
static func _hit(s: RaidBState, e: int) -> RaidBUnit:
	var l := _under(s, e)
	for u in l:
		if is_special(u):
			return u
	return null if l.is_empty() else l[0]


## The units that walk street `e` in their next step, held ones too.
static func _under(s: RaidBState, e: int) -> Array[RaidBUnit]:
	var h := s.map.hop(s.map.ends[e].x)
	var k := s.map.hop(s.map.ends[e].y)
	var plans: Dictionary[int, RaidBPlanner] = {}
	var out: Array[RaidBUnit] = []
	for u in s.on_map():
		if mini(h[u.corner], k[u.corner]) >= u.pace() or u.back or u.cut:
			continue
		if u.smash_street >= 0:
			if u.smash_street == e:
				out.append(u)
			continue
		for i in strides(s, plans, u):
			if s.map.by[i] == e:
				out.append(u)
				break
	return out


## The streets a unit walks in its next step, as entries of `map.by`: a bike two of them.
static func strides(s: RaidBState, plans: Dictionary[int, RaidBPlanner], u: RaidBUnit) -> PackedInt32Array:
	var m := s.map
	var key := u.way_key()
	if not plans.has(key):
		plans[key] = RaidBPlanner.new(s, key)
	var out := PackedInt32Array()
	var stops := RaidBWalk.halts(s) if u.pace() > 1 else PackedInt32Array()
	var n := u.corner
	for k in u.pace():
		if n == m.goal_corner(u.goal):
			break
		var i := plans[key].next(n, k)
		if i < 0:
			break
		out.append(i)
		if s.blocks.has(m.by[i]) or m.slow[m.by[i]] and u.over != m.by[i]:
			break
		n = m.to[i]
		if stops.has(n):
			break
	return out


## A truck, a bike or a commander.
static func is_special(u: RaidBUnit) -> bool:
	return _SPECIAL.has(u.kind)


## Whether anybody's way leads through street `e`.
static func _is_heading(s: RaidBState, e: int) -> bool:
	var a := s.map.ends[e].x
	var b := s.map.ends[e].y
	for u in s.walking():
		var way := RaidBAhead.route(s, u)
		var i := way.find(a)
		if i >= 0 and (i + 1 < way.size() and way[i + 1] == b or i > 0 and way[i - 1] == b):
			return true
	return false


## The next corners of a unit's usual way, as if nothing were shut for a while.
static func _usual(s: RaidBState, u: RaidBUnit) -> PackedInt32Array:
	var f := s.map.field(s, u.way_key())
	var out := PackedInt32Array([u.spot()])
	for k in s.rules.soon:
		if out[k] == f.goal:
			break
		var i := f.next(out[k])
		if i < 0:
			break
		out.append(s.map.to[i])
	return out


## Whether the trail from `t` back to `end` comes to one of `ends`, or, for a street, walks it.
static func _passes(t: RaidBTrail, end: RaidBTrail, ends: PackedInt32Array, is_street: bool, backwards: bool) -> bool:
	while t != null and t != end:
		if is_street:
			if t.before != null and ends.has(t.corner) and ends.has(t.before.corner) and t.corner != t.before.corner:
				return true
		elif ends.has(t.corner) if not backwards else t.before != null and ends.has(t.before.corner):
			return true
		t = t.before
	return false


## The corners between street `e`, shut behind them, and roadblock `b` nearer to the site; none when they are more than `r` blocks apart.
static func _between(s: RaidBState, e: int, b: int, r: int) -> PackedInt32Array:
	var m := s.map
	var near_e := _nearer(m, e)
	var near_b := _nearer(m, b)
	var d := mini(near_e[m.ends[b].x], near_e[m.ends[b].y])
	var out := PackedInt32Array()
	if d > r or mini(_to_place(s, m.ends[b].x), _to_place(s, m.ends[b].y)) >= mini(_to_place(s, m.ends[e].x), _to_place(s, m.ends[e].y)):
		return out
	for n in near_e.size():
		if near_e[n] + near_b[n] == d and not m.is_place(n):
			out.append(n)
	return out


## Blocks from the nearer end of street `e` to every corner.
static func _nearer(m: RaidBMap, e: int) -> PackedInt32Array:
	var out := m.hop(m.ends[e].x).duplicate()
	var k := m.hop(m.ends[e].y)
	for n in out.size():
		out[n] = mini(out[n], k[n])
	return out


## Blocks from corner `n` to the nearest place that still stands.
static func _to_place(s: RaidBState, n: int) -> int:
	var d := s.map.hop(s.map.exit)[n]
	for g in s.standing():
		d = mini(d, s.map.hop(g.corner)[n])
	return d


## Whether the middle of street `e` lies near enough to the site for the FREIGHT YARD's container.
static func in_yard(s: RaidBState, e: int) -> bool:
	var m := s.map
	var there := PackedInt32Array([m.exit])
	for g in s.standing():
		there.append(g.corner)
	for n in there:
		if m.middle(e).distance_squared_to(m.spots[n]) <= s.rules.yard_reach * s.rules.yard_reach:
			return true
	return false


## These units, each once, in the order of the column.
static func _in_order(s: RaidBState, list: Array[RaidBUnit]) -> Array[RaidBUnit]:
	return s.units.filter(func(u: RaidBUnit) -> bool: return list.has(u))
