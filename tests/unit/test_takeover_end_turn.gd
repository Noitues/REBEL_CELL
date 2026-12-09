extends GutTest
## Slice S4 rules: END TURN (TakeoverResolver), its plan ops, the END TURN statuses, the exact forecast
## (TakeoverForecast: preview == result on 300 seeded random turns and on the PORT_SPEC 13.1 thrown-out case, the
## trace replays to the forecast's board), no turn limit, every health-loss source has an answer, ties by index.
## Status tests compare a run with the status against the same run without it, so the rest of the turn cancels out.

const INPUTS := "res://tests/fixtures/b_golden_fights/inputs.json"
## Seeded random turns the forecast is checked on (brief S4: 300).
const RANDOM_TURNS := 300
## The longest random fight (END TURNs) before the next fixture is used.
const RANDOM_FIGHT_TURNS := 12
const NO_LIMIT_TURNS := 60

var C: TakeoverContent = null
var rows: Dictionary = {}
var keys: Array = []


func before_all() -> void:
	C = TakeoverContent.shared()
	rows = (JSON.parse_string(FileAccess.get_file_as_string(INPUTS)) as Dictionary)["fights"]
	keys = rows.keys()
	keys.sort()


func _fight(f: String) -> TakeoverState:
	var q := TakeoverFightRequest.from_fixture(rows[f])
	TakeoverResolver.register()
	return TakeoverSetup.new_fight(TakeoverSetup.fight_config(q, C), q.seed, q.deck, C)


## A quiet fight: no plan, no escalation, no counter rule, no statuses, implants or powers; 0..2 yours (NODE, TURRET,
## NODE), the rest corp NODEs at 5; counterattack 0 and JAM on, so only what a test adds acts.
func _quiet() -> TakeoverState:
	var s: TakeoverState = _fight(String(keys[0]))
	var c: TakeoverFightConfig = s.cfg
	c.seq_on = false
	c.esc_from = 0
	c.esc_dmg_from = 0
	c.soft = {}
	c.cnt = {}
	c.retake = {}
	c.boss = false
	c.pv = ""
	c.counter = 0
	c.imps = PackedStringArray()
	c.hit_runner = 0
	s.bp = 1
	s.rs = {}
	s.cs = {}
	s.powers = {}
	s.marks = {}
	s.charges = []
	s.walls = []
	s.jam = true
	for i in s.segs.size():
		var g: TakeoverSegmentState = s.segs[i]
		g.owner = TakeoverSegmentState.OWNER_US if i <= 2 else TakeoverSegmentState.OWNER_CORP
		g.type = "TURRET" if i == 1 else "NODE"
		g.hp = 5
		g.virus = 0
		g.st = {}
	return s


## Resolves a copy of `s` with `mod` applied first; returns the copy.
func _after(s: TakeoverState, mod: Callable = Callable()) -> TakeoverState:
	var t: TakeoverState = s.copy()
	if mod.is_valid():
		mod.call(t)
	TakeoverResolver.end_turn(t, C)
	return t


# ------------------------------------------------------------------------------------------- END TURN statuses

func test_corrode_ticks_a_corp_segment() -> void:
	var s := _quiet()
	var base := _after(s)
	var t := _after(s, func(x: TakeoverState) -> void: x.segs[6].st["CORRODE"] = 2)
	assert_eq(base.segs[6].hp - t.segs[6].hp, 2 * C.lv("stCorrode"), "CORRODE: stacks x stCorrode at END TURN")
	assert_eq(int(t.segs[6].st.get("CORRODE", 0)), 2, "CORRODE is permanent")


func test_harden_grows_unhit_corp_segments_only() -> void:
	var s := _quiet()
	var base := _after(s)
	var t := _after(s, func(x: TakeoverState) -> void:
		x.cs["HARDEN"] = 2
		x.flags["hitT"] = {7: 1})
	assert_eq(t.segs[6].hp - base.segs[6].hp, 2, "an unhit corp segment gains HARDEN")
	assert_eq(t.segs[7].hp - base.segs[7].hp, 0, "a segment hit this turn does not")
	assert_eq(t.segs[1].hp - base.segs[1].hp, 0, "yours do not")


func test_plating_ticks_your_segments() -> void:
	var s := _quiet()
	var base := _after(s)
	var t := _after(s, func(x: TakeoverState) -> void: x.rs["PLATING"] = 2)
	for i in [0, 1, 2]:
		assert_eq(t.segs[i].hp - base.segs[i].hp, 2 * C.lv("stPlating"), "PLATING on your segment %d" % i)
	assert_eq(t.segs[6].hp - base.segs[6].hp, 0)


func test_reboot_returns_a_segment_unless_both_neighbors_are_yours() -> void:
	var s := _quiet()
	var t := _after(s, func(x: TakeoverState) -> void: x.segs[2].st["REBOOT"] = 1)
	assert_eq(t.segs[2].owner, TakeoverSegmentState.OWNER_CORP, "REBOOT at 0 next to a corp segment: back to the corp")
	var u := _after(s, func(x: TakeoverState) -> void: x.segs[1].st["REBOOT"] = 1)
	assert_true(u.segs[1].is_ours(), "both neighbors yours: it stays")
	assert_eq(int(u.segs[1].st.get("REBOOT", 0)), 1, "and the counter waits at 1")
	var w := _after(s, func(x: TakeoverState) -> void: x.segs[2].st["REBOOT"] = 3)
	assert_eq(int(w.segs[2].st.get("REBOOT", 0)), 2, "REBOOT counts down one per END TURN")


func test_jammed_hand_and_throttled_act_on_the_next_turn() -> void:
	var s := _quiet()
	var base := _after(s)
	var t := _after(s, func(x: TakeoverState) -> void:
		x.rs["JAMMED"] = 1
		x.rs["THROTTLED"] = 1)
	assert_eq(t.deck.hand.size(), base.deck.hand.size() - 1, "JAMMED HAND: one card fewer")
	assert_eq(t.en, maxi(0, base.en - 1), "THROTTLED: one energy fewer")
	assert_false(t.rs.has("JAMMED") or t.rs.has("THROTTLED"), "both are used up")


func test_traced_doubles_a_health_loss_and_shroud_absorbs() -> void:
	var s := _quiet()
	s.cfg.counter = 9
	s.segs[1].hp = 1
	s.segs[2].hp = 1
	s.segs[2].type = "NODE"
	var base := _after(s)
	var lost: int = s.rhp - base.rhp
	assert_gt(lost, 0, "the counterattack retakes a segment")
	var t := _after(s, func(x: TakeoverState) -> void: x.rs["TRACED"] = 1)
	assert_eq(s.rhp - t.rhp, lost * 2, "TRACED doubles it")
	assert_false(t.rs.has("TRACED"), "TRACED is used up")
	var u := _after(s, func(x: TakeoverState) -> void: x.rs["SHROUD"] = 1)
	assert_eq(s.rhp - u.rhp, lost - 1, "SHROUD absorbs one")
	assert_false(u.rs.has("SHROUD"))
	var q := _quiet()
	var v := _after(q, func(x: TakeoverState) -> void: x.rs["TRACED"] = 1)
	assert_eq(v.rhp, q.rhp, "no loss: nothing doubled")
	assert_true(v.rs.has("TRACED"), "TRACED waits for a loss")


func test_stun_cancels_one_protocol_then_cools_down() -> void:
	var s := _quiet()
	s.jam = false
	s.segs[4].type = "TURRET"
	s.segs[3].owner = TakeoverSegmentState.OWNER_US
	s.segs[3].hp = 20
	TakeoverSetup.intent_to(s, s.turn, C)
	s.intent[s.turn - 1] = 0
	var base := _after(s)
	var t := _after(s, func(x: TakeoverState) -> void: x.segs[4].st["STUN"] = 1)
	assert_lt(base.segs[3].hp, 20, "the pointed corp TURRET hits your neighbor")
	# the corp NODEs hit it too (both runs alike): STUN takes exactly the TURRET's hit away
	# SY35 (corpAllAct 1): the pointed corp TURRET acts pointed_acts times, a STUN stops every one of them
	var acts: int = maxi(1, s.cfg.pointed_acts) if C.lv("corpAllAct") != 0 else 1
	assert_eq(t.segs[3].hp - base.segs[3].hp, int(s.cfg.pro["turret"]) * acts, "STUNned the TURRET does not hit")
	assert_false(int(t.segs[4].st.get("STUN", 0)) > 0, "STUN is used")
	assert_eq(int(t.segs[4].st.get("STUNCD", 0)), C.lv("stStunCd") - 1, "the cooldown started and ticked once")


# ------------------------------------------------------------------------------------------- plan ops

func _x(s: TakeoverState) -> TakeoverOpContext:
	var x := TakeoverOpContext.make(s, C)
	x.ev = TakeoverEvent.new()
	return x


func test_aim_and_crush_lands_next_turn_with_its_penalty() -> void:
	var s := _quiet()
	s.cfg.crush_dmg = 6
	s.segs[0].hp = 6
	s.segs[1].hp = 9
	s.segs[2].hp = 6
	var x := _x(s)
	TakeoverEffects.run(s, [{"op": "aim", "kind": "crush"}], x)
	assert_eq(int(s.flags["aim"]["i"]), 0, "the toughest breakable segment, lower index on a tie")
	s.turn += 1
	s.guard = {0: 1}
	TakeoverEffects.run(s, [{"op": "aim_land", "kind": "crush", "n": 6, "pen": 2}], x)
	assert_eq(s.segs[0].owner, TakeoverSegmentState.OWNER_CORP, "CRUSH ignores GUARD")
	assert_eq(x.ev.crush_pen, 2)
	assert_false(s.flags.has("aim"), "the lock is used up")


func test_wave_runs_your_arc_and_stops_at_your_wall() -> void:
	var s := _quiet()
	s.cfg.wave_b = 2
	s.cfg.wave_s = 1
	s.cfg.wave_l = 5
	var x := _x(s)
	TakeoverEffects.run(s, [{"op": "aim", "kind": "wave"}], x)
	assert_eq(int(s.flags["aim"]["i"]), 0)
	s.turn += 1
	s.pw = [1]
	TakeoverEffects.run(s, [{"op": "aim_land", "kind": "wave", "pen": 1}], x)
	assert_eq([s.segs[0].hp, s.segs[1].hp, s.segs[2].hp], [3, 2, 5], "2 then 3; the wall at 1|2 stops it")


func test_junk_in_shuffles_ids_from_9001() -> void:
	var s := _quiet()
	var n0: int = s.deck.draw.size()
	var r0: int = s.rng.get_state()
	TakeoverEffects.run(s, [{"op": "junk_in", "card": "BURN", "n": 2}], _x(s))
	assert_eq(s.deck.draw.size(), n0 + 2)
	var ids: Array = TakeoverDeckState.ids_of(s.deck.draw)
	assert_true(ids.has(9001) and ids.has(9002))
	assert_ne(s.rng.get_state(), r0, "one shuffle on the fight stream")


func test_seal_corp_and_wall_corp_pick_by_rule_with_index_ties() -> void:
	var s := _quiet()
	s.cfg.arch = "swarm"
	s.cfg.seal_n = 1
	var x := _x(s)
	TakeoverEffects.run(s, [{"op": "seal_corp"}], x)
	assert_eq(s.sealed, [3], "weakest corp segment, lower index on a tie")
	assert_eq(int(s.segs[3].st.get("SEALED", 0)), 1)
	var w := _quiet()
	w.cfg.arch = "firewall"
	w.cfg.wall_n = 1
	w.segs[8].hp = 9
	TakeoverEffects.run(w, [{"op": "wall_corp", "rule": "plan"}], _x(w))
	assert_eq(w.walls, [7], "the key segment's left boundary first")


func test_wall_own_beside_and_lowest() -> void:
	var s := _quiet()
	var x := _x(s)
	x.target = 2
	TakeoverEffects.run(s, [{"op": "wall_own", "mode": "beside_target", "n": 1}], x)
	assert_eq(s.pw, [1], "right of 2 is corp: the left boundary")
	TakeoverEffects.run(s, [{"op": "wall_own", "mode": "lowest", "n": 2}], x)
	assert_eq(s.pw, [1, 0], "the lowest free boundary")


# ------------------------------------------------------------------------------------------- forecast

## The forecast equals the real END TURN on 300 seeded random turns over every golden fight setup (all strength
## rows, wheels, bosses with their phases, walls / seals, crush / surge plans): the digest after END TURN, and the
## trace replays to the forecast's board.
func test_forecast_equals_real_on_random_turns() -> void:
	var pick := ProtoRng.from_state(20261115)
	var turns: int = 0
	var bad: Array[String] = []
	var k: int = 0
	var kinds: Dictionary = {}
	while turns < RANDOM_TURNS:
		var f: String = String(keys[k % keys.size()])
		k += 1
		var ss := TakeoverSession.make(_fight(f), C)
		ss.s.rhp = maxi(ss.s.rhp, 60)
		for t in RANDOM_FIGHT_TURNS:
			if ss.s.outcome != "" or turns >= RANDOM_TURNS:
				break
			_random_plays(ss, pick)
			if ss.s.outcome != "":
				break
			var before: TakeoverState = ss.s.copy()
			var fc: Dictionary = TakeoverForecast.of(ss.s, C)
			ss.end_turn()
			turns += 1
			var d: String = TakeoverDigest.first_diff(TakeoverDigest.of(ss.s, C), TakeoverDigest.of(fc["state"], C))
			if d != "":
				bad.append("%s turn %d: %s" % [f, before.turn, d])
			var rb: Dictionary = TakeoverForecast.replay_trace(before, fc["trace"])
			if rb != TakeoverForecast.board_of(ss.s):
				bad.append("%s turn %d: the trace does not replay to the board" % [f, before.turn])
			kinds["boss_p%d" % ss.s.bp if ss.s.cfg.boss else "row"] = true
			if not ss.s.walls.is_empty() or not ss.s.sealed.is_empty():
				kinds["walls_seals"] = true
			if fc["ev"].crush_pen > 0 or ss.s.flags.has("aim"):
				kinds["crush_wave"] = true
			if fc["thrown"]:
				kinds["thrown"] = true
	gut.p("forecast == real on %d random END TURNs; covered %s" % [turns, str(kinds.keys())])
	assert_eq(bad, [], "\n".join(bad.slice(0, 10)))
	assert_eq(turns, RANDOM_TURNS)
	for want in ["boss_p1", "row", "walls_seals", "crush_wave"]:
		assert_true(kinds.has(want), "the random turns reach %s" % want)


## A few legal plays chosen on a test stream (never the fight's).
func _random_plays(ss: TakeoverSession, pick: ProtoRng) -> void:
	for n in 4:
		var hand: Array = ss.s.deck.hand
		if hand.is_empty() or pick.next_below(4) == 0:
			return
		var hi: int = pick.next_below(hand.size())
		var opts: Array = []
		for t in range(-1, TakeoverState.N):
			opts.append(t)
		pick.shuffle(opts)
		for t in opts:
			if ss.play(hi, int(t), 1 if pick.next_below(2) == 0 else -1):
				break


## PORT_SPEC 13.1: one owned segment at 6 integrity next to two corp neighbors, turn 1 of a strength row 6
## PILEDRIVER-like wheel. The forecast reports the real loss exactly: the segment is broken, the runner is thrown out
## (hpWipe + the segment) and re-enters.
func test_forecast_reports_the_thrown_out_turn_of_port_spec_13_1() -> void:
	var q := TakeoverFightRequest.from_fixture(rows["fights/57_scripted_sf_piledriver_elite.json"])
	q.node_type = "fight"
	q.row = 6
	var s := TakeoverSetup.new_fight(TakeoverSetup.fight_config(q, C), q.seed, q.deck, C)
	TakeoverResolver.register()
	for i in s.segs.size():
		s.segs[i].owner = TakeoverSegmentState.OWNER_US if i == 0 else TakeoverSegmentState.OWNER_CORP
	s.segs[0].hp = 6
	s.segs[1].type = "TURRET"
	s.segs[11].type = "TURRET"
	# spin 0: the pointer at 4 lands on a TURRET, which arms both TURRETs next to yours; nothing of yours softens it
	TakeoverSetup.intent_to(s, s.turn, C)
	s.intent[s.turn - 1] = 0
	s.segs[4].type = "TURRET"
	s.cfg.imps = PackedStringArray()
	s.rs = {}
	var fc: Dictionary = TakeoverForecast.of(s, C)
	var real: TakeoverState = s.copy()
	var ev: TakeoverEvent = TakeoverResolver.end_turn(real, C)
	assert_true(ev.thrown, "the real END TURN throws the runner out")
	assert_true(fc["thrown"], "and the forecast says so")
	assert_eq(int(fc["hp_after"]), real.rhp, "the forecast health is the real health")
	assert_eq(real.rhp, s.rhp - s.cfg.hp_per_loss - s.cfg.hp_wipe, "the segment and the wipe")
	assert_eq(TakeoverDigest.first_diff(TakeoverDigest.of(real, C), TakeoverDigest.of(fc["state"], C)), "", "forecast state == real state")


func test_the_trace_names_step_source_target_and_amount_in_order() -> void:
	var s := _quiet()
	s.segs[6].virus = 2
	s.cfg.counter = 1
	var fc: Dictionary = TakeoverForecast.of(s, C)
	var tr: Array = fc["trace"]
	assert_false(tr.is_empty())
	var last: int = 0
	for e in tr:
		assert_true(int(e["step"]) >= last, "resolution order")
		last = int(e["step"])
		for f in ["n", "src", "src_seg", "label", "target", "kind", "amount"]:
			assert_true(e.has(f), "trace entry has %s" % f)
	var virus: Array = tr.filter(func(e: Dictionary) -> bool: return int(e["target"]) == 6 and String(e["kind"]) == "damage")
	assert_eq(int(virus[0]["step"]), TakeoverResolver.STEP_TICKS, "the virus tick is A3.5")
	assert_eq(TakeoverForecast.replay_trace(s, tr), TakeoverForecast.board_of(fc["state"]))


# ------------------------------------------------------------------------------------------- rulings

## No turn limit (designer 2026-11-10): a fight that nobody wins goes on; the turn counter never ends it.
func test_no_turn_limit() -> void:
	var s := _quiet()
	s.rhp = 100000
	for t in NO_LIMIT_TURNS:
		TakeoverResolver.end_turn(s, C)
	assert_eq(s.outcome, "", "no outcome from the turn count")
	assert_eq(s.turn, NO_LIMIT_TURNS + 1)


## "No unavoidable damage" (PORT_SPEC 3, ENGINE_ORDER A5): every source of health loss in a fight and the answer the
## player has to it. Fails when the content gains a health source (an end.health row, an aim_land penalty, a
## play health cost) that this list does not name, or when an answer card no longer exists.
func test_every_health_loss_source_has_an_answer() -> void:
	var answers: Dictionary = {
		"retaken segment (hpPerLoss)": ["FORTIFY", "GUARD", "BULWARK", "BREAKWATER"],
		"thrown out (hpWipe)": ["FORTIFY", "GUARD", "BREAKWATER"],
		"junk BURN in hand (burnHp)": ["SWEEP", "DEFRAG"],
		"status TRACED (doubles)": ["DEBUG"],
		"plan CRUSH (crushPen)": ["BREAKWATER", "JAM", "FORTIFY"],
		"plan WAVE (wavePen)": ["BULKHEAD", "CORDON", "JAM"],
		"direct trace (strength row hit, 0 on every row)": ["DISARM", "JAM"],
		"unique play health (chosen at play)": [],
	}
	var found: Array = ["retaken segment (hpPerLoss)", "thrown out (hpWipe)", "direct trace (strength row hit, 0 on every row)"]
	for k in C.junk.keys():
		for r in (C.junk[k] as BJunkData).ops.get("base", []):
			if String(r.get("on", "")) == "end.health":
				found.append("junk %s in hand (burnHp)" % k)
	for k in C.statuses.keys():
		for r in (C.statuses[k] as BStatusData).ops.get("base", []):
			if String(r.get("on", "")) == "end.health" and String(r["then"][0].get("mode", "")) != "absorb":
				found.append("status %s (doubles)" % k)
	for k in C.plan_steps.keys():
		for o in (C.plan_steps[k] as BPlanStepData).ops.get("base", []):
			if String(o.get("op", "")) == "aim_land":
				found.append("plan %s (%s)" % [String(o["kind"]).to_upper(), String(o["pen"]["lv"])])
	found.append("unique play health (chosen at play)")
	var unanswered: Array = []
	for f in found:
		if not answers.has(f):
			unanswered.append(f)
	assert_eq(unanswered, [], "every health-loss source is listed with its answer")
	for f in answers.keys():
		for card in answers[f]:
			assert_true(C.cards.has(card), "answer %s to %s exists" % [card, f])


## Ties are broken by index (CLAUDE.md rule 7) wherever END TURN picks: weakest (strike, retake, seal), toughest
## (crush), the wave's arc start.
func test_end_turn_picks_break_ties_by_index() -> void:
	var s := _quiet()
	var x := _x(s)
	assert_eq(TakeoverEffects.select({"sel": "ours_weakest_any"}, x), [0])
	assert_eq(TakeoverPlan.crush_pick(s), 0)
	s.segs[5].owner = TakeoverSegmentState.OWNER_US
	s.segs[6].owner = TakeoverSegmentState.OWNER_US
	s.segs[7].owner = TakeoverSegmentState.OWNER_US
	assert_eq(int(TakeoverPlan.wave_pick(s)["i"]), 0, "two arcs of 3: the lower start")
	s.segs[4].owner = TakeoverSegmentState.OWNER_US
	s.segs[4].type = "NODE"
	assert_eq(TakeoverEffects.select({"sel": "self_ours_nb_weakest", "hp_max": 9}, x.derive(3)), [2], "neighbors 2 and 4 tie: 2")


## SY2b (seed 3 / seed 4 street diffs): a clear of one debuff (AUTO-DOC at END TURN, FIELD REPAIR) takes the first
## present in the page's DEBUFFS order (TRACED, THROTTLED, STATIC, FRAGILE, JAMMED), not the id order. The forecast
## equals the result.
func test_a_one_debuff_clear_walks_the_page_debuff_order() -> void:
	assert_eq(Array(C.rules.debuff_order), ["TRACED", "THROTTLED", "STATIC", "FRAGILE", "JAMMED"], "statuses.json debuffs")
	var s := _quiet()
	s.cfg.imps = PackedStringArray(["AUTODOC"])
	s.rs = {"FRAGILE": 2, "TRACED": 1}
	var fc: Dictionary = TakeoverForecast.of(s, C)
	var t := _after(s)
	assert_false(t.rs.has("TRACED"), "AUTO-DOC clears TRACED, the first in the page order")
	assert_eq(int(t.rs.get("FRAGILE", 0)), 1, "FRAGILE stays and ticks down")
	assert_eq(TakeoverDigest.first_diff(TakeoverDigest.of(t, C), TakeoverDigest.of(fc["state"], C)), "", "forecast == result")
	var q := _quiet()
	q.rs = {"FRAGILE": 1, "STATIC": 1}
	TakeoverEffects.run(q, [{"op": "clear_debuffs", "n": 1}], _x(q))
	assert_eq(q.rs.keys(), ["FRAGILE"], "STATIC comes before FRAGILE in the page order")


## SY2b (seed 4 street diff 4): LEAK passes over a segment already at the floor (page: only segments above
## leakFloor are candidates), so the next weakest one loses the integrity. The forecast equals the result.
func test_leak_passes_over_a_segment_at_the_floor() -> void:
	var s := _quiet()
	var floor_hp: int = C.lv("leakFloor")
	s.segs[0].hp = floor_hp
	s.segs[1].hp = floor_hp + 2
	s.segs[2].hp = floor_hp + 1
	s.deck.hand.append(TakeoverCardState.make(9001, "LEAK", 0))
	var fc: Dictionary = TakeoverForecast.of(s, C)
	var base := _after(s, func(x: TakeoverState) -> void: x.deck.hand.clear())
	var t := _after(s)
	assert_eq(t.segs[0].hp, base.segs[0].hp, "the segment at the floor is passed over")
	assert_eq(base.segs[2].hp - t.segs[2].hp, mini(C.lv("leakDmg"), 1), "the weakest one above the floor loses it")
	assert_eq(t.segs[1].hp, base.segs[1].hp)
	assert_eq(TakeoverDigest.first_diff(TakeoverDigest.of(t, C), TakeoverDigest.of(fc["state"], C)), "", "forecast == result")
