extends GutTest
## Slice prototype P2, PROTO2e (docs/design/proto/SLICE_PROTO.md): lifetime 1 on fight 2, the buff cards AMP (2 adjacent
## sockets, double effect), EXTEND (3 adjacent sockets, +1 lifetime) and HARDEN (+1 HP to every slice), and the candidate
## cards (SWEEP, REPEL, DECOY, MIRROR, CHARGE, DRAW). A buff acts at END TURN on what stands in its sockets then, so the
## order of a turn's cards never matters; preview equals the real END TURN for every card.

const LINES := 120
const CANDIDATES: Array[String] = ["sweep", "repel", "decoy", "mirror", "charge", "draw"]

var hard: ProtoSliceConfig


func before_all() -> void:
	hard = ProtoSliceConfig.load_fight("hard")


func _with(sets: Dictionary) -> ProtoSliceConfig:
	var c: ProtoSliceConfig = hard.duplicate(true)
	for k in sets:
		c.set(k, sets[k])
	return c


## Fight 2 with `n` of card `kind` added to its deck.
func _with_card(kind: String, n: int = 2) -> ProtoSliceConfig:
	var d: Dictionary = hard.deck_counts.duplicate()
	d[kind] = n
	return _with({"deck_counts": d})


func _board(c: ProtoSliceConfig, hand: Array, enemies: Array = []) -> ProtoSliceState:
	var s := ProtoSliceRules.fight_from_seed(c, 5)
	s.enemies = []
	s.next_id = 100
	s.waves = []
	s.next_wave = 0
	for e in enemies:
		s.enemies.append(e.duplicate())
	s.hand = hand.duplicate()
	s.energy = 9
	return s


func _drone(c: ProtoSliceConfig, id: int, ring: int, sector: int, kind: String = "drone") -> Dictionary:
	return {"id": id, "ring": ring, "sector": sector, "hp": c.drone_hp_of(kind), "step": 0, "kind": kind}


func _play(s: ProtoSliceState, c: ProtoSliceConfig, kind: String, sock: int) -> void:
	assert_eq(ProtoSliceRules.install(s, c, s.hand.find(kind), sock), "", "%s on %d plays" % [kind, sock])


func _random_cards(s: ProtoSliceState, c: ProtoSliceConfig, rng: RandomNumberGenerator, n: int) -> void:
	for k in n:
		var ps := ProtoSliceRules.legal_plays(s, c)
		if ps.is_empty():
			return
		var p: Dictionary = ps[rng.randi_range(0, ps.size() - 1)]
		assert_eq(ProtoSliceRules.install(s, c, int(p.hand_index), int(p.socket)), "", "a legal play plays")


# ------------------------------------------------------------------------------------------------ preview == resolve
func test_preview_equals_resolve_for_every_card_on_seeded_lines() -> void:
	var configs: Array = [hard]
	for k in CANDIDATES:
		configs.append(_with_card(k))
	configs.append(_with({"amp_mult": 1, "amp_plus": 1, "extend_life": 2, "buff_area": {"amp": 2, "extend": 3,
			"harden": 3, "mirror": 1, "charge": -1, "draw": -1}}))
	var ci := 0
	for c in configs:
		var rng := RandomNumberGenerator.new()
		var mismatches := 0
		for i in LINES / configs.size() + 4:
			rng.seed = 9100 + i + 1000 * ci
			var s := ProtoSliceRules.fight_from_seed(c, 300 + i)
			for t in rng.randi_range(0, 6):
				_random_cards(s, c, rng, 4)
				ProtoSliceRules.end_turn(s, c)
				if s.outcome != "":
					break
			if s.outcome != "":
				continue
			_random_cards(s, c, rng, 4)
			var pv := ProtoSliceRules.preview(s, c)
			var real := s.copy(false)
			var ev := ProtoSliceRules.end_turn(real, c)
			if var_to_str(pv) != var_to_str(ev):
				mismatches += 1
		assert_eq(mismatches, 0, "config %d: the preview is the real END TURN" % ci)
		ci += 1


func test_the_order_of_a_turns_cards_never_matters() -> void:
	var c := hard
	var hand := ["gun", "shield", "amp", "extend", "harden"]
	var e := [_drone(c, 1, ProtoSliceState.INNER, 0), _drone(c, 2, ProtoSliceState.OUTER, 0),
			_drone(c, 3, ProtoSliceState.INNER, 1), _drone(c, 4, ProtoSliceState.INNER, 1)]
	var a := _board(c, hand, e)
	for k in ["gun", "shield", "amp", "extend", "harden"]:
		_play(a, c, k, 0 if k == "gun" or k == "amp" or k == "extend" else 1)
	var b := _board(c, hand, e)
	for k in ["harden", "extend", "amp", "shield", "gun"]:
		_play(b, c, k, 0 if k == "gun" or k == "amp" or k == "extend" else 1)
	assert_eq(var_to_str(ProtoSliceRules.preview(a, c)), var_to_str(ProtoSliceRules.preview(b, c)),
			"buffs first or slices first: the same END TURN")
	ProtoSliceRules.end_turn(a, c)
	ProtoSliceRules.end_turn(b, c)
	assert_eq(a.socket_key(), b.socket_key())
	assert_eq(a.hp, b.hp)


# ------------------------------------------------------------------------------------------------ lifetime 1
func test_on_fight_2_a_slice_works_for_the_end_turn_it_is_placed_then_goes() -> void:
	var c := hard
	for kind in ["gun", "shield"]:
		assert_eq(c.life_of(kind), 1, "%s lasts one END TURN on fight 2" % kind)
	var s := _board(c, ["shield", "gun"], [_drone(c, 1, ProtoSliceState.INNER, 2)])
	_play(s, c, "shield", 2)
	_play(s, c, "gun", 4)
	var ev := ProtoSliceRules.end_turn(s, c)
	var hit: Array = ev.filter(func(x): return x.type == "hit")
	assert_eq(int(hit[0].cost), 0, "the shield takes this END TURN's hit")
	assert_eq(ev.filter(func(x): return x.type == "expire").size(), 2, "both slices go after the hits")
	assert_eq(s.socket_key(), "-.-.-.-.-.-")


# ------------------------------------------------------------------------------------------------ AMP
func test_amp_covers_two_adjacent_sockets_clockwise_from_the_pick_and_wraps() -> void:
	for sock in hard.sectors:
		assert_eq(ProtoSliceRules.buff_sockets(hard, {"kind": "amp", "socket": sock}),
				[sock, posmod(sock + 1, hard.sectors)])
	assert_eq(ProtoSliceRules.buff_sockets(hard, {"kind": "extend", "socket": 4}), [4, 5, 0], "EXTEND: half the tower")
	assert_eq(ProtoSliceRules.buff_sockets(hard, {"kind": "harden", "socket": -1}), [0, 1, 2, 3, 4, 5], "HARDEN: all")
	assert_eq(ProtoSliceRules.targets_for(_board(hard, ["amp"]), hard, "amp"), [0, 1, 2, 3, 4, 5], "6 arcs to pick")
	assert_eq(ProtoSliceRules.targets_for(_board(hard, ["harden"]), hard, "harden"), [-1], "HARDEN has no pick")


func test_amp_doubles_a_guns_damage_and_a_shields_hits() -> void:
	var c := hard
	var s := _board(c, ["gun", "shield", "amp"], [_drone(c, 1, ProtoSliceState.INNER, 0),
			_drone(c, 2, ProtoSliceState.OUTER, 0), _drone(c, 3, ProtoSliceState.INNER, 1),
			_drone(c, 4, ProtoSliceState.INNER, 1)])
	_play(s, c, "gun", 0)
	_play(s, c, "shield", 1)
	_play(s, c, "amp", 0)
	var ev := ProtoSliceRules.end_turn(s, c)
	var fire: Array = ev.filter(func(x): return x.type == "fire")
	assert_eq(fire.size(), 2, "the gun shoots both drones in its sector")
	for f in fire:
		assert_eq(int(f.damage), 2 * c.gun_damage, "AMP: double damage")
		assert_true(bool(f.kill), "a 2 HP drone dies to one AMP'd shot")
	var hits: Array = ev.filter(func(x): return x.type == "hit")
	assert_eq(hits.size(), 2, "only the two drones on socket 1 hit")
	for h in hits:
		assert_eq(int(h.cost), 0, "the AMP'd shield takes both hits")
	assert_eq(int(hits[0].slice_hp), 2 * c.hp_of("shield"), "an AMP'd SHIELD stands at double HP this END TURN")


func test_amp_outside_its_arc_does_nothing() -> void:
	var c := hard
	var s := _board(c, ["gun", "amp"], [_drone(c, 1, ProtoSliceState.INNER, 3)])
	_play(s, c, "gun", 3)
	_play(s, c, "amp", 4)
	var fire: Array = ProtoSliceRules.preview(s, c).filter(func(x): return x.type == "fire")
	assert_eq(int(fire[0].damage), c.gun_damage, "socket 3 is not in the arc 4-5")


# ------------------------------------------------------------------------------------------------ EXTEND
func test_extend_adds_a_lifetime_that_stays_with_the_slice() -> void:
	var c := hard
	var s := _board(c, ["shield", "extend"], [_drone(c, 1, ProtoSliceState.INNER, 0)])
	_play(s, c, "shield", 0)
	_play(s, c, "extend", 5)
	var ev := ProtoSliceRules.end_turn(s, c)
	assert_eq(ev.filter(func(x): return x.type == "expire").size(), 0, "the EXTENDed shield stays")
	assert_eq(String(s.sockets[0].kind), "shield")
	assert_eq(int(s.sockets[0].life), 1, "one END TURN left")
	assert_eq(int(s.sockets[0].hp), c.hp_of("shield") - 1, "it took the hit")
	assert_true(s.buffs.is_empty(), "buffs last one turn")
	s.enemies = [_drone(c, 2, ProtoSliceState.INNER, 0)]
	s.outcome = ""
	ev = ProtoSliceRules.end_turn(s, c)
	assert_eq(int(ev.filter(func(x): return x.type == "hit")[0].cost), 0, "it blocks its second END TURN")
	assert_eq(String(s.sockets[0].kind), "", "then it is gone")


# ------------------------------------------------------------------------------------------------ HARDEN
func test_harden_gives_every_slice_one_hp_for_this_end_turn() -> void:
	var c := hard
	var s := _board(c, ["gun", "shield", "harden"], [_drone(c, 1, ProtoSliceState.INNER, 0),
			_drone(c, 2, ProtoSliceState.INNER, 3), _drone(c, 3, ProtoSliceState.INNER, 3),
			_drone(c, 4, ProtoSliceState.INNER, 3)])
	s.sockets[0] = {"kind": "gun", "hp": 1, "life": 2}
	_play(s, c, "shield", 3)
	_play(s, c, "harden", -1)
	var fx := ProtoSliceRules.buff_effects(s, c)
	assert_eq(int(fx[0].bonus), c.harden_hp)
	assert_eq(int(fx[3].bonus), c.harden_hp)
	var ev := ProtoSliceRules.end_turn(s, c)
	var hits: Array = ev.filter(func(x): return x.type == "hit")
	assert_eq(hits.map(func(x): return int(x.cost)), [0, 0, 0, 0], "gun 1+1 and shield 2+1 take every hit")
	assert_eq(String(s.sockets[0].kind), "gun", "the hardened gun survives its hit")
	assert_eq(int(s.sockets[0].hp), 1, "HARDEN's HP went first")
	assert_false(s.sockets[0].has("bonus"), "HARDEN's HP is gone after the END TURN")


# ------------------------------------------------------------------------------------------------ undo
func test_undo_takes_back_a_buff() -> void:
	var c := hard
	var s := _board(c, ["amp", "gun"])
	var before := s.signature()
	_play(s, c, "amp", 2)
	assert_eq(s.buffs.size(), 1)
	assert_true(ProtoSliceRules.undo(s))
	assert_eq(s.signature(), before)


# ------------------------------------------------------------------------------------------------ candidates
func test_sweep_shoots_the_two_sectors_beside_it_not_its_own() -> void:
	var c := hard
	var s := _board(c, ["sweep"], [_drone(c, 1, ProtoSliceState.INNER, 1), _drone(c, 2, ProtoSliceState.OUTER, 3),
			_drone(c, 3, ProtoSliceState.INNER, 2)])
	_play(s, c, "sweep", 2)
	var fire: Array = ProtoSliceRules.preview(s, c).filter(func(x): return x.type == "fire")
	assert_eq(fire.map(func(x): return int(x.enemy)), [1, 2], "sectors 1 and 3, not 2")


func test_repel_pushes_inner_drones_back_and_they_step_in_next_end_turn() -> void:
	var c := hard
	var s := _board(c, ["repel"], [_drone(c, 1, ProtoSliceState.INNER, 4)])
	_play(s, c, "repel", 4)
	var ev := ProtoSliceRules.end_turn(s, c)
	assert_eq(ev.filter(func(x): return x.type == "hit").size(), 0, "no hit this END TURN")
	assert_eq(int(s.enemy(1).ring), ProtoSliceState.OUTER, "pushed back to OUTER, it stays there")
	ProtoSliceRules.end_turn(s, c)
	assert_eq(int(s.enemy(1).ring), ProtoSliceState.INNER, "it steps in at the next END TURN")


## PROTO2f: DECOY was free (always the best play); it now costs 1 (SLICE_PROTO_TUNING.md PROTO2f) and, with PROTO2g's
## absorb switch off, takes one hit (the absorb rule: test_proto_slice_consistency.gd).
func test_decoy_costs_one_and_takes_one_hit() -> void:
	var c: ProtoSliceConfig = hard.duplicate(true)
	c.decoy_absorbs_all = false
	assert_eq(c.cost_of("decoy"), 1)
	var s := _board(c, ["decoy"], [_drone(c, 1, ProtoSliceState.INNER, 0)])
	s.energy = 0
	assert_ne(ProtoSliceRules.why_not(s, c, 0), "", "no longer free")
	s.energy = 1
	_play(s, c, "decoy", 0)
	var hit: Dictionary = ProtoSliceRules.end_turn(s, c).filter(func(x): return x.type == "hit")[0]
	assert_eq(int(hit.cost), 0)
	assert_true(bool(hit.destroyed))


func test_mirror_copies_a_slice_to_the_opposite_socket_at_end_turn() -> void:
	var c := hard
	var s := _board(c, ["mirror", "shield"], [_drone(c, 1, ProtoSliceState.INNER, 4)])
	_play(s, c, "mirror", 1)
	_play(s, c, "shield", 1)
	var ev := ProtoSliceRules.end_turn(s, c)
	assert_eq(ev.filter(func(x): return x.type == "mirror").size(), 1)
	assert_eq(int(ev.filter(func(x): return x.type == "hit")[0].cost), 0, "the copy in socket 4 takes the hit")


func test_charge_gives_energy_and_draw_draws_now() -> void:
	var c := hard
	var s := _board(c, ["charge", "draw"])
	s.energy = 1
	_play(s, c, "charge", -1)
	assert_eq(s.energy, 1 + c.charge_energy)
	var n := s.hand.size()
	_play(s, c, "draw", -1)
	assert_eq(s.hand.size(), n - 1 + c.draw_cards)
	assert_true(s.buffs.is_empty(), "they act at once, nothing waits for END TURN")
