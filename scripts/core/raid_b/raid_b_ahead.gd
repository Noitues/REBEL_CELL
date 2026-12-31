class_name RaidBAhead
extends RefCounted
## How a raid goes on if nothing more is done. While nobody is held, turned back or smashing, the rest is read off the
## ways; else a copy walks on step by step until it can be.

const FAR := RaidBWays.FAR
const NEVER := -1
const Kind := RaidBUnit.Kind


## Steps until each unit, by its number, reaches the site if nothing more is done; in the last raid the place it goes to now, as if none of them fell. NEVER: it does not.
static func arrivals(s: RaidBState) -> PackedInt32Array:
	var out := _nobody(s)
	var c := s
	for t in s.rules.horizon:
		var rest := calm(c)
		if not rest.is_empty():
			for i in rest.size():
				if out[i] == NEVER and rest[i] != NEVER:
					out[i] = t + rest[i]
			return out
		if c == s:
			c = s.copy()
			c.stone = true
		var walking := false
		for u in c.units:
			if u.out or out[u.id] != NEVER:
				continue
			if RaidBWalk.in_place(s.map, u):
				out[u.id] = t
			else:
				walking = true
		if not walking:
			break
		RaidBWalk.advance(c)
	return out


## How the raid stands.
static func prospect(s: RaidBState) -> RaidBProspect:
	var p := RaidBProspect.new()
	for g in s.goals:
		p.falls.append(NEVER)
	p.eta = _until_in(s, p.falls)
	if s.is_last():
		p.value = burns_in(s, p.falls, p.eta)
		p.safe = p.value >= s.evidence
	else:
		p.value = p.eta
		p.safe = p.eta >= burn_time(s)
	return p


## Steps until all is burned if nothing changes.
static func burn_time(s: RaidBState) -> int:
	var falls := PackedInt32Array()
	if s.is_last():
		falls = prospect(s).falls
	var t := 0
	while burns_in(s, falls, t) < s.evidence:
		t += 1
	return t


## What burns in the next `t` steps, the places of the last raid falling as in `falls`: every place that stands burns 1.
static func burns_in(s: RaidBState, falls: PackedInt32Array, t: int) -> int:
	var v := 0
	for k in range(1, t + 1):
		var n := 1
		for i in s.goals.size():
			if not s.goals[i].fell and not (falls[i] != NEVER and falls[i] < k):
				n += 1
		v += n * (2 if k <= s.fast else 1)
	return v + RaidBCombos.number(s, "LOADING", &"n") * mini(t, s.load)


## With nobody held, turned, cutting or smashing and nothing shut, the rest of the raid can be read off the streets: steps for each unit as in `arrivals`. Empty when it cannot.
static func calm(s: RaidBState) -> PackedInt32Array:
	var no := PackedInt32Array()
	var m := s.map
	if not s.shut_corners.is_empty() or not s.shut_streets.is_empty() or not s.dark.is_empty() or not s.doors.is_empty() or not s.fuses.is_empty() or s.jams.any(func(z: RaidBZone) -> bool: return z.pin > 0):
		return no
	var wired := RaidBTraps.wired(s)
	var wires := RaidBTraps.reach(s, wired) if wired != null else PackedInt32Array()
	# traps the scout cuts on its way and when; those a bike comes to
	var gone: Dictionary[int, int] = {}
	var cut := PackedInt32Array()
	var ridden := PackedInt32Array()
	var last := s.is_last()
	if last and s.round < m.lines.size() and m.aims[s.round] >= 0 and not s.stands_at(m.aims[s.round]):
		return no
	var out := _nobody(s)
	# every walk: its steps from now until it begins, its round, whether it is in the streets already
	var walks: Array[RaidBStroll] = []
	var begins := PackedInt32Array()
	var groups := PackedInt32Array()
	var on: Array[bool] = []
	var later := false
	for u in s.units:
		if u.out:
			continue
		if u.group > s.round:
			later = true
			continue
		if u.hold or u.goo or u.back or u.cut or u.smash_street >= 0 or u.over >= 0 or u.corner < 0 and u.group:
			return no
		var w := stroll(s, u, u.spot())
		if w == null or _comes_near(w, wires):
			return no
		_note_traps(s, u, w, cut, ridden)
		walks.append(w)
		begins.append(maxi(1, u.wait) if u.corner < 0 else u.jam)
		groups.append(u.group)
		on.append(u.corner >= 0)
		out[u.id] = begins[-1] + w.time
		for t in w.stops:
			var n := w.corners[w.at[t]]
			if not gone.has(n) and not RaidBTalents.is_fort(s, n):
				gone[n] = begins[-1] + t + w.late(t) + s.rules.cut
	if not later:
		return no if _any(cut, ridden) else out
	var use := useful(s)
	var before := 0
	var due := s.due[s.round]
	# when each round begins: somebody crosses its line, or its steps are up; one round a step
	for r in range(s.round, m.lines.size()):
		var when := maxi(1, due - s.time)
		var crossed := FAR
		for i in walks.size():
			if not last or groups[i] == r:
				crossed = mini(crossed, 1 if on[i] and not walks[i].cross[r] else begins[i] + maxi(1, walks[i].cross[r]))
		if crossed < when and not (r == s.round and s.could):
			crossed = maxi(crossed, _first_use(use, gone, walks, begins, on, before) + 1)
		when = maxi(mini(when, crossed), before + 1)
		before = when
		var clock := s.rules.last_clock if last else s.rules.clock
		due = s.time + when + (clock[r + 1] if r + 1 < clock.size() else FAR)
		var i := 0
		for u in s.units:
			if u.out or u.group != r + 1:
				continue
			var w := stroll(s, u, u.door)
			if w == null or _comes_near(w, wires):
				return no
			_note_traps(s, u, w, cut, ridden)
			walks.append(w)
			begins.append(when + i)
			groups.append(u.group)
			on.append(false)
			out[u.id] = when + i + w.time
			i += 1
	return no if _any(cut, ridden) else out


## The corners a unit would walk from where it is, to its goal.
static func route(s: RaidBState, u: RaidBUnit) -> PackedInt32Array:
	var plan := RaidBPlanner.new(s, u.way_key())
	var f := s.map.field(s, u.way_key())
	var n := u.spot()
	var out := PackedInt32Array([n])
	var t := 0
	while n != f.goal and t < s.rules.horizon:
		var i := plan.next(n, t)
		if i < 0:
			t += 1
			continue
		t += f.cost[s.map.by[i]]
		n = s.map.to[i]
		out.append(n)
	return out


## One unit's undisturbed walk from corner `n`; null when it meets a roadblock to smash, or there is no way. A scout stops to cut what it finds, a bike at every ready trap.
static func stroll(s: RaidBState, u: RaidBUnit, n: int) -> RaidBStroll:
	var f := s.map.field(s, u.way_key())
	var w: RaidBStroll
	if u.pace() > 1:
		var stops := PackedInt32Array()
		for t in s.traps:
			if not t.cool:
				stops.append(t.corner)
		w = f.rides.get([n, stops])
		if w == null:
			w = _stroll(s, f, u, n, stops)
			if w == null:
				return null
			f.rides[[n, stops]] = w
	else:
		w = f.strolls.get(n)
		if w == null:
			w = _stroll(s, f, u, n, [])
			if w == null:
				return null
			f.strolls[n] = w
	if w.smashes:
		return null
	if u.kind != Kind.SCOUT or s.traps.is_empty():
		return w
	var stops := PackedInt32Array()
	for i in range(1, w.corners.size()):
		if w.corners[i] != f.goal and _is_unfound(s, w.corners[i]):
			stops.append(w.at.find(i))
	return w if stops.is_empty() else w.stopping(stops, s.rules.cut)


## The pieces somebody could be caught with: a trap from the corners it reaches, one that shuts its corner from a block before it, a bridge or container from the ends of its street.
static func useful(s: RaidBState) -> Array[RaidBUseful]:
	var out: Array[RaidBUseful] = []
	var m := s.map
	for t in s.traps:
		if t.wired or t.cool:
			continue
		var there := RaidBTraps.reach(s, t)
		if RaidBTraps.shuts(s, t.kind):
			there = m.near(there, 1)
		out.append(RaidBUseful.new(_off_places(m, there), t.corner))
	for i in m.spans.size():
		if not RaidBTargets.is_spent(s, i):
			var q := m.ends[m.spans[i]]
			out.append(RaidBUseful.new(_off_places(m, PackedInt32Array([q.x, q.y]))))
	return out


static func _off_places(m: RaidBMap, there: PackedInt32Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	for n in there:
		if not m.is_place(n):
			out.append(n)
	return out


static func _is_unfound(s: RaidBState, n: int) -> bool:
	for t in s.traps:
		if t.corner == n and not t.found:
			return true
	return false


## Whether a walk comes near the trap that springs by itself.
static func _comes_near(w: RaidBStroll, wires: PackedInt32Array) -> bool:
	return not wires.is_empty() and _any(w.corners, wires)


## The traps a scout cuts on this walk, and those a bike stops at: when one is among both, who comes first counts, and nothing can be read off.
static func _note_traps(s: RaidBState, u: RaidBUnit, w: RaidBStroll, cut: PackedInt32Array, ridden: PackedInt32Array) -> void:
	for t in w.stops:
		cut.append(w.corners[w.at[t]])
	if u.pace() < 2:
		return
	for t in s.traps:
		if not t.cool and w.corners.find(t.corner, 1) > 0:
			ridden.append(t.corner)


static func _any(a: PackedInt32Array, b: PackedInt32Array) -> bool:
	for n in b:
		if a.has(n):
			return true
	return false


static func _nobody(s: RaidBState) -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(s.units.size())
	out.fill(NEVER)
	return out


## Steps until somebody stands in the site or our HQ; `falls` takes the step each place of the last raid falls in.
static func _until_in(s: RaidBState, falls: PackedInt32Array) -> int:
	var c := s
	for t in s.rules.horizon:
		for u in c.units:
			if RaidBWalk.arrived(s.map, u):
				return t
		# what falls on the way cannot be read off: only once nothing is left to fall
		if c.standing().is_empty():
			var rest := calm(c)
			if not rest.is_empty():
				var v := s.rules.horizon
				for q in rest:
					if q != NEVER:
						v = mini(v, q)
				return t + v
		if c == s:
			c = s.copy()
			c.stone = false
		var was := c.goals
		RaidBWalk.advance(c)
		for i in c.goals.size():
			if c.goals[i].fell and not was[i].fell:
				falls[i] = t + 1
	return s.rules.horizon


static func _stroll(s: RaidBState, f: RaidBField, u: RaidBUnit, n: int, stops: PackedInt32Array) -> RaidBStroll:
	var m := s.map
	var w := RaidBStroll.new()
	var es := PackedInt32Array()
	w.corners.append(n)
	var x := n
	while x != f.goal and x != m.exit:
		var i := f.next(x)
		if i < 0:
			return null
		w.smashes = w.smashes or s.blocks.has(m.by[i])
		x = m.to[i]
		w.corners.append(x)
		es.append(m.by[i])
	w.at.append(0)
	var i := 0
	var climb := 0
	var over := false
	var stuck := 0
	while i < es.size():
		if stuck > 0:
			stuck -= 1
		elif climb > 0:
			climb -= 1
			over = over or climb == 0
		else:
			for k in u.pace():
				if i >= es.size():
					break
				if m.slow[es[i]] and not over:
					climb = s.rules.rubble - 1
					over = climb == 0
					break
				over = false
				i += 1
				if m.jam.has(w.corners[i]):
					stuck = s.rules.gridlock
					break
				if stops.has(w.corners[i]):
					break
		w.at.append(i)
	w.time = w.at.size() - 1
	var rest := m.hop(f.goal)
	for line in m.lines:
		var cross := FAR
		for t in w.at.size():
			if rest[w.corners[w.at[t]]] <= line:
				cross = t
				break
		w.cross.append(cross)
	return w


## The first step after `before` at which somebody stands where a piece could be used on them.
static func _first_use(use: Array[RaidBUseful], gone: Dictionary[int, int], walks: Array[RaidBStroll], begins: PackedInt32Array, on: Array[bool], before: int) -> int:
	var v := FAR
	for p in use:
		var end: int = gone.get(p.trap, FAR)
		for q in walks.size():
			var w := walks[q]
			for i in w.at.size():
				var from := begins[q] + i + w.late(i) if i or not on[q] else 0
				if from >= v or from >= end:
					break
				if not p.corners.has(w.corners[w.at[i]]):
					continue
				var until := begins[q] + i + w.late(i + 1) if i + 1 < w.at.size() else FAR
				var t := maxi(from, before + 1)
				if t <= until and t < end and t < v:
					v = t
					break
	return v
