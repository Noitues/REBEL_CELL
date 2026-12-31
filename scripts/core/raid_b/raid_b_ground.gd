class_name RaidBGround
extends RefCounted
## The ground of the slow-burn raid (RAID_RULES.md 2.3, 7): the districts of a campaign, whose each block is, what a run
## wins. A pure port of `tools/proto_web/raid_mock_slowburn13/ground.js`: the same seed gives the same ground there and
## here (tests/unit/test_raid_b_ground.gd). The seed is the only chance in it.

var city: RaidBCity
var rules: RaidBGroundData
## The corp's HQ stands where the seed puts it, as in the browser, and not at its drawn tower: only to compare with the browser.
var corp_by_seed: bool = false


func _init(from: RaidBCity, numbers: RaidBGroundData) -> void:
	city = from
	rules = numbers


## The ground of the campaign with this seed. Sites keep their distance, every block belongs to the site it can be reached from soonest, so a district is one piece.
func world_of(seed_number: int) -> RaidBWorld:
	var r := RaidBDice.new(seed_number * 89 + 41)
	var w: RaidBWorld = null
	while w == null:
		w = _try_world(r)
	w.seed_number = seed_number
	_give_kinds(w, RaidBDice.new(seed_number * 103 + 17))
	w.corp = _corp_of(w) if corp_by_seed else _corp_drawn()
	return w


## One try to draw districts; null when they do not do.
func _try_world(r: RaidBDice) -> RaidBWorld:
	var hq := city.places[r.below(city.places.size())]
	if hq.x < city.low.x + rules.edge or hq.x > city.high.x - rules.edge or hq.y < city.low.y + rules.edge or hq.y > city.high.y - rules.edge:
		return null
	var near: Array[RaidBPlace] = []
	for p in city.places:
		if RaidBCity.length(p.x - hq.x, p.y - hq.y) < rules.reach:
			near.append(p)
	var sites: Array[RaidBPlace] = [hq]
	for p: RaidBPlace in r.deal(near, near.size()):
		var gap := rules.space.x if RaidBCity.length(p.x - hq.x, p.y - hq.y) < rules.near_hq else rules.space.y
		if sites.all(func(q: RaidBPlace) -> bool: return RaidBCity.length(p.x - q.x, p.y - q.y) >= gap):
			sites.append(p)
	var w := RaidBWorld.new()
	var of := _share_out(sites)
	for i in sites.size():
		var d := RaidBDistrict.new()
		d.id = i
		d.site = sites[i].corner
		d.house = sites[i].house
		d.x = sites[i].x
		d.y = sites[i].y
		w.districts.append(d)
	for k in of.size():
		if of[k] >= 0:
			w.districts[of[k]].blocks.append(k)
	for d in w.districts:
		for k in d.blocks:
			for o in city.blocks[k].next:
				if of[o] >= 0 and of[o] != d.id and not d.next.has(of[o]):
					d.next.append(of[o])
		d.next.sort()
	return w if _starts(w, r) else null


## The site of every block by its number in `sites`, or -1.
func _share_out(sites: Array[RaidBPlace]) -> PackedInt32Array:
	var of := PackedInt32Array()
	of.resize(city.blocks.size())
	of.fill(-1)
	var cost := PackedFloat64Array()
	cost.resize(city.blocks.size())
	cost.fill(INF)
	var todo := PackedInt32Array()
	for i in sites.size():
		for k in city.blocks_at[sites[i].corner]:
			var v := RaidBCity.length(city.blocks[k].x - sites[i].x, city.blocks[k].y - sites[i].y)
			if v < cost[k]:
				cost[k] = v
				of[k] = i
				todo.append(k)
	while not todo.is_empty():
		var b := 0
		for i in range(1, todo.size()):
			if cost[todo[i]] < cost[todo[b]]:
				b = i
		var k := todo[b]
		todo.remove_at(b)
		var at := city.blocks[k]
		for o in at.next:
			var v := cost[k] + RaidBCity.length(at.x - city.blocks[o].x, at.y - city.blocks[o].y)
			if v < cost[o] - 1e-6 and v < rules.block_far:
				cost[o] = v
				of[o] = of[k]
				if not todo.has(o):
					todo.append(o)
	return of


## Gives us the districts we begin with, side by side round the HQ. False when the ground does not do for that.
func _starts(w: RaidBWorld, r: RaidBDice) -> bool:
	var hq := w.districts[0]
	var ring: Array[Array] = []
	for i in hq.next:
		if w.districts[i].size() >= rules.ring_blocks:
			ring.append([atan2(w.districts[i].y - hq.y, w.districts[i].x - hq.x), i])
	ring.sort()
	if ring.size() < rules.ring_least or hq.size() < rules.home_blocks.x or hq.size() > rules.home_blocks.y:
		return false
	var at := r.below(ring.size())
	for k in rules.starts:
		w.start.append(ring[(at + k) % ring.size()][1])
	for i in w.start:
		if w.districts[i].size() > rules.start_blocks:
			return false
	return true


## What each site is, the HQ apart: true to the map where the map can say it (a HARBOR lies on the river, a FREIGHT yard has a street under an overpass, a MARKET has alleys when a place that has them is about), the rest by the dice. Spread evenly, and the ones we start with differ.
func _give_kinds(w: RaidBWorld, r: RaidBDice) -> void:
	w.districts[w.home].kind = RaidBDistrict.HQ
	var count := {}
	for k in RaidBDistrict.KINDS:
		count[k] = 0
	var others := PackedInt32Array()
	for d in w.districts:
		if d.id != w.home and not w.start.has(d.id):
			others.append(d.id)
	var order := w.start.duplicate()
	order.append_array(r.deal_numbers(others, others.size()))
	for i in order:
		var d := w.districts[i]
		var can := RaidBDistrict.KINDS.filter(func(k: String) -> bool: return _can_be(d, k))
		var low: int = can.map(func(k: String) -> int: return count[k]).min()
		var few := can.filter(func(k: String) -> bool: return count[k] == low)
		# a place that can be a harbor or has alleys is rarer than the rest: it is that when its turn allows
		if few.has(RaidBDistrict.HARBOR):
			few = [RaidBDistrict.HARBOR]
		elif few.has(RaidBDistrict.MARKET) and _has(d, RaidBCity.ALLEY) and r.next() < rules.market_odds:
			few = [RaidBDistrict.MARKET]
		d.kind = few[r.below(few.size())]
		count[d.kind] += 1


func _can_be(d: RaidBDistrict, kind: String) -> bool:
	if kind == RaidBDistrict.HARBOR:
		for k in d.blocks:
			if city.on_water[k]:
				return true
		return false
	return kind != RaidBDistrict.FREIGHT or _has(d, RaidBoardCity.Kind.OVERPASS)


## Whether a street of this kind (RaidBoardCity.Kind) runs in the district.
func _has(d: RaidBDistrict, kind: int) -> bool:
	for k in d.blocks:
		for e in city.blocks[k].streets:
			if city.kinds[e] == kind:
				return true
	return false


## The one city every campaign is played on.
func the_city() -> RaidBWorld:
	return world_of(rules.city_seed)


## The corp's HQ at its tower: the place, and the nearest corner a site could stand at for its ways.
func _corp_drawn() -> RaidBDistrict:
	var best: RaidBPlace = null
	var least := INF
	for p in city.places:
		var d := RaidBCity.length(p.x - rules.corp_at.x, p.y - rules.corp_at.y)
		if d < least:
			least = d
			best = p
	return _corp_at(best)


func _corp_at(p: RaidBPlace) -> RaidBDistrict:
	var out := RaidBDistrict.new()
	out.id = RaidBDistrict.CORP_ID
	out.site = p.corner
	out.house = p.house
	out.x = p.x
	out.y = p.y
	out.kind = RaidBDistrict.CORP
	return out


## Where the browser has the corp's HQ: outside of the last ground anybody can take, in the far part of the city.
func _corp_of(w: RaidBWorld) -> RaidBDistrict:
	var home := w.our_hq()
	var own := PackedByteArray()
	own.resize(city.corners.size())
	var mine := PackedInt32Array()
	for d in w.districts:
		for k in d.blocks:
			for n in city.blocks[k].corners:
				own[n] = 1
				if d == home or d.size() >= rules.run_blocks:
					mine.append(n)
	var far := RaidBWays.far(city, mine)
	var l: Array[Array] = []
	for i in city.places.size():
		var p := city.places[i]
		if not own[p.corner] and far[p.corner] >= rules.corp_out.x and far[p.corner] <= rules.corp_out.y:
			l.append([-RaidBCity.length(p.x - home.x, p.y - home.y), p.corner, i])
	if l.is_empty():
		return null
	l.sort()
	return _corp_at(city.places[l[RaidBDice.new(w.seed_number * 137 + 5).below(ceili(float(l.size()) / rules.corp_part))][2]])


## Whose everything is when we hold these districts. `open`: sites lost with nothing in them, contested ground now.
func hold(w: RaidBWorld, held: PackedInt32Array, open: PackedInt32Array = []) -> RaidBHold:
	var g := RaidBHold.new()
	g.held = held.duplicate()
	g.blocks.resize(city.blocks.size())
	var edge := PackedInt32Array()
	var mine := PackedInt32Array([w.home])
	mine.append_array(held)
	for d in mine:
		for k in w.districts[d].blocks:
			g.blocks[k] = RaidBHold.YOURS
			g.count += 1
			edge.append_array(city.blocks[k].corners)
	# the DMZ: every block with a corner at most so many streets from our ground
	var far := RaidBWays.far(city, edge, [], rules.dmz + 1)
	for n in far.size():
		if far[n] <= rules.dmz:
			for k in city.blocks_at[n]:
				if g.blocks[k] == RaidBHold.CORP:
					g.blocks[k] = RaidBHold.DMZ
	for d in open:
		for k in w.districts[d].blocks:
			if g.blocks[k] == RaidBHold.CORP:
				g.blocks[k] = RaidBHold.DMZ
	g.corners.resize(city.corners.size())
	for n in city.corners.size():
		for k in city.blocks_at[n]:
			g.corners[n] = maxi(g.corners[n], g.blocks[k])
	g.streets.resize(city.ends.size())
	for e in city.ends.size():
		var a := g.corners[city.ends[e].x]
		var b := g.corners[city.ends[e].y]
		if city.kinds[e] == RaidBCity.TUNNEL:
			g.streets[e] = mini(a, b)
		elif a == RaidBHold.YOURS or b == RaidBHold.YOURS:
			g.streets[e] = RaidBHold.YOURS
		elif a and b:
			g.streets[e] = RaidBHold.DMZ
	return g


## Where the talents of somebody posted at district `d` work in the streets of raid map `m`: at the corners of the district, and in the DMZ beside it.
func area_of(w: RaidBWorld, d: int, m: RaidBMap) -> RaidBArea:
	var mine := w.districts[d].blocks
	var edge := PackedInt32Array()
	for k in mine:
		edge.append_array(city.blocks[k].corners)
	var near := RaidBWays.far(city, edge, [], rules.dmz + 1)
	var a := RaidBArea.new()
	for i in m.city_corner.size():
		var n := m.city_corner[i]
		var works := false
		for k in city.blocks_at[n]:
			if m.zone[i] == RaidBHold.YOURS:
				works = works or mine.has(k)
			elif m.zone[i] == RaidBHold.DMZ:
				works = works or Array(city.blocks[k].corners).any(func(c: int) -> bool: return near[c] <= rules.dmz)
		a.works.append(1 if works else 0)
		a.far.append(0 if m.zone[i] == RaidBHold.YOURS else near[n])
	return a


## The site a raid comes for: one we hold, more often one with a long border. `among`: only one of these when there are any (sites not raided before).
func draw_site(w: RaidBWorld, all: PackedInt32Array, seed_number: int, among: PackedInt32Array = []) -> int:
	var g := hold(w, all)
	var from := all if among.is_empty() else among
	var weight := PackedInt32Array()
	var sum := 0
	for d in from:
		var n := 1
		for k in w.districts[d].blocks:
			for o in city.blocks[k].next:
				if g.blocks[o] != RaidBHold.YOURS:
					n += 1
					break
		weight.append(n)
		sum += n
	var v := RaidBDice.new(seed_number * 101 + 19).next() * sum
	for i in from.size():
		v -= weight[i]
		if v < 0:
			return from[i]
	return from[0]


## The districts a run into district `d` wins: `d`, and the ground we left clean that touches it or what we hold.
func wins(w: RaidBWorld, held: PackedInt32Array, open: PackedInt32Array, d: int) -> PackedInt32Array:
	var mine := PackedInt32Array([w.home, d])
	mine.append_array(held)
	var out := PackedInt32Array([d])
	for o in open:
		for i in w.districts[o].next:
			if mine.has(i):
				out.append(o)
				break
	return out


## Our ground after that run: [held, open], both PackedInt32Array.
func after(w: RaidBWorld, held: PackedInt32Array, open: PackedInt32Array, d: int) -> Array[PackedInt32Array]:
	var won := wins(w, held, open, d)
	var now := held.duplicate()
	now.append_array(won)
	var left := PackedInt32Array()
	for o in open:
		if not won.has(o):
			left.append(o)
	return [now, left]
