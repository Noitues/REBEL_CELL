class_name ProtoSliceRules
extends RefCounted
## Rules of slice prototype P2 (docs/design/proto/SLICE_PROTO.md): pure and deterministic. The tower starts with six
## EMPTY sockets; each card is a slice (GUN or SHIELD) you install into one socket; the tower never rotates, so socket i
## always faces sector i. Randomness comes only from the RandomNumberGenerator given to `new_fight` (waves and the first
## shuffle) and from the state's own `rng_state` (reshuffles), so a copy resolves exactly like the original. The board's
## preview is `preview`, which is `end_turn` run on a copy.
##
## Readings the sketch leaves open (logged in DECISIONS.md, PROTO2):
## - A played card goes to the discard like any card; the slice on the tower is a board piece, not the card.
## - Installing on a filled socket replaces the slice there with a fresh one (full HP), whatever kind it was.
## - Two drones hitting one socket in one END TURN hit in id order: if the first destroys the slice, the second hits the
##   empty socket and costs HP (the excess of one hit never carries; a second hit is a hit of its own).
## - A gun fires before the drones hit, so a gun facing a drone it kills is never hit by it.
##
## Buff cards (PROTO2e, DECISIONS.md PROTO2e): a buff installs nothing; it is recorded with the arc it picked and acts at
## END TURN, before the guns fire, on the slices standing in that arc then, so the order of a turn's cards never matters.
## AMP and HARDEN last this END TURN; EXTEND's lifetime stays with the slice. CHARGE and DRAW act at once (no target).
##
## Deck consistency (PROTO2g, config `consistency`): SWAP (discard a hand card, draw one), REDRAW (the whole hand, once a
## fight) or KEEP (mark a card to stay in hand for next turn). A swap, a redraw and a DRAW can't be undone (the drawn
## cards are seen): they clear the undo stack.

## Slice cards (they install a slice): GUN and SHIELD, and the candidate slices SWEEP (shoots the two sectors beside
## it), REPEL (pushes the INNER drones of its sector back to OUTER) and DECOY (PROTO2g: absorbs every hit on its socket
## this END TURN, then goes).
const SLICE_KINDS: Array[String] = ["gun", "shield", "sweep", "repel", "decoy"]
## Buff cards: AMP, EXTEND, HARDEN, and the candidates MIRROR (copies a slice to the opposite socket), CHARGE (+energy)
## and DRAW (+cards).
const BUFF_KINDS: Array[String] = ["amp", "extend", "harden", "mirror", "charge", "draw"]
## Every card kind (the solver's play counts).
const KINDS: Array[String] = ["gun", "shield", "sweep", "repel", "decoy", "amp", "extend", "harden", "mirror", "charge",
		"draw"]
## Slices whose effect is a shot (AMP multiplies their damage); every other slice is a blocker (AMP multiplies its HP).
const SHOOTERS: Array[String] = ["gun", "sweep"]


# ------------------------------------------------------------------------------------------------ setup
## A new fight: waves and the first shuffle from `rng`; wave 1 stands on OUTER and the first hand is drawn.
static func new_fight(cfg: ProtoSliceConfig, rng: RandomNumberGenerator) -> ProtoSliceState:
	var s := ProtoSliceState.new()
	s.seed = int(rng.seed)
	s.hp = cfg.start_hp
	s.sockets = empty_sockets(cfg)
	var lanes: Array = _roll_lanes(cfg, rng, [])
	for w in cfg.wave_count:
		if cfg.lane_count > 0 and cfg.lane_shift_every > 0 and w > 0 and w % cfg.lane_shift_every == 0:
			lanes = _roll_lanes(cfg, rng, lanes)
		s.lanes.append(lanes.duplicate())
		s.waves.append(_roll_wave(cfg, rng, lanes, w))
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
	_opening_guns(s, cfg)
	return s


## The first hand holds at least `opening_guns` GUN cards when the deck has them: the last non-GUN card in hand trades
## places with the next GUN in the draw pile (deterministic; no card made or lost).
static func _opening_guns(s: ProtoSliceState, cfg: ProtoSliceConfig) -> void:
	while s.hand.count("gun") < cfg.opening_guns:
		var g := s.draw_pile.rfind("gun")
		var h := -1
		for i in range(s.hand.size() - 1, -1, -1):
			if String(s.hand[i]) != "gun":
				h = i
				break
		if g < 0 or h < 0:
			return
		s.draw_pile[g] = s.hand[h]
		s.hand[h] = "gun"


## A fight from a plain seed (the view's Restart / New seed and the tests use this).
static func fight_from_seed(cfg: ProtoSliceConfig, seed: int) -> ProtoSliceState:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	return new_fight(cfg, rng)


## Six empty sockets.
static func empty_sockets(cfg: ProtoSliceConfig) -> Array:
	var out: Array = []
	for i in cfg.sectors:
		out.append(empty_slot())
	return out


## One empty socket.
static func empty_slot() -> Dictionary:
	return {"kind": "", "hp": 0, "life": 0}


## The sectors waves may use (sorted; [] = every sector, lanes off). With `prev` given, `lane_shift` of its lanes are
## swapped for sectors outside it, so the waves keep opening new sectors.
static func _roll_lanes(cfg: ProtoSliceConfig, rng: RandomNumberGenerator, prev: Array) -> Array:
	if cfg.lane_count <= 0 or cfg.lane_count >= cfg.sectors:
		return []
	var out: Array = []
	if prev.is_empty():
		var all: Array = []
		for i in cfg.sectors:
			all.append(i)
		_shuffle(all, rng)
		out = all.slice(0, cfg.lane_count)
	else:
		var keep: Array = prev.duplicate()
		_shuffle(keep, rng)
		keep = keep.slice(0, maxi(prev.size() - cfg.lane_shift, 0))
		var free: Array = []
		for i in cfg.sectors:
			if not prev.has(i):
				free.append(i)
		_shuffle(free, rng)
		out = keep + free.slice(0, mini(cfg.lane_count - keep.size(), free.size()))
	out.sort()
	return out


static func _roll_wave(cfg: ProtoSliceConfig, rng: RandomNumberGenerator, lanes: Array = [], w: int = 0) -> Array:
	var sectors: Array = []
	if lanes.is_empty():
		for i in cfg.sectors:
			sectors.append(i)
	else:
		sectors = lanes.duplicate()
	_shuffle(sectors, rng)
	var picked: Array = sectors.slice(0, mini(cfg.wave_size, sectors.size()))
	# More drones than lanes: the extra drones double up on lanes (two drones in one sector).
	if not lanes.is_empty() and cfg.wave_size > sectors.size():
		var extra: Array = sectors.duplicate()
		_shuffle(extra, rng)
		picked.append_array(extra.slice(0, mini(cfg.wave_size - sectors.size(), extra.size())))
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
		if ok or not cfg.distinct_landing_sectors or picked.size() > sectors.size():
			break
		if attempt == 49:
			steps.fill(0)
	var wave: Array = []
	for i in picked.size():
		wave.append({"sector": int(picked[i]), "step": int(steps[i]), "kind": ProtoSliceConfig.BASE_DRONE})
	# Other drone kinds (only when the fight has them, so a fight without them rolls exactly as before).
	if not cfg.wave_mix.is_empty() and w >= cfg.mix_first_wave:
		var order: Array = []
		for i in wave.size():
			order.append(i)
		_shuffle(order, rng)
		var kinds: Array = cfg.wave_mix.keys()
		kinds.sort()
		var at := 0
		for k in kinds:
			for n in int(cfg.wave_mix[k]):
				if at < order.size():
					wave[order[at]].kind = String(k)
					at += 1
	return wave


static func _shuffle(arr: Array, rng: RandomNumberGenerator) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t: Variant = arr[i]
		arr[i] = arr[j]
		arr[j] = t


# ------------------------------------------------------------------------------------------------ geometry
## The name a drone is shown by for the whole fight, unique (PROTO2g tester: letters repeated after Z): A..Z by its id,
## then A2..Z2, A3...
static func drone_label(id: int) -> String:
	var n := maxi(id, 0)
	return char(65 + n % 26) + ("" if n < 26 else str(n / 26 + 1))


## The kind of drone `e` (ProtoSliceConfig.BASE_DRONE when it has none).
static func drone_kind(e: Dictionary) -> String:
	return String(e.get("kind", ProtoSliceConfig.BASE_DRONE))


## The enemy a gun facing `sector` hits: INNER before OUTER, then the lowest id ({} = none).
static func nearest_in_sector(s: ProtoSliceState, sector: int) -> Dictionary:
	var best: Dictionary = {}
	for e in s.enemies:
		if int(e.sector) != sector:
			continue
		if best.is_empty() or int(e.ring) < int(best.ring) or (int(e.ring) == int(best.ring) and int(e.id) < int(best.id)):
			best = e
	return best


## The drones a GUN in socket `sector` shoots this END TURN, in shot order: every drone in its sector (INNER first, then
## OUTER, then id) when `gun_fires_all`, else only the nearest one.
static func gun_targets(s: ProtoSliceState, cfg: ProtoSliceConfig, sector: int) -> Array:
	if not cfg.gun_fires_all:
		var n := nearest_in_sector(s, sector)
		return [] if n.is_empty() else [n]
	var out: Array = []
	for e in s.enemies:
		if int(e.sector) == sector:
			out.append(e)
	out.sort_custom(func(a, b): return int(a.ring) < int(b.ring) or (int(a.ring) == int(b.ring) and int(a.id) < int(b.id)))
	return out


## The drones the slice in socket `sock` shoots this END TURN, in shot order: a GUN its own sector (gun_targets), a SWEEP
## every drone in the two sectors beside it (counter-clockwise side first); nothing for any other slice.
static func shot_targets(s: ProtoSliceState, cfg: ProtoSliceConfig, sock: int) -> Array:
	var kind := String(s.sockets[sock].kind)
	if kind == "gun":
		return gun_targets(s, cfg, sock)
	if kind != "sweep":
		return []
	var out: Array = []
	for side in [-1, 1]:
		var sec := posmod(sock + side, cfg.sectors)
		var t: Array = []
		for e in s.enemies:
			if int(e.sector) == sec:
				t.append(e)
		t.sort_custom(func(a, b): return int(a.ring) < int(b.ring) or (int(a.ring) == int(b.ring) and int(a.id) < int(b.id)))
		out.append_array(t)
	return out


## The sockets buff `b` ({kind, socket}) covers: `area` sockets clockwise from its socket, or every socket for area 0
## ([] for a buff with no board target).
static func buff_sockets(cfg: ProtoSliceConfig, b: Dictionary) -> Array:
	var area := cfg.area_of(String(b.kind))
	var out: Array = []
	if area < 0:
		return out
	if area == 0:
		for i in cfg.sectors:
			out.append(i)
		return out
	for k in mini(area, cfg.sectors):
		out.append(posmod(int(b.socket) + k, cfg.sectors))
	return out


## What this turn's buffs do at END TURN, per socket, on the board as it stands (the view draws it; END TURN applies the
## same): [{kind, amp (effect multiplier: 1 = none), plus (AMP's added effect), bonus (HP added for this END TURN),
## extend (lifetime added), amps, hardens, extends (cards covering it)}], plus "mirror_from" (the socket a MIRROR copies
## into this one, -1 = none). The slice kind is the one standing at END TURN (after the mirrors).
static func buff_effects(s: ProtoSliceState, cfg: ProtoSliceConfig) -> Array:
	var kinds: Array = []
	var from: Array = []
	for i in cfg.sectors:
		kinds.append(String(s.sockets[i].kind))
		from.append(-1)
	for b in s.buffs:
		if String(b.kind) == "mirror":
			var src := int(b.socket)
			var dst := posmod(src + cfg.sectors / 2, cfg.sectors)
			if String(s.sockets[src].kind) != "":
				kinds[dst] = String(s.sockets[src].kind)
				from[dst] = src
	var out: Array = []
	for i in cfg.sectors:
		out.append({"kind": kinds[i], "amp": 1, "plus": 0, "bonus": 0, "extend": 0, "amps": 0, "hardens": 0,
				"extends": 0, "mirror_from": from[i]})
	for b in s.buffs:
		var k := String(b.kind)
		for i in buff_sockets(cfg, b):
			var fx: Dictionary = out[i]
			match k:
				"amp":
					fx.amps = int(fx.amps) + 1
				"harden":
					fx.hardens = int(fx.hardens) + 1
				"extend":
					fx.extends = int(fx.extends) + 1
	for i in cfg.sectors:
		var fx: Dictionary = out[i]
		var kind := String(fx.kind)
		if kind == "":
			continue
		for n in int(fx.amps):
			fx.amp = int(fx.amp) * cfg.amp_mult
			fx.plus = int(fx.plus) * cfg.amp_mult + cfg.amp_plus
		var hp := cfg.hp_of(kind) if int(fx.mirror_from) >= 0 else int(s.sockets[i].hp)
		var hard := hp + cfg.harden_hp * int(fx.hardens)
		# HARDEN first, then AMP multiplies a blocker's HP (a shooter's AMP goes to its damage).
		fx.bonus = hard - hp if SHOOTERS.has(kind) else hard * int(fx.amp) + int(fx.plus) - hp
		var life := cfg.life_of(kind) if int(fx.mirror_from) >= 0 else int(s.sockets[i].get("life", 0))
		fx.extend = cfg.extend_life * int(fx.extends) if life > 0 else 0
	return out


## The damage the slice in socket `sock` deals per shot this END TURN, with `fx` its buff_effects entry.
static func shot_damage(cfg: ProtoSliceConfig, fx: Dictionary) -> int:
	if not SHOOTERS.has(String(fx.kind)):
		return cfg.gun_damage
	return cfg.gun_damage * int(fx.amp) + int(fx.plus)


## True when a slice of `kind` absorbs every hit this END TURN and then goes (PROTO2g DECOY, config decoy_absorbs_all).
static func absorbs_all(cfg: ProtoSliceConfig, kind: String) -> bool:
	return kind == "decoy" and cfg.decoy_absorbs_all


# ------------------------------------------------------------------------------------------------ cards
## Why card `hand_index` cannot be played now ("" = it can).
static func why_not(s: ProtoSliceState, cfg: ProtoSliceConfig, hand_index: int) -> String:
	if s.outcome != "":
		return "The fight is over"
	if hand_index < 0 or hand_index >= s.hand.size():
		return "No such card"
	var kind: String = s.hand[hand_index]
	if cfg.cost_of(kind) > s.energy:
		return "Needs %d energy (you have %d)" % [cfg.cost_of(kind), s.energy]
	return ""


## Every socket a card may be installed into: all of them (a filled one is replaced), or only the empty ones when
## `replace_allowed` is off (lever LOCK). With `kind` a buff: every socket for an arc (the arc's first socket), [-1] for
## a buff with no pick (HARDEN covers every socket; CHARGE / DRAW have no board target).
static func targets_for(s: ProtoSliceState, cfg: ProtoSliceConfig, kind: String = "") -> Array:
	var out: Array = []
	if kind != "" and cfg.is_buff(kind):
		if cfg.area_of(kind) <= 0:
			return [-1]
		for i in cfg.sectors:
			out.append(i)
		return out
	for i in cfg.sectors:
		if can_target(s, cfg, i):
			out.append(i)
	return out


## True when a card may go into socket `socket` now (it exists, and it is empty unless replacing is allowed).
static func can_target(s: ProtoSliceState, cfg: ProtoSliceConfig, socket: int) -> bool:
	if socket < 0 or socket >= cfg.sectors:
		return false
	return cfg.replace_allowed or String(s.sockets[socket].kind) == ""


## Every legal play: [{hand_index, kind, socket}]; one hand index per card kind (two copies play the same).
static func legal_plays(s: ProtoSliceState, cfg: ProtoSliceConfig) -> Array:
	var out: Array = []
	var seen: Dictionary = {}
	for i in s.hand.size():
		var kind: String = s.hand[i]
		if seen.has(kind) or why_not(s, cfg, i) != "":
			continue
		seen[kind] = true
		for sock in targets_for(s, cfg, kind):
			out.append({"hand_index": i, "kind": kind, "socket": sock})
	return out


## Plays card `hand_index` on socket `socket`: a slice card installs into it (a slice already there is replaced); a buff
## card is recorded for END TURN with the arc that starts at `socket` (a buff with no pick takes any socket, or -1);
## CHARGE / DRAW act at once. Returns "" on success, else why it did not play (nothing changes then).
static func install(s: ProtoSliceState, cfg: ProtoSliceConfig, hand_index: int, socket: int) -> String:
	var why := why_not(s, cfg, hand_index)
	if why != "":
		return why
	var bkind: String = s.hand[hand_index]
	if cfg.is_buff(bkind):
		var area := cfg.area_of(bkind)
		if area > 0 and (socket < 0 or socket >= cfg.sectors):
			return "Pick a socket: the area starts there"
		s.undo_stack.append(s.copy(false))
		s.energy -= cfg.cost_of(bkind)
		s.hand.remove_at(hand_index)
		s.discard.append(bkind)
		_unkeep(s, bkind)
		match bkind:
			"charge":
				s.energy += cfg.charge_energy
			"draw":
				_draw_cards(s, cfg.draw_cards)
				# PROTO2g: a draw can't be taken back (the cards are seen); the cards before it stay played.
				s.undo_stack.clear()
			_:
				s.buffs.append({"kind": bkind, "socket": socket if area > 0 else -1})
		return ""
	if socket < 0 or socket >= cfg.sectors:
		return "No such socket"
	if not can_target(s, cfg, socket):
		return "Socket %d is taken (a slice can't be replaced)" % socket
	var kind: String = s.hand[hand_index]
	s.undo_stack.append(s.copy(false))
	s.energy -= cfg.cost_of(kind)
	s.hand.remove_at(hand_index)
	_unkeep(s, kind)
	if cfg.slice_holds_card:
		_free_slot(s, cfg, socket)
	else:
		s.discard.append(kind)
	s.sockets[socket] = {"kind": kind, "hp": cfg.hp_of(kind), "life": cfg.life_of(kind)}
	return ""


## Empties socket `socket`; with `slice_holds_card` the slice's card goes to the discard.
static func _free_slot(s: ProtoSliceState, cfg: ProtoSliceConfig, socket: int) -> void:
	var kind := String(s.sockets[socket].kind)
	if cfg.slice_holds_card and kind != "" and not bool(s.sockets[socket].get("copy", false)):
		s.discard.append(kind)
	s.sockets[socket] = empty_slot()


## The first hand index holding card `kind` (-1 = none).
static func hand_index_of(s: ProtoSliceState, kind: String) -> int:
	return s.hand.find(kind)


static func _damage(s: ProtoSliceState, id: int, amount: int) -> bool:
	var e := s.enemy(id)
	if e.is_empty():
		return false
	e.hp = int(e.hp) - amount
	if int(e.hp) <= 0:
		s.enemies.erase(e)
		return true
	return false


## Takes back the last card played this turn. False when there is none.
static func undo(s: ProtoSliceState) -> bool:
	if s.undo_stack.is_empty():
		return false
	var snap: ProtoSliceState = s.undo_stack.pop_back()
	var keep: Array = s.undo_stack
	_assign(s, snap)
	s.undo_stack = keep
	return true


static func _assign(s: ProtoSliceState, from: ProtoSliceState) -> void:
	var c := from.copy(false)
	s.seed = c.seed
	s.hp = c.hp
	s.sockets = c.sockets
	s.enemies = c.enemies
	s.next_id = c.next_id
	s.energy = c.energy
	s.hand = c.hand
	s.draw_pile = c.draw_pile
	s.discard = c.discard
	s.turn = c.turn
	s.waves = c.waves
	s.lanes = c.lanes
	s.next_wave = c.next_wave
	s.rng_state = c.rng_state
	s.outcome = c.outcome
	s.buffs = c.buffs
	s.swaps = c.swaps
	s.redraws = c.redraws
	s.keep = c.keep


# ------------------------------------------------------------------------------------------------ consistency (PROTO2g)
## Why the consistency move on hand card `hand_index` cannot be made now ("" = it can). `hand_index` -1 asks about the
## move itself (a redraw takes no card; for swap / keep: is the move open at all).
static func why_not_consistency(s: ProtoSliceState, cfg: ProtoSliceConfig, hand_index: int = -1) -> String:
	if s.outcome != "":
		return "The fight is over"
	match cfg.consistency:
		"swap":
			if cfg.swaps_per_turn > 0 and s.swaps >= cfg.swaps_per_turn:
				return "Swapped already this turn" if cfg.swaps_per_turn == 1 else "No swaps left this turn"
			if cfg.swap_cost > s.energy:
				return "A swap needs %d energy (you have %d)" % [cfg.swap_cost, s.energy]
		"redraw":
			if s.redraws >= cfg.redraws_per_fight:
				return "The hand was redrawn already this fight"
			if s.hand.is_empty():
				return "No cards in hand"
			return ""
		"keep":
			pass
		_:
			return "No such move in this fight"
	if hand_index == -1:
		return "" if not s.hand.is_empty() else "No cards in hand"
	if hand_index < 0 or hand_index >= s.hand.size():
		return "No such card"
	return ""


## SWAP: discards hand card `hand_index` and draws one (cost swap_cost energy). A draw can't be taken back: the undo
## stack is cleared (cards played before it stay played). "" on success, else why not (nothing changes then).
static func swap(s: ProtoSliceState, cfg: ProtoSliceConfig, hand_index: int) -> String:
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


## REDRAW: discards the whole hand and draws as many cards (redraws_per_fight a fight). Clears the undo stack like a swap.
static func redraw(s: ProtoSliceState, cfg: ProtoSliceConfig) -> String:
	if cfg.consistency != "redraw":
		return "No redraw in this fight"
	var why := why_not_consistency(s, cfg, -1)
	if why != "":
		return why
	var n := s.hand.size()
	s.discard.append_array(s.hand)
	s.hand.clear()
	s.keep.clear()
	_draw_cards(s, n)
	s.redraws += 1
	s.undo_stack.clear()
	return ""


## KEEP: marks hand card `hand_index` (its kind) to stay in hand for next turn, or unmarks it when its kind is marked
## (a second press). With keep_cards marked already, the oldest mark moves to this card. Undo takes it back like a card.
static func toggle_keep(s: ProtoSliceState, cfg: ProtoSliceConfig, hand_index: int) -> String:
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


## Every consistency move open now: [{do: "swap" | "keep" | "redraw", hand_index, kind}] (one per card kind; a redraw
## has hand_index -1 and kind "").
static func consistency_moves(s: ProtoSliceState, cfg: ProtoSliceConfig) -> Array:
	var out: Array = []
	if cfg.consistency == "redraw":
		if why_not_consistency(s, cfg, -1) == "":
			out.append({"do": "redraw", "hand_index": -1, "kind": ""})
		return out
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
static func apply_consistency(s: ProtoSliceState, cfg: ProtoSliceConfig, m: Dictionary) -> String:
	match String(m.do):
		"swap":
			return swap(s, cfg, int(m.hand_index))
		"redraw":
			return redraw(s, cfg)
		"keep":
			return toggle_keep(s, cfg, int(m.hand_index))
	return "Unknown move"


## How many cards of `kind` are marked to stay.
static func kept_count(s: ProtoSliceState, kind: String) -> int:
	return s.keep.count(kind)


## A card of `kind` left the hand: drop a keep mark it no longer backs.
static func _unkeep(s: ProtoSliceState, kind: String) -> void:
	if kept_count(s, kind) > s.hand.count(kind):
		s.keep.erase(kind)


## The cards that stay in hand at this END TURN (the keep marks the hand still backs), in mark order.
static func kept_cards(s: ProtoSliceState) -> Array:
	var out: Array = []
	var left := s.hand.duplicate()
	for k in s.keep:
		if left.has(k):
			left.erase(k)
			out.append(k)
	return out


# ------------------------------------------------------------------------------------------------ END TURN
## What END TURN would do now, without doing it: `end_turn` on a copy.
static func preview(s: ProtoSliceState, cfg: ProtoSliceConfig) -> Array:
	return end_turn(s.copy(false), cfg)


## Resolves END TURN on `s` and returns its steps in order:
## {type:"mirror", from, socket, kind} (a MIRROR's copy), {type:"buff", socket, kind, amp, plus, bonus, extend, damage}
## (what this turn's buffs do to a slice), {type:"fire", socket, enemy, ring, damage, kill}, {type:"push", socket, enemy}
## (a REPEL sends an INNER drone back to OUTER),
## {type:"hit", enemy, socket, kind ("" = empty socket), slice_hp (before), damage, destroyed, cost, stays},
## {type:"expire", socket, kind} (a slice whose lifetime ran out, after the hits),
## {type:"step", enemy, from, to, step}, {type:"spawn", enemy, sector, step}, and last
## {type:"summary", hp_lost, hp, outcome}.
static func end_turn(s: ProtoSliceState, cfg: ProtoSliceConfig, phases: Variant = null) -> Array:
	var ev: Array = []
	if s.outcome != "":
		return ev
	# 0. This turn's buffs act on the slices standing now (MIRROR copies first; then AMP, HARDEN, EXTEND).
	var fxs := buff_effects(s, cfg)
	for sock in cfg.sectors:
		var fx: Dictionary = fxs[sock]
		if int(fx.mirror_from) >= 0:
			var src_kind := String(fx.kind)
			if cfg.slice_holds_card:
				_free_slot(s, cfg, sock)
			# A copy holds no card (lever HOLD): it leaves nothing in the discard when it goes.
			s.sockets[sock] = {"kind": src_kind, "hp": cfg.hp_of(src_kind), "life": cfg.life_of(src_kind), "copy": true}
			ev.append({"type": "mirror", "from": int(fx.mirror_from), "socket": sock, "kind": src_kind})
		var slot: Dictionary = s.sockets[sock]
		if String(slot.kind) == "":
			continue
		slot.bonus = int(fx.bonus)
		if int(fx.extend) > 0:
			slot.life = int(slot.life) + int(fx.extend)
		if int(fx.amps) + int(fx.hardens) + int(fx.extends) > 0:
			ev.append({"type": "buff", "socket": sock, "kind": String(slot.kind), "amp": int(fx.amp), "plus": int(fx.plus),
					"bonus": int(fx.bonus), "extend": int(fx.extend), "damage": shot_damage(cfg, fx)})
	# 1. Guns fire (and SWEEPs, at the sectors beside them).
	for sock in cfg.sectors:
		var dmg := shot_damage(cfg, fxs[sock])
		for t in shot_targets(s, cfg, sock):
			var id := int(t.id)
			if s.enemy(id).is_empty():
				continue
			var ring := int(t.ring)
			var kill := _damage(s, id, dmg)
			ev.append({"type": "fire", "socket": sock, "enemy": id, "ring": ring, "damage": dmg, "kill": kill,
					"kind": String(s.sockets[sock].kind)})
	# 1b. A REPEL pushes the INNER drones of its sector back to OUTER (they skip this END TURN's step in).
	for sock in cfg.sectors:
		if String(s.sockets[sock].kind) != "repel":
			continue
		for e in s.enemies:
			if int(e.ring) == ProtoSliceState.INNER and int(e.sector) == sock:
				e.ring = ProtoSliceState.OUTER
				e.held = true
				ev.append({"type": "push", "socket": sock, "enemy": int(e.id)})
	_snap(phases, "fire", s)
	# 2. INNER drones hit the socket they face.
	var lost := 0
	for e in s.enemies.duplicate():
		if int(e.ring) != ProtoSliceState.INNER:
			continue
		var sock := int(e.sector)
		var slot: Dictionary = s.sockets[sock]
		var kind := String(slot.kind)
		var power := cfg.drone_hit_of(drone_kind(e))
		var bonus := int(slot.get("bonus", 0))
		var hit := {"type": "hit", "enemy": int(e.id), "socket": sock, "kind": kind, "slice_hp": int(slot.hp) + bonus,
				"damage": 0, "destroyed": false, "cost": 0, "stays": not cfg.drone_consumed}
		if kind == "":
			hit.cost = cfg.breach_cost * power
			lost += cfg.breach_cost * power
		elif absorbs_all(cfg, kind):
			# PROTO2g: a DECOY absorbs every hit this END TURN; its HP never drops (it goes after the hits).
			hit.absorbed = true
		else:
			# A buff's HP for this END TURN (HARDEN, an AMP'd blocker) is taken first.
			hit.damage = mini(power, int(slot.hp) + bonus)
			var from_bonus := mini(power, bonus)
			slot.bonus = bonus - from_bonus
			slot.hp = int(slot.hp) - (power - from_bonus)
			if int(slot.hp) <= 0:
				hit.destroyed = true
				_free_slot(s, cfg, sock)
		ev.append(hit)
		if cfg.drone_consumed:
			s.enemies.erase(e)
	s.hp -= lost
	# 2b. Slices with a lifetime age by one END TURN; one with none left expires (lever LIFE).
	for sock in cfg.sectors:
		var slot: Dictionary = s.sockets[sock]
		# This END TURN's buff HP is gone after the hits.
		slot.erase("bonus")
		if absorbs_all(cfg, String(slot.kind)):
			# PROTO2g: a DECOY goes after this END TURN's hits, whatever its lifetime (EXTEND does not keep it).
			ev.append({"type": "expire", "socket": sock, "kind": String(slot.kind)})
			_free_slot(s, cfg, sock)
			continue
		if String(slot.kind) == "" or int(slot.get("life", 0)) <= 0:
			continue
		slot.life = int(slot.life) - 1
		if int(slot.life) <= 0:
			ev.append({"type": "expire", "socket": sock, "kind": String(slot.kind)})
			_free_slot(s, cfg, sock)
	_snap(phases, "hit", s)
	if s.hp <= 0:
		s.outcome = "lost"
		ev.append({"type": "summary", "hp_lost": lost, "hp": s.hp, "outcome": s.outcome})
		return ev
	# 3. OUTER steps in.
	for e in s.enemies:
		if int(e.ring) != ProtoSliceState.OUTER:
			continue
		if bool(e.get("held", false)):
			e.erase("held")
			continue
		var from := int(e.sector)
		e.ring = ProtoSliceState.INNER
		e.sector = posmod(from + int(e.step), cfg.sectors)
		ev.append({"type": "step", "enemy": int(e.id), "from": from, "to": int(e.sector), "step": int(e.step)})
		e.step = 0
	_snap(phases, "step", s)
	# 4. The next wave.
	_spawn_wave(s, cfg, ev)
	_snap(phases, "spawn", s)
	# Clean up and start the next turn (PROTO2g keep: the marked cards stay in hand).
	var stay := kept_cards(s)
	for k in stay:
		s.hand.erase(k)
	s.discard.append_array(s.hand)
	s.hand = stay
	s.keep.clear()
	s.swaps = 0
	s.undo_stack.clear()
	s.buffs.clear()
	if s.enemies.is_empty() and s.next_wave >= s.waves.size():
		s.outcome = "won"
	elif cfg.turn_limit > 0 and s.turn >= cfg.turn_limit:
		s.outcome = "lost"
	else:
		s.turn += 1
		_start_turn(s, cfg)
	ev.append({"type": "summary", "hp_lost": lost, "hp": s.hp, "outcome": s.outcome})
	return ev


## Appends {phase, state} (a copy of `s` after that END TURN step) to `phases`; the view plays END TURN back from them.
static func _snap(phases: Variant, phase: String, s: ProtoSliceState) -> void:
	if phases == null:
		return
	(phases as Array).append({"phase": phase, "state": s.copy(false)})


## The next wave's drones ({sector, step}), which appear on OUTER at this END TURN ([] = no wave left).
static func incoming(s: ProtoSliceState) -> Array:
	return s.waves[s.next_wave] if s.next_wave < s.waves.size() else []


static func _spawn_wave(s: ProtoSliceState, cfg: ProtoSliceConfig, ev: Array) -> void:
	if s.next_wave >= s.waves.size():
		return
	for d in s.waves[s.next_wave]:
		var id := s.next_id
		s.next_id += 1
		var kind := String(d.get("kind", ProtoSliceConfig.BASE_DRONE))
		s.enemies.append({"id": id, "ring": ProtoSliceState.OUTER, "sector": int(d.sector), "hp": cfg.drone_hp_of(kind),
				"step": int(d.step), "kind": kind})
		ev.append({"type": "spawn", "enemy": id, "sector": int(d.sector), "step": int(d.step)})
	s.next_wave += 1


static func _start_turn(s: ProtoSliceState, cfg: ProtoSliceConfig) -> void:
	s.energy = cfg.energy_per_turn
	if cfg.min_slice_cards > 0:
		_draw_floored(s, cfg)
	else:
		_draw_cards(s, cfg.hand_size - s.hand.size())
	s.buffs.clear()


## Draws the turn's hand with the hand floor (`min_slice_cards`): a buff drawn while the hand already holds its
## hand_size - min_slice_cards buffs goes to the discard and the next card is drawn instead. Bounded: it stops skipping
## once it has looked at every card of the deck and discard (the deck then has too few slice cards to fill the floor).
static func _draw_floored(s: ProtoSliceState, cfg: ProtoSliceConfig) -> void:
	var room := maxi(cfg.hand_size - cfg.min_slice_cards, 0)
	var budget := s.draw_pile.size() + s.discard.size()
	while s.hand.size() < cfg.hand_size:
		var before := s.hand.size()
		_draw_cards(s, 1)
		if s.hand.size() == before:
			return
		var kind: String = s.hand.back()
		if not cfg.is_buff(kind) or budget <= 0:
			continue
		var buffs := 0
		for k in s.hand:
			buffs += int(cfg.is_buff(k))
		if buffs > room:
			s.hand.pop_back()
			s.discard.append(kind)
			budget -= 1


## Draws `n` cards (the discard is reshuffled into an empty deck from the state's own rng_state).
static func _draw_cards(s: ProtoSliceState, n: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 0
	rng.state = s.rng_state
	for i in n:
		if s.draw_pile.is_empty():
			if s.discard.is_empty():
				break
			s.draw_pile = s.discard.duplicate()
			# PROTO2g: sorted first, so the order cards were played in never changes later draws (two lines with the same
			# END TURN have the same future).
			s.draw_pile.sort()
			s.discard.clear()
			_shuffle(s.draw_pile, rng)
		s.hand.append(s.draw_pile.pop_back())
	s.rng_state = int(rng.state)


## Drones a gun shot this END TURN leaves alive but within one more shot of the SAME gun, which still stands and still
## faces them after END TURN (they are its target then): id -> socket. This is END TURN's own result, read off the
## resolved copy (the board's "next" ring), not a forecast of later turns.
static func next_kills(s: ProtoSliceState, cfg: ProtoSliceConfig) -> Dictionary:
	var c := s.copy(false)
	var ev := end_turn(c, cfg)
	var shot_by: Dictionary = {}
	for e in ev:
		if e.type == "fire" and not bool(e.kill):
			shot_by[int(e.enemy)] = int(e.socket)
	var out: Dictionary = {}
	if c.outcome != "":
		return out
	for id in shot_by:
		var d := c.enemy(int(id))
		var sock: int = shot_by[id]
		if d.is_empty() or int(d.sector) != sock or int(d.hp) > cfg.gun_damage or String(c.sockets[sock].kind) != "gun":
			continue
		for t in gun_targets(c, cfg, sock):
			if int(t.id) == int(id):
				out[int(id)] = sock
	return out


## HP the END TURN would cost now (the big number in the tower).
static func hp_lost_now(s: ProtoSliceState, cfg: ProtoSliceConfig) -> int:
	var ev := preview(s, cfg)
	return int(ev.back().hp_lost) if not ev.is_empty() else 0
