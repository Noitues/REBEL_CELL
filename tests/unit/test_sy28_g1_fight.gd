extends GutTest
## SY28 part 3 (prototype G1b, ENGINE_ORDER AD 1-8, lever wheel2): the runner's talents in the Takeover fight through cfg.g1
## (TakeoverG1), one test per read point group, ported from tools/proto_web/export/g1b_fight_checks.js as A / B tests (the same
## fight with the wheel under test and with none), then forecast == result over seeded fights with random full wheels, and a
## wheel that holds nothing plays exactly like no wheel.

const STARTER: Array[String] = ["BREACH", "BREACH", "BREACH", "FORTIFY", "FORTIFY", "NUDGE", "BREACH", "FORTIFY", "NUDGE", "BREACH",
	"FORTIFY", "BREACH"]

var K: TakeoverContent = null


func before_all() -> void:
	K = TakeoverContent.shared()


func _w(core: String, seg: Array = []) -> Dictionary:
	var w: Dictionary = TalentWheel2.empty()
	w["core"] = core
	for i in seg.size():
		(w["seg"] as Array)[i] = String(seg[i])
	return w


func _deck(extra: Array = []) -> Array[TakeoverCardState]:
	var d: Array[TakeoverCardState] = []
	for i in STARTER.size():
		d.append(TakeoverCardState.make(i + 1, STARTER[i], 0))
	for e in extra:
		d.append(e)
	return d


## A street-shaped fight (page fixture `fight(w, o)`): wheel `w` (null = none) through StreetSession.g1_request; `o` sets the
## wedges (segs: {i: [owner, hp, type]}), the hand (hand / up), the energy, the seed, cfg fields and a final `mod` callable.
func _fight(w: Variant, o: Dictionary = {}) -> TakeoverSession:
	var deck: Array[TakeoverCardState] = o.get("deck", _deck())
	var q := TakeoverFightRequest.new()
	q.node_type = String(o.get("type", "fight"))
	q.row = int(o.get("row", 1))
	q.arch = String(o.get("arch", "bunker"))
	q.classes = PackedStringArray(["SAPPER"])
	q.crew_talents = [PackedStringArray()]
	q.deck = deck
	q.rhp0 = 20
	q.rhp_max = 20
	if w != null:
		var op := BOperativeState.new()
		op.wheel = w
		op.deck = deck
		StreetSession.g1_request(q, op, K)
	var cfg: TakeoverFightConfig = TakeoverSetup.fight_config(q, K)
	var cf: Dictionary = o.get("cfg", {})
	for k in cf:
		cfg.set(k, cf[k])
	var s: TakeoverState = TakeoverSetup.new_fight(cfg, int(o.get("seed", 3)), deck, K)
	if not o.get("keep_en", false):
		s.en = int(o.get("en", 9))
	if not o.get("keep_hand", false):
		var h: Array[TakeoverCardState] = []
		var hand: Array = o.get("hand", [])
		var up: Array = o.get("up", [])
		for i in hand.size():
			h.append(TakeoverCardState.make(900 + i, String(hand[i]), int(up[i]) if i < up.size() else 0))
		s.deck.hand = h
		s.deck.draw = [] as Array[TakeoverCardState]
		s.deck.discard = [] as Array[TakeoverCardState]
	if not o.get("keep_segs", false):
		var sp: Dictionary = o.get("segs", {})
		for i in TakeoverState.N:
			var e: Array = sp.get(i, [TakeoverSegmentState.OWNER_US, 3, "NODE"] if i == 0 else [TakeoverSegmentState.OWNER_CORP, int(o.get("hp", 20)), "NODE"])
			s.segs[i] = TakeoverSegmentState.make(String(e[0]), String(e[2]) if e.size() > 2 else s.segs[i].type, int(e[1]))
	if o.has("mod"):
		(o["mod"] as Callable).call(s)
	return TakeoverSession.make(s, K)


func _ours(ix: Array) -> Dictionary:
	var d: Dictionary = {}
	for i in ix:
		d[i] = [TakeoverSegmentState.OWNER_US, 3, "NODE"]
	return d


## A minus B of `read` after `act` on the same fight with wheel wa and with wb (default none).
func _diff(wa: Variant, o: Dictionary, act: Callable, read: Callable, wb: Variant = null) -> int:
	var a: TakeoverSession = _fight(wa, o)
	var b: TakeoverSession = _fight(wb, o)
	act.call(a)
	act.call(b)
	return int(read.call(a)) - int(read.call(b))


func _hp(i: int) -> Callable:
	return func(f: TakeoverSession) -> int: return f.s.segs[i].hp


func _play(hi: int, seg: int) -> Callable:
	return func(f: TakeoverSession) -> void: f.play(hi, seg)


func _calm(s: TakeoverState) -> void:
	s.cs = {}


func test_new_fight_holster_relay_trigger_patch_rig() -> void:
	for sd in [1, 2, 3, 4, 5]:
		var f: TakeoverSession = _fight(_w("", ["HOLSTER"]), {"keep_hand": true, "keep_en": true, "seed": sd})
		var h: String = String(f.s.cfg.g1["holster"])
		assert_ne(h, "")
		assert_true(f.s.deck.hand.any(func(c: TakeoverCardState) -> bool: return c.k == h), "SECOND HOLSTER: in the opening hand (seed %d)" % sd)
	var a: TakeoverSession = _fight(_w("", ["W_RELAY"]), {"keep_hand": true, "keep_en": true})
	var b: TakeoverSession = _fight(null, {"keep_hand": true, "keep_en": true})
	assert_eq(a.s.deck.hand.size(), b.s.deck.hand.size() + 1, "RELAY draws +1 on turn 1")
	a = _fight(_w("", ["W_TRIGGER"]), {"keep_hand": true, "keep_en": true})
	assert_eq(a.s.en, b.s.en + 1, "TRIGGER: +1 energy on turn 1")
	a = _fight(_w("", ["W_RIG"]), {"keep_hand": true})
	assert_eq(int(a.s.rs.get("PLATING", 0)), int(b.s.rs.get("PLATING", 0)) + 1, "RIG: +1 PLATING at the start")
	assert_eq(_diff(_w("", ["W_PATCH"]), {"hand": ["GUARD"]}, _play(0, 0), func(f: TakeoverSession) -> int: return int(f.s.guard.get(0, 0))), 1,
		"PATCH: the GUARD you place is +1")


func test_can_target_range_finder_and_long_shot() -> void:
	var tg := func(w: Variant, i: int) -> bool:
		var f: TakeoverSession = _fight(w, {"hand": ["BREACH"]})
		return f.can_target(f.s.deck.hand[0], i)
	assert_true(tg.call(_w("RANGEFINDER"), 6) and not tg.call(null, 6), "RANGE FINDER: any corp wedge")
	assert_true(tg.call(_w("HAGGLE", ["CT_RANGEFINDER"]), 2) and not tg.call(_w("HAGGLE", ["CT_RANGEFINDER"]), 3), "CROSS-TRAINED: within 2")
	assert_true(tg.call(_w("CQB", ["SCOPE"]), 2) and not tg.call(_w("CQB", ["SCOPE"]), 3), "LONG SHOT: one wedge further")


func test_cost_overseer_and_chain_runner() -> void:
	var pw: Array = []
	for k in K.cards:
		var d: BCardData = K.cards[k]
		if d.kind == "POWER" and not d.unique and d.cost > 0 and not d.junk:
			pw.append(String(k))
	IdSort.sort_ids(pw)
	var cst := func(w: Variant, n: int) -> int:
		var f: TakeoverSession = _fight(w, {"hand": [pw[0], pw[1]], "en": 20})
		if n > 0:
			f.play(0)
		return f.card_cost(f.s.deck.hand[0])
	assert_eq(cst.call(_w("OVERSEER"), 0), 0, "OVERSEER: the first POWER costs 0")
	assert_eq(cst.call(null, 0), (K.cards[pw[0]] as BCardData).cost)
	assert_eq(cst.call(_w("OVERSEER"), 1), (K.cards[pw[1]] as BCardData).cost, "only the first")
	assert_eq(cst.call(_w("HAGGLE", ["CT_OVERSEER"]), 0), maxi(0, (K.cards[pw[0]] as BCardData).cost - 1), "CROSS-TRAINED: 1 less")
	var o: Dictionary = {"hand": ["BREACH", "BREACH"], "segs": {1: [TakeoverSegmentState.OWNER_CORP, 3, "NODE"]}}
	var a: TakeoverSession = _fight(_w("", ["COMBO"]), o)
	var b: TakeoverSession = _fight(null, o)
	assert_eq(a.card_cost(a.s.deck.hand[1]), 1)
	a.play(0, 1)
	b.play(0, 1)
	assert_true(a.s.segs[1].is_ours())
	assert_eq(a.card_cost(a.s.deck.hand[0]), b.card_cost(b.s.deck.hand[0]) - 1, "CHAIN RUNNER: after a take the next payload costs 1 less")


func test_play_wrecker_static_foreman_resonance() -> void:
	assert_eq(_diff(_w("W_WRECK"), {"hand": ["BREACH"]}, _play(0, 1), _hp(1)), -3, "WRECKER: twice")
	assert_eq(_diff(_w("W_WRECK", ["SHOT"]), {"hand": ["BREACH"]}, _play(0, 1), _hp(1)), -6, "WRECKER EXTRA MAG: three times")
	assert_eq(_diff(_w("W_WRECK"), {"hand": ["BREACH", "BREACH"]}, func(f: TakeoverSession) -> void:
		f.play(0, 1)
		f.play(0, 1), _hp(1)), -3, "WRECKER: only the first payload")
	assert_eq(_diff(_w("HAGGLE", ["CT_W_WRECK"]), {"hand": ["BREACH"]}, _play(0, 1), _hp(1)), 0, "CROSS-TRAINED WRECKER: no change")
	assert_eq(_diff(_w("STATIC"), {"hand": ["SCRAMBLE"]}, _play(0, 3), _hp(3)), -2, "STATIC BURST: a wedge you disable takes 2")
	assert_eq(_diff(_w("STATIC", ["SHOT"]), {"hand": ["SCRAMBLE"]}, _play(0, 3), _hp(3)), -3)
	assert_eq(_diff(_w("STATIC"), {"hand": ["SCRAMBLE"], "segs": {4: [TakeoverSegmentState.OWNER_CORP, 20, "FIREWALL"]}}, _play(0, 3), _hp(3)), -2,
		"STATIC BURST ignores the shield")
	var gd := func(w: Variant, t: int) -> String:
		var f: TakeoverSession = _fight(w, {"hand": ["GUARD"], "segs": _ours([0, 1, 2, 3, 4])})
		f.play(0, t)
		var out: Array = []
		for i in 5:
			out.append(str(int(f.s.guard.get(i, 0))))
		return ",".join(out)
	assert_eq(gd.call(_w("W_FOREMAN"), 2), "0,1,1,1,0", "FOREMAN: both neighbors")
	assert_eq(gd.call(null, 2), "0,0,1,0,0")
	assert_eq(gd.call(_w("W_FOREMAN", ["REACH"]), 2), "1,1,1,1,1", "FOREMAN LONG ARM: reach 2")
	assert_eq(gd.call(_w("HAGGLE", ["CT_W_FOREMAN"]), 2), "0,1,1,1,0", "CROSS-TRAINED: a quarter, at least 1")
	var aoe: Array = []
	for k in K.cards:
		var d: BCardData = K.cards[k]
		if d.ops_tags.has(TakeoverEffects.TAG_AOE) and d.target == "adj" and not d.junk:
			aoe.append(String(k))
	IdSort.sort_ids(aoe)
	var a: TakeoverSession = _fight(_w("", ["RESON"]), {"hand": [aoe[0]], "mod": _calm})
	var b: TakeoverSession = _fight(null, {"hand": [aoe[0]], "mod": _calm})
	a.play(0, 1)
	b.play(0, 1)
	var hit_n: int = 0
	var extra: int = 0
	for i in TakeoverState.N:
		if b.s.segs[i].hp < 20 and b.s.segs[i].owner == TakeoverSegmentState.OWNER_CORP:
			hit_n += 1
		extra += b.s.segs[i].hp - a.s.segs[i].hp
	if hit_n > 1:
		assert_eq(extra, hit_n * mini(3, hit_n - 1), "RESONANCE: +min(3, wedges hit - 1) on each (%s)" % aoe[0])
	else:
		assert_eq(extra, 0)


func test_hit_signatures_and_minors() -> void:
	assert_eq(_diff(_w("CQB"), {"hand": ["BREACH"]}, _play(0, 1), _hp(1)), -2, "CQB +2 next to yours")
	assert_eq(_diff(_w("CQB", ["SHOT"]), {"hand": ["BREACH"]}, _play(0, 1), _hp(1)), -3, "EXTRA MAG +1")
	assert_eq(_diff(_w("CQB", ["SCOPE"]), {"hand": ["BREACH"]}, _play(0, 2), _hp(2), _w("", ["SCOPE"])), 0, "CQB: not two away")
	assert_eq(_diff(_w("CQB", ["SCOPE", "REACH"]), {"hand": ["BREACH"]}, _play(0, 2), _hp(2), _w("", ["SCOPE"])), -2, "LONG ARM: reach 2")
	assert_eq(_diff(_w("W_DEADSHOT", ["CT_CQB"]), {"hand": ["BREACH"]}, _play(0, 1), _hp(1)), -1, "CROSS-TRAINED CQB: half (1)")
	assert_eq(_diff(_w("VETHANDS"), {"hand": ["BREACH"], "up": [2]}, _play(0, 1), _hp(1)), -2, "VETERAN HANDS +1 per upgrade")
	assert_eq(_diff(_w("VETHANDS"), {"hand": ["BREACH"]}, _play(0, 1), _hp(1)), 0)
	var own := func(w: Variant, hp0: int) -> bool:
		var f: TakeoverSession = _fight(w, {"hand": ["BREACH"], "segs": {1: [TakeoverSegmentState.OWNER_CORP, hp0, "NODE"]}})
		f.play(0, 1)
		return f.s.segs[1].is_ours()
	assert_true(own.call(_w("W_DEADSHOT"), 5) and not own.call(null, 5) and not own.call(_w("W_DEADSHOT"), 6), "DEADSHOT: 2 or less takes it")
	assert_true(own.call(_w("W_DEADSHOT", ["SHOT"]), 6), "DEADSHOT EXTRA MAG: 3")
	assert_true(own.call(_w("HAGGLE", ["CT_W_DEADSHOT"]), 4) and not own.call(_w("HAGGLE", ["CT_W_DEADSHOT"]), 5), "CROSS-TRAINED: 1")
	assert_true(own.call(_w("", ["EXEC"]), 5) and not own.call(_w("", ["EXEC"]), 6), "EXECUTIONER: 2")
	assert_true(own.call(_w("W_DEADSHOT", ["EXEC"]), 6) and not own.call(_w("W_DEADSHOT", ["EXEC"]), 7), "both: 3")
	var mk := func(s: TakeoverState) -> void: s.marks = {1: 1, 3: 1, 7: 1}
	var rd := func(f: TakeoverSession) -> int: return f.s.segs[3].hp + f.s.segs[7].hp
	assert_eq(_diff(_w("SWARMTAC"), {"hand": ["BREACH"], "mod": mk}, _play(0, 1), rd), -2, "SWARM TACTICS: 1 to every other MARKED")
	assert_eq(_diff(_w("SWARMTAC", ["SHOT"]), {"hand": ["BREACH"], "mod": mk}, _play(0, 1), rd), -4)
	assert_eq(_diff(_w("SWARMTAC"), {"hand": ["BREACH"], "mod": func(s: TakeoverState) -> void: s.marks = {3: 1, 7: 1}}, _play(0, 1), rd), 0)
	for m in [["STAR", "EXPOSED"], ["W_SPIKE", "WEAKENED"]]:
		var f: TakeoverSession = _fight(_w("CQB", [m[0]]), {"hand": ["BREACH"]})
		f.play(0, 1)
		assert_gt(int(f.s.segs[1].st.get(m[1], 0)), 0, "%s: the signature's hit is %s" % m)
	var t: TakeoverSession = _fight(_w("CQB", ["W_TRACER", "W_ACID"]), {"hand": ["BREACH"]})
	t.play(0, 1)
	assert_true(t.s.marks.has(1) and t.s.segs[1].virus == 1, "TRACER marks, ACID 1 virus")
	t = _fight(_w("W_GHOST", ["STAR"]), {"hand": ["BREACH"]})
	t.play(0, 1)
	assert_eq(int(t.s.segs[1].st.get("EXPOSED", 0)), 0, "a tag minor does nothing under a signature with no hit")
	assert_eq(_diff(_w("", ["PIERCE"]), {"hand": ["BREACH"]}, _play(0, 1), _hp(2)), -1, "OVERPENETRATION: 1 behind")
	assert_eq(_diff(_w("", ["PIERCE"]), {"hand": ["BREACH"]}, _play(0, 1), _hp(11)), 0, "never toward your territory")
	assert_eq(_diff(_w("", ["AP"]), {"hand": ["BREACH"], "segs": {2: [TakeoverSegmentState.OWNER_CORP, 20, "FIREWALL"]}}, _play(0, 1), _hp(1)), -1,
		"AP ROUNDS ignore the FIREWALL shield")
	assert_eq(_diff(_w("", ["DMG"]), {"hand": ["BREACH"], "mod": func(s: TakeoverState) -> void: s.flags["dmgSeg"] = {1: 2}}, _play(0, 1), _hp(1)), -1,
		"HOLLOW POINTS")
	assert_eq(_diff(_w("", ["DMG"]), {"hand": ["BREACH"]}, _play(0, 1), _hp(1)), 0)
	assert_eq(_diff(_w("", ["W_EDGE"]), {"hand": ["BREACH", "BREACH"]}, func(f: TakeoverSession) -> void:
		f.play(0, 1)
		f.play(0, 1), _hp(1)), -1, "EDGE: only the first hit of the turn")
	assert_eq(_diff(_w("", ["W_EDGE", "W_EDGE"]), {"hand": ["BREACH"]}, _play(0, 1), _hp(1)), -2, "EDGE twice stacks")
	assert_eq(_diff(_w("", ["SKEET"]), {"hand": ["BREACH"], "segs": {1: [TakeoverSegmentState.OWNER_CORP, 20, "TURRET"]}}, _play(0, 1), _hp(1)), -2, "SKEET")
	assert_eq(_diff(_w("", ["SKEET"]), {"hand": ["BREACH"], "segs": {1: [TakeoverSegmentState.OWNER_CORP, 20, "ICE"]}}, _play(0, 1), _hp(1)), 0)
	assert_eq(_diff(_w("", ["TANK"]), {"hand": ["BREACH"], "segs": {1: [TakeoverSegmentState.OWNER_CORP, 20, "FIREWALL"]}}, _play(0, 1), _hp(1)), -2, "TANK")


func test_resolve_sandbag_quick_ghost_charges() -> void:
	var gh := func(f: TakeoverSession) -> void:
		f.play(0, 1)
		TakeoverResolver.end_turn(f.s, K)
	var o: Dictionary = {"hand": ["SCRAMBLE"], "cfg": {"counter": 1}, "segs": {0: [TakeoverSegmentState.OWNER_US, 9, "NODE"]}}
	assert_eq(_diff(_w("W_GHOST"), o, gh, _hp(0)), 1, "GHOST: a disabled wedge cannot counterattack")
	assert_eq(_diff(_w("HAGGLE", ["CT_W_GHOST"]), o, gh, _hp(0)), 1, "CROSS-TRAINED GHOST holds the rule")
	var et := func(f: TakeoverSession) -> void: TakeoverResolver.end_turn(f.s, K)
	assert_gt(_diff(_w("", ["W_SANDBAG"]), {"cfg": {"counter": 1}, "mod": _calm, "segs": {0: [TakeoverSegmentState.OWNER_US, 9, "NODE"]}}, et, _hp(0)), 0,
		"SANDBAG: 1 GUARD before END TURN")
	var corp_hp := func(f: TakeoverSession) -> int:
		var n: int = 0
		for g in f.s.segs:
			if g.owner == TakeoverSegmentState.OWNER_CORP:
				n += g.hp
		return n
	var qd := func(s: TakeoverState) -> void:
		s.cs = {}
		s.rot = 3
	assert_lt(_diff(_w("", ["QUICK"]), {"cfg": {"counter": 0}, "mod": qd}, et, corp_hp), 0, "QUICK DRAW: a pointed wedge of yours fires once more")
	var bomb := func(f: TakeoverSession) -> void:
		f.play(0, 5)
		for k in 4:
			if f.s.charges.is_empty():
				break
			TakeoverResolver.end_turn(f.s, K)
	var bo: Dictionary = {"hand": ["TIMEBOMB"], "hp": 40, "cfg": {"counter": 0}, "mod": _calm}
	var nb2 := func(f: TakeoverSession) -> int: return f.s.segs[4].hp + f.s.segs[6].hp
	var base: TakeoverSession = _fight(null, bo)
	bomb.call(base)
	var bd: int = 40 - base.s.segs[5].hp
	assert_gt(bd, 0)
	var h: int = ceili(bd / 2.0)
	assert_eq(_diff(_w("SHRAPNEL"), bo, bomb, nb2), -2 * h, "SHRAPNEL: both neighbors take half")
	assert_eq(_diff(_w("SHRAPNEL", ["SHOT"]), bo, bomb, nb2), -2 * (h + 1), "EXTRA MAG +1 each")
	assert_eq(_diff(_w("HAGGLE", ["CT_SHRAPNEL"]), bo, bomb, nb2), -2 * ceili(bd / 4.0), "CROSS-TRAINED: a quarter")
	assert_eq(_diff(_w("SHRAPNEL", ["REACH"]), bo, bomb, func(f: TakeoverSession) -> int: return f.s.segs[3].hp + f.s.segs[7].hp), -2 * h,
		"LONG ARM: two each side")
	assert_eq(_diff(_w("", ["W_FUSE"]), bo, bomb, _hp(5)), -1, "FUSE: charges +1")


func test_end_turn_override_signal_fortifier() -> void:
	var o: Dictionary = {"hand": ["SCRAMBLE"], "cfg": {"counter": 0}, "mod": _calm}
	assert_eq(_diff(_w("", ["OVERRIDE"]), o, func(f: TakeoverSession) -> void:
		f.play(0, 3)
		TakeoverResolver.end_turn(f.s, K), _hp(3)), -3, "OVERRIDE: a disable that wears off hurts for 3")
	var a: TakeoverSession = _fight(_w("", ["SIGNAL"]), o)
	var b: TakeoverSession = _fight(null, o)
	a.play(0, 3)
	b.play(0, 3)
	TakeoverResolver.end_turn(a.s, K)
	TakeoverResolver.end_turn(b.s, K)
	assert_true(a.s.scram.has(3) and not b.s.scram.has(3), "SIGNAL BOOST: one turn longer")
	TakeoverResolver.end_turn(a.s, K)
	assert_false(a.s.scram.has(3))
	var s2: TakeoverSession = _fight(_w("", ["OVERRIDE", "SIGNAL"]), o)
	var b2: TakeoverSession = _fight(_w("", ["SIGNAL"]), o)
	s2.play(0, 3)
	b2.play(0, 3)
	TakeoverResolver.end_turn(s2.s, K)
	TakeoverResolver.end_turn(b2.s, K)
	assert_eq(s2.s.segs[3].hp, b2.s.segs[3].hp, "OVERRIDE + SIGNAL BOOST: not while carried")
	TakeoverResolver.end_turn(s2.s, K)
	TakeoverResolver.end_turn(b2.s, K)
	assert_eq(s2.s.segs[3].hp - b2.s.segs[3].hp, -3, "it hurts when the carried disable wears off")
	var rd := func(w: Variant) -> int:
		var f: TakeoverSession = _fight(w, {"cfg": {"counter": 0}, "hand": ["GUARD"], "segs": {0: [TakeoverSegmentState.OWNER_US, 5, "NODE"]},
			"mod": _relays})
		f.play(0, 0)
		TakeoverResolver.end_turn(f.s, K)
		return int(f.s.guard.get(0, 0))
	assert_eq(rd.call(_w("", ["FORT"])), 1, "FORTIFIER keeps the beachhead's GUARD")
	assert_eq(rd.call(null), 0)


func _relays(s: TakeoverState) -> void:
	s.cs = {}
	for g in s.segs:
		if g.owner == TakeoverSegmentState.OWNER_CORP:
			g.type = "RELAY"


func test_flip_headhunter_pays_once() -> void:
	var o: Dictionary = {"hand": ["BREACH", "BREACH"], "segs": {1: [TakeoverSegmentState.OWNER_CORP, 3, "NODE"], 11: [TakeoverSegmentState.OWNER_CORP, 3, "NODE"]}}
	var f: TakeoverSession = _fight(_w("", ["HEAD"]), o)
	f.play(0, 1)
	assert_true(f.s.segs[1].is_ours())
	assert_eq(f.s.g1cr, 3, "HEADHUNTER: the first take pays 3")
	f.play(0, 11)
	assert_eq(f.s.g1cr, 3, "only the first")
	assert_eq(_fight(null, o).s.g1cr, 0)


## Forecast == result (CLAUDE.md rule 6): random full wheels (a seeded LCG), random legal payloads, every END TURN forecast on a
## copy equals the real END TURN (the digest, the talent state, GUARD, scrambles) and its trace replays to the end board.
func test_forecast_equals_result_over_seeded_wheels() -> void:
	var sigs: Array = []
	var maj: Array = []
	var mnr: Array = []
	for id in TalentWheel2.cfg().w2_talents:
		match TalentWheel2.kind_of(String(id)):
			"SIGNATURE": sigs.append(String(id))
			"MAJOR": maj.append(String(id))
			"MINOR": mnr.append(String(id))
	for arr in [sigs, maj, mnr]:
		IdSort.sort_ids(arr)
	var cards: Array = []
	for k in K.cards:
		var d: BCardData = K.cards[k]
		if ["common", "uncommon", "rare"].has(d.rarity) and not d.junk:
			cards.append(String(k))
	IdSort.sort_ids(cards)
	var archs: Array = []
	for k in K.wheels:
		if String(k) != "boss":
			archs.append(String(k))
	IdSort.sort_ids(archs)
	var r: Array = [0x9e3779b9]
	var rnd := func() -> float:
		r[0] = (r[0] * 1664525 + 1013904223) & 0xFFFFFFFF
		return float(r[0]) / 4294967296.0
	var pk := func(a: Array) -> Variant: return a[int(floor(float(rnd.call()) * a.size()))]
	var ends: int = 0
	for n in 24:
		var seg: Array = []
		for i in 3:
			seg.append(pk.call(maj))
		for i in 6:
			seg.append(pk.call(mnr))
		var w: Dictionary = _w(String(pk.call(sigs)), seg)
		var extra: Array = []
		for i in 8:
			extra.append(TakeoverCardState.make(700 + i, String(pk.call(cards)), 1 if float(rnd.call()) < 0.4 else 0))
		var f: TakeoverSession = _fight(w, {"deck": _deck(extra), "row": 1 + int(float(rnd.call()) * 4), "arch": String(pk.call(archs)), "seed": 11 + n,
			"keep_hand": true, "keep_en": true, "keep_segs": true})
		assert_false(f.s.cfg.g1.is_empty())
		for turn in 6:
			if f.s.outcome != "":
				break
			for k in 8:
				if f.s.outcome != "" or not _play_random(f, rnd):
					break
			var before: TakeoverState = f.s.copy()
			var fc: Dictionary = TakeoverForecast.of(f.s, K)
			TakeoverResolver.end_turn(f.s, K)
			var t: TakeoverState = fc["state"]
			var got: Dictionary = TakeoverDigest.of(f.s, K)
			var want: Dictionary = TakeoverDigest.of(t, K)
			assert_eq(TakeoverDigest.first_diff(want, got), "", "fight %d turn %d: forecast digest == result" % [n, turn])
			assert_eq([t.g1sx, t.guard, t.scram, t.g1cr, t.g1cd], [f.s.g1sx, f.s.guard, f.s.scram, f.s.g1cr, f.s.g1cd], "fight %d turn %d: talent state" % [n, turn])
			var rb: Dictionary = TakeoverForecast.replay_trace(before, fc["trace"])
			assert_eq(rb, TakeoverForecast.board_of(t), "fight %d turn %d: the trace replays to the end board" % [n, turn])
			ends += 1
	assert_gt(ends, 40)


func _play_random(f: TakeoverSession, rnd: Callable) -> bool:
	var opts: Array = []
	for hi in f.s.deck.hand.size():
		var c: TakeoverCardState = f.s.deck.hand[hi]
		if not f.why_not(c).is_empty():
			continue
		var d: BCardData = K.card(c.k)
		if TakeoverSession.TARGETED.has(d.target):
			for i in TakeoverState.N:
				if f.can_target(c, i):
					opts.append([hi, i, 0])
		elif d.target == TakeoverSession.T_DIR:
			opts.append([hi, -1, 1])
		else:
			opts.append([hi, -1, 0])
	if opts.is_empty():
		return false
	var m: Array = opts[int(floor(float(rnd.call()) * opts.size()))]
	return f.play(int(m[0]), int(m[1]), int(m[2]))


## A wheel that holds nothing gives no cfg.g1: the fight plays exactly like a fight with no wheel (lever wheel2 0 path).
func test_empty_wheel_is_no_wheel() -> void:
	var a: TakeoverSession = _fight(_w(""), {"keep_hand": true, "keep_en": true, "keep_segs": true})
	var b: TakeoverSession = _fight(null, {"keep_hand": true, "keep_en": true, "keep_segs": true})
	assert_true(a.s.cfg.g1.is_empty())
	for t in 3:
		TakeoverResolver.end_turn(a.s, K)
		TakeoverResolver.end_turn(b.s, K)
	assert_eq(TakeoverDigest.first_diff(TakeoverDigest.of(a.s, K), TakeoverDigest.of(b.s, K)), "")


## The street side (page streetCfg / finishFight / rewardDone): cfg.g1 only in a wheel2 campaign (lever 0: none); TILL and the fight's
## HEADHUNTER credits go to the unbanked purse; PACK RAT gives a won normal fight a second payload offer, once.
func test_street_build_till_headhunter_pack_rat() -> void:
	for w2 in [0, 1]:
		var g := BCampaignSession.new_campaign(3)
		var id: String = String(g.c.sites[0]["id"])
		var st: StreetState = StreetGenerator.generate(int(g.c.site(id)["seed"]), 2, StreetGenerator.options(0, false), g.K)
		st.site_id = id
		var op := BOperativeState.new()
		op.id = 901
		op.cs = "T-901"
		op.cls = "SAPPER"
		op.deck = _deck()
		g.c.crew.append(op)
		st.op = op.id
		st.hp = 20
		st.max_hp = 20
		g.c.street = st
		g.c.w2 = w2
		op.wheel = _w("CQB", ["", "", "", "W_TILL", "PACK"])
		g.ss = StreetSession.make(g.c, g.K)
		var n: StreetNodeState = null
		for nd in st.nodes():
			if nd.type == StreetNodeState.T_FIGHT:
				n = nd
				break
		st.cur = n.id
		g.ss.start_fight(n)
		var f: TakeoverState = g.c.fight
		assert_eq(f.cfg.g1.is_empty(), w2 == 0, "cfg.g1 only at wheel2 1 (w2 %d)" % w2)
		for sg in f.segs:
			sg.owner = TakeoverSegmentState.OWNER_US
		f.outcome = "won"
		f.g1cr = 3
		var cr0: int = st.unb_credits
		g.ss.finish_fight()
		var o: StreetOfferState = g.c.offer
		if w2 == 0:
			assert_eq(o.pack_n, -1)
			continue
		assert_eq(st.unb_credits - cr0 - int(g.c.last["credOver"]) - int(g.c.last["credFast"]), 1 + 3, "TILL 1 + the fight's 3")
		assert_eq(o.pack_n, 1, "PACK RAT: a second offer waits")
		var first: PackedStringArray = o.cards.duplicate()
		o.card_taken = true
		o.imp_taken = true
		g.ss._reward_done()
		assert_eq(g.c.offer, o)
		assert_false(o.card_taken, "the second payload offer is open")
		assert_eq(o.pack_n, 0)
		assert_eq(o.cards.size(), first.size())
		assert_eq(o.digest()["packN"], 0)
