extends GutTest
## Slice prototype P2, PROTO2f (docs/design/proto/SLICE_PROTO.md, SLICE_PROTO_TUNING.md PROTO2f): the whole card pool
## behind deck_counts, the card calls (HARDEN cost, DECOY, SWEEP, DRAW), the hand floor lever and the shipped fights
## (fight list, themed fight-2 decks). Preview equals the real END TURN for every shipped fight and every card variant.

const LINES := 120

var hard: ProtoSliceConfig


func before_all() -> void:
	hard = ProtoSliceConfig.load_fight("hard")


func _with(base: ProtoSliceConfig, sets: Dictionary) -> ProtoSliceConfig:
	var c: ProtoSliceConfig = base.duplicate(true)
	for k in sets:
		c.set(k, sets[k])
	return c


## Fight 2 with every card of the pool, two of each (the "everything" study deck).
func _everything() -> ProtoSliceConfig:
	var d: Dictionary = {}
	for k in ProtoSliceRules.KINDS:
		d[k] = 2
	return _with(hard, {"deck_counts": d})


func _random_cards(s: ProtoSliceState, c: ProtoSliceConfig, rng: RandomNumberGenerator, n: int) -> void:
	for k in n:
		var ps := ProtoSliceRules.legal_plays(s, c)
		if ps.is_empty():
			return
		var p: Dictionary = ps[rng.randi_range(0, ps.size() - 1)]
		assert_eq(ProtoSliceRules.install(s, c, int(p.hand_index), int(p.socket)), "", "a legal play plays")


func _slices_in(c: ProtoSliceConfig, hand: Array) -> int:
	var n := 0
	for k in hand:
		n += int(not c.is_buff(String(k)))
	return n


## Every config the preview test covers: every shipped fight, the everything deck, the hand floor, and each card variant
## measured in PROTO2f.
func _configs() -> Array:
	var out: Array = []
	for name in ProtoSliceConfig.FIGHTS:
		out.append(ProtoSliceConfig.load_fight(name))
	var every := _everything()
	out.append(every)
	out.append(_with(every, {"min_slice_cards": 3}))
	var costs: Dictionary = every.card_costs.duplicate()
	costs["sweep"] = 2
	costs["decoy"] = 1
	costs["draw"] = 0
	costs["harden"] = 0
	out.append(_with(every, {"card_costs": costs, "draw_cards": 1}))
	return out


# ------------------------------------------------------------------------------------------------ preview == resolve
func test_preview_equals_resolve_for_every_shipped_fight_and_card_variant() -> void:
	var configs := _configs()
	var ci := 0
	for c in configs:
		var rng := RandomNumberGenerator.new()
		var mismatches := 0
		for i in LINES / configs.size() + 4:
			rng.seed = 9700 + i + 1000 * ci
			var s := ProtoSliceRules.fight_from_seed(c, 500 + i)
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


# ------------------------------------------------------------------------------------------------ hand floor
func test_the_hand_floor_draws_at_least_n_slice_cards_each_turn() -> void:
	for floor_n in [2, 3]:
		var c := _with(_everything(), {"min_slice_cards": floor_n})
		var short := 0
		var turns := 0
		for i in 20:
			var s := ProtoSliceRules.fight_from_seed(c, 800 + i)
			var rng := RandomNumberGenerator.new()
			rng.seed = 40 + i
			while s.outcome == "" and s.turn < 12:
				turns += 1
				assert_eq(s.hand.size(), c.hand_size, "the floor never shortens the hand")
				short += int(_slices_in(c, s.hand) < floor_n)
				_random_cards(s, c, rng, 3)
				ProtoSliceRules.end_turn(s, c)
		assert_gt(turns, 50)
		assert_eq(short, 0, "floor %d: every hand holds %d slice cards" % [floor_n, floor_n])


func test_the_hand_floor_is_off_at_zero_and_deterministic() -> void:
	var every := _everything()
	var a := ProtoSliceRules.fight_from_seed(every, 77)
	var b := ProtoSliceRules.fight_from_seed(_with(every, {"min_slice_cards": 0}), 77)
	assert_eq(a.hand, b.hand, "floor 0 draws exactly as before")
	var f := _with(every, {"min_slice_cards": 3})
	var x := ProtoSliceRules.fight_from_seed(f, 78)
	var y := ProtoSliceRules.fight_from_seed(f, 78)
	for t in 4:
		assert_eq(x.hand, y.hand, "same seed, same floored hands")
		ProtoSliceRules.end_turn(x, f)
		ProtoSliceRules.end_turn(y, f)


func test_the_hand_floor_stops_when_the_deck_has_too_few_slices() -> void:
	var c := _with(hard, {"deck_counts": {"gun": 1, "amp": 6, "harden": 6}, "min_slice_cards": 3})
	var s := ProtoSliceRules.fight_from_seed(c, 5)
	assert_eq(s.hand.size(), c.hand_size, "the hand still fills")
	assert_eq(_slices_in(c, s.hand), 1, "the one slice card is in it")


# ------------------------------------------------------------------------------------------------ fights
func test_every_fight_in_the_list_loads_and_starts() -> void:
	# PROTO2g: the fight button cycles fight 1 / fight 2; fight 2's decks are the rest of FIGHTS.
	assert_eq(ProtoSliceConfig.FIGHT_ORDER.size() + ProtoSliceConfig.DECKS.size() - 1, ProtoSliceConfig.FIGHTS.size(),
			"every config is a fight or a fight-2 deck")
	for name in ProtoSliceConfig.FIGHTS:
		assert_true(ProtoSliceConfig.FIGHTS.has(name), name)
		var c := ProtoSliceConfig.load_fight(name)
		assert_not_null(c, name)
		var s := ProtoSliceRules.fight_from_seed(c, 3)
		assert_eq(s.hand.size(), c.hand_size, "%s draws its hand" % name)
		assert_eq(s.hp, c.start_hp)
		for k in c.deck_counts:
			assert_true(ProtoSliceRules.KINDS.has(String(k)), "%s: %s is a known card" % [name, k])
			assert_true(c.is_buff(String(k)) or c.slice_hp.has(k), "%s: slice %s has its HP" % [name, k])
