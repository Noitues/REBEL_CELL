class_name RaidBPlacing
extends RefCounted
## What goes up in the streets, and what is taken back: roadblocks, our STEEL GATES, a roadblock that moves. Every move
## returns "" when it is done, or why not. RAID_RULES.md 5.

const NOT_NOW := RaidBCrew.NOT_NOW
const Phase := RaidBState.Phase
const Kind := RaidBUnit.Kind
const FAR := RaidBWays.FAR
const THEY_WALK := "They walk. One held roadblock and one held trap a round can still go up."
const _SEALED := "That seals the map. They need one way through."
const _GATE_STAYS := "The STEEL GATE stays where it is."
const _BLOCKED := "There is a roadblock here."


## Takes back the last move of this planning.
static func undo(s: RaidBState) -> String:
	if s.phase != Phase.PLAN or s.undo.is_empty():
		return "Nothing to take back."
	s.undo.pop_back().back(s)
	return ""


## What street `e` says to a new roadblock now: "" when it can go up.
static func no_block(s: RaidBState, e: int) -> String:
	var no := _none_left(s, e)
	return no if no != "" else no_room(s, e)


## A roadblock on street `e`: while we plan, or, once a round, one held back while they walk. Again on a new one: takes it back (planning only).
static func block(s: RaidBState, e: int) -> String:
	var run := s.phase == Phase.RUN
	if s.phase != Phase.PLAN and not run:
		return NOT_NOW
	if s.blocks.has(e) and not s.map.steel[e]:
		return _take_back(s, e)
	var no := no_block(s, e)
	if no != "":
		return no
	var thrown := run and s.market > 0
	var play := RaidBPlaying.new(s, "the MARKET" if thrown else "a held ROADBLOCK", "WALL", RaidBMap.NONE, e) if run else null
	var pass_by := passing(s, e) if run else ([] as Array[RaidBPassing])
	if run and not s.quiet and not s.again:
		play.nearly(RaidBMisses.of_block(s, e, pass_by))
	if thrown:
		s.thrown = _with(s.thrown, e, false)
		_hold_beside(s, e, s.rules.thrown_hold)
	elif run:
		# COUNTERWEIGHT: right behind them, and as often as they like
		if RaidBTalents.is_behind(s, e):
			RaidBTalents.note(s, "W_COUNTER", "behind them", RaidBMap.NONE, e)
		else:
			s.live_block = true
	else:
		save(s)
	s.blocks = _with(s.blocks, e)
	s.placed_blocks = _with(s.placed_blocks, e, false)
	var place := RaidBMap.NONE if thrown else _brick_for(s, e)
	if thrown:
		s.market -= 1
	elif place >= 0:
		_add_brick(s, place, -1)
		var at := s.brick_at.duplicate()
		at[e] = place
		s.brick_at = at
	else:
		if s.spare_blocks >= s.hand_blocks:
			s.spare_blocks -= 1
			s.hired = _with(s.hired, e, false)
		s.hand_blocks -= 1
	if s.map.lane[e] != RaidBHold.YOURS:
		s.outside += 1
	if run:
		_slam(s, e, pass_by, "market" if thrown else "held")
		play.done(s)
	return ""


## Why the roadblock on street `e` cannot be moved now, wherever to, or "".
static func no_move(s: RaidBState, e: int) -> String:
	if s.phase != Phase.RUN:
		return "Roadblocks move only while they walk."
	if not s.blocks.has(e):
		return "No roadblock here."
	if s.map.steel[e]:
		return _GATE_STAYS
	if _free_moves(s) > 0:
		return ""
	var places := RaidBCrew.places_at(s, e)
	for q in _gunners(s):
		if places.has(RaidBCrew.place_of(s, q)):
			return ""
	return _no_moves_left(s)


## Why the roadblock of street `e` cannot go to street `to` now, or "". As far from them as any other.
static func no_drive(s: RaidBState, e: int, to: int) -> String:
	var most := moves(s)
	if s.phase != Phase.RUN or most < 1:
		return "Roadblocks move only while they walk."
	if s.moved >= most:
		return "You have moved %d this round." % most
	if s.is_last() and _gunner_for(s, e, to).is_empty() and _free_moves(s) < 1:
		return _no_moves_left(s)
	if not s.blocks.has(e):
		return "No roadblock here."
	if s.map.steel[e]:
		return _GATE_STAYS
	if s.blocks.has(to):
		return _BLOCKED
	if to < 0 or to >= s.map.ends.size():
		return "No such street."
	var far := drive_far(s)
	if apart(s.map, e, to) > far:
		return "Too far: a roadblock moves %s at most." % RaidBNames.blocks(far)
	# as if it stood nowhere while it is on its way
	var was := s.blocks
	var out := _counts_outside(s, e)
	s.blocks = _without(was, e)
	s.outside -= out
	var no := _no_new_block(s, to, 0 if _loose_hold(s) else _nearest(s, to))
	s.blocks = was
	s.outside += out
	return no


## Puts the roadblock of street `e` on street `to`, while they walk.
static func drive(s: RaidBState, e: int, to: int) -> String:
	var no := no_drive(s, e, to)
	if no != "":
		return no
	var gunner := _gunner_for(s, e, to)
	var play := RaidBPlaying.new(s, "a moved ROADBLOCK", "WALL", RaidBMap.NONE, to)
	s.outside -= _counts_outside(s, e)
	s.blocks = _without(s.blocks, e)
	var pass_by := passing(s, to)
	s.blocks = _with(s.blocks, to)
	for u in s.units:
		if u.smash_street == e:
			u.stop_smashing()
	if s.map.lane[to] != RaidBHold.YOURS:
		s.outside += 1
	s.moved += 1
	if s.hired.has(e):
		s.hired = PackedInt32Array(Array(s.hired).map(func(x: int) -> int: return to if x == e else x))
	if gunner != "":
		var gunned := s.gunned.duplicate()
		gunned.append(gunner)
		s.gunned = gunned
	var hold := _loose_hold(s)
	if hold:
		_hold_beside(s, to, hold)
	_slam(s, to, pass_by, "moved")
	play.done(s)
	return ""


static func _loose_hold(s: RaidBState) -> int:
	return s.rules.at_rank(s.rules.loose_hold, s.rank("LOOSE")) if s.has_upgrade("LOOSE") else 0


## 1 when the roadblock on street `e` is one of those counted in the DMZ.
static func _counts_outside(s: RaidBState, e: int) -> int:
	return 1 if s.map.lane[e] != RaidBHold.YOURS and s.outside > 0 else 0


## Why street `e` can take no new roadblock, whether or not one is left, or "".
static func no_room(s: RaidBState, e: int) -> String:
	return _no_new_block(s, e, _nearest(s, e))


## Why the STEEL GATE on street `e` cannot be opened or shut now, or "".
static func no_gate(s: RaidBState, e: int) -> String:
	var g := gate_at(s, e)
	if g == null:
		return "No STEEL GATE here."
	if s.phase != Phase.PLAN and s.phase != Phase.RUN:
		return NOT_NOW
	if not g.open:
		if _shut_of(s, g).is_empty():
			return "The truck broke it open."
		return "" if g.opens > 0 else "You have opened it already this round."
	if g.shuts < 1:
		return "You have shut it already this round."
	var walk := walk_from(s)
	var near := FAR
	for x in g.streets:
		near = mini(near, mini(walk[s.map.ends[x].x], walk[s.map.ends[x].y]))
	if s.phase == Phase.PLAN and near < s.rules.ahead:
		return too_near(s, near)
	return _SEALED if _sealed_with(s, g.streets) != null else ""


## Whether a roadblock could go up while they walk: thrown by the MARKET, or one held back.
static func has_one(s: RaidBState) -> bool:
	return s.market > 0 or left(s) > 0 and (not s.live_block or s.has_upgrade("MINUTE"))


## Roadblocks in hand, those of the SAPPERs among them.
static func left(s: RaidBState) -> int:
	var n := s.hand_blocks
	for v in s.bricks:
		n += v
	return n


## Opens or shuts the STEEL GATE on street `e`, all its streets at once. One a truck broke open stays open.
static func gate(s: RaidBState, e: int) -> String:
	var no := no_gate(s, e)
	if no != "":
		return no
	var g := gate_at(s, e)
	var run := s.phase == Phase.RUN
	var play := RaidBPlaying.new(s, "the STEEL GATE", "GATE", RaidBMap.NONE, e) if run else null
	if not run:
		save(s)
	var streets := g.streets if g.open else _shut_of(s, g)
	var gates := s.gates.duplicate()
	gates[gates.find(g)] = RaidBGate.new(streets, not g.open, g.opens - (0 if g.open else 1), g.shuts - (1 if g.open else 0))
	s.gates = gates
	var blocks := s.blocks
	for x in streets:
		blocks = _with(blocks, x) if g.open else _without(blocks, x)
	s.blocks = blocks
	for u in s.units:
		if u.smash_street >= 0 and streets.has(u.smash_street):
			u.stop_smashing()
	if run and g.open:
		_jam_gate(s, g, streets)
	if run:
		play.done(s)
	return ""


## The STEEL GATE street `e` belongs to, or null.
static func gate_at(s: RaidBState, e: int) -> RaidBGate:
	for g in s.gates:
		if g.streets.has(e):
			return g
	return null


## Remembers how things are, to take the next move back.
static func save(s: RaidBState) -> void:
	s.undo.append(RaidBUndo.new(s))


## What still stands on street `e` from an earlier raid, as long as it leaves them a way through.
static func leave_standing(s: RaidBState, e: int) -> void:
	if _cannot_stand(s, e, s.rules.ahead) == "":
		s.blocks = _with(s.blocks, e)


## Blocks of walking from the nearest unit in the streets to every corner, as the streets stand: behind a roadblock is farther away.
static func walk_from(s: RaidBState) -> PackedInt32Array:
	var from := PackedInt32Array()
	for u in s.units:
		if not u.out and u.corner >= 0 and not from.has(u.corner):
			from.append(u.corner)
	from.sort()
	return s.map.walk_from(from, s.blocks, s.shut)


## Somebody who could no longer get where they are going, or, in the last raid, from that site on to our HQ; null when all can.
static func sealed(s: RaidBState) -> RaidBUnit:
	for u in s.units:
		if u.out:
			continue
		if s.map.field(s, u.way_key()).d[u.spot()] >= FAR:
			return u
		if u.goal >= 0 and s.map.field(s, u.way_key() % 3).d[u.goal] >= FAR:
			return u
	for g in s.standing():
		if s.map.field(s, 0).d[g.corner] >= FAR:
			return s.units[0]
	return null


## Who is about to pass street `e`: it lies on their way, a few blocks ahead at most.
static func passing(s: RaidBState, e: int) -> Array[RaidBPassing]:
	var out: Array[RaidBPassing] = []
	var a := s.map.ends[e].x
	var b := s.map.ends[e].y
	for u in s.units:
		if u.out or u.corner < 0 or u.back or mini(s.map.hop(a)[u.corner], s.map.hop(b)[u.corner]) >= s.rules.soon:
			continue
		var way := RaidBAhead.route(s, u)
		for i in range(1, mini(way.size() - 1, s.rules.soon) + 1):
			if way[i - 1] == a and way[i] == b or way[i - 1] == b and way[i] == a:
				out.append(RaidBPassing.new(u, way))
				break
	return out


static func _take_back(s: RaidBState, e: int) -> String:
	if s.phase == Phase.RUN or not s.placed_blocks.has(e):
		return "This one stays where it is."
	save(s)
	s.blocks = _without(s.blocks, e)
	s.placed_blocks = _without(s.placed_blocks, e)
	if s.brick_at.has(e):
		_add_brick(s, s.brick_at[e], 1)
		var at := s.brick_at.duplicate()
		at.erase(e)
		s.brick_at = at
	else:
		s.hand_blocks += 1
		if s.hired.has(e):
			s.spare_blocks += 1
			s.hired = _without(s.hired, e)
	if s.map.lane[e] != RaidBHold.YOURS:
		s.outside -= 1
	return ""


## Why no roadblock may go up on street `e` for want of one, or "".
static func _none_left(s: RaidBState, e: int) -> String:
	var run := s.phase == Phase.RUN
	var minute := s.has_upgrade("MINUTE")
	if run and s.market > 0:
		return ""
	if run and s.live_block and not minute and not RaidBTalents.is_behind(s, e):
		return THEY_WALK
	if not run and minute and s.placed_blocks.size() >= s.rules.minute_blocks:
		return "LAST MINUTE: only %s while you plan. The rest while they walk." % Counted.of(s.rules.minute_blocks, "roadblock")
	if s.hand_blocks > 0 or _brick_for(s, e) >= 0:
		return ""
	for i in s.bricks.size():
		if s.bricks[i] > 0:
			return "Only the SAPPER has a roadblock left, for the streets of the %s." % RaidBNames.place(s, RaidBCrew.place_now(s, i))
	return "You held no roadblock back." if run else "No roadblock left. Click a new one to take it back."


static func _no_new_block(s: RaidBState, e: int, near: int) -> String:
	var no := _cannot_stand(s, e, near)
	if no != "" or s.map.lane[e] == RaidBHold.YOURS:
		return no
	return no_ground(s, s.map.lane[e], false, RaidBCrew.places_at(s, e), RaidBTalents.more_on(s, "DMZ", e))


## Why nothing may go on ground of this kind (RaidBHold), or "". `free`: pieces there that do not count. `places`: whose streets these are in the last raid. `more`: pieces that may go there on top.
static func no_ground(s: RaidBState, whose: int, free: bool, places: PackedInt32Array, more: int) -> String:
	if whose == RaidBHold.YOURS:
		return ""
	if whose == RaidBHold.CORP:
		return "Corp ground. Pieces go on your own blocks or in the DMZ."
	var hacker := s.skill == "HACKER" or s.is_last() and not RaidBCrew.on_duty(s, "HACKER", places).is_empty()
	if s.rules.outside + (s.rules.scavenge if hacker else 0) + more - s.outside < 1 and not free:
		return "No more in the DMZ: %s a raid." % Counted.of(s.outside, "piece")
	return ""


## Why a roadblock cannot stand on street `e`, whose ground it is left aside, or "".
static func _cannot_stand(s: RaidBState, e: int, near: int) -> String:
	var m := s.map
	if e < 0 or e >= m.ends.size():
		return "No such street."
	if m.dead[e]:
		return "This street is gone for good."
	if m.closed[e]:
		return "This street is closed: nobody gets through."
	if s.shut.has(e):
		return "The container shuts this street."
	if m.steel[e]:
		return "Your STEEL GATE stands here."
	if s.blocks.has(e):
		return _BLOCKED
	var walk := walk_from(s)
	var d := mini(walk[m.ends[e].x], walk[m.ends[e].y])
	if d < near:
		return too_near(s, d)
	var u := _sealed_with(s, PackedInt32Array([e]))
	if u == null:
		return ""
	return "The truck would have no way through." if u.kind == Kind.TRUCK else _SEALED


## How near to a unit a roadblock may go up: right at them when the MARKET throws it or with LAST MINUTE, while they walk, and at any time behind them with COUNTERWEIGHT.
static func _nearest(s: RaidBState, e: int) -> int:
	return 0 if s.phase == Phase.RUN and (s.market > 0 or s.has_upgrade("MINUTE")) or RaidBTalents.is_behind(s, e) else s.rules.ahead


## Why nothing may go up `d` blocks from the nearest unit.
static func too_near(s: RaidBState, d: int) -> String:
	return "%s. Pieces go at least %s of walking from every unit." % ["A unit stands here" if d < 1 else "A unit is 1 block away", RaidBNames.blocks(s.rules.ahead)]


static func _sealed_with(s: RaidBState, streets: PackedInt32Array) -> RaidBUnit:
	if _is_spare(s, streets):
		return null
	var was := s.blocks
	var blocks := was
	for e in streets:
		blocks = _with(blocks, e)
	s.blocks = blocks
	var u := sealed(s)
	s.blocks = was
	return u


## Whether everybody `sealed` asks about gets there now by a way over none of `streets`: then nothing on those can seal the map, and no other way has to be looked for.
static func _is_spare(s: RaidBState, streets: PackedInt32Array) -> bool:
	for u in s.units:
		if u.out:
			continue
		if not _goes_round(s.map.field(s, u.way_key()), u.spot(), streets):
			return false
		if u.goal >= 0 and not _goes_round(s.map.field(s, u.way_key() % 3), u.goal, streets):
			return false
	for g in s.standing():
		if not _goes_round(s.map.field(s, 0), g.corner, streets):
			return false
	return true


static func _goes_round(f: RaidBField, from: int, streets: PackedInt32Array) -> bool:
	if f.d[from] >= FAR:
		return false
	var way := f.streets_from(from)
	for e in streets:
		if way.has(e):
			return false
	return true


static func _shut_of(s: RaidBState, g: RaidBGate) -> PackedInt32Array:
	var out := PackedInt32Array()
	for e in g.streets:
		if s.blocks.has(e):
			out.append(e)
	return out


## A SAPPER's own roadblock for street `e` in the last raid: the place whose it is, or -1.
static func _brick_for(s: RaidBState, e: int) -> int:
	for i in s.bricks.size():
		if s.bricks[i] > 0 and RaidBCrew.places_at(s, e).has(RaidBCrew.place_now(s, i)):
			return i
	return -1


static func _add_brick(s: RaidBState, i: int, n: int) -> void:
	var bricks := s.bricks.duplicate()
	bricks[i] += n
	s.bricks = bricks


## How many roadblocks may move this round.
static func moves(s: RaidBState) -> int:
	var r := s.rules
	var gunners := RaidBCrew.on_duty(s, "GUNNER").size() if s.is_last() else 1 if s.skill == "GUNNER" else 0
	return r.drives + r.garage * int(s.sites.get("GARAGE", 0)) + r.gunner_drives * gunners + (r.loose if s.has_upgrade("LOOSE") else 0)


## The moves left that are nobody's own.
static func _free_moves(s: RaidBState) -> int:
	var own := s.rules.gunner_drives * RaidBCrew.on_duty(s, "GUNNER").size() if s.is_last() else 0
	return maxi(0, moves(s) - own - (s.moved - s.gunned.size()))


## The last raid: the GUNNERS who may still move one more in their streets.
static func _gunners(s: RaidBState, places: PackedInt32Array = []) -> Array[RaidBPerson]:
	if not s.is_last():
		return []
	return RaidBCrew.on_duty(s, "GUNNER", places).filter(func(q: RaidBPerson) -> bool: return s.gunned.count(q.sign) < s.rules.gunner_drives)


## The GUNNER of the last raid whose own move from street `e` to street `to` would be, or "".
static func _gunner_for(s: RaidBState, e: int, to: int) -> String:
	if not s.is_last() or e < 0 or to < 0:
		return ""
	var both := PackedInt32Array()
	for i in RaidBCrew.places_at(s, to):
		if RaidBCrew.places_at(s, e).has(i):
			both.append(i)
	if both.is_empty():
		return ""
	var l := _gunners(s, both)
	return "" if l.is_empty() else l[0].sign


static func _no_moves_left(s: RaidBState) -> String:
	var who := PackedStringArray()
	var where := PackedStringArray()
	for q in _gunners(s):
		who.append(q.sign)
		where.append(RaidBNames.place(s, RaidBCrew.place_of(s, q)))
	if who.is_empty():
		return "You have moved %d this round." % s.moved
	return "Only %s may move one more, in the streets of the %s." % [" and ".join(who), " and ".join(where)]


## How many blocks a roadblock moves at most.
static func drive_far(s: RaidBState) -> int:
	return s.rules.loose_far if s.has_upgrade("LOOSE") else s.rules.drive_far


## How many blocks street `b` is from street `a`: 1 when they meet.
static func apart(m: RaidBMap, a: int, b: int) -> int:
	var h := m.hop(m.ends[a].x)
	var k := m.hop(m.ends[a].y)
	return 1 + mini(mini(h[m.ends[b].x], h[m.ends[b].y]), mini(k[m.ends[b].x], k[m.ends[b].y]))


## Whoever stands at an end of street `e` is held.
static func _hold_beside(s: RaidBState, e: int, steps: int) -> void:
	for u in s.units:
		if not u.out and u.corner >= 0 and not u.back and (u.corner == s.map.ends[e].x or u.corner == s.map.ends[e].y):
			u.stick(steps)


## A roadblock has gone up on street `e` while they walk. SPILL first, for a bike about to ride into it and those right behind; then SLAMMED SHUT for the rest.
static func _slam(s: RaidBState, e: int, pass_by: Array[RaidBPassing], how: String) -> void:
	var id := RaidBCombos.began(s, RaidBDeed.new("WALL", how))
	var done: Array[RaidBUnit] = []
	var bikes: Array[RaidBUnit] = []
	for q in pass_by:
		if q.unit.kind == Kind.BIKE:
			bikes.append(q.unit)
	if not bikes.is_empty():
		var n := RaidBCombos.number(s, "SPILL", &"n")
		var hit: Array[RaidBUnit] = bikes.filter(func(u: RaidBUnit) -> bool: return u.stick(n))
		var behind: Array[RaidBUnit] = []
		for q in pass_by:
			if q.unit.kind != Kind.BIKE and bikes.any(func(k: RaidBUnit) -> bool: return q.way.slice(0, 3).has(k.corner)):
				if q.unit.stick(RaidBCombos.number(s, "SPILL", &"b")):
					behind.append(q.unit)
		done = bikes + behind
		if not hit.is_empty():
			RaidBCombos.happened(s, "SPILL", id, RaidBMap.NONE, e, hit + behind, n)
	if pass_by.size() >= s.rules.slam:
		var n := RaidBCombos.number(s, "SLAMMED", &"n")
		var units: Array[RaidBUnit] = []
		for q in pass_by:
			if not done.has(q.unit) and q.unit.stick(n):
				units.append(q.unit)
		if not units.is_empty():
			RaidBCombos.happened(s, "SLAMMED", id, RaidBMap.NONE, e, units, n)
	for c in s.shut:
		RaidBSpring.box_in(s, c, e, id)


## GATE JAM: a STEEL GATE shut on a crowd.
static func _jam_gate(s: RaidBState, g: RaidBGate, streets: PackedInt32Array) -> void:
	var m := s.map
	var near := RaidBCombos.number(s, "GATEJAM", &"r")
	var crowd: Array[RaidBUnit] = []
	for u in s.units:
		if u.out or u.corner < 0 or RaidBWalk.in_place(m, u):
			continue
		var h := m.hop(u.corner)
		for e in streets:
			if mini(h[m.ends[e].x], h[m.ends[e].y]) <= near:
				crowd.append(u)
				break
	if crowd.size() < s.rules.crowd:
		return
	var deed := RaidBDeed.new("GATE")
	deed.street = g.streets[0]
	var id := RaidBCombos.began(s, deed)
	var n := RaidBCombos.number(s, "GATEJAM", &"n")
	crowd = crowd.filter(func(u: RaidBUnit) -> bool: return u.stick(n))
	if not crowd.is_empty():
		RaidBCombos.happened(s, "GATEJAM", id, RaidBMap.NONE, streets[0], crowd, n)


static func _with(l: PackedInt32Array, e: int, by_number: bool = true) -> PackedInt32Array:
	var out := l.duplicate()
	out.append(e)
	if by_number:
		out.sort()
	return out


static func _without(l: PackedInt32Array, e: int) -> PackedInt32Array:
	var out := l.duplicate()
	out.remove_at(out.find(e))
	return out
