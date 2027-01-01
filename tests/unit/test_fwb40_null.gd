extends GutTest
## FWB40 (engine v28, ENGINE_ORDER N): the corp's script changes a wedge of yours for one turn. STERILE FIELD nulls an ATTACK wedge from turn 3
## (NULL = sd 5: no action, no event, no status; a mode card of yours on it ends it), DIALYSIS LOOP forces a HEAL on one. Forecast == result,
## seeded replays equal. The golden fights (test_fwb1_golden) replay the racks themselves.

var _c: FwContent = null


func before_all() -> void:
	_c = FwContent.shared()


func _starter() -> PackedStringArray:
	return PackedStringArray(["AMP", "AMP", "AMP", "RANGE", "RANGE", "RANGE", "OVERCLOCK", "SPIKE", "SPIKE", "VIRUS"])


func _fight_at(enemy: String, turn: int, seed_value: int = 5) -> FwState:
	var s: FwState = FwFight.new_fight(_c, enemy, seed_value, "virus", _starter())
	while s.turn < turn:
		FwFight.advance(s, _c)
	return s


func test_a_sterile_field_nulls_one_of_your_attack_wedges_from_turn_3() -> void:
	var early: FwState = _fight_at("sterile", 2)
	for w in early.wedges:
		assert_eq(w.sd, 0, "no change before turn 3")
	var s: FwState = _fight_at("sterile", 3)
	assert_eq(s.wedges[0].o, "P")
	assert_eq(s.wedges[0].sd, 5, "slot 0 is NULL on turn 3")
	var inf: FwActInfo = FwResolver.info(s, _c, 0)
	assert_eq(inf.type_name, "NULL")
	assert_eq(s.wedges[0].t, "ATTACK", "its own type is kept")
	assert_true(FwResolver.state_names(s, _c, 0).has("CONVERTED"))
	var s4: FwState = _fight_at("sterile", 4)
	assert_eq(s4.wedges[0].sd, 0, "it lasts one turn")
	assert_eq(s4.wedges[6].sd, 5, "turn 4 nulls slot 6")


func test_a_null_wedge_does_nothing_and_the_forecast_equals_the_result() -> void:
	var s: FwState = _fight_at("sterile", 3)
	s.wedges[0].b.append("AMP")
	var f: Dictionary = FwResolver.forecast(s, _c)
	for e in f["events"]:
		assert_ne(int(e[1]) if e is Array else -1, 0, "no event of the NULL wedge")
	var fcopy: Array = FwFight.board_of(f["after"])
	var res: Dictionary = FwResolver.end_turn(s, _c)
	assert_eq(JSON.stringify(res["board"]), JSON.stringify(fcopy), "preview == result")
	assert_eq(JSON.stringify(res["events"]), JSON.stringify(f["events"]))
	var st: FwState = _fight_at("sterile", 3)
	assert_eq(st.wedges[0].st["JAM"], 0)
	var kept: int = (st.wedges[0].b as Array).size()
	FwResolver.resolve(st, _c)
	assert_eq((st.wedges[0].b as Array).size(), kept, "buffs on a NULL wedge are not spent")


func test_a_status_does_not_cleanse_it_but_a_mode_card_ends_it() -> void:
	var s: FwState = _fight_at("sterile", 3)
	s.energy = 99
	s.hand = ["TURRET", "AMP", "MEDIC"]
	assert_true(FwPlay.can_play(s, _c, 0, 0), "TURRET MODE is playable on a NULL ATTACK wedge")
	assert_true(FwPlay.can_play(s, _c, 1, 0))
	assert_true(FwPlay.play(s, _c, 1, 0))
	assert_eq(s.wedges[0].sd, 5, "another buff card does not end it")
	var before: Array = FwFight.digest(s)
	var fc: Dictionary = FwResolver.forecast(s, _c)
	assert_eq(String(FwResolver.info(s, _c, 0).type_name), "NULL")
	assert_eq(before, FwFight.digest(s), "the forecast never changes the state")
	assert_true(FwPlay.play(s, _c, 0, 0))
	assert_eq(s.wedges[0].sd, 0, "the mode card cleared it")
	assert_eq(FwResolver.info(s, _c, 0).type_name, "ATTACK", "the wedge acts as the card's type")
	var after: Dictionary = FwResolver.forecast(s, _c)
	assert_true((after["events"] as Array).size() > (fc["events"] as Array).size(), "it acts again")
	var plain: FwState = _fight_at("sterile", 4)
	plain.hand = ["TURRET"]
	plain.energy = 99
	assert_false(FwPlay.can_play(plain, _c, 0, 0), "without a corp change the own type's mode card is still refused")


func test_a_dialysis_loop_forces_a_heal_on_your_wedge() -> void:
	var s: FwState = _fight_at("dialysis", 4)
	assert_eq(s.wedges[6].o, "P")
	assert_eq(s.wedges[6].sd, 2)
	assert_eq(FwResolver.info(s, _c, 6).type_name, "HEAL")
	assert_eq(s.wedges[6].t, "ATTACK")
	var f: Dictionary = FwResolver.forecast(s, _c)
	var res: Dictionary = FwResolver.end_turn(s, _c)
	assert_eq(JSON.stringify(res["board"]), JSON.stringify(f["board"]), "preview == result")
	var s7: FwState = _fight_at("dialysis", 7)
	assert_eq(s7.wedges[0].sd, 2, "the second loop forces slot 0")
	assert_eq(s7.wedges[6].sd, 0)


func test_a_corp_wedge_is_never_given_a_mode_by_the_script() -> void:
	var s: FwState = _fight_at("sterile", 3)
	for w in s.wedges:
		if w.o == "C":
			assert_eq(w.sd, 0)
			assert_false((w.b as Array).has("NULL"))


func test_seeded_replays_equal() -> void:
	var a: FwState = _fight_at("sterile", 3, 11)
	var b: FwState = _fight_at("sterile", 3, 11)
	for s in [a, b]:
		(s as FwState).energy = 99
		(s as FwState).hand = ["TURRET"]
		FwPlay.play(s, _c, 0, 0)
		FwResolver.end_turn(s, _c)
	assert_eq(FwFight.digest(a), FwFight.digest(b))


func test_the_wheel_model_says_so() -> void:
	var s: FwState = _fight_at("sterile", 3)
	var wd: Dictionary = FwWheelModel.wedge_of(s, _c, 0)
	assert_eq(wd["type"], "NULL")
	assert_eq(int(wd["acts"]), 0)
	assert_true(bool(wd["forced"]))
	assert_ne(FwWheelModel.corp_change_words(wd), "")
	var other: Dictionary = FwWheelModel.wedge_of(s, _c, 6)
	assert_eq(FwWheelModel.corp_change_words(other), "")
