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


## Notes a combo of spring `id` at a corner or a street (-1: not there). One entry for each spring and kind: whoever comes later is added. Nobody is caught twice by the same.
static func happened(s: RaidBState, kind: String, id: int, corner: int, street: int, units: Array[RaidBUnit], length: int) -> void:
	var ids := PackedInt32Array()
	for u in units:
		var caught := u.caught.duplicate()
		caught.append(kind + str(id))
		u.caught = caught
		ids.append(u.id)
	if s.quiet:
		return
	var c := RaidBCombo.new()
	c.kind = kind
	c.spring = id
	c.step = s.steps
	c.round = s.round
	c.corner = corner
	c.street = street
	c.units = ids
	c.length = length
	var combos := s.combos.duplicate()
	for i in combos.size():
		var was: RaidBCombo = combos[i]
		if was.kind != kind or was.spring != id:
			continue
		c.step = was.step
		c.round = was.round
		c.corner = was.corner
		c.street = was.street
		c.length = maxi(was.length, length)
		c.units = was.units.duplicate()
		for q in ids:
			if not c.units.has(q):
				c.units.append(q)
		combos[i] = c
		s.combos = combos
		return
	combos.append(c)
	s.combos = combos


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
