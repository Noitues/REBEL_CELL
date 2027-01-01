extends GutTest
## The campaign as the city shows it: every site has its place, who can go where is what the rules allow, and what a sign promises is what then happens.

const PLACES := "res://content/city/districts.json"

var _g: BCampaignSession


func before_each() -> void:
	_g = BCampaignSession.new_campaign(2)
	for i in _g.pick_n():
		assert_true(bool(_g.move("op:%s" % _g.c.cand[i].cls)["ok"]))
	assert_true(bool(_g.move("start")["ok"]))


func _now() -> CityCampaign:
	var places := {}
	for s: Dictionary in (JSON.parse_string(FileAccess.get_file_as_string(PLACES)) as Dictionary)["sites"]:
		places[int(s["id"])] = {"name": s["name"], "kind": s["kind"], "at": Vector2(s["x"], s["y"])}
	return CityCampaign.of(_g, places)


## Site `id` won as the street does it at its end.
func _win(id: String) -> void:
	var s := _g.c.site(id)
	_g.heat_add(_g.clear_heat(s))
	_g.claim_site(s, StreetState.new())


func test_every_site_has_a_stretch_of_a_street_of_its_own() -> void:
	var seen := {}
	for s in _g.c.sites:
		var at := CityCampaign.place_of(String(s["id"]))
		assert_ne(at.x, CityViewModel.NOWHERE, String(s["id"]))
		assert_false(seen.has(at), String(s["id"]))
		seen[at] = true
	assert_eq(CityCampaign.place_of("Z9").x, CityViewModel.NOWHERE)


func test_the_first_ring_is_open_and_the_moves_are_the_rules_own() -> void:
	var now := _now()
	var tier1: Array = _g.c.sites.filter(func(s: Dictionary) -> bool: return int(s["tier"]) == 1)
	assert_eq(now.model.places().size(), tier1.size(), "one place for each site beside our HQ")
	assert_eq(now.model.ours, [CityViewModel.HOME] as Array[int])
	assert_false(now.model.open)
	assert_eq(now.model.at_hand().size(), _g.c.crew.size())
	for p in now.model.crew:
		assert_true(p["cls"] in ["SAPPER", "HACKER", "GUNNER", "FIXER"], "the names the photos know")
	var place: int = now.model.places()[0]
	assert_eq(now.why_not(place, 0), {})
	assert_true(bool(_g.move(now.run_move(place, 0))["ok"]))
	assert_eq(String(_g.c.district["site"]), now.runs[place])


func test_heat_and_raid_come_as_they_were_shown() -> void:
	for start: int in [0, _g.K.lv(_g.cr.heat_mark_levers[0]) - 1]:
		_g.c.heat = start
		var now := _now()
		for place in now.model.places():
			before_each()
			_g.c.heat = start
			_win(now.runs[place])
			assert_eq(_g.c.heat, clampi(start + int(now.model.free[place]["heat"]), 0, _g.K.lv("heatMax")), now.runs[place])
			var line: Dictionary = now.model.free[place]["raid"]
			assert_true(line.is_empty() or (line["way"] as PackedVector2Array).is_empty(), "nobody knows by which way yet")
			_g.to_city(false)
			assert_eq(_g.c.screen == BCampaignState.SCREEN_BRIEF, not line.is_empty(), "%s at %d" % [now.runs[place], start])
			if not line.is_empty() and _g.c.screen == BCampaignState.SCREEN_BRIEF:
				var then := _now().model
				assert_eq(int(then.raid["to"]), int(line["to"]), "it goes where the dashes went")
				assert_eq(then.places(), [] as Array[int], "nothing can be taken until it is over")


func test_a_post_is_where_somebody_starts_from() -> void:
	_win("A1")
	var now := _now()
	assert_true(CityCampaign.place_of("A1").x in now.model.ours)
	assert_false(now.runs.values().has("A2"), "nobody stands beside it")
	_g.c.stn_at[_g.c.crew[0].id] = "A1"
	now = _now()
	assert_eq(int(now.model.crew[0]["from"]), CityCampaign.place_of("A1").x)
	assert_eq(now.model.at_hand().size(), _g.c.crew.size(), "who is posted can still be sent")
	var a2 := CityCampaign.place_of("A2").x
	assert_eq(now.runs[a2], "A2")
	assert_eq(now.why_not(a2, 0), {})
	if _g.c.crew.size() > 1:
		assert_false(now.why_not(a2, 1).is_empty(), "from our HQ it is too far")


func test_ground_that_was_lost_comes_before_the_next_of_its_place() -> void:
	for id: String in ["A1", "A2"]:
		_win(id)
	_g.c.stn_at[_g.c.crew[0].id] = "A2"
	var place := CityCampaign.place_of("A2").x
	assert_eq(_now().runs[place], "A3", "the second stretch of the same place")
	assert_true(place in _now().model.ours)
	_g.c.site("A2")["state"] = "taken"
	_g.c.stn_at[_g.c.crew[0].id] = "A1"
	var now := _now()
	assert_eq(now.runs[place], "A2")
	assert_true(place in now.model.gone)
	assert_eq(now.model.scars, [] as Array[int], "it was not the last raid")
	_g.c.raids.append({"sitesLost": ["A2"]})
	assert_eq(_now().model.scars, [place] as Array[int])
	_g.c.raids.append({"sitesLost": []})
	assert_eq(_now().model.scars, [] as Array[int], "the next raid is over")
	_g.c.raids.clear()
	assert_false(place in now.model.ours)


func test_the_place_won_last_is_known_until_one_is_lost() -> void:
	assert_eq(_now().model.fresh, CityViewModel.NOWHERE)
	for id: String in ["A1", "B1"]:
		_win(id)
		assert_eq(_now().model.fresh, CityCampaign.place_of(id).x)
	_g.c.site("A1")["state"] = "taken"
	_g.c.raids.append({"sitesLost": ["A1"]})
	assert_eq(_now().model.fresh, CityViewModel.NOWHERE, "nothing to celebrate")


func test_their_hq_opens_with_the_hacks() -> void:
	for i in _g.K.lv("hacksNeeded"):
		for t in 3:
			_win("ABCDE"[i] + str(t + 1))
	_g.c.stn_at[_g.c.crew[0].id] = "A3"
	var now := _now()
	assert_true(now.model.open)
	assert_eq(now.runs[CityViewModel.THEIRS], BCampaignState.HQ)
	assert_eq(now.model.free[CityViewModel.THEIRS]["gives"], [])


## Four of the five third tier sites have a hack: the one without says what its kind brings, as every other place does.
func test_a_third_tier_place_says_hack_only_where_there_is_one() -> void:
	_g.old_raid_out = true  # as the game plays
	for id: String in ["A1", "A2"]:
		_win(id)
	_g.c.stn_at[_g.c.crew[0].id] = "A2"
	var at := CityCampaign.place_of("A3").x
	_g.c.site("A3")["hack"] = 0
	_g.c.site("A3")["heatObj"] = false
	var site: Dictionary = _now().model.sites[at]
	assert_eq([site["gives"], site["note"]], ["HACK", "%d hacks open their HQ" % _g.K.lv("hacksNeeded")])
	_g.c.hacks.append("any")
	assert_eq(_now().model.sites[at]["note"], "", "known once one is ours")
	_g.c.hacks.clear()
	_g.c.site("A3")["hack"] = null
	site = _now().model.sites[at]
	assert_eq(site["gives"], CityCampaign.BRINGS[site["kind"]][0])
	assert_ne(site["note"], CityCampaign.HACK_SAYS % _g.K.lv("hacksNeeded"))


func test_the_bars_on_their_tower_are_what_the_boss_fight_reads() -> void:
	assert_eq(_now().model.powers, [true, true, true, true, true] as Array[bool])
	for i in 5:
		_g.c.site("ABCDE"[i] + "3")["state"] = "claimed"
		assert_eq(_now().model.powers.count(false), i + 1)
		assert_eq(TakeoverBoss1.held_ids(_g.c.sites, _g.K, BCampaignSession.TIERS).size(), i + 1)
	_g.c.site("C3")["state"] = "taken"
	assert_eq(_now().model.powers.count(true), 1, "lost ground gives it back")


func test_a_raid_that_is_due_stands_there_while_the_runner_is_asked_where_to_stay() -> void:
	_win("A1")
	_g.c.adv = {"op": _g.c.crew[0].id, "site": "A1"}
	_g.heat_add(_g.K.lv(_g.cr.heat_mark_levers[0]))
	var shown := _now().model
	assert_false(shown.raid.is_empty())
	assert_true(bool(shown.raid["waits"]), "it is shown after the answer")
	assert_false(shown.raid_shows())
	assert_eq(shown.places(), [] as Array[int])
	assert_true(bool(_g.move("advance:yes")["ok"]))
	assert_eq(_g.c.screen, BCampaignState.SCREEN_BRIEF)
	assert_eq(int(_now().model.raid["to"]), int(shown.raid["to"]))
	assert_true(_now().model.raid_shows())


func test_reading_changes_nothing() -> void:
	var before := JSON.stringify(_g.digest())
	_now()
	assert_eq(JSON.stringify(_g.digest()), before)


func test_two_posts_reach_different_places_and_each_says_why() -> void:
	var g := _g
	if g.c.crew.size() < 2:
		g.add_op(g.c.crew[0].cls, g.c.crew[0])
	_win("A1")
	g.c.stn_at[g.c.crew[0].id] = "A1"
	var now := _now()
	var far := 0
	for place in now.model.places():
		for i in now.people.size():
			var why := now.why_not(place, i)
			assert_eq(now.model.too_far(i, place) == "", why.is_empty())
			if not why.is_empty():
				far += 1
				var choice := CityViewChoice.new()
				choice.pick(now.model, place)
				assert_false(choice.send(now.model, i), "not sent where the rules refuse")
	assert_gt(far, 0)
	assert_eq(now.model.post_of(0), CityCampaign.place_of("A1").x)


func test_a_third_tier_place_says_which_power_the_boss_loses() -> void:
	for id: String in ["A1", "A2"]:
		_win(id)
	_g.c.stn_at[_g.c.crew[0].id] = "A2"
	var free: Dictionary = _now().model.free
	var at := CityCampaign.place_of("A3").x
	assert_eq(free[at]["gives"], ["place", "level", "boss"] as Array[String])
	assert_eq(CityAnswer.abilities()[free[at]["power"]]["site"], "A3")
	for id: int in free:
		assert_eq("boss" in free[id]["gives"], int(free[id]["tier"]) == 3)
