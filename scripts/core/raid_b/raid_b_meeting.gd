class_name RaidBMeeting
extends RefCounted
## What happens in a step to those who meet somebody or something once all have moved, in the order of RAID_RULES.md 3.5.

const NONE := RaidBMap.NONE


## Everything of one step. `moves`: who has moved; `broken`: roadblocks smashed in it.
static func all(s: RaidBState, moves: Array[RaidBMove], broken: PackedInt32Array, events: Variant) -> void:
	var by: Dictionary[int, RaidBMove] = {}
	for g in moves:
		by[g.unit.id] = g
	if not s.doors.is_empty():
		for g in moves:
			if not g.back and s.doors.any(func(z: RaidBZone) -> bool: return z.area.has(g.unit.corner) and not z.area.has(g.from)):
				RaidBWalk.at_door(s, g.unit, events)
	_stick_to_flies(s, by)
	_pin(s, moves)
	if s.has_upgrade("STICKY"):
		_stick_to_held(s, moves, by)
	for g in moves:
		if g.unit.ram:
			_ram(s, g, by, broken)
	var passed := _pass_on(s, moves, by)
	for g in moves:
		if g.back and not g.unit.ram and not g.unit.out:
			_run_into(s, g, moves, by, events)
	for h: Callable in passed:
		h.call()


## FLYTRAP: whoever bumps into the stuck there, or stands before the shut corner they are on, is stuck too.
static func _stick_to_flies(s: RaidBState, by: Dictionary[int, RaidBMove]) -> void:
	var m := s.map
	for z in s.sticky:
		for u in s.units:
			if not u.is_free() or u.cut or u.smash_street >= 0 or RaidBWalk.in_place(m, u) or RaidBCombos.is_caught(u, "FLYTRAP", z.spring):
				continue
			var g: RaidBMove = by.get(u.id)
			var n := NONE
			if g != null:
				n = u.corner if not g.back and z.area.has(u.corner) else NONE
			else:
				var i := m.field(s, u.way_key()).next(u.corner)
				if i >= 0 and z.area.has(m.to[i]) and s.shut_corners.has(m.to[i]):
					n = m.to[i]
			if n < 0:
				continue
			var h := 0
			for q in s.units:
				if q != u and not q.out and q.corner == n:
					h = maxi(h, q.hold)
			var more := RaidBCombos.number(s, "FLYTRAP", &"n") + (s.rules.sticky_fly if s.has_upgrade("STICKY") else 0)
			if h and u.stick(h + more, "FOAM"):
				RaidBCombos.happened(s, "FLYTRAP", z.spring, n, NONE, [u], u.hold)


## OVERPENETRATION: whoever comes to a corner where a JAM holds is held too.
static func _pin(s: RaidBState, moves: Array[RaidBMove]) -> void:
	var pins := s.jams.filter(func(z: RaidBZone) -> bool: return z.pin > 0)
	if pins.is_empty():
		return
	for g in moves:
		if g.back or RaidBWalk.in_place(s.map, g.unit):
			continue
		for z: RaidBZone in pins:
			if z.area.has(g.unit.corner) and not z.area.has(g.from):
				if g.unit.stick(z.pin, "JAM"):
					g.unit.firm = z.firm
					RaidBTalents.note(s, "PIERCE", "held too", g.unit.corner)
				break


## HANDOFF: the next unit one of them meets goes back in turn, as far, once each. Looked at before they run into each other; returns what is then to be done.
static func _pass_on(s: RaidBState, moves: Array[RaidBMove], by: Dictionary[int, RaidBMove]) -> Array[Callable]:
	var out: Array[Callable] = []
	var met: Array[RaidBUnit] = []
	for g in moves:
		var a := g.unit
		if not g.back or not a.passes or a.out or a.ram or a.herd:
			continue
		for u in s.units:
			if u.wave == a.wave or RaidBCombos.is_caught(u, "HANDOFF", a.run) or not _meets(g, u, by) or RaidBTurning.movable(s, [u], true).is_empty():
				continue
			if not met.has(u):
				met.append(u)
				out.append(_hand_over.bind(s, a, u, a.turn, a.wave, a.run))
			break
	return out


static func _hand_over(s: RaidBState, a: RaidBUnit, u: RaidBUnit, n: int, wave: int, run: int) -> void:
	a.passes = false
	var caught := u.caught.duplicate()
	caught.append("HANDOFF%d" % run)
	u.caught = caught
	RaidBTurning.turn(s, [u], n, wave, true, run)
	u.passes = true
	RaidBTalents.note(s, "HANDOFF", "passed on", u.corner)


## STICKY: whoever walked into somebody held is held as long.
static func _stick_to_held(s: RaidBState, moves: Array[RaidBMove], by: Dictionary[int, RaidBMove]) -> void:
	for g in moves:
		if g.back or g.unit.back:
			continue
		var h := 0
		for u in s.units:
			if not u.out and u.corner == g.unit.corner and not by.has(u.id):
				h = maxi(h, u.hold)
		if h:
			g.unit.stick(h, "FOAM")


## HIJACK: the truck rams whoever it meets, and parks when it is done.
static func _ram(s: RaidBState, g: RaidBMove, by: Dictionary[int, RaidBMove], broken: PackedInt32Array) -> void:
	var a := g.unit
	var hit: Array[RaidBUnit] = s.units.filter(func(u: RaidBUnit) -> bool:
		return u != a and not u.out and u.corner >= 0 and not RaidBCombos.is_caught(u, "HIJACK", a.ram) and _crosses(g, u, by))
	if not hit.is_empty():
		var n := RaidBCombos.number(s, "HIJACK", &"n")
		for u in hit:
			u.stick(n)
		RaidBCombos.happened(s, "HIJACK", a.ram, a.corner, NONE, hit, n)
	if not a.back:
		RaidBTurning.park(s, a, broken)


## STAMPEDE and PASS IT ON: whoever is sent back takes along those on its corner and those it met on the street. Else FALSE ORDERS run them HEAD-ON into each other.
static func _run_into(s: RaidBState, g: RaidBMove, moves: Array[RaidBMove], by: Dictionary[int, RaidBMove], events: Variant) -> void:
	var a := g.unit
	if a.herd or s.has_upgrade("PASS") and not a.lone:
		var met := s.units.filter(func(u: RaidBUnit) -> bool: return u.wave != a.wave and _meets(g, u, by))
		if met.is_empty():
			return
		RaidBTurning.turn(s, met, a.turn, a.wave, true, a.run)
		for u in met:
			u.herd = a.herd
		if events != null:
			events.append({"type": "along", "u": a.id, "us": met.map(func(u: RaidBUnit) -> int: return u.id)})
		return
	if not a.run or a.hold:
		return
	var met := s.units.filter(func(u: RaidBUnit) -> bool: return not RaidBCombos.is_caught(u, "HEADON", a.run) and u.run != a.run and _meets(g, u, by))
	if met.is_empty():
		return
	var n := RaidBCombos.number(s, "HEADON", &"n")
	var both: Array[RaidBUnit] = []
	for q in moves:
		var u := q.unit
		if q.back and u.run == a.run and u.corner == a.corner and not u.hold and not RaidBCombos.is_caught(u, "HEADON", a.run):
			both.append(u)
	both.append_array(met)
	for u in both:
		u.stick(n)
	RaidBCombos.happened(s, "HEADON", a.run, a.corner, NONE, both, n)


static func _meets(g: RaidBMove, u: RaidBUnit, by: Dictionary[int, RaidBMove]) -> bool:
	return u != g.unit and u.is_free() and _crosses(g, u, by)


## Whether `u` stands where the one of move `g` is now, or has just walked the same street the other way.
static func _crosses(g: RaidBMove, u: RaidBUnit, by: Dictionary[int, RaidBMove]) -> bool:
	if u.corner == g.unit.corner:
		return true
	var q: RaidBMove = by.get(u.id)
	return q != null and not q.back and q.from == g.unit.corner and u.corner == g.from
