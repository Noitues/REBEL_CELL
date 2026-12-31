extends GutTest
## SY30 (prototype G3, ENGINE_ORDER AG 1, 3, 5, 6; lever assist2): the class bench assists of a street fight (TakeoverAssist, the move
## `assist:OID@WEDGE`, BenchAssist.fight_cfg). One A / B check per class against the card path it reuses (page g3_fixture.js), a free move,
## once per fight (twice with the runner's TRAINER), targeting, the three riders, the bench builder at both lever values, undo, and
## forecast == result over seeded fights with the assists used at random legal moments.

const STARTER: Array[String] = ["BREACH", "BREACH", "BREACH", "FORTIFY", "FORTIFY", "NUDGE", "BREACH", "FORTIFY", "NUDGE", "BREACH",
	"FORTIFY", "BREACH"]
const HIT := 4
const GUARD := 4
const MEND := 2
const DRAW := 1

var K: TakeoverContent = null


func before_all() -> void:
	K = TakeoverContent.shared()


func _deck() -> Array[TakeoverCardState]:
	var d: Array[TakeoverCardState] = []
	for i in STARTER.size():
		d.append(TakeoverCardState.make(i + 1, STARTER[i], 0))
	return d


## A bench of one operative per class given, ids 50.., riders `rid` on each.
func _bench(classes: Array, rid: Array = [], uses: int = 1) -> Dictionary:
	var list: Array = []
	for i in classes.size():
		list.append({"oid": 50 + i, "cs": "B%d" % i, "cls": classes[i], "rid": rid.duplicate()})
	return {"list": list, "uses": uses, "hit": HIT, "guard": GUARD, "mend": MEND, "draw": DRAW}


## A street-shaped fight: bench `as_cfg` ({} = none), hand / energy / wedges as in the page fixture (wedge 0 is yours, the rest corp NODEs).
func _fight(o: Dictionary = {}) -> TakeoverSession:
	var deck: Array[TakeoverCardState] = _deck()
	var q := TakeoverFightRequest.new()
	q.node_type = "fight"
	q.row = 1
	q.arch = String(o.get("arch", "bunker"))
	q.classes = PackedStringArray(["SAPPER"])
	q.crew_talents = [PackedStringArray()]
	q.deck = deck
	q.rhp0 = 20
	q.rhp_max = 20
	q.assists = o.get("as", {})
	if o.has("wheel"):
		var op := BOperativeState.new()
		op.wheel = o["wheel"]
		op.deck = deck
		StreetSession.g1_request(q, op, K)
	var cfg: TakeoverFightConfig = TakeoverSetup.fight_config(q, K)
	var s: TakeoverState = TakeoverSetup.new_fight(cfg, int(o.get("seed", 3)), deck, K)
	s.en = int(o.get("en", 9))
	var h: Array[TakeoverCardState] = []
	var hand: Array = o.get("hand", [])
	for i in hand.size():
		h.append(TakeoverCardState.make(900 + i, String(hand[i]), 0))
	s.deck.hand = h
	s.deck.draw = [] as Array[TakeoverCardState]
	for i in 3:
		s.deck.draw.append(TakeoverCardState.make(950 + i, "BREACH", 0))
	s.deck.discard = [] as Array[TakeoverCardState]
	var sp: Dictionary = o.get("segs", {})
	for i in TakeoverState.N:
		var e: Array = sp.get(i, [TakeoverSegmentState.OWNER_US, 3, "NODE"] if i == 0 else [TakeoverSegmentState.OWNER_CORP, int(o.get("hp", 20)), "NODE"])
		s.segs[i] = TakeoverSegmentState.make(String(e[0]), String(e[2]) if e.size() > 2 else "NODE", int(e[1]))
	s.cs = {}
	return TakeoverSession.make(s, K)


func _hps(f: TakeoverSession) -> Array:
	var out: Array = []
	for g in f.s.segs:
		out.append([g.owner, g.hp, g.virus])
	return out


func test_sapper_assist_is_the_time_bomb_card_for_free() -> void:
	var a: TakeoverSession = _fight({"hp": 30, "as": _bench(["SAPPER"])})
	var b: TakeoverSession = _fight({"hp": 30, "hand": ["TIMEBOMB"]})
	var en0: int = a.s.en
	var turn0: int = a.s.turn
	var hand0: int = a.s.deck.hand.size()
	assert_true(a.assist(50, 5) and b.play(0, 5))
	assert_eq([a.s.en, a.s.turn, a.s.deck.hand.size()], [en0, turn0, hand0], "a free move: no energy, no turn end, no card")
	assert_eq(a.s.charges, b.s.charges, "the same charge record as a played TIME BOMB")
	assert_eq(a.s.charges.size(), 1)
	for k in 4:
		if a.s.charges.is_empty() and b.s.charges.is_empty():
			break
		a.end_turn()
		b.end_turn()
	assert_eq(_hps(a), _hps(b), "the bomb goes off like the card's")
	assert_lt(a.s.segs[5].hp, 30)


func test_hacker_assist_is_the_scramble_card_for_free() -> void:
	var a: TakeoverSession = _fight({"as": _bench(["HACKER"])})
	var b: TakeoverSession = _fight({"hand": ["SCRAMBLE"]})
	var en0: int = a.s.en
	assert_true(a.assist(50, 3) and b.play(0, 3))
	assert_eq([a.s.en, a.s.scram], [en0, [3]], "free, and the wedge is in the scrambled list")
	assert_eq(a.s.scram, b.s.scram)
	var fa: Dictionary = TakeoverForecast.of(a.s, K)
	var fb: Dictionary = TakeoverForecast.of(b.s, K)
	assert_eq(TakeoverForecast.board_of(fa["state"]), TakeoverForecast.board_of(fb["state"]), "the END TURN result equals the card's")


func test_gunner_assist_hits_as_a_single_target_payload() -> void:
	var a: TakeoverSession = _fight({"hp": 20, "as": _bench(["GUNNER"])})
	var hp0: int = a.s.segs[5].hp
	var en0: int = a.s.en
	assert_true(a.assist(50, 5))
	assert_eq([a.s.segs[5].hp, a.s.en], [hp0 - HIT, en0], "4 damage to a corp wedge, free")
	# a FIREWALL neighbor takes 1 off: the shield rule applies (card damage class)
	var sh: TakeoverSession = _fight({"hp": 20, "as": _bench(["GUNNER"]), "segs": {6: [TakeoverSegmentState.OWNER_CORP, 20, "FIREWALL"]}})
	var h1: int = sh.s.segs[5].hp
	sh.assist(50, 5)
	assert_eq(sh.s.segs[5].hp, h1 - (HIT - 1), "next to a FIREWALL: 3")
	# the runner's talents add nothing (CLOSE QUARTERS adds to a card hit)
	var w: Dictionary = TalentWheel2.empty()
	w["core"] = "CQB"
	var cq: TakeoverSession = _fight({"hp": 20, "as": _bench(["GUNNER"]), "wheel": w})
	var c1: int = cq.s.segs[1].hp
	cq.assist(50, 1)
	assert_eq(cq.s.segs[1].hp, c1 - HIT, "the runner's CLOSE QUARTERS does not add to a bench assist")
	# a hit that breaks the wedge takes it over
	var dk: TakeoverSession = _fight({"as": _bench(["GUNNER"]), "segs": {5: [TakeoverSegmentState.OWNER_CORP, 3, "NODE"]}})
	dk.assist(50, 5)
	assert_eq(dk.s.segs[5].owner, TakeoverSegmentState.OWNER_US, "a broken wedge is yours")
	assert_eq(dk.last.took, [5] as Array[int])


func test_fixer_assist_puts_guard_on_your_wedge() -> void:
	var f: TakeoverSession = _fight({"as": _bench(["FIXER"])})
	assert_true(f.assist(50, 0))
	assert_eq(int(f.s.guard.get(0, 0)), GUARD)
	assert_eq(TakeoverAssist.targets(_fight({"as": _bench(["FIXER"])}).s, 50), [0] as Array[int], "only your own wedges")


func test_once_per_fight_and_twice_with_the_runners_trainer() -> void:
	var f: TakeoverSession = _fight({"as": _bench(["GUNNER"])})
	assert_true(f.assist(50, 5))
	assert_false(f.assist(50, 6), "used once")
	assert_eq(TakeoverAssist.why(f.s, TakeoverAssist.info(f.s, 50)), TakeoverAssist.WHY_USED)
	assert_true(TakeoverAssist.targets(f.s, 50).is_empty())
	var t: TakeoverSession = _fight({"as": _bench(["GUNNER"], [], 2)})
	assert_true(t.assist(50, 5) and t.assist(50, 6))
	assert_false(t.assist(50, 7), "TRAINER: exactly twice")
	assert_eq(TakeoverAssist.left(t.s, TakeoverAssist.info(t.s, 50)), 0)


func test_targeting_rules() -> void:
	var f: TakeoverSession = _fight({"as": _bench(["SAPPER", "HACKER"]), "segs": {4: [TakeoverSegmentState.OWNER_CORP, 20, "NODE"]}})
	assert_true(f.assist(50, 4))
	assert_false(TakeoverAssist.ok(f.s, TakeoverAssist.info(f.s, 50), 4), "a charged wedge is no second SAPPER target")
	var g: TakeoverSession = _fight({"as": _bench(["SAPPER", "HACKER"])})
	g.s.scram.append(2)
	assert_false(g.assist(51, 2), "a scrambled wedge is no HACKER target")
	assert_false(g.assist(51, 0), "a wedge of yours is no corp target")
	g.s.sealed.append(3)
	assert_false(TakeoverAssist.ok(g.s, TakeoverAssist.info(g.s, 51), 3) and TakeoverEffects.is_sealed(g.s, 3), "a sealed corp wedge is no target")
	assert_false(g.assist(99, 4), "an operative that is not on the bench")
	g.s.outcome = "won"
	assert_eq(TakeoverAssist.why_no(g.s, TakeoverAssist.info(g.s, 50)), TakeoverAssist.WHY_OVER)
	assert_false(g.assist(50, 4))


func test_riders_mender_banker_fast_learner() -> void:
	var m: TakeoverSession = _fight({"as": _bench(["HACKER"], ["MENDER"]), "segs": {1: [TakeoverSegmentState.OWNER_US, 1, "NODE"]}})
	m.s.segs[0].hp = 3
	m.assist(50, 4)
	assert_eq(m.s.segs[1].hp, 1 + MEND, "MENDER: +2 on your weakest wedge (the lowest hp, then the lowest index)")
	var b: TakeoverSession = _fight({"as": _bench(["HACKER"], ["BANK"]), "hand": ["BREACH", "BREACH"]})
	b.assist(50, 4)
	assert_eq(b.s.as_free, 1)
	assert_eq(b.cost0(b.s.deck.hand[0]), 0, "BANKER: the next payload is free")
	var en0: int = b.s.en
	assert_true(b.play(0, 1))
	assert_eq([b.s.en, b.s.as_free], [en0, 0], "used up by that play")
	assert_gt(b.cost0(b.s.deck.hand[0]), 0, "the one after costs again")
	var l: TakeoverSession = _fight({"as": _bench(["HACKER"], ["LEARN"])})
	var n0: int = l.s.deck.hand.size()
	l.assist(50, 4)
	assert_eq(l.s.deck.hand.size(), n0 + DRAW, "FAST LEARNER: draws 1")
	# all three riders on one assist
	var all: TakeoverSession = _fight({"as": _bench(["GUNNER"], ["MENDER", "BANK", "LEARN"]), "segs": {1: [TakeoverSegmentState.OWNER_US, 1, "NODE"]}})
	all.assist(50, 5)
	assert_eq([all.s.segs[1].hp, all.s.as_free, all.s.deck.hand.size()], [3, 1, 1])


func test_undo_takes_an_assist_back_like_a_card() -> void:
	var f: TakeoverSession = _fight({"as": _bench(["GUNNER"], ["BANK"]), "hand": ["BREACH"]})
	var before: Array = _hps(f)
	assert_true(f.assist(50, 5))
	assert_true(f.undo())
	assert_eq([_hps(f), f.s.as_free, f.s.as_u], [before, 0, {}], "the hit, the rider and the use are gone")
	assert_true(f.assist(50, 5), "and the assist can be used again")
	f.end_turn()
	assert_false(f.undo(), "undo never crosses an END TURN")


func test_move_id_and_a_fight_that_ends_with_the_assist() -> void:
	var f: TakeoverSession = _fight({"as": _bench(["GUNNER"]), "segs": {5: [TakeoverSegmentState.OWNER_CORP, 3, "NODE"]}})
	assert_false(f.apply_move("assist:50"))
	assert_false(f.apply_move("assist:x@5"))
	assert_true(f.apply_move("assist:50@5"))
	assert_eq(f.s.segs[5].owner, TakeoverSegmentState.OWNER_US)
	var all_but: Dictionary = {}
	for i in range(1, 12):
		all_but[i] = [TakeoverSegmentState.OWNER_US, 3, "NODE"]
	all_but[11] = [TakeoverSegmentState.OWNER_CORP, 3, "NODE"]
	var w: TakeoverSession = _fight({"as": _bench(["GUNNER"]), "segs": all_but})
	assert_true(w.apply_move("assist:50@11"))
	assert_eq(w.s.outcome, "won", "the free move can win the fight")
	assert_false(w.undo(), "a finished fight keeps no undo")


func test_bench_builder_at_both_lever_values_and_the_trainer() -> void:
	var crew: Array = []
	for i in 3:
		var o := BOperativeState.new()
		o.id = 10 + i
		o.cs = "OP%d" % i
		o.cls = ["SAPPER", "GUNNER", "FIXER"][i]
		crew.append(o)
	var wm: Dictionary = TalentWheel2.empty()
	(wm["seg"] as Array)[0] = "MENDER"
	(wm["seg"] as Array)[1] = "BANK"
	crew[1].wheel = wm
	var plain: Dictionary = BenchAssist.fight_cfg(crew, crew[0], K)
	assert_eq((plain["list"] as Array).map(func(r: Dictionary) -> int: return int(r["oid"])), [11, 12], "every other operative, by id")
	assert_eq([plain["uses"], plain["hit"], plain["guard"], plain["mend"], plain["draw"]], [1, 4, 4, 2, 1], "the shipped numbers")
	assert_eq(plain["list"][0]["rid"], ["MENDER", "BANK"], "the bench majors on its wheel2 wheel, in page order")
	assert_eq(plain["list"][1]["rid"], [], "a plain wheel carries none")
	var wt: Dictionary = TalentWheel2.empty()
	(wt["seg"] as Array)[2] = "TRAINER"
	crew[0].wheel = wt
	assert_eq(BenchAssist.fight_cfg(crew, crew[0], K)["uses"], 2, "the RUNNER holding TRAINER: each bench assist twice")
	assert_eq(BenchAssist.fight_cfg(crew, crew[1], K)["uses"], 1, "a benched TRAINER does nothing")
	assert_eq(BenchAssist.fight_cfg([crew[0]], crew[0], K), {}, "an empty bench is no config")
	assert_eq(BenchAssist.fight_cfg(crew, crew[0], K.with_levers({"assist2": 0})), {}, "assist2 0: the v69-1 fight")


func test_assist2_0_fight_is_the_old_fight() -> void:
	var a: TakeoverSession = _fight({"hand": ["BREACH", "BREACH"], "hp": 9})
	var b: TakeoverSession = _fight({"as": _bench(["GUNNER"]), "hand": ["BREACH", "BREACH"], "hp": 9})
	for f in [a, b]:
		f.play(0, 4)
		f.play(0, 5)
		f.end_turn()
	assert_eq(TakeoverDigest.first_diff(TakeoverDigest.of(a.s, K), TakeoverDigest.of(b.s, K)), "", "an unused bench changes nothing")
	assert_false(a.assist(50, 5), "no bench, no assist")
	assert_eq(a.s.cfg.assists, {})


func _lcg(st: Array) -> float:
	st[0] = (int(st[0]) * 1664525 + 1013904223) & 0xFFFFFFFF
	return float(st[0]) / 4294967296.0


## Forecast == result (rule 6): over seeded fights the assists are used at random legal moments; the exact forecast of an assist (the assist
## on a copy, then END TURN on a copy of that) equals the real assist followed by the real END TURN.
func test_forecast_equals_result_over_seeded_fights() -> void:
	var r: Array = [0x51a7d3c1]
	var checked: int = 0
	var classes: Array = ["SAPPER", "HACKER", "GUNNER", "FIXER"]
	for n in 40:
		var rid: Array = []
		for x in BenchAssist.RIDERS:
			if _lcg(r) < 0.5:
				rid.append(x)
		var f: TakeoverSession = _fight({"as": _bench(classes, rid, 1 + int(_lcg(r) * 2)), "seed": 20 + n, "arch": ["bunker", "firewall", "gyro", "citadel"][n % 4],
			"hand": ["BREACH", "BREACH", "FORTIFY", "BREACH"], "hp": 6 + int(_lcg(r) * 20)})
		for turn in 4:
			if f.s.outcome != "":
				break
			for k in 3:
				var oid: int = 50 + int(_lcg(r) * 4)
				var tg: Array[int] = TakeoverAssist.targets(f.s, oid)
				if tg.is_empty():
					continue
				var i: int = tg[int(_lcg(r) * tg.size())]
				var fc: Dictionary = TakeoverAssist.forecast(f.s, K, oid, i)
				assert_false(fc.is_empty(), "a legal assist forecasts")
				assert_true(f.assist(oid, i))
				assert_eq(TakeoverDigest.first_diff(TakeoverDigest.of(fc["state"], K), TakeoverDigest.of(f.s, K)), "", "fight %d: the forecast state == the assist's result" % n)
				var end_fc: Dictionary = fc["end"]
				var before: TakeoverState = f.s.copy()
				var again: Dictionary = TakeoverForecast.of(f.s, K)
				assert_eq(TakeoverForecast.board_of(end_fc["state"]), TakeoverForecast.board_of(again["state"]), "fight %d: the END TURN forecast of the assist == the one on the real state" % n)
				assert_eq(TakeoverForecast.replay_trace(before, again["trace"]), TakeoverForecast.board_of(again["state"]))
				checked += 1
				if f.s.outcome != "":
					break
			if f.s.outcome != "":
				break
			var fe: Dictionary = TakeoverForecast.of(f.s, K)
			f.end_turn()
			assert_eq(TakeoverDigest.first_diff(TakeoverDigest.of(fe["state"], K), TakeoverDigest.of(f.s, K)), "", "fight %d turn %d: END TURN forecast == result" % [n, turn])
	assert_gt(checked, 60)
