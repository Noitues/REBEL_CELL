class_name StreetGenerator
extends RefCounted
## Page `streetGen(seed, st, opt)` bit for bit (ENGINE_ORDER D1, street_gen.json): layer sizes, rows, links,
## the rack / elite / shop / terminal placement, wheels, the boss variant roll and the counter wheels, every draw
## on the "street" stream in the page's order. Numbers are levers (street domain); pools and labels are data.

## Page structure constants (not tuning): rows per layer, the first layer of extra shops / terminals, the lowest
## strength row of a counter wheel, the end place names.
const ROWS := 4
const MF_EXTRA_FROM := 3
const TERMINAL_FROM := 2
const COUNTER_MIN_TIER := 2
## V59a (page `n.tier>=5`): the strength rows of the tier 3 fights, which the cnt3Pct counter wheels replace.
const CNT3_MIN_TIER := 5
const PLACE_FIRST := "street level"
const PLACE_LAST := "roof relay"
const PURGE_VARIANTS: Array[String] = ["", "a", "b", "c"]
const BLAST_VARIANTS: Array[String] = ["", "d", "e", "f"]


## Generation options (page `opt`): depth (0 = the streetDepth lever), boss street, the runner's dominant builds,
## no elites (the PLANS hack), the elite chance (-1 = the elitePct lever).
static func options(depth: int = 0, boss: bool = false, dom: PackedStringArray = PackedStringArray(), no_elite: bool = false,
		elite_pct: int = -1) -> Dictionary:
	return {"depth": depth, "boss": boss, "dom": dom, "no_elite": no_elite, "elite_pct": elite_pct}


## The street of `seed` at site tier `st` (page streetGen).
static func generate(seed: int, st: int, opt: Dictionary, C: TakeoverContent) -> StreetState:
	var R: BStreetRulesData = C.street_rules
	var r: ProtoRng = ProtoRng.from_state(ProtoRng.street_seed(seed, st))
	var D: int = int(opt.get("depth", 0))
	if D <= 0:
		D = C.lv("streetDepth")
	var boss: bool = bool(opt.get("boss", false))
	var mids: Array = Array(R.places_mid).duplicate()
	r.shuffle(mids)
	var places: PackedStringArray = PackedStringArray([PLACE_FIRST])
	for l in range(2, D):
		places.append(String(mids[(l - 2) % mids.size()]))
	places.append(PLACE_LAST)
	var s := StreetState.new()
	s.st = st
	s.seed = seed
	s.depth = D
	s.places = places
	var smax: int = mini(ROWS, C.lv("streetMax"))
	var smin: int = mini(smax, C.lv("streetMin"))
	var rack_mid: int = C.lv("rackMid")
	# PNB1 (NR1): every street but the prototype goldens' is a branching map (start rooms, 1-2 links, one boss room).
	var branch: bool = not TakeoverFightConfig.proto_replay
	var bc: StreetBranchConfigData = StreetBranchConfigData.shipped()
	var prev_k: int = 0
	for l in range(1, D + 1):
		var k: int
		if l == D:
			k = 1
		elif branch and l == 1:
			k = clampi(bc.starts, 1, smax)
		elif l == 1 or l == D - 1:
			k = _ri(r, smin, mini(3, smax))
		else:
			k = _ri(r, smin, smax)
		if l == rack_mid:
			k = maxi(k, mini(3, smax))
		if branch and l > 1 and l < D:
			k = mini(k, bc.max_links * prev_k)  # every room of a layer needs a room behind it to link from
		prev_k = k
		var rows: Array = r.shuffle([0, 1, 2, 3]).slice(0, k)
		IdSort.sort_ids(rows)
		var L: Array = []
		for i in rows.size():
			var n := StreetNodeState.new()
			n.id = l * 10 + i + 1
			n.layer = l
			n.idx = i
			n.row = int(rows[i])
			n.tier = street_tier(st, l, C)
			n.place = places[l - 1]
			L.append(n)
		s.layers.append(L)
	if branch:
		_link_branching(s, r, C, bc.max_links)
	else:
		_link(s, r, C)
	_types(s, r, opt, C, boss)
	_wheels(s, r, st, C, R, boss, seed, opt)
	return s


## Page `streetTier(st, l)`: the strength row of layer l (levers stTier<st><a|b|c>: layers 1-3, 4-6, 7+).
static func street_tier(st: int, l: int, C: TakeoverContent) -> int:
	var band: String = "a" if l <= 3 else ("b" if l <= 6 else "c")
	return C.lv("stTier%d%s" % [st, band])


## The street seed of a run (page newRun): (imul(C.seed, 40503) + D.seed*977 + streetNo*streetSeedMul) | 0.
static func run_seed(c_seed: int, d_seed: int, street_no: int, C: TakeoverContent) -> int:
	return ProtoNum.to_int32(ProtoNum.imul(c_seed, 40503) + d_seed * 977 + street_no * C.lv("streetSeedMul"))


static func _ri(r: ProtoRng, a: int, b: int) -> int:
	return a + ProtoNum.js_floor(r.next_float() * float(maxi(a, b) - a + 1))


static func _chance(r: ProtoRng, p: int) -> bool:
	return r.next_float() * 100.0 < float(p)


static func _link(s: StreetState, r: ProtoRng, C: TakeoverContent) -> void:
	var extra: int = C.lv("linkExtraPct")
	for l in s.depth - 1:
		var A: Array = s.layers[l]
		var B: Array = s.layers[l + 1]
		if B.size() == 1:
			for n in A:
				(n as StreetNodeState).links = [(B[0] as StreetNodeState).id]
			continue
		for i in A.size():
			var j0: int
			if A.size() == 1:
				j0 = _ri(r, 0, B.size() - 1)
			else:
				j0 = ProtoNum.js_round(float(i * (B.size() - 1)) / float(A.size() - 1))
			var js: Array[int] = [j0]
			for d in [-1, 1]:
				var j: int = j0 + d
				if j >= 0 and j < B.size() and js.size() < 3 and _chance(r, extra):
					if not js.has(j):
						js.append(j)
			IdSort.sort_ids(js)
			var ls: Array[int] = []
			for j in js:
				ls.append((B[j] as StreetNodeState).id)
			(A[i] as StreetNodeState).links = ls
		for j in B.size():
			var m: StreetNodeState = B[j]
			var linked: bool = false
			for n in A:
				if (n as StreetNodeState).links.has(m.id):
					linked = true
					break
			if linked:
				continue
			var i0: int = 0 if A.size() == 1 else ProtoNum.js_round(float(j * (A.size() - 1)) / float(B.size() - 1))
			var order: Array = range(A.size())
			order = ProtoNum.sort_total(order, func(a: int) -> int: return absi(a - i0), func(a: int) -> int: return a)
			var pk: int = -1
			for i in order:
				if (A[i] as StreetNodeState).links.size() < 3:
					pk = i
					break
			var tgt: StreetNodeState = A[pk if pk >= 0 else int(order[0])]
			tgt.links.append(m.id)
			IdSort.sort_ids(tgt.links)


## PNB1 (NR1): links between each pair of adjacent layers as a monotone staircase over the rooms by row: every room has 1 to
## `max_links` links forward and at least one link back, no two links cross (so the map pen never draws an X), the last layer is
## the one boss room. Each step of the walk is H (next room behind, same room ahead), D (both advance) or V (same room behind,
## next room ahead; the extra link, taken with the linkExtraPct lever's chance). Draws on the street stream, ties by index.
static func _link_branching(s: StreetState, r: ProtoRng, C: TakeoverContent, max_links: int) -> void:
	var extra: int = C.lv("linkExtraPct")
	for l in s.depth - 1:
		var A: Array = s.layers[l]
		var B: Array = s.layers[l + 1]
		var na: int = A.size()
		var nb: int = B.size()
		var i: int = 0
		var j: int = 0
		var deg: int = 1
		var pairs: Array = [[0, 0]]
		while i < na - 1 or j < nb - 1:
			var moves: Array = []
			if j < nb - 1 and deg < max_links and _reach_ok(na - 1 - i, nb - 1 - (j + 1), deg + 1, max_links):
				moves.append("V")
			if i < na - 1:
				if _reach_ok(na - 2 - i, nb - 1 - j, 1, max_links):
					moves.append("H")
				if j < nb - 1 and _reach_ok(na - 2 - i, nb - 2 - j, 1, max_links):
					moves.append("D")
			var mv: String
			if moves.has("V") and _chance(r, extra):
				mv = "V"
			else:
				var rest: Array = moves.filter(func(m: String) -> bool: return m != "V")
				mv = String(rest[_ri(r, 0, rest.size() - 1)]) if not rest.is_empty() else "V"
			match mv:
				"V":
					j += 1
					deg += 1
				"H":
					i += 1
					deg = 1
				_:
					i += 1
					j += 1
					deg = 1
			pairs.append([i, j])
		for p in pairs:
			(A[int(p[0])] as StreetNodeState).links.append((B[int(p[1])] as StreetNodeState).id)


## True when `a` more rooms behind and `b` more rooms ahead can still be walked from a room that already has `deg` links.
static func _reach_ok(a: int, b: int, deg: int, max_links: int) -> bool:
	return a >= 0 and b >= 0 and b <= (max_links - deg) + max_links * a


static func _free(s: StreetState, l: int) -> Array:
	var out: Array = []
	for n in s.layers[l - 1]:
		if (n as StreetNodeState).type == StreetNodeState.T_FIGHT:
			out.append(n)
	return out


static func _types(s: StreetState, r: ProtoRng, opt: Dictionary, C: TakeoverContent, boss: bool) -> void:
	var D: int = s.depth
	(s.layers[D - 1][0] as StreetNodeState).type = StreetNodeState.T_BOSS if boss else StreetNodeState.T_RACK
	var rack_mid: int = C.lv("rackMid")
	if rack_mid >= 1 and rack_mid < D:
		var L: Array = s.layers[rack_mid - 1]
		(L[_ri(r, 0, L.size() - 1)] as StreetNodeState).type = StreetNodeState.T_RACK
	var elite_pct: int = int(opt.get("elite_pct", -1))
	if elite_pct < 0:
		elite_pct = C.lv("elitePct")
	var no_elite: bool = bool(opt.get("no_elite", false))
	for l in range(C.lv("eliteFrom"), mini(C.lv("eliteTo"), D - 1) + 1):
		if _chance(r, elite_pct) and not no_elite:
			var f: Array = _free(s, l)
			if f.size() >= 2:
				(f[_ri(r, 0, f.size() - 1)] as StreetNodeState).type = StreetNodeState.T_ELITE
	var mf_from: int = C.lv("mfFrom")
	var ls: Array = []
	for i in maxi(0, C.lv("mfTo") - mf_from + 1):
		ls.append(mf_from + i)
	r.shuffle(ls)
	ls = ls.filter(func(l: int) -> bool: return l < D)
	var shop_set: bool = false
	for l in ls:
		var f: Array = _free(s, l)
		if f.size() >= 2:
			(f[_ri(r, 0, f.size() - 1)] as StreetNodeState).type = StreetNodeState.T_SHOP
			shop_set = true
			break
	if not shop_set:
		for l in ls:
			var f: Array = _free(s, l)
			if not f.is_empty():
				(f[0] as StreetNodeState).type = StreetNodeState.T_SHOP
				break
	var mf_extra: int = C.lv("mfExtraPct")
	for l in range(MF_EXTRA_FROM, D):
		for n in _free(s, l):
			if _chance(r, mf_extra) and _free(s, l).size() >= 2:
				(n as StreetNodeState).type = StreetNodeState.T_SHOP
	var term: int = C.lv("terminalPct")
	for l in range(TERMINAL_FROM, D):
		for n in _free(s, l):
			if _chance(r, term) and _free(s, l).size() >= 2:
				(n as StreetNodeState).type = StreetNodeState.T_EVENT


static func _wheels(s: StreetState, r: ProtoRng, st: int, C: TakeoverContent, R: BStreetRulesData, boss: bool, seed: int,
		opt: Dictionary) -> void:
	var D: int = s.depth
	var arch_max: int = C.lv("archMax")
	var cnt: Dictionary = {}
	var pool: Array = Array(R.arch_pool_tier2plus if st >= 2 else R.arch_pool_tier1)
	for L in s.layers:
		for n in L:
			var nd: StreetNodeState = n
			if not nd.is_fight():
				continue
			var ok: Array = pool.filter(func(a: String) -> bool: return int(cnt.get(a, 0)) < arch_max)
			var a: String = String(r.pick(ok if not ok.is_empty() else pool))
			nd.arch = a
			cnt[a] = int(cnt.get(a, 0)) + 1
	var last: StreetNodeState = s.layers[D - 1][0]
	if boss:
		# The page names the boss wheel after the node type (wheel proto id "boss").
		last.arch = StreetNodeState.T_BOSS
		var purge_pct: int = C.lv("purgeBossPct")
		if purge_pct > 0 and ProtoNum.to_uint32(ProtoNum.imul(seed, 0x9E3779B1)) % 100 < purge_pct:
			last.pv = PURGE_VARIANTS[clampi(C.lv("purgeBossVar"), 1, 3)]
		var blast_pct: int = C.lv("blastBossPct")
		if last.pv == "" and blast_pct > 0 and ProtoNum.to_uint32(ProtoNum.imul(seed ^ 0x5bd1e995, 0x85EBCA6B)) % 100 < blast_pct:
			last.pv = BLAST_VARIANTS[clampi(C.lv("blastBossVar"), 1, 3)]
	var counter_pct: int = C.lv("counterPct")
	if counter_pct <= 0:
		_counter_tier3(s, seed, C)
		return
	var aim_pct: int = C.lv("counterAimPct")
	# The aimed counter (counterAimPct > 0) is not ported: the lever is 0 and the page picks from Object.keys(TK.ARCHS)
	# minus a named wheel (DECISIONS, slice S5).
	assert(aim_pct <= 0, "counterAimPct > 0 is not ported (slice S5)")
	for L in s.layers:
		if (L as Array).size() < 2:
			continue
		var cand: Array = []
		for n in L:
			var nd: StreetNodeState = n
			if nd.is_fight() and nd.type != StreetNodeState.T_BOSS and nd.type != StreetNodeState.T_RACK and nd.tier >= COUNTER_MIN_TIER:
				cand.append(nd)
		if cand.is_empty() or not _chance(r, counter_pct):
			continue
		var x: StreetNodeState = cand[_ri(r, 0, cand.size() - 1)]
		var keep: String = x.arch
		var cp: Array = Array(R.counter_wheels).filter(func(a: String) -> bool: return int(cnt.get(a, 0)) < arch_max)
		if cp.is_empty():
			continue
		x.arch = String(r.pick(cp))
		if not route_around(s, x):
			x.arch = keep
		else:
			cnt[keep] = int(cnt.get(keep, 0)) - 1
			cnt[x.arch] = int(cnt.get(x.arch, 0)) + 1
	_counter_tier3(s, seed, C)


## V59a (SY16; page streetGen, lever cnt3Pct, 0 at gap1130 0): a fixed share of the tier 3 fights (rows 5 and 6; type fight, so no elite,
## rack or boss) become the counter wheel of POWER (NULL FIELD) or DISABLE (FAILOVER): a hash of the street seed and the node id picks the
## fights, a second hash bit the wheel; no stream is touched. A fight that would be the only way through keeps its wheel.
static func _counter_tier3(s: StreetState, seed: int, C: TakeoverContent) -> void:
	var pct: int = C.lv("cnt3Pct")
	if pct <= 0 or C.lv("gap1130") == 0:
		return
	for L in s.layers:
		for n in L:
			var nd: StreetNodeState = n
			if nd.type != StreetNodeState.T_FIGHT or nd.tier < CNT3_MIN_TIER:
				continue
			var pick: int = ProtoNum.to_uint32(ProtoNum.imul(seed ^ ProtoNum.imul(nd.id, 0x9E3779B1), 0x85EBCA6B)) % 100
			if pick >= pct:
				continue
			var keep: String = nd.arch
			nd.arch = "null" if (ProtoNum.to_uint32(ProtoNum.imul(seed + nd.id, 0x27D4EB2F)) >> 16) & 1 == 1 else "failover"
			if not route_around(s, nd):
				nd.arch = keep


## Page `routeAround(layers, x)`: a route from layer 1 to the last layer avoids node x.
static func route_around(s: StreetState, x: StreetNodeState) -> bool:
	var cur: Array = (s.layers[0] as Array).filter(func(n: StreetNodeState) -> bool: return n.id != x.id)
	for l in range(1, s.layers.size()):
		var nx: Dictionary = {}
		for n in cur:
			for id in (n as StreetNodeState).links:
				nx[id] = true
		cur = (s.layers[l] as Array).filter(func(n: StreetNodeState) -> bool: return nx.has(n.id) and n.id != x.id)
	return not cur.is_empty()
