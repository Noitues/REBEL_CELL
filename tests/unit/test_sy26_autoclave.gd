extends GutTest
## SY26: the AUTOCLAVE HQ boss (ENGINE_ORDER W / W2, TakeoverBoss1). Each resolve step on its own (barrier crossing and the
## cleanse, the quarantine outline and seal life, mending, the phases, each ability on and off, the win), and forecast == result
## (TakeoverForecast on a copy vs the real END TURN: digest incl. the boss1 key, the wedges that cross, the sealed list and the
## next outline) over seeded random-legal fights from the golden boss1 fixtures, at boss1Ruled 0 and 1. bossProto 0 runs none of it.

const INPUTS := "res://tests/fixtures/b_golden_fights_v51/inputs.json"
const ROWS: Array[String] = ["fights/63_boss1_chain_ok_h3.json", "fights/64_boss1_block_ok_h0.json", "fights/65_boss1_delay_strong_h3.json"]
const AUTOCLAVE_JSON := "res://tools/proto_web/export/data/boss_autoclave.json"
const ALL_SITES: Array[String] = ["A3", "B3", "C3", "D3", "E3"]
const MOVE_CAP := 160
const PLAY_TRIES := 6

var _keep: Dictionary = {}


func before_each() -> void:
	var C := TakeoverContent.shared()
	for k in ["bossProto", "boss1Ruled", "boss1Camp"]:
		_keep[k] = C.levers[k]


func after_each() -> void:
	var C := TakeoverContent.shared()
	for k in _keep:
		C.levers[k] = _keep[k]


func _row(f: String) -> Dictionary:
	return (JSON.parse_string(FileAccess.get_file_as_string(INPUTS)) as Dictionary)["fights"][f]


func _fight(f: String, held: Variant = null) -> TakeoverSession:
	var C := TakeoverContent.shared()
	var q := TakeoverFightRequest.from_fixture(_row(f))
	if held != null:
		q.b1 = {"held": held}
	return TakeoverSession.make(TakeoverSetup.new_fight(TakeoverSetup.fight_config(q, C), q.seed, q.deck, C), C)


func test_the_plan_is_the_pages_b1plan() -> void:
	var C := TakeoverContent.shared()
	var want: Array = (JSON.parse_string(FileAccess.get_file_as_string(AUTOCLAVE_JSON)) as Dictionary)["plan"]["phases"]
	var p: BFightPlanData = C.boss1_plan
	assert_not_null(p)
	assert_eq(p.phases.size(), want.size())
	for k in want.size():
		for part in ["opening", "loop"]:
			var got: Variant = JSON.parse_string(JSON.stringify(p.phases[k][part]))  # the same JSON number type as the export
			assert_eq(JSON.stringify(got), JSON.stringify(want[k][part]), "phase %d %s" % [k + 1, part])
	assert_true((C.fight_plans[TakeoverBoss1.BASE_PLAN_KEY] as BFightPlanData).phases != p.phases, "the loaded BLOCK SERVER plan is untouched")
	var ids: Array = []
	for a in C.boss1_abilities:
		ids.append("%s:%s" % [a["id"], a["site"]])
	assert_eq(ids, ["AC_BARRIER2:A3", "AC_LONGSEAL:B3", "AC_REGROW:C3", "AC_FASTMEND:D3", "AC_DEFUSE:E3"])


func test_boss_proto_0_runs_no_autoclave() -> void:
	var C := TakeoverContent.shared()
	C.levers["bossProto"] = 0
	C.levers["boss1Camp"] = 0  # SY34: the campaign lever also builds the AUTOCLAVE of a boss request
	var ss := _fight(ROWS[0])
	assert_true(ss.s.cfg.b1.is_empty())
	assert_ne(ss.s.cfg.plan_key, TakeoverBoss1.PLAN_KEY)
	assert_false(TakeoverDigest.of(ss.s, C).has("boss1"))
	C.levers["bossProto"] = 1
	ss = _fight(ROWS[0])
	assert_eq(ss.s.cfg.plan_key, TakeoverBoss1.PLAN_KEY)
	assert_eq(ss.s.cfg.b1, {"held": ["A3", "B3", "C3"]})
	assert_true(TakeoverDigest.of(ss.s, C).has("boss1"))


func test_dev_scenarios_and_the_held_toggle() -> void:
	var C := TakeoverContent.shared()
	C.levers["bossProto"] = 1
	var l: Array[Dictionary] = BBoss1Scenarios.list(C)
	assert_gt(l.size(), 0, "the boss1 group is listed")
	assert_eq(BBoss1Scenarios.b1_of("boss1-block-ok-h0", C), {"held": []})
	C.levers["bossProto"] = 0
	assert_eq(BBoss1Scenarios.list(C).size(), 0, "hidden at bossProto 0")
	C.levers["bossProto"] = 1
	var ss := _fight(ROWS[0])
	assert_false(TakeoverBoss1.ability_on(ss.s, TakeoverBoss1.AB_BARRIER2, C))
	TakeoverBoss1.set_held(ss.s, "A3", false, C)
	assert_true(TakeoverBoss1.ability_on(ss.s, TakeoverBoss1.AB_BARRIER2, C), "a site let go switches its ability on")
	TakeoverBoss1.set_held(ss.s, "ZZ", true, C)
	assert_false((ss.s.b1["held"] as Dictionary).has("ZZ"))


func test_crossers_follow_the_spin_direction() -> void:
	# wedge i stands on slot (i + rot); boundary b lies between slots b and b + 1
	assert_eq(TakeoverBoss1.crossers(0, 2, 2), [2, 1], "+2 carries slots 2 and 1 over")
	assert_eq(TakeoverBoss1.crossers(0, -2, 2), [3, 4], "-2 carries slots 3 and 4 back over")
	assert_eq(TakeoverBoss1.crossers(5, 1, 2), [9], "slot 2 holds wedge 9 at rotation 5")
	assert_eq(TakeoverBoss1.crossers(0, 0, 2), [])


func test_a_crossing_cleanses_once_and_skips_seals() -> void:
	var C := TakeoverContent.shared()
	var ss := _fight(ROWS[1], ALL_SITES)  # every ability off
	var s := ss.s
	s.rot = 0
	s.sealed = []
	var w: int = 2
	s.segs[w].virus = 3
	s.segs[w].st["EXPOSED"] = 2
	s.marks[w] = 1
	s.guard[w] = 4
	s.cm[w] = 1
	var hp: int = s.segs[w].hp
	var ev := TakeoverEvent.new()
	TakeoverBoss1.cross(s, ev, 0, 1, C)
	assert_eq(ev.b1x, [2])
	assert_eq([s.segs[w].virus, s.segs[w].st.has("EXPOSED"), s.marks.has(w), s.guard.has(w), s.cm.has(w), s.segs[w].hp], [0, false, false, false, false, hp])
	# a sealed wedge keeps what it holds
	s.segs[w].virus = 2
	TakeoverPlan.seal_set(s, [w])
	ev = TakeoverEvent.new()
	TakeoverBoss1.cross(s, ev, 0, 1, C)
	assert_eq(s.segs[w].virus, 2, "sealed: not cleansed")
	assert_eq(ev.b1, [])


func test_regrow_and_defuse_follow_their_sites() -> void:
	var C := TakeoverContent.shared()
	for held in [[], ALL_SITES]:
		var ss := _fight(ROWS[1], held)
		var s := ss.s
		s.sealed = []
		var w: int = 2
		var hp0: int = int(s.b1["hp0"][w])
		s.segs[w].owner = TakeoverSegmentState.OWNER_CORP
		s.segs[w].hp = 1
		s.charges = [{"i": w, "left": 2, "dmg": 5, "sp": 0, "k": "bomb"}]
		TakeoverBoss1.cross(s, TakeoverEvent.new(), 0, 1, C)
		var on: bool = held.is_empty()
		var add: int = mini(ceili(float(hp0 * C.lv("boss1Regain")) / 100.0), hp0 - 1)
		assert_eq(s.segs[w].hp, 1 + add if on else 1, "AC_REGROW %s" % on)
		assert_eq(s.charges.size(), 0 if on else 1, "AC_DEFUSE %s" % on)


func test_barriers_by_ability_and_phase() -> void:
	var C := TakeoverContent.shared()
	var ss := _fight(ROWS[0])  # A3 held: one barrier
	var s := ss.s
	assert_eq(TakeoverBoss1.barriers(s, C), [C.lv("boss1B1")])
	s.b1["held"].erase("A3")
	assert_eq(TakeoverBoss1.barriers(s, C), [C.lv("boss1B1"), C.lv("boss1B2")], "AC_BARRIER2 on")
	s.b1["held"]["A3"] = 1
	s.bp = 3
	s.b1["p3at"] = s.turn
	assert_eq(TakeoverBoss1.barriers(s, C), [C.lv("boss1B1"), C.lv("boss1B2")], "phase 3")
	s.turn += C.lv("boss1P3Turns")
	assert_eq(TakeoverBoss1.barriers(s, C), [C.lv("boss1B1"), C.lv("boss1B2"), C.lv("boss1B3")], "the third barrier")


func test_outline_order_seal_life_and_mending() -> void:
	var C := TakeoverContent.shared()
	C.levers["boss1Ruled"] = 1
	var ss := _fight(ROWS[1])  # held none: LONGSEAL and FASTMEND on
	var s := ss.s
	var o: Array = TakeoverBoss1.order(C)
	assert_eq(o.slice(0, 4), [0, 5, 10, 3], "stepped by boss1Step")
	assert_eq(s.b1["out"], o.slice(0, C.lv("boss1Q1")), "ruled: the first outline may hold your wedge 0")
	assert_eq(TakeoverBoss1.life(s, C), C.lv("boss1S1") + C.lv("boss1LongSeal"))
	s.b1["held"]["B3"] = 1
	assert_eq(TakeoverBoss1.life(s, C), C.lv("boss1S1"), "B3 held: no long seals")
	s.b1["held"].erase("B3")
	# seal a corp wedge for 2 turns in phase 2, then mend
	s.bp = 2
	s.sealed = []
	s.b1["out"] = [5]
	var ev := TakeoverEvent.new()
	TakeoverBoss1.seal(s, ev, C)
	assert_eq(s.sealed, [5])
	var lf: int = int(s.b1["life"][5])
	assert_eq(lf, C.lv("boss1S2") + C.lv("boss1LongSeal"))
	var hp: int = s.segs[5].hp
	TakeoverBoss1.seal_drop(s, TakeoverEvent.new(), C)
	assert_eq(s.segs[5].hp, hp + C.lv("boss1Rep") * C.lv("boss1RepX"), "FAST MENDING doubles the mend")
	assert_eq(int(s.b1["life"][5]), lf - 1)
	for k in lf - 1:
		TakeoverBoss1.seal_drop(s, TakeoverEvent.new(), C)
	assert_false(s.sealed.has(5), "the seal falls at life 0")
	assert_false(s.segs[5].st.has(TakeoverHit.ST_SEALED))


func test_unruled_outline_keeps_corp_wedges_open() -> void:
	var C := TakeoverContent.shared()
	C.levers["boss1Ruled"] = 0
	var ss := _fight(ROWS[1])
	var s := ss.s
	assert_eq(int(s.b1["r"]), 0)
	for i in s.b1["out"]:
		assert_eq(s.segs[int(i)].owner, TakeoverSegmentState.OWNER_CORP, "unruled: corp wedges only")
	var r: Dictionary = TakeoverBoss1.pick(s, 0, TakeoverState.N, false, C)
	var corp: int = TakeoverRules.corp_segs(s).size()
	assert_eq((r["pick"] as Array).size(), corp - C.lv("boss1MinOpen") - s.sealed.size(), "boss1MinOpen stay open")


func test_a_quarantined_wedge_of_yours_is_sealed_like_your_own_seal() -> void:
	var C := TakeoverContent.shared()
	C.levers["boss1Ruled"] = 1
	var ss := _fight(ROWS[1])
	var s := ss.s
	s.sealed = []
	s.b1["out"] = [0]
	s.segs[0].virus = 2
	TakeoverBoss1.seal(s, TakeoverEvent.new(), C)
	assert_true(TakeoverBoss1.q_sealed(s, 0))
	assert_true(TakeoverHit.is_ps(s, 0))
	for hi in s.deck.hand.size():
		assert_false(ss.can_target(s.deck.hand[hi], 0), "no card aims at a sealed wedge of yours")
	var x := TakeoverOpContext.make(s, C)
	x.ev = TakeoverEvent.new()
	var hp: int = s.segs[0].hp
	TakeoverHit.hit(s, 0, 5, x, TakeoverHit.SRC_COUNTER)
	assert_eq(s.segs[0].hp, hp, "a counterattack does not hurt it")
	var t: TakeoverState = s.copy()
	t.b1["r"] = 0
	assert_false(TakeoverBoss1.q_sealed(t, 0), "unruled: never")


func test_phases_move_without_the_stub_effects() -> void:
	var C := TakeoverContent.shared()
	var ss := _fight(ROWS[1])
	var s := ss.s
	var hp: Array = []
	for g in s.segs:
		hp.append(g.hp)
	for i in C.lv("boss1P2"):
		s.segs[i].owner = TakeoverSegmentState.OWNER_US
	var r: Array = TakeoverBoss1.boss_check(s, C)
	assert_eq(s.bp, 2)
	assert_false(bool(r[0]), "no PURGE integrity on an AUTOCLAVE wheel (boss1Stub 0)")
	assert_eq(s.segs[TakeoverState.N - 1].hp, hp[TakeoverState.N - 1])
	if not s.cfg.p4:
		assert_eq(TakeoverRules.ptrs(s).size(), 3, "no 4th pointer from the phase")
	for i in C.lv("boss1P3"):
		s.segs[i].owner = TakeoverSegmentState.OWNER_US
	TakeoverBoss1.boss_check(s, C)
	assert_eq(s.bp, 3)
	assert_eq(s.b1["p3at"], s.turn)


func test_the_win_is_owning_every_wedge() -> void:
	var C := TakeoverContent.shared()
	var ss := _fight(ROWS[0])
	for g in ss.s.segs:
		g.owner = TakeoverSegmentState.OWNER_US
	ss.check()
	assert_eq(ss.s.outcome, "won")
	var ss2 := _fight(ROWS[0])
	for i in range(1, TakeoverState.N - 1):
		ss2.s.segs[i].owner = TakeoverSegmentState.OWNER_US
	ss2.check()
	assert_eq(ss2.s.outcome, "", "one corp wedge left: not won")


## Forecast == result: at every END TURN of seeded random-legal fights the forecast's state digest (boss1 key included), the
## crossing wedges, the sealed list and the next outline equal the real END TURN's.
func test_forecast_equals_result_at_both_ruling_values() -> void:
	var C := TakeoverContent.shared()
	var ends: int = 0
	for ruled in [0, 1]:
		C.levers["boss1Ruled"] = ruled
		for f in ROWS:
			for seed in [1, 2]:
				var ss := _fight(f)
				var rng := ProtoRng.from_state(seed * 7919 + f.length())
				var n: int = 0
				while ss.s.outcome == "" and n < MOVE_CAP:
					n += 1
					if rng.next_below(10) < 7 and _play_one(ss, rng):
						continue
					var fc: Dictionary = TakeoverForecast.of(ss.s, C)
					var want: Dictionary = TakeoverDigest.of(fc["state"], C)
					var wx: Array = (fc["ev"] as TakeoverEvent).b1x
					ss.end_turn()
					ends += 1
					var got: Dictionary = TakeoverDigest.of(ss.s, C)
					assert_eq(TakeoverDigest.first_diff(got, want), "", "%s ruled %d seed %d move %d" % [f, ruled, seed, n])
					assert_eq(ss.last_end.b1x, wx, "the crossing wedges")
					if not got.has("boss1"):
						fail_test("no boss1 key")
						return
	gut.p("SY26 forecast == result over %d END TURNs" % ends)
	assert_gt(ends, 50)


func _play_one(ss: TakeoverSession, rng: ProtoRng) -> bool:
	var h: Array = ss.s.deck.hand
	if h.is_empty():
		return false
	for _k in PLAY_TRIES:
		var hi: int = rng.next_below(h.size())
		var t: int = rng.next_below(TakeoverState.N + 1) - 1
		if ss.play(hi, t, 1):
			return true
	return false
