extends GutTest
## Slice SY5 (prototype v45, designer 2026-11-16: "fights fixed on the corp side: opening + loop + enrage, only
## randomness = which enemy"; ENGINE_ORDER H). With the fight lever planRule 1 every wheel x strength row plays its one
## authored plan (content/b/fight_plan, generated from fight_plans.json): the wheel, its integrity, the start segment
## and the escalation order are the plan's; turn t's spins and plan step are opening[t-1] for t <= openLen, then
## loop[(t - openLen - 1) mod len]; the boss reads its steps from its current phase; the junk dump goes in at fixed
## depths. The player's side (deck shuffle and draws) is bit-exact the v44 one. planRule 0 is the v44 seeded fight
## (test_takeover_golden_fights replays a frozen v44 slice). The enrage pressure rows of every plan equal the engine's
## escalation formulas.

const INPUTS := "res://tests/fixtures/b_golden_fights/inputs.json"
const TURNS := 30
const SEQ := "res://tools/proto_web/export/data/sequence_check.json"

var K: TakeoverContent = null
var _row0: Dictionary = {}
var _keep: Dictionary = {}


func before_all() -> void:
	K = TakeoverContent.shared()
	var rows: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string(INPUTS)) as Dictionary)["fights"]
	var keys: Array = rows.keys()
	keys.sort()
	_row0 = rows[keys[0]]


func before_each() -> void:
	_keep = {"planRule": K.levers["planRule"], "enrageTurn": K.levers["enrageTurn"]}


func after_each() -> void:
	for k in _keep:
		K.levers[k] = _keep[k]


## A request for one plan key on the first golden fight's runner (deck, implants, class).
func _req(key: String, imps: PackedStringArray = PackedStringArray()) -> TakeoverFightRequest:
	var p: BFightPlanData = K.fight_plans[key]
	var q := TakeoverFightRequest.from_fixture(_row0)
	q.arch = p.wheel
	q.pv = ""
	q.esc_from_add = 0
	q.hp_bonus_add = 0
	q.imps = imps
	if p.row == "boss":
		q.node_type = "boss"
		q.row = 6
	elif p.row.begins_with("e"):
		q.node_type = "elite"
		q.row = int(p.row.substr(1))
	else:
		q.node_type = "fight"
		q.row = int(p.row)
	return q


func _keys() -> Array:
	var ks: Array = K.fight_plans.keys()
	IdSort.sort_ids(ks)
	return ks


func test_the_plans_are_data() -> void:
	assert_eq(K.fight_plans.size(), 337, "28 wheels x 12 rows + the boss")
	assert_eq(K.lv("planRule"), 1, "planRule 1 (v45 default)")
	assert_eq(K.lv("openLen"), 3, "openLen 3")
	assert_eq(K.lv("enrageTurn"), 0, "enrageTurn 0: each plan's own")
	var bad: Array = []
	for k in _keys():
		var p: BFightPlanData = K.fight_plans[k]
		if not p.validate().is_empty():
			bad.append("%s: %s" % [k, str(p.validate())])
		if TakeoverSetup.plan_key_of(_req(k)) != k:
			bad.append("%s: planKeyOf gives %s" % [k, TakeoverSetup.plan_key_of(_req(k))])
	assert_eq(bad, [], "\n".join(bad))
	assert_eq((K.fight_plans["boss:boss"] as BFightPlanData).phases.size(), 3, "the boss: one timeline per phase")


## Every plan: the fight starts on the plan's wheel, integrity, start segment and escalation order; the spins and steps
## of turns 1..TURNS are the plan's records; the corp side is the same for any seed.
func test_every_plan_sets_up_and_runs_its_script() -> void:
	var bad: Array = []
	for k in _keys():
		var p: BFightPlanData = K.fight_plans[k]
		var q := _req(k)
		var cfg: TakeoverFightConfig = TakeoverSetup.fight_config(q, K)
		if cfg.plan_key != k:
			bad.append("%s: config plan %s" % [k, cfg.plan_key])
			continue
		var s: TakeoverState = TakeoverSetup.new_fight(cfg, q.seed, q.deck, K)
		var soft: int = int(cfg.soft.get("hp", 0))
		if s.segs[0].hp != p.start or cfg.start_hp != p.start:
			bad.append("%s: start segment %d, plan %d" % [k, s.segs[0].hp, p.start])
		for i in BFightPlanData.SEGMENTS:
			var g: TakeoverSegmentState = s.segs[i + 1]
			if g.type != p.types[i] or g.hp != p.hp[i] + cfg.hp_bonus - p.hp_bonus0 - soft:
				bad.append("%s: segment %d %s %d" % [k, i + 1, g.type, g.hp])
				break
		if s.esc_order != p.esc_order:
			bad.append("%s: escalation order %s" % [k, str(s.esc_order)])
		if cfg.esc_from != p.enrage_turn:
			bad.append("%s: escalation from %d, plan %d" % [k, cfg.esc_from, p.enrage_turn])
		TakeoverSetup.intent_to(s, TURNS, K)
		var tl: Dictionary = p.timeline(0)
		for t in range(1, TURNS + 1):
			var rec: Array = BFightPlanData.record(tl, t)
			if s.intent[t - 1] != int(rec[0]) or s.intent2[t - 1] != int(rec[1]):
				bad.append("%s: turn %d spins %d / %d" % [k, t, s.intent[t - 1], s.intent2[t - 1]])
				break
		var other: TakeoverState = TakeoverSetup.new_fight(cfg, q.seed + 7919, q.deck, K)
		TakeoverSetup.intent_to(other, TURNS, K)
		if JSON.stringify(_corp_side(s)) != JSON.stringify(_corp_side(other)):
			bad.append("%s: the corp side moves with the seed" % k)
	assert_eq(bad, [], "\n".join(bad.slice(0, 20)))


func _corp_side(s: TakeoverState) -> Dictionary:
	var segs: Array = []
	for g in s.segs:
		segs.append([g.owner, g.type, g.hp])
	return {"segs": segs, "intent": s.intent.slice(0, TURNS), "intent2": s.intent2.slice(0, TURNS), "esc": Array(s.esc_order)}


## The plan step of turn t is the record's (step and signature); a boss in phase 2 reads phase 2's record while its
## spins stay phase 1's.
func test_steps_follow_the_records_and_the_boss_phase() -> void:
	for k in ["shatter:6", "swarm:e3", "gyro:5", "boss:boss"]:
		var p: BFightPlanData = K.fight_plans[k]
		var q := _req(k)
		var s: TakeoverState = TakeoverSetup.new_fight(TakeoverSetup.fight_config(q, K), q.seed, q.deck, K)
		for bp in ([1, 2, 3] if k == "boss:boss" else [1]):
			s.bp = bp
			for t in range(1, TURNS + 1):
				var rec: Array = BFightPlanData.record(p.timeline(bp - 1), t)
				s.turn = t
				var st: Dictionary = TakeoverPlan.step_at(s, t, K)
				if TakeoverRules.soft_on(s) or not s.cfg.seq_on:
					continue
				var want: String = String(rec[2])
				if want == "":
					assert_true(st.is_empty(), "%s phase %d turn %d: no step" % [k, bp, t])
					continue
				if want == TakeoverPlan.STEP_GLITCH and s.cfg.junk_glitch == 0:  # SY14: no GLITCH dump (test_sy14_junk_glitch)
					assert_false(String(st.get("name", "")).contains("GLITCH"), "%s phase %d turn %d: no GLITCH step" % [k, bp, t])
					continue
				var nm: String = (K.plan_steps[want] as BPlanStepData).display_name
				if int(rec[3]) != 0:
					nm += " + " + (K.plan_steps[TakeoverRules.STEP_SIGNATURE] as BPlanStepData).display_name
				assert_eq(String(st.get("name", "")), nm, "%s phase %d turn %d step" % [k, bp, t])
		s.bp = 2
		s.intent.clear()
		s.intent2.clear()
		TakeoverSetup.intent_to(s, 6, K)
		assert_eq(s.intent[4], int(BFightPlanData.record(p.timeline(0), 5)[0]), "%s: spins from the first timeline" % k)


## The player's side is bit-exact v44: with the same seed the hand and the draw pile are the planRule 0 ones (the
## layout shuffle still runs and is thrown away).
func test_the_deck_shuffle_is_the_v44_one() -> void:
	for k in ["berserk:1", "noise:5", "mimic:e4", "boss:boss"]:
		var q := _req(k)
		var s1: TakeoverState = TakeoverSetup.new_fight(TakeoverSetup.fight_config(q, K), q.seed, q.deck, K)
		K.levers["planRule"] = 0
		var c0: TakeoverFightConfig = TakeoverSetup.fight_config(q, K)
		var s0: TakeoverState = TakeoverSetup.new_fight(c0, q.seed, q.deck, K)
		K.levers["planRule"] = 1
		assert_eq(c0.plan_key, "", "%s: no plan with planRule 0" % k)
		assert_eq(TakeoverDeckState.ids_of(s1.deck.hand), TakeoverDeckState.ids_of(s0.deck.hand), "%s: the same hand" % k)
		assert_eq(TakeoverDeckState.ids_of(s1.deck.draw), TakeoverDeckState.ids_of(s0.deck.draw), "%s: the same draw pile" % k)
		assert_eq(s1.rng.get_state(), s0.rng.get_state(), "%s: the fight stream stands at the same draw" % k)


## The junk dump with a plan: n cards at floor((len + 1) * (k + 1) / (n + 1)), no draw from the fight stream.
func test_the_junk_dump_goes_in_at_fixed_depths() -> void:
	var q := _req("swarm:5")
	var s: TakeoverState = TakeoverSetup.new_fight(TakeoverSetup.fight_config(q, K), q.seed, q.deck, K)
	var before: Array = TakeoverDeckState.ids_of(s.deck.draw)
	var rng0: int = s.rng.get_state()
	var h := TakeoverOpJunkIn.new()
	var card: String = String(K.junk.keys()[0])
	h.apply({"op": "junk_in", "n": 2, "card": card}, TakeoverOpContext.make(s, K))
	var want: Array = before.duplicate()
	want.insert(int((want.size() + 1) * 1 / 3), TakeoverOpJunkIn.JUNK_ID_BASE + 1)
	want.insert(int((want.size() + 1) * 2 / 3), TakeoverOpJunkIn.JUNK_ID_BASE + 2)
	assert_eq(TakeoverDeckState.ids_of(s.deck.draw), want, "fixed depths")
	assert_eq(s.rng.get_state(), rng0, "no random call")
	K.levers["planRule"] = 0
	var s0: TakeoverState = TakeoverSetup.new_fight(TakeoverSetup.fight_config(q, K), q.seed, q.deck, K)
	var r0: int = s0.rng.get_state()
	h.apply({"op": "junk_in", "n": 2, "card": card}, TakeoverOpContext.make(s0, K))
	assert_ne(s0.rng.get_state(), r0, "planRule 0: the v44 shuffle draws")


## The enrage turn: the plan's, plus the implants' esc_from (FAILSAFE +1); the lever enrageTurn above 0 overrides
## every plan; the plan's part of turn t (opening, loop, enrage).
func test_the_enrage_turn_and_the_plan_part() -> void:
	var k: String = "tracer:3"
	var p: BFightPlanData = K.fight_plans[k]
	var fs: String = ""
	for imp in K.implants.keys():
		for op in (K.implants[imp] as BImplantData).ops.get("base", []):
			if String(op["op"]) == "start_mod" and String(op["field"]) == "esc_from":
				fs = String(imp)
	assert_ne(fs, "", "an implant delays the escalation")
	assert_eq(TakeoverSetup.fight_config(_req(k), K).esc_from, p.enrage_turn, "the plan's enrage turn")
	assert_eq(TakeoverSetup.fight_config(_req(k, PackedStringArray([fs])), K).esc_from, p.enrage_turn + 1, "+1 with the delaying implant")
	K.levers["enrageTurn"] = 5
	assert_eq(TakeoverSetup.fight_config(_req(k), K).esc_from, 5, "the lever overrides every plan")
	K.levers["enrageTurn"] = 0
	var q := _req(k)
	var s: TakeoverState = TakeoverSetup.new_fight(TakeoverSetup.fight_config(q, K), q.seed, q.deck, K)
	assert_eq(TakeoverPlan.plan_part(s, 1, K), {"part": "opening", "i": 1, "n": 3, "next": "opening"})
	assert_eq(TakeoverPlan.plan_part(s, 3, K)["next"], "loop")
	assert_eq(TakeoverPlan.plan_part(s, p.enrage_turn - 1, K), {"part": "loop", "i": 0, "n": 3, "next": "enrage"})
	assert_eq(TakeoverPlan.plan_part(s, p.enrage_turn, K)["part"], "enrage")
	s.esc_delay = 1
	assert_eq(TakeoverPlan.plan_part(s, p.enrage_turn, K)["part"], "loop", "STALL delays the enrage")


## The enrage pressure rows of every plan (armed types, integrity added so far, damage ramp, for each enrage turn
## until the caps lift, then the tail per further turn) equal the engine's escalation formulas from the plan's enrage
## turn and escalation order.
func test_the_enrage_rows_match_the_engine() -> void:
	var bad: Array = []
	for k in _keys():
		var p: BFightPlanData = K.fight_plans[k]
		var q := _req(k)
		var cfg: TakeoverFightConfig = TakeoverSetup.fight_config(q, K)
		var s: TakeoverState = TakeoverSetup.new_fight(cfg, q.seed, q.deck, K)
		var n: int = p.enrage_arm.size()
		var rows: Array = _engine_rows(s, n + 3)
		for i in n:
			var got: Array = rows[i]
			var want: Array = [p.enrage_arm[i], p.enrage_hp[i], p.enrage_dmg[i]]
			if got != want:
				bad.append("%s enrage turn %d: engine %s, plan %s" % [k, i + 1, str(got), str(want)])
				break
		# the tail (v48 data record then_once_the_caps_lift): from enrage turn from_enrage_turn (= n + 1, the rows' end)
		# integrity and ramp keep growing by hp_step / dmg_step per turn; armed = min(turn x arm_step, types of the
		# order), so every type at once on the first lifted turn.
		var tl: Dictionary = p.enrage_tail
		if int(tl["from_enrage_turn"]) != n + 1:
			bad.append("%s tail from_enrage_turn %d, rows end at %d" % [k, int(tl["from_enrage_turn"]), n])
			continue
		var tail: Array = [int(tl["integrity_added_to_every_corp_segment_so_far"]["hp_step"]), int(tl["damage_ramp_added_to_corp_hits"]["dmg_step"])]
		var arm_step: int = int(tl["armed_types"]["arm_step"])
		for i in range(n, n + 3):
			var d: Array = [rows[i][1] - rows[i - 1][1], rows[i][2] - rows[i - 1][2]]
			if d != tail:
				bad.append("%s enrage turn %d: tail %s, plan %s" % [k, i + 1, str(d), str(tail)])
				break
			if rows[i][0] != mini((i + 1) * arm_step, s.esc_order.size()):
				bad.append("%s enrage turn %d: armed %d" % [k, i + 1, rows[i][0]])
				break
	assert_eq(bad, [], "\n".join(bad.slice(0, 20)))


## v48 data: sequence_check.json `enrage_turn_by_turn` (the page's do-nothing player, 6 plans x 40 turns): the armed
## types (by name), the integrity added so far and the damage ramp of every enrage turn equal the engine's, the
## n = 21 jump (every type armed at once) included.
func test_the_enrage_turn_by_turn_table_matches_the_engine() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SEQ)) as Dictionary
	var table: Array = data["enrage_turn_by_turn"]
	assert_eq(table.size(), 6, "six plans")
	var bad: Array = []
	var jumps: int = 0
	for e in table:
		var k: String = String(e["plan"])
		var q := _req(k)
		var cfg: TakeoverFightConfig = TakeoverSetup.fight_config(q, K)
		var s: TakeoverState = TakeoverSetup.new_fight(cfg, q.seed, q.deck, K)
		var turns: Array = e["turns"]
		if turns.size() != 40:
			bad.append("%s: %d turns" % [k, turns.size()])
			continue
		var steps: int = 0
		for i in range(1, 41):
			s.turn = cfg.esc_from + i - 1
			var n: int = TakeoverResolver.esc_n(s)
			var arms: Array = TakeoverResolver.esc_arms(s, n)
			if n > 0 and cfg.esc_hp > 0 and (TakeoverResolver.cap_off(s) or steps * cfg.esc_hp < cfg.esc_hp_max):
				steps += 1
			var row: Dictionary = turns[i - 1]
			var want_arm: Array = row["armed_types"]
			var got := [i, arms.size(), steps * cfg.esc_hp, TakeoverResolver.ramp_dmg(s, TakeoverResolver.ramp_n(s))]
			var want := [int(row["enrage_turn"]), want_arm.size(), int(row["integrity_added_to_every_corp_segment_so_far"]), int(row["damage_ramp_added_to_corp_hits"])]
			if str(arms) != str(want_arm):
				bad.append("%s n=%d armed %s, page %s" % [k, i, str(arms), str(want_arm)])
				break
			if got != want:
				bad.append("%s n=%d engine %s, page %s" % [k, i, str(got), str(want)])
				break
			if i == 21 and arms.size() == s.esc_order.size() and (turns[19]["armed_types"] as Array).size() < arms.size():
				jumps += 1
	assert_eq(bad, [], "
".join(bad.slice(0, 20)))
	assert_gt(jumps, 0, "at least one plan shows the n = 21 jump to every type")


## [armed types, integrity added so far, ramp] for enrage turns 1..m (the engine's esc_n / esc_arms / ramp_dmg and
## the END TURN's escalation step).
func _engine_rows(s: TakeoverState, m: int) -> Array:
	var c: TakeoverFightConfig = s.cfg
	var out: Array = []
	var steps: int = 0
	for i in range(1, m + 1):
		s.turn = c.esc_from + i - 1
		var n: int = TakeoverResolver.esc_n(s)
		var v: int = TakeoverResolver.esc_arms(s, n).size()
		if n > 0 and c.esc_hp > 0 and (TakeoverResolver.cap_off(s) or steps * c.esc_hp < c.esc_hp_max):
			steps += 1
		out.append([v, steps * c.esc_hp, TakeoverResolver.ramp_dmg(s, TakeoverResolver.ramp_n(s))])
	return out
