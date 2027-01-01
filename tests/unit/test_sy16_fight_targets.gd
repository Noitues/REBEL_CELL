extends GutTest
## SY16 (prototype V59a, ENGINE_ORDER section T, master lever gap1130): the netrun fight targets C1-C6. Every number is a lever
## read through TakeoverContent.lever, which gives the v58-3 value while gap1130 is 0 (and the v56 value while gap1129 is 0):
## corp integrity of row 4 (t2Hp), the boss (bossHpAdd) and four tier 3 wheels (fwHp gyHp bkHp nzHp), tier 2 protocol damage and
## counterattack (t2Pro, t2Ctr), the counter wheels of tier 3 street fights (cnt3Pct, a hash, no stream), PILOT LIGHT (pilotN shots at
## END TURN, preview == result), the lowered POWER / DISABLE numbers. The goldens (test_pv1_golden_parity) pin the page itself.

const INPUTS := "res://tests/fixtures/b_golden_fights/inputs.json"
const NEW_LEVERS: Array[String] = ["t2Hp", "t2Pro", "t2Ctr", "bossHpAdd", "fwHp", "gyHp", "bkHp", "nzHp", "cnt3Pct"]

var C: TakeoverContent = null
var on: TakeoverContent = null
var off: TakeoverContent = null
var rows: Dictionary = {}
var keys: Array = []


func before_all() -> void:
	C = TakeoverContent.shared()
	on = C.with_levers({"gap1130": 1})
	off = C.with_levers({"gap1130": 0})
	rows = (JSON.parse_string(FileAccess.get_file_as_string(INPUTS)) as Dictionary)["fights"]
	keys = rows.keys()
	keys.sort()


func _req(row: int, type: String, arch: String) -> TakeoverFightRequest:
	var q := TakeoverFightRequest.new()
	q.row = row
	q.node_type = type
	q.arch = arch
	return q


func _hp(K: TakeoverContent, row: int, type: String, arch: String) -> int:
	return TakeoverSetup.fight_config(_req(row, type, arch), K).hp_bonus


func test_the_shipped_levers_are_v59a() -> void:
	assert_eq(on.lv("gap1130"), 1)
	var want: Dictionary = {"t2Hp": 11, "t2Pro": 2, "t2Ctr": 1, "bossHpAdd": 8, "fwHp": 7, "gyHp": 9, "bkHp": 3, "nzHp": 6, "cnt3Pct": 20,
		"t3bHp": 5, "powerConvMax": 1, "disWindowPer": 3, "disWindowMax": 3, "pilotN": 3}
	for k in want:
		assert_eq(on.lv(k), want[k], k)


func test_gap1130_0_reads_the_v58_3_numbers_and_the_new_levers_read_zero() -> void:
	for k in NEW_LEVERS:
		assert_eq(off.lv(k), 0, "%s reads 0" % k)
	assert_eq([off.lv("t3aHp"), off.lv("t3bHp")], [5, 6], "V57 integrity of tier 3a / 3b")
	assert_eq([off.lv("powerConvMax"), off.lv("disWindowPer"), off.lv("disWindowMax")], [3, 4, 4], "the card numbers")
	assert_eq(off.lv("pilotN"), 3, "pilotN is not gated (only the implant is)")
	var v56: TakeoverContent = C.with_levers({"gap1129": 0})
	assert_eq([v56.lv("t3aHp"), v56.lv("t3bHp"), v56.lv("t2Hp"), v56.lv("powerConvMax")], [0, 0, 0, 3], "gap1129 0 is v56")


func test_corp_integrity_rows_follow_the_levers() -> void:
	var w: String = String(on.wheels.keys()[0])
	# row 4: +t2Hp on a fight, nothing on an elite
	assert_eq(_hp(on, 4, "fight", w) - _hp(off, 4, "fight", w), on.lv("t2Hp"), "row 4 fight")
	assert_eq(_hp(on, 4, "elite", w), _hp(off, 4, "elite", w), "row 4 elite unchanged")
	assert_eq(_hp(on, 3, "fight", w), _hp(off, 3, "fight", w), "row 3 unchanged")
	# the boss
	assert_eq(_hp(on, 6, "boss", "boss") - _hp(off, 6, "boss", "boss"), on.lv("bossHpAdd"), "boss")
	# the four tier 3 wheels, rows 5 and 6; t3bHp moved 6 -> 5 in the same gap
	var per_arch: Dictionary = {"firewall": "fwHp", "gyro": "gyHp", "bunker": "bkHp", "noise": "nzHp"}
	for a in per_arch:
		assert_true(on.wheels.has(a), a)
		assert_eq(_hp(on, 5, "fight", a) - _hp(off, 5, "fight", a), on.lv(per_arch[a]), "%s row 5" % a)
		assert_eq(_hp(on, 6, "fight", a) - _hp(off, 6, "fight", a), on.lv(per_arch[a]) + on.lv("t3bHp") - off.lv("t3bHp"), "%s row 6" % a)
	assert_eq(_hp(on, 5, "fight", "swarm") - _hp(off, 5, "fight", "swarm"), 0, "another wheel is unchanged at row 5")
	assert_eq(_hp(on, 4, "fight", "firewall") - _hp(off, 4, "fight", "firewall"), on.lv("t2Hp"), "the four wheels only add on rows 5 and 6")


func test_tier_two_protocol_damage_and_counterattack() -> void:
	var w: String = String(on.wheels.keys()[0])
	var a: TakeoverFightConfig = TakeoverSetup.fight_config(_req(4, "fight", w), on)
	var b: TakeoverFightConfig = TakeoverSetup.fight_config(_req(4, "fight", w), off)
	assert_eq(int(a.pro["turret"]) - int(b.pro["turret"]), on.lv("t2Pro"), "TURRET protocol damage")
	assert_eq(int(a.pro["node"]) - int(b.pro["node"]), on.lv("t2Pro"), "NODE protocol damage")
	assert_eq(a.counter - b.counter, on.lv("t2Ctr"), "base counterattack")
	assert_eq(a.pro_plus, b.pro_plus, "the strength row's own number is not moved")
	var e: TakeoverFightConfig = TakeoverSetup.fight_config(_req(4, "elite", w), on)
	var f: TakeoverFightConfig = TakeoverSetup.fight_config(_req(4, "elite", w), off)
	assert_eq([e.pro["turret"], e.counter], [f.pro["turret"], f.counter], "fights only, not elites")
	var r5: TakeoverFightConfig = TakeoverSetup.fight_config(_req(5, "fight", w), on)
	var r5o: TakeoverFightConfig = TakeoverSetup.fight_config(_req(5, "fight", w), off)
	assert_eq([r5.pro["turret"], r5.counter], [r5o.pro["turret"], r5o.counter], "row 5 unchanged")


## The counter wheels: gap1130 0 equals cnt3Pct 0 (no change at all); at 1 only tier 3 fights change, to NULL FIELD or FAILOVER, never the
## only way through, the same twice (a hash, no stream), and some streets change.
func test_tier_three_fights_become_counter_wheels_by_hash() -> void:
	var zero: TakeoverContent = C.with_levers({"gap1130": 1, "cnt3Pct": 0})
	var changed: int = 0
	var seen: Dictionary = {}
	for seed_i in range(1, 60):
		for st in [3, 4]:
			var opt: Dictionary = StreetGenerator.options(0, st == 4)
			var base: StreetState = StreetGenerator.generate(seed_i * 7919, st, opt, zero)
			var sg: StreetState = StreetGenerator.generate(seed_i * 7919, st, opt, on)
			var again: StreetState = StreetGenerator.generate(seed_i * 7919, st, opt, on)
			var gone: StreetState = StreetGenerator.generate(seed_i * 7919, st, opt, off)
			assert_eq(gone.street_digest(), base.street_digest(), "gap1130 0 plays the street without the swap")
			assert_eq(again.street_digest(), sg.street_digest(), "a hash, no stream: the same twice")
			for l in sg.layers.size():
				for i in (sg.layers[l] as Array).size():
					var n: StreetNodeState = sg.layers[l][i]
					var o: StreetNodeState = base.layers[l][i]
					if n.arch == o.arch:
						continue
					changed += 1
					seen[n.arch] = true
					assert_eq(n.type, StreetNodeState.T_FIGHT, "a plain fight")
					assert_gte(n.tier, StreetGenerator.CNT3_MIN_TIER, "tier 3 (strength row 5 or 6)")
					assert_true(["null", "failover"].has(n.arch), "NULL FIELD or FAILOVER")
					assert_true(StreetGenerator.route_around(sg, n), "never the only way through")
	assert_gt(changed, 0, "some tier 3 fight is swapped")
	assert_true(seen.has("null") and seen.has("failover"), "both counter wheels turn up")


func test_pilotlight_is_offered_only_at_gap1130_1() -> void:
	assert_true((on.implants["PILOTLIGHT"] as BImplantData).new_1130)
	var c := BCampaignState.new()
	c.rng = ProtoRng.from_state(11)
	var seen_on: bool = false
	var seen_off: bool = false
	for i in 300:
		c.rng = ProtoRng.from_state(i + 1)
		if RewardRules.roll_imps(c, 3, on).has("PILOTLIGHT"):
			seen_on = true
		c.rng = ProtoRng.from_state(i + 1)
		if RewardRules.roll_imps(c, 3, off).has("PILOTLIGHT"):
			seen_off = true
	assert_true(seen_on, "gap1130 1: it can be rolled")
	assert_false(seen_off, "gap1130 0: never")


# --- PILOT LIGHT at END TURN ---


func _fight(f: String) -> TakeoverState:
	var q := TakeoverFightRequest.from_fixture(rows[f])
	TakeoverResolver.register()
	return TakeoverSetup.new_fight(TakeoverSetup.fight_config(q, C), q.seed, q.deck, C)


## A quiet fight (see test_prp1_pointer_empower): JAM on, only `mine` yours (type `t`), every other segment a corp NODE at 50.
## Only a pointed wedge acts (all_act off) so an unpointed one fires only through PILOT LIGHT or a lock-on.
func _quiet(t: String, mine: Array, imps: PackedStringArray) -> TakeoverState:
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
	c.imps = imps
	c.hit_runner = 0
	c.all_act = false
	c.pointed_acts = 1
	s.bp = 1
	s.rs = {}
	s.cs = {}
	s.powers = {}
	s.marks = {}
	s.charges = []
	s.walls = []
	s.jam = true
	s.rot = 0  # no pointer lands on a wedge of yours (0, 4 and 8 point at 0, 4 and 8)
	for i in s.segs.size():
		var g: TakeoverSegmentState = s.segs[i]
		g.owner = TakeoverSegmentState.OWNER_US if mine.has(i) else TakeoverSegmentState.OWNER_CORP
		g.type = t if mine.has(i) else "NODE"
		g.hp = 50
		g.virus = 0
		g.st = {}
	return s


func _corp_hp(s: TakeoverState) -> int:
	var n: int = 0
	for g in s.segs:
		if g.owner == TakeoverSegmentState.OWNER_CORP:
			n += g.hp
	return n


func _dmg(s: TakeoverState) -> int:
	var t: TakeoverState = s.copy()
	TakeoverResolver.end_turn(t, C)
	return _corp_hp(s) - _corp_hp(t)


func test_pilotlight_fires_every_turret_and_node_pilotn_times() -> void:
	var pointed: TakeoverState = _quiet("TURRET", [1], PackedStringArray())
	pointed.rot = TakeoverState.wrap(-1)  # pointer 0 lands on segment 1
	var once: int = _dmg(pointed)
	assert_gt(once, 0, "one pointed activation hits")
	var quiet: TakeoverState = _quiet("TURRET", [1], PackedStringArray())
	assert_eq(_dmg(quiet), 0, "unpointed, no implant: the wedge does not fire")
	var lit: TakeoverState = _quiet("TURRET", [1], PackedStringArray(["PILOTLIGHT"]))
	assert_eq(_dmg(lit), on.lv("pilotN") * once, "PILOT LIGHT: pilotN shots")
	var two: TakeoverState = _quiet("TURRET", [1, 6], PackedStringArray(["PILOTLIGHT"]))
	assert_eq(_dmg(two), 2 * on.lv("pilotN") * once, "every TURRET you own")
	var node: TakeoverState = _quiet("NODE", [1], PackedStringArray(["PILOTLIGHT"]))
	var node_once: TakeoverState = _quiet("NODE", [1], PackedStringArray())
	node_once.rot = TakeoverState.wrap(-1)
	assert_gt(_dmg(node_once), 0)
	assert_eq(_dmg(node), on.lv("pilotN") * _dmg(node_once), "a NODE too")
	var cache: TakeoverState = _quiet("CACHE", [1], PackedStringArray(["PILOTLIGHT"]))
	assert_eq(_dmg(cache), 0, "only TURRET and NODE")


func test_a_wedge_already_locked_on_fires_once() -> void:
	var s: TakeoverState = _quiet("TURRET", [1], PackedStringArray(["PILOTLIGHT"]))
	s.lockon = [1]
	var p: TakeoverState = _quiet("TURRET", [1], PackedStringArray())
	p.rot = TakeoverState.wrap(-1)
	assert_eq(_dmg(s), _dmg(p), "locked on: one shot, not pilotN")


## Preview == result, a seeded replay matches, and the implant rows of the ops file never run on their own (no lock-on at turn start).
func test_forecast_equals_end_turn_with_pilotlight() -> void:
	var s: TakeoverState = _quiet("TURRET", [1, 2, 6], PackedStringArray(["PILOTLIGHT"]))
	var fc: Dictionary = TakeoverForecast.of(s, C)
	var a: TakeoverState = s.copy()
	TakeoverResolver.end_turn(a, C)
	var b: TakeoverState = s.copy()
	TakeoverResolver.end_turn(b, C)
	assert_eq(TakeoverDigest.of(fc["state"], C), TakeoverDigest.of(a, C), "forecast == END TURN")
	assert_eq(TakeoverDigest.of(a, C), TakeoverDigest.of(b, C), "a seeded replay matches")
	assert_true(s.lockon.is_empty(), "no lock-on is laid at turn start by the implant row")
	assert_eq(TakeoverHooks.rows(s, C, "trigger", "turn.start").size(), TakeoverHooks.rows(_quiet("TURRET", [1], PackedStringArray()), C, "trigger", "turn.start").size(), "the implant's ops row is the engine's")
