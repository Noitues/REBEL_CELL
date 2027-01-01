class_name RaidBTales
extends RefCounted
## What a combo did and what an act gained, in the words of the report.


## What a combo did: by its name for the twelve that have one (STAMPEDE: 5 units back 6), in ordinary words for the rest; "" where what happened to the units says it.
static func combo(s: RaidBState, c: RaidBCombo) -> String:
	var data := s.rules.combo_of(c.kind)
	return "%s: %s." % [data.title, _effect(s, data.effect, c)] if data.hint != "" else _plain(c)


## What the crowd and the first one lost, never twice the same. `sum`: how many come later, their steps in all; `one`: the only one.
static func loss(s: RaidBState, sum: Vector2i, one: RaidBUnit, was: RaidBProspect, now: RaidBProspect, safe: bool) -> String:
	var out := PackedStringArray()
	var gain := _gain(s, was, now)
	if sum.x > 1:
		out.append("%s lose %s between them." % [RaidBNames.people(sum.x), RaidBNames.steps(sum.y)])
	elif sum.x and not safe and (gain == "" if s.is_last() else sum.y != now.value - was.value):
		out.append("%s loses %s." % [RaidBNames.unit(one), RaidBNames.steps(sum.y)])
	if safe:
		out.append("Nobody gets there in time now.")
	elif gain != "":
		out.append(gain)
	return " ".join(out)


## A last street shut on a column that has walked deep, or "".
static func long_round(s: RaidBState, units: Array[RaidBUnit], before: PackedInt32Array, after: PackedInt32Array) -> String:
	var lines := s.map.lines
	var n := 0
	for u in units:
		if u.out or u.corner < 0 or u.back or RaidBWatch.later(before, after, u.id) - u.hold < s.rules.round_steps:
			continue
		var deep := lines[0]
		if s.is_last():
			deep = lines[u.group] if u.group < lines.size() and lines[u.group] else lines[1]
		if (RaidBShapes.left(s, u) if s.is_last() else s.map.hop(s.map.exit)[u.corner]) <= deep:
			n += 1
	return "" if n < s.rules.round_units else "LONG WAY ROUND: %s walked in deep for nothing." % RaidBNames.people(n)


## Who stands in reach of trap `t` and would not be caught if it sprang now, and why.
static func spared(s: RaidBState, t: RaidBTrap) -> String:
	var area := RaidBTraps.reach(s, t)
	var got: Array[RaidBUnit] = []
	for q in RaidBCast.of(s, t).touches:
		got.append(q.unit)
	var by: Dictionary[String, Array] = {}
	for u in s.on_map():
		if area.has(u.corner) and not RaidBWalk.in_place(s.map, u) and not got.has(u):
			_group(by, _why_spared(s, t, u), u)
	var out := PackedStringArray()
	for k in by:
		out.append("%s (%s)" % [RaidBNames.units(_typed(by[k])), k])
	return "" if out.is_empty() else "Not caught: %s." % ", ".join(out)


## What piece `x` will do from now on, or "".
static func promise(s: RaidBState, x: RaidBUse) -> String:
	if x.what == RaidBUse.What.YARD or x.what == RaidBUse.What.SPAN and s.map.kinds[s.map.spans[x.number]] == RaidBoardCity.Kind.OVERPASS:
		return "The street is shut."
	if x.what == RaidBUse.What.SPAN:
		return "Shut for %s." % RaidBNames.steps(s.rules.bridge)
	var t := RaidBTraps.at(s, x.number)
	var long := RaidBNames.steps(RaidBTraps.length(s, t))
	if RaidBShapes.is_fused(s, t):
		return "It starts in %s and burns for %s." % [RaidBNames.steps(s.rules.fuse), long]
	if RaidBTraps.is_door(s, t.kind):
		return "For %s it turns back whoever walks in." % long
	if t.kind != "FIRE":
		return ""
	var streets := RaidBShapes.streets(s, t)
	if not streets.is_empty():
		return "The next %s are shut for %s." % [RaidBNames.blocks(streets.size()), long]
	return ("Its corner and those beside it are shut for %s." if RaidBTraps.reach(s, t).size() > 1 else "Its corner is shut for %s.") % long


## Adds unit `u` to those of whom the same is said.
static func _group(by: Dictionary[String, Array], what: String, u: RaidBUnit) -> void:
	if not by.has(what):
		by[what] = []
	by[what].append(u)


static func _typed(list: Array) -> Array[RaidBUnit]:
	var out: Array[RaidBUnit] = []
	out.assign(list)
	return out


static func _why_spared(s: RaidBState, t: RaidBTrap, u: RaidBUnit) -> String:
	var door := RaidBTraps.is_door(s, t.kind)
	if door and u.kind == RaidBUnit.Kind.TRUCK:
		return "too heavy"
	if t.kind == "FIRE":
		return "there before the fire"
	if t.kind == "DARK":
		return "in the dark already"
	if t.kind != "ORDERS" and not door:
		return "held as long already"
	return "walking back already" if u.back or u.ram else "a COMMANDER keeps them going"


static func _gain(s: RaidBState, was: RaidBProspect, now: RaidBProspect) -> String:
	if not s.is_last():
		return "You gain %s." % RaidBNames.steps(now.value - was.value) if now.value > was.value else ""
	for i in s.goals.size():
		var a := was.falls[i]
		var b := now.falls[i]
		if s.goals[i].fell or a < 0 or b >= 0 and b <= a:
			continue
		return "The %s%s" % [RaidBNames.place(s, i), " holds until they are in the HQ." if b < 0 else " stands %s longer." % RaidBNames.steps(b - a)]
	return "They reach the HQ %s later." % RaidBNames.steps(now.eta - was.eta) if now.eta > was.eta else ""


static func _effect(s: RaidBState, effect: String, c: RaidBCombo) -> String:
	var n := c.units.size()
	var people := RaidBNames.people(n)
	var long := RaidBNames.steps(c.length)
	match effect:
		"OUT":
			return people + " out"
		"WALL":
			return ("%d streets are" % c.length if c.length > 1 else "the wreck is") + " a wall now"
		"STUCK":
			return "%s stuck %s" % [people, long]
		"BACK":
			return "%s back %d" % [people, c.length]
		"WIDER":
			return "%s more %s %d" % [people, "back" if c.back else "held", c.length]
		"AGAIN":
			return "the %s caught %s and stays ready" % [s.rules.trap_titles[c.trap], people]
	# SPREAD
	return "%s for %s%s" % [Counted.of(c.corners, "corner burns", "corners burn"), long, ", %s in it" % people if n else ""]


## The combos without a name.
static func _plain(c: RaidBCombo) -> String:
	var n := c.units.size()
	var people := RaidBNames.people(n)
	var long := RaidBNames.steps(c.length)
	match c.kind:
		"BOXED":
			return "%s shut in between container and roadblock for %s." % [people, long]
		"HIJACK":
			return "The truck drives back and rams %s." % RaidBNames.people(n - 1) if n > 1 else "The truck drives back and parks as a roadblock."
		"CROSSED":
			return "It reaches everybody in the DMZ."
		"HEADON":
			return "%s run into each other: stuck %d." % [people, c.length]
		"WRONGWAY":
			return "The street behind them is shut for %s." % long
		"CUTOFF":
			return "The bridge stays up %s." % long
		"TAILBACK":
			return "Nobody gets past the truck for %s." % long
		"FLYTRAP":
			return "%s stuck to them for %s." % [people, long]
		"BARRICADE":
			return "No truck gets through the burning roadblock for %s." % long
		"PINBALL":
			return "%s turned back at the fire." % people
		"SILENCE":
			return "Nobody hears the COMMANDER in the dark."
		"CITY":
			return "The two BLACKOUTS join for %s." % long
		"SLAMMED":
			return "%s lose %s turning round." % [people, long]
		"GATEJAM":
			return "%s stuck at the gate for %s." % [people, long]
		"LOADING":
			return "The boat takes %d more evidence a step." % c.length
	return ""
