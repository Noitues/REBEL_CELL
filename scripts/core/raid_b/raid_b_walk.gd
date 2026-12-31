class_name RaidBWalk
extends RefCounted
## One step of the corp's column, in the order of RAID_RULES.md 3.5. `events` takes what happened, for the board:
## {type, ...}; null when somebody only looks ahead.

const Kind := RaidBUnit.Kind


## Everybody walks one step; evidence is not burned here (RaidB.step).
static func advance(s: RaidBState, events: Variant = null) -> void:
	var m := s.map
	var plans: Dictionary[int, RaidBPlanner] = {}
	var broken := PackedInt32Array()
	# who has moved, the trail they then have, the corner they left, whether they went back
	var movers: Array[RaidBUnit] = []
	var trails: Array[RaidBTrail] = []
	var left := PackedInt32Array()
	var backwards: Array[bool] = []
	s.time += 1
	var loose := _shaken_off(s)
	for u in s.units:
		if u.out or u.group > s.round:
			continue
		if u.corner < 0:
			u.wait = maxi(0, u.wait - 1)
			continue
		if in_place(m, u):
			continue
		if u.hold > 0:
			_held(s, u, loose.has(u), events)
			continue
		if u.jam > 0:
			u.jam -= 1
			continue
		if u.goo > 0:
			u.goo -= 1
			if u.goo % 2 == 0:
				continue
		if u.back > 0:
			movers.append(u)
			left.append(u.corner)
			trails.append(_walk_back(s, u))
			backwards.append(true)
			continue
		if u.smash_street >= 0:
			u.smash_left -= 1
			if u.smash_left <= 0:
				_through(u, broken)
			continue
		if u.cut > 0:
			_cut(s, u, events)
			continue
		var trail := _walk_on(s, u, plans, broken, events)
		if trail != null:
			movers.append(u)
			left.append(u.corner)
			trails.append(trail)
			backwards.append(false)
	for i in movers.size():
		movers[i].trail = trails[i]
		movers[i].corner = trails[i].corner
	for i in movers.size():
		_arrive_at(s, movers[i], left[i], backwards[i])
	for i in movers.size():
		if not backwards[i]:
			_look_for_trap(s, movers[i], left[i], events)
	if not broken.is_empty():
		_open_up(s, broken, events)
	if not s.shut_corners.is_empty():
		s.shut_corners = _tick(s.shut_corners)
	if not s.shut_streets.is_empty():
		s.shut_streets = _tick(s.shut_streets)
	if s.traps.any(func(t: RaidBTrap) -> bool: return t.cool > 0):
		s.traps.assign(s.traps.map(func(t: RaidBTrap) -> RaidBTrap: return t.cooling(t.cool - 1) if t.cool else t))
	if s.is_last() and not s.stone:
		_fall(s, events)
	_next_group(s)
	enter(s)


## Those of a round come in at their gate one after the other. A corner that is shut keeps later groups out.
static func enter(s: RaidBState) -> void:
	for u in s.units:
		if u.out or u.corner >= 0 or u.group > s.round or u.wait > 0 or u.group and s.shut_corners.has(u.door):
			continue
		u.corner = u.door
		u.trail = RaidBTrail.new(u.door)


## Somebody stands in the site, in the last raid in our HQ. One turned back on its corner has not arrived.
static func arrived(m: RaidBMap, u: RaidBUnit) -> bool:
	return not u.out and u.corner == m.exit and not u.back


## The same for the place this one goes to, or our HQ on the way there: that ends the raid too.
static func in_place(m: RaidBMap, u: RaidBUnit) -> bool:
	return not u.out and not u.back and (u.corner == m.goal_corner(u.goal) or u.corner == m.exit)


## The free commander whose voice this one hears, or null.
static func hears(s: RaidBState, u: RaidBUnit) -> RaidBUnit:
	if u.corner < 0:
		return null
	for c in s.units:
		if c.kind == Kind.COMMANDER and c != u and _is_free(c) and s.map.hop(u.corner)[c.corner] <= s.rules.command:
			return c
	return null


static func _is_free(u: RaidBUnit) -> bool:
	return not u.out and u.corner >= 0 and not u.hold and not u.back


## Whom a commander's voice frees in this step: looked at before anybody moves.
static func _shaken_off(s: RaidBState) -> Array[RaidBUnit]:
	var out: Array[RaidBUnit] = []
	for u in s.units:
		if u.hold > 0 and not u.out and not u.firm and hears(s, u) != null:
			out.append(u)
	return out


static func _held(s: RaidBState, u: RaidBUnit, is_loose: bool, events: Variant) -> void:
	if is_loose and u.hold > 1 and events != null:
		events.append({"type": "loose", "u": u.id, "by": hears(s, u).id})
	u.hold = 0 if is_loose else u.hold - 1
	if not u.hold:
		u.held_by = ""


## Through a roadblock, or over the RUBBLE: the next step walks on.
static func _through(u: RaidBUnit, broken: PackedInt32Array) -> void:
	if u.climbs:
		u.over = u.smash_street
	else:
		broken.append(u.smash_street)
	u.stop_smashing()


## The way it came, as far as it is open.
static func _walk_back(s: RaidBState, u: RaidBUnit) -> RaidBTrail:
	var m := s.map
	var trail := u.trail
	for k in u.pace():
		if u.back <= 0:
			break
		u.back -= 1
		if trail.before == null or s.shut_corners.has(trail.before.corner):
			continue
		var n := trail.corner
		for i in range(m.first[n], m.first[n + 1]):
			var e := m.by[i]
			if m.to[i] == trail.before.corner and not s.shut.has(e) and not s.shut_streets.has(e):
				trail = trail.before
				if u.pace() > 1 and _halts(s, trail.corner):
					return trail
				break
	return trail


## On along the quickest way; null when it stays where it is: it waits, or begins to smash or climb.
static func _walk_on(s: RaidBState, u: RaidBUnit, plans: Dictionary[int, RaidBPlanner], broken: PackedInt32Array, events: Variant) -> RaidBTrail:
	var m := s.map
	var key := u.way_key()
	if not plans.has(key):
		plans[key] = RaidBPlanner.new(s, key)
	var goal := m.goal_corner(u.goal)
	var trail: RaidBTrail = null
	var n := u.corner
	for k in u.pace():
		if n == goal or n == m.exit:
			break
		var i := plans[key].next(n, k)
		if i < 0:
			continue
		var e := m.by[i]
		if s.blocks.has(e):
			u.smash_street = e
			u.smash_left = RaidBField.smash(s, e) - 1
			u.climbs = false
			if events != null:
				events.append({"type": "smash", "e": e, "u": u.id})
			if not u.smash_left:
				_through(u, broken)
			break
		if m.slow[e] and u.over != e:
			u.smash_street = e
			u.smash_left = s.rules.rubble - 1
			u.climbs = true
			if not u.smash_left:
				_through(u, broken)
			break
		u.over = -1
		n = m.to[i]
		trail = RaidBTrail.new(n, u.trail if trail == null else trail)
		if u.pace() > 1 and _halts(s, n):
			break
	return trail


## Where a unit that could go on in the same step stops: at a ready trap, in a GRIDLOCK.
static func _halts(s: RaidBState, n: int) -> bool:
	if s.map.jam.has(n):
		return true
	for t in s.traps:
		if t.corner == n and not t.cool:
			return true
	return false


static func _arrive_at(s: RaidBState, u: RaidBUnit, was: int, _back: bool) -> void:
	if u.corner != was and s.map.jam.has(u.corner):
		u.jam += s.rules.gridlock


## A scout that has come to a trap nobody has found yet begins to cut it.
static func _look_for_trap(s: RaidBState, u: RaidBUnit, was: int, events: Variant) -> void:
	if u.kind != Kind.SCOUT or u.back or u.hold or u.corner == was:
		return
	var here := s.traps.filter(func(t: RaidBTrap) -> bool: return t.corner == u.corner and not t.cool)
	if here.is_empty() or here[0].found:
		return
	s.traps.assign(s.traps.map(func(t: RaidBTrap) -> RaidBTrap: return t.as_found() if here.has(t) else t))
	u.cut = s.rules.cut
	if events != null:
		events.append({"type": "found", "n": u.corner, "kinds": here.map(func(t: RaidBTrap) -> String: return t.kind)})


static func _cut(s: RaidBState, u: RaidBUnit, events: Variant) -> void:
	u.cut -= 1
	if u.cut:
		return
	var here := s.traps.filter(func(t: RaidBTrap) -> bool: return t.corner == u.corner)
	if here.is_empty():
		return
	if events != null:
		events.append({"type": "gone", "n": u.corner, "u": u.id, "kinds": here.map(func(t: RaidBTrap) -> String: return t.kind), "who": here[0].who})
	s.traps = s.traps.filter(func(t: RaidBTrap) -> bool: return not here.has(t))


## A roadblock that is smashed is open for all: whoever else was at it walks on.
static func _open_up(s: RaidBState, broken: PackedInt32Array, events: Variant) -> void:
	var blocks := PackedInt32Array()
	for e in s.blocks:
		if not broken.has(e):
			blocks.append(e)
	s.blocks = blocks
	for u in s.units:
		if u.smash_street >= 0 and not u.climbs and broken.has(u.smash_street):
			u.stop_smashing()
	if events != null:
		for e in broken:
			events.append({"type": "smashed", "e": e})


static func _tick(shut: Dictionary[int, int]) -> Dictionary[int, int]:
	var out: Dictionary[int, int] = {}
	for k in shut:
		if shut[k] > 1:
			out[k] = shut[k] - 1
	return out


## The last raid: a site somebody stands in has fallen. It burns no more and does nothing more; whoever was after it goes on to our HQ.
static func _fall(s: RaidBState, events: Variant) -> void:
	for i in s.goals.size():
		var g := s.goals[i]
		if g.fell or not s.units.any(func(u: RaidBUnit) -> bool: return not u.out and u.corner == g.corner and not u.back):
			continue
		var goals := s.goals.duplicate()
		goals[i] = RaidBGoal.new(g.corner, g.district, g.kind, s.time)
		s.goals = goals
		var after: Array[int] = []
		for u in s.units:
			if u.out or u.goal != g.corner:
				continue
			u.goal = -1
			u.stop_smashing()
			u.over = -1
			if u.corner >= 0:
				after.append(u.id)
		var lost := RaidBCrew.unlaid(s, i)
		RaidBCrew.lose_place(s, i)
		var who := s.posted(g.district)
		if s.who.is_empty():
			s.who = who
		if events != null:
			events.append({"type": "fell", "i": i, "n": g.corner, "us": after, "who": who, "lost": lost})


## The next group comes when somebody crosses the line, once a piece of ours could have been used since the round began, or when its steps are up.
static func _next_group(s: RaidBState) -> void:
	var m := s.map
	var r := s.round
	if r >= m.lines.size():
		return
	var could := s.could
	if not could:
		s.could = _could_be_used(s)
	var last := s.is_last()
	var is_time := s.time >= s.due[r] or last and m.aims[r] >= 0 and not s.stands_at(m.aims[r])
	if not is_time and could:
		for u in s.units:
			if not u.out and u.corner >= 0 and (not last or u.group == r) and m.hop(m.goal_corner(u.goal) if last else m.exit)[u.corner] <= m.lines[r]:
				is_time = true
				break
	if not is_time:
		return
	s.round += 1
	s.could = false
	if s.round < m.lines.size():
		var due := s.due.duplicate()
		due[s.round] = s.time + (s.rules.last_clock if last else s.rules.clock)[s.round]
		s.due = due
	var i := 0
	for u in s.units:
		if not u.out and u.group == s.round:
			u.wait = i
			i += 1


static func _could_be_used(s: RaidBState) -> bool:
	for p in RaidBAhead.useful(s):
		for u in s.units:
			if not u.out and u.corner >= 0 and p.has(u.corner):
				return true
	return false
