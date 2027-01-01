extends GutTest
## The raid that comes next in a campaign (`RaidBNext`) against the browser's answers, and the worker that finds it (`RaidBScout`).

const ANSWERS := "res://tests/fixtures/raid_b/raids_of_campaigns.json"

var check: RaidBNextCheck


func before_all() -> void:
	check = RaidBNextCheck.new()


func after_all() -> void:
	check = null


## A new campaign in the one city, with somebody to defend it.
func _stand(w: RaidBWorld) -> RaidBStand:
	var s := RaidBStand.new()
	s.campaign_seed = 77
	s.held = w.start.duplicate()
	s.crew.append(RaidBPerson.new("NULL", "SAPPER"))
	return s


func _ground() -> RaidBGround:
	return RaidBGround.new(check.next.ground.city, RaidBNextCheck.RULES)


func test_the_same_raid_comes_as_in_the_browser() -> void:
	check.compare(ANSWERS)
	assert_gt(check.asked, 20)
	assert_eq(check.wrong, PackedStringArray())


func test_they_want_a_site_until_it_is_lost_and_then_a_fresh_one() -> void:
	var next := RaidBNext.new(_ground())
	var w := next.ground.the_city()
	var s := _stand(w)
	var first := next.aim(w, s)
	assert_has(s.held, first)
	s.wanted = first
	s.raids = 5
	assert_eq(next.aim(w, s), first, "they do not change their mind")
	s.hit = PackedInt32Array([first])
	s.wanted = RaidBDistrict.CORP_ID
	assert_ne(next.aim(w, s), first, "one they have not come for yet")
	s.held = PackedInt32Array()
	assert_eq(next.aim(w, s), w.home, "nothing is left but our HQ")


func test_asking_changes_nothing() -> void:
	var next := RaidBNext.new(_ground())
	var w := next.ground.the_city()
	var s := _stand(w)
	var near := PackedInt32Array(w.districts.filter(func(d: RaidBDistrict) -> bool: return not s.held.has(d.id) and d.id != w.home and Array(d.next).any(func(i: int) -> bool: return s.held.has(i))).map(func(d: RaidBDistrict) -> int: return d.id))
	var then := next.after_run(w, s, near[0])
	assert_has(then.held, near[0])
	assert_eq(s.held, w.start, "looking ahead is not winning")


func test_a_worker_finds_it_once_and_keeps_it() -> void:
	var ground := _ground()
	var w := ground.the_city()
	var s := _stand(w)
	var scout := RaidBScout.new(ground, w)
	assert_false(scout.ready())
	assert_null(scout.order(), "nothing was asked")
	scout.ask(s, 0, false)
	var found := scout.order()
	assert_true(scout.ready())
	assert_not_null(found)
	var same := RaidBNext.new(ground).order(w, s, 0, false)
	assert_eq([found.seed_number, found.streets.corners, found.streets.lines], [same.seed_number, same.streets.corners, same.streets.lines])
	scout.ask(s.copy(), 0, false)
	assert_same(scout.order(), found, "the same question starts nothing")
	s.extra = 1
	scout.ask(s, 0, false)
	assert_ne(scout.order().seed_number, found.seed_number, "another raid is another answer")


func test_the_scout_sees_every_change_of_the_stand() -> void:
	var ground := _ground()
	var s := _stand(ground.the_city())
	var trap := RaidBTrap.new()
	trap.kind = "FOAM"
	s.standing_traps.append(trap)
	var scout := RaidBScout.new(ground, null)
	var was := scout._plain(s)
	assert_eq(scout._plain(s.copy()), was, "a copy says the same, field by field")
	var changes: Dictionary[String, Callable] = {
		"early": func(q: RaidBStand) -> void: q.early = true,
		"talents": func(q: RaidBStand) -> void: q.talents["NULL"] = PackedStringArray(["ghost"]),
		"standing_blocks": func(q: RaidBStand) -> void: q.standing_blocks.append(4),
		"standing_traps": func(q: RaidBStand) -> void:
			q.standing_traps[0] = q.standing_traps[0].copy()
			q.standing_traps[0].corner = 9,
		"crew": func(q: RaidBStand) -> void: q.crew[0] = RaidBPerson.new("NULL", "GUNNER"),
		"lasting": func(q: RaidBStand) -> void: q.lasting.append({"kind": "DEAD"}),
	}
	for k in changes:
		var then := s.copy()
		changes[k].call(then)
		assert_ne(scout._plain(then), was, k)
	RaidBShop.buy(s, RaidBShop.ROADBLOCK)
	assert_eq(scout._plain(s), was, "what we buy does not make them look for other streets")


func test_the_raid_it_draws_up_can_be_fought() -> void:
	var ground := _ground()
	var w := ground.the_city()
	var s := _stand(w)
	var raid := RaidB.open(RaidBNext.new(ground).order(w, s, 0, false), ground, load(RaidBData.CONFIG_PATH))
	assert_gt(raid.state.units.size(), 0)
	assert_gt(raid.state.evidence, 0)


func test_the_raid_is_given_what_we_have() -> void:
	var next := RaidBNext.new(_ground())
	var w := next.ground.the_city()
	var s := _stand(w)
	var trap := RaidBTrap.new()
	trap.kind = "JAM"
	s.standing_blocks = PackedInt32Array([12])
	s.standing_traps.append(trap)
	s.talents = {"NULL": PackedStringArray(["FOREMAN"])}
	s.early = true
	var o := next.order(w, s, 0, false)
	assert_eq(o.standing_blocks, s.standing_blocks)
	assert_eq(o.standing_traps, s.standing_traps)
	assert_eq(o.talents, s.talents)
	assert_true(o.early)
	var c := s.copy()
	c.standing_traps.clear()
	c.talents.clear()
	assert_eq(s.standing_traps.size() + s.talents.size(), 2, "a copy is its own")


func test_only_our_second_raid_has_less_evidence_than_the_browsers() -> void:
	var ours := RaidBNextCheck.RULES.wave_evidence
	for kind in ours.size():
		if kind == 1:
			assert_lt(ours[kind], RaidBNextCheck.RULES.wave_evidence_before[kind], "the second raid is easier")
		else:
			assert_eq(ours[kind], RaidBNextCheck.RULES.wave_evidence_before[kind], "kind %d" % kind)
