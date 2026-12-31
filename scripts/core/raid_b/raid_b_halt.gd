class_name RaidBHalt
extends RefCounted
## Why RUN stops: told once each, and never without something to click. All of it looks ahead many times: ask on a copy,
## off the main thread, and take over its `notes`.

const NONE := RaidBMap.NONE
const What := RaidBStop.What
## Blocks nobody walks more of in one step.
const _STEP := 2


## After a step; `events`: what happened in it. Empty: walk on.
static func after_step(s: RaidBState, events: Array[Dictionary]) -> Array[RaidBStop]:
	if s.phase != RaidBState.Phase.RUN or _is_powerless(s):
		return []
	var out := RaidBWatch.news(s, RaidBWatch.all(s))
	RaidBWatch.tell(s, out)
	_add_near(s, out)
	_add_move(s, out)
	_add_swap(s, out)
	_add_voice(s, out)
	_add_door(s, out)
	return _happened(s, events) + out


## When they begin to walk: everything that is new.
static func after_start(s: RaidBState) -> Array[RaidBStop]:
	var out := RaidBWatch.news(s, RaidBWatch.all(s))
	RaidBWatch.tell(s, out)
	return out


## Before RUN goes on after something we did: what cannot wait a step, a cut or a piece that would reach fewer then.
static func before_run(s: RaidBState) -> Array[RaidBStop]:
	var out: Array[RaidBStop] = RaidBWatch.news(s, RaidBWatch.all(s)).filter(func(w: RaidBStop) -> bool: return w.what == What.CUT or w.cut or w.less)
	RaidBWatch.tell(s, out)
	return out


## Whether nothing of ours can change anything before the next planning.
static func _is_powerless(s: RaidBState) -> bool:
	if _may_block(s) or _may_trap(s) or s.radio > 0 or s.rewire > 0 or s.yard > 0 or not s.card_played and not s.cards.is_empty():
		return false
	if s.gates.any(func(g: RaidBGate) -> bool: return RaidBPlacing.no_gate(s, g.streets[0]) == ""):
		return false
	if RaidBLaying.can_mend(s) and not RaidBLaying.sprung(s).is_empty():
		return false
	if Array(s.blocks).any(func(e: int) -> bool: return RaidBPlacing.no_move(s, e) == ""):
		return false
	var units := PackedInt32Array()
	for u in s.walking():
		units.append(u.id)
	return not RaidBTargets.ready(s).any(func(x: RaidBUse) -> bool: return RaidBTargets.why(s, x) == "" or RaidBWatch.comes_back(s, x, units))


static func _may_block(s: RaidBState) -> bool:
	var left := s.hand_blocks
	for n in s.bricks:
		left += n
	return s.market > 0 or left > 0 and (not s.live_block or s.has_upgrade("MINUTE"))


static func _may_trap(s: RaidBState) -> bool:
	return s.hand_traps > 0 and (not s.live_trap or s.has_upgrade("MINUTE"))


## They are close to the site, and a roadblock would still hold them up. A second time when they are closer still.
static func _add_near(s: RaidBState, out: Array[RaidBStop]) -> void:
	var t := s.notes
	var u := RaidBCards.first(s)
	var left := _blocks_left(s, u) if _goes_on(u) else RaidBWays.FAR
	if left > s.rules.near_site:
		t.near_at = -1
		t.near_twice = false
		return
	var at := RaidBAhead.prospect(s).value + s.steps
	var again := t.near_at >= 0
	if again and (t.near_twice or left > s.rules.near_again or at > t.near_at):
		return
	var tools := _tools(s, u)
	if tools.is_empty():
		return
	t.near_at = at
	t.near_twice = again
	var close := _close(s)
	out.append(RaidBStop.at_corner(What.NEAR, s.map.exit, "%s You have %s." % [_close_words(s, u, close), " and ".join(tools)]))
	out[-1].units = _numbers(close)


## The roadblock tools that would still hold up the first unit.
static func _tools(s: RaidBState, u: RaidBUnit) -> PackedStringArray:
	var out := PackedStringArray()
	var ahead := Array(_streets(s, RaidBAhead.route(s, u)))
	var value := RaidBAhead.prospect(s).value
	if _may_block(s) and ahead.any(func(e: int) -> bool:
		var c := s.copy()
		return RaidBPlacing.block(c, e) == "" and RaidBAhead.prospect(c).value > value if RaidBPlacing.no_block(s, e) == "" else false):
		out.append("the MARKET roadblock" if s.market > 0 else "a held roadblock")
	if s.moved < RaidBPlacing.moves(s) and Array(s.blocks).any(func(b: int) -> bool:
		return ahead.any(func(e: int) -> bool:
			var c := s.copy()
			return RaidBPlacing.drive(c, b, e) == "" and RaidBAhead.prospect(c).value > value)):
		out.append("a roadblock you may move")
	return out


## Who is near the site: all of them, not only the first.
static func _close(s: RaidBState) -> Array[RaidBUnit]:
	return s.on_map().filter(func(q: RaidBUnit) -> bool: return not q.back and _blocks_left(s, q) <= s.rules.near_site)


## The same in words; `u`: the first of them.
static func _close_words(s: RaidBState, u: RaidBUnit, l: Array[RaidBUnit]) -> String:
	var far := 0
	var breaks := 0
	for q in l:
		var way := RaidBAhead.route(s, q)
		far = maxi(far, way.size() - 1)
		if q.kind == RaidBUnit.Kind.TRUCK:
			breaks = maxi(breaks, _breaking(s, q, way))
	var out := ""
	if l.size() > 1:
		out = "%s are %s from the site or less." % [RaidBNames.units(l), RaidBNames.blocks(far)]
	else:
		out = "%s is %s from the %s." % [RaidBNames.unit(u), RaidBNames.blocks(far), RaidBNames.goal(s, u) if s.is_last() else "site"]
	if breaks:
		out += " %s needs %s more to break through." % ["A truck" if l.size() > 1 else "It", RaidBNames.steps(breaks)]
	return out


## The steps a truck still needs for the roadblocks on its way.
static func _breaking(s: RaidBState, u: RaidBUnit, way: PackedInt32Array) -> int:
	var v := 0
	for e in _streets(s, way):
		if u.smash_street == e:
			v += u.smash_left
		elif s.blocks.has(e):
			v += RaidBField.smash(s, e)
	return v


## A move of a roadblock that turns a crowd round, once a round, when it is at its best.
static func _add_move(s: RaidBState, out: Array[RaidBStop]) -> void:
	if s.notes.move_round == s.round:
		return
	var q := _at_peak(s, _big_move)
	if q.x < 0:
		return
	s.notes.move_round = s.round
	var turned := _turned(s, q.z, q.w)
	out.append(RaidBStop.at_corner(What.MOVE, q.y, "A roadblock you may move would send %s a long way round now." % (RaidBNames.people(turned.size()) if turned.size() > 1 else "the first one")))
	out[-1].block = q.z
	out[-1].block_to = q.w
	out[-1].units = _numbers(turned if turned.size() > 1 else _first_at(s, q.y))


## A container of the FREIGHT YARD in place of a roadblock, once a raid.
static func _add_swap(s: RaidBState, out: Array[RaidBStop]) -> void:
	if s.notes.swap:
		return
	var q := _at_peak(s, _big_swap)
	if q.x < 0:
		return
	s.notes.swap = true
	out.append(RaidBStop.at_piece(What.SWAP, RaidBUse.yard(q.y), "FREIGHT YARD CONTAINER: shut this street and take a roadblock away, and they turn round."))


## What `find` has now, if it is not worth as much after the next step; x is its worth, -1: nothing.
static func _at_peak(s: RaidBState, find: Callable) -> Vector4i:
	var q: Vector4i = find.call(s)
	if q.x < 0:
		return q
	var c := s.copy()
	RaidBWalk.advance(c)
	if c.round == s.round and find.call(c).x >= q.x:
		return Vector4i(-1, 0, 0, 0)
	return q


## The move worth stopping for, on the next streets of the first unit and of the biggest crowd: steps the crowd loses, a corner, the roadblock, its new street.
static func _big_move(s: RaidBState) -> Vector4i:
	var r := s.rules
	var m := s.map
	var best := Vector4i(-1, 0, 0, 0)
	if s.moved >= RaidBPlacing.moves(s):
		return best
	var mine := Array(s.blocks).filter(func(e: int) -> bool: return not m.steel[e])
	var crowd: Dictionary[int, Array] = {}
	var big: RaidBUnit = null
	for u in s.on_map():
		if u.back:
			continue
		if not crowd.has(u.corner):
			crowd[u.corner] = []
		crowd[u.corner].append(u)
	for n in crowd:
		if big == null or crowd[n].size() > crowd[big.corner].size() or crowd[n].size() == crowd[big.corner].size() and crowd[n][0].id < big.id:
			big = crowd[n][0]
	if mine.is_empty() or big == null:
		return best
	var first := RaidBCards.first(s)
	var streets := PackedInt32Array()
	for u in [first, big]:
		if _goes_on(u):
			for e in _streets(s, RaidBAhead.route(s, u).slice(0, r.look)):
				if not streets.has(e):
					streets.append(e)
	var before := RaidBAhead.arrivals(s)
	var value := RaidBAhead.prospect(s).value
	var units := s.walking()
	for e in streets:
		for k: int in mine:
			if k == e or RaidBPlacing.apart(m, k, e) > RaidBPlacing.drive_far(s):
				continue
			var c := s.copy()
			if RaidBPlacing.drive(c, k, e) != "":
				continue
			var after := RaidBAhead.arrivals(c)
			var sum := 0
			var turned := 0
			for u in units:
				var v := RaidBWatch.later(before, after, u.id)
				sum += maxi(0, v)
				turned += 1 if v >= r.round_steps else 0
			if turned < r.round_units and RaidBWatch.soonest(c, after) - value < r.move_first:
				continue
			if sum > best.x:
				best = Vector4i(sum, first.corner if first != null and first.corner >= 0 else big.corner, k, e)
	return best


## Who turns round when the roadblock of street `e` moves to street `to`.
static func _turned(s: RaidBState, e: int, to: int) -> Array[RaidBUnit]:
	var c := s.copy()
	RaidBPlacing.drive(c, e, to)
	var before := RaidBAhead.arrivals(s)
	var after := RaidBAhead.arrivals(c)
	return s.walking().filter(func(u: RaidBUnit) -> bool: return RaidBWatch.later(before, after, u.id) >= s.rules.round_steps)


## The first one, who stands on corner `n`.
static func _first_at(s: RaidBState, n: int) -> Array[RaidBUnit]:
	var first := RaidBCards.first(s)
	if first != null and first.corner == n:
		return [first]
	return s.on_map().filter(func(u: RaidBUnit) -> bool: return u.corner == n and not u.back).slice(0, 1)


static func _numbers(list: Array[RaidBUnit]) -> PackedInt32Array:
	var out := PackedInt32Array()
	for u in list:
		out.append(u.id)
	return out


## A container that may only shut a street once a roadblock is taken away, where that costs the first one much: steps, street, that roadblock.
static func _big_swap(s: RaidBState) -> Vector4i:
	var best := Vector4i(-1, 0, 0, 0)
	var u := RaidBCards.first(s)
	if s.yard < 1 or not _goes_on(u):
		return best
	var value := RaidBAhead.prospect(s).value
	for e in _streets(s, RaidBAhead.route(s, u).slice(0, s.rules.swap_look)):
		if not RaidBTargets.in_yard(s, e):
			continue
		for off in RaidBTargets.openers(s, e):
			var c := s.copy()
			RaidBSpring.spring(c, RaidBUse.yard(e, off))
			var v := RaidBAhead.prospect(c).value - value
			if v >= s.rules.swap and v > best.x:
				best = Vector4i(v, e, off, 0)
	return best


## A commander who frees somebody with the next step.
static func _add_voice(s: RaidBState, out: Array[RaidBStop]) -> void:
	var by: RaidBUnit = null
	var freed: Array[RaidBUnit] = []
	for u in s.on_map():
		var c := RaidBWalk.hears(s, u) if u.hold > 1 else null
		if c != null:
			by = by if by != null else c
			freed.append(u)
	if not freed.any(func(u: RaidBUnit) -> bool: return not s.notes.freed.has(u.id)):
		return
	var told := s.notes.freed.duplicate()
	for u in freed:
		told.append(u.id)
	s.notes.freed = told
	out.push_front(RaidBStop.at_corner(What.VOICE, by.corner, "The %s frees %s next step." % [RaidBNames.unit(by), RaidBNames.units(freed)]))
	out[0].units = _numbers(freed)


## Somebody walks into the site with the next step while something could still be used.
static func _add_door(s: RaidBState, out: Array[RaidBStop]) -> void:
	if s.notes.door_step == s.steps or s.evidence <= s.burns_now():
		return
	if not s.on_map().any(func(u: RaidBUnit) -> bool: return RaidBShapes.left(s, u) <= _STEP):
		return
	var value := RaidBAhead.prospect(s).value
	var c := s.copy()
	c.stone = true
	RaidBWalk.advance(c)
	var inside: Array[RaidBUnit] = []
	for u in c.on_map():
		if RaidBWalk.in_place(s.map, u):
			inside.append(s.units[u.id])
	if inside.is_empty():
		return
	var who := inside[0]
	var left := PackedStringArray()
	var pieces: Array[RaidBUse] = []
	for w in RaidBWatch.all(s):
		if RaidBTargets.why(s, w.use) != "":
			continue
		var q := s.copy()
		RaidBSpring.spring(q, w.use)
		if RaidBAhead.prospect(q).value > value:
			left.append(RaidBNames.piece(s, w.use))
			pieces.append(w.use)
	if not s.card_played and Array(s.cards).any(func(k: String) -> bool:
		var q := s.copy()
		return k == "OVERCLOCK" or RaidBCards.burn(q, k) == "" and RaidBAhead.prospect(q).value > value):
		left.append("a card")
	if left.is_empty():
		return
	s.notes.door_step = s.steps
	var where := "" if not s.is_last() else "to the %s" % RaidBNames.goal(s, who)
	out.push_front(RaidBStop.at_corner(What.DOOR, s.map.exit, "%s walks in%s next step. You have %s." % [RaidBNames.unit(who), where, ", ".join(left)]))
	out[0].units = _numbers(inside.filter(func(u: RaidBUnit) -> bool: return not RaidBWalk.in_place(s.map, u)))
	out[0].pieces = pieces


## What happened by itself in this step: a place fell, a combo, the wired trap, a truck at a roadblock.
static func _happened(s: RaidBState, events: Array[Dictionary]) -> Array[RaidBStop]:
	var out: Array[RaidBStop] = []
	for e in events:
		match e["type"]:
			"fell":
				out.append(RaidBStop.at_corner(What.FELL, e["n"], _fell(s, e)))
				out[-1].place = e["i"]
			"combo":
				var c: RaidBCombo = e["combo"]
				if s.rules.combo_of(c.kind).hint == "":
					continue
				out.append(RaidBStop.at_corner(What.COMBO, c.corner, RaidBTales.combo(s, c)) if c.corner >= 0 else RaidBStop.at_street(What.COMBO, c.street, RaidBTales.combo(s, c)))
				out[-1].combo = c
			"sprung":
				var title: String = s.rules.trap_titles[e["kinds"][0]]
				var lost := "%s %s up to %s" % [RaidBNames.people(e["lose"]), "lose" if e["lose"] > 1 else "loses", RaidBNames.steps(e["most"])]
				out.append(RaidBStop.at_corner(What.SPRUNG, e["n"], "Your wired %s sprang: %s." % [title, lost if e["lose"] else "it caught " + RaidBNames.people(e["us"].size())]))
			"smashed":
				var n := s.on_map().filter(func(u: RaidBUnit) -> bool: return u.kind != RaidBUnit.Kind.TRUCK and not u.back and _streets(s, RaidBAhead.route(s, u)).has(e["e"])).size()
				if n > 1:
					out.append(RaidBStop.at_street(What.BROKE, e["e"], "A truck broke through: %s change their way." % RaidBNames.people(n)))
	return out


static func _fell(s: RaidBState, e: Dictionary) -> String:
	var n: int = e["us"].size()
	var who: String = e["who"]
	var out := "The %s has fallen%s" % [RaidBNames.place(s, e["i"]), ": %s %s on to your HQ." % [RaidBNames.people(n), "go" if n > 1 else "goes"] if n else "."]
	if who == "":
		return out
	return out + (" %s stayed behind." % who if s.stayed.any(func(q: RaidBLeft) -> bool: return q.sign == who) else " %s is at the HQ." % who)


static func _goes_on(u: RaidBUnit) -> bool:
	return u != null and u.corner >= 0 and not u.back


## Blocks unit `u` still has to walk, as the roadblocks stand.
static func _blocks_left(s: RaidBState, u: RaidBUnit) -> int:
	return s.map.field(s, u.way_key()).d[u.corner]


static func _streets(s: RaidBState, way: PackedInt32Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	for i in range(1, way.size()):
		out.append(s.map.street_between(way[i - 1], way[i]))
	return out
