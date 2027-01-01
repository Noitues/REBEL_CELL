class_name RaidBCombos
extends RefCounted
## Combos: their numbers, and what is noted when one happens. Who is caught by which is worked out where the piece goes off.


## The number of a combo at the rank we have of its upgrade: `what` is n, r, x or b. 0 when it has none, 1 for x.
static func number(s: RaidBState, id: String, what: StringName) -> int:
	var c := s.rules.combo_of(id)
	var l: PackedInt32Array = c.get(what)
	return l[s.rank(c.family)] if not l.is_empty() else 1 if what == &"x" else 0


## A piece goes off: its number, by which its combos are told apart.
static func began(s: RaidBState, deed: RaidBDeed) -> int:
	s.springs += 1
	deed.id = s.springs
	deed.step = s.steps
	s.did = s.did + ([deed] as Array[RaidBDeed])
	return s.springs


## Notes a combo of spring `id` at a corner or a street (-1: not there). One entry for each spring and kind: whoever comes later is added. Nobody is caught twice by the same. Returns the entry, to write the rest on it.
static func happened(s: RaidBState, kind: String, id: int, corner: int, street: int, units: Array[RaidBUnit], length: int) -> RaidBCombo:
	var ids := PackedInt32Array()
	for u in units:
		var caught := u.caught.duplicate()
		caught.append(kind + str(id))
		u.caught = caught
		ids.append(u.id)
	var c := RaidBCombo.new()
	c.kind = kind
	c.spring = id
	c.step = s.steps
	c.round = s.round
	c.corner = corner
	c.street = street
	c.units = ids
	c.length = length
	if not s.quiet:
		_note(s, c)
	var family := s.rules.combo_of(kind).family
	if s.rank(family) >= s.rules.ranks and not s.paid.has(family):
		_give_back(s, family, id)
	return c


## Whether this unit was caught by that combo of spring `id` before.
static func is_caught(u: RaidBUnit, kind: String, id: int) -> bool:
	return u.caught.has(kind + str(id))


## The earlier piece the newest combos stood on, or null. `id`: the spring before the one that set them off.
static func helper(s: RaidBState, combos: Array[RaidBCombo], id: int) -> RaidBDeed:
	var mine := ""
	for d in s.did:
		if d.id == id + 1:
			mine = d.piece
	var best: RaidBDeed = null
	for c in combos:
		if c.kind == "BOOMERANG":
			continue
		var data := s.rules.combo_of(c.kind)
		var last: RaidBDeed = null
		for d in s.did:
			var fits := data.by.has(d.piece) or data.with.has(d.piece)
			if d.id <= id and s.steps - d.step <= s.rules.chain and fits and (c.kind == "CITY" or d.piece != mine):
				last = d
		if last != null and (best == null or last.id > best.id):
			best = last
	return best


static func _note(s: RaidBState, c: RaidBCombo) -> void:
	var combos := s.combos.duplicate()
	for i in combos.size():
		var was: RaidBCombo = combos[i]
		if was.kind != c.kind or was.spring != c.spring:
			continue
		c.step = was.step
		c.round = was.round
		c.corner = was.corner
		c.street = was.street
		c.length = maxi(was.length, c.length)
		c.back = was.back
		c.corners = was.corners
		c.bridge = was.bridge
		c.trap = was.trap
		c.up = was.up
		var ids := was.units.duplicate()
		for q in c.units:
			if not ids.has(q):
				ids.append(q)
		c.units = ids
		combos[i] = c
		s.combos = combos
		return
	combos.append(c)
	s.combos = combos


## Rank III of a family: the first of its combos in a raid gives its piece back: a trap to the hand, the wired one ready again where it lies.
static func _give_back(s: RaidBState, family: String, id: int) -> void:
	var d: RaidBDeed = null
	for q in s.did:
		if q.id == id:
			d = q
	if d == null:
		return
	if RaidBState.TRAPS.has(d.piece):
		var t := RaidBTraps.at(s, d.corner)
		if t != null:
			if not t.cool:
				return
			s.traps = RaidBTraps.changed(s.traps, func(q: RaidBTrap) -> RaidBTrap: return q.cooling(0) if q == t else q)
			s.forget(d.corner)
		else:
			var left := s.fired.filter(func(q: RaidBTrap) -> bool: return q.spring != id)
			if left.size() == s.fired.size():
				return
			s.fired = left
			RaidBLaying.to_hand(s, d.piece, d.who, d.place)
			s.live_trap = false
	elif d.piece == "BOX" and d.wall == "yard":
		s.yard += 1
	elif d.piece == "BOX":
		s.drops += 1
	elif d.piece == "BRIDGE":
		s.used = PackedInt32Array(Array(s.used).filter(func(i: int) -> bool: return i != d.street))
	elif d.piece == "GATE":
		var gates: Array[RaidBGate] = []
		for g in s.gates:
			gates.append(RaidBGate.new(g.streets, g.open, g.opens + 1, g.shuts + 1) if g.streets.has(d.street) else g)
		s.gates = gates
	elif d.wall == "market":
		s.market += 1
	elif d.wall == "moved":
		s.moved -= 1
	else:
		s.hand_blocks += 1
		s.live_block = false
	var paid := s.paid.duplicate()
	paid.append(family)
	s.paid = paid
