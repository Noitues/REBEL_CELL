extends GutTest
## Slices S3 + S4 parity harness: every golden fight replayed move by move to its end through TakeoverSession (card
## play A2, the operation handlers, undo, END TURN A3 through TakeoverResolver), the fight digest compared with the
## page's after every move (after the fight is over: with the page's `last_fight`), and before every END TURN the
## exact forecast (TakeoverForecast) compared with the page's forecast line (owned and health before -> after) unless
## the step is a recorded page defect (`known_defect`, PORT_SPEC 13.1). The first difference is named (file, move
## index, move, field). Inputs: the fixture of tools/import_b/golden_fight_inputs.js; digests: the golden files.
## Moves after the fight (the reward screen's `continue`) are the street's (slice S5) and are not replayed.

const INPUTS := "res://tests/fixtures/b_golden_fights/inputs.json"
const GOLDEN := "res://tools/proto_web/export/golden_port/"
const INPUTS_V44 := "res://tests/fixtures/b_golden_fights_v44/inputs.json"
const GOLDEN_V44 := "res://tests/fixtures/b_golden_fights_v44/"
const FIGHT_SCREEN := "fight"


func before_each() -> void:
	TakeoverContent.shared()
	TakeoverContent.pin_legacy_levers(true)  # SY12: these goldens were recorded at gap1129 0 (the V57 fights are test_pv1_golden_parity)


func after_each() -> void:
	TakeoverContent.pin_legacy_levers(false)


func test_every_golden_fight_replays_to_its_end() -> void:
	var rows: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string(INPUTS)) as Dictionary)["fights"]
	var keys: Array = rows.keys()
	keys.sort()
	var bad: Array[String] = []
	var moves: int = 0
	var ends: int = 0
	var fc: int = 0
	for f in keys:
		var r: Dictionary = _replay(String(f), rows[f])
		moves += int(r["moves"])
		ends += int(r["ends"])
		fc += int(r["forecasts"])
		if String(r["diff"]) != "":
			bad.append("%s: %s" % [f, r["diff"]])
	gut.p("golden fights: %d / %d match to their end; %d moves replayed, %d END TURNs, %d forecasts compared" % [keys.size() - bad.size(), keys.size(), moves, ends, fc])
	assert_eq(keys.size(), 63, "all golden fights have inputs")
	assert_eq(bad, [], "first differences:\n%s" % "\n".join(bad))


## SY19 (prototype TS-B): tagHooks and chargeState are result-neutral. Every golden fight replays to its end with both levers at 1
## (tag reads, one CHARGED state) and at 0 (name reads, per-card charges) with the same digests.
func test_every_golden_fight_replays_at_both_ts_b_lever_values() -> void:
	var C := TakeoverContent.shared()
	var keep: Array = [C.levers["tagHooks"], C.levers["chargeState"]]
	var rows: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string(INPUTS)) as Dictionary)["fights"]
	var keys: Array = rows.keys()
	keys.sort()
	for v in [0, 1]:
		C.levers["tagHooks"] = v
		C.levers["chargeState"] = v
		var bad: Array[String] = []
		for f in keys:
			var cfg: TakeoverFightConfig = TakeoverSetup.fight_config(TakeoverFightRequest.from_fixture(rows[f]), C)
			assert_eq([cfg.tag_hooks, cfg.charge_state], [v, v], "%s: the fight takes the levers" % f)
			var r: Dictionary = _replay(String(f), rows[f])
			if String(r["diff"]) != "":
				bad.append("%s: %s" % [f, r["diff"]])
		assert_eq(bad, [], "at tagHooks / chargeState %d, first differences:\n%s" % [v, "\n".join(bad)])
	C.levers["tagHooks"] = keep[0]
	C.levers["chargeState"] = keep[1]


## SY5 (v45 fight plans): planRule 0 is the v44 seeded fight exactly. A frozen slice of the v44 goldens (plain fights,
## an elite, GYRO, the junk dump, the boss; tests/fixtures/b_golden_fights_v44) replays to its end with planRule 0.
func test_plan_rule_0_replays_the_v44_goldens() -> void:
	var C := TakeoverContent.shared()
	var keep: Variant = C.levers["planRule"]
	C.levers["planRule"] = 0
	var rows: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string(INPUTS_V44)) as Dictionary)["fights"]
	var keys: Array = rows.keys()
	keys.sort()
	var bad: Array[String] = []
	var moves: int = 0
	for f in keys:
		var q := TakeoverFightRequest.from_fixture(rows[f])
		assert_eq(TakeoverSetup.fight_config(q, C).plan_key, "", "%s: no plan with planRule 0" % f)
		var r: Dictionary = _replay(String(f), rows[f], GOLDEN_V44)
		moves += int(r["moves"])
		if String(r["diff"]) != "":
			bad.append("%s: %s" % [f, r["diff"]])
	C.levers["planRule"] = keep
	gut.p("v44 goldens with planRule 0: %d / %d match, %d moves" % [keys.size() - bad.size(), keys.size(), moves])
	assert_eq(keys.size(), 10, "the frozen v44 slice")
	assert_eq(bad, [], "first differences:\n%s" % "\n".join(bad))


func test_undo_restores_the_state_before_the_card() -> void:
	var rows: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string(INPUTS)) as Dictionary)["fights"]
	var keys: Array = rows.keys()
	keys.sort()
	var C := TakeoverContent.shared()
	var q := TakeoverFightRequest.from_fixture(rows[keys[0]])
	var ss := TakeoverSession.make(TakeoverSetup.new_fight(TakeoverSetup.fight_config(q, C), q.seed, q.deck, C), C)
	var before: Dictionary = TakeoverDigest.of(ss.s, C)
	var played: bool = false
	for hi in ss.s.deck.hand.size():
		for t in range(-1, TakeoverState.N):
			if ss.play(hi, t, 1):
				played = true
				break
		if played:
			break
	assert_true(played, "some card of the opening hand is playable")
	assert_ne(TakeoverDigest.first_diff(TakeoverDigest.of(ss.s, C), before), "", "the card changed the fight")
	assert_true(ss.apply_move("undo"))
	assert_eq(TakeoverDigest.first_diff(TakeoverDigest.of(ss.s, C), before), "", "undo is exact")
	assert_false(ss.apply_move("undo"), "nothing more to undo")


## {moves, ends, forecasts, refused (moves the page refused too), diff ("" = every digest and forecast matched)}.
func _replay(f: String, row: Dictionary, golden: String = GOLDEN) -> Dictionary:
	var C := TakeoverContent.shared()
	var g: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(golden + f))
	var q := TakeoverFightRequest.from_fixture(row)
	var cfg: TakeoverFightConfig = TakeoverSetup.fight_config(q, C)
	cfg.play_reshuffle = false  # the goldens freeze the prototype page, which never reshuffled mid-turn (PTB1 CB28)
	cfg.all_act = false  # ... and only a pointed segment fired, once (PRP2 CB22)
	cfg.pointed_acts = 1
	var ss := TakeoverSession.make(TakeoverSetup.new_fight(cfg, q.seed, q.deck, C), C)
	var mv: Array = g["moves"]
	var steps: Array = g["steps"]
	var out: Dictionary = {"moves": 0, "ends": 0, "forecasts": 0, "refused": 0, "diff": ""}
	for i in mv.size():
		var m: String = String(mv[i])
		var want: Dictionary = steps[i]["digest"]
		if ss.s.outcome != "":
			break
		if m == TakeoverSession.MOVE_END:
			out["ends"] = int(out["ends"]) + 1
			var line: Variant = steps[i].get("forecast")
			if line is String and not steps[i].has("known_defect"):
				var fd: String = forecast_diff(ss.s, C, String(line))
				out["forecasts"] = int(out["forecasts"]) + 1
				if fd != "":
					out["diff"] = "move %d end: forecast %s" % [i, fd]
					return out
		if not ss.apply_move(m):
			# a designer fight's moves are recorded as the designer played them, refusals included (export: the
			# designer fights are replayed without the ok check): a refusal matches when the page's state did not move
			var same: String = TakeoverDigest.first_diff(_json_round(TakeoverDigest.of(ss.s, C)), want, "digest")
			if same != "" or String(want.get("screen", FIGHT_SCREEN)) != FIGHT_SCREEN:
				out["diff"] = "move %d %s refused (%s)" % [i, m, str(_why(ss, m))]
				return out
			out["refused"] = int(out["refused"]) + 1
			continue
		out["moves"] = int(out["moves"]) + 1
		var w: Dictionary = want if String(want.get("screen", FIGHT_SCREEN)) == FIGHT_SCREEN else want.get("last_fight", {})
		var got: Dictionary = _json_round(TakeoverDigest.of(ss.s, C))
		if String(want.get("screen", FIGHT_SCREEN)) != FIGHT_SCREEN:
			got.erase("screen")
			w = w.duplicate()
			w.erase("screen")
		var d: String = TakeoverDigest.first_diff(got, w, "digest")
		if d != "":
			out["diff"] = "move %d %s: %s" % [i, m, d]
			return out
	return out


## "" when TakeoverForecast agrees with the page's forecast line ("owned A→B[ WIN], health C→D"), else both.
static func forecast_diff(s: TakeoverState, C: TakeoverContent, line: String) -> String:
	var re := RegEx.new()
	re.compile("owned (\\d+)→(\\d+).*?health (\\d+)→(\\d+)")
	var m: RegExMatch = re.search(line)
	if m == null:
		return ""
	var fc: Dictionary = TakeoverForecast.of(s, C)
	var got: Array = [fc["owned_before"], fc["owned_after"], fc["hp_before"], fc["hp_after"]]
	var want: Array = [int(m.get_string(1)), int(m.get_string(2)), int(m.get_string(3)), int(m.get_string(4))]
	if got != want:
		return "owned / health %s, page %s (%s)" % [str(got), str(want), line.substr(0, 120)]
	return ""


func _why(ss: TakeoverSession, m: String) -> Variant:
	if not m.begins_with("play:"):
		return "outcome %s" % ss.s.outcome
	var hi: int = int(m.substr(5).get_slice("@", 0))
	if hi < ss.s.deck.hand.size():
		return [ss.s.deck.hand[hi].tag(), ss.why_not(ss.s.deck.hand[hi])]
	return "no card"


func _json_round(v: Variant) -> Variant:
	return JSON.parse_string(JSON.stringify(v))
