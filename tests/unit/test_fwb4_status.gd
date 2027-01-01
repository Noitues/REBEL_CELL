extends GutTest
## FWB4: status phase 1 (engine v17): WEAKENED, TOXIN, EXPOSED, the EXPLOIT count, the SIDE EFFECT trigger and the old paths that changed
## (HEAL cleanses before it heals, STERILE and DRAIN on a STATUS over all six statuses, SCRAMBLE only to the corp's wedges). One rule per
## test, on the INTAKE board of test_fwb2_cards: slots (owner type) 0 PA, 1 CA, 2 CD, 3 PD, 4 PH, 5 CS, 6 PA, 7 CA, 8 CH, 9 PS, 10 PD, 11 CS.
## Health 8 everywhere; needles over slots 0, 4, 8 at rot 0.

const VIRUS := "VIRUS"
const JAM := "JAM"
const MARK := "MARK"
const WEAKENED := "WEAKENED"
const TOXIN := "TOXIN"
const EXPOSED := "EXPOSED"
const HAYWIRE := "HAYWIRE"
const FORECAST_FIGHTS: int = 12
const MAX_TURNS: int = 12
const MAX_PLAYS: int = 6
const STOP_ODDS: int = 5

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
	s.hand.clear()
	return s


func _act(s: FwState, slot: int) -> int:
	return FwResolver.act(s, _c, slot, FwResolver.info(s, _c, slot), [], false, 0)


func _play(s: FwState, k: String, slot: int) -> bool:
	s.hand = [k]
	s.energy = 99
	return FwPlay.play(s, _c, 0, slot)


func _st(s: FwState, slot: int, k: String) -> int:
	return int(s.wedges[slot].st[k])


func _buff(s: FwState, slot: int, k: String) -> void:
	s.wedges[slot].b.append(k)


# ---- the data ----------------------------------------------------------------------------------------------------------

func test_the_phase_1_content_is_there() -> void:
	assert_eq(_c.cards.size(), 87)
	assert_eq(_c.status_ids.size(), 9)
	for k in [WEAKENED, TOXIN, EXPOSED]:
		assert_eq((_c.statuses[k] as FwStatusData).reading, 1, "%s has the four readings" % k)
	for k in ["exposed", "weakened", "exploit", "side_effect"]:
		assert_gt(int(_c.cfg.get(k)), 0, "lever %s ships set" % k)
	assert_eq(FwFight.digest(_fight())[27][1][0].size(), 26, "the wedge row carries WEAKENED, TOXIN, EXPOSED, CORRODE, THORNS, FIELD REFIT's sr (v24), then the v26 sealed turns and SAPPER charge")


# ---- WEAKENED ----------------------------------------------------------------------------------------------------------

func test_weakened_takes_one_off_the_action_and_is_used_up_when_it_acts() -> void:
	var s := _fight()
	s.wedges[6].st[WEAKENED] = 2
	_act(s, 6)
	assert_eq(s.wedges[7].hp, 8, "an ATTACK of 1 minus 1 does nothing")
	assert_eq(_st(s, 6, WEAKENED), 1, "one used up")
	_buff(s, 6, "AMP")
	var inf: FwActInfo = FwResolver.info(s, _c, 6)
	FwResolver.act(s, _c, 6, inf, [], false, 0)
	assert_eq(s.wedges[7].hp, 7, "AMP's 2 minus 1 = 1")
	assert_eq(_st(s, 6, WEAKENED), 0)


func test_a_jammed_action_does_not_use_up_weakened() -> void:
	var s := _fight()
	s.wedges[6].st[WEAKENED] = 1
	s.wedges[6].st[JAM] = 1
	FwResolver.activate(s, _c, 6, FwResolver.P, [])
	assert_eq(_st(s, 6, JAM), 0)
	assert_eq(_st(s, 6, WEAKENED), 1, "the skipped action kept it")


func test_weakened_never_takes_the_value_below_zero_and_covers_a_defend() -> void:
	var s := _fight()
	s.wedges[3].st[WEAKENED] = 1
	_act(s, 3)
	assert_eq(s.wedges[4].blk, 0, "a DEFEND of 1 minus 1 gives no block")
	assert_eq(_st(s, 3, WEAKENED), 0)


# ---- TOXIN -------------------------------------------------------------------------------------------------------------

func test_a_heal_on_a_toxined_wedge_is_damage_and_uses_up_one_toxin() -> void:
	var s := _fight()
	s.wedges[3].hp = 5
	s.wedges[3].st[TOXIN] = 2
	s.wedges[6].hp = 5
	_act(s, 4)
	assert_eq(s.wedges[3].hp, 4, "the heal of 1 is 1 damage, block or not")
	assert_eq(_st(s, 3, TOXIN), 1)
	assert_eq(s.wedges[6].hp, 6, "an untoxined wedge is healed as usual")


func test_toxin_damage_gets_the_exposed_bonus_and_can_take_the_wedge() -> void:
	var s := _fight()
	s.wedges[3].hp = 2
	s.wedges[3].blk = 9
	s.wedges[3].st[TOXIN] = 1
	s.wedges[3].st[EXPOSED] = 1
	_act(s, 4)
	assert_eq(s.wedges[3].o, FwResolver.C, "1 + EXPOSED 1 = 2 damage through the block: taken")
	assert_eq(_st(s, 3, TOXIN), 0, "the flip cleared it")


func test_a_heal_cleanses_before_it_heals() -> void:
	var s := _fight()
	s.wedges[3].hp = 5
	s.wedges[3].st[TOXIN] = 2
	_buff(s, 4, TOXIN)
	_act(s, 4)
	assert_eq(_st(s, 3, TOXIN), 0, "the TOXIN it carries cleans the wedge first")
	assert_eq(s.wedges[3].hp, 6, "then the heal lands as a heal")


func test_triage_on_a_toxined_wedge_is_damage_and_can_break_it() -> void:
	var s := _fight()
	s.wedges[3].hp = 2
	s.wedges[3].st[TOXIN] = 1
	assert_true(_play(s, "TRIAGE", 3))
	assert_eq(s.wedges[3].o, FwResolver.C, "TRIAGE's 3 is damage: the wedge is taken")
	var t := _fight()
	t.wedges[3].hp = 2
	assert_true(_play(t, "TRIAGE", 3))
	assert_eq(t.wedges[3].hp, 5, "without TOXIN it heals")


func test_drain_on_an_attack_heals_itself_as_damage_under_toxin() -> void:
	var s := _fight()
	_buff(s, 6, "DRAIN")
	s.wedges[6].st[TOXIN] = 1
	s.wedges[6].hp = 5
	_act(s, 6)
	assert_eq(s.wedges[6].hp, 3, "it dealt 2 and the heal is 2 damage to itself")
	assert_eq(_st(s, 6, TOXIN), 0)


# ---- EXPOSED -----------------------------------------------------------------------------------------------------------

func test_exposed_adds_to_a_hit_and_to_spike() -> void:
	var s := _fight()
	s.wedges[7].st[EXPOSED] = 1
	_act(s, 6)
	assert_eq(s.wedges[7].hp, 6, "1 + EXPOSED 1")
	assert_eq(s.wedges[5].hp, 7, "the other wedge is not exposed")
	var t := _fight()
	t.wedges[7].st[EXPOSED] = 1
	assert_true(_play(t, "SPIKE", 7))
	assert_eq(t.wedges[7].hp, 5, "SPIKE 2 + 1")


func test_exposed_adds_to_firestorm_payload_and_the_reflect_return() -> void:
	var s := _fight()
	s.wedges[7].st[EXPOSED] = 1
	s.wedges[5].blk = 1
	assert_true(_play(s, "FIRESTORM", -1))
	assert_eq(s.wedges[7].hp, 6, "FIRESTORM 1 + 1")
	assert_eq(s.wedges[5].hp, 8, "block took the 1")
	var p := _fight()
	p.wedges[7].st[VIRUS] = 2
	p.wedges[7].st[EXPOSED] = 1
	assert_true(_play(p, "PAYLOAD", -1))
	assert_eq(p.wedges[7].hp, 5, "VIRUS 2 + 1")
	var r := _fight()
	r.wedges[6].st[EXPOSED] = 1
	r.wedges[7].blk = 4
	r.wedges[7].rf = true
	_act(r, 6)
	assert_eq(r.wedges[6].hp, 6, "the reflected 1 + EXPOSED 1 comes back")


func test_exposed_adds_to_the_virus_tick_then_fades_by_one_on_every_wedge_that_holds_it() -> void:
	var s := _fight()
	for w in s.wedges:
		w.fl = true
	for w in s.wedges:
		if w.o == FwResolver.C:
			w.st[JAM] = 9
	s.wedges[7].st[VIRUS] = 2
	s.wedges[7].st[EXPOSED] = 1
	s.wedges[5].st[EXPOSED] = 2
	FwResolver.resolve(s, _c)
	assert_eq(s.wedges[7].hp, 5, "VIRUS 2 + EXPOSED 1")
	assert_eq(_st(s, 7, VIRUS), 1)
	assert_eq(_st(s, 7, EXPOSED), 0)
	assert_eq(_st(s, 5, EXPOSED), 1, "no virus on it: it still fades")
	assert_eq(s.wedges[5].hp, 8)


func test_exposed_is_not_a_cost_and_execute_ignores_it() -> void:
	var s := _fight()
	s.wedges[3].st[EXPOSED] = 1
	assert_true(_play(s, "OVERDRAW", 3))
	assert_eq(s.wedges[3].hp, 6, "OVERDRAW pays its 2 health, no EXPOSED on top")
	var t := _fight()
	t.wedges[7].hp = 1
	t.wedges[7].st[EXPOSED] = 1
	assert_true(_play(t, "EXECUTE", 7))
	assert_eq(t.wedges[7].o, FwResolver.P, "EXECUTE takes the wedge")


# ---- EXPLOIT -----------------------------------------------------------------------------------------------------------

func test_exploit_adds_per_different_status_on_the_wedge_it_lands_on() -> void:
	var s := _fight()
	_buff(s, 6, "EXPLOIT")
	s.wedges[7].st[VIRUS] = 3
	s.wedges[7].st[JAM] = 1
	s.wedges[7].st[EXPOSED] = 1
	_act(s, 6)
	assert_eq(s.wedges[7].hp, 8 - (1 + 3 + 1), "1 + 3 kinds, + EXPOSED 1 (counts the kinds, not the counts)")
	assert_eq(s.wedges[5].hp, 7, "a wedge with no status gets the plain hit")


func test_exploit_counts_before_the_action_touches_the_wedge() -> void:
	var s := _fight()
	_buff(s, 6, "EXPLOIT")
	_buff(s, 6, VIRUS)
	_act(s, 6)
	assert_eq(s.wedges[7].hp, 7, "the VIRUS it adds does not count for this hit")
	assert_eq(_st(s, 7, VIRUS), 1)


func test_exploit_works_on_heal_defend_and_status() -> void:
	var s := _fight()
	_buff(s, 4, "EXPLOIT")
	s.wedges[3].hp = 4
	s.wedges[3].st[JAM] = 1
	_act(s, 4)
	assert_eq(s.wedges[3].hp, 6, "HEAL 1 + 1 per status")
	var d := _fight()
	_buff(d, 3, "EXPLOIT")
	d.wedges[4].st[JAM] = 1
	_act(d, 3)
	assert_eq(d.wedges[4].blk, 2, "DEFEND 1 + 1")
	assert_eq(d.wedges[0].blk, 1, "no status on that one")
	var t := _fight()
	_buff(t, 9, "EXPLOIT")
	_buff(t, 9, VIRUS)
	t.wedges[8].st[JAM] = 1
	_act(t, 9)
	assert_eq(_st(t, 8, VIRUS), 2, "STATUS: max(1, 0 * 2) + the +1 for the one status it held")
	assert_eq(_st(t, 11, VIRUS), 1)


# ---- SIDE EFFECT -------------------------------------------------------------------------------------------------------

func test_side_effect_hurts_a_corp_wedge_for_each_status_you_put_on_it() -> void:
	var s := _fight()
	s.powers["SIDEEFFECT"] = 1
	_buff(s, 6, VIRUS)
	_buff(s, 6, JAM)
	_act(s, 6)
	assert_eq(s.wedges[7].hp, 8 - 1 - 2, "the hit and one per landing (VIRUS, JAM); block does not stop it")
	assert_eq(s.wedges[5].hp, 8 - 1 - 2)
	var plain := _fight()
	_buff(plain, 6, VIRUS)
	_buff(plain, 6, JAM)
	_act(plain, 6)
	assert_eq(plain.wedges[7].hp, 7, "without the power: only the hit")


func test_side_effect_gets_the_exposed_bonus_and_skips_immune_and_mirrored_wedges() -> void:
	var s := _fight()
	s.powers["SIDEEFFECT"] = 1
	_buff(s, 6, VIRUS)
	s.wedges[7].st[EXPOSED] = 1
	s.wedges[5].res[VIRUS] = true
	_act(s, 6)
	assert_eq(s.wedges[7].hp, 8 - 2 - 2, "hit 1 + EXPOSED 1, then 1 + EXPOSED 1")
	assert_eq(s.wedges[5].hp, 7, "immune: no status, no damage from it")
	var m := _fight()
	m.powers["SIDEEFFECT"] = 1
	_buff(m, 6, VIRUS)
	m.wedges[7].mir = true
	_act(m, 6)
	assert_eq(m.wedges[7].hp, 7, "mirrored: the status goes back, nothing lands")
	assert_eq(_st(m, 6, VIRUS), 1)


func test_side_effect_can_take_a_wedge_and_it_counts_for_the_status_action() -> void:
	var s := _fight()
	s.powers["SIDEEFFECT"] = 1
	_buff(s, 9, VIRUS)
	s.wedges[8].hp = 1
	var r: int = _act(s, 9)
	assert_eq(s.wedges[8].o, FwResolver.P, "the status landed, SIDE EFFECT took the last health")
	assert_eq(int(r / 10.0), 1, "it counts as taken by the action (RAMPAGE)")


func test_side_effect_fires_for_paint_blackout_haywire_and_scramble_not_for_your_own_wedges() -> void:
	var s := _fight()
	s.powers["SIDEEFFECT"] = 1
	assert_true(_play(s, "BLACKOUT", 8))
	assert_eq(_st(s, 8, JAM), 1)
	assert_eq(s.wedges[8].hp, 7)
	assert_true(_play(s, "PAINT", 8))
	assert_eq(s.wedges[8].hp, 6)
	assert_true(_play(s, "HAYWIRE", 8))
	assert_eq(s.wedges[8].hp, 5)
	var q := _fight()
	q.powers["SIDEEFFECT"] = 1
	q.wedges[5].st[JAM] = 2
	assert_true(_play(q, "SCRAMBLE", 5))
	assert_eq(_st(q, 7, JAM), 2)
	assert_eq(q.wedges[7].hp, 7, "SCRAMBLE's landing counts")
	assert_eq(q.wedges[2].hp, 7)
	var own := _fight()
	own.powers["SIDEEFFECT"] = 1
	own.wedges[6].st[JAM] = 1
	_buff(own, 7, VIRUS)
	FwResolver.apply_status(own, _c, own.wedges[6], VIRUS, 1, own.wedges[7])
	assert_eq(own.wedges[6].hp, 8, "a corp status on your wedge never triggers it")


func test_side_effect_is_one_card_per_fight() -> void:
	var s := _fight()
	s.hand = ["SIDEEFFECT", "SIDEEFFECT"]
	assert_true(FwPlay.can_play(s, _c, 0, -1))
	assert_true(FwPlay.play(s, _c, 0, -1))
	assert_true(s.powers.has("SIDEEFFECT"))
	assert_false(FwPlay.can_play(s, _c, 0, -1), "a power plays once")


# ---- the old paths that changed ----------------------------------------------------------------------------------------

func test_sterile_strips_all_six_reading_statuses() -> void:
	var s := _fight("purge")
	var heal_slot: int = -1
	for i in range(s.wedges.size()):
		if s.wedges[i].o == FwResolver.C and s.wedges[i].t == FwResolver.HEAL:
			heal_slot = i
			break
	assert_gt(heal_slot, -1)
	var near: Array[int] = FwResolver.reach_of(s, _c, heal_slot, 1, true, false)
	assert_false(near.is_empty())
	var t: FwWedge = s.wedges[near[0]]
	t.hp = 1
	for k in [VIRUS, JAM, MARK, WEAKENED, TOXIN, EXPOSED]:
		t.st[k] = 3
	t.st[TOXIN] = 0
	FwResolver.act(s, _c, heal_slot, FwResolver.info(s, _c, heal_slot), [], false, 0)
	for k in [VIRUS, JAM, MARK, WEAKENED, EXPOSED]:
		assert_eq(int(t.st[k]), 2, "STERILE takes 1 off %s" % k)


func test_drain_on_a_status_moves_all_six_statuses() -> void:
	var s := _fight()
	_buff(s, 9, "DRAIN")
	s.wedges[10].st[EXPOSED] = 2
	s.wedges[10].st[WEAKENED] = 1
	_act(s, 9)
	assert_eq(_st(s, 10, EXPOSED), 0)
	assert_eq(_st(s, 10, WEAKENED), 0)
	assert_eq(_st(s, 8, EXPOSED), 2, "moved onto the wedges it reaches")
	assert_eq(_st(s, 11, WEAKENED), 1)


func test_drain_moving_statuses_can_take_a_wedge_with_side_effect() -> void:
	var s := _fight()
	s.powers["SIDEEFFECT"] = 1
	_buff(s, 9, "DRAIN")
	s.wedges[10].st[JAM] = 1
	s.wedges[8].hp = 1
	var r: int = _act(s, 9)
	assert_eq(s.wedges[8].o, FwResolver.P)
	assert_eq(int(r / 10.0), 1)


# ---- forecast = result with the new cards -------------------------------------------------------------------------------

func test_forecast_equals_result_with_the_status_cards_in_every_deck() -> void:
	var deck := PackedStringArray(["WEAKENED", "TOXIN", "EXPOSED", "EXPLOIT", "SIDEEFFECT", "AMP", "VIRUS", "JAM", "RANGE", "TRIAGE", "SPIKE", "DRAIN"])
	var enemies: Array = _c.enemies.keys().filter(func(e: Variant) -> bool: return not ((_c.enemies[e] as FwEnemyData).guide or (_c.enemies[e] as FwEnemyData).boss != ""))   # v25: the guided wheel forces its moves
	enemies.sort()
	var played: Dictionary = {}
	for n in range(FORECAST_FIGHTS):
		var pick: FwRng = FwRng.seeded(n + 1, _c.cfg)
		var s: FwState = FwFight.new_fight(_c, String(enemies[n % enemies.size()]), n + 1, "mark", deck, "")
		var turns: int = 0
		while s.outcome == "" and turns < MAX_TURNS:
			for q in range(MAX_PLAYS):
				var moves: Array = FwPlay.moves(s, _c)
				if moves.is_empty():
					break
				var m: Dictionary = moves[pick.next_int(moves.size())]
				played[s.hand[int(m["h"])]] = true
				FwPlay.play(s, _c, int(m["h"]), int(m["i"]))
				if s.outcome != "" or pick.next_int(STOP_ODDS) == 0:
					break
			if s.outcome != "":
				break
			var fc: Dictionary = FwResolver.forecast(s, _c)
			var real: Dictionary = FwResolver.end_turn(s, _c)
			assert_eq(JSON.stringify(fc["board"]), JSON.stringify(real["board"]), "fight %d turn %d: forecast board = result" % [n, turns])
			assert_eq(JSON.stringify(fc["events"]), JSON.stringify(real["events"]), "fight %d turn %d: forecast events = result" % [n, turns])
			turns += 1
	for k in ["WEAKENED", "TOXIN", "EXPOSED", "EXPLOIT", "SIDEEFFECT"]:
		assert_true(played.has(k), "%s was played in some fight" % k)
