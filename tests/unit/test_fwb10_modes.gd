extends GutTest
## FWB10: TURRET MODE and SIGNAL MODE on a corp wedge (engine v19, ENGINE_ORDER F rule 4). All four mode cards target any wedge; on a
## corp wedge they set sd = 3 (ATTACK) / 4 (STATUS) for one turn. INTAKE board: slots 0 PA, 1 CA, 2 CD, 3 PD, 4 PH, 5 CS, 6 PA, 7 CA,
## 8 CH, 9 PS, 10 PD, 11 CS; needles over slots 0, 4 and 8 at rot 0.

var _c: FwContent = null


func before_all() -> void:
	_c = FwContent.shared()


func _fight(enemy: String = "intake") -> FwState:
	var deck := PackedStringArray()
	for q in range(10):
		deck.append("AMP")
	var s: FwState = FwFight.new_fight(_c, enemy, 1, "virus", deck, "")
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


func test_turret_on_a_corp_wedge_reads_attack_and_is_legal_only_off_an_attack() -> void:
	var s := _fight()
	s.hand = ["TURRET"]
	s.energy = 99
	assert_true(FwPlay.can_play(s, _c, 0, 2), "a corp DEFEND wedge may take it")
	assert_false(FwPlay.can_play(s, _c, 0, 1), "a corp ATTACK wedge may not")
	assert_true(FwPlay.play(s, _c, 0, 2))
	assert_eq(s.wedges[2].sd, 3)
	assert_eq(FwResolver.info(s, _c, 2).type_name, "ATTACK")
	assert_false(FwPlay.can_play(s, _c, 0, 2), "no second corp mode")
	assert_eq(FwFight.digest(s)[27][1][2][14], 3, "the board row says TURRET MODE")


func test_signal_on_a_corp_wedge_reads_status_and_is_legal_only_off_a_status() -> void:
	var s := _fight()
	s.hand = ["SIGMODE"]
	s.energy = 99
	assert_false(FwPlay.can_play(s, _c, 0, 5), "a corp STATUS wedge may not")
	assert_true(FwPlay.can_play(s, _c, 0, 1))
	assert_true(FwPlay.play(s, _c, 0, 1))
	assert_eq(s.wedges[1].sd, 4)
	assert_eq(FwResolver.info(s, _c, 1).type_name, "STATUS")
	assert_eq(FwFight.digest(s)[27][1][1][14], 4, "the board row says SIGNAL MODE")


func test_a_mode_card_on_a_corp_wedge_with_a_mode_is_illegal_for_every_mode() -> void:
	var s := _fight()
	assert_true(_play(s, "WALLMODE", 7))
	for k in ["TURRET", "SIGMODE", "MEDIC", "WALLMODE"]:
		s.hand = [k]
		assert_false(FwPlay.can_play(s, _c, 0, 7), k)


func test_turret_gets_the_enrage_bonus_and_reach_of_a_corp_attack() -> void:
	var s := _fight()
	s.enrage = 3
	var before: FwActInfo = FwResolver.info(s, _c, 1)
	assert_true(_play(s, "TURRET", 2))
	var inf: FwActInfo = FwResolver.info(s, _c, 2)
	assert_true(inf.ofs, "an attack reaches the other side")
	assert_eq(inf.amp, before.amp, "the enrage bonus an attack wedge gets")
	assert_eq(inf.reach, before.reach, "and its reach")
	assert_gt(inf.reach, 1)


func test_turret_of_a_predator_enemy_aims_under_a_needle() -> void:
	var s := _fight("strike")
	var slot: int = -1
	for i in range(s.wedges.size()):
		if s.wedges[i].o == "C" and s.wedges[i].t != "ATTACK" and s.pointed(i, _c.cfg):
			slot = i
			break
	if slot < 0:
		s.rot = 1
		for i in range(s.wedges.size()):
			if s.wedges[i].o == "C" and s.wedges[i].t != "ATTACK" and s.pointed(i, _c.cfg):
				slot = i
				break
	assert_gt(slot, -1)
	assert_false(FwResolver.info(s, _c, slot).pred)
	assert_true(_play(s, "TURRET", slot))
	assert_true(FwResolver.info(s, _c, slot).pred, "a THREAT attack of a PREDATOR enemy aims as usual")


func test_signal_sends_the_signature_status_only_under_a_needle() -> void:
	var s := _fight()
	assert_true(_play(s, "SIGMODE", 1))
	assert_false(s.pointed(1, _c.cfg))
	assert_eq(FwResolver.info(s, _c, 1).sts.size(), 0, "idle off a needle")
	s.rot = 3
	assert_true(s.pointed(1, _c.cfg))
	assert_true(FwResolver.info(s, _c, 1).sts.has("VIRUS"), "the signature status under a needle")


func test_the_modes_are_cleared_at_the_turn_end_and_solder_does_nothing() -> void:
	var s := _fight()
	s.powers["SOLDER"] = 1
	assert_true(_play(s, "TURRET", 2))
	assert_true(_play(s, "SIGMODE", 1))
	assert_eq(s.wedges[2].t, "DEFEND", "SOLDER does not change the type")
	assert_eq(s.wedges[1].t, "ATTACK")
	FwResolver.end_turn(s, _c)
	for w in s.wedges:
		assert_eq(w.sd, 0, "cleared with the turn")


func test_the_forecast_equals_the_result_with_turret_and_signal_on_corp_wedges() -> void:
	var s := _fight()
	s.rot = 3
	assert_true(_play(s, "TURRET", 2))
	assert_true(_play(s, "SIGMODE", 1))
	assert_true(_play(s, "WALLMODE", 7))
	var fc: Dictionary = FwResolver.forecast(s, _c)
	var real: Dictionary = FwResolver.end_turn(s, _c)
	assert_eq(JSON.stringify(fc["board"]), JSON.stringify(real["board"]), "forecast board = result")
	assert_eq(JSON.stringify(fc["events"]), JSON.stringify(real["events"]), "forecast events = result")


func test_the_wheel_model_shows_the_mode_type_of_a_corp_wedge() -> void:
	var s := _fight()
	assert_eq(FwWheelModel.wedge_of(s, _c, 2)["type"], "DEFEND")
	assert_true(_play(s, "TURRET", 2))
	assert_true(_play(s, "SIGMODE", 1))
	assert_eq(FwWheelModel.wedge_of(s, _c, 2)["type"], "ATTACK", "TURRET MODE draws as an ATTACK")
	assert_eq(FwWheelModel.wedge_of(s, _c, 1)["type"], "STATUS", "SIGNAL MODE draws as a STATUS")
	assert_eq(FwWheelModel.wedge_of(s, _c, 0)["type"], "ATTACK", "a wedge with no mode keeps its type")
