class_name RaidBNames
extends RefCounted
## What things are called in a raid's sentences.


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
