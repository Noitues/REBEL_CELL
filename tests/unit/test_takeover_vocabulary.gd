extends GutTest
## Slice S4 part 2: one test per play-phase vocabulary entry S3 left unported (rule 6): the selectors, conditions,
## counts, the hit's nb_sel / live_if and the named ops kill_list, virus_seed_nb, rider_virus, each on a hand-set
## wheel. The golden harness shows them together equal to the prototype; these show each one alone.

var C: TakeoverContent = null
var s: TakeoverState = null


func before_each() -> void:
	C = TakeoverContent.shared()
	TakeoverResolver.register()
	var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/b_golden_fights/inputs.json"))
	var keys: Array = (j["fights"] as Dictionary).keys()
	keys.sort()
	var q := TakeoverFightRequest.from_fixture(j["fights"][keys[0]])
	s = TakeoverSetup.new_fight(TakeoverSetup.fight_config(q, C), q.seed, q.deck, C)
	# a plain wheel: 0..2 yours (NODE, TURRET, NODE), the rest corp NODEs at 5, no statuses, implants or powers
	s.cfg.imps = PackedStringArray()
	s.cfg.pv = ""
	s.rs = {}
	s.cs = {}
	s.powers = {}
	s.marks = {}
	s.charges = []
	s.walls = []
	for i in s.segs.size():
		var g: TakeoverSegmentState = s.segs[i]
		g.owner = TakeoverSegmentState.OWNER_US if i <= 2 else TakeoverSegmentState.OWNER_CORP
		g.type = "TURRET" if i == 1 else "NODE"
		g.hp = 5
		g.virus = 0
		g.st = {}


func _x(target: int = -1, it: int = -1) -> TakeoverOpContext:
	var x := TakeoverOpContext.make(s, C)
	x.ev = TakeoverEvent.for_card()
	x.target = target
	x.it = it
	return x


func _sel(sel: String, x: TakeoverOpContext = null, extra: Dictionary = {}) -> Array:
	var op: Dictionary = {"sel": sel}
	op.merge(extra)
	return TakeoverEffects.select(op, x if x != null else _x())


# ------------------------------------------------------------------------------------------- selectors

func test_selectors_bomb_hit_gun_and_switched_off() -> void:
	s.charges = [{"i": 6, "left": 2, "k": "bomb"}, {"i": 1, "left": 1, "k": "bomb"}, {"i": 7, "left": 1, "k": "lock"}, {"i": 6, "left": 3, "k": "bomb"}]
	assert_eq(_sel("corp_with_bomb"), [6, 6], "corp bombs in charge order, one entry per bomb")
	s.flags["hitT"] = {4: 1, 1: 1}
	assert_eq(_sel("corp_hit_this_turn"), [4], "corp segments hit this turn")
	assert_eq(_sel("corp_next_to_gun"), [3, 11], "next to one of your TURRET / NODE")
	s.scram = [5]
	assert_eq(_sel("corp_switched_off"), [5])
	s.jam = true
	assert_eq(_sel("corp_switched_off").size(), 9, "JAM switches every corp segment off")
	assert_eq(_sel("corp_switched_off", null, {"no_jam": true}), [5], "no_jam: one by one (U_DISABLE)")


func test_selectors_status_list_lost_hp_and_post_neighbors() -> void:
	s.segs[4].st = {"EXPOSED": 1}
	s.segs[6].st = {"CORRODE": 2}
	assert_eq(_sel("corp_with_status", null, {"st": ["CORRODE", "EXPOSED"]}), [4, 6], "st as a list: any of them")
	var y := _x(3)
	TakeoverEffects.run(s, [{"op": "take", "sel": "target"}, {"op": "mark", "sel": "target_corp_nb_post"}], y)
	assert_eq(s.marks.keys(), [4], "read after the take: only the corp neighbor is marked")
	s.segs[2].owner = TakeoverSegmentState.OWNER_CORP
	var x := _x()
	TakeoverEffects.run(s, [{"op": "fire", "sel": "ours_type", "types": ["TURRET"], "snap": true}], x)
	assert_eq(_sel("corp_lost_hp", x), [2], "below the integrity the fire's snapshot kept")


func test_selectors_pointer_now_and_lands() -> void:
	s.jam = false
	s.stall = false
	TakeoverSetup.intent_to(s, s.turn, C)
	s.intent[s.turn - 1] = 0
	s.nudge = 0
	s.rev = false
	s.rot = 0
	var lands: Array = TakeoverRules.pointer_lands(s, C)
	var want: Array = lands.filter(func(i: int) -> bool: return s.segs[i].owner == TakeoverSegmentState.OWNER_CORP)
	assert_eq(_sel("corp_ptr_lands"), want, "pointer order, corp only")
	want.sort()
	assert_eq(_sel("corp_ptr_now"), want, "ascending, corp only")
	assert_false(_sel("corp_ptr_now").has(0), "a pointer on yours is not listed")


# ------------------------------------------------------------------------------------------- conditions and counts

func test_conditions_infected_or_marked_bound_charge_and_debug() -> void:
	assert_false(TakeoverEffects.cond("seg_infected_or_marked", _x(4)))
	s.segs[4].virus = 1
	assert_true(TakeoverEffects.cond("seg_infected_or_marked", _x(4)))
	s.marks = {5: 1}
	assert_true(TakeoverEffects.cond("seg_infected_or_marked", _x(5)))
	assert_true(TakeoverEffects.cond("seg_wall_bound_free", _x(1)), "1|2 is a free boundary of yours")
	s.pw = [1, 0]
	assert_false(TakeoverEffects.cond("seg_wall_bound_free", _x(1)), "both walled")
	assert_false(TakeoverEffects.cond("charge_left_gt1", _x()))
	s.charges = [{"i": 6, "left": 2, "k": "bomb"}]
	assert_true(TakeoverEffects.cond("charge_left_gt1", _x()))
	assert_false(TakeoverEffects.cond("runner_debuffed_or_our_virus", _x()))
	s.rs = {"TRACED": 1}
	assert_true(TakeoverEffects.cond("runner_debuffed_or_our_virus", _x()), "a runner debuff")
	s.rs = {"FOCUS": 3}
	assert_false(TakeoverEffects.cond("runner_debuffed_or_our_virus", _x()), "FOCUS is no debuff")
	s.segs[0].virus = 1
	assert_true(TakeoverEffects.cond("runner_debuffed_or_our_virus", _x()), "virus on yours")


func test_counts_disabled_and_marks_held_and_cap_n() -> void:
	s.scram = [4]
	s.disarm = ["TURRET"]
	s.segs[7].type = "TURRET"
	assert_eq(TakeoverEffects.count({"count": "disabled_n"}, _x()), 2)
	s.marks = {4: 1, 0: 1, 9: 1}
	assert_eq(TakeoverEffects.count({"count": "marks_held_corp"}, _x()), 2, "marks on corp segments only")
	var n: int = TakeoverAmt.value({"count": "disabled_n", "cap_n": 1, "mul": 3}, _x(), C)
	assert_eq(n, 3, "cap_n caps the count before mul")


# ------------------------------------------------------------------------------------------- hit forms

func test_hit_nb_sel_lists_neighbors_before_the_main_hit() -> void:
	s.segs[3].hp = 2
	TakeoverEffects.run(s, [{"op": "hit", "sel": "target", "n": 3, "nb_sel": "target_corp_nb", "nb_n": 2}], _x(4))
	assert_eq(s.segs[4].hp, 2)
	assert_eq(s.segs[5].hp, 3, "the listed corp neighbor takes nb_n")
	assert_true(s.segs[3].is_ours(), "listed before the main hit, taken by its nb_n")


func test_hit_live_if_and_counts_read_once() -> void:
	# GUNLINE: n = your guns (3 at the start), the next-to-gun test live: 3 falls, then 4 is next to it
	s.segs[3].hp = 3
	TakeoverEffects.run(s, [{"op": "hit", "sel": "corp_all", "live_if": {"c": "seg_next_to_gun"}, "n": {"count": "guns_owned"}}], _x())
	assert_true(s.segs[3].is_ours(), "3 taken")
	assert_eq(s.segs[4].hp, 2, "4 is next to the gun taken by the same op; n stays 3")
	assert_eq(s.segs[5].hp, 5, "5 is not next to a gun of yours")
	assert_eq(s.segs[11].hp, 2)


# ------------------------------------------------------------------------------------------- named ops

func test_named_kill_list_takes_or_hits_and_refunds() -> void:
	s.marks = {4: 1, 6: 1, 0: 1}
	s.segs[4].hp = 2
	var plain: TakeoverState = s.copy()
	var px := TakeoverOpContext.make(plain, C)
	px.ev = TakeoverEvent.for_card()
	TakeoverEffects.run(plain, [{"op": "named", "id": "kill_list", "args": {"hp": 3, "dmg": 2, "refund": 0}}], px)
	TakeoverEffects.run(s, [{"op": "named", "id": "kill_list", "args": {"hp": 3, "dmg": 2, "refund": 1}}], _x())
	assert_true(s.segs[4].is_ours(), "at hp or less: taken")
	assert_eq(s.segs[6].hp, 3, "else hit")
	assert_eq(s.en - plain.en, 1, "one refund for the one take (on top of what a take gives anyway)")
	assert_eq(s.marks, {}, "all marks cleared")


func test_named_virus_seed_nb_sets_uninfected_neighbors() -> void:
	s.segs[5].virus = 2
	s.segs[7].virus = 1
	var x := _x()
	TakeoverEffects.run(s, [{"op": "virus", "sel": "corp_infected", "mode": "double"}, {"op": "named", "id": "virus_seed_nb", "args": {"from": "corp_infected_snap", "n": 1}}], x)
	assert_eq([s.segs[4].virus, s.segs[5].virus, s.segs[6].virus, s.segs[7].virus, s.segs[8].virus], [1, 4, 1, 2, 1], "set to n, never added")


func test_named_rider_virus_target_or_every_infected() -> void:
	TakeoverEffects.run(s, [{"op": "named", "id": "rider_virus", "args": {"n": 1}}], _x(4))
	assert_eq(s.segs[4].virus, 1, "a corp target")
	s.segs[8].virus = 2
	TakeoverEffects.run(s, [{"op": "named", "id": "rider_virus", "args": {"n": 1}}], _x())
	assert_eq([s.segs[4].virus, s.segs[8].virus, s.segs[6].virus], [2, 3, 0], "untargeted: each infected corp segment")


func test_snap_nudge_moves_to_the_next_stop_that_arms_a_new_type() -> void:
	s.jam = false
	s.rot = 0
	s.nudge = 0
	TakeoverSetup.intent_to(s, s.turn, C)
	s.intent[s.turn - 1] = 0
	s.segs[5].type = "ICE"
	s.cfg.imps = PackedStringArray(["SNAPNUDGE"])
	var cur: Array = TakeoverResolver.armed_after(s, C, 0)
	var k: int = TakeoverOpNudge.snap_step(s, C, 1)
	var after: Array = TakeoverResolver.armed_after(s, C, k)
	assert_true(after.any(func(t: String) -> bool: return not cur.has(t)), "the stop arms a new type")
	for j in range(1, k):
		assert_true(TakeoverResolver.armed_after(s, C, j).all(func(t: String) -> bool: return cur.has(t)), "no nearer stop does")
	var x := _x()
	x.dir = 1
	TakeoverEffects.run(s, [{"op": "nudge", "n": 1, "snap_ok": true}], x)
	assert_eq(s.nudge, k, "the nudge takes the snap step")
