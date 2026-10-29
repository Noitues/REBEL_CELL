class_name WavesResolver
extends RefCounted
## Shifting Waves turn rules (GDD 2.2): a new fight, the start of turn (the draw), the card-play bookkeeping, END TURN
## (guns, REPAIR, landing and lash, Glitch tick, rings step and turn, growth, Scorch, the next wave), its options
## (soak x SET) and the fight's status. Port of docs/design/v2/waves_tadj/sim.py (adopted knobs; FIXTURES.md).
## Cards (S1b) build on pay_card and the WavesDamage helpers. Pure static functions; RNG only from passed-in streams.

enum Status { ONGOING, WIN, LOSE }


## A fresh fight at `node` (WavesConfigData.NODE_IDS) for the rules' class, with `run_hp` coming in. The lineup and the
## printed schedules are drawn from `stream`; the Adjuster joins when `has_adjuster`. Ring NOW starts empty, ring +1
## holds wave 1 and ring +2 wave 2.
static func create_fight(rules: WavesRules, node: StringName, has_adjuster: bool, run_hp: int,
		stream: RandomNumberGenerator) -> WavesState:
	var cfg := rules.config
	var drawn := WavesLineup.generate(node, rules, stream)
	var row := cfg.node_row(node)
	var s := WavesState.new()
	s.node = node
	s.has_adjuster = has_adjuster
	s.entry_growth = row[WavesConfigData.NODE_ENTRY_GROWTH]
	s.run_hp = run_hp
	s.run_hp_start = run_hp
	s.turn = 1
	s.ram = rules.class_data.ram_per_turn
	for c in rules.class_data.starting_deck:
		s.draw_pile.append(c.kind)
	WavesState.sort_pile(s.draw_pile)
	for sd in rules.class_data.tower:
		var sl := WavesSliceState.new()
		sl.kind = sd.kind; sl.hp = sd.hp; sl.max_hp = sd.hp
		s.tower.append(sl)
	s.lineup = drawn["lineup"]
	s.adjuster_sectors = drawn["adjuster_sectors"]
	s.steps = drawn["steps"]
	s.adjuster = WavesUnitState.new()
	s.adjuster.id = 0; s.adjuster.kind = WavesRules.ADJUSTER_KIND; s.adjuster.width = 1
	var ahp: int = row[WavesConfigData.NODE_ADJUSTER_HP] if has_adjuster else 0
	s.adjuster.hp = ahp; s.adjuster.max_hp = ahp
	s.brace = _zeros(cfg.sectors)
	s.scorch = _zeros(cfg.sectors)
	s.rings.append(WavesRingState.new())
	for i in cfg.rings - 1:
		s.rings.append(enter_wave(s, i, rules))
	s.next_wave = cfg.rings - 1
	return s


## The ring holding lineup wave `i`, its units made with fresh ids (entry growth applied to kinds that grow).
static func enter_wave(state: WavesState, i: int, rules: WavesRules) -> WavesRingState:
	var r := WavesRingState.new()
	r.wave = i
	for e in state.lineup[i]:
		var u := make_unit(state.next_uid, e["kind"], int(e["width"]), int(e["sector"]), rules)
		state.next_uid += 1
		if state.entry_growth > 0 and rules.unit(u.kind).grows:
			u.growth = mini(rules.config.hit_cap, u.growth + state.entry_growth)
		r.units.append(u)
	return r


## A new unit of `kind` and `width` at `sector` (HP and barrier per sector of width).
static func make_unit(uid: int, kind: StringName, width: int, sector: int, rules: WavesRules) -> WavesUnitState:
	var d := rules.unit(kind)
	var u := WavesUnitState.new()
	u.id = uid; u.kind = kind; u.width = width; u.sector = sector
	u.hp = d.hp * width; u.max_hp = u.hp
	u.barrier = d.barrier * width; u.barrier_max = u.barrier
	return u


## Start of turn (GDD 2.2 step 1): draw to the hand size from `stream` (the turn's random event and its rewind
## checkpoint), gain the class's RAM, reset this turn's counters.
static func begin_turn(state: WavesState, rules: WavesRules, stream: RandomNumberGenerator) -> void:
	_begin_turn(state, rules, func(pile: Array[StringName], _k: int) -> int: return stream.randi_range(0, pile.size() - 1))


## begin_turn with the drawn cards named in order (a replay, or a golden fixture). Each must be in the pile when drawn.
static func begin_turn_with_draws(state: WavesState, rules: WavesRules, draws: Array[StringName]) -> void:
	_begin_turn(state, rules, func(pile: Array[StringName], k: int) -> int: return pile.find(draws[k]) if k < draws.size() else -1)


static func _begin_turn(state: WavesState, rules: WavesRules, pick: Callable) -> void:
	var hand: Array[StringName] = []
	for k in rules.config.hand_size:
		if state.draw_pile.is_empty():
			state.draw_pile = state.discard.duplicate()
			WavesState.sort_pile(state.draw_pile)
			state.discard.clear()
		if state.draw_pile.is_empty():
			break
		var j: int = pick.call(state.draw_pile, k)
		if j < 0:
			break
		hand.append(state.draw_pile[j])
		state.draw_pile.remove_at(j)
	WavesState.sort_pile(hand)
	state.hand = hand
	state.ram = rules.class_data.ram_per_turn
	state.dealt = 0; state.taken = 0; state.kills = 0; state.raw = 0
	state.done = false
	state.events = []
	state.brace = _zeros(rules.config.sectors)
	state.turn_rider = false
	state.adjuster_pulled = false
	state.refunds = 0
	state.refund_kinds = []


## The non-card part of playing `card`: it leaves the hand, its RAM is paid and it goes to the discard. False (and no
## change) when it is not in hand or RAM is short. The card's effect is S1b's.
static func pay_card(state: WavesState, rules: WavesRules, card: StringName) -> bool:
	var data := rules.card(card)
	var i := state.hand.find(card)
	if data == null or i < 0 or data.ram > state.ram:
		return false
	state.hand.remove_at(i)
	state.ram -= data.ram
	WavesState.insert_sorted(state.discard, card)
	return true


## The fight's status: LOSE at 0 run HP; WIN when the Adjuster is down or the lineup is spent.
static func status(state: WavesState) -> Status:
	if state.run_hp <= 0:
		return Status.LOSE
	if WavesGeometry.adj_down(state):
		return Status.WIN
	if lineup_spent(state):
		return Status.WIN
	return Status.ONGOING


## Every lineup wave has entered and the board is empty.
static func lineup_spent(state: WavesState) -> bool:
	return state.next_wave >= state.lineup.size() and not _any_units(state, 0)


## Waves not yet resolved: still to enter plus still on the board.
static func waves_left(state: WavesState) -> int:
	var n := state.lineup.size() - state.next_wave
	for r in state.rings:
		if not r.units.is_empty():
			n += 1
	return n


## The values this END TURN may set for next turn's step (GDD 2.7: every SET value but the printed one; none when
## nothing is left to land).
static func set_choices(state: WavesState, rules: WavesRules) -> PackedInt32Array:
	var out := PackedInt32Array()
	if state.done or status(state) != Status.ONGOING:
		return out
	if not _any_units(state, 1) and state.next_wave >= state.lineup.size():
		return out
	var printed: int = state.steps[state.turn]
	for x in rules.config.set_steps:
		if x != printed:
			out.append(x)
	return out


## Slice indices that would soak at least one pip at this END TURN if every slice soaked.
static func soak_slices(state: WavesState, rules: WavesRules) -> PackedInt32Array:
	var out := PackedInt32Array()
	if state.done or status(state) != Status.ONGOING:
		return out
	var probe := state.duplicate_state()
	var all := PackedInt32Array()
	for i in rules.config.sectors:
		all.append(i)
	var seen := {}
	for e in end_turn(probe, rules, all, -1):
		if e["type"] == "land" and int(e["soaked"]) > 0:
			seen[WavesGeometry.slice_at(state, int(e["sector"]), rules)] = true
	for i in rules.config.sectors:
		if seen.has(i):
			out.append(i)
	return out


## END TURN options (GDD 2.8 soak x 2.7 SET), each {soak: PackedInt32Array, set: int (-1 = printed)}: the plain soak
## options first (no soak, then each soak subset), then every soak option with each SET value.
static func end_options(state: WavesState, rules: WavesRules) -> Array[Dictionary]:
	var base: Array[PackedInt32Array] = [PackedInt32Array()]
	var r := soak_slices(state, rules)
	if r.size() > 0 and r.size() <= rules.config.soak_subset_max:
		for m in range(1, 1 << r.size()):
			var sub := PackedInt32Array()
			for j in r.size():
				if m >> j & 1:
					sub.append(r[j])
			base.append(sub)
	elif r.size() > 0:
		base.append(r)
		for x in r:
			base.append(PackedInt32Array([x]))
	var out: Array[Dictionary] = []
	for o in base:
		out.append({"soak": o, "set": -1})
	for o in base:
		for x in set_choices(state, rules):
			out.append({"soak": o, "set": x})
	return out


## END TURN (GDD 2.2 step 3): `soak` lists the slice indices that soak, `set_step` sets next turn's step (-1 = the
## printed one). Resolves in the GDD order and returns the event log (also left in state.events).
static func end_turn(state: WavesState, rules: WavesRules, soak: PackedInt32Array, set_step: int) -> Array[Dictionary]:
	var cfg := rules.config
	var log: Array[Dictionary] = []
	state.events = log
	if status(state) != Status.ONGOING:
		state.done = true
		return log
	# 1. guns fire, sector 0 to 5: each shot at the nearest unit in its sector (the Adjuster first when it faces it in range)
	for s in cfg.sectors:
		var i := WavesGeometry.slice_at(state, s, rules)
		var sl: WavesSliceState = state.tower[i]
		var sd := rules.slice(sl.kind)
		if not WavesDamage.active(sl) or sd.role != WavesSliceData.Role.GUN:
			continue
		for _shot in sd.shots:
			var hit := _nearest(state, s, rules)
			if hit.is_empty():
				log.append({"type": "fire", "sector": s, "slice": String(sl.kind), "target": "", "pips": 0, "ring": -1, "target_id": -1})
				continue
			var d: int = hit[0]
			var u: WavesUnitState = hit[1]
			var h := WavesDamage.dmg_unit(state, d, u, cfg.gun_shot_damage, WavesDamage.Source.GUN, rules)
			log.append({"type": "fire", "sector": s, "slice": String(sl.kind), "target": String(u.kind), "pips": h, "ring": d, "target_id": u.id})
			if WavesGeometry.adj_down(state):
				break
		if WavesGeometry.adj_down(state):
			break
	if WavesGeometry.adj_down(state):
		state.turn += 1
		state.done = true
		return log
	# 2. REPAIR mends the most hurt other slice (lowest HP, then lowest index; broken slices stay broken)
	for s in cfg.sectors:
		var i := WavesGeometry.slice_at(state, s, rules)
		var sl: WavesSliceState = state.tower[i]
		if rules.slice(sl.kind).role != WavesSliceData.Role.REPAIR or not WavesDamage.active(sl):
			continue
		var best := -1
		for k in state.tower.size():
			var w: WavesSliceState = state.tower[k]
			if k != i and w.hp > 0 and w.hp < w.max_hp and (best < 0 or w.hp < state.tower[best].hp):
				best = k
		if best >= 0:
			var w: WavesSliceState = state.tower[best]
			var h := mini(cfg.repair_heal, w.max_hp - w.hp)
			w.hp += h
			log.append({"type": "repair", "sector": s, "target_sector": WavesGeometry.sector_of(state, best, rules), "pips": h})
	# 3. ring NOW lands on every slice it covers, plus the Adjuster's lash (the turn rider cuts the biggest landing)
	var rs := _rider_sector(state, rules) if state.turn_rider else -1
	var lashes := WavesGeometry.adj_lashes(state, rules)
	var c0 := WavesGeometry.cells(state.rings[0], rules)
	for s in cfg.sectors:
		var landers: Array[WavesUnitState] = []
		if c0[s] != null:
			landers.append(c0[s])
		if lashes and WavesGeometry.adj_sector(state) == s:
			landers.append(state.adjuster)
		for u in landers:
			log.append(WavesDamage.land_on_slice(state, u, s, WavesDamage.hit_value(state, u, rules),
				cfg.turn_rider if rs == s else 0, soak, rules))
	state.rings[0].units.clear()
	if WavesGeometry.adj_phase(state.turn, rules) == cfg.adjuster_lash_phase:
		state.lash_count += 1
	# 4. Glitches tick
	for sl in state.tower:
		if sl.glitched > 0:
			sl.glitched -= 1
	# 5-7. the rings step in and turn (the Twist on its ring), growth, Scorch burns
	var newr: Array[WavesRingState] = []
	newr.resize(cfg.rings)
	var twl := PackedInt32Array()
	for d in range(1, cfg.rings):
		var r: WavesRingState = state.rings[d]
		if r.units.is_empty():
			continue
		var t := d - 1
		var x := WavesGeometry.step(state, 0, d)
		for u in r.units:
			u.sector = posmod(u.sector + x, cfg.sectors)
		if state.twist_ring == d and (state.twist_ring != 0 or state.twist_amount != 0):
			for u in r.units:
				twl.append(u.id)
		for u in r.units:
			if not u.was_hit and rules.unit(u.kind).grows:
				u.growth += cfg.growth_per_ring
			u.was_hit = false
		newr[t] = r
		var order := r.units.duplicate()
		order.sort_custom(func(a: WavesUnitState, b: WavesUnitState) -> bool:
			return a.sector < b.sector or (a.sector == b.sector and a.id < b.id))
		for u in order:
			for s in WavesGeometry.covers(u, rules):
				if state.scorch[s] > 0 and u.hp > 0:
					state.scorch[s] -= 1
					var h := WavesDamage.hurt(state, u, cfg.scorch_damage, WavesDamage.Source.SCORCH, rules)
					log.append({"type": "scorch", "sector": s, "kind": String(u.kind), "pips": h, "killed": u.hp <= 0})
					if u.hp <= 0 and rules.unit(u.kind).counts_kill:
						state.kills += 1
		var alive: Array[WavesUnitState] = []
		for u in r.units:
			if u.hp > 0:
				alive.append(u)
		r.units = alive
	# 8. the next wave enters ring +2
	var outer := cfg.rings - 1
	if newr[outer] == null and state.next_wave < state.lineup.size():
		newr[outer] = enter_wave(state, state.next_wave, rules)
		state.next_wave += 1
	for d in cfg.rings:
		if newr[d] == null:
			newr[d] = WavesRingState.new()
		for u in newr[d].units:
			u.was_hit = false
	state.rings = newr
	state.twisted_ids = twl
	if set_step >= 0:
		state.steps[state.turn] = set_step
	state.set_step = set_step
	state.twist_ring = 0
	state.twist_amount = 0
	state.turn += 1
	state.brace = _zeros(cfg.sectors)
	state.turn_rider = false
	state.adjuster_pulled = false
	# unplayed cards are discarded
	for c in state.hand:
		WavesState.insert_sorted(state.discard, c)
	state.hand.clear()
	state.done = true
	return log


## [ring depth, unit] a gun in `sector` shoots at, or [] when nothing is in reach.
static func _nearest(state: WavesState, sector: int, rules: WavesRules) -> Array:
	if WavesGeometry.adj_in_range(state, rules) and WavesGeometry.adj_sector(state) == sector:
		return [WavesGeometry.adj_depth(state, rules), state.adjuster]
	for d in rules.config.strike_range + 1:
		var u: WavesUnitState = WavesGeometry.cells(state.rings[d], rules)[sector]
		if u != null:
			return [d, u]
	return []


## The sector of the biggest landing this END TURN (ties: lowest sector), -1 when nothing lands.
static func _rider_sector(state: WavesState, rules: WavesRules) -> int:
	var best := -1
	var bs := -1
	var c0 := WavesGeometry.cells(state.rings[0], rules)
	var lashes := WavesGeometry.adj_lashes(state, rules)
	for s in rules.config.sectors:
		var v := 0
		if c0[s] != null:
			v += WavesDamage.hit_value(state, c0[s], rules)
		if lashes and WavesGeometry.adj_sector(state) == s:
			v += WavesDamage.hit_value(state, state.adjuster, rules)
		if v > 0 and (best < 0 or v > best):
			best = v
			bs = s
	return bs


static func _any_units(state: WavesState, from_ring: int) -> bool:
	for d in range(from_ring, state.rings.size()):
		if not state.rings[d].units.is_empty():
			return true
	return false


static func _zeros(n: int) -> PackedInt32Array:
	var a := PackedInt32Array()
	a.resize(n)
	a.fill(0)
	return a
