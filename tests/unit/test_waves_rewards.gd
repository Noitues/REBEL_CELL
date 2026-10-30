extends GutTest
## S4 reward slices (GDD 2.6: BULWARK, THORN, RAILGUN) and the Bug card (GDD 6: 0 RAM, takes its draw with no
## replacement, drains 1 RAM that turn, exhausts).

var _rules: WavesRules
var _cfg: WavesConfigData


func before_all() -> void:
	_rules = WavesRules.load_default()
	_cfg = _rules.config


func _stream(seed_value: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed_value
	return r


## The Breaker's rules with tower slice `index` refitted to the reward slice `kind`.
func _refit(index: int, kind: StringName) -> WavesRules:
	var cls := WavesClassData.new()
	cls.id = _rules.class_data.id
	cls.starting_deck = _rules.class_data.starting_deck
	cls.ram_per_turn = _rules.class_data.ram_per_turn
	cls.run_hp = _rules.class_data.run_hp
	var tower: Array[WavesSliceData] = []
	tower.assign(_rules.class_data.tower)
	for s in _cfg.reward_slices:
		if s.kind == kind:
			tower[index] = s
	cls.tower = tower
	return WavesRules.make(_cfg, cls)


func _bench(rules: WavesRules) -> WavesState:
	var s := WavesResolver.create_fight(rules, &"router", false, rules.class_data.run_hp, _stream(5))
	for r in s.rings:
		r.units.clear()
		r.wave = -1
	s.steps.fill(0)
	WavesResolver.begin_turn(s, rules, _stream(6))
	return s


func _put(s: WavesState, rules: WavesRules, ring: int, kind: StringName, width: int, sector: int) -> WavesUnitState:
	var u := WavesResolver.make_unit(s.next_uid, kind, width, sector, rules)
	s.next_uid += 1
	s.rings[ring].units.append(u)
	return u


# --- reward slices -------------------------------------------------------------------------------------------------

func test_reward_slices_load_validate_and_are_registered() -> void:
	assert_eq(_cfg.validate().size(), 0)
	var kinds: Array[StringName] = []
	for s in _cfg.reward_slices:
		kinds.append(s.kind)
	assert_eq(kinds, [&"bulwark", &"thorn", &"railgun"])
	for k in kinds:
		assert_not_null(_rules.slice(k), "%s is looked up" % k)
	var bul := _rules.slice(&"bulwark")
	var shield := _rules.slice(&"shield")
	assert_eq([bul.role, bul.block, bul.thorn], [WavesSliceData.Role.SHIELD, shield.block + 1, 0], "BULWARK: a shield with +1 block")
	var th := _rules.slice(&"thorn")
	assert_eq([th.role, th.block, th.thorn], [WavesSliceData.Role.SHIELD, shield.block, 1], "THORN: a shield that deals 1 back")
	var rg := _rules.slice(&"railgun")
	assert_eq([rg.role, rg.shots], [WavesSliceData.Role.GUN, 3], "RAILGUN: 3 shots")


func test_bulwark_blocks_one_more_than_a_shield() -> void:
	for pair in [[&"shield", 2], [&"bulwark", 3]]:
		var rules := _refit(1, pair[0]) if pair[0] != &"shield" else _rules
		var s := _bench(rules)
		var u := _put(s, rules, 0, &"payload", 1, 1)
		var ev := WavesDamage.land_on_slice(s, u, 1, 3, 0, PackedInt32Array(), rules)
		assert_eq(ev["blocked"], pair[1], "%s blocks %d of a 3-hit" % [pair[0], pair[1]])
		assert_eq(ev["to_hp"], 3 - int(pair[1]))
		assert_eq(s.run_hp, rules.class_data.run_hp - (3 - int(pair[1])))
		assert_eq(s.tower[1].hp, 1, "a landing chips the slice by 1")


func test_thorn_deals_one_back_only_when_it_blocks() -> void:
	var rules := _refit(1, &"thorn")
	var s := _bench(rules)
	var u := _put(s, rules, 0, &"worm", 1, 1)
	var hp0 := u.hp
	var ev := WavesDamage.land_on_slice(s, u, 1, 2, 0, PackedInt32Array(), rules)
	assert_eq(ev["thorn"], 1)
	assert_eq(u.hp, hp0 - 1, "the blocked unit takes 1")
	assert_eq(s.dealt, 1, "thorn damage counts as dealt")
	# a braced slice blocks nothing (the landing is cancelled): no thorn
	var s2 := _bench(rules)
	var u2 := _put(s2, rules, 0, &"worm", 1, 1)
	s2.brace[1] = 1
	assert_eq(WavesDamage.land_on_slice(s2, u2, 1, 2, 0, PackedInt32Array(), rules)["thorn"], 0)
	assert_eq(u2.hp, hp0)
	# a broken slice blocks nothing: no thorn
	var s3 := _bench(rules)
	var u3 := _put(s3, rules, 0, &"worm", 1, 1)
	s3.tower[1].hp = 0
	assert_eq(WavesDamage.land_on_slice(s3, u3, 1, 2, 0, PackedInt32Array(), rules)["thorn"], 0)
	# a plain SHIELD never deals damage back
	var s4 := _bench(_rules)
	var u4 := _put(s4, _rules, 0, &"worm", 1, 1)
	WavesDamage.land_on_slice(s4, u4, 1, 2, 0, PackedInt32Array(), _rules)
	assert_eq(u4.hp, hp0)


func test_thorn_can_kill_the_unit_that_lands_and_the_preview_matches() -> void:
	var rules := _refit(1, &"thorn")
	var s := _bench(rules)
	var u := _put(s, rules, 0, &"packet", 1, 1)
	u.hp = 1
	var pv := WavesForecast.preview_end(s, rules, WavesAction.end())
	var live := s.duplicate_state()
	WavesResolver.end_turn(live, rules, PackedInt32Array(), -1)
	assert_eq(pv["state"].state_hash(), live.state_hash(), "END TURN preview == result with a THORN")
	assert_eq(pv["dealt"], live.dealt)


func test_railgun_fires_three_shots_at_end_turn() -> void:
	var rules := _refit(0, &"railgun")
	var s := _bench(rules)
	_put(s, rules, 0, &"worm", 1, 0)
	var ev := WavesResolver.end_turn(s, rules, PackedInt32Array(), -1)
	var shots := 0
	for e in ev:
		if e["type"] == "fire" and e["slice"] == "railgun" and e["sector"] == 0:
			shots += 1
	assert_eq(shots, 3, "RAILGUN fires 3")
	var base := _bench(_rules)
	_put(base, _rules, 0, &"worm", 1, 0)
	var ev2 := WavesResolver.end_turn(base, _rules, PackedInt32Array(), -1)
	var burst := 0
	for e in ev2:
		if e["type"] == "fire" and e["slice"] == "burst" and e["sector"] == 0:
			burst += 1
	assert_eq(burst, 2, "BURST fires 2")


# --- the Bug card --------------------------------------------------------------------------------------------------

func test_bug_card_data() -> void:
	var bug := _rules.card(_cfg.bug_kind)
	assert_not_null(bug)
	assert_eq([bug.ram, bug.amount, bug.effect], [0, 1, WavesCardData.Effect.BUG])
	var bad := WavesCardData.new()
	bad.kind = &"bad_bug"
	bad.effect = WavesCardData.Effect.BUG
	bad.ram = 1
	bad.amount = 1
	assert_false(bad.validate().is_empty(), "a Bug costs 0")
	bad.ram = 0
	bad.amount = 0
	assert_false(bad.validate().is_empty(), "a Bug drains at least 1")


func _bugged(bugs: int, draws: Array[StringName]) -> WavesState:
	var s := WavesResolver.create_fight(_rules, &"router", false, 30, _stream(3), bugs)
	assert_eq(s.draw_pile.count(_cfg.bug_kind), bugs, "the Bugs join the draw pile")
	WavesResolver.begin_turn_with_draws(s, _rules, draws)
	return s


func test_a_drawn_bug_takes_its_draw_drains_ram_and_exhausts() -> void:
	var one := _bugged(1, [&"bug", &"nudge", &"spin2", &"strike", &"shove"])
	assert_eq(one.hand.size(), 4, "the Bug took a draw and nothing replaced it")
	assert_eq(one.ram, _rules.class_data.ram_per_turn - 1, "drains 1 RAM this turn")
	assert_false(one.hand.has(_cfg.bug_kind) or one.discard.has(_cfg.bug_kind) or one.draw_pile.has(_cfg.bug_kind), "exhausted")
	var two := _bugged(2, [&"bug", &"bug", &"nudge", &"spin2", &"strike"])
	assert_eq([two.hand.size(), two.ram], [3, _rules.class_data.ram_per_turn - 2])
	var none := _bugged(2, [&"nudge", &"spin2", &"strike", &"shove", &"pull"])
	assert_eq([none.hand.size(), none.ram], [5, _rules.class_data.ram_per_turn], "an undrawn Bug costs nothing")
	assert_eq(none.draw_pile.count(_cfg.bug_kind), 2)


func test_a_bug_is_never_playable() -> void:
	var s := _bugged(1, [&"nudge", &"spin2", &"strike", &"shove", &"pull"])
	s.hand.append(_cfg.bug_kind)
	for a in WavesResolver.legal_plays(s, _rules):
		assert_ne(a.card, _cfg.bug_kind)


func test_bugs_exhaust_over_a_whole_fight_and_replay_matches() -> void:
	for sd in [1, 2, 3]:
		var sess := WavesSession.start(_rules, &"elite", false, 30, _stream(sd), 2)
		var seen := 0
		var guard := 0
		while not sess.is_over() and guard < 12:
			guard += 1
			var st := sess.state
			assert_false(st.hand.has(_cfg.bug_kind) or st.discard.has(_cfg.bug_kind), "a Bug is never in hand or discard")
			var drawn: int = sess.record[-1]["draws"].count("bug")
			seen += drawn
			assert_eq(st.hand.size(), _cfg.hand_size - drawn, "a Bug is not replaced")
			assert_eq(st.ram, _rules.class_data.ram_per_turn - drawn)
			assert_eq(st.draw_pile.count(_cfg.bug_kind), 2 - seen, "each Bug is drawn once")
			sess.act(sess.end_options()[0])
		var rec := sess.record.duplicate(true)
		var again := WavesSession.replay(_rules, &"elite", false, 30, _stream(sd), rec, 2)
		assert_eq(again.state.state_hash(), sess.state.state_hash(), "seed %d: a seeded replay with Bugs ends the same" % sd)
