extends GutTest
## FWB2: card families, status readings, guard flags and the wedge changing sides, one rule per test, on hand-built boards.
## Board used: the INTAKE layout, turn 1 with the boot jam and the corp's buffs cleared. Slots (owner type): 0 PA, 1 CA, 2 CD, 3 PD, 4 PH,
## 5 CS, 6 PA, 7 CA, 8 CH, 9 PS, 10 PD, 11 CS. Needles over slots 0, 4 and 8 at rot 0. Corp wedges have 8 health, yours 8.

const VIRUS := "VIRUS"
const JAM := "JAM"
const MARK := "MARK"
const HAYWIRE := "HAYWIRE"

var _c: FwContent = null


func before_all() -> void:
	_c = FwContent.shared()


func _fight(mode: String = "") -> FwState:
	var deck := PackedStringArray()
	for q in range(10):
		deck.append("AMP")
	var s: FwState = FwFight.new_fight(_c, "intake", 1, "virus", deck, mode)
	for w in s.wedges:
		for k in _c.status_ids:
			w.st[k] = 0
		w.b = PackedStringArray()
	s.hand.clear()
	return s


func _buff(s: FwState, slot: int, k: String) -> void:
	s.wedges[slot].b.append(k)


func _act(s: FwState, slot: int, ev: Array = []) -> int:
	return FwResolver.act(s, _c, slot, FwResolver.info(s, _c, slot), ev, false, 0)


func _play(s: FwState, k: String, slot: int) -> bool:
	s.hand = [k]
	return FwPlay.play(s, _c, 0, slot)


func _st(s: FwState, slot: int, k: String) -> int:
	return int(s.wedges[slot].st[k])


# ---- statuses: the four readings -------------------------------------------------------------------------------------

func test_attack_adds_the_status_it_carries() -> void:
	var s := _fight()
	_buff(s, 6, VIRUS)
	_act(s, 6)
	assert_eq(_st(s, 5, VIRUS), 1)
	assert_eq(_st(s, 7, VIRUS), 1)
	assert_eq(s.wedges[7].hp, 7, "the hit itself")


func test_defend_makes_immune_and_cleanses_the_status() -> void:
	var s := _fight()
	_buff(s, 3, VIRUS)
	s.wedges[4].st[VIRUS] = 3
	s.wedges[0].st[VIRUS] = 2
	_act(s, 3)
	assert_eq(_st(s, 4, VIRUS), 0)
	assert_eq(_st(s, 0, VIRUS), 0)
	assert_true(s.wedges[4].res[VIRUS])
	FwResolver.apply_status(s, _c, s.wedges[4], VIRUS, 2, s.wedges[7])
	assert_eq(_st(s, 4, VIRUS), 0, "an immune wedge takes none")


func test_heal_cleanses_the_status() -> void:
	var s := _fight()
	_buff(s, 4, JAM)
	s.wedges[3].st[JAM] = 2
	s.wedges[6].hp = 5
	_act(s, 4)
	assert_eq(_st(s, 3, JAM), 0)
	assert_eq(s.wedges[6].hp, 6)


func test_status_doubles_the_count_and_is_capped() -> void:
	var s := _fight()
	_buff(s, 9, JAM)
	s.wedges[8].st[JAM] = 3
	_act(s, 9)
	assert_eq(_st(s, 8, JAM), 6, "max(1, 3 * 2) + 0")
	assert_eq(_st(s, 11, JAM), 1, "a clean wedge gets 1")
	_act(s, 9)
	assert_eq(_st(s, 8, JAM), _c.cfg.st_max, "capped")


func _jam_all(s: FwState) -> void:
	for w in s.wedges:
		w.st[JAM] = 9


func test_virus_ticks_through_block_and_wears_off() -> void:
	var s := _fight()
	_jam_all(s)
	s.wedges[7].st[VIRUS] = 2
	s.wedges[7].kb = 5
	FwResolver.resolve(s, _c)
	assert_eq(s.wedges[7].hp, 6, "block does not stop it")
	assert_eq(_st(s, 7, VIRUS), 1)


func test_incubate_keeps_the_virus_count_on_a_corp_wedge() -> void:
	var s := _fight()
	s.powers["INCUBATE"] = 1
	_jam_all(s)
	s.wedges[7].st[VIRUS] = 2
	FwResolver.resolve(s, _c)
	assert_eq(_st(s, 7, VIRUS), 2)


func test_mark_adds_damage_and_is_used_up_per_hit() -> void:
	var s := _fight()
	s.wedges[7].st[MARK] = 2
	s.wedges[7].blk = 2
	_act(s, 6)
	assert_eq(s.wedges[7].hp, 7, "1 + mark bonus 2 = 3, 2 blocked")
	assert_eq(_st(s, 7, MARK), 1)


func test_kill_list_keeps_the_first_marked_hit_each_turn() -> void:
	var s := _fight()
	s.powers["KILLLIST"] = 1
	s.wedges[7].st[MARK] = 2
	_act(s, 6)
	assert_eq(_st(s, 7, MARK), 2)
	_act(s, 6)
	assert_eq(_st(s, 7, MARK), 1)


func test_jam_skips_an_action_and_wears_off() -> void:
	var s := _fight()
	s.wedges[6].st[JAM] = 1
	var ev: Array = []
	FwResolver.activate(s, _c, 6, "P", ev)
	assert_eq(ev, [["skip", 6, "P", 0]])
	assert_eq(_st(s, 6, JAM), 0)
	assert_eq(s.wedges[7].hp, 8)


func test_haywire_card_and_a_haywire_wedge_hits_both_sides() -> void:
	var s := _fight()
	assert_true(_play(s, HAYWIRE, 7))
	assert_eq(_st(s, 7, HAYWIRE), 1)
	assert_true(_play(s, HAYWIRE, 8))
	assert_eq(_st(s, 8, HAYWIRE), 2, "under a needle")
	_act(s, 7)
	assert_eq(s.wedges[6].hp, 7, "its neighbor of yours is hit")
	assert_eq(s.wedges[8].hp, 7, "and its own side")
	assert_eq(_st(s, 7, HAYWIRE), 0)


func test_puppet_acts_a_haywire_wedge_now_and_needs_one() -> void:
	var s := _fight()
	s.hand = ["PUPPET"]
	assert_false(FwPlay.can_play(s, _c, 0, 7), "no haywire")
	s.wedges[7].st[HAYWIRE] = 1
	assert_true(FwPlay.can_play(s, _c, 0, 7))
	FwPlay.play(s, _c, 0, 7)
	assert_eq(s.wedges[6].hp, 7)


# ---- guard flags --------------------------------------------------------------------------------------------------------

func test_reflecting_defend_hurts_the_attacker_for_what_it_blocked() -> void:
	var s := _fight()
	_buff(s, 3, "REFLECT")
	_act(s, 3)
	assert_true(s.wedges[0].rf)
	_act(s, 1)
	assert_eq(s.wedges[1].hp, 7, "it lost the 1 that was blocked")
	assert_eq(s.wedges[0].hp, 8)


func test_countermeasure_jams_the_attacker_and_needs_a_defend_wedge() -> void:
	var s := _fight()
	s.hand = ["COUNTER"]
	assert_false(FwPlay.can_play(s, _c, 0, 0), "an ATTACK wedge")
	assert_true(FwPlay.can_play(s, _c, 0, 3))
	_buff(s, 3, "COUNTER")
	_act(s, 3)
	assert_true(s.wedges[0].cm)
	_act(s, 1)
	assert_eq(_st(s, 1, JAM), 1)


func test_mirror_sends_a_status_back() -> void:
	var s := _fight()
	_buff(s, 9, "REFLECT")
	_act(s, 9)
	assert_true(s.wedges[9].mir)
	FwResolver.apply_status(s, _c, s.wedges[9], JAM, 2, s.wedges[8])
	assert_eq(_st(s, 8, JAM), 2)
	assert_eq(_st(s, 9, JAM), 0)


func test_leech_guard_heals_what_it_blocked() -> void:
	var s := _fight()
	_buff(s, 3, "DRAIN")
	_act(s, 3)
	assert_true(s.wedges[0].dr)
	s.wedges[0].hp = 5
	_act(s, 1)
	assert_eq(s.wedges[0].hp, 6, "blocked 1, healed 1")


func test_drain_attack_heals_itself_for_the_damage_dealt() -> void:
	var s := _fight()
	_buff(s, 6, "DRAIN")
	s.wedges[6].hp = 4
	_act(s, 6)
	assert_eq(s.wedges[6].hp, 6, "two targets, 1 each")


# ---- a wedge changing sides ---------------------------------------------------------------------------------------------

func test_a_wedge_at_zero_changes_sides_and_sits_out() -> void:
	var s := _fight()
	s.wedges[7].hp = 1
	s.wedges[7].b.append("AMP")
	_act(s, 6)
	var t: FwWedge = s.wedges[7]
	assert_eq(t.o, "P")
	assert_eq(t.hp, _c.cfg.flip_hp)
	assert_true(t.fl)
	assert_eq(t.b.size(), 0, "buffs cleared")
	assert_eq(t.max_hp, _c.cfg.p_hp)


func test_spoils_breach_and_carrier_fire_when_you_take_a_wedge() -> void:
	var s := _fight()
	s.powers["SPOILS"] = 1
	s.powers["BREACH"] = 1
	s.powers["CARRIER"] = 1
	s.wedges[7].hp = 0
	s.wedges[7].st[VIRUS] = 3
	assert_true(FwResolver.take(s, _c, 7))
	assert_eq(s.spoils, 1)
	assert_eq(s.queue, [7])
	assert_eq(_st(s, 8, VIRUS), 3, "its virus moves to the corp neighbor")
	FwFight.advance(s, _c)
	assert_eq(s.energy, _c.cfg.energy + 1, "SPOILS pays next turn")


func test_the_core_never_changes_sides_and_the_operative_goes_down() -> void:
	var s := _fight(FwState.MODE_CORE)
	assert_true(s.wedges[4].core)
	s.wedges[4].hp = 0
	assert_false(FwResolver.take(s, _c, 4))
	assert_true(s.down)
	assert_eq(FwFight.settle(s), "lose")


func test_block_mode_spends_a_shield_then_integrity() -> void:
	var s := _fight(FwState.MODE_BLOCK)
	var shields: int = s.integrity_shields
	var integ: int = s.integrity
	for q in range(shields):
		s.wedges[0].hp = 0
		FwResolver.take(s, _c, 0)
		s.wedges[0].o = "P"
	assert_eq(s.integrity_shields, 0)
	assert_eq(s.integrity, integ)
	s.wedges[0].hp = 0
	FwResolver.take(s, _c, 0)
	assert_eq(s.integrity, integ - 1)


func test_bulkhead_gives_block_to_the_corp_wedges_beside_a_wedge_you_take() -> void:
	var deck := PackedStringArray(["AMP"])
	var s: FwState = FwFight.new_fight(_c, "firebreak", 1, "virus", deck)
	for w in s.wedges:
		w.b = PackedStringArray()
	var j: int = 1
	s.wedges[j].hp = 0
	FwResolver.take(s, _c, j)
	assert_eq(s.wedges[2].blk, _c.cfg.bulkhead)
	assert_eq(s.wedges[2].kb, _c.cfg.bulkhead)


# ---- buffs: timing, repeats, targets -------------------------------------------------------------------------------------

func test_time_bomb_arms_then_doubles_the_next_action() -> void:
	var s := _fight()
	_buff(s, 6, "BOMB")
	var ev: Array = []
	FwResolver.activate(s, _c, 6, "P", ev)
	assert_eq(ev, [["skip", 6, "P", 0]])
	assert_eq(Array(s.wedges[6].b), ["ARMED"])
	assert_eq(s.wedges[7].hp, 8)
	assert_eq(FwResolver.info(s, _c, 6).val, 2)


func test_delay_acts_again_in_the_late_step_after_the_corp() -> void:
	var s := _fight()
	_buff(s, 6, "DELAY")
	var ev: Array = FwResolver.resolve(s, _c)
	var late_acts: Array = ev.filter(func(e: Array) -> bool: return e[0] == "act" and e[3] == 1)
	assert_eq(late_acts, [["act", 6, "P", 1]])


func test_follow_up_repeats_once_when_the_target_was_wounded() -> void:
	var s := _fight()
	_buff(s, 6, "FOLLOWUP")
	s.wedges[7].hp = 7
	var ev: Array = []
	FwResolver.activate(s, _c, 6, "P", ev)
	assert_eq(ev.size(), 2, "one action and one repeat, the repeat does not repeat")


func test_rampage_repeats_once_per_wedge_taken() -> void:
	var s := _fight()
	_buff(s, 6, "RAMPAGE")
	s.wedges[7].hp = 1
	var ev: Array = []
	FwResolver.activate(s, _c, 6, "P", ev)
	assert_eq(ev.size(), 2)
	assert_eq(s.wedges[7].o, "P")


func test_overclock_and_needle_add_actions_and_focus_doubles_the_needle() -> void:
	var s := _fight()
	_buff(s, 6, "OVERCLOCK")
	assert_eq(FwResolver.info(s, _c, 6).times, 2)
	assert_eq(FwResolver.info(s, _c, 0).times, 2, "a needle")
	s.powers["FOCUS"] = 1
	assert_eq(FwResolver.info(s, _c, 0).times, 3)
	assert_eq(FwResolver.info(s, _c, 1).times, 1, "the corp's wedge is not under a needle that gives FOCUS")


func test_salvo_adds_an_action_per_other_buff() -> void:
	var s := _fight()
	for k in ["SALVO", "AMP", "RANGE"]:
		_buff(s, 6, k)
	assert_eq(FwResolver.info(s, _c, 6).times, 3)


func test_amp_range_all_and_aim_change_value_reach_and_targets() -> void:
	var s := _fight()
	_buff(s, 6, "AMP")
	_buff(s, 6, "RANGE")
	var inf: FwActInfo = FwResolver.info(s, _c, 6)
	assert_eq(inf.val, 2)
	assert_eq(inf.reach, 2)
	assert_eq(FwResolver.act_targets(s, _c, 6, inf), [2, 5, 7, 8] as Array[int])
	_buff(s, 6, "AIM")
	var aimed: Array[int] = FwResolver.act_targets(s, _c, 6, FwResolver.info(s, _c, 6))
	assert_eq(aimed, [8] as Array[int], "the corp wedge under a needle")


func test_blast_adds_one_per_extra_wedge_reached_to_a_cap() -> void:
	var s := _fight()
	_buff(s, 6, "BLAST")
	assert_eq(FwResolver.info(s, _c, 6).blast, 1)
	for q in range(4):
		_buff(s, 6, "RANGE")
	assert_eq(FwResolver.info(s, _c, 6).blast, _c.cfg.blast_max)


func test_cascade_passes_overkill_to_the_next_wedge() -> void:
	var s := _fight()
	_buff(s, 6, "CASCADE")
	s.wedges[7].hp = 1
	_buff(s, 6, "AMP")
	_act(s, 6)
	assert_eq(s.wedges[7].o, "P")
	assert_lt(s.wedges[8].hp, 8, "the overkill moved on")


func test_probe_draws_next_turn_per_wedge_hit() -> void:
	var s := _fight()
	_buff(s, 6, "PROBE")
	_act(s, 6)
	assert_eq(s.draw_bonus, 2)


func test_recycle_returns_a_used_buff_to_the_next_hand() -> void:
	var s := _fight()
	s.powers["RECYCLE"] = 1
	_buff(s, 6, "RANGE")
	s.discard_pile.append("RANGE")
	var ev: Array = []
	FwResolver.activate(s, _c, 6, "P", ev)
	assert_eq(s.recycle_card, "RANGE")
	assert_eq(s.wedges[6].b.size(), 0, "buffs used up")
	FwFight.advance(s, _c)
	assert_true(s.hand.has("RANGE"))


func test_hardwire_keeps_the_buffs_after_acting() -> void:
	var s := _fight()
	s.hand = ["HARDWIRE"]
	assert_true(FwPlay.play(s, _c, 0, 6))
	assert_true(s.wedges[6].hw)
	_buff(s, 6, "AMP")
	FwResolver.activate(s, _c, 6, "P", [])
	assert_eq(Array(s.wedges[6].b), ["AMP"])
	s.hand = ["HARDWIRE"]
	s.energy = _c.cfg.energy
	assert_false(FwPlay.can_play(s, _c, 0, 6), "once per wedge")


func test_deadline_and_hot_raise_late_and_repeat_actions() -> void:
	var s := _fight()
	s.powers["DEADLINE"] = 1
	var inf: FwActInfo = FwResolver.info(s, _c, 6)
	var base: int = s.wedges[7].hp
	FwResolver.act(s, _c, 6, inf, [], true, 0)
	assert_eq(s.wedges[7].hp, base - 2)
	var h := _fight()
	_buff(h, 6, "HOT")
	var hi: FwActInfo = FwResolver.info(h, _c, 6)
	FwResolver.act(h, _c, 6, hi, [], false, 2)
	assert_eq(h.wedges[7].hp, 8 - 4, "the third action (n = 2) hits for 1 + 3")


func test_enemy_powers_sterile_and_predator() -> void:
	var s: FwState = FwFight.new_fight(_c, "purge", 1, "virus", PackedStringArray(["AMP"]))
	for w in s.wedges:
		for k in _c.status_ids:
			w.st[k] = 0
		w.b = PackedStringArray()
	s.rot = 1
	s.wedges[7].st[VIRUS] = 3
	FwResolver.act(s, _c, 8, FwResolver.info(s, _c, 8), [], false, 0)
	assert_eq(_st(s, 7, VIRUS), 2, "a corp heal takes 1 off its target's statuses")


# ---- card plays ----------------------------------------------------------------------------------------------------------

func test_a_buff_card_goes_on_the_wedge_and_to_the_discard() -> void:
	var s := _fight()
	assert_true(_play(s, "AMP", 6))
	assert_eq(Array(s.wedges[6].b), ["AMP"])
	assert_eq(s.discard_pile, ["AMP"] as Array[String])
	assert_eq(s.energy, _c.cfg.energy - 1)


func test_a_buff_cannot_go_on_a_corp_wedge_and_cost_is_checked() -> void:
	var s := _fight()
	s.hand = ["AMP"]
	assert_false(FwPlay.can_play(s, _c, 0, 7))
	s.energy = 0
	assert_false(FwPlay.can_play(s, _c, 0, 6))
	assert_false(FwPlay.play(s, _c, 0, 6))
	assert_eq(s.hand, ["AMP"] as Array[String], "a refused play changes nothing")


func test_surge_spends_all_energy_and_adds_a_buff_per_energy() -> void:
	var s := _fight()
	assert_true(_play(s, "SURGE", 6))
	assert_eq(s.energy, 0)
	assert_eq(FwResolver.count(s.wedges[6], "SURGE"), _c.cfg.energy)
	assert_eq(FwResolver.info(s, _c, 6).amp, _c.cfg.energy)


func test_a_power_stays_out_of_the_discard_and_plays_once() -> void:
	var s := _fight()
	assert_true(_play(s, "BULWARK", -1))
	assert_true(s.powers.has("BULWARK"))
	assert_eq(s.discard_pile.size(), 0)
	s.hand = ["BULWARK"]
	assert_false(FwPlay.can_play(s, _c, 0, -1))


func test_lifeline_adds_an_integrity_shield() -> void:
	var s := _fight(FwState.MODE_BLOCK)
	var before: int = s.integrity_shields
	_play(s, "LIFELINE", -1)
	assert_eq(s.integrity_shields, before + 1)


func test_overclock_is_free_once_a_turn_with_belt_feed() -> void:
	var s := _fight()
	s.powers["BELT"] = 1
	assert_true(_play(s, "OVERCLOCK", 6))
	assert_eq(s.energy, _c.cfg.energy)
	s.hand = ["OVERCLOCK"]
	assert_eq(FwPlay.cost_of(s, _c, "OVERCLOCK"), 2)


func test_overdraw_pays_health_and_is_refused_when_too_low() -> void:
	var s := _fight()
	assert_true(_play(s, "OVERDRAW", 6))
	assert_eq(s.wedges[6].hp, 8 - _c.cfg.overdraw)
	assert_eq(FwResolver.info(s, _c, 6).amp, _c.cfg.overdraw)
	s.wedges[0].hp = _c.cfg.overdraw
	s.hand = ["OVERDRAW"]
	assert_false(FwPlay.can_play(s, _c, 0, 0))


func test_solder_makes_a_mode_card_permanent() -> void:
	var s := _fight()
	s.powers["SOLDER"] = 1
	assert_true(_play(s, "TURRET", 3))
	assert_eq(s.wedges[3].t, "ATTACK")
	assert_eq(s.wedges[3].b.size(), 0)
	s.hand = ["TURRET"]
	assert_false(FwPlay.can_play(s, _c, 0, 3), "already that type")


func test_a_mode_card_changes_the_type_it_acts_as() -> void:
	var s := _fight()
	_play(s, "MEDIC", 6)
	var inf: FwActInfo = FwResolver.info(s, _c, 6)
	assert_eq(inf.type_name, "HEAL")
	assert_eq(s.wedges[6].t, "ATTACK", "its own type, so its place in the order, stays")
	assert_true(FwResolver.state_names(s, _c, 6).has("CONVERTED"))


func test_wall_mode_turns_a_corp_wedge_into_a_defend_this_turn() -> void:
	var s := _fight()
	s.hand = ["WALLMODE"]
	assert_false(FwPlay.can_play(s, _c, 0, 2), "already a DEFEND")
	assert_true(FwPlay.play(s, _c, 0, 7))
	assert_eq(s.wedges[7].sd, 1)
	assert_eq(FwResolver.info(s, _c, 7).type_name, "DEFEND")
	FwFight.advance(s, _c)
	assert_eq(s.wedges[7].sd, 0)


func test_battery_bootstrap_and_overdrive() -> void:
	var s := _fight()
	s.draw_pile = ["AMP", "AMP", "AMP"] as Array[String]
	assert_true(_play(s, "BATTERY", -1))
	assert_eq(s.energy, _c.cfg.energy + 1)
	assert_true(_play(s, "BOOTSTRAP", -1))
	assert_eq(s.hand.size(), 2)
	s.energy = 0
	assert_true(_play(s, "OVERDRIVE", -1))
	assert_eq(s.energy, 2)
	assert_eq(s.discard_pile.has("OVERDRIVE"), false, "exhausted")


func test_fortify_and_spike_block_first() -> void:
	var s := _fight()
	assert_true(_play(s, "FORTIFY", 6))
	assert_eq(s.wedges[6].blk, _c.cfg.fortify)
	assert_eq(s.wedges[6].kb, _c.cfg.fortify)
	s.wedges[7].blk = 1
	assert_true(_play(s, "SPIKE", 7))
	assert_eq(s.wedges[7].blk, 0)
	assert_eq(s.wedges[7].hp, 8 - (_c.cfg.spike - 1))


func test_payload_costs_health_equal_to_virus_and_keeps_the_count() -> void:
	var s := _fight()
	s.wedges[7].st[VIRUS] = 3
	assert_true(_play(s, "PAYLOAD", -1))
	assert_eq(s.wedges[7].hp, 5)
	assert_eq(_st(s, 7, VIRUS), 3)


func test_detonate_acts_every_delay_wedge_once_now() -> void:
	var s := _fight()
	_buff(s, 6, "DELAY")
	assert_true(_play(s, "DETONATE", -1))
	assert_eq(s.wedges[7].hp, 7)


func test_fire_now_acts_without_buffs_and_spends_a_jam() -> void:
	var s := _fight()
	_buff(s, 6, "AMP")
	assert_true(_play(s, "FIRENOW", 6))
	assert_eq(s.wedges[7].hp, 7, "value 1, not 2")
	assert_eq(Array(s.wedges[6].b), ["AMP"], "its buffs stay")


func test_firestorm_takes_block_then_health_from_every_corp_wedge() -> void:
	var s := _fight()
	s.wedges[7].blk = 1
	assert_true(_play(s, "FIRESTORM", -1))
	assert_eq(s.wedges[7].blk, 0)
	assert_eq(s.wedges[7].hp, 8)
	assert_eq(s.wedges[1].hp, 7)


func test_scramble_paint_and_blackout_on_corp_wedges() -> void:
	var s := _fight()
	s.wedges[7].st[JAM] = 2
	assert_true(_play(s, "SCRAMBLE", 7))
	assert_eq(_st(s, 8, JAM), 2)
	assert_true(_play(s, "PAINT", 7))
	assert_eq(_st(s, 7, MARK), 2)
	assert_false(_play(s, "BLACKOUT", 7), "BLACKOUT needs a corp wedge under a needle")
	assert_true(_play(s, "BLACKOUT", 8))
	assert_eq(_st(s, 8, JAM), 3)


func test_triage_heals_and_is_refused_at_full_health() -> void:
	var s := _fight()
	s.hand = ["TRIAGE"]
	assert_false(FwPlay.can_play(s, _c, 0, 6))
	s.wedges[6].hp = 2
	assert_true(FwPlay.play(s, _c, 0, 6))
	assert_eq(s.wedges[6].hp, 2 + _c.cfg.triage)


func test_execute_takes_only_a_weak_corp_wedge() -> void:
	var s := _fight()
	s.hand = ["EXECUTE"]
	assert_false(FwPlay.can_play(s, _c, 0, 7))
	s.wedges[7].hp = _c.cfg.exec_hp - 1
	assert_true(FwPlay.play(s, _c, 0, 7))
	assert_eq(s.wedges[7].o, "P")


func test_nudge_turns_the_wheel_one_step_and_anchor_holds_it() -> void:
	var s := _fight()
	s.hand = ["NUDGE"]
	assert_false(FwPlay.can_play(s, _c, 0, 6), "not one step from a needle")
	assert_true(FwPlay.play(s, _c, 0, 7))
	assert_eq(s.rot, 1)
	assert_true(s.pointed(7, _c.cfg))
	assert_true(_play(s, "ANCHOR", -1))
	var rot: int = s.rot
	FwFight.advance(s, _c)
	assert_eq(s.rot, rot)
	assert_false(s.anchor)


func test_a_now_card_that_takes_the_last_wedge_wins() -> void:
	var s := _fight()
	for j in range(s.wedges.size()):
		if s.wedges[j].o == "C" and j != 7:
			s.wedges[j].o = "P"
	s.wedges[7].hp = 1
	assert_true(_play(s, "FIRESTORM", -1))
	assert_eq(s.outcome, "win")
	assert_false(FwPlay.can_play(s, _c, 0, 6), "a finished fight takes no plays")


func test_a_wedge_you_take_while_planning_acts_in_the_send_it() -> void:
	var s := _fight()
	s.wedges[7].hp = 1
	assert_true(_play(s, "FIRESTORM", -1))
	assert_eq(s.wedges[7].o, "P")
	assert_false(s.wedges[7].fl, "yours again for this SEND IT")


func test_feedback_amplifier_and_short_circuit_add_to_damage_and_statuses() -> void:
	var s := _fight()
	s.powers["SHORTCIRCUIT"] = 1
	s.wedges[7].st[JAM] = 1
	_act(s, 6)
	assert_eq(s.wedges[7].hp, 6, "1 + 1 on a jammed target")
	s.powers["AMPLIFIER"] = 1
	FwResolver.apply_status(s, _c, s.wedges[7], VIRUS, 1, s.wedges[6])
	assert_eq(_st(s, 7, VIRUS), 2)
	var f := _fight()
	f.powers["FEEDBACK"] = 1
	f.wedges[7].st[HAYWIRE] = 1
	_act(f, 7)
	assert_eq(f.wedges[8].hp, 6, "corp on corp: 1 + 1")


func test_enrage_adds_to_a_corp_attack_and_its_reach() -> void:
	var s := _fight()
	s.enrage = 3
	var inf: FwActInfo = FwResolver.info(s, _c, 7)
	assert_eq(inf.val, 1 + 3)
	assert_eq(inf.reach, 1 + 2)


func test_order_is_by_own_type_then_clockwise_from_the_top_needle() -> void:
	var s := _fight()
	var ord: Array[int] = FwResolver.order(s, _c)
	assert_eq(ord.slice(0, 3), [4, 8, 2] as Array[int], "HEAL first: slots 4 and 8, then DEFEND from slot 2")
	assert_eq(ord[ord.size() - 1], 7, "ATTACK last, clockwise")


func test_named_states_follow_the_wedge() -> void:
	var s := _fight()
	_buff(s, 0, "AMP")
	s.wedges[0].blk = 2
	s.wedges[0].rf = true
	var names: PackedStringArray = FwResolver.state_names(s, _c, 0)
	for n in ["BLOCK", "EMPOWERED", "UNDER_NEEDLE", "REFLECTING"]:
		assert_true(names.has(n), n)
	assert_false(names.has("THREAT"), "a wedge of yours is no threat")
	assert_true(FwResolver.state_names(s, _c, 8).has("THREAT"))
