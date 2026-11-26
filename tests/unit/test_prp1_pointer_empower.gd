extends GutTest
## PRP1 (CB22, designer 2026-11-24 1B): a pointed segment of yours resolves its EMPOWERED action (default = the normal
## action doubled: damage, heal, draw, energy amounts and status stacks x BPointerConfigData.empower_mult); an unpointed
## one its normal action. A protocol may define its own `empowered` ops. Preview == result (the forecast is the real END
## TURN on a copy), a seeded replay matches, the prototype goldens (proto_replay) keep the old one-fire rule.

const INPUTS := "res://tests/fixtures/b_golden_fights/inputs.json"

var C: TakeoverContent = null
var rows: Dictionary = {}
var keys: Array = []


func before_all() -> void:
	C = TakeoverContent.shared()
	rows = (JSON.parse_string(FileAccess.get_file_as_string(INPUTS)) as Dictionary)["fights"]
	keys = rows.keys()
	keys.sort()


func _fight(f: String) -> TakeoverState:
	var q := TakeoverFightRequest.from_fixture(rows[f])
	TakeoverResolver.register()
	return TakeoverSetup.new_fight(TakeoverSetup.fight_config(q, C), q.seed, q.deck, C)


## A quiet fight: JAM on (no spin, no corp protocol), nothing but segment 1 yours (type `t`, pointer 0 lands on it after
## `rot`), every other segment a corp NODE at 50 so no hit kills or flips.
func _quiet(t: String) -> TakeoverState:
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
		g.owner = TakeoverSegmentState.OWNER_US if i == 1 else TakeoverSegmentState.OWNER_CORP
		g.type = t if i == 1 else "NODE"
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


func _end(s: TakeoverState, mult: int) -> TakeoverState:
	var t: TakeoverState = s.copy()
	t.cfg.pointer_mult = mult
	TakeoverResolver.end_turn(t, C)
	return t


func test_the_shipped_multiplier_is_two_and_the_goldens_keep_one() -> void:
	var q := TakeoverFightRequest.from_fixture(rows[keys[0]])
	assert_eq(TakeoverSetup.fight_config(q, C).pointer_mult, BPointerConfigData.shipped().empower_mult, "the game plays the shipped multiplier")
	assert_eq(BPointerConfigData.shipped().empower_mult, 2, "default empowered = doubled")
	TakeoverFightConfig.proto_replay = true
	var m: int = TakeoverSetup.fight_config(q, C).pointer_mult
	TakeoverFightConfig.proto_replay = false
	assert_eq(m, 1, "proto_replay keeps the old rule")


## Worked example 1: a pointed TURRET deals its 2 (turretDmg) to each corp neighbor; empowered it deals 4.
func test_a_pointed_turret_deals_double_damage() -> void:
	var s := _quiet("TURRET")
	var base: TakeoverState = _end(s, 1)
	var emp: TakeoverState = _end(s, 2)
	var d1: int = _corp_hp(s) - _corp_hp(base)
	var d2: int = _corp_hp(s) - _corp_hp(emp)
	assert_gt(d1, 0, "the normal fire hits")
	assert_eq(d2, 2 * d1, "the empowered fire is the normal one doubled")
	assert_true(emp.segs[1].is_ours() and base.segs[1].is_ours())


## An unpointed segment of yours does not act (and nothing empowers it).
func test_an_unpointed_segment_does_not_fire() -> void:
	var s := _quiet("TURRET")
	s.rot = 0
	var emp: TakeoverState = _end(s, 2)
	assert_eq(_corp_hp(emp), _corp_hp(s), "no pointer on it: no fire")


## Worked example 2: a pointed CACHE queues 2 draws for next turn normally and 4 empowered (END TURN, before the next
## turn's draw).
func test_a_pointed_cache_draws_double() -> void:
	var s := _quiet("CACHE")
	var a: TakeoverState = s.copy()
	a.cfg.pointer_mult = 1
	TakeoverResolver.resolve(a, C)
	var b: TakeoverState = s.copy()
	b.cfg.pointer_mult = 2
	TakeoverResolver.resolve(b, C)
	assert_eq(a.bonus_d - s.bonus_d, 2, "CACHE draws 2")
	assert_eq(b.bonus_d - s.bonus_d, 4, "empowered CACHE draws 4")


## The pointed segment's fire runs its empowered ops when its protocol has them, instead of the doubled normal fire.
func test_a_protocol_may_define_its_own_empowered_action() -> void:
	var s := _quiet("TURRET")
	var base: TakeoverState = _end(s, 2)
	var own := TakeoverContent.new()
	own.load_all()
	var p: BProtocolData = (own.protocols["TURRET"] as BProtocolData).duplicate(true)
	p.ops["empowered"] = [{"op": "hit", "n": 7, "sel": "self_foe_reach", "src": "plain"}]
	own.protocols["TURRET"] = p
	var t: TakeoverState = s.copy()
	t.cfg.pointer_mult = 2
	TakeoverResolver.end_turn(t, own)
	var per_hit: int = (_corp_hp(s) - _corp_hp(t))
	var normal2: int = _corp_hp(s) - _corp_hp(base)
	assert_ne(per_hit, normal2, "the override replaced the doubled fire")
	assert_eq(per_hit % 7, 0, "the override's own amount (7) per neighbor")


## The golden of the rule: the first fixture fight, three END TURNs with no card played, under the shipped (empowered) rule.
const GOLDEN_MD5 := "82e3760e5375ae001a3f7ff8b3102c84"


func test_golden_three_empty_end_turns() -> void:
	var s: TakeoverState = _fight(String(keys[0]))
	for k in 3:
		if s.outcome != "":
			break
		TakeoverResolver.end_turn(s, C)
	assert_eq(JSON.stringify(TakeoverDigest.of(s, C)).md5_text(), GOLDEN_MD5, "golden digest of the empowered rule")


## The no-LLM campaign bot still plays under the empowered rule: fights finish, the campaign moves on (it is not required to win).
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


## Preview == result and a seeded replay matches, with the empowered rule on every fight of the fixtures.
func test_forecast_equals_result_and_replays_match() -> void:
	var fired: int = 0
	for f in keys:
		var s: TakeoverState = _fight(String(f))
		var fc: Dictionary = TakeoverForecast.of(s, C)
		var a: TakeoverState = s.copy()
		var ev: TakeoverEvent = TakeoverResolver.end_turn(a, C)
		var b: TakeoverState = s.copy()
		TakeoverResolver.end_turn(b, C)
		assert_eq(TakeoverDigest.of(fc["state"], C), TakeoverDigest.of(a, C), "%s: forecast == END TURN" % f)
		assert_eq(TakeoverDigest.of(a, C), TakeoverDigest.of(b, C), "%s: a seeded replay matches" % f)
		fired += ev.empowered.size()
	assert_gt(fired, 0, "some fixture fight fires an empowered segment")
