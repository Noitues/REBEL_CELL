extends GutTest
## Lane wheel prototype P3 rules (tools/proto_lanewheel/proto_lanewheel_rules.gd): preview == resolve, rotation wraps and
## costs, gun targeting, hits, PUSH / SHIFT, the drifter, fight load and seeded replays.

var easy: ProtoLaneWheelConfig
var hard: ProtoLaneWheelConfig


func before_all() -> void:
	easy = ProtoLaneWheelConfig.load_fight("easy")
	hard = ProtoLaneWheelConfig.load_fight("hard")


## A board with no enemies, empty sockets, a hand and energy as given.
func _bare(cfg: ProtoLaneWheelConfig, hand: Array, energy: int) -> ProtoLaneWheelState:
	var s := ProtoLaneWheelRules.fight_from_seed(cfg, 5)
	s.enemies = []
	s.next_wave = s.waves.size()
	s.sockets = ProtoLaneWheelRules.empty_sockets(cfg)
	s.hand = hand.duplicate()
	s.energy = energy
	return s


func _enemy(s: ProtoLaneWheelState, id: int, lane: int, col: int, hp: int, kind: String = "walker") -> void:
	s.enemies.append({"id": id, "lane": lane, "col": col, "hp": hp, "kind": kind})
	s.enemies.sort_custom(func(a, b): return int(a.id) < int(b.id))
	s.next_id = maxi(s.next_id, id + 1)


# ------------------------------------------------------------------------------------------------ fights
func test_both_fights_load_and_open_with_waves_on_the_board() -> void:
	for cfg in [easy, hard]:
		var s := ProtoLaneWheelRules.fight_from_seed(cfg, 3)
		assert_eq(s.sockets.size(), cfg.lanes)
		assert_eq(s.hp, cfg.start_hp)
		assert_eq(s.hand.size(), cfg.hand_size)
		assert_eq(s.energy, cfg.energy_per_turn)
		assert_false(s.enemies.is_empty(), "the opening waves stand on the board")
		for e in s.enemies:
			assert_between(int(e.col), cfg.first_col, cfg.columns)
		assert_false(ProtoLaneWheelRules.incoming(s).is_empty(), "the next wave is known")


func test_the_easy_fight_has_walkers_only_and_the_hard_one_all_three_kinds() -> void:
	var kinds := {}
	for w in ProtoLaneWheelRules.fight_from_seed(easy, 1).waves:
		for d in w:
			kinds[String(d.kind)] = true
	assert_eq(kinds.keys(), ["walker"])
	kinds = {}
	for sd in range(1, 6):
		for w in ProtoLaneWheelRules.fight_from_seed(hard, sd).waves:
			for d in w:
				kinds[String(d.kind)] = true
	for k in ["walker", "tough", "drifter"]:
		assert_true(kinds.has(k), "%s appears in fight 2" % k)


func test_a_seed_replays_exactly() -> void:
	for cfg in [easy, hard]:
		var a := _play_scripted(cfg, 11)
		var b := _play_scripted(cfg, 11)
		assert_eq(a.signature(), b.signature())
		assert_ne(a.outcome, "", "the scripted fight ends")


## Each turn: turn the wheel down once, play every card on the first target, END TURN.
func _play_scripted(cfg: ProtoLaneWheelConfig, seed: int) -> ProtoLaneWheelState:
	var s := ProtoLaneWheelRules.fight_from_seed(cfg, seed)
	for t in 60:
		if s.outcome != "":
			break
		ProtoLaneWheelRules.rotate(s, cfg, ProtoLaneWheelRules.DOWN)
		for k in 6:
			var ps := ProtoLaneWheelRules.legal_plays(s, cfg)
			if ps.is_empty():
				break
			var p: Dictionary = ps[(t + k) % ps.size()]
			ProtoLaneWheelRules.play(s, cfg, int(p.hand_index), int(p.target))
		ProtoLaneWheelRules.end_turn(s, cfg)
	return s


func test_the_hand_floor_keeps_slice_cards_in_every_hand_and_loses_no_card() -> void:
	var cfg: ProtoLaneWheelConfig = hard.duplicate(true)
	cfg.min_slice_cards = 2
	cfg.deck_counts = {"gun": 2, "push": 4, "shift": 4}
	var total := 10
	for sd in range(1, 15):
		var s := ProtoLaneWheelRules.fight_from_seed(cfg, sd)
		for t in 6:
			var slices := s.hand.filter(func(k): return not cfg.is_ability(String(k))).size()
			assert_gte(slices, 2, "seed %d turn %d: hand %s" % [sd, t, str(s.hand)])
			assert_eq(s.hand.size(), cfg.hand_size)
			assert_eq(s.hand.size() + s.draw_pile.size() + s.discard.size(), total, "no card lost")
			ProtoLaneWheelRules.end_turn(s, cfg)
			if s.outcome != "":
				break


# ------------------------------------------------------------------------------------------------ preview == resolve
func test_preview_equals_the_real_end_turn_on_many_boards() -> void:
	for cfg in [easy, hard]:
		for sd in range(20, 32):
			var s := ProtoLaneWheelRules.fight_from_seed(cfg, sd)
			var rng := RandomNumberGenerator.new()
			rng.seed = sd
			for t in 8:
				if s.outcome != "":
					break
				if rng.randi_range(0, 1) == 1:
					ProtoLaneWheelRules.rotate(s, cfg, [ProtoLaneWheelRules.UP, ProtoLaneWheelRules.DOWN][rng.randi_range(0, 1)])
				for k in 3:
					var ps := ProtoLaneWheelRules.legal_plays(s, cfg)
					if ps.is_empty():
						break
					var p: Dictionary = ps[rng.randi_range(0, ps.size() - 1)]
					ProtoLaneWheelRules.play(s, cfg, int(p.hand_index), int(p.target))
				var pv := ProtoLaneWheelRules.preview(s, cfg)
				var before := s.signature()
				var real := ProtoLaneWheelRules.end_turn(s, cfg)
				assert_eq(str(pv), str(real), "preview == resolve (seed %d turn %d)" % [sd, t])
				assert_ne(before, s.signature())


func test_preview_does_not_change_the_state() -> void:
	var s := ProtoLaneWheelRules.fight_from_seed(hard, 4)
	var sig := s.signature()
	ProtoLaneWheelRules.preview(s, hard)
	ProtoLaneWheelRules.next_positions(s, hard)
	assert_eq(s.signature(), sig)


# ------------------------------------------------------------------------------------------------ rotation
func test_rotation_wraps_both_ways() -> void:
	var s := _bare(easy, [], 0)
	s.sockets[0] = {"kind": "gun", "hp": 1, "wid": 0}
	s.sockets[5] = {"kind": "shield", "hp": 2, "wid": 5}
	assert_eq(ProtoLaneWheelRules.rotate(s, easy, ProtoLaneWheelRules.UP), "")
	assert_eq(String(s.sockets[5].kind), "gun", "the top slice wraps to the bottom lane")
	assert_eq(String(s.sockets[4].kind), "shield")
	assert_eq(int(s.sockets[5].wid), 0, "the socket keeps its wheel number")
	assert_true(ProtoLaneWheelRules.undo(s))
	assert_eq(ProtoLaneWheelRules.rotate(s, easy, ProtoLaneWheelRules.DOWN), "")
	assert_eq(String(s.sockets[0].kind), "shield", "the bottom slice wraps to the top lane")
	assert_eq(String(s.sockets[1].kind), "gun")


func test_one_step_is_free_more_cost_energy_and_a_step_back_refunds() -> void:
	var s := _bare(easy, [], 1)
	assert_eq(ProtoLaneWheelRules.rotate(s, easy, ProtoLaneWheelRules.DOWN), "")
	assert_eq(s.energy, 1, "the first step is free")
	assert_eq(ProtoLaneWheelRules.rotate(s, easy, ProtoLaneWheelRules.DOWN), "")
	assert_eq(s.energy, 0, "the second costs rotate_cost")
	assert_ne(ProtoLaneWheelRules.rotate(s, easy, ProtoLaneWheelRules.DOWN), "", "no energy for a third")
	assert_eq(ProtoLaneWheelRules.rotate(s, easy, ProtoLaneWheelRules.UP), "")
	assert_eq(s.energy, 1, "a step back refunds")
	assert_eq(s.rot, 1)


func test_half_a_turn_is_the_most_and_the_net_resets_each_turn() -> void:
	var s := _bare(easy, [], 9)
	for i in 3:
		assert_eq(ProtoLaneWheelRules.rotate(s, easy, ProtoLaneWheelRules.UP), "")
	assert_ne(ProtoLaneWheelRules.rotate(s, easy, ProtoLaneWheelRules.UP), "")
	_enemy(s, 1, 0, 6, 2)
	ProtoLaneWheelRules.end_turn(s, easy)
	assert_eq(s.rot, 0)


func test_an_installed_slice_moves_with_the_wheel() -> void:
	var s := _bare(easy, ["gun"], 2)
	assert_eq(ProtoLaneWheelRules.play(s, easy, 0, 2), "")
	ProtoLaneWheelRules.rotate(s, easy, ProtoLaneWheelRules.DOWN)
	assert_eq(String(s.sockets[3].kind), "gun")
	assert_eq(String(s.sockets[2].kind), "")


# ------------------------------------------------------------------------------------------------ guns and hits
func test_a_gun_shoots_the_nearest_enemy_of_its_lane_lowest_id_on_a_tie() -> void:
	var s := _bare(easy, [], 0)
	s.sockets[2] = {"kind": "gun", "hp": 1, "wid": 2}
	_enemy(s, 4, 2, 5, 2)
	_enemy(s, 7, 2, 3, 2)
	_enemy(s, 6, 2, 3, 2)
	_enemy(s, 1, 1, 2, 2)
	var fires := ProtoLaneWheelRules.preview(s, easy).filter(func(e): return e.type == "fire")
	assert_eq(fires.size(), 1)
	assert_eq(int(fires[0].enemy), 6, "column 3 before column 5, then the lower id")
	assert_eq(int(fires[0].damage), easy.gun_damage)
	assert_false(bool(fires[0].kill))


func test_a_gun_kills_before_the_hit_and_hits_cost_hp_or_slice_hp() -> void:
	var s := _bare(easy, [], 0)
	s.sockets[0] = {"kind": "gun", "hp": 1, "wid": 0}
	s.sockets[1] = {"kind": "shield", "hp": 2, "wid": 1}
	s.sockets[3] = {"kind": "gun", "hp": 1, "wid": 3}
	_enemy(s, 1, 0, 1, 1)
	_enemy(s, 2, 1, 1, 2)
	_enemy(s, 3, 2, 1, 2)
	_enemy(s, 4, 3, 1, 2)
	var ev := ProtoLaneWheelRules.end_turn(s, easy)
	var hits := {}
	for e in ev:
		if e.type == "hit":
			hits[int(e.enemy)] = e
	assert_false(hits.has(1), "the gun killed it first")
	assert_eq(String(hits[2].kind), "shield")
	assert_false(bool(hits[2].destroyed))
	assert_eq(int(hits[3].cost), 3, "an empty socket costs the walker's hit")
	assert_true(bool(hits[4].destroyed), "a 1 HP gun breaks")
	assert_eq(int(s.sockets[1].hp), 1)
	assert_eq(String(s.sockets[3].kind), "")
	assert_eq(int(ev.back().hp_lost), 3)
	assert_true(s.enemies.is_empty(), "every hitter is spent")


func test_enemies_step_left_and_the_next_wave_enters_at_the_last_column() -> void:
	var s := ProtoLaneWheelRules.fight_from_seed(easy, 8)
	var wave := ProtoLaneWheelRules.incoming(s)
	var cols := {}
	for e in s.enemies:
		cols[int(e.id)] = int(e.col)
	var nxt := ProtoLaneWheelRules.next_positions(s, easy)
	ProtoLaneWheelRules.end_turn(s, easy)
	for id in cols:
		if not s.enemy(id).is_empty():
			assert_eq(int(s.enemy(id).col), cols[id] - 1)
			assert_eq(int(nxt[id].col), int(s.enemy(id).col), "next_positions says where it stands")
	var entered := s.enemies.filter(func(e): return int(e.col) == easy.columns)
	assert_eq(entered.size(), wave.size())


func test_the_drifter_moves_one_lane_down_each_step_and_wraps() -> void:
	var s := _bare(hard, [], 0)
	_enemy(s, 1, 5, 4, 2, "drifter")
	ProtoLaneWheelRules.end_turn(s, hard)
	assert_eq(int(s.enemy(1).lane), 0)
	assert_eq(int(s.enemy(1).col), 3)


func test_the_fight_is_won_when_the_board_and_the_waves_are_empty_and_lost_at_0_hp() -> void:
	var s := _bare(easy, [], 0)
	s.next_wave = s.waves.size()
	_enemy(s, 1, 0, 1, 2)
	s.hp = 3
	ProtoLaneWheelRules.end_turn(s, easy)
	assert_eq(s.outcome, "lost")
	s = _bare(easy, [], 0)
	s.next_wave = s.waves.size()
	s.sockets[0] = {"kind": "shield", "hp": 2, "wid": 0}
	_enemy(s, 1, 0, 1, 2)
	ProtoLaneWheelRules.end_turn(s, easy)
	assert_eq(s.outcome, "won")


# ------------------------------------------------------------------------------------------------ cards
func test_installing_replaces_and_costs_energy_and_undo_takes_it_back() -> void:
	var s := _bare(easy, ["gun", "shield"], 2)
	s.sockets[4] = {"kind": "gun", "hp": 1, "wid": 4}
	var sig := s.signature()
	assert_eq(ProtoLaneWheelRules.play(s, easy, 1, 4), "")
	assert_eq(String(s.sockets[4].kind), "shield")
	assert_eq(int(s.sockets[4].hp), 2)
	assert_eq(s.energy, 1)
	assert_eq(s.hand, ["gun"])
	assert_true(ProtoLaneWheelRules.undo(s))
	assert_eq(s.signature(), sig)
	s.energy = 0
	assert_ne(ProtoLaneWheelRules.play(s, easy, 0, 1), "", "no energy")


func test_push_sends_the_front_enemy_back_and_shift_moves_a_column_down() -> void:
	var s := _bare(hard, ["push", "shift"], 3)
	_enemy(s, 1, 2, 1, 2)
	_enemy(s, 2, 2, 4, 2)
	_enemy(s, 3, 5, 4, 2)
	_enemy(s, 4, 1, 6, 2)
	assert_false(ProtoLaneWheelRules.targets_for(s, hard, "push").has(1), "a lane whose front is on the last column")
	assert_eq(ProtoLaneWheelRules.play(s, hard, 0, 2), "")
	assert_eq(int(s.enemy(1).col), 2)
	assert_eq(int(s.enemy(2).col), 4, "only the front enemy")
	assert_false(ProtoLaneWheelRules.targets_for(s, hard, "shift").has(3), "an empty column is no target")
	assert_eq(ProtoLaneWheelRules.play(s, hard, 0, 4), "")
	assert_eq(int(s.enemy(2).lane), 3)
	assert_eq(int(s.enemy(3).lane), 0, "SHIFT wraps")
	assert_eq(s.energy, 1)
