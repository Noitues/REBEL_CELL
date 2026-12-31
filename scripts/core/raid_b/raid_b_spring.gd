class_name RaidBSpring
extends RefCounted
## Sets a piece off: a trap, a bridge, a container. RAID_RULES.md 6 and 7. Whether it would do anything is asked before (RaidBTargets).

const Kind := RaidBUnit.Kind
const What := RaidBUse.What
const NONE := RaidBMap.NONE
const _YARD := "FREIGHT YARD CONTAINER"
const _DROP := "OVERPASS DROP"
const _BRIDGE := "RAISED BRIDGE"


## Sets `x` off for the player and notes what it bought. Returns "", or why it would do nothing.
static func fire(s: RaidBState, x: RaidBUse) -> String:
	var no := RaidBTargets.why(s, x)
	if no != "":
		return no
	var play: RaidBPlaying
	if x.what == What.TRAP:
		play = RaidBPlaying.new(s, "", "", x.number, NONE)
		play.of_trap(s, RaidBTraps.at(s, x.number))
		play.tells(s, x)
	else:
		var e := x.number if x.what == What.YARD else s.map.spans[x.number]
		var box := x.what == What.YARD or s.map.kinds[e] == RaidBoardCity.Kind.OVERPASS
		play = RaidBPlaying.new(s, _YARD if x.what == What.YARD else _DROP if box else _BRIDGE, "BOX" if box else "BRIDGE", NONE, e)
		play.tells(s, x)
	spring(s, x)
	play.done(s)
	return ""


## Sets `x` off without asking and without a report. `keep`: the trap stays ready (BOOMERANG), `times` as long. Returns the units it touched, by number.
static func spring(s: RaidBState, x: RaidBUse, keep: bool = false, times: int = 1) -> PackedInt32Array:
	if x.what == What.YARD:
		s.could = true
		s.yard -= 1
		return _drop(s, x.number, x.off, RaidBCombos.began(s, RaidBDeed.new("BOX", "yard")))
	if x.what == What.SPAN:
		return _use_span(s, x.number)
	return _spring_trap(s, x.number, [], keep, times)


## The fuse of a CAR FIRE has burned down (SHRAPNEL).
static func light(s: RaidBState, f: RaidBFuse) -> PackedInt32Array:
	s.could = true
	return _go_off(s, f.trap, RaidBCast.of(s, f.trap), f.spring)


## `wide`: the corners it covers together with the one that takes it along (RESONANCE).
static func _spring_trap(s: RaidBState, n: int, wide: PackedInt32Array, keep: bool = false, times: int = 1) -> PackedInt32Array:
	var lies: RaidBTrap = null
	for q in s.traps:
		if q.corner == n and not q.cool:
			lies = q
			break
	if lies == null:
		return []
	s.could = true
	var mates: Array[RaidBTrap] = []
	if not keep and wide.is_empty():
		mates = RaidBShapes.mates(s, lies)
		if not mates.is_empty():
			wide = RaidBTraps.reach(s, lies)
	var t := lies if wide.is_empty() else lies.covering(wide)
	var hit := PackedInt32Array()
	RaidBTalents.note_trap(s, t)
	if RaidBShapes.is_fused(s, t):
		hit = _numbers(RaidBTargets.reached(s, t))
		var id := _use_up(s, lies, keep)
		_stop_cutting(s, n)
		s.fuses = s.fuses + ([RaidBFuse.new(t, s.rules.fuse, id)] as Array[RaidBFuse])
	else:
		var c := RaidBCast.of(s, t, times)
		s.foamed = s.foamed or t.kind == "FOAM"
		hit = _go_off(s, t, c, _use_up(s, lies, keep))
	for q in mates:
		for i in _spring_trap(s, q.corner, wide):
			if not hit.has(i):
				hit.append(i)
	RaidBTalents.follow(s, t.kind)
	return hit


## Trap `t` springs: gone, or, when it springs by itself, to be set again. Returns the number of the spring. `keep`: it stays as it is.
static func _use_up(s: RaidBState, t: RaidBTrap, keep: bool) -> int:
	var deed := RaidBDeed.new(t.kind)
	deed.corner = t.corner
	deed.twin = t.twin
	deed.who = t.who
	deed.place = t.place
	deed.bought = t.bought
	var id := RaidBCombos.began(s, deed)
	if t.wired:
		s.traps = RaidBTraps.changed(s.traps, func(q: RaidBTrap) -> RaidBTrap: return q.set_again(s.rules.at_rank(s.rules.wire_cool, s.rank("WIRES"))) if q == t else q)
	elif not keep:
		s.traps = s.traps.filter(func(q: RaidBTrap) -> bool: return q != t)
		s.fired = s.fired + ([t.as_fired(id)] as Array[RaidBTrap])
	return id


static func _stop_cutting(s: RaidBState, n: int) -> void:
	for u in s.units:
		if u.corner == n:
			u.cut = 0


static func _go_off(s: RaidBState, t: RaidBTrap, c: RaidBCast, id: int) -> PackedInt32Array:
	_stop_cutting(s, t.corner)
	_work(s, t, c, id)
	for k: String in ["BUSY", "WIPEOUT", "BACKFIRE"]:
		var outs := _units(c, func(q: RaidBTouch) -> bool: return q.combo == k)
		for u in outs:
			u.out = true
		_splash(s, k, outs)
	var plugged := _cover(s, t, c, id)
	_tell(s, t, c, id, plugged)
	return _numbers(c.units())


## BOXED IN: a container on street `e`, with every roadblock ahead of it, or only the one on street `wall` when that comes second.
static func box_in(s: RaidBState, e: int, wall: int, id: int) -> void:
	var n := RaidBCombos.number(s, "BOXED", &"n")
	var us: Array[RaidBUnit] = RaidBTargets.boxed(s, e, wall).filter(func(u: RaidBUnit) -> bool: return u.stick(n))
	if not us.is_empty():
		RaidBCombos.happened(s, "BOXED", id, NONE, e if wall < 0 else wall, us, n)


## A bridge goes up, or a container comes down from an overpass.
static func _use_span(s: RaidBState, i: int) -> PackedInt32Array:
	var e := s.map.spans[i]
	s.could = true
	var used := s.used.duplicate()
	used.append(i)
	s.used = used
	if s.map.kinds[e] == RaidBoardCity.Kind.OVERPASS:
		s.dropped += 1
		return _drop(s, e, NONE, RaidBCombos.began(s, RaidBDeed.new("BOX")))
	var deed := RaidBDeed.new("BRIDGE")
	deed.street = i
	var id := RaidBCombos.began(s, deed)
	var ran := RaidBTargets.cut_off(s, e)
	var steps := RaidBTargets.raising(s, e)
	s.shut_streets = _shut(s.shut_streets, PackedInt32Array([e]), steps)
	if not ran.is_empty():
		RaidBCombos.happened(s, "CUTOFF", id, NONE, e, ran, steps).bridge = true
		for u in ran:
			u.ran_over = PackedInt32Array(Array(u.ran_over).filter(func(q: int) -> bool: return q != e))
	if s.sites.has("HARBOR"):
		s.load = maxi(s.load, steps)
		RaidBCombos.happened(s, "LOADING", id, NONE, e, [], RaidBCombos.number(s, "LOADING", &"n")).up = steps
	return []


## A container comes down on street `e`: it takes out one of those about to walk it, and whoever is stuck there, and shuts the street for good. `off`: the roadblock removed for it.
static func _drop(s: RaidBState, e: int, off: int, id: int) -> PackedInt32Array:
	var m := s.map
	var hit := RaidBTargets.victims(s, e)
	if hit.size() > 1:
		RaidBCombos.happened(s, "CRUSH", id, NONE, e, hit, NONE)
	for u in hit:
		u.out = true
	if off >= 0:
		_clear(s, off)
	_wall_up(s, e)
	var trucks: Array[RaidBUnit] = hit.filter(func(u: RaidBUnit) -> bool: return u.kind == Kind.TRUCK)
	if not trucks.is_empty():
		var all := PackedInt32Array([e])
		var n := RaidBCombos.number(s, "GOOD", &"n")
		if n:
			for q in _nearest_open(s, e):
				if all.size() <= n and not RaidBTargets.seals(s, q):
					_wall_up(s, q)
					all.append(q)
		var wrecks := s.wrecks.duplicate()
		wrecks.append_array(all)
		s.wrecks = wrecks
		RaidBCombos.happened(s, "GOOD", id, NONE, e, trucks, all.size())
	box_in(s, e, NONE, id)
	return _numbers(hit)


## The streets nearest to street `e` a wreck could shut too.
static func _nearest_open(s: RaidBState, e: int) -> PackedInt32Array:
	var m := s.map
	var l: Array[Vector2] = []
	for q in m.ends.size():
		if not (s.shut.has(q) or s.blocks.has(q) or m.closed[q] or m.kinds[q] == RaidBoardCity.Kind.TUNNEL):
			l.append(Vector2(m.middle(q).distance_squared_to(m.middle(e)), q))
	l.sort()
	var out := PackedInt32Array()
	for q: Vector2 in l.slice(0, s.rules.wrecks_near):
		out.append(int(q.y))
	return out


static func _wall_up(s: RaidBState, e: int) -> void:
	var shut := s.shut.duplicate()
	shut.append(e)
	s.shut = shut
	_clear(s, e)
	for u in s.units:
		if u.over == e:
			u.over = NONE


static func _clear(s: RaidBState, e: int) -> void:
	s.blocks = PackedInt32Array(Array(s.blocks).filter(func(q: int) -> bool: return q != e))
	for u in s.units:
		if u.smash_street == e:
			u.stop_smashing()


## What happens to each of them.
static func _work(s: RaidBState, t: RaidBTrap, c: RaidBCast, id: int) -> void:
	if t.kind == "ORDERS":
		_send_back(s, c, id, RaidBTalents.at(s, "HANDOFF", t.corner))
	elif RaidBTraps.is_door(s, t.kind):
		var there := c.touches.filter(func(q: RaidBTouch) -> bool: return not q.out)
		for v in _values(there):
			RaidBTurning.turn(s, _units(c, func(q: RaidBTouch) -> bool: return not q.out and q.value == v), v)
	else:
		for q in c.touches:
			if q.combo == "SIGNALS":
				q.unit.jam = q.value
			elif q.slows:
				q.unit.goo = q.value
			elif not q.out and t.kind != "DARK" and q.unit.stick(q.value, t.kind) and t.kind == "JAM":
				# AP ROUNDS: no commander frees them
				q.unit.firm = RaidBTalents.at(s, "AP", t.corner)


## `passes`: they pass it on to the next one they meet (HANDOFF).
static func _send_back(s: RaidBState, c: RaidBCast, id: int, passes: bool) -> void:
	for q in c.touches:
		if q.trail != null:
			q.unit.trail = q.trail
	var runs := c.touches.filter(func(q: RaidBTouch) -> bool: return not q.out and q.combo != "HIJACK")
	for v in _values(runs):
		RaidBTurning.turn(s, _units(c, func(q: RaidBTouch) -> bool: return runs.has(q) and q.value == v), v, 0, true, id)
	for q: RaidBTouch in runs:
		var u := q.unit
		if q.aim_street >= 0:
			u.back = q.value
			if q.value:
				u.aim_street = q.aim_street
				u.aim_corner = q.aim_corner
			else:
				u.start_smashing(q.aim_street, RaidBField.smash(s, q.aim_street))
		u.herd = q.combo == "STAMPEDE"
		u.passes = passes
	for q in c.touches:
		if q.combo != "HIJACK":
			continue
		var u := q.unit
		u.hold = 0
		u.held_by = ""
		u.back = q.value
		u.turn = q.value
		u.ram = id
		u.run = 0
		u.herd = false
		u.lone = false
		u.stop_smashing()
		s.wave += 1
		u.wave = s.wave


## The corners it shuts, darkens or covers. Returns how long each truck of a TAILBACK plugs its corner, the longest.
static func _cover(s: RaidBState, t: RaidBTrap, c: RaidBCast, id: int) -> int:
	var zone := RaidBZone.new(t.corner, c.corners, c.length)
	var open := RaidBShapes.is_open(s, t)
	if RaidBTraps.is_door(s, t.kind):
		if not open:
			s.doors = s.doors + ([zone] as Array[RaidBZone])
	elif t.kind == "JAM":
		if not open:
			s.shut_corners = _shut(s.shut_corners, c.corners, c.length)
		if RaidBTalents.at(s, "PIERCE", t.corner):
			zone.pin = c.length
			zone.firm = RaidBTalents.at(s, "AP", t.corner)
		s.jams = s.jams + ([zone] as Array[RaidBZone])
	elif t.kind == "FOAM":
		s.foams = s.foams + ([zone] as Array[RaidBZone])
	if t.kind == "JAM" or t.kind == "FOAM":
		_trap_flies(s, t, c, id)
	var plugged := NONE
	for q in c.touches:
		if q.combo == "TAILBACK":
			var n := 1 if RaidBWalk.hears(s, q.unit) != null else q.value
			s.shut_corners = _shut(s.shut_corners, PackedInt32Array([q.unit.corner]), n)
			s.tails = s.tails + ([Vector2i(q.unit.id, q.unit.corner)] as Array[Vector2i])
			plugged = maxi(plugged, n)
	if t.kind == "FIRE":
		_set_alight(s, t, c, id)
	elif t.kind == "DARK":
		c.dark.spring = id
		_let_go_along(s, t, c)
		s.dark = s.dark.filter(func(z: RaidBZone) -> bool: return not c.joins.has(z)) + ([c.dark] as Array[RaidBZone])
		for u in s.on_map():
			if u.kind == Kind.TRUCK:
				RaidBTurning.blind(s, u)
		if not c.joins.is_empty():
			RaidBCombos.happened(s, "CITY", id, t.corner, NONE, [], c.dark.length).corners = c.dark.area.size()
		RaidBTurning.silence(s)
	return plugged


## FLYTRAP: FOAM and JAM beside each other.
static func _trap_flies(s: RaidBState, t: RaidBTrap, c: RaidBCast, id: int) -> void:
	for z: RaidBZone in s.foams if t.kind == "JAM" else s.jams + s.doors:
		if z.length < 1 or z.corner == t.corner or s.map.hop(t.corner)[z.corner] > 1:
			continue
		var area := RaidBTraps.joined([c.corners, z.area])
		var length := maxi(c.length, z.length)
		for u in s.on_map():
			if area.has(u.corner):
				length = maxi(length, u.hold)
		s.sticky = s.sticky + ([RaidBZone.new(t.corner, area, length, id)] as Array[RaidBZone])
		return


static func _set_alight(s: RaidBState, t: RaidBTrap, c: RaidBCast, id: int) -> void:
	s.shut_corners = _shut(s.shut_corners, c.fire, c.fire_length)
	var burning := RaidBZone.new(t.corner, c.fire, c.fire_length, id)
	burning.streets = c.streets
	s.fires = s.fires + ([burning] as Array[RaidBZone])
	if not c.streets.is_empty():
		s.shut_streets = _shut(s.shut_streets, c.streets, c.fire_length)
	if not c.walls.is_empty():
		s.shut_streets = _shut(s.shut_streets, c.walls, c.wall_length)
	if not c.pools.is_empty():
		s.foams = s.foams.filter(func(z: RaidBZone) -> bool: return not c.pools.has(z))
		var caught := _units(c, func(q: RaidBTouch) -> bool: return q.combo == "WILDFIRE")
		RaidBCombos.happened(s, "WILDFIRE", id, t.corner, NONE, caught, c.fire_length).corners = c.fire.size()
	if not c.balked.is_empty():
		RaidBCombos.happened(s, "BARRICADE", id, NONE, c.walls[0], c.balked, c.wall_length)


## Notes the combos: whom one reached, then what one did to them.
static func _tell(s: RaidBState, t: RaidBTrap, c: RaidBCast, id: int, plugged: int) -> void:
	for data in s.rules.combos:
		var k := data.id
		var reached := c.touches.filter(func(q: RaidBTouch) -> bool: return q.via == k)
		if not reached.is_empty():
			var combo := RaidBCombos.happened(s, k, id, t.corner, NONE, _units(c, func(q: RaidBTouch) -> bool: return q.via == k), _values(reached)[-1])
			combo.back = t.kind == "ORDERS" or RaidBTraps.is_door(s, t.kind)
		var changed := c.touches.filter(func(q: RaidBTouch) -> bool: return q.combo == k)
		if not changed.is_empty() and k != "WILDFIRE":
			RaidBCombos.happened(s, k, id, t.corner, NONE, _units(c, func(q: RaidBTouch) -> bool: return q.combo == k), plugged if k == "TAILBACK" else _values(changed)[-1])


## Those beside somebody taken out by combo `k` are stuck, at the ranks where it says so.
static func _splash(s: RaidBState, k: String, outs: Array[RaidBUnit]) -> void:
	var n := RaidBCombos.number(s, k, &"n")
	if not n or outs.is_empty():
		return
	for u in s.on_map():
		if not u.back and outs.any(func(q: RaidBUnit) -> bool: return s.map.hop(q.corner)[u.corner] <= 1):
			u.stick(n + (u.hold if k == "WIPEOUT" else 0), "FOAM")


## STATIC BURST: whom this BLACKOUT goes along with, and what of those it joins stays where it is.
static func _let_go_along(s: RaidBState, t: RaidBTrap, c: RaidBCast) -> void:
	var z := c.dark
	if RaidBTalents.at(s, "STATIC", t.corner):
		var u := RaidBShapes.first(s, s.on_map().filter(func(q: RaidBUnit) -> bool: return c.corners.has(q.corner) and not RaidBWalk.in_place(s.map, q)))
		z.with = u.id if u != null else RaidBZone.ANYBODY
		z.reach = RaidBShapes.radius(s, t)
		z.line = RaidBTalents.at(s, "BADW", t.corner)
		var lists: Array[PackedInt32Array] = []
		for q in c.joins:
			lists.append(q.area)
		z.fixed = RaidBTraps.joined(lists)
		return
	for q in c.joins:
		if q.with != RaidBZone.STILL:
			z.with = q.with
			z.reach = q.reach
			z.line = q.line
			z.fixed = c.corners
			return


static func _numbers(units: Array[RaidBUnit]) -> PackedInt32Array:
	var out := PackedInt32Array()
	for u in units:
		out.append(u.id)
	return out


static func _units(c: RaidBCast, which: Callable) -> Array[RaidBUnit]:
	var out: Array[RaidBUnit] = []
	for q in c.touches:
		if which.call(q):
			out.append(q.unit)
	return out


## Their values, each once, the least first.
static func _values(list: Array[RaidBTouch]) -> PackedInt32Array:
	var out := PackedInt32Array()
	for q in list:
		if not out.has(q.value):
			out.append(q.value)
	out.sort()
	return out


## `was` with these corners or streets shut for so many steps at least.
static func _shut(was: Dictionary[int, int], list: PackedInt32Array, steps: int) -> Dictionary[int, int]:
	var out := was.duplicate()
	for k in list:
		out[k] = maxi(steps, int(out.get(k, 0)))
	return out
