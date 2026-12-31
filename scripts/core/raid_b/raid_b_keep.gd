class_name RaidBKeep
extends RefCounted
## KEEP IT HERE: after a raid its best plays may stay in the streets for good (RAID_RULES.md 10). Offers them one by one,
## each with a place it could go, until as many stay as the raid allows, none is left or we keep nothing more.
## Changes only `build.stand`, the campaign after the raid. Which netruns and raids come next, the campaign says:
## it hands over the raid that follows if nothing else happens.

var build: RaidBBuild
var rules: RaidBData
## What may stay now, best first; empty: this is over.
var offers: Array[RaidBOffer] = []
## How many more may stay.
var left: int = 0
## Wrecks that stay where they are.
var wrecks: int = 0

var _next: RaidBOrder
var _best: Array[RaidBOffer] = []
var _here: RaidBMap = null


## `next`: the raid after this one, with these numbers and rules. `more`: so many plays above the raid's own may stay (ENTRENCH, if it works with the health our HQ has now).
## `here`: the map of the raid just fought (`RaidBState.map`): a play is offered only with a place on it, for nobody can point at another; null: anywhere in
## the city, as in the browser.
func _init(ground: RaidBGround, numbers: RaidBAfterData, raid_rules: RaidBData, after: RaidBAftermath, next: RaidBOrder, more: int = 0, here: RaidBMap = null) -> void:
	_here = here
	rules = raid_rules
	_next = next
	_best = after.best.duplicate()
	var ways: Array[RaidBStreets] = [next.streets]
	build = RaidBBuild.new(ground, numbers, next.world, after.stand, ways)
	wrecks = build.leave_wrecks(after.wrecks, after.stand.raids)
	left = maxi(after.result.works, numbers.keeps) + more
	_offer()


## Leaves a play as this work: `at` of its offer, or another place that takes it. Returns why not, or "".
func keep(work: Dictionary) -> String:
	var of_kind := offers.filter(func(o: RaidBOffer) -> bool: return o.kind == work["kind"])
	if of_kind.is_empty():
		return "Not on offer."
	var no := build.why(work)
	if no != "":
		return no
	var q := build.whole(work).duplicate()
	q["tale"] = {"raid": build.stand.raids, "name": of_kind[0].title}
	build.stand.lasting = build.stand.lasting + ([q] as Array[Dictionary])
	_best = _best.filter(func(o: RaidBOffer) -> bool: return o.kind != work["kind"])
	left -= 1
	_offer()
	return ""


## Keep nothing more.
func nothing() -> void:
	left = 0
	offers = []


## Where a lasting work comes from: RUBBLE, from raid 2: ONYX's FOAM.
static func tale(numbers: RaidBAfterData, work: Dictionary) -> String:
	var title := numbers.titles[work["kind"]]
	return title if not work.has("tale") else "%s, from raid %d: %s" % [title, int(work["tale"]["raid"]), work["tale"]["name"]]


## The way the first of them on foot would take in the raid that comes next, from where they start to what they want.
func way() -> RaidBWay:
	var order := RaidBOrder.new()
	for k: String in ["seed_number", "raid", "hard", "world", "held", "open", "crew", "upgrades", "standing_blocks", "standing_traps"]:
		order.set(k, _next.get(k))
	order.lasting = build.stand.lasting
	order.streets = _next.streets.with_corners(RaidBDraw.new(build.ground).corners_of(_next.streets, RaidBWorks.new(build.ground.city.ends.size(), order.lasting)))
	return RaidBCourse.of(RaidB.open(order, build.ground, rules).state)


## The best plays, no two that leave the same, and only what still finds a place.
func _offer() -> void:
	offers = []
	if left < 1:
		return
	var course: Array[RaidBWay] = []
	for o in _best:
		if offers.size() >= build.data.plays or offers.any(func(x: RaidBOffer) -> bool: return x.kind == o.kind):
			continue
		var made := _first(build.at_play(o))
		if not made.is_empty():
			offers.append(o.placed(made, true))
			continue
		if course.is_empty():
			course.append(way())
		made = _elsewhere(o.kind, course[0])
		if not made.is_empty():
			offers.append(o.placed(made, false))


## The first of these works that can be built, or {}.
func _first(list: Array[Dictionary]) -> Dictionary:
	for q in list:
		if _is_here(q) and build.why(q) == "":
			return q
	return {}


func _is_here(work: Dictionary) -> bool:
	return _here == null or (_here.city_corner.has(int(work["n"])) if work.has("n") else _here.city_street.has(int(work["e"])))


## Another place for a work of this kind: on their way, from what they want back; else anywhere on our ground.
func _elsewhere(kind: String, course: RaidBWay) -> Dictionary:
	var list: Array[Dictionary] = []
	for i in range(course.corners.size() - 2, 0, -1):
		if build.data.is_on_corner(kind):
			list.append({"kind": kind, "n": course.corners[i]})
		elif kind == "ONEWAY":
			list.append({"kind": kind, "e": course.streets[i], "from": course.corners[i]})
		else:
			list.append({"kind": kind, "e": course.streets[i]})
	var made := _first(list)
	if not made.is_empty():
		return made
	for e in build.hold.streets.size():
		if build.hold.streets[e] == RaidBHold.YOURS:
			var q := build.in_street(kind, e)[0]
			if _is_here(q) and build.why(q) == "":
				return q
	return {}
