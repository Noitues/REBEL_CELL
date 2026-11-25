extends GutTest
## Slice S3b: one test per Takeover operation handler (rule 6) on a hand-set wheel. The golden harness
## (test_takeover_golden_fights) shows the handlers together equal the prototype; these show each one alone.

## Plan-step and wall operations whose pickers (crushPick, wavePick, wallPick, sealPick, junkIn, the PWALL bars)
## are END TURN code: slice S4 ports them with the resolver (docs/handoff/STATE_rules.md).
const PENDING: Array = []

var C: TakeoverContent = null
var s: TakeoverState = null


func before_each() -> void:
	C = TakeoverContent.shared()
	var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/b_golden_fights/inputs.json"))
	var keys: Array = (j["fights"] as Dictionary).keys()
	keys.sort()
	var q := TakeoverFightRequest.from_fixture(j["fights"][keys[0]])
	s = TakeoverSetup.new_fight(TakeoverSetup.fight_config(q, C), q.seed, q.deck, C)
	# a plain wheel: 0..2 yours (NODE, TURRET, NODE), the rest corp NODEs at 5, no statuses, no implants or powers
	s.cfg.imps = PackedStringArray()
	s.rs = {}
	s.cs = {}
	s.powers = {}
	s.marks = {}
	s.charges = []
	for i in s.segs.size():
		var g: TakeoverSegmentState = s.segs[i]
		g.owner = TakeoverSegmentState.OWNER_US if i <= 2 else TakeoverSegmentState.OWNER_CORP
		g.type = "TURRET" if i == 1 else "NODE"
		g.hp = 5
		g.virus = 0
		g.st = {}


func _x(target: int = -1, card: String = "", up: int = 0) -> TakeoverOpContext:
	var x := TakeoverOpContext.make(s, C)
	x.ev = TakeoverEvent.for_card()
	x.target = target
	if card != "":
		x.card = TakeoverCardState.make(999, card, up)
		x.tier = up
	return x


func _run(ops: Array, x: TakeoverOpContext) -> void:
	TakeoverEffects.run(s, ops, x)


func test_every_vocabulary_op_of_the_fight_has_a_handler() -> void:
	var vocab: BOpVocabularyData = load(BOpData.VOCABULARY_PATH)
	var missing: Array = []
	for id in vocab.ops.keys():
		if not String(id).begins_with("r_") and not TakeoverEffects.has_handler(id):
			missing.append(id)
	assert_eq(missing, PENDING, "every fight operation has a handler")


func test_hit_damages_and_takes_at_zero() -> void:
	_run([{"op": "hit", "sel": "target", "n": 3}], _x(3, "BREACH"))
	assert_eq(s.segs[3].hp, 2)
	_run([{"op": "hit", "sel": "target", "n": 3}], _x(3, "BREACH"))
	assert_true(s.segs[3].is_ours(), "broken to 0 -> yours")
	assert_eq(s.segs[3].hp, s.cfg.flip_hp)
	assert_eq(s.chain, 1, "a take in the play phase counts toward CHAIN")


func test_hit_skips_a_segment_that_changed_side_and_per_target_amounts() -> void:
	s.segs[4].st = {"EXPOSED": 0}
	s.segs[5].st = {"WEAKENED": 2}
	_run([{"op": "hit", "sel": "corp_all", "n": {"count": "seg_stack_sum"}}], _x(-1, "AUDIT"))
	assert_eq(s.segs[5].hp, 3, "n per segment: its stack sum")
	assert_eq(s.segs[4].hp, 5, "n 0: no hit")


func test_status_lands_by_duration_rule_and_on_the_runner() -> void:
	_run([{"op": "status", "sel": "target", "st": "EXPOSED", "n": 2}], _x(4, "EXPOSE"))
	_run([{"op": "status", "sel": "target", "st": "EXPOSED", "n": 1}], _x(4, "EXPOSE"))
	assert_eq(int(s.segs[4].st["EXPOSED"]), 3)
	_run([{"op": "status", "sel": "runner", "st": "FOCUS", "n": 1}], _x())
	assert_eq(int(s.rs["FOCUS"]), 1)
	_run([{"op": "status", "sel": "runner", "st": "FOCUS", "n": -1}], _x())
	assert_false(s.rs.has("FOCUS"), "a negative n removes stacks")


func test_status_set_and_wheel_status() -> void:
	_run([{"op": "status", "sel": "wheel", "st": "ENRAGE", "n": 2}], _x())
	assert_eq(int(s.cs["ENRAGE"]), 2)
	_run([{"op": "status_set", "sel": "wheel", "st": "ENRAGE", "n": 0}], _x())
	assert_false(s.cs.has("ENRAGE"))


func test_heal_virus_spread_clear() -> void:
	_run([{"op": "heal", "sel": "target", "n": 2}], _x(0, "FORTIFY"))
	assert_eq(s.segs[0].hp, 7)
	_run([{"op": "virus", "sel": "target", "n": 2, "mode": "add"}], _x(5, "VIRUS"))
	_run([{"op": "virus", "sel": "target", "mode": "double"}], _x(5, "VIRUS"))
	assert_eq(s.segs[5].virus, 4)
	_run([{"op": "virus_spread", "from": "corp_infected", "n": 1}], _x())
	assert_eq(s.segs[4].virus, 1)
	assert_eq(s.segs[6].virus, 1)
	_run([{"op": "clear_virus", "sel": "target"}], _x(5, "VIRUS"))
	assert_eq(s.segs[5].virus, 0)


func test_draw_energy_guard() -> void:
	var h0: int = s.deck.hand.size()
	_run([{"op": "draw", "n": 1}], _x())
	assert_eq(s.deck.hand.size(), h0 + 1)
	var e0: int = s.en
	_run([{"op": "energy", "n": 2, "when": "now"}, {"op": "energy", "n": 1, "when": "next"}], _x())
	assert_eq(s.en, e0 + 2)
	assert_eq(s.bonus_e, 1)
	_run([{"op": "guard", "sel": "target", "n": 2, "mode": "add"}], _x(0, "GUARD"))
	assert_eq(int(s.guard[0]), 2)


func test_play_phase_draw_reshuffles_the_discard_when_the_draw_pile_is_empty() -> void:
	## PTB1 CB28: a draw card played mid-turn draws from the discard (shuffled on the fight stream) when the draw pile is empty.
	s.ph = "play"
	s.drawing = false
	s.deck.discard.append_array(s.deck.draw)
	s.deck.draw = []
	var total: int = s.deck.discard.size() + s.deck.hand.size()
	var h0: int = s.deck.hand.size()
	_run([{"op": "draw", "n": 1}], _x())
	assert_eq(s.deck.hand.size(), h0 + 1, "one card drawn from the shuffled discard")
	assert_eq(s.deck.discard.size() + s.deck.draw.size() + s.deck.hand.size(), total, "no card lost")
	assert_true(s.deck.discard.is_empty(), "the discard went into the draw pile")


func test_play_phase_draw_with_both_piles_empty_draws_nothing() -> void:
	s.ph = "play"
	s.drawing = false
	s.deck.draw = []
	s.deck.discard = []
	var h0: int = s.deck.hand.size()
	_run([{"op": "draw", "n": 2}], _x())
	assert_eq(s.deck.hand.size(), h0)


func test_draw_to_and_until_kind() -> void:
	var n: int = s.deck.hand.size()
	_run([{"op": "draw_to", "n": n + 2}], _x())
	assert_eq(s.deck.hand.size(), n + 2)
	var before: int = s.deck.hand.size()
	_run([{"op": "draw_until_kind", "max": 1, "kind": "POWER"}], _x())
	assert_eq(s.deck.hand.size(), before + 1, "max 1: one card")


func test_fire_your_turret_hits_its_corp_neighbors() -> void:
	s.segs[2].owner = TakeoverSegmentState.OWNER_CORP
	_run([{"op": "fire", "sel": "target", "times": 1}], _x(1, "OVERCLOCK"))
	assert_eq(s.segs[2].hp, 5 - s.cfg.turret_dmg)


func test_lockon_mark_unmark_scramble_disarm() -> void:
	_run([{"op": "lockon", "sel": "target"}, {"op": "lockon", "sel": "target"}], _x(0, "LOCKON"))
	assert_eq(s.lockon, [0])
	_run([{"op": "mark", "sel": "target"}], _x(4, "TAG"))
	assert_true(s.marks.has(4))
	_run([{"op": "unmark", "sel": "target"}], _x(4, "TAG"))
	assert_false(s.marks.has(4))
	_run([{"op": "scramble", "sel": "target"}, {"op": "disarm_type", "sel": "target"}], _x(4, "SCRAMBLE"))
	assert_eq(s.scram, [4])
	assert_eq(s.disarm, ["NODE"])


func test_charges_place_detonate_and_advance() -> void:
	_run([{"op": "charge", "sel": "target", "kind": "bomb", "delay": 2, "dmg": 4, "splash": 1}], _x(5, "TIMEBOMB"))
	assert_eq(s.charges.size(), 1)
	assert_eq(int(s.charges[0]["left"]), TakeoverRules.delay_of(s, 2, C))
	_run([{"op": "charges_advance", "n": 5, "floor": 1}], _x())
	assert_eq(int(s.charges[0]["left"]), 1)
	_run([{"op": "charges_detonate"}], _x())
	assert_eq(s.charges, [])
	assert_eq(s.segs[5].hp, 1)
	assert_eq(s.segs[4].hp, 4, "splash on the neighbor")


func test_take_and_retake() -> void:
	var e0: int = s.en
	_run([{"op": "take", "sel": "target", "energy": 1}], _x(6, "EXECUTE"))
	assert_true(s.segs[6].is_ours())
	assert_eq(s.en, e0 + 1 + s.cfg.chain_energy)
	_run([{"op": "retake", "sel": "target"}], _x(6))
	assert_false(s.segs[6].is_ours())


func test_power_turn_flags_nudge() -> void:
	_run([{"op": "power", "id": "OVERFLOW"}], _x())
	assert_eq(s.powers, {"OVERFLOW": 1})
	_run([{"op": "turn_flag", "flag": "jam"}, {"op": "turn_flag", "flag": "countermeasure", "sel": "target", "n": 3}], _x(0, "COUNTERMEASURE"))
	assert_true(s.jam)
	assert_eq(int(s.cm[0]), 3)
	var x := _x(-1, "NUDGE")
	x.dir = -1
	_run([{"op": "nudge", "n": 2}], x)
	assert_eq(s.nudge, -2)


func test_seal_own_spend_hp_branch_and_prev() -> void:
	_run([{"op": "seal_own", "sel": "target", "pay": 1, "pay_n": 2}], _x(0, "SANCTUARY"))
	assert_true(TakeoverHit.is_ps(s, 0))
	assert_eq(int(s.segs[0].st["SEALED"]), 1)
	s.segs[1].hp = 9
	_run([{"op": "spend_hp", "sel": "target", "keep": 2, "max": 4}, {"op": "hit", "sel": "target_nb_corp_raw", "n": {"count": "prev"}}], _x(1, "SPILLWAY"))
	assert_eq(s.segs[1].hp, 5)
	assert_eq(s.segs[2].hp, 5, "your neighbor is not hit")
	s.segs[2].owner = TakeoverSegmentState.OWNER_CORP
	_run([{"op": "branch", "if": {"c": "seg_hp_le", "n": 5}, "then": [{"op": "heal", "sel": "target", "n": 1}], "else": []}], _x(2, "EXECUTE"))
	assert_eq(s.segs[2].hp, 6, "the branch's own `if` picks then")


func test_junk_exhaust_worst_first() -> void:
	s.deck.hand.append(TakeoverCardState.make(9001, "GLITCH", 0))
	s.deck.hand.append(TakeoverCardState.make(9002, "BURN", 0))
	_run([{"op": "junk_exhaust", "n": 1}, {"op": "draw", "n": 1, "if": {"c": "prev_gt0"}}], _x())
	assert_eq(s.deck.exh[s.deck.exh.size() - 1].id, 9002, "BURN ranks before GLITCH (page JUNKPRI)")


func test_named_bastion_detonate_and_block_hp() -> void:
	s.marks = {4: 1}
	_run([{"op": "named", "id": "detonate_marks", "args": {"dmg": 2, "splash": 1}}], _x())
	assert_eq(s.segs[4].hp, 3)
	assert_eq(s.segs[5].hp, 4)
	assert_eq(s.marks, {})
	s.segs[3].hp = 9
	_run([{"op": "named", "id": "bastion", "args": {"per": 1, "max": 10, "guard_mul": 2}}], _x(2, "BASTION"))
	assert_eq(s.segs[2].hp, 5 + 3, "3 owned x 1")
	assert_eq(s.segs[3].hp, 6, "the corp neighbor takes the same")
	s.cfg.syn_block_hp = 2
	_run([{"op": "named", "id": "syn_block_hp", "args": {"sel": "target"}}], _x(0, "GUARD"))
	assert_eq(s.segs[0].hp, 7)


func test_virus_purge_hit_scrub_stack_mul() -> void:
	s.segs[6].virus = 2
	_run([{"op": "virus_purge_hit", "sel": "target", "per": 1}], _x(6, "VIRUS"))
	assert_eq(s.segs[6].virus, 0)
	assert_eq(s.segs[6].hp, 3)
	s.segs[7].virus = 3
	_run([{"op": "scrub", "n": 2}], _x())
	assert_eq(s.segs[7].virus, 1)
	s.segs[8].st = {"EXPOSED": 2}
	_run([{"op": "stack_mul", "sel": "target", "sts": ["EXPOSED"], "mul": 2, "virus_if": "EXPOSED"}], _x(8, "EXPOSE"))
	assert_eq(int(s.segs[8].st["EXPOSED"]), 4)
	assert_eq(s.segs[8].virus, 1)


func test_marks_purge_spread_and_defuse() -> void:
	s.marks = {5: 1}
	_run([{"op": "mark_spread"}], _x())
	assert_eq(s.marks.keys().size(), 3)
	_run([{"op": "purge_marks", "charges": true}], _x())
	assert_eq(s.marks, {})
	s.charges = [{"i": 4, "left": 2, "dmg": 1, "sp": 0, "k": "bomb"}, {"i": 0, "left": 2, "hp": 1, "k": "lock"}]
	_run([{"op": "defuse", "n": 1}], _x())
	assert_eq(s.charges.size(), 1)
	assert_eq(String(s.charges[0]["k"]), "lock")


func test_runner_and_wheel_resets_and_debuffs() -> void:
	s.cs = {"ENRAGE": 3, "ADAPT": "card"}
	_run([{"op": "wheel_status_reset", "sts": ["ENRAGE", "ADAPT"]}], _x())
	assert_eq(s.cs, {"ENRAGE": 0, "ADAPT": ""})
	s.rs = {"TRACED": 1, "FOCUS": 2}
	_run([{"op": "clear_debuffs", "n": 0}], _x())
	assert_false(s.rs.has("TRACED"), "a debuff goes")
	assert_true(s.rs.has("FOCUS"), "a buff stays")
	s.rhp = 3
	s.cfg.card_heal = 1
	_run([{"op": "runner_heal", "n": 2}], _x())
	assert_eq(s.rhp, mini(5, s.rhp_max))


func test_shuffle_discard_uses_the_fight_stream_once() -> void:
	s.deck.discard = s.deck.draw.slice(0, 3)
	s.deck.draw = s.deck.draw.slice(3)
	var n: int = s.deck.discard.size() + s.deck.draw.size()
	var t := s.copy()
	_run([{"op": "shuffle_discard"}], _x())
	assert_eq(s.deck.draw.size(), n)
	assert_eq(s.deck.discard.size(), 0)
	assert_ne(s.rng.get_state(), t.rng.get_state(), "one shuffle on the fight stream")


func test_replay_card_twin_repeats_while_the_target_stands() -> void:
	s.segs[5].hp = 20
	var x := _x(5, "BREACH")
	_run([{"op": "replay_card", "times": 2, "free": true}], x)
	assert_eq(s.segs[5].hp, 20 - 2 * 3, "BREACH twice more")


func test_cancel_records_the_cancelled_event() -> void:
	_run([{"op": "cancel", "what": "protocol"}], _x())
	assert_eq(String(s.flags["cancel"]), "protocol")


func test_standing_rows_do_nothing_as_steps() -> void:
	var t := TakeoverDigest.of(s, C)
	for id in ["trigger", "damage_mod", "cost_mod", "rule_mod", "start_status", "start_mod", "status_extend", "play_lock", "barrier", "immune", "fight_flag", "health_mod"]:
		assert_eq((TakeoverEffects.registry()[id] as TakeoverOpHandler).apply({"op": id}, _x()), 0)
	assert_eq(TakeoverDigest.first_diff(TakeoverDigest.of(s, C), t), "")
