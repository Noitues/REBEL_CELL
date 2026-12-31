class_name ProtoRules
extends RefCounted
## Rules of combat prototype P1 (docs/design/proto/COMBAT_PROTO.md): pure and deterministic. Randomness comes only from
## the RandomNumberGenerator given to `new_fight` (waves and the first shuffle) and from the state's own `rng_state`
## (reshuffles), so a copy of a state resolves exactly like the original. The board's preview is `preview`, which is
## `end_turn` run on a copy.
##
## Interpretations the sheet leaves open (logged for the designer):
## - Shove into an occupied sector: the shoved drone does not move; it and the drone it hit (lowest id) each take the
##   bump damage.
## - Two drones in one sector (two steps that meet): a gun hits the lowest id first; each lands on its own.
## - Brace may target any slice, a SHIELD too (it then does nothing); it turns with the tower.
## - The tower turns during the player phase (turn_tower): one step a turn is free, each further step costs 1 energy; undoable; Shove takes INNER
##   drones only; the next wave's sectors (incoming) show one turn ahead.

const GUN := "GUN"
const SHIELD := "SHIELD"
const KINDS: Array[String] = ["zap", "shove", "brace"]


# ------------------------------------------------------------------------------------------------ setup
## A new fight: waves and the first shuffle from `rng`; wave 1 stands on OUTER and the first hand is drawn.
static func new_fight(cfg: ProtoConfig, rng: RandomNumberGenerator) -> ProtoState:
	var s := ProtoState.new()
	s.seed = int(rng.seed)
	s.hp = cfg.start_hp
	s.braced = _no_braces(cfg)
	for w in cfg.wave_count:
		s.waves.append(_roll_wave(cfg, rng))
	var deck: Array = []
	var kinds: Array = cfg.deck_counts.keys()
	kinds.sort()
	for k in kinds:
		for i in int(cfg.deck_counts[k]):
			deck.append(String(k))
	_shuffle(deck, rng)
	s.draw_pile = deck
	s.rng_state = int(rng.state)
	_spawn_wave(s, cfg, [])
	_start_turn(s, cfg)
	return s


## A fight from a plain seed (the view's Restart / New seed and the tests use this).
static func fight_from_seed(cfg: ProtoConfig, seed: int) -> ProtoState:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	return new_fight(cfg, rng)


static func _roll_wave(cfg: ProtoConfig, rng: RandomNumberGenerator) -> Array:
	var sectors: Array = []
	for i in cfg.sectors:
		sectors.append(i)
	_shuffle(sectors, rng)
	var picked: Array = sectors.slice(0, mini(cfg.wave_size, cfg.sectors))
	picked.sort()
	var steps: Array = []
	for attempt in 50:
		steps.clear()
		var lands: Dictionary = {}
		var ok := true
		for sec in picked:
			var st: int = cfg.drone_steps[rng.randi_range(0, cfg.drone_steps.size() - 1)]
			steps.append(st)
			var dest := posmod(int(sec) + st, cfg.sectors)
			if lands.has(dest):
				ok = false
			lands[dest] = true
		if ok or not cfg.distinct_landing_sectors:
			break
		if attempt == 49:
			steps.fill(0)
	var wave: Array = []
	for i in picked.size():
		wave.append({"sector": int(picked[i]), "step": int(steps[i])})
	return wave


static func _shuffle(arr: Array, rng: RandomNumberGenerator) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t: Variant = arr[i]
		arr[i] = arr[j]
		arr[j] = t


static func _no_braces(cfg: ProtoConfig) -> Array:
	var b: Array = []
	b.resize(cfg.sectors)
	b.fill(false)
	return b


# ------------------------------------------------------------------------------------------------ geometry
## The letter a drone is shown and named by for the whole fight (A, B, C... by its id; wraps after 26).
static func drone_label(id: int) -> String:
	return char(65 + posmod(id, 26))


## The sector slice `slice` faces.
static func slice_sector(s: ProtoState, cfg: ProtoConfig, slice: int) -> int:
	return posmod(slice + s.rotation, cfg.sectors)


## The slice facing sector `sector`.
static func facing_slice(s: ProtoState, cfg: ProtoConfig, sector: int) -> int:
	return posmod(sector - s.rotation, cfg.sectors)


## True when slice `slice` blocks a landing (a SHIELD, or braced).
static func blocks(s: ProtoState, cfg: ProtoConfig, slice: int) -> bool:
	return cfg.tower_layout[slice] == SHIELD or bool(s.braced[slice])


## The enemy a gun facing `sector` hits: INNER before OUTER, then the lowest id ({} = none).
static func nearest_in_sector(s: ProtoState, sector: int) -> Dictionary:
	var best: Dictionary = {}
	for e in s.enemies:
		if int(e.sector) != sector:
			continue
		if best.is_empty() or int(e.ring) < int(best.ring) or (int(e.ring) == int(best.ring) and int(e.id) < int(best.id)):
			best = e
	return best


## The first enemy (lowest id) on `ring` at `sector` other than `except_id` ({} = none).
static func occupant(s: ProtoState, ring: int, sector: int, except_id: int) -> Dictionary:
	for e in s.enemies:
		if int(e.ring) == ring and int(e.sector) == sector and int(e.id) != except_id:
			return e
	return {}


# ------------------------------------------------------------------------------------------------ cards
## Energy the next tower step costs now: 0 while free steps remain this turn, else `extra_turn_cost`.
static func turn_cost(s: ProtoState, cfg: ProtoConfig) -> int:
	return 0 if s.turns_made < cfg.free_turns else cfg.extra_turn_cost


## Turns the tower one slice (+1 clockwise): the first step of a turn is free, each further one costs energy. Undo takes
## it back like a card. Returns "" or why not.
static func turn_tower(s: ProtoState, cfg: ProtoConfig, dir: int) -> String:
	if s.outcome != "":
		return "The fight is over"
	if absi(dir) != 1:
		return "Turn one slice at a time"
	var cost := turn_cost(s, cfg)
	if cost > s.energy:
		return "Turning again costs %d energy (you have %d)" % [cost, s.energy]
	s.undo_stack.append(s.copy(false))
	s.energy -= cost
	s.turns_made += 1
	s.rotation = posmod(s.rotation + dir, cfg.sectors)
	return ""


## Why drone `id` is not a target of card `kind` ("" = it is). Shove takes INNER drones only.
static func why_not_target(s: ProtoState, kind: String, id: int) -> String:
	var e := s.enemy(id)
	if e.is_empty():
		return "No such drone"
	if kind == "shove" and int(e.ring) != ProtoState.INNER:
		return "Shove moves INNER drones only"
	return ""


## Every target card `kind` may take now, as target dictionaries ({enemy} zap, {enemy, dir} shove, {slice} brace), in
## a fixed order.
static func targets_for(s: ProtoState, cfg: ProtoConfig, kind: String) -> Array:
	var out: Array = []
	match kind:
		"zap":
			for e in s.enemies:
				out.append({"enemy": int(e.id)})
		"shove":
			for e in s.enemies:
				if why_not_target(s, kind, int(e.id)) != "":
					continue
				out.append({"enemy": int(e.id), "dir": -1})
				out.append({"enemy": int(e.id), "dir": 1})
		"brace":
			for i in cfg.sectors:
				out.append({"slice": i})
	return out


## Why card `hand_index` cannot be played now ("" = it can).
static func why_not(s: ProtoState, cfg: ProtoConfig, hand_index: int) -> String:
	if s.outcome != "":
		return "The fight is over"
	if hand_index < 0 or hand_index >= s.hand.size():
		return "No such card"
	var kind: String = s.hand[hand_index]
	if cfg.cost_of(kind) > s.energy:
		return "Needs %d energy (you have %d)" % [cfg.cost_of(kind), s.energy]
	if targets_for(s, cfg, kind).is_empty():
		return "No enemy to target"
	return ""


## Every legal play: [{hand_index, kind, target}]; one hand index per card kind (two copies play the same).
static func legal_plays(s: ProtoState, cfg: ProtoConfig) -> Array:
	var out: Array = []
	var seen: Dictionary = {}
	for i in s.hand.size():
		var kind: String = s.hand[i]
		if seen.has(kind) or why_not(s, cfg, i) != "":
			continue
		seen[kind] = true
		for t in targets_for(s, cfg, kind):
			out.append({"hand_index": i, "kind": kind, "target": t})
	return out


## Plays card `hand_index` at `target`. Returns "" on success, else why it did not play (nothing changes then).
static func play(s: ProtoState, cfg: ProtoConfig, hand_index: int, target: Dictionary) -> String:
	var why := why_not(s, cfg, hand_index)
	if why != "":
		return why
	var kind: String = s.hand[hand_index]
	if not _target_ok(s, cfg, kind, target):
		return "Not a target for this card"
	s.undo_stack.append(s.copy(false))
	s.energy -= cfg.cost_of(kind)
	s.hand.remove_at(hand_index)
	s.discard.append(kind)
	match kind:
		"zap":
			_damage(s, int(target.enemy), cfg.zap_damage)
		"shove":
			_shove(s, cfg, int(target.enemy), int(target.dir))
		"brace":
			s.braced[int(target.slice)] = true
	return ""


## The first hand index holding card `kind` (-1 = none).
static func hand_index_of(s: ProtoState, kind: String) -> int:
	return s.hand.find(kind)


static func _target_ok(s: ProtoState, cfg: ProtoConfig, kind: String, target: Dictionary) -> bool:
	for t in targets_for(s, cfg, kind):
		if t == target:
			return true
	return false


static func _damage(s: ProtoState, id: int, amount: int) -> bool:
	var e := s.enemy(id)
	if e.is_empty():
		return false
	e.hp = int(e.hp) - amount
	if int(e.hp) <= 0:
		s.enemies.erase(e)
		return true
	return false


static func _shove(s: ProtoState, cfg: ProtoConfig, id: int, dir: int) -> void:
	var e := s.enemy(id)
	var dest := posmod(int(e.sector) + dir, cfg.sectors)
	var other := occupant(s, int(e.ring), dest, id)
	if other.is_empty():
		e.sector = dest
		return
	var other_id := int(other.id)
	_damage(s, id, cfg.shove_bump_damage)
	_damage(s, other_id, cfg.shove_bump_damage)


## Takes back the last card played this turn. False when there is none.
static func undo(s: ProtoState) -> bool:
	if s.undo_stack.is_empty():
		return false
	var snap: ProtoState = s.undo_stack.pop_back()
	var keep: Array = s.undo_stack
	_assign(s, snap)
	s.undo_stack = keep
	return true


static func _assign(s: ProtoState, from: ProtoState) -> void:
	var c := from.copy(false)
	s.seed = c.seed
	s.hp = c.hp
	s.rotation = c.rotation
	s.enemies = c.enemies
	s.next_id = c.next_id
	s.braced = c.braced
	s.energy = c.energy
	s.turns_made = c.turns_made
	s.hand = c.hand
	s.draw_pile = c.draw_pile
	s.discard = c.discard
	s.turn = c.turn
	s.waves = c.waves
	s.next_wave = c.next_wave
	s.rng_state = c.rng_state
	s.outcome = c.outcome


# ------------------------------------------------------------------------------------------------ END TURN
## What END TURN would do now, without doing it: `end_turn` on a copy.
static func preview(s: ProtoState, cfg: ProtoConfig) -> Array:
	return end_turn(s.copy(false), cfg)


## Resolves END TURN on `s` and returns its steps in order:
## {type:"fire", slice, sector, enemy, ring, damage, kill}, {type:"land", enemy, sector, slice, blocked, cost},
## {type:"step", enemy, from, to, step}, {type:"wait", enemy, from, to, step} (OUTER drone whose INNER sector is held), {type:"spawn", enemy, sector, step}, and last
## {type:"summary", hp_lost, hp, outcome, inner_left}.
static func end_turn(s: ProtoState, cfg: ProtoConfig, phases: Variant = null) -> Array:
	var ev: Array = []
	if s.outcome != "":
		return ev
	# 1. Guns fire.
	for slice in cfg.sectors:
		if cfg.tower_layout[slice] != GUN:
			continue
		var sector := slice_sector(s, cfg, slice)
		var t := nearest_in_sector(s, sector)
		if t.is_empty():
			continue
		var id := int(t.id)
		var ring := int(t.ring)
		var kill := _damage(s, id, cfg.gun_damage)
		ev.append({"type": "fire", "slice": slice, "sector": sector, "enemy": id, "ring": ring,
				"damage": cfg.gun_damage, "kill": kill})
	_snap(phases, "fire", s)
	# 2. INNER lands: each INNER drone hits the slice it faces. With `persist_drones` it STAYS on INNER (it leaves only
	# when killed); without, it is gone after it lands.
	var lost := 0
	for e in s.enemies.duplicate():
		if int(e.ring) != ProtoState.INNER:
			continue
		var slice := facing_slice(s, cfg, int(e.sector))
		var blocked := blocks(s, cfg, slice)
		var cost := cfg.shield_chip if blocked else cfg.drone_hit
		lost += cost
		ev.append({"type": "land", "enemy": int(e.id), "sector": int(e.sector), "slice": slice, "blocked": blocked,
				"cost": cost, "stays": cfg.persist_drones})
		if not cfg.persist_drones:
			s.enemies.erase(e)
	s.hp -= lost
	_snap(phases, "land", s)
	if s.hp <= 0:
		s.outcome = "lost"
		ev.append({"type": "summary", "hp_lost": lost, "hp": s.hp, "outcome": s.outcome, "inner_left": inner_count(s)})
		return ev
	# 3. OUTER steps in (lowest id first). With `one_per_inner` a drone whose target INNER sector is held waits on OUTER.
	for e in s.enemies:
		if int(e.ring) != ProtoState.OUTER:
			continue
		var from := int(e.sector)
		var to := posmod(from + int(e.step), cfg.sectors)
		if cfg.one_per_inner and not occupant(s, ProtoState.INNER, to, int(e.id)).is_empty():
			ev.append({"type": "wait", "enemy": int(e.id), "from": from, "to": to, "step": int(e.step)})
			continue
		e.ring = ProtoState.INNER
		e.sector = to
		ev.append({"type": "step", "enemy": int(e.id), "from": from, "to": to, "step": int(e.step)})
		e.step = 0
	_snap(phases, "step", s)
	# 4. The next wave.
	_spawn_wave(s, cfg, ev)
	_snap(phases, "spawn", s)
	# Clean up and start the next turn.
	s.discard.append_array(s.hand)
	s.hand.clear()
	s.braced = _no_braces(cfg)
	s.undo_stack.clear()
	if s.enemies.is_empty() and s.next_wave >= s.waves.size():
		s.outcome = "won"
	else:
		s.turn += 1
		_start_turn(s, cfg)
	ev.append({"type": "summary", "hp_lost": lost, "hp": s.hp, "outcome": s.outcome, "inner_left": inner_count(s)})
	return ev


## Drones standing on INNER (the ones that carry over to the next turn).
static func inner_count(s: ProtoState) -> int:
	var n := 0
	for e in s.enemies:
		if int(e.ring) == ProtoState.INNER:
			n += 1
	return n


## Appends {phase, state} (a copy of `s` after that END TURN step) to `phases`; the view plays END TURN back from them.
static func _snap(phases: Variant, phase: String, s: ProtoState) -> void:
	if phases == null:
		return
	(phases as Array).append({"phase": phase, "state": s.copy(false)})


## The next wave's drones ({sector, step}), which appear on OUTER at this END TURN ([] = no wave left).
static func incoming(s: ProtoState) -> Array:
	return s.waves[s.next_wave] if s.next_wave < s.waves.size() else []


static func _spawn_wave(s: ProtoState, cfg: ProtoConfig, ev: Array) -> void:
	if s.next_wave >= s.waves.size():
		return
	for d in s.waves[s.next_wave]:
		var id := s.next_id
		s.next_id += 1
		s.enemies.append({"id": id, "ring": ProtoState.OUTER, "sector": int(d.sector), "hp": cfg.drone_hp, "step": int(d.step)})
		ev.append({"type": "spawn", "enemy": id, "sector": int(d.sector), "step": int(d.step)})
	s.next_wave += 1


static func _start_turn(s: ProtoState, cfg: ProtoConfig) -> void:
	s.energy = cfg.energy_per_turn
	s.turns_made = 0
	var rng := RandomNumberGenerator.new()
	rng.seed = 0
	rng.state = s.rng_state
	while s.hand.size() < cfg.hand_size:
		if s.draw_pile.is_empty():
			if s.discard.is_empty():
				break
			s.draw_pile = s.discard.duplicate()
			s.discard.clear()
			_shuffle(s.draw_pile, rng)
		s.hand.append(s.draw_pile.pop_back())
	s.rng_state = int(rng.state)


## HP the END TURN would cost now (the big number in the tower).
static func hp_lost_now(s: ProtoState, cfg: ProtoConfig) -> int:
	var ev := preview(s, cfg)
	return int(ev.back().hp_lost) if not ev.is_empty() else 0
