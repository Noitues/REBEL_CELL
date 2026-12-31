extends GutTest
## Slice prototype P2, PROTO2d (docs/design/proto/SLICE_PROTO.md): the two fights (fight_easy.tres, fight_hard.tres),
## the other drone kinds and the player-side levers (LIFE slice lifetime, LOCK no replace, HOLD the slice holds its
## card). Preview equals the real END TURN per fight and per lever; each lever does what the sheet says.

const LINES := 200

var easy: ProtoSliceConfig
var hard: ProtoSliceConfig


func before_all() -> void:
	easy = ProtoSliceConfig.load_fight("easy")
	hard = ProtoSliceConfig.load_fight("hard")


func _with(base: ProtoSliceConfig, sets: Dictionary) -> ProtoSliceConfig:
	var c: ProtoSliceConfig = base.duplicate(true)
	for k in sets:
		c.set(k, sets[k])
	return c


## Every config the tests cover: both fights, and each lever on each fight.
func _configs() -> Array:
	var out: Array = []
	for base in [easy, hard]:
		out.append(base)
		out.append(_with(base, {"slice_life": {"gun": 2, "shield": 3}}))
		out.append(_with(base, {"replace_allowed": false}))
		out.append(_with(base, {"slice_holds_card": true}))
		out.append(_with(base, {"card_costs": {"gun": 2, "shield": 1}, "energy_per_turn": 3}))
		out.append(_with(base, {"drone_types": {"heavy": {"hp": 3, "hit": 1}, "brute": {"hp": 2, "hit": 2}},
				"wave_mix": {"heavy": 1, "brute": 1}, "mix_first_wave": 1}))
	return out


func _board(c: ProtoSliceConfig, hand: Array, enemies: Array = []) -> ProtoSliceState:
	var s := ProtoSliceRules.fight_from_seed(c, 5)
	s.enemies = []
	s.next_id = 100
	for e in enemies:
		s.enemies.append(e.duplicate())
	s.hand = hand.duplicate()
	s.energy = c.energy_per_turn
	return s


func _drone(c: ProtoSliceConfig, id: int, ring: int, sector: int, kind: String = "drone") -> Dictionary:
	return {"id": id, "ring": ring, "sector": sector, "hp": c.drone_hp_of(kind), "step": 0, "kind": kind}


func _random_cards(s: ProtoSliceState, c: ProtoSliceConfig, rng: RandomNumberGenerator, n: int) -> void:
	for k in n:
		var ps := ProtoSliceRules.legal_plays(s, c)
		if ps.is_empty():
			return
		var p: Dictionary = ps[rng.randi_range(0, ps.size() - 1)]
		assert_eq(ProtoSliceRules.install(s, c, int(p.hand_index), int(p.socket)), "", "a legal play plays")


# ------------------------------------------------------------------------------------------------ preview == resolve
func test_preview_equals_resolve_per_fight_and_per_lever() -> void:
	var ci := 0
	for c in _configs():
		var rng := RandomNumberGenerator.new()
		var mismatches := 0
		var untouched := 0
		var cards_kept := 0
		for i in LINES / 4:
			rng.seed = 7000 + i + 1000 * ci
			var s := ProtoSliceRules.fight_from_seed(c, 60 + i)
			var total := _cards(s, c)
			for t in rng.randi_range(0, 6):
				_random_cards(s, c, rng, 3)
				ProtoSliceRules.end_turn(s, c)
				if s.outcome != "":
					break
			if s.outcome != "":
				continue
			_random_cards(s, c, rng, rng.randi_range(0, 3))
			var before := s.signature()
			var pre := ProtoSliceRules.preview(s, c)
			if s.signature() != before:
				untouched += 1
			var real := ProtoSliceRules.end_turn(s, c)
			if var_to_str(pre) != var_to_str(real):
				mismatches += 1
			if _cards(s, c) != total:
				cards_kept += 1
		assert_eq(untouched, 0, "preview never changes the live state (config %d)" % ci)
		assert_eq(mismatches, 0, "preview == END TURN (config %d)" % ci)
		assert_eq(cards_kept, 0, "no card is ever lost or made (config %d)" % ci)
		ci += 1


## Cards in hand, draw pile, discard and (HOLD) held by slices.
func _cards(s: ProtoSliceState, c: ProtoSliceConfig) -> int:
	return s.hand.size() + s.draw_pile.size() + s.discard.size() + (_held(s) if c.slice_holds_card else 0)


func _held(s: ProtoSliceState) -> int:
	var n := 0
	for k in s.sockets:
		# A MIRROR's copy holds no card (PROTO2f).
		n += int(String(k.kind) != "" and not bool(k.get("copy", false)))
	return n


func test_same_seed_is_the_same_fight_in_each_fight() -> void:
	for c in [easy, hard]:
		var a := ProtoSliceRules.fight_from_seed(c, 77)
		var b := ProtoSliceRules.fight_from_seed(c, 77)
		assert_eq(a.signature(), b.signature())


# ------------------------------------------------------------------------------------------------ the fights
func test_the_fights_load_by_name_and_an_unknown_name_is_the_easy_fight() -> void:
	assert_not_null(easy)
	assert_not_null(hard)
	assert_ne(easy, hard)
	assert_eq(ProtoSliceConfig.load_fight("nope"), easy)


func test_drones_of_other_kinds_appear_from_the_mix_wave_on() -> void:
	var c := _with(easy, {"drone_types": {"heavy": {"hp": 3, "hit": 1}}, "wave_mix": {"heavy": 1}, "mix_first_wave": 1})
	var s := ProtoSliceRules.fight_from_seed(c, 21)
	for w in s.waves.size():
		var heavies: Array = (s.waves[w] as Array).filter(func(d): return String(d.kind) == "heavy")
		assert_eq(heavies.size(), 0 if w < 1 else 1, "wave %d" % w)
	for e in s.enemies:
		assert_eq(String(e.kind), "drone", "wave 1 is base drones only")


func test_a_fight_without_a_mix_rolls_the_same_waves_as_before() -> void:
	# The kind field is the only addition: sectors and steps match a mix-free roll of the same seed.
	var c := _with(easy, {"drone_types": {"heavy": {"hp": 3, "hit": 1}}})
	var a := ProtoSliceRules.fight_from_seed(easy, 31)
	var b := ProtoSliceRules.fight_from_seed(c, 31)
	assert_eq(var_to_str(a.waves), var_to_str(b.waves))


func test_a_heavy_drone_survives_two_shots_and_hits() -> void:
	var c := _with(easy, {"drone_types": {"heavy": {"hp": 3, "hit": 1}}})
	var s := _board(c, [], [_drone(c, 1, ProtoSliceState.OUTER, 0, "heavy")])
	s.sockets[0] = {"kind": "gun", "hp": 1, "life": 0}
	ProtoSliceRules.end_turn(s, c)
	assert_eq(int(s.enemy(1).hp), 2, "shot once on OUTER")
	var ev := ProtoSliceRules.end_turn(s, c)
	var hits := ev.filter(func(e): return e.type == "hit")
	assert_eq(hits.size(), 1, "shot again on INNER (1 HP left), it still hits")
	assert_true(bool(hits[0].destroyed), "and breaks the 1 HP gun")


func test_a_drone_that_hits_for_two_takes_two_slice_hp_or_twice_the_breach() -> void:
	var c := _with(easy, {"drone_types": {"brute": {"hp": 2, "hit": 2}}})
	var s := _board(c, [], [_drone(c, 1, ProtoSliceState.INNER, 0, "brute"), _drone(c, 2, ProtoSliceState.INNER, 1, "brute")])
	s.sockets[1] = {"kind": "shield", "hp": 2, "life": 0}
	var hp := s.hp
	var ev := ProtoSliceRules.end_turn(s, c)
	var hits := ev.filter(func(e): return e.type == "hit")
	assert_eq(int(hits[0].cost), 2 * c.breach_cost, "an empty socket costs twice the breach")
	assert_true(bool(hits[1].destroyed), "a full shield breaks")
	assert_eq(s.hp, hp - 2 * c.breach_cost)


# ------------------------------------------------------------------------------------------------ LIFE
func test_a_slice_with_a_lifetime_blocks_its_last_hit_then_expires() -> void:
	var c := _with(easy, {"slice_life": {"gun": 0, "shield": 2}})
	var s := _board(c, ["shield", "gun"])
	ProtoSliceRules.install(s, c, 0, 3)
	assert_eq(int(s.sockets[3].life), 2, "installed with its whole lifetime")
	var ev := ProtoSliceRules.end_turn(s, c)
	assert_true(ev.filter(func(e): return e.type == "expire").is_empty(), "1 END TURN left")
	assert_eq(int(s.sockets[3].life), 1)
	s.enemies = [_drone(c, 200, ProtoSliceState.INNER, 3)]
	ev = ProtoSliceRules.end_turn(s, c)
	var hit: Array = ev.filter(func(e): return e.type == "hit")
	assert_eq(int(hit[0].cost), 0, "it still blocks the hit of the END TURN it expires at")
	var exp: Array = ev.filter(func(e): return e.type == "expire")
	assert_eq(exp.size(), 1)
	assert_eq(int(exp[0].socket), 3)
	assert_eq(String(s.sockets[3].kind), "", "then the socket is empty")


func test_a_slice_without_a_lifetime_never_expires() -> void:
	var c := _with(easy, {"slice_life": {"gun": 2, "shield": 0}})
	var s := _board(c, ["shield"])
	for w in s.waves.size():
		s.waves[w] = []
	ProtoSliceRules.install(s, c, 0, 1)
	for t in 4:
		ProtoSliceRules.end_turn(s, c)
	assert_eq(String(s.sockets[1].kind), "shield")


func test_replacing_a_slice_restarts_its_lifetime() -> void:
	var c := _with(easy, {"slice_life": {"gun": 3, "shield": 3}})
	var s := _board(c, ["gun", "gun"])
	ProtoSliceRules.install(s, c, 0, 2)
	s.sockets[2].life = 1
	ProtoSliceRules.install(s, c, 0, 2)
	assert_eq(int(s.sockets[2].life), 3)


# ------------------------------------------------------------------------------------------------ LOCK
func test_with_lock_a_card_goes_only_into_an_empty_socket() -> void:
	var c := _with(easy, {"replace_allowed": false})
	var s := _board(c, ["gun", "shield"])
	assert_eq(ProtoSliceRules.install(s, c, 0, 0), "")
	assert_ne(ProtoSliceRules.install(s, c, 0, 0), "", "a filled socket can't be replaced")
	assert_eq(String(s.sockets[0].kind), "gun")
	for p in ProtoSliceRules.legal_plays(s, c):
		assert_ne(int(p.socket), 0, "no legal play targets the filled socket")


# ------------------------------------------------------------------------------------------------ HOLD
func test_with_hold_the_card_stays_with_its_slice_until_it_leaves() -> void:
	var c := _with(easy, {"slice_holds_card": true, "slice_life": {"gun": 0, "shield": 1}})
	var s := _board(c, ["gun", "gun", "shield"])
	s.discard = []
	ProtoSliceRules.install(s, c, 0, 0)
	assert_eq(s.discard.size(), 0, "the card stays with the slice")
	ProtoSliceRules.install(s, c, 0, 0)
	assert_eq(s.discard, ["gun"], "a replaced slice's card goes to the discard")
	s.energy = 5
	ProtoSliceRules.install(s, c, 0, 1)
	s.enemies = [_drone(c, 300, ProtoSliceState.INNER, 0)]
	s.draw_pile = ["gun", "gun", "gun", "gun", "gun", "gun"]
	ProtoSliceRules.end_turn(s, c)
	# The gun in socket 0 broke and the shield in socket 1 expired: both cards went to the discard before the draw.
	assert_eq(String(s.sockets[0].kind), "")
	assert_eq(String(s.sockets[1].kind), "")
	assert_eq(s.discard.count("shield"), 1)
	assert_eq(s.discard.count("gun"), 2)


func test_the_shields_deck_ships_one_decoy_at_one_energy() -> void:
	# PROTO4 item D (designer 2026-11-05 "Yes add decoy"): DECOY goes into the shields deck (block and hold).
	var cfg := ProtoSliceConfig.load_fight(ProtoSliceConfig.deck_fight("shields"))
	assert_eq(int(cfg.deck_counts.get("decoy", 0)), 1)
	assert_eq(cfg.cost_of("decoy"), 1)
	assert_true(cfg.decoy_absorbs_all)
	var s := ProtoSliceRules.fight_from_seed(cfg, 3)
	assert_eq((s.hand + s.draw_pile).count("decoy"), 1, "the card is in the deck")
