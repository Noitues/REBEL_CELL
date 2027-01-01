class_name RaidBWalk
extends RefCounted
## One step of the corp's column, in the order of RAID_RULES.md 3.5. `events` takes what happened, for the board:
## {type, ...}; null when somebody only looks ahead.

const Kind := RaidBUnit.Kind
const NONE := RaidBMap.NONE


## Everybody walks one step; evidence is not burned here (RaidB.step).
static func advance(s: RaidBState, events: Variant = null) -> void:
	var m := s.map
	var plans: Dictionary[int, RaidBPlanner] = {}
	var stops := halts(s)
	var broken := PackedInt32Array()
	var moves: Array[RaidBMove] = []
	# turned back at a fire; streets that shut behind somebody at a ONE WAY
	var pinned: Array[RaidBUnit] = []
	var fires: Array[RaidBZone] = []
	var wrong: Array[Vector2i] = []
	s.time += 1
	var loose := _shaken_off(s)
	_unplug(s, loose)
	var lights := _dark_lights(s)
	for u in s.units:
		if u.out or u.group > s.round:
			continue
		if u.corner < 0:
			u.wait = maxi(0, u.wait - 1)
			continue
		if in_place(m, u) or RaidBTraps.is_slowed(s, u.corner):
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
			moves.append(RaidBMove.new(u, u.corner, true, _walk_back(s, u, stops, wrong)))
			continue
		if u.smash_street >= 0:
			u.smash_left -= 1
			if u.smash_left <= 0:
				_through(u, broken)
			continue
		if u.cut > 0:
			_cut(s, u, events)
			continue
		if u.turned and not s.fires.is_empty():
			var z := _fire_ahead(s, u)
			if z != null and not RaidBCombos.is_caught(u, "PINBALL", z.spring) and not RaidBTurning.movable(s, [u]).is_empty():
				pinned.append(u)
				fires.append(z)
				continue
		var trail := _walk_on(s, u, plans, stops, broken, events)
		if trail != null:
			moves.append(RaidBMove.new(u, u.corner, false, trail))
	for g in moves:
		g.unit.trail = g.trail
		g.unit.corner = g.trail.corner
	_carry_dark(s)
	for g in moves:
		_arrive_at(s, g, lights)
	for i in pinned.size():
		var n := mini(RaidBCast.throw_limit(s, pinned[i]), RaidBCombos.number(s, "PINBALL", &"n"))
		if not RaidBTurning.turn(s, [pinned[i]], n).is_empty():
			pinned[i].lone = true
			RaidBCombos.happened(s, "PINBALL", fires[i].spring, fires[i].corner, NONE, [pinned[i]], n)
	RaidBMeeting.all(s, moves, broken, events)
	var again := _boomerangs(s, moves)
	for g in moves:
		if not g.back:
			_look_for_trap(s, g, events)
	if not broken.is_empty():
		_open_up(s, broken, events)
	_pass_time(s)
	for g in again:
		_come_back(s, g.x, g.y)
	_burn_down(s, events)
	for q in wrong:
		var n := RaidBCombos.number(s, "WRONGWAY", &"n")
		var shut := s.shut_streets.duplicate()
		shut[q.y] = n
		s.shut_streets = shut
		RaidBCombos.happened(s, "WRONGWAY", s.units[q.x].run, NONE, q.y, [s.units[q.x]], n)
	RaidBTurning.silence(s)
	_trip(s, events)
	if s.is_last() and not s.stone:
		_fall(s, events)
	_next_group(s)
	enter(s, events)


## Those of a round come in at their gate one after the other. A corner that is shut keeps later groups out; a REVOLVING DOOR on it turns them back: with no way behind them they stand there as long.
static func enter(s: RaidBState, events: Variant = null) -> void:
	for u in s.units:
		if u.out or u.corner >= 0 or u.group > s.round or u.wait > 0 or u.group and s.shut_corners.has(u.door):
			continue
		u.corner = u.door
		u.trail = RaidBTrail.new(u.door)
		if s.doors.any(func(z: RaidBZone) -> bool: return z.area.has(u.corner)):
			at_door(s, u, events)


## A REVOLVING DOOR turns this one back.
static func at_door(s: RaidBState, u: RaidBUnit, events: Variant) -> void:
	if RaidBTurning.turn(s, [u], RaidBTurning.door_back(s)).is_empty():
		return
	u.lone = true
	if events != null:
		events.append({"type": "door", "n": u.corner, "u": u.id})


## Somebody stands in the site, in the last raid in our HQ. One turned back on its corner has not arrived.
static func arrived(m: RaidBMap, u: RaidBUnit) -> bool:
	return not u.out and u.corner == m.exit and not u.back


## The same for the place this one goes to, or our HQ on the way there: that ends the raid too.
static func in_place(m: RaidBMap, u: RaidBUnit) -> bool:
	return not u.out and not u.back and (u.corner == m.goal_corner(u.goal) or u.corner == m.exit)


## The free commander whose voice this one hears, or null; none of `silent`.
static func hears(s: RaidBState, u: RaidBUnit, silent: Array[RaidBUnit] = []) -> RaidBUnit:
	if u.corner < 0 or s.has_upgrade("NIGHT") and RaidBTraps.in_dark(s, u.corner):
		return null
	for c in s.units:
		if c.kind != Kind.COMMANDER or c == u or not c.is_free() or RaidBTraps.in_dark(s, c.corner) or silent.has(c):
			continue
		if s.map.hop(u.corner)[c.corner] <= s.rules.command:
			return c
	return null


## Where a unit that could go on in the same step stops: at a ready trap, in a GRIDLOCK, at a REVOLVING DOOR.
static func halts(s: RaidBState) -> PackedInt32Array:
	var out := s.map.jam.duplicate()
	for t in s.traps:
		if not t.cool:
			out.append(t.corner)
	for z in s.doors:
		out.append_array(z.area)
	return out


## Minor talents make a truck need longer for this roadblock.
static func _note_slow(s: RaidBState, e: int) -> void:
	var v := RaidBTalents.more_on(s, "TRUCK", e)
	if v and not s.map.steel[e]:
		RaidBTalents.note(s, "TRUCK", "+%d" % v, NONE, e)


## Whom a commander's voice frees in this step: looked at before anybody moves.
static func _shaken_off(s: RaidBState) -> Array[RaidBUnit]:
	var out: Array[RaidBUnit] = []
	for u in s.units:
		if u.hold > 0 and not u.out and not u.firm and hears(s, u) != null:
			out.append(u)
	return out


## TAILBACK: the corner opens when its truck is free, gone or driving.
static func _unplug(s: RaidBState, loose: Array[RaidBUnit]) -> void:
	if s.tails.is_empty():
		return
	var left: Array[Vector2i] = []
	for z in s.tails:
		var u := s.units[z.x]
		if not u.out and u.corner == z.y and u.hold > 0 and not u.ram and not loose.has(u):
			left.append(z)
		elif s.shut_corners.has(z.y):
			var shut := s.shut_corners.duplicate()
			shut.erase(z.y)
			s.shut_corners = shut
	s.tails = left


## The dark a gridlocked corner lies in, or null.
static func _dark_lights(s: RaidBState) -> RaidBZone:
	for z in s.dark:
		for n in s.map.jam:
			if z.area.has(n):
				return z
	return null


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


## The way it came, as far as it is open. `wrong` takes whoever runs down a street beside a ONE WAY: the first one of a spring shuts behind them.
static func _walk_back(s: RaidBState, u: RaidBUnit, stops: PackedInt32Array, wrong: Array[Vector2i]) -> RaidBTrail:
	var m := s.map
	var trail := u.trail
	for k in u.pace():
		if u.back <= 0:
			break
		u.back -= 1
		if trail.before == null or s.shut_corners.has(trail.before.corner):
			continue
		var n := trail.corner
		var e := NONE
		for i in range(m.first[n], m.first[n + 1]):
			var x := m.by[i]
			if m.to[i] == trail.before.corner and not s.shut.has(x) and (not s.shut_streets.has(x) or s.wrong == Vector2i(u.run, x)):
				e = x
				break
		if e < 0:
			continue
		trail = trail.before
		if u.ram:
			u.last_street = e
		elif u.run:
			if (s.wrong.x != u.run or s.wrong.y == e) and (m.is_one_way(n) or m.is_one_way(trail.corner)):
				s.wrong = Vector2i(u.run, e)
				wrong.append(Vector2i(u.id, e))
			if m.kinds[e] == RaidBoardCity.Kind.BRIDGE and not u.ran_over.has(e):
				u.ran_over = u.ran_over + PackedInt32Array([e])
		if u.pace() > 1 and stops.has(trail.corner):
			break
	return trail


## The fire this one stands before, or null.
static func _fire_ahead(s: RaidBState, u: RaidBUnit) -> RaidBZone:
	var i := s.map.field(s, u.way_key()).next(u.corner)
	if i >= 0:
		for z in s.fires:
			if z.area.has(s.map.to[i]) or z.streets.has(s.map.by[i]):
				return z
	return null


## STATIC BURST: the dark goes along with the one it caught, or with the first who comes in.
static func _carry_dark(s: RaidBState) -> void:
	if not s.dark.any(func(z: RaidBZone) -> bool: return z.with != RaidBZone.STILL):
		return
	var out: Array[RaidBZone] = []
	for z in s.dark:
		out.append(z)
		if z.with == RaidBZone.STILL:
			continue
		var u := s.units[z.with] if z.with >= 0 else RaidBShapes.first(s, s.on_map().filter(func(q: RaidBUnit) -> bool: return z.area.has(q.corner) and not in_place(s.map, q)))
		if u == null or u.out or u.corner < 0 or u.corner == z.corner and z.with == u.id:
			continue
		var y := z.copy()
		y.with = u.id
		y.corner = u.corner
		y.area = RaidBTraps.joined([z.fixed, RaidBShapes.dark(s, u.corner, z.reach, z.line)])
		out[-1] = y
	s.dark = out


## SHRAPNEL: a CAR FIRE on its fuse starts to burn.
static func _burn_down(s: RaidBState, events: Variant) -> void:
	if s.fuses.is_empty():
		return
	var lit: Array[RaidBFuse] = []
	var left: Array[RaidBFuse] = []
	for z in s.fuses:
		if z.left > 1:
			left.append(z.shorter())
		else:
			lit.append(z)
	s.fuses = left
	for z in lit:
		var hit := RaidBSpring.light(s, z)
		if events != null:
			events.append({"type": "lit", "n": z.trap.corner, "us": hit})


## On along the quickest way; null when it stays where it is: it waits, or begins to smash or climb.
static func _walk_on(s: RaidBState, u: RaidBUnit, plans: Dictionary[int, RaidBPlanner], stops: PackedInt32Array, broken: PackedInt32Array, events: Variant) -> RaidBTrail:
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
			u.start_smashing(e, RaidBField.smash(s, e) - 1)
			_note_slow(s, e)
			if events != null:
				events.append({"type": "smash", "e": e, "u": u.id})
			if not u.smash_left:
				_through(u, broken)
			break
		if m.slow[e] and u.over != e:
			u.start_smashing(e, s.rules.rubble - 1)
			u.climbs = true
			if not u.smash_left:
				_through(u, broken)
			break
		u.over = NONE
		n = m.to[i]
		if u.ran_over.has(e):
			u.ran_over = PackedInt32Array(Array(u.ran_over).filter(func(x: int) -> bool: return x != e))
		trail = RaidBTrail.new(n, u.trail if trail == null else trail)
		if u.pace() > 1 and stops.has(n):
			break
	return trail


## Somebody has come to another corner: a truck begins to ram, the dark blinds it, a GRIDLOCK stops everybody.
static func _arrive_at(s: RaidBState, g: RaidBMove, lights: RaidBZone) -> void:
	var u := g.unit
	if u.aim_street >= 0 and not u.back:
		if u.corner == u.aim_corner and s.blocks.has(u.aim_street):
			u.start_smashing(u.aim_street, RaidBField.smash(s, u.aim_street))
			_note_slow(s, u.aim_street)
		u.aim_street = NONE
		u.aim_corner = NONE
	if u.corner == g.from:
		return
	if u.kind == Kind.TRUCK:
		RaidBTurning.blind(s, u)
	if not s.map.jam.has(u.corner):
		return
	u.jam += s.rules.gridlock * (RaidBCombos.number(s, "SIGNALS", &"x") if lights != null else 1)
	if lights != null and not RaidBCombos.is_caught(u, "SIGNALS", lights.spring):
		RaidBCombos.happened(s, "SIGNALS", lights.spring, lights.corner, NONE, [u], u.jam)


## BOOMERANG: the corners with a ready trap somebody has run onto, and the spring that made them run.
static func _boomerangs(s: RaidBState, moves: Array[RaidBMove]) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for g in moves:
		var u := g.unit
		if not g.back or not u.run or u.ram or u.out or u.corner == g.from:
			continue
		if out.any(func(q: Vector2i) -> bool: return q.x == u.corner):
			continue
		if s.traps.any(func(t: RaidBTrap) -> bool: return t.corner == u.corner and _can_return(t) and t.kind != "FIRE" and not RaidBTraps.is_door(s, t.kind)):
			out.append(Vector2i(u.corner, u.run))
	return out


static func _can_return(t: RaidBTrap) -> bool:
	return not t.cool and not t.wired and not t.returned


## BOOMERANG: the trap on corner `n` catches them on the run and stays ready; once a raid.
static func _come_back(s: RaidBState, n: int, run: int) -> void:
	var times := RaidBCombos.number(s, "BOOMERANG", &"x")
	for t in s.traps:
		if t.corner != n or not _can_return(t):
			continue
		if RaidBCast.of(s, t, times).touches.is_empty():
			return
		s.traps = RaidBTraps.changed(s.traps, func(q: RaidBTrap) -> RaidBTrap: return q.as_returned() if q == t else q)
		var hit := RaidBSpring.spring(s, RaidBUse.trap(n), true, times)
		var us: Array[RaidBUnit] = []
		for i in hit:
			us.append(s.units[i])
		var c := RaidBCombos.happened(s, "BOOMERANG", run, n, NONE, us, NONE)
		if c.trap.is_empty():
			c.trap = t.kind
		return


## A scout that has come to a trap nobody has found yet begins to cut it; not in the dark.
static func _look_for_trap(s: RaidBState, g: RaidBMove, events: Variant) -> void:
	var u := g.unit
	if u.kind != Kind.SCOUT or u.back or u.hold or u.corner == g.from or RaidBTraps.in_dark(s, u.corner):
		return
	var here := s.traps.filter(func(t: RaidBTrap) -> bool: return t.corner == u.corner and not t.cool)
	if here.is_empty() or here[0].found:
		return
	s.traps = RaidBTraps.changed(s.traps, func(t: RaidBTrap) -> RaidBTrap: return t.as_found() if here.has(t) else t)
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
	if RaidBTalents.is_fort(s, u.corner):
		RaidBTalents.note(s, "FORT", "cannot be cut", u.corner)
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


## Whatever lasts only for a while is a step nearer its end.
static func _pass_time(s: RaidBState) -> void:
	if not s.shut_corners.is_empty():
		s.shut_corners = _tick(s.shut_corners)
	if not s.shut_streets.is_empty():
		s.shut_streets = _tick(s.shut_streets)
	if not s.dark.is_empty():
		var dark: Array[RaidBZone] = []
		for z in s.dark:
			if z.age + 1 < z.length:
				dark.append(z.older())
		s.dark = dark
	s.doors = _shorter(s.doors)
	s.fires = _shorter(s.fires)
	s.jams = _shorter(s.jams)
	s.sticky = _shorter(s.sticky)
	# FOAM stays on the ground when it holds nobody any more
	if s.foams.any(func(z: RaidBZone) -> bool: return z.length > 0):
		var foams: Array[RaidBZone] = []
		for z in s.foams:
			foams.append(z.shorter() if z.length else z)
		s.foams = foams
	s.load = maxi(0, s.load - 1)
	if s.traps.any(func(t: RaidBTrap) -> bool: return t.cool > 0):
		s.traps = RaidBTraps.changed(s.traps, func(t: RaidBTrap) -> RaidBTrap: return t.cooling(t.cool - 1) if t.cool else t)


static func _shorter(zones: Array[RaidBZone]) -> Array[RaidBZone]:
	if zones.is_empty():
		return zones
	var out: Array[RaidBZone] = []
	for z in zones:
		if z.length > 1:
			out.append(z.shorter())
	return out


static func _tick(shut: Dictionary[int, int]) -> Dictionary[int, int]:
	var out: Dictionary[int, int] = {}
	for k in shut:
		if shut[k] > 1:
			out[k] = shut[k] - 1
	return out


## TRIPWIRES: the wired trap, when it is set, springs on the first unit it would touch.
static func _trip(s: RaidBState, events: Variant) -> void:
	var t := RaidBTraps.wired(s)
	if t == null or t.cool or not RaidBTargets.trips(s, t):
		return
	if events == null:
		RaidBSpring.spring(s, RaidBUse.trap(t.corner))
		return
	var play := RaidBPlaying.wired(s, t)
	var hit := RaidBSpring.spring(s, RaidBUse.trap(t.corner))
	var lost := play.tripped(s)
	events.append({"type": "sprung", "n": t.corner, "kinds": [t.kind], "us": hit, "lose": lost.x, "most": lost.y})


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
			u.over = NONE
			if u.corner >= 0:
				after.append(u.id)
		var lost := RaidBCrew.unlaid(s, i)
		RaidBCrew.lose_place(s, i)
		RaidBTalents.settle(s)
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
			if not u.out and u.corner >= 0 and p.corners.has(u.corner):
				return true
	return false
