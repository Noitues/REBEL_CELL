extends GutTest
## Slice prototype P2 rules (docs/design/proto/SLICE_PROTO.md, tools/proto_slice/proto_slice_rules.gd): preview equals the
## real END TURN on 200 seeded random lines (both drone modes), undo returns the exact state, the same seed is the same
## fight, and each step of END TURN and each install does what the sheet says.

const CONFIG := "res://tools/proto_slice/proto_slice_config.tres"
const LINES := 200

var cfg: ProtoSliceConfig


func before_all() -> void:
	cfg = load(CONFIG)


## A board with no enemies, empty sockets, the given hand and full energy (the fight's waves stay pending).
func _board(hand: Array, enemies: Array = [], c: ProtoSliceConfig = null) -> ProtoSliceState:
	var use := cfg if c == null else c
	var s := ProtoSliceRules.fight_from_seed(use, 5)
	s.enemies = []
	s.next_id = 100
	for e in enemies:
		s.enemies.append(e.duplicate())
	s.hand = hand.duplicate()
	s.energy = use.energy_per_turn
	return s


func _drone(id: int, ring: int, sector: int, hp: int = -1) -> Dictionary:
	return {"id": id, "ring": ring, "sector": sector, "hp": cfg.drone_hp if hp < 0 else hp, "step": 0}


func _random_cards(s: ProtoSliceState, c: ProtoSliceConfig, rng: RandomNumberGenerator, n: int) -> void:
	for k in n:
		var ps := ProtoSliceRules.legal_plays(s, c)
		if ps.is_empty():
			return
		var p: Dictionary = ps[rng.randi_range(0, ps.size() - 1)]
		assert_eq(ProtoSliceRules.install(s, c, int(p.hand_index), int(p.socket)), "", "a legal play plays")


## A copy of the config with drones that stay on INNER until killed.
func _staying() -> ProtoSliceConfig:
	var c: ProtoSliceConfig = cfg.duplicate(true)
	c.drone_consumed = false
	c.turn_limit = 12
	return c


# ------------------------------------------------------------------------------------------------ the three checks
func test_preview_equals_resolve_on_200_seeded_lines_in_every_mode() -> void:
	var nearest: ProtoSliceConfig = cfg.duplicate(true)
	nearest.gun_fires_all = false
	nearest.lane_count = 0
	for c in [cfg, _staying(), nearest]:
		var rng := RandomNumberGenerator.new()
		var mismatches := 0
		var untouched := 0
		for i in LINES:
			rng.seed = 9000 + i
			var s := ProtoSliceRules.fight_from_seed(c, 40 + i)
			for t in rng.randi_range(0, 4):
				_random_cards(s, c, rng, 2)
				ProtoSliceRules.end_turn(s, c)
				if s.outcome != "":
					break
			if s.outcome != "":
				continue
			_random_cards(s, c, rng, rng.randi_range(0, 2))
			var before := s.signature()
			var pre := ProtoSliceRules.preview(s, c)
			if s.signature() != before:
				untouched += 1
			var real := ProtoSliceRules.end_turn(s, c)
			if var_to_str(pre) != var_to_str(real):
				mismatches += 1
		assert_eq(untouched, 0, "preview never changes the live state (consumed=%s)" % c.drone_consumed)
		assert_eq(mismatches, 0, "preview == END TURN on every line (consumed=%s)" % c.drone_consumed)


func test_undo_returns_the_exact_state() -> void:
	var rng := RandomNumberGenerator.new()
	for i in LINES:
		rng.seed = 7000 + i
		var s := ProtoSliceRules.fight_from_seed(cfg, 600 + i)
		if rng.randi_range(0, 1) == 1:
			_random_cards(s, cfg, rng, 2)
			ProtoSliceRules.end_turn(s, cfg)
		if s.outcome != "":
			continue
		var sigs: Array = [s.signature()]
		var plays := 0
		for k in 3:
			var ps := ProtoSliceRules.legal_plays(s, cfg)
			if ps.is_empty():
				break
			var p: Dictionary = ps[rng.randi_range(0, ps.size() - 1)]
			ProtoSliceRules.install(s, cfg, int(p.hand_index), int(p.socket))
			sigs.append(s.signature())
			plays += 1
		for k in plays:
			assert_true(ProtoSliceRules.undo(s), "undo takes back a card")
			assert_eq(s.signature(), sigs[plays - 1 - k], "undo returns the exact state before the card")
		assert_false(ProtoSliceRules.undo(s), "nothing left to undo")


func test_undo_never_crosses_end_turn() -> void:
	var s := ProtoSliceRules.fight_from_seed(cfg, 3)
	ProtoSliceRules.install(s, cfg, 0, 0)
	ProtoSliceRules.end_turn(s, cfg)
	assert_false(ProtoSliceRules.undo(s), "a new turn starts with nothing to undo")


func test_same_seed_is_the_same_fight() -> void:
	for seed in [1, 2, 77, 1234]:
		var runs: Array = []
		for r in 2:
			var rng := RandomNumberGenerator.new()
			rng.seed = seed * 31
			var s := ProtoSliceRules.fight_from_seed(cfg, seed)
			var log: Array = [s.signature()]
			for t in 12:
				if s.outcome != "":
					break
				_random_cards(s, cfg, rng, 2)
				log.append(var_to_str(ProtoSliceRules.end_turn(s, cfg)))
				log.append(s.signature())
			runs.append(log)
		assert_eq(runs[0], runs[1], "seed %d replays exactly" % seed)
	var a := ProtoSliceRules.fight_from_seed(cfg, 1)
	var b := ProtoSliceRules.fight_from_seed(cfg, 2)
	assert_ne(a.signature(), b.signature(), "another seed is another fight")


# ------------------------------------------------------------------------------------------------ the start and installs
func test_the_tower_starts_empty_and_the_deck_is_guns_and_shields() -> void:
	var s := ProtoSliceRules.fight_from_seed(cfg, 9)
	assert_eq(s.socket_key(), "-.-.-.-.-.-", "six empty sockets")
	assert_eq(s.hand.size(), cfg.hand_size)
	assert_eq(s.energy, cfg.energy_per_turn)
	var all: Array = s.hand + s.draw_pile
	assert_eq(all.count("gun"), int(cfg.deck_counts.gun))
	assert_eq(all.count("shield"), int(cfg.deck_counts.shield))
	assert_eq(s.enemies.size(), cfg.wave_size, "wave 1 stands on OUTER")


func test_an_install_fills_a_socket_and_costs_energy_and_a_second_one_replaces_it() -> void:
	var s := _board(["gun", "shield", "gun"])
	assert_eq(ProtoSliceRules.install(s, cfg, 0, 2), "")
	assert_eq(String(s.sockets[2].kind), "gun")
	assert_eq(int(s.sockets[2].hp), cfg.hp_of("gun"), "a GUN has 1 HP")
	assert_eq(s.energy, cfg.energy_per_turn - cfg.cost_of("gun"))
	assert_eq(s.hand, ["shield", "gun"])
	assert_true(s.discard.has("gun"), "the played card goes to the discard")
	assert_eq(ProtoSliceRules.install(s, cfg, 0, 2), "")
	assert_eq(String(s.sockets[2].kind), "shield", "installing on a filled socket replaces the slice")
	assert_eq(int(s.sockets[2].hp), cfg.hp_of("shield"), "a SHIELD has 2 HP")


func test_no_energy_no_install() -> void:
	var s := _board(["gun", "shield", "gun"])
	s.energy = 0
	assert_ne(ProtoSliceRules.install(s, cfg, 0, 1), "", "an install needs energy")
	assert_eq(s.socket_key(), "-.-.-.-.-.-", "nothing changed")
	assert_true(ProtoSliceRules.legal_plays(s, cfg).is_empty())


# ------------------------------------------------------------------------------------------------ END TURN steps
func test_a_nearest_only_gun_hits_the_nearest_drone_in_its_sector_inner_first() -> void:
	var c: ProtoSliceConfig = cfg.duplicate(true)
	c.gun_fires_all = false
	var s := _board([], [_drone(1, ProtoSliceState.OUTER, 3), _drone(2, ProtoSliceState.INNER, 3)], c)
	s.sockets[3] = {"kind": "gun", "hp": 1}
	var ev := ProtoSliceRules.end_turn(s, c)
	var fires := ev.filter(func(e): return e.type == "fire")
	assert_eq(fires.size(), 1, "one shot per gun")
	assert_eq(int(fires[0].enemy), 2, "INNER before OUTER")
	assert_eq(int(fires[0].damage), c.gun_damage)


func test_a_fires_all_gun_shoots_every_drone_in_its_sector_inner_first() -> void:
	var c: ProtoSliceConfig = cfg.duplicate(true)
	c.gun_fires_all = true
	var s := _board([], [_drone(1, ProtoSliceState.OUTER, 3), _drone(2, ProtoSliceState.INNER, 3),
			_drone(3, ProtoSliceState.OUTER, 4)], c)
	s.sockets[3] = {"kind": "gun", "hp": 1}
	var ev := ProtoSliceRules.end_turn(s, c)
	var fires := ev.filter(func(e): return e.type == "fire")
	assert_eq(fires.size(), 2, "one shot at each drone in its own sector, none at sector 4")
	assert_eq([int(fires[0].enemy), int(fires[1].enemy)], [2, 1], "INNER before OUTER")


func test_an_established_fires_all_gun_keeps_its_sector_clear_and_a_fresh_one_in_front_of_a_drone_breaks() -> void:
	var c: ProtoSliceConfig = cfg.duplicate(true)
	c.gun_fires_all = true
	# Established: the drone was shot on OUTER last turn (1 HP left, now INNER); a fresh one stands behind it.
	var s := _board([], [_drone(1, ProtoSliceState.INNER, 2, c.drone_hp - c.gun_damage), _drone(2, ProtoSliceState.OUTER, 2)], c)
	s.sockets[2] = {"kind": "gun", "hp": 1}
	var ev := ProtoSliceRules.end_turn(s, c)
	assert_true(ev.filter(func(e): return e.type == "hit").is_empty(), "the INNER drone dies before it hits")
	assert_eq(String(s.sockets[2].kind), "gun", "the gun is never hit")
	assert_eq(int(s.enemy(2).hp), c.drone_hp - c.gun_damage, "the one behind is shot on OUTER")
	# Fresh: a full-HP drone already INNER survives the shot, hits the gun and breaks it.
	var f := _board([], [_drone(1, ProtoSliceState.INNER, 2)], c)
	f.sockets[2] = {"kind": "gun", "hp": 1}
	var ev2 := ProtoSliceRules.end_turn(f, c)
	var hits := ev2.filter(func(e): return e.type == "hit")
	assert_eq(hits.size(), 1)
	assert_true(bool(hits[0].destroyed), "the fresh gun is destroyed by the drone it only chipped")


func test_next_kills_marks_a_drone_one_shot_from_the_same_standing_gun() -> void:
	var c: ProtoSliceConfig = cfg.duplicate(true)
	c.gun_fires_all = true
	var s := _board([], [_drone(1, ProtoSliceState.OUTER, 1), _drone(2, ProtoSliceState.INNER, 4),
			_drone(3, ProtoSliceState.OUTER, 4)], c)
	s.sockets[1] = {"kind": "gun", "hp": 1}
	s.sockets[4] = {"kind": "gun", "hp": 1}
	var before := s.signature()
	var nk := ProtoSliceRules.next_kills(s, c)
	assert_true(nk.has(1), "shot on OUTER, steps in facing the gun that still stands")
	assert_false(nk.has(3), "the gun at 4 is broken by drone 2, so drone 3 is not marked")
	assert_false(nk.has(2), "drone 2 is spent by its hit")
	assert_eq(s.signature(), before, "next_kills reads a copy")


func test_lanes_keep_waves_on_marked_sectors_and_shift_to_new_ones() -> void:
	var c: ProtoSliceConfig = cfg.duplicate(true)
	c.lane_count = 4
	c.lane_shift_every = 1
	c.lane_shift = 1
	c.wave_size = 4
	for seed in [3, 8, 21]:
		var s := ProtoSliceRules.fight_from_seed(c, seed)
		assert_eq(s.lanes.size(), c.wave_count)
		for w in s.waves.size():
			var lanes: Array = s.lanes[w]
			assert_eq(lanes.size(), c.lane_count)
			for d in s.waves[w]:
				assert_true(lanes.has(int(d.sector)), "seed %d wave %d uses only its lanes" % [seed, w])
			if w > 0:
				var kept := 0
				for x in lanes:
					kept += int((s.lanes[w - 1] as Array).has(x))
				assert_eq(kept, c.lane_count - c.lane_shift, "each wave swaps lane_shift lanes for new sectors")
	var off: ProtoSliceConfig = cfg.duplicate(true)
	off.lane_count = 0
	for l in ProtoSliceRules.fight_from_seed(off, 3).lanes:
		assert_eq(l, [], "lanes off: every sector")


func test_a_gun_fires_before_the_hit_so_a_drone_it_kills_never_hits() -> void:
	var s := _board([], [_drone(1, ProtoSliceState.INNER, 0, cfg.gun_damage)])
	s.sockets[0] = {"kind": "gun", "hp": 1}
	var ev := ProtoSliceRules.end_turn(s, cfg)
	assert_true(ev.filter(func(e): return e.type == "fire" and bool(e.kill)).size() == 1, "the gun kills it")
	assert_true(ev.filter(func(e): return e.type == "hit").is_empty(), "a dead drone does not hit")
	assert_eq(String(s.sockets[0].kind), "gun", "the gun stands")


func test_a_hit_on_an_empty_socket_costs_hp_and_on_a_slice_takes_slice_hp_only() -> void:
	var s := _board([], [_drone(1, ProtoSliceState.INNER, 0), _drone(2, ProtoSliceState.INNER, 1),
			_drone(3, ProtoSliceState.INNER, 2)])
	s.sockets[1] = {"kind": "shield", "hp": 2}
	s.sockets[2] = {"kind": "gun", "hp": 1}
	var hp := s.hp
	var ev := ProtoSliceRules.end_turn(s, cfg)
	var hits := {}
	for e in ev:
		if e.type == "hit":
			hits[int(e.socket)] = e
	assert_eq(int(hits[0].cost), cfg.breach_cost, "an empty socket costs the breach")
	assert_eq(int(hits[1].cost), 0, "a shield takes the hit")
	assert_eq(int(hits[1].damage), cfg.drone_hit)
	assert_false(bool(hits[1].destroyed), "a 2 HP shield survives one hit")
	assert_eq(int(s.sockets[1].hp), 2 - cfg.drone_hit)
	# The gun fired at drone 3 first (2 HP -> 1), then drone 3 hit it.
	assert_true(bool(hits[2].destroyed), "a 1 HP gun is destroyed by a hit")
	assert_eq(int(hits[2].cost), 0, "the excess never carries to the player")
	assert_eq(String(s.sockets[2].kind), "", "a destroyed slice leaves an empty socket")
	assert_eq(s.hp, hp - cfg.breach_cost, "only the empty socket cost HP")
	assert_eq(int(ev.back().hp_lost), cfg.breach_cost)


func test_a_second_hit_on_a_socket_whose_slice_just_broke_costs_hp() -> void:
	var s := _board([], [_drone(1, ProtoSliceState.INNER, 4), _drone(2, ProtoSliceState.INNER, 4)])
	s.sockets[4] = {"kind": "shield", "hp": 1}
	var ev := ProtoSliceRules.end_turn(s, cfg)
	var hits := ev.filter(func(e): return e.type == "hit")
	assert_eq(hits.size(), 2)
	assert_true(bool(hits[0].destroyed), "the first hit breaks the shield")
	assert_eq(int(hits[1].cost), cfg.breach_cost, "the second hits the empty socket")


func test_consumed_drones_are_gone_after_a_hit_and_staying_drones_hit_again() -> void:
	var s := _board([], [_drone(1, ProtoSliceState.INNER, 0)])
	ProtoSliceRules.end_turn(s, cfg)
	assert_true(s.enemy(1).is_empty(), "consumed: the drone is gone once it has hit")
	var c := _staying()
	var t := _board([], [_drone(1, ProtoSliceState.INNER, 0)], c)
	t.sockets[0] = {"kind": "shield", "hp": 2}
	ProtoSliceRules.end_turn(t, c)
	assert_false(t.enemy(1).is_empty(), "staying: the drone is still on INNER")
	assert_eq(int(t.sockets[0].hp), 2 - c.drone_hit)
	ProtoSliceRules.end_turn(t, c)
	assert_eq(String(t.sockets[0].kind), "", "it hits again next END TURN and breaks the shield")


func test_outer_steps_in_and_the_next_wave_appears() -> void:
	var s := ProtoSliceRules.fight_from_seed(cfg, 11)
	var outer := s.enemies.map(func(e): return [int(e.id), int(e.sector)])
	var inc := ProtoSliceRules.incoming(s)
	var ev := ProtoSliceRules.end_turn(s, cfg)
	for pair in outer:
		var e := s.enemy(int(pair[0]))
		assert_eq(int(e.ring), ProtoSliceState.INNER, "OUTER stepped in")
		assert_eq(int(e.sector), int(pair[1]), "straight in (steps [0])")
	var spawned := ev.filter(func(e): return e.type == "spawn").map(func(e): return int(e.sector))
	assert_eq(spawned, inc.map(func(d): return int(d.sector)), "the marked wave is the one that appears")


func test_a_fight_ends_won_after_the_last_wave_and_lost_at_zero_hp() -> void:
	var s := ProtoSliceRules.fight_from_seed(cfg, 12)
	s.hp = 1000
	for t in 20:
		if s.outcome != "":
			break
		for k in cfg.sectors:
			if s.hand.is_empty() or s.energy <= 0:
				break
			ProtoSliceRules.install(s, cfg, 0, k)
		ProtoSliceRules.end_turn(s, cfg)
	assert_eq(s.outcome, "won", "the fight is won once the last wave is gone")
	assert_eq(s.turn, cfg.wave_count + 1, "the last wave hits on turn waves + 1")
	var l := _board([], [_drone(1, ProtoSliceState.INNER, 0)])
	l.hp = cfg.breach_cost
	ProtoSliceRules.end_turn(l, cfg)
	assert_eq(l.outcome, "lost")


func test_slices_stay_between_turns() -> void:
	var s := _board(["shield", "gun", "gun"])
	ProtoSliceRules.install(s, cfg, 0, 5)
	ProtoSliceRules.end_turn(s, cfg)
	assert_eq(String(s.sockets[5].kind), "shield", "an installed slice stays until destroyed or replaced")
