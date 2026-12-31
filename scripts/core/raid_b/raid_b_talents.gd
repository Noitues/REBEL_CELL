class_name RaidBTalents
extends RefCounted
## Where whose talents work in a raid: in the streets of their district and in the DMZ beside it (RaidBArea). What each
## one does is written where it changes something. RAID_RULES.md, "talents in a raid".


## Works out who is posted where and what follows from it: again whenever a post changes, a place falls or somebody stays behind.
static func settle(s: RaidBState) -> void:
	if not s.order.has_talents():
		return
	var here: Array[RaidBPerson] = s.crew.filter(func(q: RaidBPerson) -> bool: return s.at.has(q.sign))
	var lines: Dictionary[String, PackedByteArray] = {}
	var small: Dictionary[String, PackedInt32Array] = {}
	for q in here:
		var a := _area(s, q)
		for id in _of(s, q.sign):
			if s.rules.minors.has(id):
				_add_small(small, s.rules.minors[id], a)
			var talent := s.rules.talent_of(id)
			if talent != null and not talent.at_post:
				var works := _won(s, q, talent, here)
				if lines.has(id):
					for n in works.size():
						works[n] = works[n] | lines[id][n]
				lines[id] = works
	s.lines = lines
	s.small = small
	s.talented = not here.is_empty()


## Whether talent `id` works at corner `n`.
static func at(s: RaidBState, id: String, n: int) -> bool:
	return s.lines.has(id) and n >= 0 and n < s.lines[id].size() and s.lines[id][n] == 1


## The same for a street: one end is enough.
static func on(s: RaidBState, id: String, e: int) -> bool:
	return at(s, id, s.map.ends[e].x) or at(s, id, s.map.ends[e].y)


## What minor talents add at corner `n`: steps to a kind of trap, steps a truck needs (TRUCK), pieces in the DMZ.
static func more_at(s: RaidBState, what: String, n: int) -> int:
	return s.rules.minor_more[what] * s.small[what][n] if s.small.has(what) else 0


## The same on a street: the end where they add more.
static func more_on(s: RaidBState, what: String, e: int) -> int:
	return maxi(more_at(s, what, s.map.ends[e].x), more_at(s, what, s.map.ends[e].y))


## Whether the one of that call sign has talent `id`.
static func owns(s: RaidBState, sign: String, id: String) -> bool:
	return s.order.talents.has(sign) and s.order.talents[sign].has(id)


## COUNTERWEIGHT: whether street `e` lies behind them: somebody here has walked it, and nobody's way leads through it now.
static func is_behind(s: RaidBState, e: int) -> bool:
	if s.lines.is_empty() or e < 0 or e >= s.map.ends.size() or not on(s, "W_COUNTER", e):
		return false
	if not s.on_map().any(func(u: RaidBUnit) -> bool: return _has_walked(s, u, e)):
		return false
	return not s.walking().any(func(u: RaidBUnit) -> bool:
		var way := RaidBAhead.route(s, u)
		for i in range(1, way.size()):
			if _is_street(s, e, way[i - 1], way[i]):
				return true
		return false)


## OVERRIDE: whether a BLACKOUT laid on corner `n` lies right on somebody.
static func is_on_them(s: RaidBState, n: int, kind: String) -> bool:
	return kind == "DARK" and at(s, "OVERRIDE", n) and s.units.any(func(u: RaidBUnit) -> bool: return not u.out and u.corner == n)


## FORTIFIER: whether no scout can cut the trap on corner `n`.
static func is_fort(s: RaidBState, n: int) -> bool:
	return at(s, "FORT", n) and RaidBTraps.at(s, n) != null


## OVERSEER: every copied trap that lies ready turns into the kind that has just sprung.
static func follow(s: RaidBState, kind: String) -> void:
	if not s.lines.has("OVERSEER"):
		return
	var turns := func(t: RaidBTrap) -> bool:
		if t.kind == kind or t.cool or t.wired or not at(s, "OVERSEER", t.corner):
			return false
		var q := s.person(t.who) if t.who != "" else null
		return q != null and q.kind == "FIXER"
	for t in s.traps:
		if turns.call(t):
			s.forget(t.corner)
	if s.traps.any(turns):
		s.traps = RaidBTraps.changed(s.traps, func(t: RaidBTrap) -> RaidBTrap: return t.turned_into(kind) if turns.call(t) else t)


static func _of(s: RaidBState, sign: String) -> PackedStringArray:
	return s.order.talents.get(sign, PackedStringArray())


## Round somebody's post; round our HQ once the place they held in the last raid has fallen.
static func _area(s: RaidBState, q: RaidBPerson) -> RaidBArea:
	var d: int = s.at[q.sign]
	for g in s.goals:
		if g.district == d and g.fell:
			d = s.posts[s.goals.size()].district
	return s.areas[d]


static func _add_small(small: Dictionary[String, PackedInt32Array], what: String, a: RaidBArea) -> void:
	var l := small[what] if small.has(what) else PackedInt32Array()
	l.resize(a.works.size())
	for n in l.size():
		l[n] += a.works[n]
	small[what] = l


## Where a talent of `q` works. Where the areas of two people meet whose signatures change the same trap differently, the nearer post decides, then the name.
static func _won(s: RaidBState, q: RaidBPerson, talent: RaidBTalentData, here: Array[RaidBPerson]) -> PackedByteArray:
	var mine := _area(s, q)
	var out := mine.works.duplicate()
	if not talent.signature:
		return out
	for x in here:
		var other := _signature(s, x.sign)
		if x == q or other == null or other.id == talent.id or other.kind != talent.kind:
			continue
		var a := _area(s, x)
		for n in out.size():
			if a.works[n] and (a.far[n] < mine.far[n] or a.far[n] == mine.far[n] and x.sign < q.sign):
				out[n] = 0
	return out


## The first signature of theirs that works in the streets, or null.
static func _signature(s: RaidBState, sign: String) -> RaidBTalentData:
	for id in _of(s, sign):
		var t := s.rules.talent_of(id)
		if t != null and t.signature and not t.at_post:
			return t
	return null


static func _has_walked(s: RaidBState, u: RaidBUnit, e: int) -> bool:
	var t := u.trail
	while t != null and t.before != null:
		if _is_street(s, e, t.corner, t.before.corner):
			return true
		t = t.before
	return false


static func _is_street(s: RaidBState, e: int, a: int, b: int) -> bool:
	return s.map.ends[e] == Vector2i(a, b) or s.map.ends[e] == Vector2i(b, a)
