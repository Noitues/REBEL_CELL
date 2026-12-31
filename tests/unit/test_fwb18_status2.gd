extends GutTest
## FWB18: status phase 2 (engine v22): CORRODE (a wedge gains no block; the block places go through one function), THORNS (a wedge that hits
## it takes the count; both fade 1 at the tick), a DEFEND cleanses before its block lands, THORNS does not count as a status, and the v22b
## elite inputs (corp health bonus, earlier enrage). INTAKE board of test_fwb2_cards: 0 PA, 1 CA, 2 CD, 3 PD, 4 PH, 5 CS ... health 8.

const CORRODE := "CORRODE"
const THORNS := "THORNS"

var _c: FwContent = null


func before_all() -> void:
	_c = FwContent.shared()


func _fight(opt: Dictionary = {}) -> FwState:
	var deck := PackedStringArray()
	for q in range(10):
		deck.append("AMP")
	var s: FwState = FwFight.new_fight(_c, "intake", 1, "virus", deck, "", -1, opt)
	for w in s.wedges:
		for k in _c.status_ids:
			w.st[k] = 0
		w.b = PackedStringArray()
	s.hand.clear()
	return s


func _act(s: FwState, slot: int) -> int:
	return FwResolver.act(s, _c, slot, FwResolver.info(s, _c, slot), [], false, 0)


func _player_block(s: FwState) -> int:
	var n: int = 0
	for w in s.wedges:
		if w.o == FwFight.OWNER_PLAYER:
			n += w.blk
	return n


func _corrode_all(s: FwState) -> void:
	for w in s.wedges:
		w.st[CORRODE] = 2


func test_the_v22_content_is_there() -> void:
	assert_true(_c.cards.has("CORRODE") and _c.cards.has("THORNS"))
	assert_eq((_c.cards["THORNS"] as FwCardData).only_on, "DEFEND")
	assert_true((_c.cards["CORRODE"] as FwCardData).is_status)
	assert_eq(int(_c.statuses[THORNS].helps), 1)
	assert_eq(int(_c.statuses[THORNS].reading), 0)
	assert_eq(int(_c.statuses[CORRODE].reading), 1)
	assert_eq(_c.cfg.thorns, 1)


func test_a_corroded_wedge_gains_no_block_and_keeps_what_it_holds() -> void:
	var s: FwState = _fight()
	_act(s, 3)
	assert_gt(_player_block(s), 0, "a DEFEND gives block")
	var t: FwState = _fight()
	_corrode_all(t)
	_act(t, 3)
	assert_eq(_player_block(t), 0, "CORRODE: no block gained")
	var u: FwState = _fight()
	u.wedges[4].blk = 3
	u.wedges[4].st[CORRODE] = 2
	_act(u, 3)
	assert_eq(u.wedges[4].blk, 3, "block it already holds stays")


func test_a_defend_holding_corrode_cleanses_before_the_block_lands() -> void:
	var s: FwState = _fight()
	_corrode_all(s)
	s.wedges[3].b.append(CORRODE)
	_act(s, 3)
	assert_gt(_player_block(s), 0, "the cleanse comes first, so the block lands")
	for w in s.wedges:
		if w.o == FwFight.OWNER_PLAYER and w.blk > 0:
			assert_eq(int(w.st[CORRODE]), 0)


func test_fortify_goes_through_the_block_gate() -> void:
	var s: FwState = _fight()
	s.wedges[4].st[CORRODE] = 1
	s.hand = ["FORTIFY"]
	s.energy = 9
	assert_true(FwPlay.play(s, _c, 0, 4))
	assert_eq(s.wedges[4].blk, 0)
	assert_eq(s.wedges[4].kb, 0)


func test_a_wedge_that_hits_thorns_takes_the_count() -> void:
	var s: FwState = _fight()
	s.wedges[1].st[THORNS] = 2
	var hp0: int = s.wedges[0].hp
	_act(s, 0)
	assert_eq(s.wedges[0].hp, hp0 - 2, "the attacker takes THORNS")
	var s2: FwState = _fight()
	s2.wedges[1].st[THORNS] = 2
	s2.wedges[0].blk = 5
	_act(s2, 0)
	assert_eq(s2.wedges[0].hp, 8 - 2, "block does not stop it")


func test_a_defend_holding_thorns_gives_each_guarded_ally_thorns() -> void:
	var s: FwState = _fight()
	s.wedges[3].b.append(THORNS)
	_act(s, 3)
	var n: int = 0
	for w in s.wedges:
		if w.o == FwFight.OWNER_PLAYER and w.blk > 0:
			assert_eq(int(w.st[THORNS]), _c.cfg.thorns)
			n += 1
	assert_gt(n, 0)


## FWB22 (engine v23): a DEFEND gives thorns x the number of THORNS cards it holds.
func test_a_defend_holding_two_thorns_gives_twice_the_thorns() -> void:
	var s: FwState = _fight()
	s.wedges[3].b.append(THORNS)
	s.wedges[3].b.append(THORNS)
	assert_eq(FwResolver.info(s, _c, 3).thorns, 2, "info().thorns is the count")
	_act(s, 3)
	var n: int = 0
	for w in s.wedges:
		if w.o == FwFight.OWNER_PLAYER and w.blk > 0:
			assert_eq(int(w.st[THORNS]), mini(_c.cfg.st_max, 2 * _c.cfg.thorns))
			n += 1
	assert_gt(n, 0)


func test_thorns_is_not_a_status_for_the_kind_count() -> void:
	var w: FwWedge = _fight().wedges[4]
	w.st[THORNS] = 3
	assert_eq(FwResolver.kinds(_c, w), 0)
	w.st[CORRODE] = 1
	assert_eq(FwResolver.kinds(_c, w), 1)


func test_both_fade_by_one_at_the_tick() -> void:
	var s: FwState = _fight()
	s.wedges[4].st[CORRODE] = 2
	s.wedges[4].st[THORNS] = 2
	FwResolver.end_turn(s, _c)
	assert_eq(int(s.wedges[4].st[CORRODE]), 1)
	assert_eq(int(s.wedges[4].st[THORNS]), 1)


func test_the_elite_inputs_add_corp_health_and_enrage_earlier() -> void:
	var base: FwState = _fight()
	var hard: FwState = _fight({"corp_hp_bonus": 2, "enrage_shift": 3})
	for i in range(base.wedges.size()):
		if base.wedges[i].o == FwFight.OWNER_CORP:
			assert_eq(hard.wedges[i].hp, base.wedges[i].hp + 2)
			assert_eq(hard.wedges[i].max_hp, base.wedges[i].max_hp + 2)
		else:
			assert_eq(hard.wedges[i].hp, base.wedges[i].hp)
	base.turn = 7
	hard.turn = 7
	assert_eq(FwFight.enrage_of(_c, hard), FwFight.enrage_of(_c, base) + 3)
	assert_eq(hard.copy().enrage_shift, 3, "a copy keeps the inputs")
	assert_eq(FwFight.digest(_fight())[27], FwFight.digest(_fight({"corp_hp_bonus": 0}))[27], "off = the same fight")
