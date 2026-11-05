extends GutTest
## Slice prototype P2, PROTO2g (docs/design/proto/SLICE_PROTO.md, SLICE_PROTO_TUNING.md PROTO2g): fight 2's deck choice,
## DECOY (absorbs every hit on its socket this END TURN, then goes), DRAW (0 energy, draw 2), the hand floor off, and the
## deck-consistency moves (SWAP a card, REDRAW the hand once a fight, KEEP a card for next turn). Preview equals the real
## END TURN for every deck and every move; no card is ever lost or made.

const LINES := 120
const MODES: Array[String] = ["swap", "redraw", "keep"]

var hard: ProtoSliceConfig


func before_all() -> void:
	hard = ProtoSliceConfig.load_fight("hard")


func _with(base: ProtoSliceConfig, sets: Dictionary) -> ProtoSliceConfig:
	var c: ProtoSliceConfig = base.duplicate(true)
	for k in sets:
		c.set(k, sets[k])
	return c


## Fight 2 with every card of the pool, two of each.
func _everything(sets: Dictionary = {}) -> ProtoSliceConfig:
	var d: Dictionary = {}
	for k in ProtoSliceRules.KINDS:
		d[k] = 2
	var costs: Dictionary = hard.card_costs.duplicate()
	costs["draw"] = 0
	var c := _with(hard, {"deck_counts": d, "card_costs": costs, "draw_cards": 2, "decoy_absorbs_all": true})
	for k in sets:
		c.set(k, sets[k])
	return c


func _board(c: ProtoSliceConfig, hand: Array, enemies: Array = []) -> ProtoSliceState:
	var s := ProtoSliceRules.fight_from_seed(c, 5)
	s.enemies = []
	s.next_id = 100
	for e in enemies:
		s.enemies.append(e.duplicate())
	s.hand = hand.duplicate()
	s.energy = c.energy_per_turn
	s.sockets = ProtoSliceRules.empty_sockets(c)
	return s


func _drone(c: ProtoSliceConfig, id: int, ring: int, sector: int, kind: String = "drone") -> Dictionary:
	return {"id": id, "ring": ring, "sector": sector, "hp": c.drone_hp_of(kind), "step": 0, "kind": kind}


func _cards(s: ProtoSliceState) -> int:
	return s.hand.size() + s.draw_pile.size() + s.discard.size()


## Random legal plays and consistency moves (a move one time in three when open).
func _random_turn(s: ProtoSliceState, c: ProtoSliceConfig, rng: RandomNumberGenerator, n: int) -> void:
	for k in n:
		var cm := ProtoSliceRules.consistency_moves(s, c)
		if not cm.is_empty() and rng.randi_range(0, 2) == 0:
			assert_eq(ProtoSliceRules.apply_consistency(s, c, cm[rng.randi_range(0, cm.size() - 1)]), "",
					"an open consistency move plays")
			continue
		var ps := ProtoSliceRules.legal_plays(s, c)
		if ps.is_empty():
			return
		var p: Dictionary = ps[rng.randi_range(0, ps.size() - 1)]
		assert_eq(ProtoSliceRules.install(s, c, int(p.hand_index), int(p.socket)), "", "a legal play plays")


## Every config the preview test covers: each fight-2 deck as shipped, and the everything deck with each move.
func _configs() -> Array:
	var out: Array = []
	for d in ProtoSliceConfig.DECK_ORDER:
		out.append(ProtoSliceConfig.load_fight(ProtoSliceConfig.deck_fight(d)))
	out.append(ProtoSliceConfig.load_fight("easy"))
	for m in MODES:
		out.append(_everything({"consistency": m}))
	out.append(_everything({"consistency": "swap", "swap_cost": 1, "swaps_per_turn": 0}))
	return out


# ------------------------------------------------------------------------------------------------ preview == resolve
func test_preview_equals_resolve_for_every_deck_and_every_consistency_move() -> void:
	var configs := _configs()
	var ci := 0
	for c in configs:
		var rng := RandomNumberGenerator.new()
		var mismatches := 0
		var made := 0
		for i in LINES / configs.size() + 6:
			rng.seed = 8800 + i + 1000 * ci
			var s := ProtoSliceRules.fight_from_seed(c, 300 + i)
			var total := _cards(s)
			for t in rng.randi_range(0, 6):
				_random_turn(s, c, rng, 5)
				ProtoSliceRules.end_turn(s, c)
				if s.outcome != "":
					break
			if s.outcome != "":
				continue
			_random_turn(s, c, rng, 5)
			var before := s.signature()
			var pv := ProtoSliceRules.preview(s, c)
			assert_eq(s.signature(), before, "preview never changes the live state")
			var ev := ProtoSliceRules.end_turn(s, c)
			mismatches += int(var_to_str(pv) != var_to_str(ev))
			made += int(_cards(s) != total)
		assert_eq(mismatches, 0, "config %d: the preview is the real END TURN" % ci)
		assert_eq(made, 0, "config %d: no card is lost or made" % ci)
		ci += 1


# ------------------------------------------------------------------------------------------------ decks
func test_every_deck_loads_with_its_own_hp_and_no_hand_floor() -> void:
	assert_eq(ProtoSliceConfig.DECK_ORDER.size(), ProtoSliceConfig.DECKS.size())
	for d in ProtoSliceConfig.DECK_ORDER:
		var name := ProtoSliceConfig.deck_fight(d)
		assert_true(ProtoSliceConfig.FIGHTS.has(name), d)
		var c := ProtoSliceConfig.load_fight(name)
		assert_eq(c.min_slice_cards, 0, "%s: the hand floor is off (PROTO2g)" % d)
		assert_eq(ProtoSliceConfig.deck_of(name), d)
		var s := ProtoSliceRules.fight_from_seed(c, 4)
		assert_eq(s.hp, c.start_hp)
		assert_eq(s.hand.size(), c.hand_size)
	assert_eq(ProtoSliceConfig.deck_fight("nope"), "hard", "an unknown deck is the main deck")
	assert_eq(ProtoSliceConfig.deck_of("easy"), "", "fight 1 is not a fight-2 deck")


func test_the_hand_floor_lever_defaults_to_off() -> void:
	assert_eq(ProtoSliceConfig.new().min_slice_cards, 0)


# ------------------------------------------------------------------------------------------------ DECOY
func test_a_decoy_absorbs_every_hit_on_its_socket_then_goes() -> void:
	var c := _everything()
	var s := _board(c, ["decoy", "extend", "amp"], [_drone(c, 1, ProtoSliceState.INNER, 2),
			_drone(c, 2, ProtoSliceState.INNER, 2), _drone(c, 3, ProtoSliceState.INNER, 2, "heavy")])
	var hp := s.hp
	assert_eq(ProtoSliceRules.install(s, c, 0, 2), "")
	# EXTEND does not keep it, AMP changes nothing.
	assert_eq(ProtoSliceRules.install(s, c, 0, 1), "")
	var pv := ProtoSliceRules.preview(s, c)
	var ev := ProtoSliceRules.end_turn(s, c)
	assert_eq(var_to_str(pv), var_to_str(ev))
	var hits: Array = ev.filter(func(x): return x.type == "hit")
	assert_eq(hits.size(), 3, "three drones hit the decoy")
	for h in hits:
		assert_true(bool(h.get("absorbed", false)), "absorbed")
		assert_eq(int(h.cost), 0)
		assert_false(bool(h.destroyed), "never broken by a hit")
	assert_eq(s.hp, hp, "no HP lost")
	assert_eq(ev.filter(func(x): return x.type == "expire" and int(x.socket) == 2).size(), 1, "it goes after the hits")
	assert_eq(String(s.sockets[2].kind), "", "the socket is empty next turn")


func test_a_decoy_is_a_plain_one_hp_slice_with_the_switch_off() -> void:
	var c := _everything({"decoy_absorbs_all": false})
	var s := _board(c, ["decoy"], [_drone(c, 1, ProtoSliceState.INNER, 0), _drone(c, 2, ProtoSliceState.INNER, 0)])
	ProtoSliceRules.install(s, c, 0, 0)
	var hits: Array = ProtoSliceRules.end_turn(s, c).filter(func(x): return x.type == "hit")
	assert_true(bool(hits[0].destroyed))
	assert_eq(int(hits[1].cost), c.breach_cost, "the second hit lands on the empty socket")


# ------------------------------------------------------------------------------------------------ DRAW
func test_draw_is_free_and_draws_two_and_cannot_be_undone() -> void:
	var c := _everything()
	assert_eq(c.cost_of("draw"), 0)
	var s := _board(c, ["gun", "draw"])
	s.draw_pile = ["shield", "amp", "gun"]
	ProtoSliceRules.install(s, c, 0, 3)
	assert_eq(ProtoSliceRules.install(s, c, 0, -1), "", "DRAW plays with no target")
	assert_eq(s.hand, ["gun", "amp"], "two cards drawn")
	assert_eq(s.energy, c.energy_per_turn - 1, "free")
	assert_false(ProtoSliceRules.undo(s), "a draw can't be undone (the install before it stays too)")


# ------------------------------------------------------------------------------------------------ SWAP
func test_a_swap_discards_one_card_and_draws_one_once_a_turn() -> void:
	var c := _everything({"consistency": "swap"})
	var s := _board(c, ["amp", "gun", "harden"])
	s.draw_pile = ["extend", "shield"]
	var total := _cards(s)
	var energy := s.energy
	assert_eq(ProtoSliceRules.swap(s, c, 0), "")
	assert_eq(s.hand, ["gun", "harden", "shield"], "AMP out, the top card in")
	assert_eq(s.discard.back(), "amp")
	assert_eq(s.energy, energy, "free")
	assert_eq(_cards(s), total)
	assert_ne(ProtoSliceRules.swap(s, c, 0), "", "once a turn")
	assert_false(ProtoSliceRules.undo(s), "a swap can't be undone")
	ProtoSliceRules.end_turn(s, c)
	assert_eq(ProtoSliceRules.why_not_consistency(s, c, 0), "", "open again next turn")


func test_a_one_energy_cycle_costs_energy_and_has_no_turn_limit() -> void:
	var c := _everything({"consistency": "swap", "swap_cost": 1, "swaps_per_turn": 0})
	var s := _board(c, ["amp", "gun", "harden"])
	s.energy = 2
	assert_eq(ProtoSliceRules.swap(s, c, 0), "")
	assert_eq(ProtoSliceRules.swap(s, c, 0), "")
	assert_eq(s.energy, 0)
	assert_ne(ProtoSliceRules.swap(s, c, 0), "", "no energy left")


func test_a_swap_is_refused_in_a_fight_without_it() -> void:
	var c := _everything({"consistency": ""})
	var s := _board(c, ["amp"])
	assert_ne(ProtoSliceRules.swap(s, c, 0), "")
	assert_true(ProtoSliceRules.consistency_moves(s, c).is_empty())


# ------------------------------------------------------------------------------------------------ REDRAW
func test_a_redraw_draws_a_new_hand_once_a_fight() -> void:
	var c := _everything({"consistency": "redraw"})
	var s := _board(c, ["amp", "harden", "charge"])
	s.draw_pile = ["gun", "shield", "gun", "sweep"]
	var total := _cards(s)
	assert_eq(ProtoSliceRules.redraw(s, c), "")
	assert_eq(s.hand, ["sweep", "gun", "shield"])
	assert_eq(_cards(s), total)
	ProtoSliceRules.end_turn(s, c)
	assert_ne(ProtoSliceRules.redraw(s, c), "", "once a fight")


# ------------------------------------------------------------------------------------------------ KEEP
func test_a_kept_card_stays_in_hand_and_the_hand_fills_around_it() -> void:
	var c := _everything({"consistency": "keep"})
	var s := _board(c, ["sweep", "gun", "amp"])
	assert_eq(ProtoSliceRules.toggle_keep(s, c, 0), "")
	assert_eq(ProtoSliceRules.kept_cards(s), ["sweep"])
	assert_true(ProtoSliceRules.undo(s), "a keep mark is undone like a card")
	assert_true(s.keep.is_empty())
	ProtoSliceRules.toggle_keep(s, c, 0)
	ProtoSliceRules.toggle_keep(s, c, 2)
	assert_eq(s.keep, ["amp"], "with one kept, the mark moves")
	ProtoSliceRules.toggle_keep(s, c, 2)
	assert_true(s.keep.is_empty(), "a second press unmarks")
	ProtoSliceRules.toggle_keep(s, c, 0)
	var pv := ProtoSliceRules.preview(s, c)
	var ev := ProtoSliceRules.end_turn(s, c)
	assert_eq(var_to_str(pv), var_to_str(ev), "a keep mark changes nothing on the board")
	assert_eq(s.hand[0], "sweep", "the kept card is still in hand")
	assert_eq(s.hand.size(), c.hand_size, "the hand drew up to its size around it")
	assert_true(s.keep.is_empty(), "marks last one END TURN")


func test_playing_a_kept_card_drops_its_mark() -> void:
	var c := _everything({"consistency": "keep"})
	var s := _board(c, ["gun", "shield"])
	ProtoSliceRules.toggle_keep(s, c, 0)
	ProtoSliceRules.install(s, c, 0, 1)
	assert_true(ProtoSliceRules.kept_cards(s).is_empty(), "the GUN was played: nothing kept")
