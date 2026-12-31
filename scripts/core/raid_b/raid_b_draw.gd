class_name RaidBDraw
extends RefCounted
## Draws the streets of a raid on one site: from which corp site they come, what is closed, the gates, where each round
## ends (`drawBase` and `layOut` of ground.js). Everything fits by the rules, or the rules loosen a little, try by try.

var ground: RaidBGround
var city: RaidBCity
var rules: RaidBGroundData

## The last answer of `hold_of`, and what was asked.
var _hold: RaidBHold = null
var _world: RaidBWorld = null
var _held: PackedInt32Array = []
var _open: PackedInt32Array = []


func _init(from: RaidBGround) -> void:
	ground = from
	city = from.city
	rules = from.rules


## Whose ground everything is. A search asks the same many times over: the last answer is kept, nobody changes it.
func hold_of(w: RaidBWorld, held: PackedInt32Array, open: PackedInt32Array) -> RaidBHold:
	if _hold == null or w != _world or held != _held or open != _open:
		_hold = ground.hold(w, held, open)
		_world = w
		_held = held.duplicate()
		_open = open.duplicate()
	return _hold


## The corp sites they could come from, nearest first to the site they attack: x = blocks, y = district. `corp_too`: also the corp's own HQ.
func starts_of(w: RaidBWorld, held: PackedInt32Array, open: PackedInt32Array, target: int, works: RaidBWorks, corp_too: bool = false) -> Array[Vector2i]:
	var d := RaidBWays.far(city, [w.at(target).site], works.dead)
	var out: Array[Vector2i] = []
	for q in w.districts:
		if q.id != w.home and not held.has(q.id) and not open.has(q.id) and d[q.site] < RaidBWays.FAR:
			out.append(Vector2i(d[q.site], q.id))
	if corp_too and w.corp != null and d[w.corp.site] < RaidBWays.FAR:
		out.append(Vector2i(d[w.corp.site], w.corp.id))
	out.sort()
	return out


## The streets of a raid on `target`; null when nothing fits, however loose. `lasting`: our works, as RaidBWorks takes them.
func draw(w: RaidBWorld, held: PackedInt32Array, open: PackedInt32Array, seed_number: int, target: int, lasting: Array[Dictionary] = [], corp_too: bool = false) -> RaidBStreets:
	var works := RaidBWorks.new(city.ends.size(), lasting)
	var hold := hold_of(w, held, open)
	var all := starts_of(w, held, open, target, works, corp_too)
	var r := RaidBDice.new(seed_number * 97 + 13)
	var site := w.at(target).site
	var to_site := RaidBWays.far(city, [site], works.dead)
	for loose in rules.tries + 2:
		var wide := maxi(0, floori(float(loose - rules.wide_after) / rules.wide_every))
		var near: Array[Vector2i] = []
		for q in all:
			if q.x >= rules.way.x - wide and q.x <= rules.way.y + wide and near.size() < rules.nearest + wide:
				near.append(q)
		for s: Vector2i in r.deal(near, near.size()):
			var b := RaidBStreets.new()
			b.seed_number = seed_number
			b.start = s.y
			b.target = target
			b.house = w.at(target).house
			b.site = site
			b.from = w.at(s.y).site
			b.loose = loose
			b.works = closed(b.from, to_site, s.x + rules.works_off, rules.works, loose > rules.free_after, works, r, true)
			var shut := works.closing(b.works)
			var main := RaidBWays.way_to(city, shut, rules, RaidBWays.steps_to(city, shut, rules, site, false), b.from, site)
			if main == null or main.streets.size() > rules.way.y + wide:
				continue
			b.way = main.streets.size()
			if _frame(b, main) and _lay_out(w, b, hold, works, main, shut, all):
				return b
	return null


## Streets to close: plain ones on a way at most `most` long. No dice are thrown when `none`.
func closed(from: int, to_site: PackedInt32Array, most: int, count: Vector2i, none: bool, works: RaidBWorks, r: RaidBDice, alleys: bool) -> PackedInt32Array:
	if none:
		return []
	var back := RaidBWays.far(city, [from], works.dead)
	var plain := PackedInt32Array()
	for e in city.ends.size():
		var kind := city.kinds[e]
		if kind != RaidBoardCity.Kind.STREET and kind != RaidBoardCity.Kind.AVENUE and not (alleys and kind == RaidBCity.ALLEY):
			continue
		var a := city.ends[e].x
		var b := city.ends[e].y
		if works.bare(e) and mini(back[a] + to_site[b], back[b] + to_site[a]) + 1 <= most:
			plain.append(e)
	var n := r.between(count)
	var out := r.deal_numbers(plain, n)
	out.sort()
	return out


## Puts the view round their way. False when the way is too long for it.
func _frame(b: RaidBStreets, main: RaidBWay) -> bool:
	var low := city.corners[main.corners[0]]
	var high := low
	for n in main.corners:
		low = low.min(city.corners[n])
		high = high.max(city.corners[n])
	for k in 2:
		var span := float(high[k]) - float(low[k])
		var half := maxf(rules.view[k], span + 2 * rules.margin if b.loose > rules.view_after else 0.0) / 2
		if span > 2 * half - 2 * rules.margin:
			return false
		var middle := (float(low[k]) + float(high[k])) / 2
		b.low[k] = middle - half
		b.high[k] = middle + half
	return true


## The corners on a way at most `way` and some slack long, inside the view.
func _reach(b: RaidBStreets, d: PackedInt32Array, back: PackedInt32Array, way: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	for n in d.size():
		if d[n] + back[n] <= way + rules.slack and _in_view(b, n):
			out.append(n)
	return out


func _in_view(b: RaidBStreets, n: int) -> bool:
	var p := city.corners[n]
	return p.x >= b.low.x and p.x <= b.high.x and p.y >= b.low.y and p.y <= b.high.y


## The same corners as marks: 1 for each that is among them.
func marks(l: PackedInt32Array) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(city.corners.size())
	for n in l:
		out[n] = 1
	return out


## What hangs on whose ground it is: the gates, the lines the rounds end at, where later groups come in and from where. False when something does not fit.
func _lay_out(w: RaidBWorld, b: RaidBStreets, hold: RaidBHold, works: RaidBWorks, main: RaidBWay, shut: RaidBWorks, starts: Array[Vector2i]) -> bool:
	var loose := b.loose
	var way := b.way
	var d := RaidBWays.far(city, [b.site], shut.shut)
	var back := RaidBWays.far(city, [b.from], shut.shut)
	var reach := _reach(b, d, back, way)
	var in_reach := marks(reach)
	var inside := -1
	for n in main.corners:
		if not in_reach[n]:
			return false
		inside += 1 if hold.mine(n) else 0
	if hold.mine(b.from) or way - inside < rules.outside - (1 if loose > rules.closer_after else 0):
		return false
	if inside < maxi(rules.inside_least, rules.inside - floori(float(loose) / rules.inside_every)) or loose == 0 and _crowded(reach):
		return false
	# gates: [length of the way through it, street, the corner outside]
	var gates: Array[Vector3i] = []
	for e in city.ends.size():
		var a := city.ends[e].x
		var z := city.ends[e].y
		if shut.shut[e] or hold.mine(a) == hold.mine(z) or not in_reach[a] or not in_reach[z]:
			continue
		var out := z if hold.mine(a) else a
		var long := back[out] + d[a if out == z else z]
		if long + 1 <= way + mini(rules.slack, rules.gate_far + floori(float(loose) / rules.gate_every)):
			gates.append(Vector3i(long, e, out))
	gates.sort()
	if gates.size() < rules.gates.x - (1 if loose > rules.free_after else 0):
		return false
	# more gates than anybody can watch: the ones furthest off their way are closed; never one of ours
	var extra := PackedInt32Array()
	var over := gates.size() - rules.gates.y
	for i in range(gates.size() - 1, -1, -1):
		if extra.size() < over and works.steel[gates[i].y] == 0 and works.bare(gates[i].y) and not main.streets.has(gates[i].y):
			extra.append(gates[i].y)
	var left := gates.filter(func(q: Vector3i) -> bool: return not extra.has(q.y))
	b.works = b.works.duplicate()
	b.works.append_array(extra)
	b.works.sort()
	var now := works.closing(b.works)
	var rest := RaidBWays.far(city, [b.site], now.shut) if not extra.is_empty() else d
	var begin := RaidBWays.far(city, [b.from], now.shut) if not extra.is_empty() else back
	for q: Vector3i in left:
		if rest[q.z] + begin[q.z] > way + rules.slack + 2:
			return false
	# the first round ends some blocks inside our ground, so that the DMZ and the border belong to it; the rest is halved
	var first := 0
	while not hold.mine(main.corners[first]):
		first += 1
	var line := maxi(rules.line_least.x, mini(mini(roundi(way * rules.line_part / rules.line_of), rest[main.corners[first]] - rules.into), inside))
	b.lines = [line, maxi(rules.line_least.y, roundi(line / 2.0))]
	if loose < rules.second_after and not _has_second(b, main, now, rest):
		return false
	if not _join(b, left, main, works, rest):
		return false
	for n in b.joins:
		b.comes.append(nearest_start(w, n, starts, hold, b.start))
	b.outside = way - inside
	for q: Vector3i in left:
		b.gates.append(q.y)
	b.gates.sort()
	b.corners = corners_of(b, works)
	return not b.corners.is_empty()


## Whether two corners in play lie closer together than a piece needs.
func _crowded(reach: PackedInt32Array) -> bool:
	for i in reach.size():
		var p := city.corners[reach[i]]
		for j in i:
			var q := city.corners[reach[j]]
			if absf(p.x - q.x) < rules.apart and absf(p.y - q.y) < rules.apart and RaidBCity.length(p.x - q.x, p.y - q.y) < rules.apart:
				return true
	return false


## Whether every round leaves them another way than the quickest, not much longer and mostly over other streets.
func _has_second(b: RaidBStreets, main: RaidBWay, now: RaidBWorks, rest: PackedInt32Array) -> bool:
	var cuts := PackedInt32Array([0])
	for q in b.lines:
		var i := 0
		while i < main.corners.size() - 1 and rest[main.corners[i]] > q:
			i += 1
		cuts.append(i)
	cuts.append(main.corners.size() - 1)
	for k in cuts.size() - 1:
		var a := cuts[k]
		var c := cuts[k + 1]
		if c - a < 1:
			continue
		var q := RaidBWays.second(city, now, rules, main.streets.slice(a, c), main.corners[a], main.corners[c])
		if q.x > c - a + rules.other_way + b.loose or q.y > (rules.shared + rules.shared_step * b.loose) * (c - a):
			return false
	return true


## Later groups come through a gate the first one does not use, never the same one twice, and never closer to the site than the line their round begins at. False when there are no two such gates.
func _join(b: RaidBStreets, left: Array, main: RaidBWay, works: RaidBWorks, rest: PackedInt32Array) -> bool:
	var any := b.loose > rules.free_after
	var free: Array[Vector3i] = []
	for q: Vector3i in left:
		if (any or not main.streets.has(q.y) and not main.corners.has(q.z)) and not works.steel[q.y] and works.one[q.y] < 0 and city.kinds[q.y] != RaidBCity.ALLEY:
			free.append(q)
	var late := Vector3i(RaidBWays.FAR, 0, -1)
	for q in free:
		var v := Vector3i(rest[q.z], q.y, q.z)
		if v.x >= b.lines[1] + 2 and v < late:
			late = v
	if late.z < 0 or late.x > b.lines[1] + rules.join_back + 2 + b.loose:
		return false
	var l := PackedInt32Array()
	for q in free:
		if (q.z != late.z or any) and rest[q.z] >= b.lines[0] and rest[q.z] <= b.lines[0] + rules.join_back + b.loose:
			l.append(q.z)
	if l.is_empty():
		return false
	b.joins = [l[RaidBDice.new(b.seed_number * 83 + 7).below(l.size())], late.z]
	return true


## The corp district nearest to corner `n`; `none` when there is none on corp ground.
func nearest_start(w: RaidBWorld, n: int, starts: Array[Vector2i], hold: RaidBHold, none: int) -> int:
	var v := RaidBWays.far(city, [n])
	var best := Vector2i(RaidBWays.FAR + 1, none)
	for q in starts:
		var site := w.at(q.y).site
		if not hold.mine(site) and Vector2i(v[site], q.y) < best:
			best = Vector2i(v[site], q.y)
	return best.y


## The corners raid `b` is fought on with these lasting works. Empty when somebody could not get through: then the work cannot be built.
func corners_of(b: RaidBStreets, works: RaidBWorks) -> PackedInt32Array:
	var shut := works.closing(b.works)
	if b.last:
		return _corners_of_last(b, shut)
	var main := RaidBWays.way_to(city, shut, rules, RaidBWays.steps_to(city, shut, rules, b.site, false), b.from, b.site)
	if main == null:
		return []
	var keep := _reach(b, RaidBWays.far(city, [b.site], shut.shut), RaidBWays.far(city, [b.from], shut.shut), maxi(b.way, main.streets.size()))
	var inside := marks(keep)
	for truck: bool in [false, true]:
		var v := RaidBWays.steps_to(city, shut, rules, b.site, truck, inside)
		if not inside[b.from] or v[b.from] >= RaidBWays.FAR:
			return []
		for n in b.joins:
			if not inside[n] or v[n] >= RaidBWays.FAR:
				return []
	return keep


## The same for the last raid: the corners of every way anybody may have to take.
func _corners_of_last(b: RaidBStreets, shut: RaidBWorks) -> PackedInt32Array:
	var inside := PackedByteArray()
	inside.resize(city.corners.size())
	var goals: Dictionary[int, PackedInt32Array] = {}
	var free: Dictionary[int, PackedInt32Array] = {}
	for leg in b.legs:
		if not goals.has(leg.y):
			goals[leg.y] = RaidBWays.far(city, [leg.y], shut.shut)
			free[leg.y] = RaidBWays.steps_to(city, shut, rules, leg.y, false)
		var main := RaidBWays.way_to(city, shut, rules, free[leg.y], leg.x, leg.y)
		if main == null:
			return []
		var d := goals[leg.y]
		var back := RaidBWays.far(city, [leg.x], shut.shut)
		var most := maxi(d[leg.x], main.streets.size()) + rules.slack_last
		for n in d.size():
			if d[n] + back[n] <= most and _in_view(b, n):
				inside[n] = 1
	for goal: int in goals:
		for truck: bool in [false, true]:
			var v := RaidBWays.steps_to(city, shut, rules, goal, truck, inside)
			for leg in b.legs:
				if leg.y == goal and v[leg.x] >= RaidBWays.FAR:
					return []
	var out := PackedInt32Array()
	for n in inside.size():
		if inside[n]:
			out.append(n)
	return out
