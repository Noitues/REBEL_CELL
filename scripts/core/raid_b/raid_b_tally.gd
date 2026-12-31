class_name RaidBTally
extends RefCounted
## The combos of a raid for the sheet at its end: one line for each that has a name.

var combo: RaidBComboData
var times: int = 0
## The one that cost them most.
var best: RaidBCombo


## One line for each kind in `list`, the best first.
static func of(rules: RaidBData, list: Array[RaidBCombo]) -> Array[RaidBTally]:
	var out: Array[RaidBTally] = []
	for data in rules.combos:
		if data.hint == "":
			continue
		var line := RaidBTally.new()
		line.combo = data
		for c in list:
			if c.kind != data.id:
				continue
			line.times += 1
			if line.best == null or worth(rules, c) > worth(rules, line.best):
				line.best = c
		if line.best != null:
			out.append(line)
	var place: Dictionary[RaidBTally, int] = {}
	for i in out.size():
		place[out[i]] = i
	out.sort_custom(func(a: RaidBTally, b: RaidBTally) -> bool:
		var x := worth(rules, a.best)
		var y := worth(rules, b.best)
		return x > y or x == y and place[a] < place[b])
	return out


## About how many steps combo `c` cost them, all units together.
static func worth(rules: RaidBData, c: RaidBCombo) -> int:
	var n := c.units.size()
	var long := c.length if c.length > 0 else 1
	var effect := rules.combo_of(c.kind).effect
	if effect == "OUT":
		return rules.out_worth * n
	if effect == "BACK" or c.back:
		return 2 * long * n
	return rules.wall_worth * long if effect == "WALL" else long * maxi(1, n)
