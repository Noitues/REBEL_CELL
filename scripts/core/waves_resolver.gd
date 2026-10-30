class_name WavesResolver
extends RefCounted
## Shifting Waves turn rules (GDD 2.2): a new fight, the start of turn (the draw), the card-play bookkeeping, END TURN
## (guns, REPAIR, landing and lash, Glitch tick, rings step and turn, growth, Scorch, the next wave), its options
## (soak x SET) and the fight's status. Port of docs/design/v2/waves_tadj/sim.py (adopted knobs; FIXTURES.md).
## Cards (GDD 2.7): legal_plays and apply (pay_card, then the effect; Trigger and its refund). Pure static functions; RNG only from passed-in streams.

enum Status { ONGOING, WIN, LOSE }

## create_fight `mods` keys (the Genome Core's Exploit and INFECTED effects).
const MOD_HP_PCT := "hp_pct"
const MOD_WAVES_FEWER := "waves_fewer"
const MOD_WOUND := "wound"


## A fresh fight at `node` (WavesConfigData.NODE_IDS) for the rules' class, with `run_hp` coming in. The lineup and the
## printed schedules are drawn from `stream`; the Adjuster joins when `has_adjuster`. Ring NOW starts empty, ring +1
## holds wave 1 and ring +2 wave 2. `bugs` Bug cards (GDD 6, INFECTED) join the draw pile. `mods` (R1, the Genome Core,
## GDD 11.6; all optional): MOD_HP_PCT raises the Adjuster's HP by that percent (rounded up), MOD_WAVES_FEWER takes waves
## off the lineup, MOD_WOUND makes every unit enter that many HP down (at least 1 HP stays).
static func create_fight(rules: WavesRules, node: StringName, has_adjuster: bool, run_hp: int,
		stream: RandomNumberGenerator, bugs: int = 0, mods: Dictionary = {}) -> WavesState:
	var cfg := rules.config
	var drawn := WavesLineup.generate(node, rules, stream, int(mods.get(MOD_WAVES_FEWER, 0)))
	var row := rules.node_row(node)
	var s := WavesState.new()
	s.node = node
	s.has_adjuster = has_adjuster
	s.entry_growth = row[WavesConfigData.NODE_ENTRY_GROWTH]
	s.entry_wound = maxi(0, int(mods.get(MOD_WOUND, 0)))
	s.run_hp = run_hp
	s.run_hp_start = run_hp
	s.turn = 1
	s.ram = rules.class_data.ram_per_turn
	for c in rules.class_data.starting_deck:
		s.draw_pile.append(c.kind)
	for _b in bugs:
		s.draw_pile.append(rules.config.bug_kind)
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
	if ahp > 0 and int(mods.get(MOD_HP_PCT, 0)) > 0:
		var pct_base := int(WavesConfigData.PERCENT)
		ahp = (ahp * (pct_base + int(mods[MOD_HP_PCT])) + pct_base - 1) / pct_base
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
		if state.entry_wound > 0:
			u.hp = maxi(1, u.hp - state.entry_wound)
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
	begin_turn_drawn(state, rules, stream)


## begin_turn that returns the cards drawn, in draw order (what begin_turn_with_draws replays).
static func begin_turn_drawn(state: WavesState, rules: WavesRules, stream: RandomNumberGenerator) -> Array[StringName]:
	return _begin_turn(state, rules, func(pile: Array[StringName], _k: int) -> int: return stream.randi_range(0, pile.size() - 1))


## begin_turn with the drawn cards named in order (a replay, or a golden fixture). Each must be in the pile when drawn.
static func begin_turn_with_draws(state: WavesState, rules: WavesRules, draws: Array[StringName]) -> void:
	_begin_turn(state, rules, func(pile: Array[StringName], k: int) -> int: return pile.find(draws[k]) if k < draws.size() else -1)


static func _begin_turn(state: WavesState, rules: WavesRules, pick: Callable) -> Array[StringName]:
	var hand: Array[StringName] = []
	var drawn: Array[StringName] = []
	var drain := 0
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
		var c: StringName = state.draw_pile[j]
		drawn.append(c)
		state.draw_pile.remove_at(j)
		var data := rules.card(c)
		if data != null and data.effect == WavesCardData.Effect.BUG:
			# a Bug takes its draw with no replacement, drains RAM this turn and exhausts (never in hand or discard)
			drain += data.amount
			continue
		hand.append(c)
	WavesState.sort_pile(hand)
	state.hand = hand
	state.ram = maxi(0, rules.class_data.ram_per_turn - drain)
	state.dealt = 0; state.taken = 0; state.kills = 0; state.raw = 0
	state.done = false
	state.events = []
	state.brace = _zeros(rules.config.sectors)
	state.turn_rider = false
	state.adjuster_pulled = false
	state.refunds = 0
	state.refund_kinds = []
	rules.build.on_turn_start(state)
	return drawn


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


# --- cards (GDD 2.7) ------------------------------------------------------------------------------------------------

## Every legal card play now, in hand order (one entry per distinct card in hand that RAM covers), each card's targets
## in the sim's order. Empty once END TURN has resolved or the fight is over.
static func legal_plays(state: WavesState, rules: WavesRules) -> Array[WavesAction]:
	var out: Array[WavesAction] = []
	if state.done or status(state) != Status.ONGOING:
		return out
	var seen := {}
	for c in state.hand:
		var data := rules.card(c)
		if seen.has(c) or data == null or data.ram > state.ram:
			continue
		seen[c] = true
		out.append_array(_targets(state, rules, data))
	return out


## True when `action` is a card play in legal_plays.
static func is_legal(state: WavesState, rules: WavesRules, action: WavesAction) -> bool:
	if action == null or action.is_end():
		return false
	for a in legal_plays(state, rules):
		if a.equals(action):
			return true
	return false


## The rings a Trigger can fire now (GDD 2.7): ring +2, plus ring +1 while the Adjuster is on the board; ascending.
static func trigger_rings(state: WavesState, rules: WavesRules) -> PackedInt32Array:
	var out := PackedInt32Array([rules.config.trigger_ring])
	if state.has_adjuster and WavesGeometry.adj_alive(state):
		out.append(rules.config.trigger_adjuster_ring)
	out.sort()
	return out


## Plays `action` (a legal card play): pays it (pay_card), then resolves its effect. Returns the play's event log (a
## Trigger's unit / tower hits and refund; [] for the rest), also left in state.events. An illegal action changes
## nothing and returns [].
static func apply(state: WavesState, rules: WavesRules, action: WavesAction) -> Array[Dictionary]:
	var log: Array[Dictionary] = []
	if not is_legal(state, rules, action):
		return log
	var cfg := rules.config
	var data := rules.card(action.card)
	pay_card(state, rules, action.card)
	match data.effect:
		WavesCardData.Effect.TURN:
			state.rotation = posmod(state.rotation + action.target, cfg.sectors)
			state.turn_rider = true
		WavesCardData.Effect.STRIKE:
			var f := find_unit(state, action.target, rules)
			WavesDamage.dmg_unit(state, f[0], f[1], cfg.strike_damage, WavesDamage.Source.STRIKE, rules)
		WavesCardData.Effect.SHOVE:
			_shove(state, rules, action.target, action.direction)
		WavesCardData.Effect.PULL:
			_pull(state, action.target, rules)
		WavesCardData.Effect.TWIST:
			state.twist_ring = action.target
			state.twist_amount = action.direction
		WavesCardData.Effect.SCORCH:
			state.scorch[action.target] = cfg.scorch_units
		WavesCardData.Effect.TRIGGER:
			_trigger(state, rules, action.target, log)
		WavesCardData.Effect.BRACE:
			state.brace[action.target] = 1
	state.events = log
	rules.build.on_card_played(state, action)
	return log


## [ring depth, unit] for unit id `uid` (0 = the Adjuster, at its depth this turn), or [] when it is not on the board.
static func find_unit(state: WavesState, uid: int, rules: WavesRules) -> Array:
	if uid == state.adjuster.id:
		return [WavesGeometry.adj_depth(state, rules), state.adjuster]
	for d in state.rings.size():
		var u := state.rings[d].find(uid)
		if u != null:
			return [d, u]
	return []


## The targets of one card (its effect's rule for what it may be played on).
static func _targets(state: WavesState, rules: WavesRules, data: WavesCardData) -> Array[WavesAction]:
	var cfg := rules.config
	var c := data.kind
	var out: Array[WavesAction] = []
	match data.effect:
		WavesCardData.Effect.TURN:
			out.append(WavesAction.play(c, data.amount))
			if posmod(data.amount + data.amount, cfg.sectors) != 0:
				out.append(WavesAction.play(c, -data.amount))
		WavesCardData.Effect.STRIKE:
			for p in WavesGeometry.board_units(state):
				if p[0] <= cfg.strike_range:
					out.append(WavesAction.play(c, p[1].id))
			if WavesGeometry.adj_in_range(state, rules):
				out.append(WavesAction.play(c, state.adjuster.id))
		WavesCardData.Effect.SHOVE:
			for d in mini(cfg.shove_max_ring + 1, state.rings.size()):
				for u in state.rings[d].units:
					if u.width < cfg.sectors:
						out.append(WavesAction.play(c, u.id, cfg.shove_step))
						out.append(WavesAction.play(c, u.id, -cfg.shove_step))
		WavesCardData.Effect.PULL:
			for d in range(1, state.rings.size()):
				for u in state.rings[d].units:
					if WavesGeometry.fits(state.rings[d - 1], u, u.sector, -1, rules):
						out.append(WavesAction.play(c, u.id))
			if _adjuster_pullable(state, rules):
				out.append(WavesAction.play(c, state.adjuster.id))
		WavesCardData.Effect.TWIST:
			if state.twist_ring == 0 and state.twist_amount == 0:
				for d in range(1, state.rings.size()):
					if not state.rings[d].units.is_empty():
						out.append(WavesAction.play(c, d, cfg.twist_step))
						out.append(WavesAction.play(c, d, -cfg.twist_step))
		WavesCardData.Effect.SCORCH:
			var nxt := {}
			for d in range(1, state.rings.size()):
				var x := WavesGeometry.step(state, 0, d)
				for u in state.rings[d].units:
					for s in WavesGeometry.covers(u, rules):
						nxt[posmod(s + x, cfg.sectors)] = true
			for s in cfg.sectors:
				if state.scorch[s] == 0 and nxt.has(s):
					out.append(WavesAction.play(c, s))
		WavesCardData.Effect.TRIGGER:
			var reach := trigger_rings(state, rules)
			for d in state.rings.size():
				if not reach.has(d):
					continue
				for u in state.rings[d].units:
					if rules.unit(u.kind).trigger_target:
						out.append(WavesAction.play(c, u.id))
		WavesCardData.Effect.BRACE:
			for i in state.tower.size():
				if state.brace[i] == 0:
					out.append(WavesAction.play(c, i))
	return out


## Pull can drag the Adjuster: it lives, it stands out of range this turn by its printed cycle, and no Pull has yet.
static func _adjuster_pullable(state: WavesState, rules: WavesRules) -> bool:
	if not WavesGeometry.adj_alive(state) or state.adjuster_pulled:
		return false
	var printed: int = rules.config.adjuster_depth_by_phase[WavesGeometry.adj_phase(state.turn, rules)]
	return printed > rules.config.adjuster_range


## Shove (GDD 2.7): unit `uid` moves `dir` sectors on its ring; into an occupied cell it stays put and both it and the
## first unit it bumps take the collide damage (the ward does not cut a bump).
static func _shove(state: WavesState, rules: WavesRules, uid: int, dir: int) -> void:
	var f := find_unit(state, uid, rules)
	var d: int = f[0]
	var u: WavesUnitState = f[1]
	var ring := state.rings[d]
	var t := posmod(u.sector + dir, rules.config.sectors)
	if WavesGeometry.fits(ring, u, t, u.id, rules):
		u.sector = t
		return
	var old := WavesGeometry.covers(u, rules)
	var occ := {}
	for i in u.width:
		var s := (t + i) % rules.config.sectors
		if not old.has(s):
			occ[s] = true
	var other: WavesUnitState = null
	for x in ring.units:
		if x.id == u.id:
			continue
		for s in WavesGeometry.covers(x, rules):
			if occ.has(s):
				other = x
				break
		if other != null:
			break
	for x: WavesUnitState in [u, other]:
		WavesDamage.hurt(state, x, rules.config.collide_damage, WavesDamage.Source.BUMP, rules)
		if x.hp <= 0 and rules.unit(x.kind).counts_kill:
			state.kills += 1
	var alive: Array[WavesUnitState] = []
	for x in ring.units:
		if x.hp > 0:
			alive.append(x)
	ring.units = alive


## Pull (GDD 2.7): unit `uid` moves one ring inward at its sector (the legal list checked the cells are free); 0 drags
## the Adjuster into range this turn.
static func _pull(state: WavesState, uid: int, rules: WavesRules) -> void:
	if uid == state.adjuster.id:
		state.adjuster_pulled = true
		return
	var f := find_unit(state, uid, rules)
	var d: int = f[0]
	var u: WavesUnitState = f[1]
	state.rings[d].remove(uid)
	var inner := state.rings[d - 1]
	inner.units.append(u)
	if inner.wave < 0:
		inner.wave = state.rings[d].wave


## Trigger (GDD 2.7): unit `uid` resolves now and is consumed. For each sector it covers, its hit travels inward and
## strikes the first unit in that sector (ignoring the ward); with nothing in the way it lands on the facing slice
## (never soaked). A kill pays the refund. Appends trigger_unit / refund / trigger_tower events to `log`.
static func _trigger(state: WavesState, rules: WavesRules, uid: int, log: Array[Dictionary]) -> void:
	var f := find_unit(state, uid, rules)
	var d0: int = f[0]
	var u: WavesUnitState = f[1]
	var v := WavesDamage.unit_hit(u, rules)
	state.rings[d0].remove(uid)
	for s in WavesGeometry.covers(u, rules):
		var struck := false
		for d in range(d0 - 1, -1, -1):
			var x: WavesUnitState = WavesGeometry.cells(state.rings[d], rules)[s]
			if x == null:
				continue
			var h0 := x.hp
			var b0 := x.barrier
			var pips := WavesDamage.dmg_unit(state, d, x, v, WavesDamage.Source.TRIGGER, rules)
			state.trigger_hits += 1
			log.append({"type": "trigger_unit", "sector": s, "ring": d, "target_id": x.id, "target": String(x.kind),
				"pips": pips, "hp_before": h0, "hp_after": x.hp, "barrier_before": b0, "barrier_after": x.barrier})
			if x.hp <= 0:
				_refund(state, rules, x.kind, log)
			struck = true
			break
		if not struck:
			var i := WavesGeometry.slice_at(state, s, rules)
			var land := WavesDamage.land_on_slice(state, u, s, v, 0, PackedInt32Array(), rules)
			log.append({"type": "trigger_tower", "sector": s, "slice_index": i, "hit": v, "land": land})


## The kill refund (GDD 2.7): +refund_ram RAM this turn, at most refund_cap times per turn.
static func _refund(state: WavesState, rules: WavesRules, kind: StringName, log: Array[Dictionary]) -> void:
	if state.refunds >= rules.config.refund_cap:
		return
	state.refunds += 1
	state.ram += rules.config.refund_ram
	state.refund_kinds.append(kind)
	log.append({"type": "refund", "kind": String(kind)})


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
		for _shot in sd.shots + rules.build.extra_shots(state, i):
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
