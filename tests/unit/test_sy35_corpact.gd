extends GutTest
## SY35 (prototype CORPACT, lever corpAllAct; ENGINE_ORDER.md section AP; designer 2026-12-02 "corp wedges act like yours"): each END TURN every
## corp wedge runs its protocol once, in ascending segment id; a wedge under a pointer or of an escalated type acts twice (pointed + escalated =
## twice); no action under JAM, a DISARMed type, a wedge taken this END TURN, SEALED / SCRAMBLED / STUNNED (a stunned wedge skips the second
## activation too); DISARM legal targets are every acting type; lever 0 = arm-by-type (the v77-1 rule); preview == result.

const INPUTS := "res://tests/fixtures/b_golden_fights/inputs.json"

var C0: TakeoverContent = null
var C1: TakeoverContent = null
var rows: Dictionary = {}
var keys: Array = []


func before_all() -> void:
	var K: TakeoverContent = TakeoverContent.shared()
	C0 = K.with_levers({"corpAllAct": 0})
	C1 = K.with_levers({"corpAllAct": 1})
	rows = (JSON.parse_string(FileAccess.get_file_as_string(INPUTS)) as Dictionary)["fights"]
	keys = rows.keys()
	keys.sort()


## A quiet fight (as test_takeover_end_turn): no plan, escalation, counter rule or implants; 0..2 yours, the rest corp wedges of the given types.
func _quiet(C: TakeoverContent, types: Dictionary = {}) -> TakeoverState:
	var q := TakeoverFightRequest.from_fixture(rows[String(keys[0])])
	TakeoverResolver.register()
	var s: TakeoverState = TakeoverSetup.new_fight(TakeoverSetup.fight_config(q, C), q.seed, q.deck, C)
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
	s.jam = false
	for i in s.segs.size():
		var g: TakeoverSegmentState = s.segs[i]
		g.owner = TakeoverSegmentState.OWNER_US if i <= 2 else TakeoverSegmentState.OWNER_CORP
		g.type = String(types.get(i, "NODE"))
		g.hp = 20
		g.virus = 0
		g.st = {}
	return s


func _run(s: TakeoverState, C: TakeoverContent) -> TakeoverEvent:
	var t: TakeoverState = s.copy()
	return TakeoverResolver.end_turn(t, C)


const MIXED: Dictionary = {3: "TURRET", 5: "TURRET", 7: "TURRET"}


func _corp_ids(s: TakeoverState) -> Array:
	var out: Array = []
	for i in s.segs.size():
		if s.segs[i].owner == TakeoverSegmentState.OWNER_CORP:
			out.append(i)
	return out


func test_every_corp_wedge_acts_once_and_a_pointed_one_twice() -> void:
	var s := _quiet(C1, MIXED)
	var ev := _run(s, C1)
	assert_gt(ev.cmark.size(), 0, "a pointer lands on a corp wedge")
	for i in _corp_ids(s):
		assert_eq(int(ev.cn.get(i, 0)), 2 if ev.cmark.has(i) else 1, "wedge %d: once, twice under a pointer" % i)
	assert_eq(ev.ran.size(), 2, "both types ran (TURRET was not pointed and still acted)")


func test_lever_0_arms_by_type_only() -> void:
	var s := _quiet(C0, MIXED)
	var ev := _run(s, C0)
	assert_true(ev.cn.is_empty(), "no per-wedge count at lever 0")
	assert_eq(ev.ran, ["NODE"] as Array[String], "only the pointed type ran; the TURRETs did not act")


func test_escalated_type_acts_twice_and_pointed_plus_escalated_is_twice() -> void:
	var s := _quiet(C1, MIXED)
	s.cfg.esc_from = 1
	s.cfg.esc_arm = 1
	s.cfg.esc_arm_max = 9
	s.esc_order = PackedStringArray(["TURRET", "NODE"])
	var ev := _run(s, C1)
	assert_eq(ev.esc, 1)
	for i in [3, 5, 7]:
		assert_eq(int(ev.cn.get(i, 0)), 2, "the escalated TURRET %d acts twice" % i)
	for i in _corp_ids(s):
		if not MIXED.has(i):
			assert_eq(int(ev.cn.get(i, 0)), 2 if ev.cmark.has(i) else 1, "an unescalated NODE: once, twice under a pointer")
	s.esc_order = PackedStringArray(["NODE"])
	ev = _run(s, C1)
	for i in _corp_ids(s):
		if not MIXED.has(i):
			assert_eq(int(ev.cn.get(i, 0)), 2, "pointed + escalated is twice, not four times (%d)" % i)


func test_jam_stops_every_wedge() -> void:
	var s := _quiet(C1, MIXED)
	s.jam = true
	var ev := _run(s, C1)
	assert_true(ev.cn.is_empty() and ev.ran.is_empty(), "JAM: nothing acts")


func test_a_disarmed_type_does_not_act_and_every_acting_type_is_a_target() -> void:
	var s := _quiet(C1, MIXED)
	assert_eq(TakeoverResolver.armed_types(s, C1), _run(s, C1).ran, "DISARM targets = every acting type, in acting order")
	assert_true(TakeoverResolver.armed_types(s, C1).has("TURRET"), "a TURRET nothing points at is a legal DISARM target")
	assert_eq(TakeoverResolver.armed_types(s, C0), ["NODE"], "lever 0: only the armed type")
	s.disarm = ["TURRET"]
	var ev := _run(s, C1)
	for i in [3, 5, 7]:
		assert_false(ev.cn.has(i), "a DISARMed TURRET %d does not act" % i)
	assert_true(ev.dis.has("TURRET"))
	var s2 := _quiet(C1, MIXED)
	s2.perm_dis = ["TURRET"]
	assert_false(_run(s2, C1).cn.has(3), "a permanently disarmed type does not act")


func test_scrambled_and_stunned_wedges_do_not_act_and_stun_skips_the_second_too() -> void:
	var s := _quiet(C1, MIXED)
	var base := _run(s, C1)
	var pointed: int = int(base.cmark[0])
	s.scram = [5]
	s.segs[pointed].st["STUN"] = 1
	var ev := _run(s, C1)
	assert_false(ev.cn.has(5), "SCRAMBLED: no action")
	assert_false(ev.cn.has(pointed), "STUNNED and pointed: neither activation ran")
	assert_true(ev.cstun.has(pointed))
	assert_eq(int(ev.cn.get(7, 0)), 1, "an unaffected wedge still acts once")


func test_forecast_equals_result_and_the_acting_set_on_fixtures() -> void:
	var n: int = 0
	for k in keys:
		if n >= 40:
			break
		var q := TakeoverFightRequest.from_fixture(rows[k])
		TakeoverResolver.register()
		var s: TakeoverState = TakeoverSetup.new_fight(TakeoverSetup.fight_config(q, C1), q.seed, q.deck, C1)
		var f: Dictionary = TakeoverForecast.of(s, C1)
		var t: TakeoverState = s.copy()
		var ev: TakeoverEvent = TakeoverResolver.end_turn(t, C1)
		assert_eq(TakeoverForecast.board_of(f["state"]), TakeoverForecast.board_of(t), "%s: preview board = result" % k)
		assert_eq((f["ev"] as TakeoverEvent).cn, ev.cn, "%s: preview acts = result acts" % k)
		assert_eq((f["ev"] as TakeoverEvent).cmark, ev.cmark, "%s: preview doubles = result doubles" % k)
		assert_eq(TakeoverResolver.armed_types(s, C1), (f["ev"] as TakeoverEvent).ran, "%s: the hint lists every acting type" % k)
		n += 1
	assert_eq(n, 40)
