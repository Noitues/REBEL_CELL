class_name RaidBTiers
extends RefCounted
## How hard a run into each district is, and what those of tier 3 switch off at the boss (`tiersOf` and `cityOf` of
## `tools/proto_web/joined2/joined.js`): the farther from our HQ the harder, with some luck.

## Its ground. The seed can be another than the campaign's: the first from there on whose city offers enough.
var world: RaidBWorld = null
## 1 to 3 by district. The sites we start with and districts too small for a run have none.
var tier: Dictionary[int, int] = {}
## By district of tier 3: the number of the boss's power it takes.
var takes: Dictionary[int, int] = {}


## The city of the campaign with this seed; `powers`: how many the boss has. Null when no city offers enough.
static func of(ground: RaidBGround, seed_number: int, powers: int) -> RaidBTiers:
	for k in ground.rules.city_tries:
		var q := try_seed(ground, seed_number + k * ground.rules.city_step, powers)
		if q != null:
			return q
	return null


## The tiers of the city of exactly this seed; null when it does not offer enough.
static func try_seed(ground: RaidBGround, seed_number: int, powers: int) -> RaidBTiers:
	var rules := ground.rules
	var out := RaidBTiers.new()
	var w := ground.world_of(seed_number)
	out.world = w
	var r := RaidBDice.new(seed_number * 151 + 9)
	var far := RaidBWays.far(ground.city, [w.our_hq().site])
	var l: Array[Array] = []
	for d in w.districts:
		if d.id != w.home and not w.start.has(d.id) and d.size() >= rules.run_blocks:
			l.append([far[d.site] + r.next() * rules.jitter, d.id])
	l.sort()
	var n := l.size() - rules.tier_3
	if n < rules.tier_1 + rules.tier_2:
		return null
	var one := maxi(rules.tier_1, mini(n - rules.tier_2, roundi(n / 2.0)))
	for k in l.size():
		out.tier[l[k][1]] = 1 if k < one else 2 if k < n else 3
	var own := PackedInt32Array([w.home])
	own.append_array(w.start)
	var least := [rules.reach_1, rules.reach_2, rules.tier_3]
	for t in 3:
		own = out._reached(own, t + 1)
		if Array(own).filter(func(d: int) -> bool: return out.tier.get(d, 0) == t + 1).size() < least[t]:
			return null
	var order := r.deal(range(powers), powers)
	for i in mini(powers, rules.tier_3):
		out.takes[l[n + i][1]] = order[i]
	return out


## `had`, and all that can be reached from there through districts of at most tier `most`.
func _reached(had: PackedInt32Array, most: int) -> PackedInt32Array:
	var own := had.duplicate()
	var i := 0
	while i < own.size():
		for d in world.districts[own[i]].next:
			if tier.get(d, most + 1) <= most and not own.has(d):
				own.append(d)
		i += 1
	return own
