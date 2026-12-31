class_name RaidBLaying
extends RefCounted
## Traps in the streets: laying one, taking it back, doubling and wiring it, making a sprung one ready again, moving one.
## Every move returns "" when it is done, or why not. RAID_RULES.md 5.

const NOT_NOW := RaidBCrew.NOT_NOW
const Phase := RaidBState.Phase
const NONE := RaidBMap.NONE
const _FIXED := "The FIXER has done that already this raid."


## What corner `n` says to a new trap of this kind, whatever lies there: "" when it can go there.
static func no_trap(s: RaidBState, n: int, kind: String) -> String:
	var m := s.map
	if n < 0 or n >= m.zone.size():
		return "No such corner."
	if n == m.exit and s.is_last():
		return "This is your HQ itself."
	if m.is_place(n):
		return "This is the site itself."
	var d := RaidBPlacing.walk_from(s)[n]
	var over := RaidBTalents.is_on_them(s, n, kind)
	if d < s.rules.ahead and not over and not (kind == "JAM" and RaidBTalents.at(s, "EXEC", n)):
		return RaidBPlacing.too_near(s, d)
	return "" if over else RaidBPlacing.no_ground(s, m.zone[n], s.sites.has("RADIO"), _places(s, n), RaidBTalents.more_at(s, "DMZ", n))


## How many traps of this kind can go on corner `n`: in the last raid those of whose streets it lies in, and nobody's.
static func kit_at(s: RaidBState, n: int, kind: String) -> int:
	if not s.is_last():
		return s.kit[kind]
	var v: int = s.kit[kind]
	var here := RaidBCrew.place_at(s, n)
	for i in s.own.size():
		if RaidBCrew.place_now(s, i) != here:
			v -= int(s.own[i][kind])
	return v


## The corners that take a new trap of each kind now, where that is not the same for all: {kind: corners}. In the last raid every place has its own traps, and the
## RADIO MAST gives any kind for the DMZ, whatever is in hand. Else empty.
static func corners_by_kind(s: RaidBState) -> Dictionary:
	var out := {}
	if s.phase != Phase.PLAN and s.phase != Phase.RUN or not s.is_last() and s.radio < 1:
		return out
	for kind in RaidBState.TRAPS:
		out[kind] = range(s.map.zone.size()).filter(func(n: int) -> bool: return RaidBTraps.at(s, n) == null and no_new_trap(s, n, kind) == "")
	return out


## Why no trap of this kind can be laid on the empty corner `n` now, or "".
static func no_new_trap(s: RaidBState, n: int, kind: String) -> String:
	var run := s.phase == Phase.RUN
	if run and s.live_trap and not s.has_upgrade("MINUTE") and not _is_quick(s, n, kind) and s.live_hand < 1:
		return RaidBPlacing.THEY_WALK
	var free := _from_mast(s, n, kind)
	if s.hand_traps < 1 and not free:
		return "You held no trap back when you planned: only those you did not lay then can go up now." if run else "No trap left to set. Click a new one to take it back."
	var no := no_trap(s, n, kind)
	if no != "":
		return no
	if not s.kit.has(kind):
		return "Pick a trap first."
	return _no_kit(s, n, kind) if kit_at(s, n, kind) < 1 and not free else ""


## QUICK DRAW: every JAM held back.
static func _is_quick(s: RaidBState, n: int, kind: String) -> bool:
	return kind == "JAM" and RaidBTalents.at(s, "QUICK", n)


## A trap of this kind on corner `n`: while we plan, or once a round one held back. Again on a new one: takes it back (planning only).
static func trap(s: RaidBState, n: int, kind: String) -> String:
	var run := s.phase == Phase.RUN
	if s.phase != Phase.PLAN and not run:
		return NOT_NOW
	var old := RaidBTraps.at(s, n)
	if old != null:
		return _take_back(s, old)
	var no := no_new_trap(s, n, kind)
	if no != "":
		return no
	# FOREMAN: the trap that came back
	var quick := _is_quick(s, n, kind)
	var out := s.map.zone[n] != RaidBHold.YOURS
	var free := _from_mast(s, n, kind)
	if run:
		if s.live_trap and quick:
			RaidBTalents.note(s, "QUICK", "one more goes up", n)
		if s.live_trap and not quick and s.live_hand > 0:
			s.live_hand -= 1
		s.live_trap = true
	else:
		RaidBPlacing.save(s)
	var over := RaidBTalents.is_on_them(s, n, kind)
	var t := RaidBTrap.new()
	t.over = over and out
	t.corner = n
	t.kind = kind
	t.free = free
	if free:
		s.radio -= 1
	else:
		_from_hand(s, t)
		if out and not over and not s.sites.has("RADIO"):
			s.outside += 1
	lay(s, t)
	s.placed_traps = s.placed_traps + ([t] as Array[RaidBTrap])
	return ""


## Puts trap `t` into the streets, in the order everything is looked at in.
static func lay(s: RaidBState, t: RaidBTrap) -> void:
	var traps := s.traps.duplicate()
	traps.append(t)
	traps.sort_custom(func(a: RaidBTrap, b: RaidBTrap) -> bool: return a.corner < b.corner)
	s.traps = traps


## DOUBLE UP: doubles the trap placed on corner `n` this round, or takes that back while we plan.
static func twin(s: RaidBState, n: int) -> String:
	if s.phase != Phase.PLAN and s.phase != Phase.RUN:
		return NOT_NOW
	if not s.has_upgrade("DOUBLE"):
		return "You do not have DOUBLE UP."
	var t := RaidBTraps.at(s, n)
	if t == null:
		return "No trap here."
	if not s.placed_traps.any(func(q: RaidBTrap) -> bool: return q.corner == n):
		return "Only a trap you placed this round."
	if t.twin and s.phase == Phase.RUN:
		return "It is doubled already."
	if not t.twin and s.twins < 1:
		var k := s.rules.at_rank(s.rules.twins, s.rank("DOUBLE"))
		return "%d traps a round, and they are doubled already." % k if k > 1 else "One trap a round."
	if s.phase == Phase.PLAN:
		RaidBPlacing.save(s)
	s.twins += 1 if t.twin else -1
	var y := t.copy()
	y.twin = not t.twin
	_swap(s, t, y)
	return ""


## TRIPWIRES: wires the trap on corner `n` for the raid, or takes that back while we plan.
static func wire(s: RaidBState, n: int) -> String:
	if s.phase != Phase.PLAN and s.phase != Phase.RUN:
		return NOT_NOW
	if not s.has_upgrade("WIRES"):
		return "You do not have TRIPWIRES."
	var t := RaidBTraps.at(s, n)
	if t == null:
		return "No trap here."
	if t.wired and (s.phase == Phase.RUN or t.live):
		return "It is wired already."
	if not t.wired and s.wires < 1:
		return "One trap a raid."
	if s.phase == Phase.PLAN:
		RaidBPlacing.save(s)
	s.wires += 1 if t.wired else -1
	var y := t.copy()
	y.wired = not t.wired
	_swap(s, t, y)
	return ""


## Makes the sprung trap on corner `n` ready again: a FIXER at the site, once a raid.
static func rearm(s: RaidBState, n: int) -> String:
	if s.skill != "FIXER" and (not s.is_last() or RaidBCrew.on_duty(s, "FIXER").is_empty()):
		return "This trap is sprung."
	if can_mend(s) and RaidBTalents.owns(s, _mender(s, n), "HAGGLE"):
		return "HAGGLER: this FIXER makes no trap ready."
	if not can_mend(s):
		return _FIXED if s.phase == Phase.RUN else "Not now."
	if not sprung(s).has(n):
		var sprang := s.fired.any(func(t: RaidBTrap) -> bool: return t.corner == n)
		if s.is_last() and sprang:
			return "Not in the FIXER's streets."
		return "It is ready already." if RaidBTraps.at(s, n) != null else "Nothing sprung here."
	var t := RaidBTraps.at(s, n)
	if t != null:
		_swap(s, t, t.cooling(0))
	else:
		var last: RaidBTrap = null
		for q in s.fired:
			if q.corner == n:
				last = q
		s.fired = s.fired.filter(func(q: RaidBTrap) -> bool: return q != last)
		lay(s, last.as_new(n))
	t = RaidBTraps.at(s, n)
	if RaidBTalents.owns(s, _mender(s, n), "W_FOREMAN") and not t.wired:
		s.traps = s.traps.filter(func(q: RaidBTrap) -> bool: return q != t)
		s.kit[t.kind] += 1
		s.hand_traps += 1
		s.bag = s.bag + ([RaidBPiece.new(t.kind, t.who, NONE)] as Array[RaidBPiece])
		if t.bought:
			_add_spare(s, t.kind, 1)
		s.live_hand += 1
		RaidBTalents.note(s, "W_FOREMAN", "back in hand", n)
	s.forget(n)
	_has_mended(s, n)
	return ""


## The corners with a sprung trap that could be made ready again.
static func sprung(s: RaidBState) -> PackedInt32Array:
	var out := PackedInt32Array()
	for t in s.traps:
		if t.cool:
			out.append(t.corner)
	for t in s.fired:
		if RaidBTraps.at(s, t.corner) == null and not out.has(t.corner):
			out.append(t.corner)
	if s.is_last():
		out = PackedInt32Array(Array(out).filter(func(n: int) -> bool: return not _fixers(s, n).is_empty()))
	out = PackedInt32Array(Array(out).filter(func(n: int) -> bool: return not RaidBTalents.owns(s, _mender(s, n), "HAGGLE")))
	out.sort()
	return out


## Why the ready trap of corner `n` cannot go to corner `to` now, by REROUTE or FIELD REFIT, or "".
static func no_rewire(s: RaidBState, n: int, to: int) -> String:
	var t := RaidBTraps.at(s, n)
	var fits := can_refit(s, t)
	if not (fits and _is_next(s, n, to)) and (s.phase != Phase.RUN or s.rewire < 1):
		return "FIELD REFIT: only to the next corner." if fits else "Burn the card REROUTE first."
	if t == null:
		return "No trap here."
	if t.cool:
		return "Only a trap that is ready."
	if RaidBTraps.at(s, to) != null:
		return "A trap stands here already."
	if s.is_last() and t.place >= 0 and RaidBCrew.place_at(s, to) != RaidBCrew.place_now(s, t.place):
		return "It stays in the streets of the %s." % RaidBNames.place(s, RaidBCrew.place_now(s, t.place))
	# as if it lay nowhere while it is on its way
	var out := _counts_outside(s, n)
	s.outside -= out
	var no := no_trap(s, to, t.kind)
	s.outside += out
	return no


## REROUTE, or FIELD REFIT to the next corner: puts the ready trap of corner `n` on corner `to` while they walk, by the rules for laying one.
static func rewire(s: RaidBState, n: int, to: int) -> String:
	var no := no_rewire(s, n, to)
	if no != "":
		return no
	var t := RaidBTraps.at(s, n)
	var refit := can_refit(s, t) and _is_next(s, n, to)
	s.outside -= _counts_outside(s, n)
	if not s.sites.has("RADIO") and s.map.zone[to] != RaidBHold.YOURS:
		s.outside += 1
	s.traps = s.traps.filter(func(q: RaidBTrap) -> bool: return q != t)
	lay(s, t.moved(to))
	for u in s.units:
		if u.corner == n:
			u.cut = 0
	s.forget(n)
	s.forget(to)
	if refit:
		s.live_refit = true
		RaidBTalents.note(s, "REFIT", "moved here", to)
	else:
		s.rewire -= 1
	return ""


static func _is_next(s: RaidBState, n: int, to: int) -> bool:
	return to >= 0 and to < s.map.zone.size() and s.map.street_between(n, to) >= 0


## 1 when the trap on corner `n` is one of those counted outside our ground.
static func _counts_outside(s: RaidBState, n: int) -> int:
	return 1 if not s.sites.has("RADIO") and s.map.zone[n] != RaidBHold.YOURS and s.outside > 0 else 0


## Whether a trap could be laid while they walk.
static func has_one(s: RaidBState) -> bool:
	return s.hand_traps > 0 and (not s.live_trap or s.has_upgrade("MINUTE"))


## FIELD REFIT: whether trap `t` may move to the next corner now; once a round.
static func can_refit(s: RaidBState, t: RaidBTrap) -> bool:
	return t != null and s.phase == Phase.RUN and not s.live_refit and not t.cool and not t.wired and RaidBTalents.at(s, "REFIT", t.corner)


## GHOST: chooses the side street for the FALSE ORDERS on corner `n`, by the corner it leads to.
static func aim(s: RaidBState, n: int, to: int) -> String:
	if s.phase != Phase.PLAN and s.phase != Phase.RUN:
		return NOT_NOW
	var t := RaidBTraps.at(s, n)
	if t == null or t.cool:
		return "No ready trap here."
	if RaidBShapes.side(s, t) < 0:
		return "These are no FALSE ORDERS of a GHOST."
	if not RaidBShapes.sides(s, n).has(to):
		return "Only a side street of this corner that they do not take anyway."
	if s.phase == Phase.PLAN:
		RaidBPlacing.save(s)
	_swap(s, t, t.aimed(to))
	s.forget(n)
	return ""


## A trap comes back to the hand, to whoever brought it.
static func to_hand(s: RaidBState, kind: String, who: String, place: int) -> void:
	s.kit[kind] += 1
	s.hand_traps += 1
	if who != "":
		s.bag = s.bag + ([RaidBPiece.new(kind, who, place if s.is_last() else NONE)] as Array[RaidBPiece])
	if s.is_last() and place >= 0:
		_add_own(s, place, kind, 1)


static func _take_back(s: RaidBState, old: RaidBTrap) -> String:
	var placed := -1
	for i in s.placed_traps.size():
		if placed < 0 and s.placed_traps[i].corner == old.corner:
			placed = i
	# TRANSFUSION: one that has caught nobody
	var again := placed < 0 and not old.cool and not old.wired and RaidBTalents.at(s, "TRANSF", old.corner)
	if s.phase == Phase.RUN or placed < 0 and not again:
		return "This one stays where it is."
	RaidBPlacing.save(s)
	if again:
		RaidBTalents.note(s, "TRANSF", "back in hand", old.corner)
	if old.free:
		s.radio += 1
	else:
		to_hand(s, old.kind, old.who, old.place)
		if old.bought:
			_add_spare(s, old.kind, 1)
		if s.map.zone[old.corner] != RaidBHold.YOURS and not s.sites.has("RADIO") and not old.over and not s.old_traps.has(old.corner):
			s.outside = maxi(0, s.outside - 1)
	s.traps = s.traps.filter(func(t: RaidBTrap) -> bool: return t != old)
	if old.twin and placed >= 0:
		s.twins += 1
	if old.wired:
		s.wires += 1
	if placed >= 0:
		var left := s.placed_traps.duplicate()
		left.remove_at(placed)
		s.placed_traps = left
	return ""


## Takes a trap of this kind out of the hand and writes on `t` whose it is.
static func _from_hand(s: RaidBState, t: RaidBTrap) -> void:
	if s.is_last():
		var here := RaidBCrew.place_at(s, t.corner)
		for i in s.own.size():
			if t.place < 0 and s.own[i][t.kind] > 0 and RaidBCrew.place_now(s, i) == here:
				t.place = i
	var brought := t.place >= 0
	for i in s.bag.size():
		if s.bag[i].kind == t.kind and s.bag[i].place == t.place:
			brought = true
			t.who = s.bag[i].who
			var bag := s.bag.duplicate()
			bag.remove_at(i)
			s.bag = bag
			break
	if t.place >= 0:
		_add_own(s, t.place, t.kind, -1)
	var loose := s.kit[t.kind]
	if s.is_last():
		for q in s.own:
			loose -= int(q[t.kind])
	if not brought and int(s.spare_traps.get(t.kind, 0)) >= loose:
		t.bought = true
		_add_spare(s, t.kind, -1)
	s.kit[t.kind] -= 1
	s.hand_traps -= 1


static func _add_spare(s: RaidBState, kind: String, n: int) -> void:
	var left := s.spare_traps.duplicate()
	left[kind] = int(left.get(kind, 0)) + n
	s.spare_traps = left


static func _add_own(s: RaidBState, i: int, kind: String, n: int) -> void:
	var own := s.own.duplicate()
	own[i] = own[i].duplicate()
	own[i][kind] += n
	s.own = own


## Whether the RADIO MAST gives a trap of this kind for corner `n`: any kind the crew brings, in the DMZ.
static func _from_mast(s: RaidBState, n: int, kind: String) -> bool:
	return s.radio > 0 and n >= 0 and n < s.map.zone.size() and s.map.zone[n] == RaidBHold.DMZ and (s.kit.get(kind, 0) > 0 or RaidBCrew.kinds(s).has(kind))


## Why no trap of this kind is left for corner `n`: in the last raid whose streets these are.
static func _no_kit(s: RaidBState, n: int, kind: String) -> String:
	var title: String = s.rules.trap_titles[kind]
	if not s.is_last() or s.kit[kind] < 1:
		return "No %s left." % title
	var i := RaidBCrew.place_at(s, n)
	var there := "the " + RaidBNames.place(s, i)
	var who := PackedStringArray()
	for q in s.crew:
		if RaidBCrew.place_of(s, q) == i:
			who.append(q.sign)
	if who.is_empty():
		return "Nobody is at %s: no traps in its streets." % there
	return "These are %s's streets, round %s: no %s left there." % [" and ".join(who), there, title]


static func _places(s: RaidBState, n: int) -> PackedInt32Array:
	return PackedInt32Array([RaidBCrew.place_at(s, n)]) if s.is_last() else PackedInt32Array()


static func can_mend(s: RaidBState) -> bool:
	if s.phase != Phase.RUN:
		return false
	if not s.is_last():
		return s.skill == "FIXER" and not s.rearmed
	return RaidBCrew.on_duty(s, "FIXER").any(func(q: RaidBPerson) -> bool: return not s.mended.has(q.sign))


## The FIXERS of the last raid who can still do that for corner `n`.
static func _fixers(s: RaidBState, n: int) -> Array[RaidBPerson]:
	return RaidBCrew.on_duty(s, "FIXER", _places(s, n)).filter(func(q: RaidBPerson) -> bool: return not s.mended.has(q.sign))


## The FIXER who would do it for corner `n`, by call sign, or "".
static func _mender(s: RaidBState, n: int) -> String:
	if not s.is_last():
		return s.who
	var l := _fixers(s, n)
	return "" if l.is_empty() else l[0].sign


static func _has_mended(s: RaidBState, n: int) -> void:
	if not s.is_last():
		s.rearmed = true
		return
	var mended := s.mended.duplicate()
	mended.append(_mender(s, n))
	s.mended = mended


static func _swap(s: RaidBState, t: RaidBTrap, other: RaidBTrap) -> void:
	s.traps = RaidBTraps.changed(s.traps, func(q: RaidBTrap) -> RaidBTrap: return other if q == t else q)
