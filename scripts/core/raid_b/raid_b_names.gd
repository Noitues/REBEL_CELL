class_name RaidBNames
extends RefCounted
## What things are called in a raid's sentences.


const _KINDS: Array[String] = ["SCOUT", "TROOPER", "RAM TRUCK", "BIKE", "COMMANDER"]
## The order in which several are named.
const _ORDER: Array[RaidBUnit.Kind] = [RaidBUnit.Kind.SCOUT, RaidBUnit.Kind.TRUCK, RaidBUnit.Kind.BIKE, RaidBUnit.Kind.COMMANDER, RaidBUnit.Kind.TROOPER]


## What place `i` of the last raid is called: a site, or HQ after the last of them.
static func place(s: RaidBState, i: int) -> String:
	return RaidBDistrict.HQ if i >= s.goals.size() else site(s.rules, s.order.world, s.goals[i].district)


## So many steps, in words.
static func steps(n: int) -> String:
	return "1 step" if n == 1 else "%d steps" % n


## What the site of district `d` is called: LANTERN MARKET, or HQ. Read from the city, so a save holds nothing of it.
static func site(rules: RaidBData, world: RaidBWorld, d: int) -> String:
	if d == world.home:
		return RaidBDistrict.HQ
	var kind := world.at(d).kind
	var kind_name := rules.site_names[kind]
	if not rules.site_words.has(kind):
		return kind_name
	var before := 0
	for q in world.districts:
		if q.id < d and q.id != world.home and q.kind == kind:
			before += 1
	var words := rules.site_words[kind]
	var twice := "" if before < words.size() else " %d" % (floori(float(before) / words.size()) + 1)
	return words[(before + world.seed_number) % words.size()] + " " + kind_name.get_slice(" ", kind_name.get_slice_count(" ") - 1) + twice


## So many blocks, in words.
static func blocks(n: int) -> String:
	return "1 block" if n == 1 else "%d blocks" % n


## So many units, in words.
static func people(n: int) -> String:
	return "1 unit" if n == 1 else "%d units" % n


## One unit: BIKE 2.
static func unit(u: RaidBUnit) -> String:
	return _KINDS[u.kind] + (" %d" % u.number if u.number else "")


## Several: SCOUT, 2 BIKES and 5 TROOPERS.
static func units(list: Array[RaidBUnit]) -> String:
	var out := PackedStringArray()
	for kind in _ORDER:
		var l := list.filter(func(u: RaidBUnit) -> bool: return u.kind == kind)
		if not l.is_empty():
			out.append(unit(l[0]) if l.size() == 1 else "%d %sS" % [l.size(), _KINDS[kind]])
	if out.size() < 2:
		return "".join(out)
	return ", ".join(out.slice(0, -1)) + " and " + out[-1]


## Where a unit of the last raid is going.
static func goal(s: RaidBState, u: RaidBUnit) -> String:
	for i in s.goals.size():
		if s.goals[i].corner == u.goal:
			return place(s, i)
	return RaidBDistrict.HQ


## One of our pieces.
static func piece(s: RaidBState, x: RaidBUse) -> String:
	match x.what:
		RaidBUse.What.YARD:
			return "FREIGHT YARD CONTAINER"
		RaidBUse.What.SPAN:
			return "OVERPASS DROP" if s.map.kinds[s.map.spans[x.number]] == RaidBoardCity.Kind.OVERPASS else "RAISED BRIDGE"
	var t := RaidBTraps.at(s, x.number)
	return s.rules.trap_titles[t.kind] if t != null else ""


## The same with whose trap it is: NYX's JAM.
static func whose(s: RaidBState, x: RaidBUse) -> String:
	var t := RaidBTraps.at(s, x.number) if x.what == RaidBUse.What.TRAP else null
	return ("%s's " % t.who if t != null and t.who != "" else "") + piece(s, x)
