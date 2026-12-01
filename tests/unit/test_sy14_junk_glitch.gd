extends GutTest
## SY14 (prototype V58c, fight lever junkGlitch, ENGINE_ORDER section R item 3; designer 2026-11-30: GLITCH "could not be played and had
## illegible text"). At junkGlitch 0 the plan step `gl` (DUMP GLITCH, 2) is resolved by one function (TakeoverPlan.step_at), so the strip
## name, the digest and the END TURN result agree: it dumps the first other junk kind of the same plan cycle, else NO DUMP. NOISE
## (stat, gl, stt) and BLOCK SERVER phase 1 (wl, tcs, gl) dump nothing; LANDFILL (bn, gl, pg) dumps 2 more BURN. At junkGlitch 1 it is the
## v58-1 step. The seeded fights are otherwise the same (the lever changes only that step).

const INPUTS := "res://tests/fixtures/b_golden_fights/inputs.json"
const TURNS := 30

var K: TakeoverContent = null
var _row0: Dictionary = {}


func before_all() -> void:
	K = TakeoverContent.shared()
	var rows: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string(INPUTS)) as Dictionary)["fights"]
	var keys: Array = rows.keys()
	keys.sort()
	_row0 = rows[keys[0]]


func _req(key: String) -> TakeoverFightRequest:
	var p: BFightPlanData = K.fight_plans[key]
	var q := TakeoverFightRequest.from_fixture(_row0)
	q.arch = p.wheel
	q.pv = ""
	q.esc_from_add = 0
	q.hp_bonus_add = 0
	q.imps = PackedStringArray()
	if p.row == "boss":
		q.node_type = "boss"
		q.row = 6
	else:
		q.node_type = "fight"
		q.row = int(p.row)
	return q


func _fight(key: String, glitch: int) -> TakeoverState:
	var q := _req(key)
	q.junk_glitch = glitch
	var cfg: TakeoverFightConfig = TakeoverSetup.fight_config(q, K)
	assert_eq(cfg.junk_glitch, glitch, "the request's lever reaches the fight")
	return TakeoverSetup.new_fight(cfg, q.seed, q.deck, K)


## The turns (1..TURNS) of a plan whose RECORD step is `gl`.
func _gl_turns(key: String, phase: int) -> Array[int]:
	var p: BFightPlanData = K.fight_plans[key]
	var out: Array[int] = []
	for t in range(1, TURNS + 1):
		if String(BFightPlanData.record(p.timeline(phase), t)[BFightPlanData.T_STEP]) == "gl":
			out.append(t)
	return out


func _junk_count(s: TakeoverState, kind: String) -> int:
	var n: int = 0
	for z in [s.deck.hand, s.deck.draw, s.deck.discard, s.deck.exh]:
		for c in z:
			if (c as TakeoverCardState).k == kind:
				n += 1
	return n


func test_the_content_default_is_glitch_back() -> void:  # SY17 (V59b) reverses SY14: junkGlitch 1 is the default again
	assert_eq(K.lv("junkGlitch"), 1, "the export's default (V59b: GLITCH is back)")
	assert_false(bool(K.junk["GLITCH"].removed_1130), "the row lost removed_1130")


func test_noise_dumps_nothing_and_landfill_dumps_burn_where_glitch_was() -> void:
	var s: TakeoverState = _fight("noise:5", 0)
	var turns: Array[int] = _gl_turns("noise:5", 0)
	assert_false(turns.is_empty(), "NOISE row 5 holds the gl step")
	for t in turns:
		s.turn = t
		var st: Dictionary = TakeoverPlan.step_at(s, t, K)
		assert_true(String(st["name"]).begins_with(TakeoverPlan.NO_DUMP_NAME), "NOISE turn %d: %s" % [t, st["name"]])
		for o in st["ops"]:
			assert_ne(String(o.get("card", "")), "GLITCH")
	var l: TakeoverState = _fight("landfill:5", 0)
	var lt: Array[int] = _gl_turns("landfill:5", 0)
	assert_false(lt.is_empty(), "LANDFILL row 5 holds the gl step")
	for t in lt:
		l.turn = t
		var ls: Dictionary = TakeoverPlan.step_at(l, t, K)
		assert_true(String(ls["name"]).begins_with("DUMP BURN"), "LANDFILL turn %d: %s" % [t, ls["name"]])
		assert_eq(ls["ops"], [{"card": "BURN", "n": 2, "op": "junk_in"}], "2 more BURN")


func test_the_old_step_stays_at_junk_glitch_1() -> void:
	var s: TakeoverState = _fight("noise:5", 1)
	for t in _gl_turns("noise:5", 0):
		s.turn = t
		var st: Dictionary = TakeoverPlan.step_at(s, t, K)
		assert_true(String(st["name"]).begins_with("DUMP GLITCH"), String(st["name"]))
		assert_eq(st["ops"], [{"card": "GLITCH", "n": 2, "op": "junk_in"}])


func test_block_server_phase_one_dumps_nothing_and_its_signature_still_runs() -> void:
	var s: TakeoverState = _fight("boss:boss", 0)
	s.bp = 1
	var turns: Array[int] = _gl_turns("boss:boss", 0)
	assert_false(turns.is_empty(), "the boss' phase 1 holds the gl step")
	var saw_sig: bool = false
	for t in turns:
		s.turn = t
		var st: Dictionary = TakeoverPlan.step_at(s, t, K)
		assert_true(String(st["name"]).begins_with(TakeoverPlan.NO_DUMP_NAME), "%s" % st["name"])
		saw_sig = saw_sig or String(st["name"]).contains(" + ")
		var rec: Array = BFightPlanData.record((K.fight_plans["boss:boss"] as BFightPlanData).timeline(0), t)
		if int(rec[BFightPlanData.T_SIG]) != 0:
			assert_true(String(st["name"]).contains(" + "), "the signature runs on a NO DUMP turn")
			assert_false((st["ops"] as Array).is_empty())


func test_preview_equals_result_the_end_turn_adds_what_the_name_says() -> void:
	for glitch in [0, 1]:
		var s: TakeoverState = _fight("noise:5", glitch)
		var t: int = _gl_turns("noise:5", 0)[0]
		s.turn = t
		var name_now: String = TakeoverRules.plan_step_name(s, t, K)
		var before: int = _junk_count(s, "GLITCH")
		var session: TakeoverSession = TakeoverSession.make(s, K)
		assert_true(session.apply_move("end"))
		var got: int = _junk_count(session.s, "GLITCH") - before
		assert_eq(got, 2 if glitch == 1 else 0, "junkGlitch %d (%s): GLITCH shuffled in" % [glitch, name_now])
