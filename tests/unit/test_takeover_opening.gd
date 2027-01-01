extends GutTest
## Slice SY4b (prototype v42, designer 2026-11-15): the opening rule. The first END TURN of a fight with nothing played
## may cost at most openMaxLoss run health and must not break the start segment. The opening guard (openGuard 1) starts
## the fight's fixed spin sequence the smallest k < openTries steps further along that passes (order untouched), else
## raises the start segment by up to openHpCap; the data table (sequence_check start_bonus, page OPEN_START) adds
## start-segment integrity per wheel:row. Proved: the levers and the table are data, the check's rows equal the page's
## (sequence_check.json rows) on a slice of the wheels, a counter-example (guard off, no table) is rejected with a
## reason, the guard's shift is the sequence k steps along, preview == result, the seeded start replays, and openGuard
## 0 is v41. The whole check runs in tools/validate_content.gd.

var K: TakeoverContent = null
var RK: RaidContent = null


var _plan_rule: Variant = null


func before_all() -> void:
	K = TakeoverContent.shared()
	RK = RaidContent.shared()


func before_each() -> void:
	_plan_rule = K.levers["planRule"]


func after_each() -> void:
	K.levers["planRule"] = _plan_rule


## The v42 opening guard and start table act only on the v44 seeded fight (planRule 0; SY5).
func _v44() -> void:
	K.levers["planRule"] = 0


func _page_row(wheel: String, row: String, pv: String) -> Dictionary:
	for r in TakeoverOpening.page_rows(K):
		if String(r["wheel"]) == wheel and str(r["row"]) == row and String(r.get("boss_variant", "")) == pv:
			return r
	return {}


func test_levers_and_table_are_data() -> void:
	var cc: BCampaignConfigData = load(BCampaignSession.CC_PATH)
	assert_eq(cc.open_max_loss, 4, "openMaxLoss 4")
	assert_eq(cc.open_guard, 1, "openGuard 1")
	assert_eq(cc.open_tries, 24, "openTries 24")
	assert_eq(cc.open_hp_cap, 12, "openHpCap 12")
	assert_eq(K.rules.open_start.size(), 109, "OPEN_START: 109 wheel:row entries")
	assert_eq(int(K.rules.open_start.get("piledriver:6", 0)), 7, "PILEDRIVER row 6 +7 (the PORT_SPEC 13.1 case)")
	assert_eq(K.rules.open_check_rows_v44.size(), 203, "the page's v44 check: 203 wheel x row pairs")
	assert_eq(K.rules.open_check_rows.size(), 337, "the page's v45 check: one row per fight plan")
	assert_true(BTakeoverRulesData.open_start_errors(K.rules.open_start).is_empty(), "the shipped table has the form")


## The port's check equals the page's rows (sequence_check.json rows_v44: 10 seeds x every start state) on a slice of
## the wheels, with planRule 0 (v44).
func test_rows_equal_the_page() -> void:
	_v44()
	_rows_equal({"wheels": ["piledriver"], "rows": ["6", "elite"], "boss_variants": [""]}, 3)


## SY5: with the v45 fight plans (planRule 1) the check is one case per plan x start state (no seeds), and the port's
## rows equal the page's (sequence_check.json rows) on a slice: plain rows, elites on a strength row, the boss.
func test_plan_rows_equal_the_page() -> void:
	assert_true(TakeoverOpening.planned(K), "planRule 1 ships")
	var sp: Dictionary = TakeoverOpening.spec(K)
	assert_eq(int(sp["seeds"]), 1, "a plan has no seed: one case per start state")
	assert_eq(sp["boss_variants"], [""], "the boss without variants")
	_rows_equal({"wheels": ["piledriver", "gyro"], "rows": ["6", "e5"]}, 5)


func _rows_equal(opts: Dictionary, n: int) -> void:
	var rows: Array = TakeoverOpening.rows(K, RK, opts)
	assert_eq(rows.size(), n, "the slice's rows and the boss")
	for r in rows:
		var p: Dictionary = _page_row(String(r["wheel"]), String(r["row"]), String(r["boss_variant"]))
		assert_false(p.is_empty(), "the page has %s:%s" % [r["wheel"], r["row"]])
		for f in ["cases", "max_loss", "start_segment_broke"]:
			assert_eq(int(r[f]), int(p[f]), "%s:%s %s" % [r["wheel"], r["row"], f])
		assert_almost_eq(float(r["mean_loss"]), float(p["mean_loss"]), 0.001, "%s:%s mean_loss" % [r["wheel"], r["row"]])
		assert_eq(JSON.stringify(r["worst"]), JSON.stringify(p["worst"]), "%s:%s worst case" % [r["wheel"], r["row"]])
	# SY35 (CORPACT): the export's rows are computed at corpAllAct 1, which breaks the opening rule on some rows (98 of 337, reported to the
	# designer, not tuned, not relaxed); the port's opening check runs pinned at corpAllAct 0, where there is no violation.
	var pinned: Array = TakeoverOpening.rows(K.with_levers({"corpAllAct": 0}), RK, opts)
	assert_eq(TakeoverOpening.violations(pinned, K.lv("openMaxLoss")).size(), 0, "no violation with the guard and the table (corpAllAct 0)")
	var page_rows: Array = []
	for r in rows:
		page_rows.append(_page_row(String(r["wheel"]), String(r["row"]), String(r["boss_variant"])))
	assert_eq(TakeoverOpening.violations(rows, K.lv("openMaxLoss")).size(), TakeoverOpening.violations(page_rows, K.lv("openMaxLoss")).size(),
		"at corpAllAct 1 the port breaks the rule on exactly the rows the export does")


## A counter-example: the guard off and the start table dropped, PILEDRIVER row 6 (PORT_SPEC 13.1) breaks the rule,
## and the check says why in words.
func test_a_counter_example_is_rejected_with_a_reason() -> void:
	_v44()
	var opts := {"wheels": ["piledriver"], "rows": ["6"], "boss_variants": [], "guard": 0, "data_bonus": false}
	var chk: Dictionary = TakeoverOpening.check(K, RK, opts)
	assert_gt(chk["violations"].size(), 0, "PILEDRIVER row 6 without the guard and the table breaks the opening rule")
	var v: Dictionary = chk["violations"][0]
	assert_true(String(v["why"]) in [TakeoverOpening.WHY_BROKE, TakeoverOpening.WHY_LOSS], "the violation has a code")
	assert_string_contains(String(v["text"]), "piledriver row 6", "the reason names the wheel and row")
	assert_string_contains(String(v["text"]), "first END TURN", "and says what breaks")


func _guarded_case() -> Dictionary:
	_v44()
	var sp: Dictionary = TakeoverOpening.spec(K)
	var cr: Dictionary = TakeoverOpening.crews(sp, K, RK)
	var cls: String = String(sp["classes"][0])
	var job := {"wheel": "piledriver", "row": "6", "type": "fight", "tier": 6, "pv": ""}
	var cfg: TakeoverFightConfig = TakeoverOpening.config(cr[cls]["g"], cr[cls]["op"], job, PackedStringArray(), 0, sp, K)
	return {"cfg": cfg, "deck": (cr[cls]["op"] as BOperativeState).deck}


## The guard's shift: the intents are the fixed sequence k steps along; the start replays from the seed; preview ==
## result on the guarded opening.
func test_the_guard_shifts_the_sequence() -> void:
	var gc: Dictionary = _guarded_case()
	var cfg: TakeoverFightConfig = gc["cfg"]
	var shifted: int = 0
	for sd in range(1, 41):
		var s: TakeoverState = TakeoverSetup.new_fight(cfg, sd, gc["deck"], K)
		var again: TakeoverState = TakeoverSetup.new_fight(cfg, sd, gc["deck"], K)
		assert_eq(JSON.stringify(TakeoverDigest.of(s, K)), JSON.stringify(TakeoverDigest.of(again, K)), "seed %d: the start replays" % sd)
		assert_ne(s.open_shift, -1, "seed %d: a start point passes" % sd)
		if s.open_shift > 0:
			shifted += 1
			var r := ProtoRng.from_state(ProtoRng.fight_spin_seed(s.iseed, s.open_shift))
			assert_eq(s.intent[0], int(r.pick(Array(K.rules.corp_spins))), "seed %d: turn 1 spins step %d of the sequence" % [sd, s.open_shift])
		var fc: Dictionary = TakeoverForecast.of(s, K)
		var h0: int = s.rhp
		var ev: TakeoverEvent = TakeoverResolver.end_turn(s, K)
		assert_eq(int(fc["hp_after"]), s.rhp, "seed %d: preview == result" % sd)
		assert_lte(h0 - s.rhp, cfg.open_max, "seed %d: the opening costs at most openMaxLoss" % sd)
		assert_false(ev.thrown, "seed %d: the start segment holds" % sd)
	gut.p("shifted openings: %d / 40" % shifted)


## openGuard 0 is v41: the sequence starts at its first step.
func test_guard_off_is_v41() -> void:
	var gc: Dictionary = _guarded_case()
	var cfg: TakeoverFightConfig = gc["cfg"]
	cfg.open_guard = 0
	for sd in range(1, 11):
		var s: TakeoverState = TakeoverSetup.new_fight(cfg, sd, gc["deck"], K)
		assert_eq(s.spin_off, 0, "seed %d: no shift" % sd)
		var r := ProtoRng.from_state(ProtoRng.fight_spin_seed(s.iseed, 0))
		assert_eq(s.intent[0], int(r.pick(Array(K.rules.corp_spins))), "seed %d: turn 1 spins step 0" % sd)
