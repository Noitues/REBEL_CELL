extends GutTest
## SY30 (prototype G3, ENGINE_ORDER AG 1, 2, 4, 5; raid lever assist2): the class bench assists of a raid (RaidAssist, the move
## `assist:OID@TARGET` of RaidPlan.move, the round resolver's tick-0 orders). One A / B check per class through the real round (the same
## raid with and without the assist), once per raid state, planning only, the three riders, the exact forecast, undo (a clone restores the use),
## and lever 0 = the v69-1 raid. Raid states are the plan-phase states of the campaign fixture.

const FIX := "res://tests/fixtures/b_campaign/raid_plan.json"
const AS_JAM := 2
const AS_SHOT := 4
const AS_BANK := 2
const AS_MEND := 2
const AS_ACT := 1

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
		var fielded: bool = false
		for o in s.d["ops"]:
			if o.get("spot") != null:
				fielded = true
		if fielded:
			out.append(s)
	return out


## Turns the lever on for `s` (a raid's own copy of the levers) and gives it a bench of one operative per class given, ids 70.., riders `rid`.
func _on(s: BRaidState, classes: Array, rid: Array = []) -> BRaidState:
	s.lv = s.lv.duplicate()
	s.lv.assist2 = 1
	s.lv.as_jam = AS_JAM
	s.lv.as_shot = AS_SHOT
	s.lv.as_bank = AS_BANK
	s.lv.as_mend = AS_MEND
	s.lv.as_act = AS_ACT
	var b: Array = []
	for i in classes.size():
		b.append({"oid": 70 + i, "cs": "BN%d" % i, "cls": classes[i], "rid": rid.duplicate()})
	s.d["asB"] = b
	for o in s.d["ops"]:
		o["offers"] = []  # a pending talent offer blocks every move but its own
	return s


## Uses the assist by its move id; a refusal fails the test with the move's own words.
func _use(s: BRaidState, arg: String) -> void:
	var r: Dictionary = RaidPlan.move(s, K, "assist", arg)
	assert_true(bool(r["ok"]), "assist:%s refused: %s" % [arg, str(r)])


func _corp_hp(s: BRaidState) -> int:
	var n: int = 0
	for u in s.d["corp"]:
		n += int(u["hp"])
	return n


func _barricade(s: BRaidState, cell: int, hp: int) -> Dictionary:
	var d: Dictionary = {"id": int(s.d["did"]), "k": RaidAssist.DEV_BARRICADE, "cell": cell, "hp": hp, "src": "bought"}
	s.d["did"] = int(s.d["did"]) + 1
	(s.d["dev"] as Array).append(d)
	return d


func test_sapper_assist_places_a_mine_like_a_bought_one() -> void:
	var n: int = 0
	for s in _plan_states():
		_on(s, ["SAPPER"])
		var t: Array = RaidAssist.targets(s, K, 70)
		if t.is_empty():
			continue
		var cell: int = int(t[0]["t"])
		var bought: BRaidState = s.clone()
		(bought.d["dinv"] as Array).append({"id": int(bought.d["did"]), "k": RaidAssist.DEV_MINE, "src": "bought"})
		assert_true(RaidPlacement.place_dev(bought, K, int(bought.d["did"]), cell))
		var credits: int = int(s.d["credits"])
		_use(s, "70@%d" % cell)
		assert_eq(int(s.d["credits"]), credits, "free: no credits")
		var d: Dictionary = (s.d["dev"] as Array).back()
		var e: Dictionary = (bought.d["dev"] as Array).back()
		assert_eq([d["k"], d["cell"], d["hp"], d["src"]], [e["k"], e["cell"], e["hp"], RaidAssist.SRC_ASSIST], "the bought mine's hp and place")
		assert_eq((s.d["dev"] as Array).size(), (bought.d["dev"] as Array).size())
		assert_false(RaidAssist.targets(s, K, 70).has({"t": cell}), "used")
		n += 1
	assert_gt(n, 0)


func test_hacker_assist_jams_the_node_for_the_next_round() -> void:
	var seen: int = 0
	for s in _plan_states():
		_on(s, ["HACKER"])
		var t: Array = RaidAssist.targets(s, K, 70)
		var g: RaidGrid = s.grid
		var want: Array = []
		for p in g.np:
			var c: int = int(g.paths[p].cells[int(s.d["lf"][p])])
			if not want.has(c):
				want.append(c)
		want.sort()
		assert_eq(t.map(func(x: Dictionary) -> int: return int(x["t"])), want, "the lane-front nodes, ascending")
		var base: BRaidState = s.clone()
		_use(s, "70@%d" % int(t[0]["t"]))
		assert_eq((s.d["asq"] as Array).size(), 1)
		var a: BRaidState = s.clone()
		var b: BRaidState = base.clone()
		var ea: Variant = RaidRoundResolver.resolve(a, K)
		var eb: Variant = RaidRoundResolver.resolve(b, K)
		assert_not_null(ea)
		assert_eq((a.d["asq"] as Array).size(), 0, "the orders last one round")
		var pos_a: int = 0
		var pos_b: int = 0
		for u in a.d["corp"]:
			pos_a += int(u["pos"])
		for u in b.d["corp"]:
			pos_b += int(u["pos"])
		if (a.d["corp"] as Array).size() == (b.d["corp"] as Array).size() and pos_a != pos_b:
			assert_lt(pos_a, pos_b, "jammed units skip their step")
			seen += 1
		assert_not_null(eb)
	assert_gt(seen, 0, "at least one fixture state shows the jam")


func test_gunner_assist_shoots_one_unit_at_tick_zero() -> void:
	var seen: int = 0
	for s in _plan_states():
		_on(s, ["GUNNER"])
		var t: Array = RaidAssist.targets(s, K, 70)
		if t.is_empty():
			continue
		var base: BRaidState = s.clone()
		_use(s, "70@%d" % int(t[0]["t"]))
		var ea: Variant = RaidRoundResolver.resolve(s.clone(), K)
		var eb: Variant = RaidRoundResolver.resolve(base.clone(), K)
		assert_eq(int((ea["procs"] as Dictionary).get(RaidRoundResolver.P_GUNNER_ASSIST, 0)), 1, "the shot is recorded as a proc")
		assert_false((eb["procs"] as Dictionary).has(RaidRoundResolver.P_GUNNER_ASSIST))
		seen += 1
	assert_gt(seen, 0, "a fixture state with a unit in sight")


func test_gunner_targets_are_units_in_sight_by_id() -> void:
	for s in _plan_states():
		_on(s, ["GUNNER"])
		var ids: Array = (s.d["corp"] as Array).map(func(u: Dictionary) -> int: return int(u["id"]))
		var prev: int = -1
		for x in RaidAssist.targets(s, K, 70):
			assert_true(ids.has(int(x["t"])), "a corp unit id")
			assert_gt(int(x["t"]), prev, "ascending by id")
			prev = int(x["t"])
	# no operative in the field: nothing is in sight
	var s2: BRaidState = _on(_plan_states()[0], ["GUNNER"])
	for o in s2.d["ops"]:
		o["spot"] = null
	assert_true(RaidAssist.targets(s2, K, 70).is_empty())


func test_fixer_assist_restores_a_barricade_and_mender_mends_the_weakest() -> void:
	var s: BRaidState = _on(_plan_states()[0], ["FIXER"])
	var cells: Array = []
	for cl in s.grid.cells:
		if cl.road and cl.entry < 0 and not cl.hq:
			cells.append(cl.id)
	var mx: int = RaidAssist.bar_max(s, K)
	assert_gt(mx, 2)
	var d1: Dictionary = _barricade(s, int(cells[0]), 1)
	var d2: Dictionary = _barricade(s, int(cells[1]), 2)
	assert_eq(RaidAssist.targets(s, K, 70).map(func(x: Dictionary) -> int: return int(x["t"])), [d1["id"], d2["id"]])
	_use(s, "70@%d" % int(d2["id"]))
	assert_eq([d1["hp"], d2["hp"]], [1, mx], "a barricade goes to its full hp")
	var m: BRaidState = _on(_plan_states()[0], ["HACKER"], ["MENDER"])
	var e1: Dictionary = _barricade(m, int(cells[0]), 1)
	var e2: Dictionary = _barricade(m, int(cells[1]), 2)
	var e3: Dictionary = _barricade(m, int(cells[2]), 1)
	_use(m, "70@%d" % int(RaidAssist.targets(m, K, 70)[0]["t"]))
	assert_eq([e1["hp"], e2["hp"], e3["hp"]], [1 + AS_MEND, 2, 1], "MENDER: +2 on the weakest barricade (ties by id)")


func test_banker_rider_takes_two_off_the_next_buy_only() -> void:
	var s: BRaidState = _on(_plan_states()[0], ["HACKER"], ["BANK"])
	s.d["credits"] = 99
	s.d["shop"] = ["MG"] if K.weapons.has("MG") else [(K.weapons.keys()[0])]
	s.d["dshop"] = [K.devices.keys()[0]]
	var key: String = String(s.d["shop"][0])
	var full: int = RaidRolls.weapon_cost(s, K, key)
	var dfull: int = RaidRolls.device_cost(s, K, String(s.d["dshop"][0]))
	var t: Array = RaidAssist.targets(s, K, 70)
	_use(s, "70@%d" % int(t[0]["t"]))
	assert_eq(int(s.d["asOff"]), AS_BANK)
	assert_eq(RaidRolls.weapon_cost(s, K, key), maxi(1, full - AS_BANK), "the price shows the rider")
	assert_eq(RaidRolls.device_cost(s, K, String(s.d["dshop"][0])), maxi(1, dfull - AS_BANK))
	var credits: int = int(s.d["credits"])
	var pay: int = RaidRolls.weapon_cost(s, K, key)
	assert_true(bool(RaidPlan.move(s, K, "buy", "0")["ok"]))
	assert_eq(int(s.d["credits"]), credits - pay, "preview == paid")
	assert_eq(int(s.d["asOff"]), 0, "used up by that buy")
	assert_eq(RaidRolls.device_cost(s, K, String(s.d["dshop"][0])), dfull, "the next one costs full")


func test_fast_learner_rider_adds_a_tick_one_action() -> void:
	var seen: int = 0
	for s in _plan_states():
		_on(s, ["HACKER"], ["LEARN"])
		var t: Array = RaidAssist.targets(s, K, 70)
		var base: BRaidState = s.clone()
		_use(s, "70@%d" % int(t[0]["t"]))
		var orders: Array = s.d["asq"]
		assert_eq(orders.map(func(o: Dictionary) -> String: return String(o["k"])), [RaidAssist.ORDER_JAM, RaidAssist.ORDER_ACT])
		assert_eq(int(orders[1]["n"]), AS_ACT)
		# the jam alone vs the jam plus the extra action: the extra action never does less damage
		var jam_only: BRaidState = base.clone()
		_use(jam_only, "70@%d" % int(t[0]["t"]))
		jam_only.d["asq"] = [(jam_only.d["asq"] as Array)[0]]
		var a: BRaidState = s.clone()
		var b: BRaidState = jam_only.clone()
		RaidRoundResolver.resolve(a, K)
		RaidRoundResolver.resolve(b, K)
		if (a.d["corp"] as Array).size() < (b.d["corp"] as Array).size() or _corp_hp(a) < _corp_hp(b):
			seen += 1
	assert_gt(seen, 0, "at least one fixture state shows the extra action")


func test_once_per_raid_state_and_planning_only() -> void:
	var s: BRaidState = _on(_plan_states()[0], ["HACKER", "GUNNER"])
	var t: Array = RaidAssist.targets(s, K, 70)
	_use(s, "70@%d" % int(t[0]["t"]))
	var again: Dictionary = RaidPlan.move(s, K, "assist", "70@%d" % int(t[0]["t"]))
	assert_false(bool(again["ok"]))
	assert_eq(again["rule"], RaidAssist.WHY_USED)
	assert_eq(RaidAssist.why(s, K, RaidAssist.info(s, 70)), RaidAssist.WHY_USED)
	assert_false(bool(RaidPlan.move(s, K, "assist", "99@1")["ok"]), "no such bench operative")
	assert_false(bool(RaidPlan.move(s, K, "assist", "71")["ok"]), "no target")
	assert_false(bool(RaidPlan.move(s, K, "assist", "71@-1")["ok"]))
	s.d["phase"] = "run"
	assert_eq(RaidAssist.why_no(s, RaidAssist.info(s, 71)), RaidAssist.WHY_PHASE)
	assert_true(RaidAssist.targets(s, K, 71).is_empty())
	s.d["phase"] = RaidSetup.PHASE_PLAN
	s.d["result"] = {"outcome": "won"}
	assert_eq(RaidAssist.why_no(s, RaidAssist.info(s, 71)), RaidAssist.WHY_OVER)


func test_cell_names_are_move_targets_and_a_clone_restores_the_use() -> void:
	var s: BRaidState = _on(_plan_states()[0], ["HACKER"])
	var t: Array = RaidAssist.targets(s, K, 70)
	var before: BRaidState = s.clone()
	var nm: String = RaidLayout.cell_name(int(t[0]["t"]), s.grid.w)
	_use(s, "70@%s" % nm)
	assert_true(RaidAssist.used(s, 70))
	assert_false(RaidAssist.used(before, 70), "the undo state (a clone) still has the use")
	_use(before, "70@%d" % int(t[0]["t"]))


func test_forecast_equals_result_with_the_orders_in() -> void:
	var n: int = 0
	for s in _plan_states():
		_on(s, ["HACKER", "GUNNER", "FIXER", "SAPPER"], ["MENDER", "LEARN"])
		for cls in 4:
			var t: Array = RaidAssist.targets(s, K, 70 + cls)
			if t.is_empty():
				continue
			_use(s, "%d@%d" % [70 + cls, int(t[0]["t"])])
		var fc: Variant = RaidRoundResolver.forecast(s, K)
		var ev: Variant = RaidRoundResolver.resolve(s.clone(), K)
		assert_eq(RaidDigest.canon(fc), RaidDigest.canon(ev), "state %d: the forecast equals the round" % n)
		assert_eq(RaidDigest.canon(RaidRoundResolver.resolve(s.clone(), K)), RaidDigest.canon(ev), "state %d: a seeded replay matches" % n)
		n += 1
	assert_gt(n, 3)


func test_assist2_0_is_the_old_raid() -> void:
	for s in _plan_states().slice(0, 6):
		var base: BRaidState = s.clone()
		_on(s, ["HACKER", "GUNNER"])
		s.lv.assist2 = 0
		assert_true(RaidAssist.bench(s).is_empty())
		assert_false(bool(RaidPlan.move(s, K, "assist", "70@1")["ok"]), "no bench, no assist")
		var a: Variant = RaidRoundResolver.resolve(s.clone(), K)
		var b: Variant = RaidRoundResolver.resolve(base.clone(), K)
		assert_eq(RaidDigest.canon(a), RaidDigest.canon(b), "a raid with assist2 0 plays exactly as before")


func test_bench_builder_leaves_out_the_raid_crew_and_the_one_away() -> void:
	var crew: Array = []
	for i in 4:
		var o := BOperativeState.new()
		o.id = 20 - i
		o.cs = "OP%d" % i
		o.cls = ["SAPPER", "GUNNER", "FIXER", "HACKER"][i]
		crew.append(o)
	var wm: Dictionary = TalentWheel2.empty()
	(wm["seg"] as Array)[0] = "LEARN"
	crew[0].wheel = wm
	var b: Array = BenchAssist.raid_bench(crew, ["OP1"], "OP2")
	assert_eq(b.map(func(r: Dictionary) -> String: return String(r["cs"])), ["OP3", "OP0"], "not in the raid, not away, by id")
	assert_eq(b.map(func(r: Dictionary) -> int: return int(r["oid"])), [17, 20])
	assert_eq(b[1]["rid"], ["LEARN"], "the riders of its wheel2 wheel")
