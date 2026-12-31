class_name RaidBDrawLast
extends RefCounted
## Draws the streets of the last raid: the first group comes for one of our sites, the second through a gate for another,
## the third through another gate straight for the HQ (`drawLast` and `lastPairs` of ground.js). With one site the two
## later groups both come for the HQ.

var base: RaidBDraw
var city: RaidBCity
var rules: RaidBGroundData


func _init(from: RaidBDraw) -> void:
	base = from
	city = from.city
	rules = from.rules


## What the last raid could come for, the first that fits first: each a pair of districts (or one) and the view it needs. Pairs beside our HQ before others, drawn by the seed; then a larger view; then one site.
func pairs(w: RaidBWorld, held: PackedInt32Array, seed_number: int) -> Array[RaidBPair]:
	var r := RaidBDice.new(seed_number * 109 + 31)
	var two: Array[PackedInt32Array] = []
	for a in held:
		for b in held:
			if a != b:
				two.append(PackedInt32Array([a, b]))
	var near: Array[PackedInt32Array] = []
	var other: Array[PackedInt32Array] = []
	var beside := w.our_hq().next
	for q: PackedInt32Array in r.deal(two, two.size()):
		(near if beside.has(q[0]) and beside.has(q[1]) else other).append(q)
	var one: Array[PackedInt32Array] = []
	for d in r.deal_numbers(held, held.size()):
		one.append(PackedInt32Array([d]))
	var out: Array[RaidBPair] = []
	for l: Array[PackedInt32Array] in [near + other, one]:
		for view in rules.view_last.size():
			for q in l:
				out.append(RaidBPair.new(q, view))
	return out


## The streets of the last raid on this pair; null when nothing fits.
func draw(w: RaidBWorld, held: PackedInt32Array, open: PackedInt32Array, seed_number: int, pair: RaidBPair, lasting: Array[Dictionary] = []) -> RaidBStreets:
	var works := RaidBWorks.new(city.ends.size(), lasting)
	var hold := base.hold_of(w, held, open)
	var goals := PackedInt32Array()
	for d in pair.districts:
		goals.append(w.at(d).site)
	goals.append(w.our_hq().site)
	var r := RaidBDice.new(seed_number * 97 + 29)
	var starts: Array[Vector2i] = []
	for q in base.starts_of(w, held, open, pair.districts[0], works):
		if not hold.mine(w.at(q.y).site):
			starts.append(q)
	var to_first := RaidBWays.far(city, [goals[0]], works.dead)
	for loose in rules.tries_last:
		var wide := floori(float(loose) / rules.wide_every)
		var near: Array[Vector2i] = []
		for q in starts:
			if q.x >= rules.way.x - wide and q.x <= rules.way.y + wide and near.size() < rules.nearest + wide:
				near.append(q)
		for s: Vector2i in r.deal(near, near.size()):
			var b := RaidBStreets.new()
			b.last = true
			b.seed_number = seed_number
			b.start = s.y
			b.from = w.at(s.y).site
			b.target = w.home
			b.house = w.our_hq().house
			b.site = w.our_hq().site
			b.loose = loose
			b.goals = goals
			b.pair = pair.districts
			b.view = pair.view
			b.works = base.closed(b.from, to_first, s.x + rules.works_off_last, rules.works_last, loose > rules.free_after_last, works, r, false)
			if _fits(w, b, hold, works, wide, r):
				b.corners = base.corners_of(b, works)
				if b.corners.is_empty():
					continue
				_gates(b, hold, works.closing(b.works))
				for n in b.joins:
					b.comes.append(base.nearest_start(w, n, starts, hold, s.y))
				return b
	return null


## Finds the ways of the three groups; false when something does not fit.
func _fits(w: RaidBWorld, b: RaidBStreets, hold: RaidBHold, works: RaidBWorks, wide: int, r: RaidBDice) -> bool:
	var shut := works.closing(b.works)
	var hq := b.goals.size() - 1
	var view := rules.view_last[b.view]
	# most tries end with the first group: the ways of the others are looked for only after it fits
	var to: Array[PackedInt32Array] = [RaidBWays.steps_to(city, shut, rules, b.goals[0], false)]
	var main := _go(b, shut, to, 0, b.from)
	if main == null or main.streets.size() > rules.way.y + wide:
		return false
	var inside := -1
	for n in main.corners:
		inside += 1 if hold.mine(n) else 0
	var all := main.corners.duplicate()
	all.append_array(b.goals)
	if inside < rules.inside_last or main.streets.size() - inside < rules.outside_last or not _in_view(all, view):
		return false
	for g in b.goals.slice(1):
		to.append(RaidBWays.steps_to(city, shut, rules, g, false))
	for i in hq:
		var leg := _go(b, shut, to, hq, b.goals[i])
		if leg == null:
			return false
		all.append_array(leg.corners)
	if not _in_view(all, view):
		return false
	var aims := PackedInt32Array([1, 2]) if b.pair.size() > 1 else PackedInt32Array([1, 1])
	for j in aims.size():
		var from: Array[RaidBWay] = []
		for e in city.ends.size():
			var a := city.ends[e].x
			var z := city.ends[e].y
			if hold.mine(a) == hold.mine(z) or shut.shut[e] or city.kinds[e] == RaidBCity.ALLEY or works.steel[e] or works.one[e] >= 0:
				continue
			var out := z if hold.mine(a) else a
			var v := to[aims[j]][out]
			if v < rules.last_in[j].x - wide or v > rules.last_in[j].y + wide or main.corners.has(out) or not _clear(b, out, wide):
				continue
			var leg := _go(b, shut, to, aims[j], out)
			if leg != null and _in_view(all + leg.corners, view):
				from.append(leg)
		if from.is_empty():
			return false
		var leg := from[r.below(from.size())]
		b.joins.append(leg.corners[0])
		all.append_array(leg.corners)
	var box := _box(all)
	for k in 2:
		var middle := (float(box.position[k]) + float(box.end[k])) / 2
		b.low[k] = middle - view[k] / 2
		b.high[k] = middle + view[k] / 2
	b.way = main.streets.size()
	b.outside = b.way - inside
	var first := 0
	while not hold.mine(main.corners[first]):
		first += 1
	b.lines = [
		maxi(rules.line_least_last.x, mini(mini(roundi(b.way * rules.line_part / rules.line_of), to[0][main.corners[first]] - rules.into), inside)),
		maxi(rules.line_least_last.y, roundi(to[aims[0]][b.joins[0]] / 2.0))]
	b.aims = [b.goals[0], b.goals[aims[0]], b.site]
	b.legs = [Vector2i(b.from, b.aims[0]), Vector2i(b.joins[0], b.aims[1]), Vector2i(b.joins[1], b.site)]
	for i in hq:
		b.legs.append(Vector2i(b.goals[i], b.site))
	return true


## The way from a corner to goal `i`, as long as it leads over no other goal; else null.
func _go(b: RaidBStreets, shut: RaidBWorks, to: Array[PackedInt32Array], i: int, from: int) -> RaidBWay:
	var way := RaidBWays.way_to(city, shut, rules, to[i], from, b.goals[i])
	if way == null:
		return null
	for k in range(1, way.corners.size() - 1):
		if b.goals.has(way.corners[k]):
			return null
	return way


## Whether a gate at corner `out` keeps its distance from where they start and from the gates chosen before.
func _clear(b: RaidBStreets, out: int, wide: int) -> bool:
	var least := (rules.gate_apart - mini(rules.gate_apart_less, wide)) * rules.block_size
	if city.apart(b.from, out) <= least:
		return false
	for n in b.joins:
		if city.apart(n, out) <= least:
			return false
	return true


func _box(l: PackedInt32Array) -> Rect2:
	var low := city.corners[l[0]]
	var high := low
	for n in l:
		low = low.min(city.corners[n])
		high = high.max(city.corners[n])
	return Rect2(low, high - low)


func _in_view(l: PackedInt32Array, view: Vector2) -> bool:
	var size := _box(l).size
	return size.x <= view.x - 2 * rules.margin and size.y <= view.y - 2 * rules.margin


func _gates(b: RaidBStreets, hold: RaidBHold, shut: RaidBWorks) -> void:
	var inside := base.marks(b.corners)
	for e in city.ends.size():
		var a := city.ends[e].x
		var z := city.ends[e].y
		if inside[a] and inside[z] and hold.mine(a) != hold.mine(z) and not shut.shut[e]:
			b.gates.append(e)
