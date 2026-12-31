class_name RaidBColumn
extends RefCounted
## What is dealt before a raid, from its seed alone: who comes and when, what the crew brings, which cards.

const _TWO: Array[String] = ["TRUCK", "BIKE"]
const _SPECIAL: Array[String] = ["TRUCK", "BIKE", "COMMANDER"]
## Whoever has no trap to choose from gets one of these.
const _PLAIN: Array[String] = ["JAM"]


## Who comes, in marching order: [kind, the round they join in].
static func draw(rules: RaidBData, seed_number: int, raid: int, hard: bool, last: bool) -> Array[Array]:
	var r := RaidBDice.new(seed_number * 61 + raid * 17 + 5)
	var specials: Array[Array] = []
	var two := r.deal(_TWO, 2)
	if raid == 0:
		specials.append([two[0], 1])
	elif raid == 1:
		specials.append([two[0], 0])
		specials.append([two[1], 1 + r.below(2)])
	else:
		var three := r.deal(_SPECIAL, 3)
		for i in three.size():
			specials.append([three[i], i if raid == 2 else maxi(0, i - 1)])
		if raid == 3:
			specials.append([r.deal(_SPECIAL, 1)[0], 2])
	_more(specials, rules.last_extra if last else rules.extra[raid], RaidBDice.new(seed_number * 71 + 13))
	if hard and not last:
		var n := rules.hard_extra[raid]
		if raid == 1 and n > 0:
			specials.append(["COMMANDER", 1])
			n -= 1
		_more(specials, n, RaidBDice.new(seed_number * 67 + 9))
	var foot: Array[Array] = []
	for i in rules.last_troopers if last else rules.troopers[raid]:
		foot.append(["TROOPER", 0])
	var later: Array[Array] = []
	for k in [1, 2]:
		# only the last raid throws dice for them
		for i in r.between(rules.last_late[k - 1]) if last else rules.late[k - 1]:
			later.append(["TROOPER", k])
	for k in 3:
		for i in rules.wave_troopers[raid]:
			foot.append(["TROOPER", k])
	_more(specials, rules.wave_specials[raid], RaidBDice.new(seed_number * 89 + 3))
	var out: Array[Array] = [["SCOUT", 0]]
	out.append_array(foot.slice(0, 1))
	out.append_array(_of(specials, "TRUCK"))
	out.append_array(foot.slice(1, 2))
	out.append_array(_of(specials, "COMMANDER"))
	out.append_array(foot.slice(2))
	out.append_array(later)
	out.append_array(_of(specials, "BIKE"))
	return out


## The kinds of trap a crew brings, whatever the raid, in the order of RaidBState.TRAPS.
static func kinds_of(rules: RaidBData, crew: Array[RaidBPerson]) -> Array[String]:
	var out: Array[String] = []
	for k in RaidBState.TRAPS:
		for q in crew:
			if rules.class_of(q.kind).brings.has(k):
				out.append(k)
				break
	return out


## The crew with what everybody brings to this raid. A FIXER copies what the others bring; in later raids some bring one more of their own.
static func pack(rules: RaidBData, crew: Array[RaidBPerson], seed_number: int, raid: int) -> Array[RaidBPerson]:
	var have := kinds_of(rules, crew)
	if have.is_empty():
		have = _PLAIN
	var twice := have + have
	var r := RaidBDice.new(seed_number * 37 + 11)
	var out: Array[RaidBPerson] = []
	for q in crew:
		var c := rules.class_of(q.kind)
		var p := RaidBPerson.new(q.sign, q.kind)
		p.traps.append_array(c.brings)
		p.traps.append_array(r.deal(twice, c.copies))
		p.roadblocks = c.roadblocks
		out.append(p)
	var more := RaidBDice.new(seed_number * 41 + 3)
	for i in rules.more_traps[raid] if not out.is_empty() else 0:
		var p := out[i % out.size()]
		var brings := rules.class_of(p.kind).brings
		p.traps.append_array(more.deal(have if brings.is_empty() else brings, 1))
	return out


static func _more(list: Array[Array], n: int, r: RaidBDice) -> void:
	for i in n:
		list.append([r.deal(_TWO, 1)[0], 1 + i % 2])


static func _of(list: Array[Array], kind: String) -> Array[Array]:
	return list.filter(func(x: Array) -> bool: return x[0] == kind)
