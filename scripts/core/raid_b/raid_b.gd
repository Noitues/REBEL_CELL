class_name RaidB
extends RefCounted
## A slow-burn raid being played: the one door to its rules for everybody outside. A move changes `state` and returns ""
## when it is done, or why not; a question changes nothing. Same order and same moves: same raid. Nothing in it is chance
## once it is made. Looking ahead (`ahead`) can take many milliseconds: ask on a copy, off the main thread.

const NOT_NOW := RaidBCrew.NOT_NOW
const Phase := RaidBState.Phase

var state: RaidBState

var _ground: RaidBGround
var _order: RaidBOrder
## The streets once more for beside(): a map notes the ways it was asked for, and two threads must not write on one.
var _streets_beside: RaidBMap = null


## A new raid, before anybody is posted.
static func open(order: RaidBOrder, ground: RaidBGround, rules: RaidBData) -> RaidB:
	var raid := RaidB.new()
	raid._ground = ground
	raid._order = order
	raid.state = _made(order, ground, rules)
	return raid


## Who holds the site under attack, in the last raid our HQ.
func guard(sign: String) -> String:
	return RaidBCrew.guard(state, sign)


## Posts somebody at district `d`; `sign` "": the first one free, or takes away who is there.
func post(d: int, sign: String = "") -> String:
	return RaidBCrew.post(state, d, sign)


## A roadblock on street `e`: while we plan, or once a round one held back while they walk. Again on a new one: takes it back.
func block(e: int) -> String:
	return RaidBPlacing.block(state, e)


## Why no roadblock can go up on street `e` now, or "".
func no_block(e: int) -> String:
	return RaidBPlacing.no_block(state, e)


## Moves a roadblock to another street while they walk.
func drive(e: int, to: int) -> String:
	return RaidBPlacing.drive(state, e, to)


## Why the roadblock on street `e` cannot be moved now, or "".
func no_move(e: int) -> String:
	return RaidBPlacing.no_move(state, e)


## Opens or shuts our STEEL GATE on street `e`.
func gate(e: int) -> String:
	return RaidBPlacing.gate(state, e)


## A trap of this kind on corner `n`: while we plan, or once a round one held back while they walk. Again on a new one: takes it back.
func trap(n: int, kind: String) -> String:
	return RaidBLaying.trap(state, n, kind)


## Why no trap of this kind can go on corner `n` now, whatever lies there, or "".
func no_trap(n: int, kind: String) -> String:
	return RaidBLaying.no_trap(state, n, kind)


## How many traps of this kind can go on corner `n`.
func kit_at(n: int, kind: String) -> int:
	return RaidBLaying.kit_at(state, n, kind)


## DOUBLE UP: doubles the trap placed on corner `n` this round, or takes that back while we plan.
func twin(n: int) -> String:
	return RaidBLaying.twin(state, n)


## TRIPWIRES: wires the trap on corner `n`, or takes that back while we plan.
func wire(n: int) -> String:
	return RaidBLaying.wire(state, n)


## A FIXER makes the sprung trap on corner `n` ready again.
func rearm(n: int) -> String:
	return RaidBLaying.rearm(state, n)


## REROUTE, or FIELD REFIT to the next corner, moves the ready trap of corner `n` to corner `to`.
func rewire(n: int, to: int) -> String:
	return RaidBLaying.rewire(state, n, to)


## A GHOST chooses the side street of the FALSE ORDERS on corner `n`.
func aim(n: int, to: int) -> String:
	return RaidBLaying.aim(state, n, to)


## Everything that can still be set off, whether or not it would do anything now.
func ready() -> Array[RaidBUse]:
	return RaidBTargets.ready(state)


## Why setting `x` off now would do nothing, or "".
func why(x: RaidBUse) -> String:
	return RaidBTargets.why(state, x)


## The units `x` would do something to now.
func affected(x: RaidBUse) -> Array[RaidBUnit]:
	return RaidBTargets.affected(state, x)


## The roadblocks of which one has to go before a container may shut street `e`.
func openers(e: int) -> PackedInt32Array:
	return RaidBTargets.openers(state, e)


## Sets `x` off.
func fire(x: RaidBUse) -> String:
	return RaidBSpring.fire(state, x)


## Burns card `k`.
func burn(k: String) -> String:
	return RaidBCards.burn(state, k)


## Takes back the last move of this planning.
func undo() -> String:
	return RaidBPlacing.undo(state)


## They walk again. `counts`: what the best roadblock of this planning gains us is told in the raid's plays. That looks ahead once for each of them,
## and only who compares with the browser reads it: nothing of a roadblock stays after a raid (`RaidBAfter.best_of`).
func start(counts: bool = true) -> String:
	if state.phase != Phase.PLAN:
		return NOT_NOW
	if counts:
		RaidBPlaying.plan(state)
	# from now on the wired trap stays the wired one
	if RaidBTraps.wired(state) != null:
		state.traps = RaidBTraps.changed(state.traps, func(t: RaidBTrap) -> RaidBTrap: return t.as_live() if t.wired else t)
	state.phase = Phase.RUN
	state.undo = []
	RaidBEnd.settle(state)
	return ""


## One step: evidence burns, everybody walks. When a round begins, time stops for the next planning. Returns what happened: {type, ...}.
func step() -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	var s := state
	if s.phase != Phase.RUN:
		return events
	var was := s.round
	s.steps += 1
	s.evidence = maxi(0, s.evidence - s.burns_now())
	s.fast = maxi(0, s.fast - 1)
	var before := s.combos
	RaidBWalk.advance(s, events)
	for c in s.combos:
		if not before.any(func(q: RaidBCombo) -> bool: return q.kind == c.kind and q.spring == c.spring):
			events.append({"type": "combo", "combo": c})
	var boat := mini(s.evidence, s.rules.boat * int(s.sites.get("HARBOR", 0)))
	if s.round > was and boat > 0:
		s.evidence -= boat
		events.append({"type": "boat", "by": boat})
	if s.evidence <= 0:
		RaidBEnd.over(s, false)
		events.append({"type": "clean"})
		return events
	var asks: Array[RaidBAsk] = []
	for e in events:
		if e["type"] == "fell" and e["who"] != "":
			asks.append(RaidBAsk.new(e["i"], e["who"], e["lost"]))
	s.asks = asks
	if not asks.is_empty():
		s.asked_round = was
		s.phase = Phase.STAY
		events.append({"type": "stay"})
		return events
	_onwards(events, was)
	return events


## The answer when they stand at the site: `yes` burns more at once, and whoever holds it is caught. In the last raid the same is asked for every site that falls, and the raid goes on: `events` takes what follows then.
func stay(yes: bool, events: Array[Dictionary] = []) -> String:
	var s := state
	if s.phase != Phase.STAY:
		return NOT_NOW
	if s.asks.is_empty():
		if yes:
			s.evidence = maxi(0, s.evidence - RaidBFate.stay_burns(s))
		RaidBEnd.over(s, yes)
		return ""
	var a := s.asks[0]
	s.asks = s.asks.slice(1)
	var q := s.person(a.who)
	if yes and q != null:
		_leave_behind(q, a.place)
		if not s.evidence:
			s.asks = []
			RaidBEnd.over(s, false)
			return ""
	if s.asks.is_empty():
		s.phase = Phase.RUN
		_onwards(events, s.asked_round)
	return ""


## Why RUN stops after this step, with what `step` or `stay` returned; empty: it walks on. This and the two below look ahead many times and note in `state.notes` what they told.
func stops(events: Array[Dictionary]) -> Array[RaidBStop]:
	return RaidBHalt.after_step(state, events)


## What there is to see when they begin to walk.
func stops_at_start() -> Array[RaidBStop]:
	return RaidBHalt.after_start(state)


## What cannot wait when RUN is to go on after something we did.
func stops_before_run() -> Array[RaidBStop]:
	return RaidBHalt.before_run(state)


## Steps until each unit reaches the site if nothing more is done, by its number; -1: never.
func reach() -> PackedInt32Array:
	return RaidBAhead.arrivals(state)


## How the raid stands if nothing more is done.
func ahead() -> RaidBProspect:
	return RaidBAhead.prospect(state)


## What would happen with this much evidence left.
func fate(left: int) -> RaidBResult:
	return RaidBFate.of(state, left)


## The same raid as it is now, for another thread: nothing either of the two does touches the other. Made on the thread that plays the raid; only one of them may be at work at a time.
func beside() -> RaidB:
	if _streets_beside == null:
		_streets_beside = _map(_order, _ground)
		state.rules.prepare()
	var c := RaidB.new()
	c.state = state.apart(_streets_beside)
	return c


## Looks ahead; `events`: what the step returned (STEP). RUN's stops are told once: call it on beside() and give the answer to take().
func outlook(when: RaidBOutlook.When, events: Array[Dictionary] = []) -> RaidBOutlook:
	var v := RaidBOutlook.new()
	if state.phase == Phase.DONE:
		return v
	match when:
		RaidBOutlook.When.START:
			v.stops = stops_at_start()
		RaidBOutlook.When.STEP:
			v.stops = stops(events)
		RaidBOutlook.When.RUN:
			v.stops = stops_before_run()
	for w in v.stops:
		w.later = null # belongs to the other thread
	v.notes = state.notes
	v.ahead = ahead()
	v.reach = reach()
	v.burns = RaidBAhead.burn_time(state)
	return v


## Whose ground is whose.
func hold() -> RaidBHold:
	return _ground.hold(_order.world, _order.held, _order.open)


## Takes over what RUN told beside this raid, if nothing was done to it since.
func take(v: RaidBOutlook) -> void:
	if v.notes != null:
		state.notes = v.notes


static func _map(order: RaidBOrder, ground: RaidBGround) -> RaidBMap:
	return RaidBMap.new(ground.city, ground.hold(order.world, order.held, order.open), order.streets, order.lasting)


static func _made(order: RaidBOrder, ground: RaidBGround, rules: RaidBData) -> RaidBState:
	var s := RaidBState.new()
	var streets := order.streets
	s.order = order
	s.rules = rules
	s.map = _map(order, ground)
	s.crew = RaidBColumn.pack(rules, order.crew, order.seed_number, order.raid)
	var wanted := streets.pair.duplicate()
	wanted.append(streets.target if not streets.last else order.world.home)
	for d in wanted:
		s.posts.append(RaidBPost.new(d, "" if d == order.world.home else order.world.districts[d].kind, true))
	for d in order.held:
		if not wanted.has(d):
			s.posts.append(RaidBPost.new(d, order.world.districts[d].kind, false))
	if order.has_talents():
		for p in s.posts:
			s.areas[p.district] = ground.area_of(order.world, p.district, s.map)
	for i in streets.pair.size():
		s.goals.append(RaidBGoal.new(s.map.goals[i], streets.pair[i], order.world.districts[streets.pair[i]].kind))
	s.due = PackedInt32Array([(rules.last_clock if streets.last else rules.clock)[0], RaidBMap.FAR])
	s.wires = 1 if s.has_upgrade("WIRES") else 0
	s.cards_burned = order.burned
	if order.raid > 0:
		var left: Array = Array(rules.cards).filter(func(k: String) -> bool: return not order.burned.has(k))
		s.cards = PackedStringArray(RaidBDice.new(order.seed_number * 43 + 3).deal(left, rules.cards_dealt + order.dealt))
	_line_up(s)
	s.start = RaidBFate.evidence(s)
	s.evidence = s.start
	for e in s.map.steel.size():
		if s.map.steel[e]:
			s.blocks.append(e)
	for es in s.map.leaves:
		s.gates.append(RaidBGate.new(es, false, rules.gate_opens, rules.gate_shuts))
	for e in order.standing_blocks:
		RaidBPlacing.leave_standing(s, s.map.city_street.find(e))
	for t in order.standing_traps:
		var n := s.map.city_corner.find(t.corner)
		if n >= 0 and not s.map.is_place(n) and RaidBPlacing.walk_from(s)[n] >= rules.ahead:
			RaidBLaying.lay(s, t.as_new(n))
			s.old_traps.append(n)
	for q in s.crew:
		var d: int = order.locks.get(q.sign, RaidBMap.NONE)
		if s.posts.any(func(p: RaidBPost) -> bool: return p.district == d) and s.posted(d).is_empty():
			s.locks[q.sign] = d
			s.at[q.sign] = d
	RaidBCrew.outfit(s)
	if order.who != "":
		RaidBCrew.guard(s, order.who)
	elif not s.locks.is_empty():
		RaidBCrew.fill(s)
	elif s.crew.is_empty():
		s.phase = Phase.PLAN # nobody is left to hold it
	return s


## The column at its gate: the first group with a gap between one and the next, the later ones behind their own gates.
static func _line_up(s: RaidBState) -> void:
	var o := s.order
	var m := s.map
	var column := RaidBColumn.draw(s.rules, o.seed_number, o.raid, o.hard, o.streets.last)
	var gap := RaidBDice.new(o.seed_number * 31 + 1)
	var all: Dictionary[String, int] = {}
	var count: Dictionary[String, int] = {}
	for c in column:
		all[c[0]] = int(all.get(c[0], 0)) + 1
	var behind := 0
	var is_first := true
	for c in column:
		var u := RaidBUnit.new()
		var kind: String = c[0]
		count[kind] = int(count.get(kind, 0)) + 1
		u.id = s.units.size()
		u.kind = RaidBUnit.NAMES.find(kind) as RaidBUnit.Kind
		u.number = count[kind] if all[kind] > 1 else 0
		u.group = c[1]
		u.door = m.joins[u.group - 1] if u.group else m.entry
		if not m.aims.is_empty():
			u.goal = m.aims[u.group]
		if not u.group:
			if not is_first:
				behind += s.rules.gaps[gap.below(s.rules.gaps.size())]
			is_first = false
			u.wait = behind
			if not behind:
				u.corner = m.entry
				u.trail = RaidBTrail.new(m.entry)
		s.units.append(u)


## The end of a step, after the questions of the places that fell in it. `was`: the round before it.
func _onwards(events: Array[Dictionary], was: int) -> void:
	var s := state
	for u in s.units:
		if not RaidBWalk.arrived(s.map, u):
			continue
		if RaidBFate.may_stay(s):
			s.phase = Phase.STAY
			events.append({"type": "stay"})
		else:
			RaidBEnd.over(s, false)
		events.append({"type": "site"})
		return
	if RaidBEnd.settle(state):
		events.append({"type": "safe"})
		return
	if s.round > was:
		events.append({"type": "line", "round": s.round})
		RaidBEnd.mark(s)
		RaidBCrew.supply(s)
		s.phase = Phase.PLAN


## Somebody stays behind at place `i` of the last raid.
func _leave_behind(q: RaidBPerson, i: int) -> void:
	var s := state
	s.stayed = s.stayed + ([RaidBLeft.new(q, i)] as Array[RaidBLeft])
	var bricks := s.bricks.duplicate()
	bricks[i] = 0
	s.bricks = bricks
	s.crew = s.crew.filter(func(x: RaidBPerson) -> bool: return x != q)
	RaidBTalents.settle(s)
	if s.who == q.sign:
		s.who = ""
		for x in s.crew:
			if RaidBCrew.place_of(s, x) == s.goals.size():
				s.who = x.sign
				break
	s.evidence = maxi(0, s.evidence - RaidBFate.stay_burns(s))

