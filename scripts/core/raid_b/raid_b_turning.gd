class_name RaidBTurning
extends RefCounted
## Whoever is sent back: who goes, how far, whom they take along, what a truck does on the way; and what the dark does.

const Kind := RaidBUnit.Kind


## Those of `list` who can be sent back: a truck only when `trucks`, and nobody who hears a free commander (one who is sent back too says nothing).
static func movable(s: RaidBState, list: Array[RaidBUnit], trucks: bool = false) -> Array[RaidBUnit]:
	var silent: Array[RaidBUnit] = []
	for u in list:
		if u.kind == Kind.COMMANDER and RaidBWalk.hears(s, u, list) == null:
			silent.append(u)
	return list.filter(func(u: RaidBUnit) -> bool: return (trucks or u.kind != Kind.TRUCK) and RaidBWalk.hears(s, u, silent) == null)


## Sends units back `n` blocks; whatever they were doing is dropped. `wave`: the order they follow (0: a new one). `all`: trucks and those who hear the commander too. `run`: the spring that made them run. Returns who went.
static func turn(s: RaidBState, list: Array[RaidBUnit], n: int, wave: int = 0, all: bool = false, run: int = 0) -> Array[RaidBUnit]:
	var go := list if all else movable(s, list)
	if not wave:
		s.wave += 1
		wave = s.wave
	for u in go:
		u.herd = false
		u.lone = false
		u.passes = false
		u.run = run
		u.ram = 0
		u.turned = true
		u.aim_street = RaidBMap.NONE
		u.aim_corner = RaidBMap.NONE
		u.back = maxi(n, u.back)
		u.turn = n
		u.wave = wave
		u.stop_smashing()
		u.over = RaidBMap.NONE
		if u.cut:
			u.cut = 0
			s.traps = RaidBTraps.changed(s.traps, func(t: RaidBTrap) -> RaidBTrap: return t.as_found(false) if t.corner == u.corner else t)
	return go


## Blocks a REVOLVING DOOR turns them back.
static func door_back(s: RaidBState) -> int:
	return s.rules.at_rank(s.rules.door_back, s.rank("DOOR"))


## Something shut stands before this one on its usual way, or it is busy smashing a roadblock.
static func is_stopped(s: RaidBState, u: RaidBUnit) -> bool:
	if u.back or u.corner < 0:
		return false
	if u.smash_street >= 0 and not u.climbs:
		return true
	var i := s.map.field(s, u.way_key()).next(u.corner)
	return i >= 0 and (s.shut_corners.has(s.map.to[i]) or s.shut_streets.has(s.map.by[i]))


## The first roadblock a truck would pass on this way back, `v` blocks back at most: (street, the corner it rams it from, blocks to there); street -1: none. One in the street itself, or one at a corner it comes to; never a STEEL GATE.
static func ramming(s: RaidBState, trail: RaidBTrail, v: int) -> Vector3i:
	var m := s.map
	var t := trail
	var i := 0
	while t != null and i <= v:
		for k in range(m.first[t.corner], m.first[t.corner + 1]):
			var e := m.by[k]
			if s.blocks.has(e) and not m.steel[e] and (i or t.before != null and m.to[k] == t.before.corner):
				return Vector3i(e, t.corner, i)
		i += 1
		t = t.before
	return Vector3i(RaidBMap.NONE, RaidBMap.NONE, 0)


## The end of a HIJACK: the truck is out and stands as a roadblock in the last street it drove, unless that would shut them out. `broken`: roadblocks smashed in this step.
static func park(s: RaidBState, u: RaidBUnit, broken: PackedInt32Array) -> void:
	u.out = true
	u.ram = 0
	var e := u.last_street
	if e < 0 or s.blocks.has(e) and not broken.has(e) or s.shut.has(e):
		return
	var was := s.blocks
	var blocks := was.duplicate()
	blocks.append(e)
	blocks.sort()
	s.blocks = blocks
	if RaidBPlacing.sealed(s) != null:
		s.blocks = was


## A truck that comes into a BLACKOUT, or stands where one falls, stands still, once for each.
static func blind(s: RaidBState, u: RaidBUnit) -> void:
	var here := s.dark.filter(func(z: RaidBZone) -> bool: return z.area.has(u.corner))
	if here.all(func(z: RaidBZone) -> bool: return RaidBCombos.is_caught(u, "BLIND", z.spring)):
		return
	var caught := u.caught.duplicate()
	for z: RaidBZone in here:
		caught.append("BLIND%d" % z.spring)
	u.caught = caught
	u.jam += s.rules.blind


## RADIO SILENCE: a free commander stands in the dark and somebody near would have heard it. Once for each BLACKOUT.
static func silence(s: RaidBState) -> void:
	for z in s.dark:
		if z.mute:
			continue
		var c: RaidBUnit = null
		for u in s.units:
			if u.kind == Kind.COMMANDER and u.is_free() and z.area.has(u.corner):
				c = u
				break
		if c == null:
			continue
		var h := s.map.hop(c.corner)
		if not s.units.any(func(u: RaidBUnit) -> bool: return u != c and not u.out and u.corner >= 0 and h[u.corner] <= s.rules.command):
			continue
		var more := RaidBCombos.number(s, "SILENCE", &"n")
		var dark: Array[RaidBZone] = []
		for q in s.dark:
			if q.spring == z.spring:
				q = q.copy()
				q.mute = true
				q.length += more
			dark.append(q)
		s.dark = dark
		RaidBCombos.happened(s, "SILENCE", z.spring, c.corner, RaidBMap.NONE, [c], z.length - z.age)
