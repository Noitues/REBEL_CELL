class_name RaidBCast
extends RefCounted
## What a trap would do to whom if it sprang now: the one place that says it. Only those it changes something for.

const Kind := RaidBUnit.Kind
## The unit a trap holds so many times longer.
const _TWICE: Dictionary[String, Kind] = {"FOAM": Kind.TRUCK, "JAM": Kind.BIKE}

var corners: PackedInt32Array = []
var length: int = 0
var touches: Array[RaidBTouch] = []
## CAR FIRE: corners and steps it shuts, the FOAM it takes along, roadblocks that burn and how long, trucks that would have smashed one meanwhile.
var fire: PackedInt32Array = []
var fire_length: int = 0
var pools: Array[RaidBZone] = []
## WRECKER: the streets it shuts instead of its corners.
var streets: PackedInt32Array = []
var walls: PackedInt32Array = []
var wall_length: int = 0
var balked: Array[RaidBUnit] = []
## BLACKOUT: what it makes dark, and what was dark there already.
var dark: RaidBZone = null
var joins: Array[RaidBZone] = []


## Trap `t` now, `times` as long.
static func of(s: RaidBState, t: RaidBTrap, times: int = 1) -> RaidBCast:
	var c := RaidBCast.new()
	c.corners = RaidBTraps.reach(s, t)
	c.length = RaidBTraps.length(s, t) * times
	var all := s.on_map()
	var scout: RaidBUnit = null
	for u in all:
		if scout == null and _is_busy(s, t, u):
			scout = u
	if t.kind == "FIRE":
		c.streets = RaidBShapes.streets(s, t)
		c._burn(s, all, scout)
	elif t.kind == "DARK":
		c._darken(s, t, all, scout)
	elif not all.is_empty():
		c._catch(s, t, all, scout)
	return c


## The units it changes something for.
func units() -> Array[RaidBUnit]:
	var out: Array[RaidBUnit] = []
	for q in touches:
		out.append(q.unit)
	return out


## The farthest FALSE ORDERS throw a unit.
static func throw_limit(s: RaidBState, u: RaidBUnit) -> int:
	return s.rules.throw_bike if u.kind == Kind.BIKE else s.rules.throw_far


## A scout cutting another trap near enough to this one.
static func _is_busy(s: RaidBState, t: RaidBTrap, u: RaidBUnit) -> bool:
	return u.kind == Kind.SCOUT and u.cut > 0 and u.corner != t.corner and s.map.hop(t.corner)[u.corner] <= RaidBCombos.number(s, "BUSY", &"r")


func _put(u: RaidBUnit, much: int, combo: String = "", via: String = "", out: bool = false) -> RaidBTouch:
	var q := RaidBTouch.new(u, much, combo, via, out)
	touches.append(q)
	return q


func _burn(s: RaidBState, all: Array[RaidBUnit], scout: RaidBUnit) -> void:
	var m := s.map
	pools = RaidBTraps.touching(m, s.foams, corners)
	fire = corners if streets.is_empty() else PackedInt32Array()
	fire_length = length
	if not pools.is_empty():
		var lists: Array[PackedInt32Array] = [corners]
		for z in pools:
			lists.append(z.area)
		fire = PackedInt32Array(Array(RaidBTraps.joined(lists)).filter(func(n: int) -> bool: return not m.is_place(n) and _burns_at(n)))
		fire_length += RaidBCombos.number(s, "WILDFIRE", &"n")
	for e in s.blocks:
		if corners.has(m.ends[e].x) or corners.has(m.ends[e].y):
			walls.append(e)
	wall_length = length + RaidBCombos.number(s, "BARRICADE", &"n")
	if not walls.is_empty():
		balked = all.filter(func(u: RaidBUnit) -> bool: return _is_balked(s, u))
	for u in all:
		if u == scout:
			_put(u, 0, "BUSY", "", true)
		elif u.kind == Kind.TRUCK and u.smash_street >= 0 and not u.climbs and walls.has(u.smash_street):
			_put(u, 0, "BACKFIRE", "", true)
		elif not pools.is_empty() and fire.has(u.corner) and u.hold < fire_length:
			_put(u, fire_length, "WILDFIRE")


## WRECKER's fire leaves its own corners open, but for those the FOAM it takes along covered.
func _burns_at(n: int) -> bool:
	return streets.is_empty() or not corners.has(n) or pools.any(func(z: RaidBZone) -> bool: return z.area.has(n))


## A truck that would come to one of the burning roadblocks before it has burned down.
func _is_balked(s: RaidBState, u: RaidBUnit) -> bool:
	if u.kind != Kind.TRUCK or u.back or u.smash_street >= 0 and walls.has(u.smash_street):
		return false
	var way := RaidBAhead.route(s, u)
	for i in range(1, mini(way.size() - 1, wall_length - u.hold) + 1):
		if walls.has(s.map.street_between(way[i - 1], way[i])):
			return true
	return false


func _darken(s: RaidBState, t: RaidBTrap, all: Array[RaidBUnit], scout: RaidBUnit) -> void:
	var m := s.map
	var beat := RaidBTraps.beat(s, t)
	joins = RaidBTraps.touching(m, s.dark, corners)
	dark = RaidBZone.new(t.corner, corners, length)
	dark.skip = beat.x
	dark.every = beat.y
	if not joins.is_empty():
		var lists: Array[PackedInt32Array] = [corners]
		# of all that join, the one that slows most
		var top := joins[0]
		for z: RaidBZone in joins.slice(1) + [dark]:
			if z.skip * top.every > top.skip * z.every:
				top = z
		for z in joins:
			lists.append(z.area)
			dark.length = maxi(dark.length, z.length - z.age)
		dark.length += RaidBCombos.number(s, "CITY", &"n")
		dark.area = RaidBTraps.joined(lists)
		dark.skip = top.skip
		dark.every = top.every
	var lights := _any(corners, m.jam) and not s.dark.any(func(z: RaidBZone) -> bool: return _any(z.area, m.jam))
	for u in all:
		if u == scout:
			_put(u, 0, "BUSY", "", true)
		elif lights and u.jam > 0:
			_put(u, u.jam + s.rules.gridlock * (RaidBCombos.number(s, "SIGNALS", &"x") - 1), "SIGNALS")
		elif dark.area.has(u.corner) and (u.kind == Kind.TRUCK or _is_darker(s, u.corner)):
			_put(u, 0)


## Whether this BLACKOUT would cost a step on corner `n` that those there already do not.
func _is_darker(s: RaidBState, n: int) -> bool:
	var had := s.dark.filter(func(z: RaidBZone) -> bool: return z.area.has(n))
	if had.is_empty():
		return true
	for k in dark.length:
		if k % dark.every < dark.skip and not had.any(func(z: RaidBZone) -> bool: return z.age + k < z.length and (z.age + k) % z.every < z.skip):
			return true
	return false


## JAM, FOAM and FALSE ORDERS.
func _catch(s: RaidBState, t: RaidBTrap, all: Array[RaidBUnit], scout: RaidBUnit) -> void:
	var wider := _wider(s, t)
	var on: Array[RaidBUnit] = []
	var by: Dictionary[int, RaidBWider] = {}
	for u in all:
		if corners.has(u.corner):
			on.append(u)
			continue
		for w in wider:
			if w.corners.has(u.corner):
				by[u.id] = w
				on.append(u)
				break
	var only: RaidBUnit = null
	var side := RaidBMap.NONE
	if s.talented:
		var here := on.filter(func(u: RaidBUnit) -> bool: return corners.has(u.corner) and u != scout)
		if t.kind == "JAM" and RaidBTalents.at(s, "W_DEADSHOT", t.corner):
			only = RaidBShapes.first(s, here)
		on.append_array(_more(s, t, on, here, all))
		side = RaidBShapes.side(s, t)
	var door := RaidBTraps.is_door(s, t.kind)
	var goes: Array[RaidBUnit] = []
	if door or t.kind == "ORDERS":
		goes = RaidBTurning.movable(s, on, t.kind == "ORDERS")
		if t.kind == "ORDERS" and RaidBTalents.at(s, "SWARMTAC", t.corner):
			goes = _swarm(s, goes)
	# as in the browser: whom VETERAN HANDS adds and PINNED holds anyway is told twice
	for u in all:
		for k in maxi(on.count(u), 1 if u == scout else 0):
			if u == scout:
				_put(u, 0, "BUSY", "", true)
			elif only == null or u == only or not corners.has(u.corner):
				_reach(s, t, u, by.get(u.id), side, door, goes, s.rules.deadshot if u == only else 1)


## What one of those it catches gets of it. `w`: the combo that reaches them, if they stand beyond its corners.
func _reach(s: RaidBState, t: RaidBTrap, u: RaidBUnit, w: RaidBWider, side: int, door: bool, goes: Array[RaidBUnit], times: int) -> void:
	var via := w.combo if w != null else ""
	var more := w.more if w != null else 0
	if t.kind == "ORDERS":
		if not u.ram and goes.has(u):
			_order_back(s, t, u, via, more, side if corners.has(u.corner) else RaidBMap.NONE)
	elif door:
		var far := mini(throw_limit(s, u), RaidBTurning.door_back(s) * times + more)
		if goes.has(u) and u.back < far:
			_put(u, far, "", via)
	else:
		_hold(s, t, u, via, more, times)


## Whom talents add: VETERAN HANDS the rest of a group with its last one, EXPOSED LINES everybody held where it works.
func _more(s: RaidBState, t: RaidBTrap, on: Array[RaidBUnit], here: Array[RaidBUnit], all: Array[RaidBUnit]) -> Array[RaidBUnit]:
	if t.kind == "JAM" and RaidBTalents.at(s, "VETHANDS", t.corner):
		return RaidBShapes.came_through(s, t.corner, corners, here.filter(func(u: RaidBUnit) -> bool: return u.corner == t.corner))
	if t.kind == "ORDERS" and RaidBTalents.at(s, "W_LINES", t.corner):
		return all.filter(func(u: RaidBUnit) -> bool: return u.hold > 0 and not on.has(u) and RaidBTalents.at(s, "W_LINES", u.corner))
	return []


## SWARM TACTICS: of those round its corner only every second one goes, the nearest to their goal first.
func _swarm(s: RaidBState, goes: Array[RaidBUnit]) -> Array[RaidBUnit]:
	var near := goes.filter(func(u: RaidBUnit) -> bool: return corners.has(u.corner))
	near.sort_custom(func(a: RaidBUnit, b: RaidBUnit) -> bool:
		var p := RaidBShapes.left(s, a)
		var q := RaidBShapes.left(s, b)
		return p < q if p != q else a.id < b.id)
	return goes.filter(func(u: RaidBUnit) -> bool: return near.find(u) % s.rules.swarm_part == 0 or not near.has(u))


func _hold(s: RaidBState, t: RaidBTrap, u: RaidBUnit, via: String, more: int, times: int) -> void:
	var m := s.map
	var kind := t.kind
	if kind == "FOAM" and u.kind == Kind.BIKE:
		_put(u, 0, "WIPEOUT", via, true)
		return
	var combo := ""
	var v := length * (s.rules.twice if _TWICE[kind] == u.kind else 1) * times
	if kind == "FOAM" and u.kind == Kind.TRUCK:
		combo = "TAILBACK"
		v += RaidBCombos.number(s, combo, &"n")
	elif kind == "FOAM":
		for i in range(m.first[u.corner], m.first[u.corner + 1]):
			if m.slow[m.by[i]]:
				combo = "MUD"
		if combo != "":
			v *= RaidBCombos.number(s, combo, &"x")
	v += more
	if kind == "FOAM" and u.kind != Kind.TRUCK and RaidBTalents.at(s, "NECRO", t.corner):
		if u.goo < v * s.rules.necrosis:
			_put(u, v * s.rules.necrosis, combo, via).slows = true
		return
	if kind == "FOAM" and RaidBTalents.at(s, "AFTER", t.corner):
		v += u.hold
	if u.hold < v:
		_put(u, v, combo, via)


## `side`: the side street it runs down first, or -1: back the way it came.
func _order_back(s: RaidBState, t: RaidBTrap, u: RaidBUnit, via: String, more: int, side: int) -> void:
	var most := throw_limit(s, u)
	if u.kind == Kind.TRUCK and u.hold > 0 and u.held_by == "FOAM":
		_put(u, mini(most, length), "HIJACK", via)
		return
	var combo := ""
	var v := length
	if RaidBTurning.is_stopped(s, u):
		combo = "STAMPEDE"
		v *= RaidBCombos.number(s, combo, &"x")
	elif RaidBTraps.in_dark(s, u.corner):
		combo = "PANIC"
		v += RaidBCombos.number(s, combo, &"n")
	v = mini(most, v + more)
	var trail := RaidBShapes.side_trail(s, t.corner, side, u, v) if side >= 0 else null
	if u.kind != Kind.TRUCK:
		if u.back < v:
			_put(u, v, combo, via).trail = trail
		return
	# a truck rams the first roadblock on its way back, or goes a part of the way
	var aim := RaidBTurning.ramming(s, u.trail if trail == null else trail, v)
	var far := aim.z if aim.x >= 0 else ceili(float(v) / s.rules.truck_part)
	if u.aim_street < 0 and (aim.x >= 0 or u.back < far):
		var q := _put(u, far, combo, via)
		q.aim_street = aim.x
		q.aim_corner = aim.y
		q.trail = trail


## Whom it reaches beyond its own corners.
func _wider(s: RaidBState, t: RaidBTrap) -> Array[RaidBWider]:
	var m := s.map
	var out: Array[RaidBWider] = []
	if t.kind == "JAM" and Array(corners).any(func(n: int) -> bool: return RaidBTraps.in_dark(s, n)):
		var near := m.near(PackedInt32Array([t.corner]), RaidBCombos.number(s, "PINNED", &"r"))
		_widen(s, out, "PINNED", PackedInt32Array(Array(near).filter(func(n: int) -> bool: return RaidBTraps.in_dark(s, n))))
	if t.kind != "ORDERS":
		for e in s.thrown:
			if s.blocks.has(e) and (corners.has(m.ends[e].x) or corners.has(m.ends[e].y)):
				_widen(s, out, "MARKETDAY", m.near(corners, RaidBCombos.number(s, "MARKETDAY", &"r")))
				break
		return out
	for u in s.on_map():
		if u.kind == Kind.COMMANDER and corners.has(u.corner) and RaidBTraps.in_dark(s, u.corner) and not u.back and RaidBWalk.hears(s, u) == null:
			_widen(s, out, "MUTINY", m.near(PackedInt32Array([u.corner]), RaidBCombos.number(s, "MUTINY", &"r")))
			break
	if s.sites.has("RADIO") and m.zone[t.corner] == RaidBHold.DMZ:
		var there := PackedInt32Array()
		for n in m.zone.size():
			if m.zone[n] == RaidBHold.DMZ:
				there.append(n)
		_widen(s, out, "CROSSED", there)
	return out


func _widen(s: RaidBState, out: Array[RaidBWider], combo: String, near: PackedInt32Array) -> void:
	out.append(RaidBWider.new(combo, near, RaidBCombos.number(s, combo, &"n")))


static func _any(a: PackedInt32Array, b: PackedInt32Array) -> bool:
	for n in b:
		if a.has(n):
			return true
	return false
