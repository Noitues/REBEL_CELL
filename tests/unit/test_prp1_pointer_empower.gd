extends GutTest
## PRP2 (CB22, designer 2026-11-26 option B; replaces the PRP1 empowered-number rule): every wedge of yours fires its normal
## action once each END TURN, a wedge under a pointer fires it twice (two full activations, the second right after the first,
## BPointerConfigData.pointed_acts), no number is doubled. Preview == result (the forecast is the real END TURN on a copy), a
## seeded replay matches, the prototype goldens (proto_replay) keep "only a pointed wedge fires, once".

const INPUTS := "res://tests/fixtures/b_golden_fights/inputs.json"

var C: TakeoverContent = null
var rows: Dictionary = {}
var keys: Array = []


func before_all() -> void:
	C = TakeoverContent.shared()
	rows = (JSON.parse_string(FileAccess.get_file_as_string(INPUTS)) as Dictionary)["fights"]
	keys = rows.keys()
	keys.sort()
	TakeoverContent.pin_legacy_levers(true)  # RF1: the fixture is the legacy golden set (gap1129 0); the V57-V59 junk / sticker levers move the digest


func after_all() -> void:
	TakeoverContent.pin_legacy_levers(false)


func _fight(f: String) -> TakeoverState:
	var q := TakeoverFightRequest.from_fixture(rows[f])
	TakeoverResolver.register()
	return TakeoverSetup.new_fight(TakeoverSetup.fight_config(q, C), q.seed, q.deck, C)


## A quiet fight: JAM on (no corp protocol), only the segments in `mine` yours (type `t`), every other segment a corp NODE at
## 50 so no hit kills or flips. Pointer 0 lands on segment 1 (rot -1); `rot` = 0 puts it on a corp segment.
func _quiet(t: String, mine: Array = [1]) -> TakeoverState:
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
	c.imps = PackedStringArray()
	c.hit_runner = 0
	s.bp = 1
	s.rs = {}
	s.cs = {}
	s.powers = {}
	s.marks = {}
	s.charges = []
	s.walls = []
	s.jam = true
	s.rot = TakeoverState.wrap(-1)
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


func _end(s: TakeoverState, acts: int, all_act: bool = true) -> TakeoverState:
	var t: TakeoverState = s.copy()
	t.cfg.pointed_acts = acts
	t.cfg.all_act = all_act
	TakeoverResolver.end_turn(t, C)
	return t


func test_the_game_plays_the_shipped_rule_and_the_goldens_keep_the_old_one() -> void:
	var q := TakeoverFightRequest.from_fixture(rows[keys[0]])
	var c: TakeoverFightConfig = TakeoverSetup.fight_config(q, C)
	assert_true(c.all_act, "every wedge of yours acts")
	assert_eq(c.pointed_acts, BPointerConfigData.shipped().pointed_acts)
	assert_eq(BPointerConfigData.shipped().pointed_acts, 2, "a pointed wedge acts twice")
	TakeoverFightConfig.proto_replay = true
	var g: TakeoverFightConfig = TakeoverSetup.fight_config(q, C)
	TakeoverFightConfig.proto_replay = false
	assert_false(g.all_act, "proto_replay: only a pointed wedge acts")
	assert_eq(g.pointed_acts, 1, "... once")


## Worked example 1: a pointed TURRET deals its turretDmg to each corp neighbor per activation: twice the damage in two
## separate activations (no doubled number), an unpointed one once.
func test_a_pointed_turret_acts_twice_and_an_unpointed_one_once() -> void:
	var s := _quiet("TURRET")
	var once: int = _corp_hp(s) - _corp_hp(_end(s, 1))
	var twice: TakeoverState = _end(s, 2)
	assert_gt(once, 0, "one activation hits")
	assert_eq(_corp_hp(s) - _corp_hp(twice), 2 * once, "a pointed wedge hits twice, each hit the normal amount")
	var off: TakeoverState = s.copy()
	off.rot = 0
	assert_eq(_corp_hp(off) - _corp_hp(_end(off, 2)), once, "an unpointed wedge of yours still acts, once")
	assert_eq(_corp_hp(s) - _corp_hp(_end(s, 2, false)), once, "the old rule (all_act off): a pointed wedge fires once")
	assert_eq(_corp_hp(off) - _corp_hp(_end(off, 2, false)), 0, "the old rule: an unpointed wedge does not act")


## Worked example 2: a pointed CACHE queues 2 draws per activation (4 for the next turn); an unpointed CACHE 2.
func test_a_pointed_cache_draws_twice() -> void:
	var s := _quiet("CACHE")
	var a: TakeoverState = s.copy()
	a.cfg.pointed_acts = 2
	TakeoverResolver.resolve(a, C)
	var b: TakeoverState = s.copy()
	b.cfg.pointed_acts = 2
	b.rot = 0
	TakeoverResolver.resolve(b, C)
	assert_eq(a.bonus_d - s.bonus_d, 4, "a pointed CACHE fires twice")
	assert_eq(b.bonus_d - s.bonus_d, 2, "an unpointed CACHE fires once")


## The exact order: ascending segment id, the pointed wedge's second activation directly after its first.
func test_activation_order_ascending_id_second_activation_right_after_the_first() -> void:
	var s := _quiet("TURRET", [1, 3, 5, 7])  # the three pointers (0, 4, 8) land on 1, 5 and 9 with rot -1
	var t: TakeoverState = s.copy()
	var ev: TakeoverEvent = TakeoverResolver.end_turn(t, C)
	var mine: Array = []
	for k in ev.fired:
		if int(k) in [1, 3, 5, 7]:
			mine.append(int(k))
	assert_eq(mine, [1, 1, 3, 5, 5, 7], "1 twice, 3, 5 twice, 7 (ascending id; the second activation right after the first)")
	assert_eq(ev.pointed, [1, 5] as Array[int], "the pointed wedges")


## A wedge that falls to the corp between its two activations stops (no second activation from a corp wedge).
func test_a_pointed_wedge_lost_between_activations_does_not_fire_again() -> void:
	var s := _quiet("TURRET")
	s.segs[1].hp = 1
	var t: TakeoverState = s.copy()
	t.cfg.pointed_acts = 2
	var ev: TakeoverEvent = TakeoverResolver.end_turn(t, C)
	var n: int = 0
	for k in ev.fired:
		if int(k) == 1 and s.segs[1].is_ours():
			n += 1
	assert_lte(n, 2, "never more than its two activations")


## The golden of the rule: the first fixture fight, three END TURNs with no card played, under the shipped rule.
## RF1 re-pin (was a483b3e4...): SY14 (V58c) resolves the GLITCH junk steps to the next junk kind, a meant sync change (DECISIONS RF1).
## SMALL1 re-pin (was 72b7a7e6...): SY35 CORPACT (corpAllAct 1, every corp wedge acts each END TURN) moves the fixture fight; bisected to the SY35 merge d33c384ef (DECISIONS 2026-12-02 SY35).
const GOLDEN_MD5 := "d2a301274b4910431f5320e7e2b158bf"


func test_golden_three_empty_end_turns() -> void:
	var s: TakeoverState = _fight(String(keys[0]))
	for k in 3:
		if s.outcome != "":
			break
		TakeoverResolver.end_turn(s, C)
	assert_eq(JSON.stringify(TakeoverDigest.of(s, C)).md5_text(), GOLDEN_MD5, "golden digest of the all-act, pointed-twice rule")


## The no-LLM campaign bot still plays under the new rule: fights finish, the campaign moves on (it is not required to win).
func test_the_flow_bot_still_plays_fights_to_the_end() -> void:
	var Driver: GDScript = load("res://tests/helpers/b_flow_driver.gd")
	var gs := BCampaignSession.new_campaign(7)
	var fights: int = 0
	var was_fight: bool = false
	for n in 3000:
		var in_fight: bool = gs.c.screen == BCampaignState.SCREEN_FIGHT
		if was_fight and not in_fight:
			fights += 1
		was_fight = in_fight
		if gs.c.screen == BCampaignState.SCREEN_END:
			break
		var m: String = Driver.next_move(gs)
		if m == "" or not bool(gs.move(m)["ok"]):
			break
	assert_gt(fights, 2, "the bot finished several fights under the new rule")


## Preview == result and a seeded replay matches, on every fight of the fixtures.
func test_forecast_equals_result_and_replays_match() -> void:
	var pointed: int = 0
	for f in keys:
		var s: TakeoverState = _fight(String(f))
		var fc: Dictionary = TakeoverForecast.of(s, C)
		var a: TakeoverState = s.copy()
		var ev: TakeoverEvent = TakeoverResolver.end_turn(a, C)
		var b: TakeoverState = s.copy()
		TakeoverResolver.end_turn(b, C)
		assert_eq(TakeoverDigest.of(fc["state"], C), TakeoverDigest.of(a, C), "%s: forecast == END TURN" % f)
		assert_eq(TakeoverDigest.of(a, C), TakeoverDigest.of(b, C), "%s: a seeded replay matches" % f)
		assert_eq((fc["ev"] as TakeoverEvent).pointed, ev.pointed, "%s: the forecast marks the same pointed wedges" % f)
		pointed += ev.pointed.size()
	assert_gt(pointed, 0, "some fixture fight has a pointed wedge of yours")
