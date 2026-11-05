class_name ProtoHybridRules
extends RefCounted
## Rules of hybrid prototype P4 (docs/design/proto/HYBRID_PROTO.md): P2's slice and buff cards on P3's lane board. Pure
## and deterministic: every random roll comes from the RandomNumberGenerator passed to new_fight (the reshuffles from
## the state's own rng_state).
## The board: lanes (rows) to the right of our wheel, one socket per lane; columns 1..N of distance. Enemies walk one
## column left per END TURN; one reaching the wheel hits the socket of its lane. A slice works for `slice_life` END
## TURNs, then goes. The wheel turns one step a turn for free (every slice moves one lane).

## Rotation directions (a step down moves every slice to the lane below, wrapping).
const DOWN := 1
const UP := -1


# ------------------------------------------------------------------------------------------------ a new fight
## A new fight: waves and the first shuffle from `rng`; the opening waves stand on the board and the first hand is drawn.
static func new_fight(cfg: ProtoHybridConfig, rng: RandomNumberGenerator) -> ProtoHybridState:
	var s := ProtoHybridState.new()
	s.hp = cfg.start_hp
	s.sockets = empty_sockets(cfg)
	s.waves = _roll_waves(cfg, rng)
	for kind in _sorted_keys(cfg.deck_counts):
		for i in int(cfg.deck_counts[kind]):
			s.draw_pile.append(kind)
	_shuffle(s.draw_pile, rng)
	s.rng_state = int(rng.randi())
	# The opening waves: wave i on column first_col + i, up to the last column.
	while s.next_wave < s.waves.size() and cfg.first_col + s.next_wave <= cfg.columns:
		_place_wave(s, cfg, s.next_wave, cfg.first_col + s.next_wave, [])
		s.next_wave += 1
	_start_turn(s, cfg)
	_opening_guns(s, cfg)
	return s


## A fight from a plain seed (the view's Restart / New seed and the tests use this).
static func fight_from_seed(cfg: ProtoHybridConfig, seed: int) -> ProtoHybridState:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var s := new_fight(cfg, rng)
	s.seed = seed
	return s


## Every lane's socket empty; the wheel's own socket numbers start equal to the lanes.
static func empty_sockets(cfg: ProtoHybridConfig) -> Array:
	var out: Array = []
	for i in cfg.lanes:
		out.append({"kind": "", "hp": 0, "life": 0, "wid": i})
	return out


## The first hand holds at least `opening_guns` GUN cards when the deck has them: the last non-GUN card in hand trades
## places with the next GUN of the draw pile (no card made or lost).
static func _opening_guns(s: ProtoHybridState, cfg: ProtoHybridConfig) -> void:
	for n in cfg.opening_guns:
		if s.hand.count("gun") > n:
			continue
		var hi := -1
		for i in range(s.hand.size() - 1, -1, -1):
			if String(s.hand[i]) != "gun":
				hi = i
				break
		var di := s.draw_pile.rfind("gun")
		if hi < 0 or di < 0:
			return
		var t: Variant = s.hand[hi]
		s.hand[hi] = s.draw_pile[di]
		s.draw_pile[di] = t


## The waves of a fight: wave w holds wave_sizes[w] enemies on distinct lanes; from special_from_wave on, up to
## special_per_wave of them roll their kind by kind_weights (the rest are the base kind).
static func _roll_waves(cfg: ProtoHybridConfig, rng: RandomNumberGenerator) -> Array:
	var out: Array = []
	var kinds := _sorted_keys(cfg.kind_weights)
	var total := 0
	for k in kinds:
		total += int(cfg.kind_weights[k])
	for w in cfg.wave_sizes.size():
		var lanes: Array = range(cfg.lanes)
		_shuffle(lanes, rng)
		var n := mini(int(cfg.wave_sizes[w]), cfg.lanes)
		var wave: Array = []
		var specials := 0
		for i in n:
			var kind := cfg.base_kind
			if w >= cfg.special_from_wave and specials < cfg.special_per_wave and total > 0:
				var r := rng.randi_range(0, total - 1)
				for k in kinds:
					r -= int(cfg.kind_weights[k])
					if r < 0:
						kind = String(k)
						break
				if kind != cfg.base_kind:
					specials += 1
			wave.append({"lane": int(lanes[i]), "kind": kind})
		wave.sort_custom(func(a, b): return int(a.lane) < int(b.lane))
		out.append(wave)
	return out


## Puts wave `w`'s enemies on column `col` (spawn events appended to `ev`).
static func _place_wave(s: ProtoHybridState, cfg: ProtoHybridConfig, w: int, col: int, ev: Array) -> void:
	for d in s.waves[w]:
		var t := cfg.enemy_type(String(d.kind))
		var e := {"id": s.next_id, "lane": int(d.lane), "col": col, "hp": int(t.hp), "kind": String(d.kind)}
		s.next_id += 1
		s.enemies.append(e)
		ev.append({"type": "spawn", "enemy": int(e.id), "lane": int(e.lane), "col": col, "kind": String(d.kind)})


## Fisher-Yates shuffle of `arr` from `rng`.
static func _shuffle(arr: Array, rng: RandomNumberGenerator) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t: Variant = arr[i]
		arr[i] = arr[j]
		arr[j] = t


static func _sorted_keys(d: Dictionary) -> Array:
	var k: Array = d.keys()
	k.sort()
	return k


# ------------------------------------------------------------------------------------------------ reading the board
## The letter an enemy is shown and named by for the whole fight (A, B, C... by id; AA, AB... after 26).
static func enemy_label(id: int) -> String:
	if id < 0:
		return "?"
	if id < 26:
		return char(65 + id)
	return char(65 + (id / 26 - 1) % 26) + char(65 + id % 26)


## The nearest live enemy of lane `lane` (lowest column, then lowest id; {} = none).
static func front_enemy(s: ProtoHybridState, lane: int) -> Dictionary:
	var best: Dictionary = {}
	for e in s.enemies:
		if int(e.lane) != lane or int(e.hp) <= 0:
			continue
		if best.is_empty() or int(e.col) < int(best.col) or (int(e.col) == int(best.col) and int(e.id) < int(best.id)):
			best = e
	return best


## The next wave's enemies ({lane, kind}), which enter at the last column at this END TURN ([] = no wave left).
static func incoming(s: ProtoHybridState) -> Array:
	return s.waves[s.next_wave] if s.next_wave < s.waves.size() else []


## The lanes buff `b` ({kind, lane}) covers: `area` lanes from its lane down (wrapping), every lane for area 0, [] for a
## buff with no board target.
static func buff_lanes(cfg: ProtoHybridConfig, b: Dictionary) -> Array:
	var area := cfg.area_of(String(b.kind))
	if area < 0:
		return []
	if area == 0:
		return range(cfg.lanes)
	var out: Array = []
	for i in mini(area, cfg.lanes):
		out.append(posmod(int(b.lane) + i, cfg.lanes))
	return out


## The lane a MIRROR played on lane `lane` copies into (the opposite socket).
static func mirror_lane(cfg: ProtoHybridConfig, lane: int) -> int:
	return posmod(lane + cfg.lanes / 2, cfg.lanes)


## What this turn's buffs do at END TURN, per lane, on the board as it stands (the view draws it; END TURN applies the
## same): [{kind (the slice standing at END TURN, after the mirrors), amp (multiplier), bonus (HP added for this END
## TURN), extend (lifetime added), amps, hardens, extends (cards covering it), mirror_from (the lane a MIRROR copies into
## this one, -1 = none)}].
static func buff_effects(s: ProtoHybridState, cfg: ProtoHybridConfig) -> Array:
	var kinds: Array = []
	var from: Array = []
	for i in cfg.lanes:
		kinds.append(String(s.sockets[i].kind))
		from.append(-1)
	for b in s.buffs:
		if String(b.kind) == "mirror":
			var src := int(b.lane)
			var dst := mirror_lane(cfg, src)
			if String(s.sockets[src].kind) != "":
				kinds[dst] = String(s.sockets[src].kind)
				from[dst] = src
	var out: Array = []
	for i in cfg.lanes:
		out.append({"kind": kinds[i], "amp": 1, "bonus": 0, "extend": 0, "amps": 0, "hardens": 0, "extends": 0,
				"mirror_from": from[i]})
	for b in s.buffs:
		var k := String(b.kind)
		for i in buff_lanes(cfg, b):
			var fx: Dictionary = out[i]
			match k:
				"amp":
					fx.amps = int(fx.amps) + 1
				"harden":
					fx.hardens = int(fx.hardens) + 1
				"extend":
					fx.extends = int(fx.extends) + 1
	for i in cfg.lanes:
		var fx: Dictionary = out[i]
		var kind := String(fx.kind)
		if kind == "":
			continue
		for n in int(fx.amps):
			fx.amp = int(fx.amp) * cfg.amp_mult
		var hp := cfg.hp_of(kind) if int(fx.mirror_from) >= 0 else int(s.sockets[i].hp)
		var hard := hp + cfg.harden_hp * int(fx.hardens)
		# HARDEN first, then AMP multiplies a blocker's HP (a shooter's AMP goes to its damage).
		fx.bonus = hard - hp if ProtoHybridConfig.SHOOTERS.has(kind) else hard * int(fx.amp) - hp
		# A MIRROR copy and a DECOY go after this END TURN whatever EXTEND says.
		var lasts := int(fx.mirror_from) < 0 and kind != "decoy"
		fx.extend = cfg.extend_life * int(fx.extends) if lasts else 0
	return out


## The damage a slice deals per shot this END TURN, with `fx` its buff_effects entry.
static func shot_damage(cfg: ProtoHybridConfig, fx: Dictionary) -> int:
	if not ProtoHybridConfig.SHOOTERS.has(String(fx.kind)):
		return 0
	return cfg.gun_damage * int(fx.amp)


## The lanes the slice of kind `kind` in lane `lane` shoots into: a GUN its own lane, a SWEEP the two lanes beside it
## (the one above first); [] for any other slice.
static func shot_lanes(cfg: ProtoHybridConfig, kind: String, lane: int) -> Array:
	match kind:
		"gun":
			return [lane]
		"sweep":
			return [posmod(lane - 1, cfg.lanes), posmod(lane + 1, cfg.lanes)]
	return []


## Why card `hand_index` cannot be played now ("" = it can, on some target).
static func why_not(s: ProtoHybridState, cfg: ProtoHybridConfig, hand_index: int) -> String:
	if s.outcome != "":
		return "The fight is over"
	if hand_index < 0 or hand_index >= s.hand.size():
		return "No such card"
	var kind := String(s.hand[hand_index])
	if cfg.cost_of(kind) > s.energy:
		return "Not enough energy"
	return ""


## Every legal target of card `kind` now: a lane for a slice (a filled socket is replaced) and for AMP / EXTEND /
## MIRROR (the lane the area starts at); [-1] for HARDEN, CHARGE and DRAW (no pick).
static func targets_for(cfg: ProtoHybridConfig, kind: String) -> Array:
	if cfg.is_buff(kind) and cfg.area_of(kind) <= 0:
		return [-1]
	return range(cfg.lanes)


## Every legal play: [{hand_index, kind, target}]; one hand index per card kind (two copies play the same).
static func legal_plays(s: ProtoHybridState, cfg: ProtoHybridConfig) -> Array:
	var out: Array = []
	if s.outcome != "":
		return out
	var seen: Dictionary = {}
	for i in s.hand.size():
		var kind := String(s.hand[i])
		if seen.has(kind) or cfg.cost_of(kind) > s.energy:
			continue
		seen[kind] = true
		for t in targets_for(cfg, kind):
			out.append({"hand_index": i, "kind": kind, "target": int(t)})
	return out


## The first hand index holding card `kind` (-1 = none).
static func hand_index_of(s: ProtoHybridState, kind: String) -> int:
	return s.hand.find(kind)


# ------------------------------------------------------------------------------------------------ actions
## Plays card `hand_index` on `target`: a slice installs into the socket facing lane `target` (a slice already there is
## replaced by a fresh one, with a full lifetime); a buff is recorded for END TURN on the area that starts at lane
## `target` (-1 for one with no pick); CHARGE gives energy and DRAW draws at once (a draw can't be undone). Returns ""
## on success, else why not (nothing changes then).
static func play(s: ProtoHybridState, cfg: ProtoHybridConfig, hand_index: int, target: int) -> String:
	var why := why_not(s, cfg, hand_index)
	if why != "":
		return why
	var kind := String(s.hand[hand_index])
	if not targets_for(cfg, kind).has(target):
		return "Not a target for %s" % kind.to_upper()
	s.undo_stack.append(s.copy(false))
	s.energy -= cfg.cost_of(kind)
	s.hand.remove_at(hand_index)
	s.discard.append(kind)
	_unkeep(s, kind)
	match kind:
		"charge":
			s.energy += cfg.charge_energy
		"draw":
			_draw_cards(s, cfg.draw_cards)
			s.undo_stack.clear()
		"amp", "extend", "harden", "mirror":
			s.buffs.append({"kind": kind, "lane": target})
		_:
			var k: Dictionary = s.sockets[target]
			k.kind = kind
			k.hp = cfg.hp_of(kind)
			k.life = 1 if kind == "decoy" else cfg.slice_life
			k.erase("copy")
	return ""


## Why the wheel cannot turn one step `dir` (DOWN / UP) now ("" = it can).
static func why_not_rotate(s: ProtoHybridState, cfg: ProtoHybridConfig, dir: int) -> String:
	if s.outcome != "":
		return "The fight is over"
	var to := s.rot + dir
	if absi(to) > cfg.lanes / 2:
		return "Half a turn is the most in one turn"
	if step_cost(s, cfg, dir) > s.energy:
		return "Not enough energy to turn the wheel"
	return ""


## Energy one more wheel step `dir` costs now (negative = a refund; 0 = free).
static func step_cost(s: ProtoHybridState, cfg: ProtoHybridConfig, dir: int) -> int:
	return cfg.rotation_cost(s.rot + dir) - cfg.rotation_cost(s.rot)


## Turns the wheel one step `dir`: DOWN moves every slice to the lane below (the bottom one to the top), UP the other
## way; a slice keeps its HP and lifetime. The first free_rotations net steps a turn are free, each one past them costs
## rotate_cost energy; a step back toward where the wheel stood at the start of the turn refunds. Buffs stay on their
## lanes. "" on success, else why not.
static func rotate(s: ProtoHybridState, cfg: ProtoHybridConfig, dir: int) -> String:
	var why := why_not_rotate(s, cfg, dir)
	if why != "":
		return why
	s.undo_stack.append(s.copy(false))
	s.energy -= step_cost(s, cfg, dir)
	s.rot += dir
	turn_sockets(s, dir)
	return ""


## Moves every socket one lane `dir` (wrapping), with no cost (rotate's board half).
static func turn_sockets(s: ProtoHybridState, dir: int) -> void:
	var n := s.sockets.size()
	var out: Array = []
	out.resize(n)
	for l in n:
		out[posmod(l + dir, n)] = s.sockets[l]
	s.sockets = out


## Takes back the last action of this turn (a card, a wheel step or a keep mark). False when there is none.
static func undo(s: ProtoHybridState) -> bool:
	if s.undo_stack.is_empty():
		return false
	var prev: ProtoHybridState = s.undo_stack.pop_back()
	var stack := s.undo_stack
	_assign(s, prev)
	s.undo_stack = stack
	return true


static func _assign(s: ProtoHybridState, from: ProtoHybridState) -> void:
	s.seed = from.seed
	s.hp = from.hp
	s.sockets = from.sockets.duplicate(true)
	s.enemies = from.enemies.duplicate(true)
	s.next_id = from.next_id
	s.energy = from.energy
	s.hand = from.hand.duplicate()
	s.draw_pile = from.draw_pile.duplicate()
	s.discard = from.discard.duplicate()
	s.buffs = from.buffs.duplicate(true)
	s.keep = from.keep.duplicate()
	s.swaps = from.swaps
	s.turn = from.turn
	s.waves = from.waves
	s.next_wave = from.next_wave
	s.rng_state = from.rng_state
	s.outcome = from.outcome
	s.rot = from.rot


# ------------------------------------------------------------------------------------------------ consistency
## Why the consistency move on hand card `hand_index` cannot be made now ("" = it can).
static func why_not_consistency(s: ProtoHybridState, cfg: ProtoHybridConfig, hand_index: int) -> String:
	if s.outcome != "":
		return "The fight is over"
	match cfg.consistency:
		"swap":
			if s.swaps >= cfg.swaps_per_turn:
				return "Swapped already this turn"
			if cfg.swap_cost > s.energy:
				return "A swap needs %d energy" % cfg.swap_cost
			if s.draw_pile.is_empty() and s.discard.is_empty():
				return "No card left to draw"
		"keep":
			pass
		_:
			return "No such move in this fight"
	if hand_index < 0 or hand_index >= s.hand.size():
		return "No such card"
	return ""


## SWAP: discards hand card `hand_index` and draws one (swap_cost energy; swaps_per_turn a turn). A draw can't be taken
## back: the undo stack is cleared (the cards played before it stay played). "" on success, else why not.
static func swap(s: ProtoHybridState, cfg: ProtoHybridConfig, hand_index: int) -> String:
	if cfg.consistency != "swap":
		return "No swap in this fight"
	var why := why_not_consistency(s, cfg, hand_index)
	if why != "":
		return why
	s.energy -= cfg.swap_cost
	var kind: String = s.hand[hand_index]
	s.hand.remove_at(hand_index)
	s.discard.append(kind)
	_unkeep(s, kind)
	_draw_cards(s, 1)
	s.swaps += 1
	s.undo_stack.clear()
	return ""


## KEEP: marks hand card `hand_index` (its kind) to stay in hand for next turn, or unmarks it when its kind is marked.
## With keep_cards marked already, the oldest mark moves to this card. Undo takes it back like a card.
static func toggle_keep(s: ProtoHybridState, cfg: ProtoHybridConfig, hand_index: int) -> String:
	if cfg.consistency != "keep":
		return "No keep in this fight"
	var why := why_not_consistency(s, cfg, hand_index)
	if why != "":
		return why
	var kind: String = s.hand[hand_index]
	s.undo_stack.append(s.copy(false))
	if s.keep.has(kind):
		s.keep.erase(kind)
		return ""
	if s.keep.size() >= maxi(cfg.keep_cards, 1):
		s.keep.remove_at(0)
	s.keep.append(kind)
	return ""


## Every consistency move open now: [{do: "swap" | "keep", hand_index, kind}] (one per card kind in hand).
static func consistency_moves(s: ProtoHybridState, cfg: ProtoHybridConfig) -> Array:
	var out: Array = []
	if cfg.consistency != "swap" and cfg.consistency != "keep":
		return out
	var seen: Dictionary = {}
	for i in s.hand.size():
		var kind: String = s.hand[i]
		if seen.has(kind) or why_not_consistency(s, cfg, i) != "":
			continue
		seen[kind] = true
		out.append({"do": cfg.consistency, "hand_index": i, "kind": kind})
	return out


## Makes consistency move `m` (of consistency_moves). "" on success, else why not.
static func apply_consistency(s: ProtoHybridState, cfg: ProtoHybridConfig, m: Dictionary) -> String:
	match String(m.do):
		"swap":
			return swap(s, cfg, int(m.hand_index))
		"keep":
			return toggle_keep(s, cfg, int(m.hand_index))
	return "Unknown move"


## A card of `kind` left the hand: drop a keep mark it no longer backs.
static func _unkeep(s: ProtoHybridState, kind: String) -> void:
	if s.keep.count(kind) > s.hand.count(kind):
		s.keep.erase(kind)


## The cards that stay in hand at this END TURN (the keep marks the hand still backs), in mark order.
static func kept_cards(s: ProtoHybridState) -> Array:
	var out: Array = []
	var left := s.hand.duplicate()
	for k in s.keep:
		if left.has(k):
			left.erase(k)
			out.append(k)
	return out


# ------------------------------------------------------------------------------------------------ END TURN
## What END TURN would do now, without doing it: `end_turn` on a copy.
static func preview(s: ProtoHybridState, cfg: ProtoHybridConfig) -> Array:
	return end_turn(s.copy(false), cfg)


## HP the END TURN would cost now.
static func hp_lost_now(s: ProtoHybridState, cfg: ProtoHybridConfig) -> int:
	return int(preview(s, cfg).back().hp_lost)


## Resolves END TURN on `s` and returns its steps in order:
## {type:"mirror", from, lane, kind} (a MIRROR's copy stands in the opposite lane this END TURN),
## {type:"buff", lane, kind, amp, bonus, extend, damage} (what this turn's buffs do to a slice),
## {type:"fire", lane (the shooter's), at_lane, enemy, col, damage, kill, kind} (each GUN / SWEEP shot, top lane first),
## {type:"push", lane, enemy, from_col, to_col} (a REPEL sends its lane's front enemy back; none on the last column),
## {type:"hit", enemy, lane, kind ("" = empty socket), slice_hp (before, with this END TURN's buff HP), damage,
## destroyed, absorbed, cost} (each enemy on column 1, by id: it reaches the wheel and is spent),
## {type:"expire", lane, kind} (a slice whose lifetime ran out, a DECOY, a copy: after the hits),
## {type:"step", enemy, from_lane, from_col, to_lane, to_col}, {type:"spawn", enemy, lane, col, kind}, and last
## {type:"summary", hp_lost, hp, outcome}.
static func end_turn(s: ProtoHybridState, cfg: ProtoHybridConfig) -> Array:
	var ev: Array = []
	if s.outcome != "":
		ev.append({"type": "summary", "hp_lost": 0, "hp": s.hp, "outcome": s.outcome})
		return ev
	var hp0 := s.hp
	# 0. This turn's buffs act on the slices standing now (MIRROR copies first; then AMP, HARDEN, EXTEND).
	var fxs := buff_effects(s, cfg)
	for l in cfg.lanes:
		var fx: Dictionary = fxs[l]
		if int(fx.mirror_from) >= 0:
			var src_kind := String(fx.kind)
			s.sockets[l] = {"kind": src_kind, "hp": cfg.hp_of(src_kind), "life": 1, "wid": int(s.sockets[l].wid),
					"copy": true}
			ev.append({"type": "mirror", "from": int(fx.mirror_from), "lane": l, "kind": src_kind})
		var slot: Dictionary = s.sockets[l]
		if String(slot.kind) == "":
			continue
		slot.bonus = int(fx.bonus)
		if int(fx.extend) > 0:
			slot.life = int(slot.life) + int(fx.extend)
		if int(fx.amps) + int(fx.hardens) + int(fx.extends) > 0:
			ev.append({"type": "buff", "lane": l, "kind": String(slot.kind), "amp": int(fx.amp), "bonus": int(fx.bonus),
					"extend": int(fx.extend), "damage": shot_damage(cfg, fx)})
	# 1. Shooters fire, top lane first: a GUN at its lane's nearest enemy (every enemy of the lane with gun_fires_all),
	# a SWEEP at the nearest enemy of each lane beside it.
	for l in cfg.lanes:
		var kind := String(s.sockets[l].kind)
		var dmg := shot_damage(cfg, fxs[l])
		for at in shot_lanes(cfg, kind, l):
			var targets: Array = []
			if kind == "gun" and cfg.gun_fires_all:
				targets = s.enemies.filter(func(x): return int(x.lane) == int(at) and int(x.hp) > 0)
				targets.sort_custom(func(a, b): return int(a.col) < int(b.col) or (int(a.col) == int(b.col)
						and int(a.id) < int(b.id)))
			else:
				var f := front_enemy(s, int(at))
				if not f.is_empty():
					targets = [f]
			for e in targets:
				e.hp = int(e.hp) - dmg
				ev.append({"type": "fire", "lane": l, "at_lane": int(at), "enemy": int(e.id), "col": int(e.col),
						"damage": dmg, "kill": int(e.hp) <= 0, "kind": kind})
	s.enemies = s.enemies.filter(func(x): return int(x.hp) > 0)
	# 1b. A REPEL pushes its lane's front enemy back repel_columns (capped at the last column).
	for l in cfg.lanes:
		if String(s.sockets[l].kind) != "repel":
			continue
		var e := front_enemy(s, l)
		# An enemy on the last column can't go further back: nothing to push.
		if e.is_empty() or int(e.col) >= cfg.columns:
			continue
		var fc := int(e.col)
		e.col = mini(fc + cfg.repel_columns, cfg.columns)
		ev.append({"type": "push", "lane": l, "enemy": int(e.id), "from_col": fc, "to_col": int(e.col)})
	# 2. Enemies on column 1 reach the wheel and hit the socket of their lane, by id; each is spent by its hit.
	var spent: Dictionary = {}
	for e in s.enemies:
		if int(e.col) > 1:
			continue
		var slot: Dictionary = s.sockets[int(e.lane)]
		var kind := String(slot.kind)
		var bonus := int(slot.get("bonus", 0))
		var hit := {"type": "hit", "enemy": int(e.id), "lane": int(e.lane), "kind": kind,
				"slice_hp": int(slot.hp) + bonus, "damage": 0, "destroyed": false, "absorbed": false, "cost": 0}
		if kind == "":
			hit.cost = int(cfg.enemy_type(String(e.kind)).hit)
			s.hp -= int(hit.cost)
		elif kind == "decoy":
			# A DECOY absorbs every hit this END TURN; its HP never drops (it goes after the hits).
			hit.absorbed = true
		else:
			# This END TURN's buff HP (HARDEN, an AMP'd blocker) is taken first.
			hit.damage = mini(cfg.slice_hit, int(slot.hp) + bonus)
			var from_bonus := mini(cfg.slice_hit, bonus)
			slot.bonus = bonus - from_bonus
			slot.hp = int(slot.hp) - (cfg.slice_hit - from_bonus)
			if int(slot.hp) <= 0:
				hit.destroyed = true
				_free(s, int(e.lane))
		spent[int(e.id)] = true
		ev.append(hit)
	s.enemies = s.enemies.filter(func(x): return not spent.has(int(x.id)))
	# 2b. Slices age by one END TURN; one with no life left goes (a DECOY and a MIRROR copy always go now).
	for l in cfg.lanes:
		var slot: Dictionary = s.sockets[l]
		slot.erase("bonus")
		if String(slot.kind) == "":
			continue
		slot.life = int(slot.life) - 1
		if int(slot.life) <= 0 or String(slot.kind) == "decoy" or bool(slot.get("copy", false)):
			ev.append({"type": "expire", "lane": l, "kind": String(slot.kind)})
			_free(s, l)
	# 3. The rest step one column left (a drifting kind also moves its drift in lanes, down, wrapping).
	for e in s.enemies:
		var fl := int(e.lane)
		var fc := int(e.col)
		e.col = fc - 1
		e.lane = posmod(fl + int(cfg.enemy_type(String(e.kind)).get("drift", 0)), cfg.lanes)
		ev.append({"type": "step", "enemy": int(e.id), "from_lane": fl, "from_col": fc, "to_lane": int(e.lane),
				"to_col": int(e.col)})
	# 4. The next wave enters at the last column.
	if s.next_wave < s.waves.size():
		_place_wave(s, cfg, s.next_wave, cfg.columns, ev)
		s.next_wave += 1
	if s.hp <= 0:
		s.outcome = "lost"
	elif s.enemies.is_empty() and s.next_wave >= s.waves.size():
		s.outcome = "won"
	ev.append({"type": "summary", "hp_lost": hp0 - s.hp, "hp": s.hp, "outcome": s.outcome})
	if s.outcome == "":
		s.turn += 1
		_start_turn(s, cfg)
	return ev


## Empties the socket of lane `lane` (it keeps its wheel number).
static func _free(s: ProtoHybridState, lane: int) -> void:
	s.sockets[lane] = {"kind": "", "hp": 0, "life": 0, "wid": int(s.sockets[lane].wid)}


static func _start_turn(s: ProtoHybridState, cfg: ProtoHybridConfig) -> void:
	var stay := kept_cards(s)
	for k in stay:
		s.hand.erase(k)
	s.discard.append_array(s.hand)
	s.hand = stay
	s.keep = []
	_draw_cards(s, cfg.hand_size - s.hand.size())
	s.energy = cfg.energy_per_turn
	s.rot = 0
	s.swaps = 0
	s.buffs = []
	s.undo_stack = []


## Draws `n` cards (the discard is reshuffled into an empty deck from the state's own rng_state; it is sorted first,
## so the order cards were played in never changes later draws).
static func _draw_cards(s: ProtoHybridState, n: int) -> void:
	for i in n:
		if s.draw_pile.is_empty():
			if s.discard.is_empty():
				return
			s.draw_pile = s.discard
			s.draw_pile.sort()
			s.discard = []
			var rng := RandomNumberGenerator.new()
			rng.seed = s.rng_state
			_shuffle(s.draw_pile, rng)
			s.rng_state = int(rng.randi())
		s.hand.append(s.draw_pile.pop_back())


## Where each enemy will stand after this END TURN: id -> {lane, col} (only the ones still on the board then; read off
## the preview, so it is this END TURN's result).
static func next_positions(s: ProtoHybridState, cfg: ProtoHybridConfig) -> Dictionary:
	var out: Dictionary = {}
	for e in preview(s, cfg):
		if String(e.type) == "step":
			out[int(e.enemy)] = {"lane": int(e.to_lane), "col": int(e.to_col)}
	return out
