class_name WavesGeometry
extends RefCounted
## Board geometry for Shifting Waves (GDD 2.1, 2.5): sectors a unit covers, which slice faces a sector, the printed
## step, and where the Adjuster stands. Pure static functions (rule 1).


## The sectors `u` covers, in order from its first sector.
static func covers(u: WavesUnitState, rules: WavesRules) -> PackedInt32Array:
	var out := PackedInt32Array()
	for i in u.width:
		out.append((u.sector + i) % rules.config.sectors)
	return out


## True when `u` covers `sector`.
static func covers_sector(u: WavesUnitState, sector: int, rules: WavesRules) -> bool:
	return posmod(sector - u.sector, rules.config.sectors) < u.width


## The unit covering each sector of `ring` (null = free).
static func cells(ring: WavesRingState, rules: WavesRules) -> Array[WavesUnitState]:
	var out: Array[WavesUnitState] = []
	out.resize(rules.config.sectors)
	for u in ring.units:
		for s in covers(u, rules):
			out[s] = u
	return out


## True when `u` placed at `sector` overlaps no other unit of `ring` (ignoring the unit with id `ignore_id`).
static func fits(ring: WavesRingState, u: WavesUnitState, sector: int, ignore_id: int, rules: WavesRules) -> bool:
	var occ := {}
	for v in ring.units:
		if v.id != ignore_id:
			for s in covers(v, rules):
				occ[s] = true
	for i in u.width:
		if occ.has((sector + i) % rules.config.sectors):
			return false
	return true


## The tower slice index facing `sector`.
static func slice_at(state: WavesState, sector: int, rules: WavesRules) -> int:
	return posmod(sector - state.rotation, rules.config.sectors)


## The sector slice index `i` faces.
static func sector_of(state: WavesState, i: int, rules: WavesRules) -> int:
	return posmod(i + state.rotation, rules.config.sectors)


## The printed step at the end of turn `state.turn + k`; for k = 0 the pending Twist adds to ring `ring` (-1 = none).
static func step(state: WavesState, k: int, ring: int) -> int:
	var x: int = state.steps[state.turn - 1 + k]
	if k == 0 and ring >= 0 and state.twist_ring == ring:
		x += state.twist_amount
	return x


## Where a unit at `sector` on ring `ring` lands (the steps of the END TURNs before it reaches ring NOW).
static func arrival_sector(state: WavesState, ring: int, sector: int, rules: WavesRules) -> int:
	var s := sector
	for i in ring:
		s += step(state, i, ring - i)
	return posmod(s, rules.config.sectors)


## The Adjuster's cycle phase on `turn`.
static func adj_phase(turn: int, rules: WavesRules) -> int:
	return (turn + rules.config.adjuster_phase_offset) % rules.config.adjuster_cycle


## The Adjuster's ring depth this turn (a Pull this turn brings it one ring in).
static func adj_depth(state: WavesState, rules: WavesRules) -> int:
	var d: int = rules.config.adjuster_depth_by_phase[adj_phase(state.turn, rules)]
	return d - 1 if state.adjuster_pulled else d


## The Adjuster's printed sector now.
static func adj_sector(state: WavesState) -> int:
	return state.adjuster_sectors[state.lash_count]


## The Adjuster is alive.
static func adj_alive(state: WavesState) -> bool:
	return state.adjuster.hp > 0


## The Adjuster was killed (never true in a fight without it).
static func adj_down(state: WavesState) -> bool:
	return not adj_alive(state) and state.has_adjuster


## The Adjuster is alive and in range of guns and Strike.
static func adj_in_range(state: WavesState, rules: WavesRules) -> bool:
	return adj_alive(state) and adj_depth(state, rules) <= rules.config.adjuster_range


## The Adjuster lashes at this END TURN (alive, in its lash phase).
static func adj_lashes(state: WavesState, rules: WavesRules) -> bool:
	return adj_alive(state) and adj_phase(state.turn, rules) == rules.config.adjuster_lash_phase


## A ring unit covering the Adjuster's sector while it lives is warded (GDD 2.5).
static func warded(state: WavesState, u: WavesUnitState, rules: WavesRules) -> bool:
	return rules.config.ward > 0 and u.kind != WavesRules.ADJUSTER_KIND and adj_alive(state) \
		and covers_sector(u, adj_sector(state), rules)


## Every unit on the board as [ring, unit] pairs, ring NOW first, each ring in placement order.
static func board_units(state: WavesState) -> Array:
	var out: Array = []
	for d in state.rings.size():
		for u in state.rings[d].units:
			out.append([d, u])
	return out
