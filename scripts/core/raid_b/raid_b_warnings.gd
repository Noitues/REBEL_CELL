class_name RaidBWarnings
extends RefCounted
## What the board says before a click: what a roadblock or a container would spoil, and the commander who makes a trap do
## nothing. RAID_RULES.md 12.2. It changes nothing.

const FAR := RaidBWays.FAR
const Kind := RaidBUnit.Kind
## So many units are named; the rest are counted.
const _NAMED := 2


## Whose way gets shorter when a roadblock goes up on street `e`, moved there from street `from`, and by how many steps (x: the number of the unit, y: steps), the most first. Only units we know of.
static func shorter(s: RaidBState, e: int, from: int = RaidBMap.NONE) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var c := _with_block(s, e, from)
	if RaidBPlacing.sealed(c) != null:
		return out
	var was := RaidBAhead.arrivals(s)
	var now := RaidBAhead.arrivals(c)
	for u in s.units:
		if RaidBTrapWords.is_known(s, u):
			var by := RaidBWatch.later(now, was, u.id)
			if by > 0:
				out.append(Vector2i(u.id, by))
	out.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y > b.y or a.y == b.y and a.x < b.x)
	return out


## The corners of our traps they would walk into as things stand, and no longer with a roadblock on street `e`, moved there from street `from`.
static func missed(s: RaidBState, e: int, from: int = RaidBMap.NONE) -> PackedInt32Array:
	return _missed(s, _with_block(s, e, from))


## The same when a container shuts street `e`, or a bridge there goes up.
static func missed_shut(s: RaidBState, e: int) -> PackedInt32Array:
	var c := s.copy()
	var shut := s.shut.duplicate()
	shut.append(e)
	c.shut = shut
	return _missed(s, c)


## The commander who makes the trap on corner `n` do nothing now: whoever stands there, or steps there next, hears them and would not turn back. null when that is not so.
static func silenced(s: RaidBState, n: int) -> RaidBUnit:
	var t := RaidBTraps.at(s, n)
	if s.phase != RaidBState.Phase.RUN or t == null or t.cool or t.kind != "ORDERS" and not RaidBTraps.is_door(s, t.kind):
		return null
	var area := RaidBTraps.reach(s, t)
	var on := s.on_map()
	var there: Array[RaidBUnit] = on.filter(func(u: RaidBUnit) -> bool: return area.has(u.corner) and not u.back)
	if there.is_empty():
		var plans: Dictionary[int, RaidBPlanner] = {}
		there = on.filter(func(u: RaidBUnit) -> bool: return _steps_into(s, plans, u, area))
	if t.kind != "ORDERS":
		there = there.filter(func(u: RaidBUnit) -> bool: return u.kind != Kind.TRUCK)
	if there.is_empty() or not RaidBTurning.movable(s, there, true).is_empty():
		return null
	return RaidBWalk.hears(s, there[0])


## What a roadblock on street `e`, moved there from street `from`, would spoil, in words, or "".
static func of_block(s: RaidBState, e: int, from: int = RaidBMap.NONE) -> String:
	return _joined(_shorter_words(s, shorter(s, e, from)), _missed_words(s, missed(s, e, from)))


## The same for a container or a bridge on street `e`.
static func of_shut(s: RaidBState, e: int) -> String:
	return _missed_words(s, missed_shut(s, e))


static func _with_block(s: RaidBState, e: int, from: int) -> RaidBState:
	var c := s.copy()
	var blocks := PackedInt32Array()
	for x in s.blocks:
		if x != from:
			blocks.append(x)
	blocks.append(e)
	blocks.sort()
	c.blocks = blocks
	if from != RaidBMap.NONE:
		for u in c.units:
			if u.smash_street == from:
				u.stop_smashing()
	return c


static func _missed(s: RaidBState, c: RaidBState) -> PackedInt32Array:
	var was := _walked(s)
	var now := _walked(c)
	var out := PackedInt32Array()
	for t in s.traps:
		if was.has(t.corner) and not now.has(t.corner) and not out.has(t.corner):
			out.append(t.corner)
	return out


## The corners on the ways of those who are on the streets or at the edge of the map.
static func _walked(s: RaidBState) -> Dictionary[int, bool]:
	var out: Dictionary[int, bool] = {}
	for u in s.units:
		if u.out or u.group > s.round or s.map.field(s, u.way_key()).d[u.spot()] >= FAR:
			continue
		for n in RaidBAhead.route(s, u):
			out[n] = true
	return out


static func _steps_into(s: RaidBState, plans: Dictionary[int, RaidBPlanner], u: RaidBUnit, area: PackedInt32Array) -> bool:
	if u.hold or u.back or u.cut or u.smash_street >= 0 or u.jam:
		return false
	for i in RaidBTargets.strides(s, plans, u):
		if area.has(s.map.to[i]):
			return true
	return false


static func _shorter_words(s: RaidBState, list: Array[Vector2i]) -> String:
	if list.is_empty():
		return ""
	var out := PackedStringArray()
	for q in list.slice(0, _NAMED):
		out.append("%s: %d shorter" % [RaidBNames.unit(s.units[q.x]), q.y])
	var more := list.size() - _NAMED
	return ", ".join(out) + (", and %d more." % more if more > 0 else ".")


static func _missed_words(s: RaidBState, corners: PackedInt32Array) -> String:
	var by: Dictionary[String, int] = {}
	for n in corners:
		var t := RaidBTraps.at(s, n)
		var name: String = ("%s's " % t.who if t.who != "" else "") + s.rules.trap_titles[t.kind]
		by[name] = by.get(name, 0) + 1
	var out := PackedStringArray()
	for name in by:
		out.append(name + (" x%d" % by[name] if by[name] > 1 else ""))
	return "" if out.is_empty() else "Nobody would pass any more: %s." % ", ".join(out)


static func _joined(a: String, b: String) -> String:
	return a + (" " if a != "" and b != "" else "") + b
