extends GutTest
## A won netrun gives a level, the player says whom: looking is free and always the same, a refused pick takes nothing, a raid is never interrupted.

var _g: BCampaignSession


func before_each() -> void:
	_g = BCampaignSession.new_campaign(2)
	for i in _g.pick_n():
		_g.move("op:%s" % _g.c.cand[i].cls)
	assert_true(bool(_g.move("start")["ok"]))
	_g.guided_done = true


func _run(id: String, over: String) -> void:
	var o := _g.c.crew[0]
	assert_true(bool(_g.move("site:%s@%d" % [id, o.id])["ok"]), id)
	if over == StreetSession.OVER_CLEARED:
		_g.c.street.done = true
	else:
		_g.c.safety_net = true
		_g.ss.street_death(o, {}, null)
	_g._after_street(over)
	if _g.c.screen == BCampaignState.SCREEN_NRWARD:
		assert_eq(_g.c.levels, BLevelsConfigData.shipped().levels_won)
		assert_true(bool(_g.move("nr:skip")["ok"]))


## Entry 0 of what they are offered, on the first free cells; on a full wheel over the first ones.
func _give(op: BOperativeState) -> Dictionary:
	var full := TalentWheel2.placement(op.wheel, "").is_empty()
	return _g.move("talent:%d@0%s" % [op.id, "@034" if full else ""])


func test_only_a_won_run_gives_a_level() -> void:
	_run("A1", StreetSession.OVER_DEAD)
	assert_eq(_g.c.levels, 0)
	before_each()
	_run("A1", StreetSession.OVER_CLEARED)
	assert_eq(_g.c.levels, 1)


func test_the_player_gives_it_to_whom_they_like_and_it_is_gone() -> void:
	_run("A1", StreetSession.OVER_CLEARED)
	var o := _g.c.crew.back() as BOperativeState
	var key := String(_g.levels.offer(o.id)[1]["k"])
	assert_true(bool(_g.move("talent:%d@1" % o.id)["ok"]))
	assert_eq([o.lv, _g.c.levels, (o.wheel["seg"] as Array).has(key), o.offers], [2, 0, true, []])
	assert_eq(_g.move("talent:%d@0" % o.id).get("rule"), "none_to_give")


func test_looking_is_free_and_always_the_same() -> void:
	_g.c.levels = 1
	var o := _g.c.crew[0]
	var rng := [_g.c.rng.get_state(), _g.c.orng.get_state()]
	o.wheel = {}  # as somebody has it who never needed one
	var was := JSON.stringify(_g.digest())
	var first := _g.levels.offer(o.id)
	assert_eq(first.size(), 3)
	assert_eq(_g.levels.offer(o.id), first)
	assert_eq(JSON.stringify(_g.digest()), was)
	assert_eq([_g.c.rng.get_state(), _g.c.orng.get_state()], rng)
	assert_eq(o.wheel, {})


func test_a_refused_pick_takes_nothing() -> void:
	_g.c.levels = 1
	var o := _g.c.crew[0]
	for m in ["talent:%d@0@000", "talent:%d@9", "talent:%d@skip", "talent:%d"]:
		assert_false(bool(_g.move(m % o.id)["ok"]), m)
	assert_eq([o.lv, _g.c.levels, o.offers], [1, 1, []])
	assert_false(bool(_g.move("talent:999@0")["ok"]))


func test_five_is_the_highest_and_every_level_up_to_it_has_an_offer() -> void:
	_g.c.levels = 9
	var o := _g.c.crew[0]
	for lv in range(2, _g.levels.cfg.level_max + 1):
		assert_true(bool(_give(o)["ok"]), "level %d" % lv)
		assert_eq(o.lv, lv)
	assert_eq(_g.c.levels, 5)
	assert_eq(_g.levels.why(o.id).get("rule"), "highest")


func test_at_the_briefing_yes_while_a_raid_runs_no() -> void:
	_g.c.levels = 2
	var o := _g.c.crew[0]
	_g.c.screen = BCampaignState.SCREEN_RAID
	assert_eq(_g.levels.why(o.id).get("why"), BCampaignSession.WHY_SCREEN)
	_g.c.screen = BCampaignState.SCREEN_BRIEF
	assert_true(bool(_g.move("talent:%d@0" % o.id)["ok"]))


func test_a_replay_gives_the_same_levels() -> void:
	var o := _g.c.crew[0]
	_run("A1", StreetSession.OVER_CLEARED)
	_give(o)
	var one := JSON.stringify(_g.digest())
	before_each()
	o = _g.c.crew[0]
	_run("A1", StreetSession.OVER_CLEARED)
	_give(o)
	assert_eq(JSON.stringify(_g.digest()), one)
