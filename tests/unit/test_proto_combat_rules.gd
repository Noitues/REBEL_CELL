extends GutTest
## Combat prototype P1 rules (docs/design/proto/COMBAT_PROTO.md, tools/proto_combat/proto_rules.gd): preview equals the
## real END TURN on 200 seeded random lines, undo returns the exact state, the same seed is the same fight, and each
## step of END TURN and each card does what the sheet says.

const CONFIG := "res://tools/proto_combat/proto_config.tres"
const LINES := 200

var cfg: ProtoConfig


func before_all() -> void:
	cfg = load(CONFIG)


## A board with no enemies, rotation 0, the given hand and full energy (the fight's waves stay pending).
func _board(hand: Array, enemies: Array = []) -> ProtoState:
	var s := ProtoRules.fight_from_seed(cfg, 5)
	s.enemies = []
	s.next_id = 100
	for e in enemies:
		s.enemies.append(e.duplicate())
	s.hand = hand.duplicate()
	s.energy = cfg.energy_per_turn
	s.rotation = 0
	return s


func _drone(id: int, ring: int, sector: int, hp: int = -1, step: int = 0) -> Dictionary:
	return {"id": id, "ring": ring, "sector": sector, "hp": cfg.drone_hp if hp < 0 else hp, "step": step}


func _random_cards(s: ProtoState, rng: RandomNumberGenerator, n: int) -> void:
	for k in n:
		var ps := ProtoRules.legal_plays(s, cfg)
		if ps.is_empty():
			return
		var p: Dictionary = ps[rng.randi_range(0, ps.size() - 1)]
		assert_eq(ProtoRules.play(s, cfg, int(p.hand_index), p.target), "", "a legal play plays")
		if rng.randi_range(0, 1) == 1:
			ProtoRules.turn_tower(s, cfg, [-1, 1][rng.randi_range(0, 1)])


func _slice_of(kind: String) -> int:
	return Array(cfg.tower_layout).find(kind)


# ------------------------------------------------------------------------------------------------ the three checks
func test_preview_equals_resolve_on_200_seeded_lines() -> void:
	var rng := RandomNumberGenerator.new()
	var mismatches := 0
	var untouched := 0
	for i in LINES:
		rng.seed = 9000 + i
		var s := ProtoRules.fight_from_seed(cfg, 40 + i)
		for t in rng.randi_range(0, 3):
			_random_cards(s, rng, 3)
			ProtoRules.end_turn(s, cfg)
			if s.outcome != "":
				break
		if s.outcome != "":
			continue
		_random_cards(s, rng, rng.randi_range(0, 3))
		var before := s.signature()
		var pre := ProtoRules.preview(s, cfg)
		if s.signature() != before:
			untouched += 1
		var real := ProtoRules.end_turn(s, cfg)
		if var_to_str(pre) != var_to_str(real):
			mismatches += 1
	assert_eq(untouched, 0, "preview never changes the live state")
	assert_eq(mismatches, 0, "preview == END TURN on every line")


func test_undo_returns_the_exact_state() -> void:
	var rng := RandomNumberGenerator.new()
	for i in LINES:
		rng.seed = 7000 + i
		var s := ProtoRules.fight_from_seed(cfg, 600 + i)
		if rng.randi_range(0, 1) == 1:
			_random_cards(s, rng, 3)
			ProtoRules.end_turn(s, cfg)
		if s.outcome != "":
			continue
		var sigs: Array = [s.signature()]
		var plays := 0
		for k in 3:
			var ps := ProtoRules.legal_plays(s, cfg)
			if ps.is_empty():
				break
			var p: Dictionary = ps[rng.randi_range(0, ps.size() - 1)]
			ProtoRules.play(s, cfg, int(p.hand_index), p.target)
			sigs.append(s.signature())
			plays += 1
		for k in plays:
			assert_true(ProtoRules.undo(s), "undo takes back a card")
			assert_eq(s.signature(), sigs[plays - 1 - k], "undo returns the exact state before the card")
		assert_false(ProtoRules.undo(s), "nothing left to undo")


func test_undo_never_crosses_end_turn() -> void:
	var s := ProtoRules.fight_from_seed(cfg, 3)
	ProtoRules.play(s, cfg, ProtoRules.hand_index_of(s, s.hand[0]), ProtoRules.targets_for(s, cfg, s.hand[0])[0])
	ProtoRules.end_turn(s, cfg)
	assert_false(ProtoRules.undo(s), "a new turn starts with nothing to undo")


func test_same_seed_is_the_same_fight() -> void:
	for seed in [1, 2, 77, 1234]:
		var runs: Array = []
		for r in 2:
			var rng := RandomNumberGenerator.new()
			rng.seed = seed * 31
			var s := ProtoRules.fight_from_seed(cfg, seed)
			var log: Array = [s.signature()]
			for t in 12:
				if s.outcome != "":
					break
				_random_cards(s, rng, 3)
				log.append(var_to_str(ProtoRules.end_turn(s, cfg)))
				log.append(s.signature())
			runs.append(log)
		assert_eq(runs[0], runs[1], "seed %d replays exactly" % seed)
	var a := ProtoRules.fight_from_seed(cfg, 1)
	var b := ProtoRules.fight_from_seed(cfg, 2)
	assert_ne(a.signature(), b.signature(), "another seed is another fight")


# ------------------------------------------------------------------------------------------------ END TURN steps
func test_a_gun_hits_the_nearest_drone_inner_first() -> void:
	var g := _slice_of("GUN")
	var s := _board([], [_drone(1, ProtoState.OUTER, g), _drone(2, ProtoState.INNER, g)])
	var ev := ProtoRules.end_turn(s, cfg)
	var fires := ev.filter(func(e): return e.type == "fire" and int(e.slice) == g)
	assert_eq(fires.size(), 1, "one shot per gun")
	assert_eq(int(fires[0].enemy), 2, "INNER before OUTER")
	assert_eq(int(fires[0].damage), cfg.gun_damage)


func test_a_landing_on_a_shield_is_blocked_and_on_a_gun_or_blank_costs_the_hit() -> void:
	var sh := _slice_of("SHIELD")
	var bl := _slice_of("")
	var s := _board([], [_drone(1, ProtoState.INNER, sh), _drone(2, ProtoState.INNER, bl)])
	var hp := s.hp
	var ev := ProtoRules.end_turn(s, cfg)
	var lands := ev.filter(func(e): return e.type == "land")
	assert_eq(lands.size(), 2)
	assert_true(bool(lands[0].blocked), "SHIELD blocks")
	assert_eq(int(lands[1].cost), cfg.drone_hit, "blank costs the hit")
	assert_eq(int(lands[0].cost), cfg.shield_chip, "a block costs only the chip")
	assert_eq(s.hp, hp - cfg.drone_hit - cfg.shield_chip)
	assert_false(s.enemy(1).is_empty() or s.enemy(2).is_empty(), "an INNER drone stays after it hits (persist_drones)")


func test_an_inner_drone_hits_again_every_end_turn_until_it_is_killed() -> void:
	var bl := _slice_of("")
	var s := _board([], [_drone(1, ProtoState.INNER, bl)])
	var hp := s.hp
	ProtoRules.end_turn(s, cfg)
	ProtoRules.end_turn(s, cfg)
	assert_eq(s.hp, hp - 2 * cfg.drone_hit, "it hit on two END TURNs")
	assert_eq(int(s.enemy(1).ring), ProtoState.INNER, "and is still on INNER")
	s.enemies[0].hp = 1
	s.hand = ["zap"]
	s.energy = cfg.energy_per_turn
	ProtoRules.play(s, cfg, 0, {"enemy": 1})
	var ev3 := ProtoRules.end_turn(s, cfg)
	assert_eq(ev3.filter(func(e): return e.type == "land" and int(e.enemy) == 1).size(), 0, "a killed drone does not hit")
	assert_true(s.enemy(1).is_empty())


func test_an_outer_drone_waits_while_its_inner_sector_is_held_and_steps_in_when_freed() -> void:
	var sh := _slice_of("")
	var s := _board([], [_drone(1, ProtoState.INNER, sh), _drone(2, ProtoState.OUTER, sh - 1, -1, 1)])
	var ev := ProtoRules.end_turn(s, cfg)
	var waits := ev.filter(func(e): return e.type == "wait")
	assert_eq(waits.size(), 1, "the drone whose INNER sector is held waits")
	assert_eq(int(waits[0].enemy), 2)
	assert_eq(int(s.enemy(2).ring), ProtoState.OUTER)
	assert_eq(int(s.enemy(2).sector), sh - 1, "it stays where it was")
	assert_eq(int(s.enemy(2).step), 1, "and keeps its printed step")
	assert_eq(ev.back().inner_left, 1, "one drone is left on INNER")
	s.enemies.erase(s.enemy(1))
	var ev2 := ProtoRules.end_turn(s, cfg)
	assert_eq(ev2.filter(func(e): return e.type == "step" and int(e.enemy) == 2).size(), 1, "killing the holder frees the sector")
	assert_eq(int(s.enemy(2).ring), ProtoState.INNER)


func test_never_two_inner_drones_in_a_sector_after_end_turn() -> void:
	var rng := RandomNumberGenerator.new()
	for i in 40:
		rng.seed = 500 + i
		var s := ProtoRules.fight_from_seed(cfg, 900 + i)
		for t in 6:
			_random_cards(s, rng, 2)
			ProtoRules.end_turn(s, cfg)
			if s.outcome != "":
				break
			var seen: Dictionary = {}
			for e in s.enemies:
				if int(e.ring) == ProtoState.INNER:
					assert_false(seen.has(int(e.sector)), "one drone per INNER sector")
					seen[int(e.sector)] = true


func test_shield_chip_makes_a_blocked_landing_cost_that_many_hp_and_preview_agrees() -> void:
	var saved := cfg
	cfg = saved.duplicate(true)
	cfg.shield_chip = 1
	var sh := _slice_of("SHIELD")
	var s := _board([], [_drone(1, ProtoState.INNER, sh)])
	assert_eq(ProtoRules.hp_lost_now(s, cfg), 1, "the preview counts the chip")
	var hp := s.hp
	ProtoRules.end_turn(s, cfg)
	assert_eq(s.hp, hp - 1, "a drone on a SHIELD costs 1 HP")
	cfg = saved


func test_outer_steps_in_by_its_printed_step_and_the_next_wave_appears() -> void:
	var s := _board([], [_drone(1, ProtoState.OUTER, 0, -1, -1), _drone(2, ProtoState.OUTER, 3, -1, 1)])
	s.rotation = 1
	var waves_before := s.next_wave
	var ev := ProtoRules.end_turn(s, cfg)
	assert_eq(int(s.enemy(1).sector), cfg.sectors - 1, "step -1 wraps")
	assert_eq(int(s.enemy(1).ring), ProtoState.INNER)
	assert_eq(int(s.enemy(2).sector), 4)
	assert_eq(s.next_wave, waves_before + 1, "the next wave appears")
	assert_eq(ev.filter(func(e): return e.type == "spawn").size(), cfg.wave_size)


func test_won_when_the_last_wave_is_gone_and_lost_at_zero_hp() -> void:
	var s := _board([])
	s.next_wave = s.waves.size()
	ProtoRules.end_turn(s, cfg)
	assert_eq(s.outcome, "won")
	var bl := _slice_of("")
	var l := _board([], [_drone(1, ProtoState.INNER, bl)])
	l.hp = cfg.drone_hit
	ProtoRules.end_turn(l, cfg)
	assert_eq(l.outcome, "lost")


func test_a_new_turn_draws_to_hand_size_refills_energy_and_reshuffles() -> void:
	var s := ProtoRules.fight_from_seed(cfg, 11)
	var total := 0
	for k in cfg.deck_counts:
		total += int(cfg.deck_counts[k])
	for t in 4:
		if s.outcome != "":
			break
		assert_eq(s.hand.size(), mini(cfg.hand_size, total), "drawn to hand size")
		assert_eq(s.energy, cfg.energy_per_turn, "energy refilled")
		assert_eq(s.hand.size() + s.draw_pile.size() + s.discard.size(), total, "no card is lost")
		ProtoRules.end_turn(s, cfg)


# ------------------------------------------------------------------------------------------------ cards
func test_the_first_tower_step_of_a_turn_is_free_and_each_further_one_costs_energy() -> void:
	var s := _board(["zap"])
	var before := s.signature()
	assert_eq(ProtoRules.turn_cost(s, cfg), 0, "the first step is free")
	assert_eq(ProtoRules.turn_tower(s, cfg, 1), "")
	assert_eq(s.energy, cfg.energy_per_turn, "the free step costs nothing")
	assert_eq(ProtoRules.turn_cost(s, cfg), cfg.extra_turn_cost, "the next step costs")
	assert_eq(ProtoRules.turn_tower(s, cfg, 1), "")
	assert_eq(s.energy, cfg.energy_per_turn - cfg.extra_turn_cost)
	for k in cfg.energy_per_turn:
		ProtoRules.turn_tower(s, cfg, 1)
	assert_eq(s.energy, 0, "turning spends energy down to nothing")
	var rot := s.rotation
	assert_ne(ProtoRules.turn_tower(s, cfg, 1), "", "no energy, no further step")
	assert_eq(s.rotation, rot, "a refused step changes nothing")
	while ProtoRules.undo(s):
		pass
	assert_eq(s.signature(), before, "undo takes every step back, free flag and energy included")
	assert_ne(ProtoRules.turn_tower(s, cfg, 2), "", "one slice at a time")


func test_the_tower_position_carries_over_and_the_free_step_comes_back_next_turn() -> void:
	var s := _board([])
	ProtoRules.turn_tower(s, cfg, 1)
	ProtoRules.turn_tower(s, cfg, 1)
	var rot := s.rotation
	assert_eq(rot, 2)
	ProtoRules.end_turn(s, cfg)
	assert_eq(s.rotation, rot, "the tower stays where it was left")
	assert_eq(s.energy, cfg.energy_per_turn)
	assert_eq(ProtoRules.turn_cost(s, cfg), 0, "a new turn has its free step again")


func test_shove_takes_inner_drones_only() -> void:
	var s := _board(["shove"], [_drone(1, ProtoState.OUTER, 2), _drone(2, ProtoState.INNER, 4)])
	assert_ne(ProtoRules.why_not_target(s, "shove", 1), "", "an OUTER drone says why")
	assert_ne(ProtoRules.play(s, cfg, 0, {"enemy": 1, "dir": 1}), "", "an OUTER drone is not a Shove target")
	assert_eq(ProtoRules.targets_for(s, cfg, "shove"), [{"enemy": 2, "dir": -1}, {"enemy": 2, "dir": 1}])


func test_incoming_is_the_wave_that_appears_at_end_turn() -> void:
	var s := ProtoRules.fight_from_seed(cfg, 8)
	var inc := ProtoRules.incoming(s)
	assert_eq(inc.size(), cfg.wave_size)
	var ev := ProtoRules.end_turn(s, cfg)
	var spawned: Array = []
	for e in ev.filter(func(x): return x.type == "spawn"):
		spawned.append({"sector": int(e.sector), "step": int(e.step)})
	assert_eq(spawned, inc, "the marked sectors are where the next wave appears")


func test_end_turn_steps_end_in_the_resolved_state() -> void:
	var rng := RandomNumberGenerator.new()
	for i in 50:
		rng.seed = 300 + i
		var s := ProtoRules.fight_from_seed(cfg, 70 + i)
		_random_cards(s, rng, 2)
		var phases: Array = []
		var c := s.copy(false)
		ProtoRules.end_turn(s, cfg, phases)
		ProtoRules.end_turn(c, cfg)
		assert_eq(s.signature(), c.signature(), "recording the steps changes nothing")
		assert_true(phases.size() >= 2, "guns and landings at least")
		assert_eq(String(phases[0].phase), "fire")


func test_zap_shove_and_brace() -> void:
	var s := _board(["zap", "shove"], [_drone(1, ProtoState.INNER, 2), _drone(2, ProtoState.INNER, 3)])
	s.energy = cfg.cost_of("zap") + cfg.cost_of("shove")
	assert_eq(ProtoRules.play(s, cfg, 0, {"enemy": 1}), "")
	assert_eq(int(s.enemy(1).hp), cfg.drone_hp - cfg.zap_damage, "zap")
	assert_eq(s.energy, cfg.cost_of("shove"), "each card costs its cost")
	assert_eq(ProtoRules.play(s, cfg, 0, {"enemy": 2, "dir": -1}), "")
	assert_eq(int(s.enemy(2).sector), 3, "shoved into a drone: it does not move")
	assert_eq(int(s.enemy(2).hp), cfg.drone_hp - cfg.shove_bump_damage, "both take the bump")
	assert_true(s.enemy(1).is_empty() or int(s.enemy(1).hp) == cfg.drone_hp - cfg.zap_damage - cfg.shove_bump_damage)
	var b := _board(["brace", "shove"], [_drone(1, ProtoState.INNER, _slice_of(""))])
	b.energy = cfg.cost_of("brace") + cfg.cost_of("shove")
	assert_eq(ProtoRules.play(b, cfg, 1, {"enemy": 1, "dir": 1}), "")
	assert_eq(int(b.enemy(1).sector), posmod(_slice_of("") + 1, cfg.sectors), "a shove into an empty sector moves")
	b.enemies[0].sector = _slice_of("")
	assert_eq(ProtoRules.play(b, cfg, 0, {"slice": _slice_of("")}), "")
	var ev := ProtoRules.end_turn(b, cfg)
	assert_true(bool(ev.filter(func(e): return e.type == "land")[0].blocked), "a braced slice blocks")


func test_a_card_without_energy_or_target_does_not_play() -> void:
	var s := _board(["zap", "shove"])
	assert_ne(ProtoRules.play(s, cfg, 0, {"enemy": 1}), "", "zap without a drone")
	s.enemies = [_drone(1, ProtoState.INNER, 0)]
	s.energy = cfg.cost_of("shove") - 1
	var before := s.signature()
	assert_ne(ProtoRules.play(s, cfg, 1, {"enemy": 1, "dir": 1}), "", "not enough energy")
	assert_eq(s.signature(), before, "nothing changed")
	assert_true(s.undo_stack.is_empty())
