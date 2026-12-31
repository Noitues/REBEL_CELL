extends GutTest
## CityNews: what the city tells after a run comes from two states of the rules, in one order, and nothing twice.

const K := CityNewsItem.Kind

var _look: CityNewsLookData


func before_all() -> void:
	_look = load(CityNewsLookData.CONFIG_PATH)


func _before() -> CityShown:
	var s := CityShown.new()
	s.ours = [&"hq", &"yard"]
	s.free = [&"garage", &"mast"]
	s.crew = [&"rook", &"hex"]
	s.heat = 14
	return s


## `_before` after ROOK has taken the garage.
func _won() -> CityShown:
	var s := _before()
	s.ours.append(&"garage")
	s.free = [&"mast", &"dynamo"]
	s.locked[&"rook"] = &"garage"
	s.levels = [&"rook"]
	s.heat = 21
	return s


func _kinds(news: Array[CityNewsItem]) -> Array:
	return news.map(func(n: CityNewsItem) -> int: return n.kind)


func test_a_usual_win_is_won_paid_next() -> void:
	var news := CityNews.between(_before(), _won(), _look)
	assert_eq(_kinds(news), [K.GROUND, K.PERSON, K.HEAT, K.LAMPS])
	assert_eq(news[0].site, &"garage")
	assert_eq([news[1].person, news[1].site, news[1].level], [&"rook", &"garage", true])
	assert_eq([news[2].number, news[2].to], [14, 21])
	assert_eq(news[3].sites, [&"dynamo"] as Array[StringName], "only what was not free before")
	assert_almost_eq(CityNews.seconds(news), 1.89, 0.001, "the board's length")


func test_no_change_no_news() -> void:
	assert_eq(CityNews.between(_won(), _won(), _look).size(), 0)
	assert_eq(CityNews.seconds([] as Array[CityNewsItem]), 0.0)


func test_a_lost_run_is_only_the_price() -> void:
	var now := _before()
	now.crew = [&"hex"]
	now.heat = 21
	assert_eq(_kinds(CityNews.between(_before(), now, _look)), [K.HEAT])


func test_everything_with_a_raid_keeps_the_order_and_the_budget() -> void:
	var now := _won()
	now.powers_lost = [2]
	now.choices = 1
	now.crew.append(&"onyx")
	now.tier = 2
	now.hq_open = true
	now.raid_due = true
	var news := CityNews.between(_before(), now, _look)
	assert_eq(_kinds(news), [K.GROUND, K.PERSON, K.POWER, K.CHOICE, K.RECRUIT, K.HEAT, K.RAID], "nothing that is next, the raid last")
	assert_lt(CityNews.seconds(news), 4.0)
	for i in range(1, news.size()):
		assert_almost_eq(news[i].at - news[i - 1].end(), _look.gap, 0.0001, "one thing at a time")


func test_what_a_raid_held_back_is_told_when_it_is_over_and_only_once() -> void:
	var raid := _won()
	raid.tier = 2
	raid.raid_due = true
	var shown := CityNews.shown_after(_before(), raid)
	assert_eq(CityNews.between(shown, raid, _look).size(), 0, "a look in between tells nothing again")
	var over := raid.copy()
	over.raid_due = false
	var news := CityNews.between(shown, over, _look)
	assert_eq(_kinds(news), [K.TIER])
	assert_eq(news[0].sites, [&"dynamo"] as Array[StringName])
	assert_eq(CityNews.between(CityNews.shown_after(shown, over), over, _look).size(), 0)


func test_their_hq_is_told_instead_of_its_tier() -> void:
	var now := _before()
	now.tier = 3
	now.hq_open = true
	assert_eq(_kinds(CityNews.between(_before(), now, _look)), [K.HQ_OPEN])


func test_a_new_rest_takes_its_time_before_the_lamps() -> void:
	var still := CityNews.seconds(CityNews.between(_before(), _won(), _look))
	assert_almost_eq(CityNews.seconds(CityNews.between(_before(), _won(), _look, true)), still + _look.rest, 0.001)


func test_the_shown_state_survives_the_saved_game() -> void:
	var now := _won()
	now.powers_lost = [1, 4]
	now.choices = 2
	now.raid_due = true
	var back := CityShown.from_dict(JSON.parse_string(JSON.stringify(now.to_dict())))
	assert_eq(back.to_dict(), now.to_dict())
	assert_eq(CityNews.between(back, now, _look).size(), 0)


func test_the_states_are_not_changed() -> void:
	var a := _before()
	var b := _won()
	var was := [a.to_dict(), b.to_dict()]
	CityNews.between(a, b, _look)
	CityNews.shown_after(a, b)
	assert_eq([a.to_dict(), b.to_dict()], was)


func test_a_press_ends_the_telling_a_panel_holds_it_and_reduce_motion_skips_it() -> void:
	var run := CityNewsRun.new(CityNews.between(_before(), _won(), _look))
	assert_eq(run.share(run.news[0]), 0.0)
	run.tick(run.news[0].end())
	assert_almost_eq(run.share(run.news[0]), 1.0, 0.0001)
	assert_lt(run.into(run.news[1]), 0.0, "the second has not begun")
	run.held = true
	run.tick(5.0)
	assert_almost_eq(run.time, run.news[0].end(), 0.0001, "nothing passes under a panel")
	assert_false(run.over())
	run.end()
	assert_true(run.over())
	assert_eq(run.share(run.news[-1]), 1.0, "all told")
	assert_true(CityNewsRun.new(run.news, true).over(), "reduce motion: the end at once")
	assert_true(CityNewsRun.new([] as Array[CityNewsItem]).over(), "nothing changed: nothing to wait for")


func test_a_tier_that_brings_no_place_in_reach_is_told_at_once() -> void:
	var now := _before().copy()
	now.tier += 1
	var alone := CityNews.between(_before(), now, _look)
	assert_eq(_kinds(alone), [K.TIER])
	assert_eq(alone[0].seconds, _look.tier_alone)
	now.free.append(&"new")
	assert_eq(CityNews.between(_before(), now, _look)[0].seconds, _look.tier)
