class_name ProtoLaneWheelRules
extends RefCounted
## Rules of lane wheel prototype P3 (docs/design/proto/LANEWHEEL_PROTO.md). Pure and deterministic: every random roll
## comes from the RandomNumberGenerator passed to new_fight (the reshuffles from the state's own rng_state).
## The board: lanes (rows) to the right of our wheel, one socket of the wheel per lane; columns 1..N of distance.
## Enemies walk one column left per END TURN; one reaching the wheel hits the socket of its lane.

## Rotation directions (a step down moves every slice to the lane below, wrapping).
const DOWN := 1
const UP := -1


# ------------------------------------------------------------------------------------------------ a new fight
## A new fight: waves and the first shuffle from `rng`; the opening waves stand on the board and the first hand is drawn.
static func new_fight(cfg: ProtoLaneWheelConfig, rng: RandomNumberGenerator) -> ProtoLaneWheelState:
	var s := ProtoLaneWheelState.new()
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
	return s


## A fight from a plain seed (the view's Restart / New seed and the tests use this).
static func fight_from_seed(cfg: ProtoLaneWheelConfig, seed: int) -> ProtoLaneWheelState:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var s := new_fight(cfg, rng)
	s.seed = seed
	return s


## Every lane's socket empty; the wheel's own socket numbers start equal to the lanes.
static func empty_sockets(cfg: ProtoLaneWheelConfig) -> Array:
	var out: Array = []
	for i in cfg.lanes:
		out.append({"kind": "", "hp": 0, "wid": i})
	return out


## The waves of a fight: wave w holds wave_sizes[w] enemies on distinct lanes; from special_from_wave on, up to
## special_per_wave of them roll their kind by kind_weights (the rest are the base kind).
static func _roll_waves(cfg: ProtoLaneWheelConfig, rng: RandomNumberGenerator) -> Array:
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
static func _place_wave(s: ProtoLaneWheelState, cfg: ProtoLaneWheelConfig, w: int, col: int, ev: Array) -> void:
	for d in s.waves[w]:
		var t := cfg.enemy_type(String(d.kind))
		var e := {"id": s.next_id, "lane": int(d.lane), "col": col, "hp": int(t.hp), "kind": String(d.kind)}
		s.next_id += 1
		s.enemies.append(e)
		ev.append({"type": "spawn", "enemy": int(e.id), "lane": int(e.lane), "col": col, "kind": String(d.kind)})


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


## The enemy a GUN in lane `lane` shoots: the nearest one (lowest column, then lowest id; {} = none).
static func front_enemy(s: ProtoLaneWheelState, lane: int) -> Dictionary:
	var best: Dictionary = {}
	for e in s.enemies:
		if int(e.lane) != lane or int(e.hp) <= 0:
			continue
		if best.is_empty() or int(e.col) < int(best.col) or (int(e.col) == int(best.col) and int(e.id) < int(best.id)):
			best = e
	return best


## The next wave's enemies ({lane, kind}), which enter at the last column at this END TURN ([] = no wave left).
static func incoming(s: ProtoLaneWheelState) -> Array:
	return s.waves[s.next_wave] if s.next_wave < s.waves.size() else []


## Why card `hand_index` cannot be played now ("" = it can, on some target).
static func why_not(s: ProtoLaneWheelState, cfg: ProtoLaneWheelConfig, hand_index: int) -> String:
	if s.outcome != "":
		return "The fight is over"
	if hand_index < 0 or hand_index >= s.hand.size():
		return "No such card"
	var kind := String(s.hand[hand_index])
	if cfg.cost_of(kind) > s.energy:
		return "Not enough energy"
	if targets_for(s, cfg, kind).is_empty():
		return "Nothing to play it on"
	return ""


## Every legal target of card `kind` now: lanes for a slice (any lane; a filled socket is replaced) and for PUSH (a lane
## whose front enemy can go back), columns 1..N for SHIFT (a column holding an enemy).
static func targets_for(s: ProtoLaneWheelState, cfg: ProtoLaneWheelConfig, kind: String) -> Array:
	var out: Array = []
	match kind:
		"push":
			for l in cfg.lanes:
				var e := front_enemy(s, l)
				if not e.is_empty() and int(e.col) < cfg.columns:
					out.append(l)
		"shift":
			for c in range(1, cfg.columns + 1):
				if s.enemies.any(func(e): return int(e.col) == c):
					out.append(c)
		_:
			out = range(cfg.lanes)
	return out


## Every legal play: [{hand_index, kind, target}]; one hand index per card kind (two copies play the same).
static func legal_plays(s: ProtoLaneWheelState, cfg: ProtoLaneWheelConfig) -> Array:
	var out: Array = []
	if s.outcome != "":
		return out
	var seen: Dictionary = {}
	for i in s.hand.size():
		var kind := String(s.hand[i])
		if seen.has(kind) or cfg.cost_of(kind) > s.energy:
			continue
		seen[kind] = true
		for t in targets_for(s, cfg, kind):
			out.append({"hand_index": i, "kind": kind, "target": int(t)})
	return out


## The first hand index holding card `kind` (-1 = none).
static func hand_index_of(s: ProtoLaneWheelState, kind: String) -> int:
	return s.hand.find(kind)


# ------------------------------------------------------------------------------------------------ actions
## Plays card `hand_index` on `target`: a slice installs into the socket facing lane `target` (a slice already there is
## replaced by a fresh one); PUSH sends lane `target`'s front enemy back push_columns columns; SHIFT moves every enemy
## of column `target` shift_lanes lanes down (wrapping). Returns "" on success, else why not (nothing changes then).
static func play(s: ProtoLaneWheelState, cfg: ProtoLaneWheelConfig, hand_index: int, target: int) -> String:
	var why := why_not(s, cfg, hand_index)
	if why != "":
		return why
	var kind := String(s.hand[hand_index])
	if not targets_for(s, cfg, kind).has(target):
		return "Not a target for %s" % kind.to_upper()
	s.undo_stack.append(s.copy(false))
	s.energy -= cfg.cost_of(kind)
	s.hand.remove_at(hand_index)
	s.discard.append(kind)
	match kind:
		"push":
			var e := front_enemy(s, target)
			e.col = mini(int(e.col) + cfg.push_columns, cfg.columns)
		"shift":
			for e in s.enemies:
				if int(e.col) == target:
					e.lane = posmod(int(e.lane) + cfg.shift_lanes, cfg.lanes)
		_:
			var k: Dictionary = s.sockets[target]
			k.kind = kind
			k.hp = cfg.hp_of(kind)
	return ""


## Why the wheel cannot turn one step `dir` (DOWN / UP) now ("" = it can).
static func why_not_rotate(s: ProtoLaneWheelState, cfg: ProtoLaneWheelConfig, dir: int) -> String:
	if s.outcome != "":
		return "The fight is over"
	var to := s.rot + dir
	if absi(to) > cfg.lanes / 2:
		return "Half a turn is the most in one turn"
	if cfg.rotation_cost(to) - cfg.rotation_cost(s.rot) > s.energy:
		return "Not enough energy to turn the wheel"
	return ""


## Turns the wheel one step `dir`: DOWN moves every slice to the lane below (the bottom one to the top), UP the other
## way. The first free_rotations net steps a turn are free, each one past them costs rotate_cost energy; a step back
## toward where the wheel stood at the start of the turn refunds. "" on success, else why not.
static func rotate(s: ProtoLaneWheelState, cfg: ProtoLaneWheelConfig, dir: int) -> String:
	var why := why_not_rotate(s, cfg, dir)
	if why != "":
		return why
	s.undo_stack.append(s.copy(false))
	s.energy -= cfg.rotation_cost(s.rot + dir) - cfg.rotation_cost(s.rot)
	s.rot += dir
	turn_sockets(s, dir)
	return ""


## Moves every socket one lane `dir` (wrapping), with no cost (rotate's board half).
static func turn_sockets(s: ProtoLaneWheelState, dir: int) -> void:
	var n := s.sockets.size()
	var out: Array = []
	out.resize(n)
	for l in n:
		out[posmod(l + dir, n)] = s.sockets[l]
	s.sockets = out


## Takes back the last action of this turn (a card or a wheel step). False when there is none.
static func undo(s: ProtoLaneWheelState) -> bool:
	if s.undo_stack.is_empty():
		return false
	var prev: ProtoLaneWheelState = s.undo_stack.pop_back()
	var stack := s.undo_stack
	_assign(s, prev)
	s.undo_stack = stack
	return true


static func _assign(s: ProtoLaneWheelState, from: ProtoLaneWheelState) -> void:
	s.seed = from.seed
	s.hp = from.hp
	s.sockets = from.sockets.duplicate(true)
	s.enemies = from.enemies.duplicate(true)
	s.next_id = from.next_id
	s.energy = from.energy
	s.hand = from.hand.duplicate()
	s.draw_pile = from.draw_pile.duplicate()
	s.discard = from.discard.duplicate()
	s.turn = from.turn
	s.waves = from.waves
	s.next_wave = from.next_wave
	s.rng_state = from.rng_state
	s.outcome = from.outcome
	s.rot = from.rot


# ------------------------------------------------------------------------------------------------ END TURN
## What END TURN would do now, without doing it: `end_turn` on a copy.
static func preview(s: ProtoLaneWheelState, cfg: ProtoLaneWheelConfig) -> Array:
	return end_turn(s.copy(false), cfg)


## HP the END TURN would cost now.
static func hp_lost_now(s: ProtoLaneWheelState, cfg: ProtoLaneWheelConfig) -> int:
	return int(preview(s, cfg).back().hp_lost)


## Resolves END TURN on `s` and returns its steps in order:
## {type:"fire", lane, enemy, col, damage, kill} (each GUN, top lane first, at its lane's front enemy),
## {type:"hit", enemy, lane, kind ("" = empty socket), slice_hp (before), destroyed, cost} (each enemy on column 1, by
## id: it reaches the wheel and is spent), {type:"step", enemy, from_lane, from_col, to_lane, to_col},
## {type:"spawn", enemy, lane, col, kind}, and last {type:"summary", hp_lost, hp, outcome}.
static func end_turn(s: ProtoLaneWheelState, cfg: ProtoLaneWheelConfig) -> Array:
	var ev: Array = []
	if s.outcome != "":
		ev.append({"type": "summary", "hp_lost": 0, "hp": s.hp, "outcome": s.outcome})
		return ev
	var hp0 := s.hp
	# 1. Guns fire, top lane first, each at its lane's front enemy.
	for l in cfg.lanes:
		if String(s.sockets[l].kind) != "gun":
			continue
		var e := front_enemy(s, l)
		if e.is_empty():
			continue
		e.hp = int(e.hp) - cfg.gun_damage
		ev.append({"type": "fire", "lane": l, "enemy": int(e.id), "col": int(e.col), "damage": cfg.gun_damage,
				"kill": int(e.hp) <= 0})
	s.enemies = s.enemies.filter(func(x): return int(x.hp) > 0)
	# 2. Enemies on column 1 reach the wheel and hit the socket of their lane (a slice loses 1 HP, an empty socket costs
	# the enemy's hit in HP); each is spent by its hit.
	var spent: Dictionary = {}
	for e in s.enemies:
		if int(e.col) > 1:
			continue
		var k: Dictionary = s.sockets[int(e.lane)]
		var hit := {"type": "hit", "enemy": int(e.id), "lane": int(e.lane), "kind": String(k.kind),
				"slice_hp": int(k.hp), "destroyed": false, "cost": 0}
		if String(k.kind) == "":
			hit.cost = int(cfg.enemy_type(String(e.kind)).hit)
			s.hp -= int(hit.cost)
		else:
			k.hp = int(k.hp) - 1
			if int(k.hp) <= 0:
				hit.destroyed = true
				k.kind = ""
				k.hp = 0
		spent[int(e.id)] = true
		ev.append(hit)
	s.enemies = s.enemies.filter(func(x): return not spent.has(int(x.id)))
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


static func _start_turn(s: ProtoLaneWheelState, cfg: ProtoLaneWheelConfig) -> void:
	s.discard.append_array(s.hand)
	s.hand = []
	_draw_floored(s, cfg)
	s.energy = cfg.energy_per_turn
	s.rot = 0
	s.undo_stack = []


## Draws the turn's hand with the hand floor (min_slice_cards): while the hand holds fewer slice cards than the floor,
## its last ability swaps places with the next slice card of the draw pile (else the newest one in the discard). No
## card is lost; the floor holds as long as the deck has that many slice cards outside the hand.
static func _draw_floored(s: ProtoLaneWheelState, cfg: ProtoLaneWheelConfig) -> void:
	_draw_cards(s, cfg.hand_size)
	if cfg.min_slice_cards <= 0:
		return
	for guard in cfg.hand_size:
		var slices := s.hand.filter(func(x): return not cfg.is_ability(String(x))).size()
		if slices >= cfg.min_slice_cards:
			return
		var hi := -1
		for i in range(s.hand.size() - 1, -1, -1):
			if cfg.is_ability(String(s.hand[i])):
				hi = i
				break
		var swapped := false
		for pile in [s.draw_pile, s.discard]:
			for j in range((pile as Array).size() - 1, -1, -1):
				if not cfg.is_ability(String(pile[j])):
					var t: Variant = pile[j]
					pile[j] = s.hand[hi]
					s.hand[hi] = t
					swapped = true
					break
			if swapped:
				break
		if not swapped:
			return


## Draws `n` cards (the discard is reshuffled into an empty deck from the state's own rng_state).
static func _draw_cards(s: ProtoLaneWheelState, n: int) -> void:
	for i in n:
		if s.draw_pile.is_empty():
			if s.discard.is_empty():
				return
			s.draw_pile = s.discard
			s.discard = []
			var rng := RandomNumberGenerator.new()
			rng.seed = s.rng_state
			_shuffle(s.draw_pile, rng)
			s.rng_state = int(rng.randi())
		s.hand.append(s.draw_pile.pop_back())


## Where each enemy will stand after this END TURN: id -> {lane, col} (only the ones still on the board then; read off
## the preview, so it is this END TURN's result).
static func next_positions(s: ProtoLaneWheelState, cfg: ProtoLaneWheelConfig) -> Dictionary:
	var out: Dictionary = {}
	for e in preview(s, cfg):
		if String(e.type) == "step":
			out[int(e.enemy)] = {"lane": int(e.to_lane), "col": int(e.to_col)}
	return out
