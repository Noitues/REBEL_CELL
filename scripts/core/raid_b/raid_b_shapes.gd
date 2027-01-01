class_name RaidBShapes
extends RefCounted
## The shapes talents give to traps: down the street instead of round the corner, several as one, a side street.

const NONE := RaidBMap.NONE
const Kind := RaidBUnit.Kind


## Blocks round its corner trap `t` reaches with our upgrades.
static func radius(s: RaidBState, t: RaidBTrap) -> int:
	if t.kind == "DARK" and s.has_upgrade("NIGHT"):
		return s.rules.night_reach
	if t.kind == "FIRE" and s.has_upgrade("BONFIRE"):
		return s.rules.bonfire_reach
	return s.rules.trap_reach[t.kind] + (1 if t.twin and t.kind == "JAM" else 0)


## The corners of trap `t` by itself.
static func shape(s: RaidBState, t: RaidBTrap) -> PackedInt32Array:
	var m := s.map
	var n := t.corner
	var r := radius(s, t)
	var out := PackedInt32Array()
	match t.kind:
		"DARK":
			return dark(s, n, r, RaidBTalents.at(s, "BADW", n))
		"JAM":
			if RaidBTalents.at(s, "RANGEFINDER", n):
				return RaidBTraps.joined([_whole(m, down(s, n, s.rules.range_finder)), m.area(n, r)])
		"FIRE":
			if RaidBTalents.at(s, "W_WRECK", n):
				out = down(s, n, s.rules.wrecker + r)
				out.sort()
				return out
		"ORDERS":
			if RaidBTalents.at(s, "SWARMTAC", n):
				return m.area(n, s.rules.swarm)
		"FOAM":
			out = _whole(m, down(s, n, s.rules.close_quarters)) if RaidBTalents.at(s, "CQB", n) else m.area(n, r)
			return _spread(s, out) if RaidBTalents.at(s, "CHAINB", n) else out
	return m.area(n, r)


## The corners a BLACKOUT on corner `n` makes dark, `r` blocks round it; `line`: down the street instead (BAD WIRING).
static func dark(s: RaidBState, n: int, r: int, line: bool) -> PackedInt32Array:
	return _whole(s.map, down(s, n, 2 * r + s.rules.bad_wiring)) if line else s.map.area(n, r)


## Corner `n` and the next `k` down the street, on their way from there to the nearest place they are after.
static func down(s: RaidBState, n: int, k: int) -> PackedInt32Array:
	var f := _way(s, n)
	var out := PackedInt32Array([n])
	for i in k:
		var next := f.next(out[-1])
		if next < 0 or s.map.is_place(s.map.to[next]):
			break
		out.append(s.map.to[next])
	return out


## WRECKER: the streets CAR FIRE `t` shuts, or none.
static func streets(s: RaidBState, t: RaidBTrap) -> PackedInt32Array:
	var out := PackedInt32Array()
	if t.kind != "FIRE" or not RaidBTalents.at(s, "W_WRECK", t.corner):
		return out
	var l := down(s, t.corner, s.rules.wrecker + radius(s, t))
	for i in range(1, l.size()):
		out.append(s.map.street_between(l[i - 1], l[i]))
	return out


## RESONANCE: the ready FOAM and CAR FIRE on the corners beside trap `t` that spring together with it.
static func mates(s: RaidBState, t: RaidBTrap) -> Array[RaidBTrap]:
	if t.wired or not _resonates(s, t):
		return []
	return s.traps.filter(func(q: RaidBTrap) -> bool:
		return not q.cool and not q.wired and _resonates(s, q) and s.map.hop(t.corner)[q.corner] == 1)


## SHRAPNEL: whether trap `t` burns on a fuse.
static func is_fused(s: RaidBState, t: RaidBTrap) -> bool:
	return t.kind == "FIRE" and RaidBTalents.at(s, "SHRAPNEL", t.corner)


## Whether a JAM leaves its corner open: DEADSHOT, AP ROUNDS, OVERPENETRATION.
static func is_open(s: RaidBState, t: RaidBTrap) -> bool:
	if t.kind != "JAM":
		return false
	if RaidBTalents.at(s, "W_DEADSHOT", t.corner):
		return true
	return not RaidBTraps.is_door(s, "JAM") and (RaidBTalents.at(s, "AP", t.corner) or RaidBTalents.at(s, "PIERCE", t.corner))


## Who of these is nearest to where they are going, or null.
static func first(s: RaidBState, list: Array[RaidBUnit]) -> RaidBUnit:
	var best: RaidBUnit = null
	for u in list:
		if best == null or left(s, u) < left(s, best):
			best = u
	return best


## Blocks from where a unit stands to where it goes.
static func left(s: RaidBState, u: RaidBUnit) -> int:
	return s.map.hop(s.map.goal_corner(u.goal))[u.corner]


## VETERAN HANDS: with the last of a group on corners `a`, all others of that group who came through corner `n`. `there`: those on the corner itself.
static func came_through(s: RaidBState, n: int, a: PackedInt32Array, there: Array[RaidBUnit]) -> Array[RaidBUnit]:
	var out: Array[RaidBUnit] = []
	var groups := PackedInt32Array()
	for u in there:
		if groups.has(u.group):
			continue
		groups.append(u.group)
		var others := s.walking().filter(func(q: RaidBUnit) -> bool: return q.group == u.group and not there.has(q))
		if others.any(func(q: RaidBUnit) -> bool: return not a.has(q.corner) and RaidBAhead.route(s, q).has(n)):
			continue
		for q: RaidBUnit in others:
			if q.corner >= 0 and not RaidBWalk.in_place(s.map, q) and _came_by(q, n):
				out.append(q)
	return out


## GHOST: the corners beside `n` that FALSE ORDERS there can send them to: not on their way, no place of ours. Those they come from last, else the one that leads farthest off first.
static func sides(s: RaidBState, n: int) -> PackedInt32Array:
	var m := s.map
	var f := _way(s, n)
	var next := f.next(n)
	var from := PackedInt32Array()
	for u in s.on_map():
		if u.corner == n and u.trail != null and u.trail.before != null:
			from.append(u.trail.before.corner)
	if from.is_empty():
		for u in s.walking():
			var way := RaidBAhead.route(s, u)
			var i := way.find(n)
			if i > 0:
				from.append(way[i - 1])
	var l: Array[Vector3i] = []
	for i in range(m.first[n], m.first[n + 1]):
		var to := m.to[i]
		if f.cost[m.by[i]] and not m.is_place(to) and not (next >= 0 and to == m.to[next]):
			l.append(Vector3i(1 if from.has(to) else 0, -f.d[to], to))
	l.sort()
	var out := PackedInt32Array()
	for q in l:
		out.append(q.z)
	return out


## GHOST: the side street FALSE ORDERS `t` send them down: the one chosen, else the first; -1: they send them back.
static func side(s: RaidBState, t: RaidBTrap) -> int:
	if t.kind != "ORDERS" or not RaidBTalents.at(s, "W_GHOST", t.corner):
		return NONE
	var l := sides(s, t.corner)
	return t.side if l.has(t.side) else NONE if l.is_empty() else l[0]


## The way down the side street to corner `to` as a trail for unit `u`, as if they ran back the way they came: `k` blocks, straight on where that is possible.
static func side_trail(s: RaidBState, n: int, to: int, u: RaidBUnit, k: int) -> RaidBTrail:
	var way := PackedInt32Array([n, to])
	while way.size() <= k:
		var next := _straight_on(s, n, way)
		if next < 0:
			break
		way.append(next)
	var trail := u.trail
	for i in range(1, way.size()):
		trail = RaidBTrail.new(way[i], trail)
	for i in range(way.size() - 2, -1, -1):
		trail = RaidBTrail.new(way[i], trail)
	return trail


static func _straight_on(s: RaidBState, n: int, way: PackedInt32Array) -> int:
	var m := s.map
	var f := _way(s, n)
	var a := way[-2]
	var b := way[-1]
	var dx := float(m.spots[b].x) - float(m.spots[a].x)
	var dy := float(m.spots[b].y) - float(m.spots[a].y)
	var best := NONE
	var straight := -INF
	for i in range(m.first[b], m.first[b + 1]):
		var to := m.to[i]
		if not f.cost[m.by[i]] or way.has(to) or m.is_place(to):
			continue
		var x := float(m.spots[to].x) - float(m.spots[b].x)
		var y := float(m.spots[to].y) - float(m.spots[b].y)
		var far := RaidBCity.length(x, y)
		var v := (x * dx + y * dy) / (far if far else 1.0)
		if v > straight:
			straight = v
			best = to
	return best


static func _resonates(s: RaidBState, t: RaidBTrap) -> bool:
	return (t.kind == "FOAM" or t.kind == "FIRE") and RaidBTalents.at(s, "RESON", t.corner)


static func _came_by(u: RaidBUnit, n: int) -> bool:
	var t := u.trail
	while t != null:
		if t.corner == n:
			return true
		t = t.before
	return false


## CHAIN BLAST: FOAM that reaches a CAR FIRE, burning, on its fuse or not, spreads on round it.
static func _spread(s: RaidBState, a: PackedInt32Array) -> PackedInt32Array:
	var from: Array[PackedInt32Array] = []
	for z in s.fires:
		var l := z.area.duplicate()
		l.append(z.corner)
		from.append(l)
	for z in s.fuses:
		from.append(PackedInt32Array([z.trap.corner]))
	for t in s.traps:
		if t.kind == "FIRE" and not t.cool:
			from.append(PackedInt32Array([t.corner]))
	var more := true
	while more:
		more = false
		for i in range(from.size() - 1, -1, -1):
			if not Array(from[i]).any(func(n: int) -> bool: return a.has(n)):
				continue
			var lists: Array[PackedInt32Array] = [a]
			for n in from[i]:
				lists.append(s.map.area(n, 1))
			a = RaidBTraps.joined(lists)
			from.remove_at(i)
			more = true
	return a


## A tunnel is covered whole.
static func _whole(m: RaidBMap, list: PackedInt32Array) -> PackedInt32Array:
	var lists: Array[PackedInt32Array] = []
	for n in list:
		lists.append(m.area(n, 0))
	return RaidBTraps.joined(lists)


## The ways on foot to the nearest place they are after, seen from corner `n`.
static func _way(s: RaidBState, n: int) -> RaidBField:
	var best: RaidBField = null
	for g in s.standing():
		var f := s.map.field(s, 3 * (g.corner + 1))
		if best == null or f.d[n] < best.d[n]:
			best = f
	return best if best != null else s.map.field(s, 0)
