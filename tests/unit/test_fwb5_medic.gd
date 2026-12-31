extends GutTest
## FWB5: FIELD MEDIC rework (engine v18, ENGINE_ORDER F). On a corp wedge it is a one-turn corp mode (sd = 2, reads HEAL, cleared at
## the turn end, SOLDER does nothing there); on your wedge the buff is followed at once by one base HEAL (like FIRE NOW).
## INTAKE board of test_fwb2_cards: slots (owner type) 0 PA, 1 CA, 2 CD, 3 PD, 4 PH, 5 CS, 6 PA, 7 CA, 8 CH, 9 PS, 10 PD, 11 CS.

var _c: FwContent = null


func before_all() -> void:
	_c = FwContent.shared()


func _fight() -> FwState:
	var deck := PackedStringArray()
	for q in range(10):
		deck.append("AMP")
	var s: FwState = FwFight.new_fight(_c, "intake", 1, "virus", deck, "")
	for w in s.wedges:
		for k in _c.status_ids:
			w.st[k] = 0
		w.b = PackedStringArray()
		w.fl = false
	s.hand.clear()
	return s


func _play(s: FwState, k: String, slot: int) -> bool:
	s.hand = [k]
	s.energy = 99
	return FwPlay.play(s, _c, 0, slot)


func _hurt(s: FwState, owner: String) -> int:
	var sum: int = 0
	for w in s.wedges:
		if w.o == owner and not w.core:
			w.hp = 3
			sum += w.hp
	return sum


func _hp_sum(s: FwState, owner: String) -> int:
	var sum: int = 0
	for w in s.wedges:
		if w.o == owner and not w.core:
			sum += w.hp
	return sum


# ---- a corp wedge ------------------------------------------------------------------------------------------------------

func test_medic_on_a_corp_wedge_is_a_heal_this_turn_and_wall_mode_stays_a_defend() -> void:
	var s := _fight()
	s.hand = ["MEDIC", "WALLMODE"]
	s.energy = 99
	assert_true(FwPlay.can_play(s, _c, 0, 1), "a corp attack wedge may take it")
	assert_true(FwPlay.play(s, _c, 0, 1))
	assert_eq(s.wedges[1].sd, 2)
	assert_eq(FwResolver.info(s, _c, 1).type_name, "HEAL")
	assert_false(FwPlay.can_play(s, _c, 0, 1), "no second corp mode on the same wedge")
	assert_true(FwPlay.play(s, _c, 0, 7))
	assert_eq(s.wedges[7].sd, 1)
	assert_eq(FwResolver.info(s, _c, 7).type_name, "DEFEND")
	assert_eq(FwFight.digest(s)[27][1][1][14], 2, "the board row says FIELD MEDIC")
	assert_eq(FwFight.digest(s)[27][1][7][14], 1, "and WALL MODE")


func test_medic_cannot_go_on_a_corp_heal_wedge() -> void:
	var s := _fight()
	s.hand = ["MEDIC"]
	s.energy = 99
	assert_false(FwPlay.can_play(s, _c, 0, 8), "slot 8 is already a corp HEAL")


func test_the_corp_medic_is_cleared_at_the_turn_end_and_the_corp_wedge_heals_its_side() -> void:
	var s := _fight()
	_hurt(s, "C")
	assert_true(_play(s, "MEDIC", 1))
	var before: int = _hp_sum(s, "C")
	FwResolver.act(s, _c, 1, FwResolver.info(s, _c, 1), [], false, 0)
	assert_gt(_hp_sum(s, "C"), before, "the wedge heals its own side")
	assert_eq(s.wedges[1].sd, 2)
	FwResolver.end_turn(s, _c)
	for w in s.wedges:
		assert_eq(w.sd, 0, "cleared with the turn")


func test_solder_does_nothing_for_a_medic_on_a_corp_wedge() -> void:
	var s := _fight()
	s.powers["SOLDER"] = 1
	assert_true(_play(s, "MEDIC", 1))
	assert_eq(s.wedges[1].t, "ATTACK", "the type is not changed")
	assert_eq(s.wedges[1].sd, 2)


# ---- your wedge --------------------------------------------------------------------------------------------------------

func test_medic_on_your_wedge_heals_at_once_and_the_buff_stays() -> void:
	var s := _fight()
	var before: int = _hurt(s, "P")
	assert_true(_play(s, "MEDIC", 0))
	assert_gt(_hp_sum(s, "P"), before, "one base HEAL happened now")
	assert_true(s.wedges[0].b.has("MEDIC"), "the buff stays for the turn")
	assert_eq(s.wedges[0].t, "ATTACK", "no SOLDER: the type is unchanged")
	assert_eq(s.discard_pile.count("MEDIC"), 1)


func test_the_heal_now_ignores_the_wedges_other_buffs() -> void:
	var s := _fight()
	s.wedges[0].b.append("OVERCLOCK")
	var before: int = _hurt(s, "P")
	var s2 := _fight()
	var before2: int = _hurt(s2, "P")
	assert_true(_play(s, "MEDIC", 0))
	assert_true(_play(s2, "MEDIC", 0))
	assert_eq(_hp_sum(s, "P") - before, _hp_sum(s2, "P") - before2, "OVERCLOCK does not repeat the heal now")


func test_medic_with_solder_changes_the_type_pushes_no_buff_and_heals_now() -> void:
	var s := _fight()
	s.powers["SOLDER"] = 1
	var before: int = _hurt(s, "P")
	assert_true(_play(s, "MEDIC", 0))
	assert_eq(s.wedges[0].t, "HEAL")
	assert_false(s.wedges[0].b.has("MEDIC"))
	assert_gt(_hp_sum(s, "P"), before)


func test_a_jammed_wedge_spends_a_jam_instead_of_healing_now() -> void:
	var s := _fight()
	s.wedges[0].st["JAM"] = 2
	var before: int = _hurt(s, "P")
	assert_true(_play(s, "MEDIC", 0))
	assert_eq(_hp_sum(s, "P"), before, "nothing healed")
	assert_eq(int(s.wedges[0].st["JAM"]), 1, "one JAM spent")
	assert_true(s.wedges[0].b.has("MEDIC"))


func test_a_just_taken_wedge_does_not_heal_now_but_keeps_the_buff() -> void:
	var s := _fight()
	s.wedges[0].fl = true
	var before: int = _hurt(s, "P")
	assert_true(_play(s, "MEDIC", 0))
	assert_eq(_hp_sum(s, "P"), before)
	assert_true(s.wedges[0].b.has("MEDIC"))
	assert_true(s.wedges[0].fl, "just taken stays when nothing acts")


func test_the_heal_now_clears_just_taken_on_your_wedges() -> void:
	var s := _fight()
	s.wedges[3].fl = true
	_hurt(s, "P")
	assert_true(_play(s, "MEDIC", 0))
	assert_false(s.wedges[3].fl)


# ---- forecast ----------------------------------------------------------------------------------------------------------

func test_the_forecast_equals_the_result_with_a_corp_and_an_own_medic() -> void:
	var s := _fight()
	s.wedges[1].hp = 3
	s.wedges[7].hp = 3
	_hurt(s, "P")
	assert_true(_play(s, "MEDIC", 1))
	assert_true(_play(s, "MEDIC", 6))
	var fc: Dictionary = FwResolver.forecast(s, _c)
	var real: Dictionary = FwResolver.end_turn(s, _c)
	assert_eq(JSON.stringify(fc["board"]), JSON.stringify(real["board"]), "forecast board = result")
	assert_eq(JSON.stringify(fc["events"]), JSON.stringify(real["events"]), "forecast events = result")
