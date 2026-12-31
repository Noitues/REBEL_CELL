extends GutTest
## SY28d (prototype G1c, lever wheel2; ENGINE_ORDER AC 5 + AE): the raid form of the signatures and the raid lines of the majors and
## minors (QUICK DRAW tick 0, CHAIN RUNNER, OVERRIDE, FORTIFIER, TRAINER, EDGE, RELAY, the tag minors, TILL beside pay, SKEET / TANK
## stacking). Preview = result and seeded replay on fixture raids with full wheel2 crews; A / B checks on the action fields.

const FIX := "res://tests/fixtures/b_campaign/raid_plan.json"
const V1: Array = ["QUICK", "COMBO", "OVERRIDE", "W_TRACER", "W_ACID", "W_SPIKE", "STAR", "W_EDGE", "SHOT"]
const V2: Array = ["FORT", "TRAINER", "EXEC", "W_RELAY", "W_TILL", "REACH", "W_TRACER", "SHOT", "W_EDGE"]

var K: RaidContent = null
var fix: Dictionary = {}


func before_all() -> void:
	K = RaidContent.shared()
	fix = BRaidState.normalize(JSON.parse_string(FileAccess.get_file_as_string(FIX)))


func _plan_states() -> Array:
	var out: Array = []
	for st in fix["states"]:
		var s := BRaidState.from_page(st["state"], K.cfg, K)
		if String(s.d.get("phase", "")) != "plan" or s.d.get("result") != null:
			continue
		for o in s.d["ops"]:
			if o.get("spot") != null:
				out.append(s)
				break
	return out


func _wheel(core: String, seg: Array) -> Dictionary:
	var w: Dictionary = TalentWheel2.empty()
	w["core"] = core
	for i in seg.size():
		(w["seg"] as Array)[i] = String(seg[i])
	return w


## Gives every operative of `s` a wheel2 wheel (cores round-robin over the raid signatures, seg V1 / V2 alternating) and turns the lever on.
func _w2(s: BRaidState, n: int) -> void:
	s.lv = s.lv.duplicate()
	s.lv.wheel_rule = 1
	s.lv.wheel2 = 1
	var i: int = n
	for o in s.d["ops"]:
		var core: String = RaidActs.G1_RAID_HITS[i % RaidActs.G1_RAID_HITS.size()]
		o["wheel"] = _wheel(core, V1 if i % 2 == 0 else V2)
		o["tal"] = [core] + (V1 if i % 2 == 0 else V2)
		i += 1


func _acts(s: BRaidState) -> Array:
	var A := RaidActs.make(s, K)
	var F: Array = A.fielded()
	var T: Dictionary = A.team_of(F)
	var out: Array = []
	for o in F:
		out.append_array(A.op_calc(o, F, T)["list"])
	return out


func test_preview_equals_result_and_replay_on_wheel2_raids() -> void:
	var states: Array = _plan_states()
	assert_gt(states.size(), 0, "plan-phase fixture states")
	var n: int = 0
	for s in states.slice(0, 8):
		_w2(s, n)
		n += 1
		var fc: Variant = RaidRoundResolver.forecast(s, K)
		var ev: Variant = RaidRoundResolver.resolve(s.clone(), K)
		assert_eq(RaidDigest.canon(fc), RaidDigest.canon(ev), "state %d: the forecast equals the round" % n)
		assert_eq(RaidDigest.canon(RaidRoundResolver.resolve(s.clone(), K)), RaidDigest.canon(ev), "state %d: a seeded replay matches" % n)


func test_the_action_fields_of_the_raid_lines() -> void:
	var s: BRaidState = _plan_states()[0]
	_w2(s, 0)
	var o: Dictionary = {}
	for x in s.d["ops"]:
		if x.get("spot") != null:
			o = x
			break
	o["wheel"] = _wheel("W_DEADSHOT", V1)
	var acts: Array = _acts(s).filter(func(a: Dictionary) -> bool: return a.get("opId") == o["id"])
	assert_gt(acts.size(), 0, "the operative acts")
	var a: Dictionary = acts[0]
	assert_true(bool(a.get("quick", false)), "QUICK DRAW: the action is quick (tick 0)")
	assert_eq(int(a.get("t1extra", 0)), 0, "QUICK DRAW: the old extra tick-1 action is gone")
	if int(a.get("shots", 0)) > 0:
		assert_true(bool(a.get("runner", false)), "CHAIN RUNNER on a shooting action")
		assert_eq(int(a.get("edge", 0)), K.cfg.g1_edge_dmg, "EDGE = g1EdgeDmg")
		assert_eq(int(a.get("exec", 0)), 3, "DEADSHOT + EXTRA MAG, no EXECUTIONER: kill threshold 2 + 1")
		assert_eq(a.get("g1sig"), {"k": "W_DEADSHOT", "exp": true, "mark": 1, "acid": 1, "spike": true}, "the core signature's tags")
	# EXECUTIONER beside DEADSHOT: max + 1; a CROSS-TRAINED DEADSHOT is ceil(2/2) = 1
	o["wheel"] = _wheel("W_DEADSHOT", ["EXEC", "", "", "SHOT"])
	var a2: Dictionary = _acts(s).filter(func(x: Dictionary) -> bool: return x.get("opId") == o["id"])[0]
	if int(a2.get("shots", 0)) > 0:
		assert_eq(int(a2["exec"]), 4, "EXEC + DEADSHOT 3 (EXTRA MAG): threshold max(2, 3) + 1")
	# TILL rides beside pay; SKEET / TANK stack
	o["wheel"] = _wheel("CQB", ["SKEET", "TANK", "", "W_TILL", "W_TILL"])
	o["tal"] = ["CQB", "SKEET", "TANK", "W_TILL", "W_TILL"]
	var a3: Dictionary = _acts(s).filter(func(x: Dictionary) -> bool: return x.get("opId") == o["id"])[0]
	assert_eq(int(a3.get("till", 0)), 2, "a wheel2 TILL rides as till (two stickers: +2)")
	if int(a3.get("shots", 0)) > 0:
		assert_eq(int(a3.get("cqb_n", 0)), TalentWheel2.sig_n(o, "CQB", "raid"), "CLOSE QUARTERS number")
		assert_eq(int(a3.get("cqb_r", 0)), TalentWheel2.sig_r(o, "CQB", "raid"), "CLOSE QUARTERS reach")


func test_trainer_relay_and_crew_rules() -> void:
	var s: BRaidState = _plan_states()[0]
	_w2(s, 1)
	var on: bool = false
	for o in s.d["ops"]:
		if o.get("spot") != null and (o["wheel"]["seg"] as Array).has("TRAINER"):
			on = true
	assert_eq(TalentWheel2.trainer(s), K.cfg.g1_trainer_extra if on else 0, "TRAINER while a stationed operative holds it")
	var s0: BRaidState = _plan_states()[0]
	assert_eq(TalentWheel2.trainer(s0), 0, "wheel2 0: no TRAINER option")
	var A := RaidActs.make(s, K)
	var o1: Dictionary = {"wheel": _wheel("HAGGLE", ["", "", "", "SHOT"]), "tal": ["HAGGLE", "BANK", "LEARN"]}
	assert_eq(RaidActs.rule_tal(o1), [], "BANKER / FAST LEARNER / TRAINER crew rules are off for a wheel2 operative")
	assert_eq(RaidActs.rule_tal({"tal": ["BANK"]}), ["BANK"], "the old wheel keeps them")
	for dv in s.d["dev"]:
		assert_gte(A.g1_relay(dv), 0, "RELAY reach is never negative")


func test_the_raid_active_list() -> void:
	var s: BRaidState = _plan_states()[0]
	_w2(s, 1)
	var o: Dictionary = {}
	for x in s.d["ops"]:
		if x.get("spot") != null:
			o = x
			break
	o["wheel"] = _wheel("W_DEADSHOT", ["TRAINER", "BANK", "EXEC", "SHOT"])
	var A := RaidActs.make(s, K)
	var w0: String = var_to_str(o["wheel"])
	var ids: Array = A.g1_raid_list(o).map(func(e: Dictionary) -> String: return String(e["id"]))
	assert_eq(var_to_str(o["wheel"]), w0, "the probe restores the wheel")
	assert_true(ids.has("TRAINER"), "TRAINER is always listed")
	assert_false(ids.has("BANK"), "a bench major never is")
	var shoots: bool = _acts(s).any(func(a: Dictionary) -> bool: return a.get("opId") == o["id"] and int(a.get("shots", 0)) > 0)
	if shoots:
		assert_true(ids.has("W_DEADSHOT") and ids.has("EXEC") and ids.has("SHOT"), "the number lines are listed by removal")
	var e: Dictionary = A.g1_raid_list(o)[0]
	assert_eq(e["line"], TalentWheel2.row(String(e["id"]))["text_raid"], "the raid line first, the netrun line as other")
	o["spot"] = null
	assert_eq(A.g1_raid_list(o), [], "a benched operative lists nothing")
