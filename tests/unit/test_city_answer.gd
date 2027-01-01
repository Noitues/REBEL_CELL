extends GutTest
## What the city tells after a run is what the campaign did: ground, people, the boss, `/root`, a tier, the raid, and nothing twice.

const PLACES := "res://content/city/districts.json"

var _g: BCampaignSession
var _places := {}
var _look := CityNewsLookData.new()


func before_each() -> void:
	_g = BCampaignSession.new_campaign(2)
	for i in _g.pick_n():
		assert_true(bool(_g.move("op:%s" % _g.c.cand[i].cls)["ok"]))
	assert_true(bool(_g.move("start")["ok"]))
	_g.guided_done = true
	for s: Dictionary in (JSON.parse_string(FileAccess.get_file_as_string(PLACES)) as Dictionary)["sites"]:
		_places[int(s["id"])] = {"name": s["name"], "kind": s["kind"], "at": Vector2(s["x"], s["y"])}


## `who` goes to campaign site `id`, by the rules' own move.
func _go(id: String, who: int = 0) -> CityAnswer:
	var o := _g.c.crew[who]
	var out := CityAnswer.leaving(_g, _places, Callable(), id, o.id)
	assert_true(bool(_g.move("site:%s@%d" % [id, o.id])["ok"]), id)
	return out


## The run is won as the street's last room does it, its reward left lying.
func _won(id: String, who: int = 0) -> CityAnswer:
	var out := _go(id, who)
	_g.c.street.done = true
	_g._after_street(StreetSession.OVER_CLEARED)
	_g.move("dev:none")  # the hooks after every move: milestones
	if _g.c.screen == BCampaignState.SCREEN_NRWARD:
		assert_false(out.ready(), "the reward comes before the city")
		assert_true(bool(_g.move("nr:skip")["ok"]))
	assert_true(out.ready())
	return out


func _lost(id: String, net: bool) -> CityAnswer:
	var out := _go(id)
	_g.c.safety_net = net
	_g.ss.street_death(_g.c.op(out.op), {}, null)
	_g._after_street(StreetSession.OVER_DEAD)
	return out


func _kinds(t: CityTurn) -> Array:
	return t.news(_look).map(func(n: CityNewsItem) -> int: return n.kind)


## Site `id` is ours without a run, and nothing of it is left to be asked.
func _take(id: String) -> void:
	_g.claim_site(_g.c.site(id), StreetState.new())


func test_a_won_place_is_told_with_who_took_it_and_the_tier_it_opens() -> void:
	var run := _won("A1")
	var t := run.turn(_places)
	var K := CityNewsItem.Kind
	assert_eq(t.site, CityCampaign.place_of("A1").x)
	assert_false(t.lost)
	assert_eq(String(t.after.crew[t.runner]["sign"]), _g.c.op(run.op).cs.to_upper())
	assert_eq(_kinds(t).slice(0, 2), [K.GROUND, K.PERSON])
	assert_eq(t.after.heat, _g.c.heat)
	assert_eq([t.before.tier, t.after.tier], [1, 2])
	assert_true(t.after.crew[t.runner].get("asked", false), "stay or come back is still to be said")
	assert_eq(_kinds(t).has(K.TIER), t.after.raid.is_empty(), "what is next is told unless they come first")
	assert_eq([t.before.crew[t.runner]["level"], t.after.crew[t.runner]["level"]], [false, true], "a won run gives a level")
	assert_true(_kinds(t).has(K.CHOICE), "the first place of tier 1 brings a sticker for /root")
	assert_eq(CityAnswer.asks(_g, CityViewModel.HOME)[0]["page"], CityAnswer.ROOT)
	assert_eq(CityAnswer.asks(_g, CityViewModel.HOME)[0]["why"], {})


func test_a_sticker_picked_is_no_news_and_waits_no_more() -> void:
	_won("A1")
	assert_true(bool(_g.move("doc:pick:0@0")["ok"]))
	assert_false(CityAnswer.asks(_g, CityViewModel.HOME).any(func(a: Dictionary) -> bool: return a["page"] == CityAnswer.ROOT))
	assert_eq(CityAnswer.city(_g, _places).model.choices, 0)


func test_who_is_lost_stays_in_the_picture_and_who_was_caught_by_the_net_does_not_die() -> void:
	_g.add_op(_g.c.ops[0] if not _g.c.ops.is_empty() else "GUNNER", _g.c.crew[0].copy())
	_g.c.crew.back().cs = "Other"
	var run := _lost("A1", false)
	assert_ne(_g.c.screen, BCampaignState.SCREEN_END)
	var t := run.turn(_places)
	assert_true(t.lost)
	assert_eq(t.site, CityCampaign.place_of("A1").x)
	assert_eq(t.after.crew.size(), t.before.crew.size())
	assert_true(t.after.crew[t.runner]["lost"])
	assert_false(CityNewsItem.Kind.RECRUIT in _kinds(t))
	before_each()
	t = _lost("A1", true).turn(_places)
	assert_false(t.lost)
	assert_true(t.caught)
	assert_false(t.won(), "nothing was taken")
	assert_eq(t.site, CityCampaign.place_of("A1").x, "they come from there")
	assert_eq(_kinds(t).filter(func(k: int) -> bool: return k != CityNewsItem.Kind.HEAT and k != CityNewsItem.Kind.RAID), [])


func test_somebody_sold_at_the_reward_does_not_shift_the_others() -> void:
	var other := _g.c.crew[0].copy()
	other.cs = "Other"
	_g.add_op("GUNNER", other)
	var run := _won("A1", 1)
	_g.c.crew.remove_at(0)
	var t := run.turn(_places)
	assert_eq(t.runner, 0)
	assert_eq([t.before.crew.size(), t.after.crew.size()], [1, 1])
	assert_eq(t.before.crew[0]["sign"], t.after.crew[0]["sign"])


func test_a_third_tier_place_switches_off_the_ability_its_own_fight_reads() -> void:
	_take("C1")
	_take("C2")
	_g.c.stn_at[_g.c.crew[0].id] = "C2"
	var t := _won("C3").turn(_places)
	var gone := t.power_taken()
	assert_eq(CityAnswer.abilities()[gone]["site"], "C3")
	assert_eq(t.after.power_names[gone], "REGROWTH")
	assert_eq(CityViewModel.new().power_names[gone], "MORE", "the others' names stay theirs")
	var held := TakeoverBoss1.held_ids(_g.c.sites, _g.K, BCampaignSession.TIERS)
	for i in t.after.powers.size():
		assert_eq(t.after.powers[i], not held.has(CityAnswer.abilities()[i]["site"]), "as the boss's fight will have it")
	assert_true(t.site in t.before.ours, "the street's first stretch was ours already: its ground is no news")
	assert_true(CityNewsItem.Kind.POWER in _kinds(t))


## A place that is ours stays lit: its next stretch adds nothing dark first (designer: lime for good).
func test_the_second_stretch_of_a_street_leaves_it_ours() -> void:
	_take("A1")
	_take("A2")
	_g.c.stn_at[_g.c.crew[0].id] = "A2"
	assert_eq(CityCampaign.place_of("A3").x, CityCampaign.place_of("A2").x)
	var t := _won("A3").turn(_places)
	assert_true(t.won())
	assert_true(t.site in t.before.ours)
	assert_true(t.site in t.after.ours)


func test_their_hq_opens_with_the_last_hack() -> void:
	for chain in ["A", "B"]:
		for i in 3:
			_take(chain + str(i + 1))
	_take("C1")
	_take("C2")
	_g.c.stn_at[_g.c.crew[0].id] = "C2"
	var t := _won("C3").turn(_places)
	assert_eq([t.before.open, t.after.open], [false, true])
	assert_eq(_kinds(t).has(CityNewsItem.Kind.HQ_OPEN), t.after.raid.is_empty())


## The ring of a raid waits until it is answered where the runner stays (docs/DECISIONS.md, 2027-01-01, later game); what opens stays untold until it is over.
func test_a_raid_that_is_due_is_no_news_before_it_is_answered_where_they_stay_and_goes_where_it_will() -> void:
	for stay in ["yes", "no"]:
		before_each()
		_g.c.heat = _g.K.lv(_g.cr.heat_mark_levers[0]) - 1
		var t := _won("A1").turn(_places)
		assert_false(_g.c.adv.is_empty())
		assert_false(t.after.raid.is_empty())
		assert_false(CityNewsItem.Kind.RAID in _kinds(t))
		assert_false(CityNewsItem.Kind.TIER in _kinds(t))
		assert_true(bool(_g.move("advance:" + stay)["ok"]))
		assert_eq(_g.c.screen, BCampaignState.SCREEN_BRIEF)
		assert_eq(int(CityAnswer.city(_g, _places).model.raid["to"]), int(t.after.raid["to"]), stay)


func test_a_resumed_run_tells_the_same() -> void:
	var run := _go("A1")
	var again := CityAnswer.leaving(_g, _places)
	assert_eq([again.id, again.op], [run.id, run.op])
	_g.c.street.done = true
	_g._after_street(StreetSession.OVER_CLEARED)
	if _g.c.screen == BCampaignState.SCREEN_NRWARD:
		_g.move("nr:skip")
	assert_eq(_kinds(again.turn(_places)), _kinds(run.turn(_places)))


func test_a_level_waits_where_its_owner_stands_and_the_answer_says_when_the_rules_take_it() -> void:
	var o := _g.c.crew[0]
	_g.c.levels = 1
	var ask: Dictionary = CityAnswer.asks(_g, CityViewModel.HOME)[0]
	assert_eq([ask["page"], ask["op"]], [CityAnswer.TALENTS, o.id])
	var took := bool(_g.move("talent:%d@0" % o.id)["ok"])
	assert_eq((ask["why"] as Dictionary).is_empty(), took, "the page offers a pick exactly when the rules take it")
	assert_true(took)
	assert_eq(CityAnswer.asks(_g, CityViewModel.HOME), [] as Array[Dictionary], "given, and none left")
	_g.c.levels = 1
	_take("A1")
	_g.c.stn_at[o.id] = "A1"
	assert_eq(CityAnswer.asks(_g, CityCampaign.place_of("A1").x).size(), 1)
	assert_true(CityAnswer.city(_g, _places).model.crew[0]["level"])


func test_reading_changes_nothing() -> void:
	var run := _won("A1")
	var was := JSON.stringify(_g.digest())
	run.turn(_places)
	CityAnswer.asks(_g, CityViewModel.HOME)
	assert_eq(JSON.stringify(_g.digest()), was)
