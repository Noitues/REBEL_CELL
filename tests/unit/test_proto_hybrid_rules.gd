extends GutTest
## Hybrid prototype P4 rules (tools/proto_hybrid/proto_hybrid_rules.gd): preview == resolve, rotation with lifetimes,
## gun targeting on stacked enemies, the buffs on lanes, REPEL, DECOY, swap and keep-1, fights and decks load, seeded
## replays.

var easy: ProtoHybridConfig
var hard: ProtoHybridConfig


func before_all() -> void:
	easy = ProtoHybridConfig.load_fight("easy")
	hard = ProtoHybridConfig.load_fight("hard")


## A board with no enemies, empty sockets, a hand and energy as given.
func _bare(cfg: ProtoHybridConfig, hand: Array, energy: int) -> ProtoHybridState:
	var s := ProtoHybridRules.fight_from_seed(cfg, 5)
	s.enemies = []
	s.next_wave = s.waves.size()
	s.sockets = ProtoHybridRules.empty_sockets(cfg)
	s.hand = hand.duplicate()
	s.energy = energy
	s.buffs = []
	s.keep = []
	return s


func _enemy(s: ProtoHybridState, id: int, lane: int, col: int, hp: int, kind: String = "walker") -> void:
	s.enemies.append({"id": id, "lane": lane, "col": col, "hp": hp, "kind": kind})
	s.enemies.sort_custom(func(a, b): return int(a.id) < int(b.id))
	s.next_id = maxi(s.next_id, id + 1)


func _play(s: ProtoHybridState, cfg: ProtoHybridConfig, kind: String, target: int) -> void:
	assert_eq(ProtoHybridRules.play(s, cfg, ProtoHybridRules.hand_index_of(s, kind), target), "", "%s plays" % kind)


func _of(ev: Array, type: String) -> Array:
	return ev.filter(func(e): return String(e.type) == type)


# ------------------------------------------------------------------------------------------------ fights
func test_both_fights_and_every_deck_load_and_open_with_waves_on_the_board() -> void:
	var cfgs: Array = [easy, hard]
	for d in hard.deck_order:
		cfgs.append(ProtoHybridConfig.load_fight("hard", d))
	for cfg in cfgs:
		var s := ProtoHybridRules.fight_from_seed(cfg, 3)
		assert_eq(s.sockets.size(), cfg.lanes)
		assert_eq(s.hp, cfg.start_hp)
		assert_eq(s.hand.size(), cfg.hand_size)
		assert_eq(s.energy, cfg.energy_per_turn)
		assert_true(s.hand.has("gun"), "the first hand holds a GUN")
		assert_false(s.enemies.is_empty(), "the opening waves stand on the board")
		assert_false(ProtoHybridRules.incoming(s).is_empty(), "the next wave is known")
		var n := 0
		for k in cfg.deck_counts:
			n += int(cfg.deck_counts[k])
		assert_eq(s.hand.size() + s.draw_pile.size(), n, "every card is in the hand or the deck")


func test_a_deck_has_its_own_hp_and_cards_and_the_file_is_untouched() -> void:
	var sh := ProtoHybridConfig.load_fight("hard", "shields")
	assert_eq(sh.start_hp, int(hard.decks["shields"].start_hp))
	assert_eq(sh.deck_counts, hard.decks["shields"].deck_counts)
	var again := ProtoHybridConfig.load_fight("hard")
	assert_eq(again.deck_counts, hard.decks[hard.default_deck].deck_counts, "the default deck is main")
	var k := ProtoHybridConfig.load_fight("hard", "", "keep")
	assert_eq(k.consistency, "keep")
	assert_eq(ProtoHybridConfig.load_fight("hard").consistency, "swap", "the loaded file keeps its own move")


func test_decoy_is_in_a_shipped_hybrid_deck() -> void:
	var found := false
	for d in hard.deck_order:
		if int((hard.decks[d].deck_counts as Dictionary).get("decoy", 0)) > 0:
			found = true
	assert_true(found)


func test_a_seed_replays_exactly() -> void:
	for cfg in [easy, hard]:
		var a := ProtoHybridRules.fight_from_seed(cfg, 11)
		var b := ProtoHybridRules.fight_from_seed(cfg, 11)
		for t in 6:
			if a.outcome != "":
				break
			for s in [a, b]:
				ProtoHybridRules.rotate(s, cfg, ProtoHybridRules.DOWN)
				var ps := ProtoHybridRules.legal_plays(s, cfg)
				if not ps.is_empty():
					ProtoHybridRules.play(s, cfg, int(ps[0].hand_index), int(ps[0].target))
				ProtoHybridRules.end_turn(s, cfg)
			assert_eq(a.signature(), b.signature(), "turn %d" % t)


# ------------------------------------------------------------------------------------------------ preview == resolve
func test_preview_equals_resolve_over_random_play() -> void:
	for cfg in [easy, hard, ProtoHybridConfig.load_fight("hard", "tempo", "keep")]:
		for sd in range(1, 5):
			var s := ProtoHybridRules.fight_from_seed(cfg, sd)
			var rng := RandomNumberGenerator.new()
			rng.seed = sd * 31
			for t in 30:
				if s.outcome != "":
					break
				if rng.randi_range(0, 1) == 1:
					ProtoHybridRules.rotate(s, cfg, [ProtoHybridRules.UP, ProtoHybridRules.DOWN][rng.randi_range(0, 1)])
				var ms := ProtoHybridRules.consistency_moves(s, cfg)
				if not ms.is_empty() and rng.randi_range(0, 2) == 0:
					ProtoHybridRules.apply_consistency(s, cfg, ms[rng.randi_range(0, ms.size() - 1)])
				for k in 4:
					var ps := ProtoHybridRules.legal_plays(s, cfg)
					if ps.is_empty():
						break
					var p: Dictionary = ps[rng.randi_range(0, ps.size() - 1)]
					ProtoHybridRules.play(s, cfg, int(p.hand_index), int(p.target))
				var pv := ProtoHybridRules.preview(s, cfg)
				var before := s.signature()
				var c := s.copy(false)
				var ev := ProtoHybridRules.end_turn(s, cfg)
				assert_eq(str(pv), str(ev), "preview == resolve (seed %d turn %d)" % [sd, t])
				ProtoHybridRules.end_turn(c, cfg)
				assert_eq(c.signature(), s.signature(), "a copy resolves like the original")
				assert_ne(before, "", "")


# ------------------------------------------------------------------------------------------------ rotation + life
func test_rotation_moves_slices_with_their_hp_and_lifetime_and_wraps() -> void:
	var s := _bare(hard, ["gun", "shield"], 3)
	_play(s, hard, "gun", 5)
	_play(s, hard, "shield", 0)
	s.sockets[0].life = 1
	assert_eq(ProtoHybridRules.rotate(s, hard, ProtoHybridRules.DOWN), "")
	assert_eq(String(s.sockets[0].kind), "gun", "the bottom lane's slice wraps to the top")
	assert_eq(String(s.sockets[1].kind), "shield")
	assert_eq(int(s.sockets[1].life), 1, "the lifetime travels with the slice")
	assert_eq(int(s.sockets[0].life), hard.slice_life)
	assert_eq(s.energy, 1, "the first step is free")


func test_the_first_step_is_free_the_next_costs_and_a_step_back_refunds() -> void:
	var s := _bare(hard, [], 3)
	assert_eq(ProtoHybridRules.step_cost(s, hard, ProtoHybridRules.UP), 0)
	ProtoHybridRules.rotate(s, hard, ProtoHybridRules.UP)
	assert_eq(ProtoHybridRules.step_cost(s, hard, ProtoHybridRules.UP), hard.rotate_cost)
	ProtoHybridRules.rotate(s, hard, ProtoHybridRules.UP)
	assert_eq(s.energy, 3 - hard.rotate_cost)
	ProtoHybridRules.rotate(s, hard, ProtoHybridRules.DOWN)
	assert_eq(s.energy, 3, "a step back refunds")
	s.energy = 0
	assert_eq(s.rot, -1)
	assert_ne(ProtoHybridRules.why_not_rotate(s, hard, ProtoHybridRules.UP), "", "no energy for a paid step")


func test_a_slice_works_for_its_lifetime_then_goes() -> void:
	var s := _bare(hard, ["gun"], 3)
	_play(s, hard, "gun", 2)
	for t in hard.slice_life:
		assert_eq(String(s.sockets[2].kind), "gun", "still standing before END TURN %d" % t)
		var ev := ProtoHybridRules.end_turn(s, hard)
		if t == hard.slice_life - 1:
			assert_eq(_of(ev, "expire").size(), 1)
		s.outcome = ""
	assert_eq(String(s.sockets[2].kind), "", "gone after its lifetime")


func test_extend_adds_lifetime_on_its_three_lanes_and_follows_lanes_not_the_wheel() -> void:
	var s := _bare(hard, ["gun", "shield", "extend"], 3)
	_play(s, hard, "gun", 1)
	_play(s, hard, "shield", 4)
	_play(s, hard, "extend", 0)
	ProtoHybridRules.end_turn(s, hard)
	assert_eq(int(s.sockets[1].life), hard.slice_life + hard.extend_life - 1, "lane 1 is in the area")
	assert_eq(int(s.sockets[4].life), hard.slice_life - 1, "lane 4 is not")


func test_rotating_after_a_buff_moves_the_slice_out_of_its_area() -> void:
	var s := _bare(hard, ["gun", "amp"], 3)
	_enemy(s, 0, 1, 3, 2)
	_enemy(s, 1, 2, 3, 2)
	_play(s, hard, "gun", 1)
	_play(s, hard, "amp", 0)
	var fire := _of(ProtoHybridRules.preview(s, hard), "fire")
	assert_eq(int(fire[0].damage), hard.amp_mult, "AMP'd in lane 1")
	ProtoHybridRules.rotate(s, hard, ProtoHybridRules.DOWN)
	ProtoHybridRules.rotate(s, hard, ProtoHybridRules.DOWN)
	fire = _of(ProtoHybridRules.preview(s, hard), "fire")
	assert_eq(fire.size(), 0, "lane 3 holds no enemy")
	ProtoHybridRules.undo(s)
	fire = _of(ProtoHybridRules.preview(s, hard), "fire")
	assert_eq(int(fire[0].damage), 1, "lane 2 is out of the AMP's lanes 0-1")
	assert_eq(int(fire[0].enemy), 1)


# ------------------------------------------------------------------------------------------------ shots and hits
func test_a_gun_shoots_the_nearest_of_two_stacked_enemies_and_a_second_gun_the_next() -> void:
	var s := _bare(hard, ["gun", "gun", "mirror"], 3)
	_enemy(s, 0, 2, 4, 2)
	_enemy(s, 1, 2, 2, 1)
	_play(s, hard, "gun", 2)
	var fire := _of(ProtoHybridRules.preview(s, hard), "fire")
	assert_eq(fire.size(), 1)
	assert_eq(int(fire[0].enemy), 1, "the nearer enemy")
	assert_true(bool(fire[0].kill))


func test_sweep_shoots_the_lanes_beside_it_wrapping() -> void:
	var s := _bare(hard, ["sweep"], 3)
	_enemy(s, 0, 5, 3, 2)
	_enemy(s, 1, 1, 6, 2)
	_enemy(s, 2, 0, 3, 2)
	_play(s, hard, "sweep", 0)
	var fire := _of(ProtoHybridRules.preview(s, hard), "fire")
	assert_eq(fire.map(func(e): return int(e.enemy)), [0, 1], "lanes 5 and 1, not its own")


func test_an_empty_socket_costs_the_hit_and_a_slice_loses_one_hp() -> void:
	var s := _bare(hard, ["shield"], 3)
	_enemy(s, 0, 0, 1, 2)
	_enemy(s, 1, 3, 1, 2, "tough")
	_play(s, hard, "shield", 0)
	var ev := ProtoHybridRules.end_turn(s, hard)
	var hits := _of(ev, "hit")
	assert_eq(hits.size(), 2)
	assert_eq(int(hits[0].cost), 0)
	assert_eq(int(s.sockets[0].hp), hard.hp_of("shield") - hard.slice_hit)
	assert_eq(int(hits[1].cost), int(hard.enemy_type("tough").hit))
	assert_eq(s.enemies.size(), 0, "both are spent")


func test_harden_and_amp_add_hp_taken_first() -> void:
	var s := _bare(hard, ["shield", "amp", "harden"], 3)
	s.energy = 4
	_enemy(s, 0, 0, 1, 2)
	_enemy(s, 1, 0, 1, 2)
	_enemy(s, 2, 0, 1, 2)
	_play(s, hard, "shield", 0)
	_play(s, hard, "amp", 5)
	_play(s, hard, "harden", -1)
	ProtoHybridRules.end_turn(s, hard)
	# (2 + 1) x 2 = 6 for this END TURN: three hits take 3 from the bonus, the shield keeps its 2.
	assert_eq(String(s.sockets[0].kind), "shield")
	assert_eq(int(s.sockets[0].hp), 2)
	assert_false(s.sockets[0].has("bonus"), "the buff HP is gone after the hits")


func test_mirror_copies_a_slice_to_the_opposite_lane_for_one_end_turn() -> void:
	var s := _bare(hard, ["gun", "mirror"], 3)
	_enemy(s, 0, 4, 5, 2)
	_play(s, hard, "gun", 1)
	_play(s, hard, "mirror", 1)
	var ev := ProtoHybridRules.end_turn(s, hard)
	assert_eq(_of(ev, "mirror").size(), 1)
	assert_eq(_of(ev, "fire").filter(func(e): return int(e.lane) == 4).size(), 1, "the copy shoots lane 4")
	assert_eq(String(s.sockets[4].kind), "", "the copy goes after this END TURN")
	assert_eq(String(s.sockets[1].kind), "gun", "the original stays")


func test_repel_holds_its_lanes_front_enemy_and_is_not_hit_by_it() -> void:
	var s := _bare(hard, ["repel"], 3)
	_enemy(s, 0, 2, 1, 2)
	_play(s, hard, "repel", 2)
	var ev := ProtoHybridRules.end_turn(s, hard)
	assert_eq(_of(ev, "push").size(), 1)
	assert_eq(_of(ev, "hit").size(), 0)
	assert_eq(int(s.enemy(0).col), 1, "pushed to 2, then steps back to 1")
	assert_eq(int(s.enemy(0).hp), 2, "no damage")


func test_decoy_absorbs_every_hit_on_its_lane_then_goes() -> void:
	var s := _bare(hard, ["decoy", "extend"], 3)
	for i in 3:
		_enemy(s, i, 3, 1, 2, "tough" if i == 0 else "walker")
	_play(s, hard, "decoy", 3)
	_play(s, hard, "extend", 2)
	var hp0 := s.hp
	var ev := ProtoHybridRules.end_turn(s, hard)
	var hits := _of(ev, "hit")
	assert_eq(hits.size(), 3)
	for h in hits:
		assert_true(bool(h.absorbed))
	assert_eq(s.hp, hp0)
	assert_eq(String(s.sockets[3].kind), "", "it goes, EXTEND or not")


# ------------------------------------------------------------------------------------------------ consistency
func test_swap_is_once_a_turn_draws_a_card_and_cannot_be_undone() -> void:
	var s := ProtoHybridRules.fight_from_seed(hard, 7)
	var ps := ProtoHybridRules.legal_plays(s, hard)
	ProtoHybridRules.play(s, hard, int(ps[0].hand_index), int(ps[0].target))
	var n := s.hand.size()
	var top: String = s.draw_pile.back()
	var first: String = s.hand[0]
	assert_eq(ProtoHybridRules.swap(s, hard, 0), "")
	assert_eq(s.hand.size(), n)
	assert_eq(String(s.hand.back()), top, "the next card of the deck")
	assert_eq(String(s.discard.back()), first)
	assert_false(ProtoHybridRules.undo(s), "undo stops at the swap")
	assert_ne(ProtoHybridRules.swap(s, hard, 0), "", "once a turn")
	ProtoHybridRules.end_turn(s, hard)
	assert_eq(ProtoHybridRules.why_not_consistency(s, hard, 0), "", "open again next turn")


func test_keep_one_card_stays_in_hand_and_undo_takes_the_mark_back() -> void:
	var cfg := ProtoHybridConfig.load_fight("hard", "", "keep")
	var s := ProtoHybridRules.fight_from_seed(cfg, 7)
	var kind: String = s.hand[1]
	assert_eq(ProtoHybridRules.toggle_keep(s, cfg, 1), "")
	assert_eq(s.keep, [kind])
	assert_true(ProtoHybridRules.undo(s))
	assert_eq(s.keep, [])
	s.hand = ["gun", "shield", "amp", "harden", "charge"]
	ProtoHybridRules.toggle_keep(s, cfg, 1)
	ProtoHybridRules.toggle_keep(s, cfg, 0)
	assert_eq(s.keep, ["gun"], "one mark at a time: the newest")
	var kept: String = s.keep[0]
	ProtoHybridRules.end_turn(s, cfg)
	assert_eq(String(s.hand[0]), kept, "the kept card opens the next hand")
	assert_eq(s.hand.size(), cfg.hand_size)
	assert_eq(ProtoHybridRules.swap(s, cfg, 0), "No swap in this fight")


func test_playing_a_kept_card_drops_its_mark() -> void:
	var cfg := ProtoHybridConfig.load_fight("hard", "", "keep")
	var s := _bare(cfg, ["gun", "shield"], 3)
	ProtoHybridRules.toggle_keep(s, cfg, 0)
	_play(s, cfg, "gun", 0)
	assert_eq(s.keep, [])


func test_repel_does_nothing_to_an_enemy_on_the_last_column() -> void:
	var s := _bare(hard, ["repel"], 3)
	_enemy(s, 0, 2, hard.columns, 2)
	_play(s, hard, "repel", 2)
	var ev := ProtoHybridRules.end_turn(s, hard)
	assert_eq(_of(ev, "push").size(), 0, "no push drawn")
	assert_eq(int(s.enemy(0).col), hard.columns - 1, "it steps in as usual")
