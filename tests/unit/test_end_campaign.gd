extends GutTest
## The campaign as our end pictures are told it: played by the port's own scripted player at the shipped rules, then compared with the campaign.

const PLACES := "res://content/city/districts.json"
const TIERS3: Array[String] = ["A3", "B3", "C3", "D3", "E3"]


func _places() -> Dictionary:
	var out := {}
	for s: Dictionary in (JSON.parse_string(FileAccess.get_file_as_string(PLACES)) as Dictionary)["sites"]:
		out[int(s["id"])] = {"name": s["name"], "kind": s["kind"], "at": Vector2(s["x"], s["y"])}
	return out


## A campaign of seed 2, played until `stop` says so.
func _play(stop: Callable, lose_boss := 0) -> BCampaignSession:
	var bot := BCampaignBot.new()
	bot.enable()
	bot.lose_boss = lose_boss
	bot.gs = BCampaignSession.new_campaign(2)
	for i in BJumpDriver.MAX_MOVES:
		if stop.call(bot.gs):
			return bot.gs
		var m := bot.next_move("")
		if m == "" or not bool(bot.gs.move(m)["ok"]):
			fail_test("stuck on '%s' at '%s'" % [bot.gs.c.screen, m])
			return bot.gs
	fail_test("never got there")
	return bot.gs


func _over(gs: BCampaignSession) -> bool:
	return gs.c.screen == BCampaignState.SCREEN_END


func _at_their_hq(gs: BCampaignSession) -> bool:
	return gs.c.street != null and gs.c.street.site_id == BCampaignState.HQ


func _names(rows: Array[Dictionary]) -> Array:
	return rows.map(func(r: Dictionary) -> String: return r["name"])


func test_the_five_lengths_are_the_five_sites_of_the_boss() -> void:
	var gs := _play(_at_their_hq)
	var five := EndCampaign.powers(gs)
	assert_eq(five.map(func(p: Dictionary) -> String: return p["site"]), TIERS3)
	assert_eq(five.map(func(p: Dictionary) -> String: return p["site"]), TakeoverContent.shared().boss1_abilities.map(func(a: Dictionary) -> String: return a["site"]),
		"both fights of the port give them out alike")
	for p in five:
		assert_eq(p["out"], String(gs.c.site(p["site"])["state"]) == "claimed", p["site"])
	var out := five.filter(func(p: Dictionary) -> bool: return p["out"])
	assert_gte(out.size(), gs.K.lv("hacksNeeded"), "their gate opens only after so many")
	var site := gs.c.site(out[0]["site"])
	site["state"] = "taken"
	assert_false(EndCampaign.powers(gs)[five.find(out[0])]["out"], "they took it back: it burns again")


func test_the_boss_fight_has_the_powers_that_still_burn() -> void:
	var gs := _play(func(g: BCampaignSession) -> bool: return _at_their_hq(g) and g.ss.fw != null and g.c.street.node(g.c.street.cur).type == StreetNodeState.T_BOSS)
	assert_eq(EndCampaign.powers(gs).filter(func(p: Dictionary) -> bool: return p["out"]).map(func(p: Dictionary) -> String: return p["id"]),
		(gs.ss.fw.state.bz["off"] as Dictionary).keys())


func test_who_put_a_length_out_hangs_on_it() -> void:
	var sent := {}
	var gs := _play(func(g: BCampaignSession) -> bool:
		if g.c.street != null:
			sent[g.c.street.site_id] = g.c.op(g.c.street.op).cs if g.c.op(g.c.street.op) != null else ""
		return _at_their_hq(g))
	var f := EndCampaign.hq(gs, _places())
	for i in 5:
		var p := f.powers[i]
		assert_eq(p["by"], sent[TIERS3[i]] if p["out"] else "", TIERS3[i])
		assert_false(p["seen"], "nobody has been up here yet")
		assert_ne(p["place"], "")
	assert_eq(f.who["name"], sent["HQ"])
	assert_ne(f.who["class_id"], &"")
	assert_eq(f.fallen, [] as Array[Dictionary])
	assert_has(f.ours, CityViewModel.HOME)
	assert_does_not_have(f.ours, CityViewModel.THEIRS)


func test_the_net_catches_the_first_who_loses_up_there() -> void:
	var gs := _play(func(g: BCampaignSession) -> bool: return EndCampaign.at(g) != EndCampaign.At.GOES_ON, 1)
	assert_eq(EndCampaign.at(gs), EndCampaign.At.THROWN_BACK)
	assert_true(gs.c.offer.saved)
	gs = _play(_over, 1)
	assert_eq(EndCampaign.at(gs), EndCampaign.At.WON)
	var f := EndCampaign.hq(gs, _places())
	assert_eq(f.tries, 1)
	assert_eq(f.fallen, [] as Array[Dictionary])
	for p in f.powers:
		assert_eq(p["seen"], p["out"], "no strike is shown for the first time twice")


func test_one_falls_up_there_and_then_our_hq() -> void:
	var gs := _play(_over, 2)
	assert_eq(EndCampaign.at(gs), EndCampaign.At.HQ_FELL)
	var f := EndCampaign.hq(gs, _places())
	assert_eq(_names(f.fallen), Array(gs.c.lost_ops))
	assert_true(f.fallen[0]["lost"])
	assert_ne(f.fallen[0]["class_id"], &"", "the campaign forgets the class, the book does not")
	var d := EndCampaign.file(gs, _places())
	assert_eq([d.won, d.home_now, d.deaths], [false, 0, 1])
	assert_gt(d.raids_lost, 0)
	assert_eq(d.closed_by, "HQ LOST")
	var page := BEndScreen.new()
	page.gs = gs
	assert_false(gs.c.raids.any(func(r: Dictionary) -> bool: return r["purge"]), "the rules know no PURGE any more")
	assert_eq(d.raid_log.map(func(r: Dictionary) -> String: return r["words"]), page.raid_rows().map(func(r: Dictionary) -> String: return String(r["word"]).trim_prefix(BEndScreen.PURGE_PREFIX)))
	assert_eq(d.raid_log.map(func(r: Dictionary) -> int: return r["heat"]), page.raid_rows().map(func(r: Dictionary) -> int: return r["heat"]))
	page.free()
	for o in gs.c.crew:
		var row: Dictionary = d.crew.filter(func(r: Dictionary) -> bool: return r["name"] == o.cs)[0]
		assert_eq(row.get("caught", false), gs.c.station_of(o.id) == BCampaignState.HQ, o.cs)


func test_the_last_one_falls_up_there() -> void:
	var gs := _play(func(g: BCampaignSession) -> bool: return _at_their_hq(g) and g.ss.fw != null and g.c.street.node(g.c.street.cur).type == StreetNodeState.T_BOSS)
	gs.c.safety_net = false
	for o: BOperativeState in gs.c.crew.duplicate():
		if o.id != gs.c.street.op:
			gs.c.crew.erase(o)
	var last := gs.c.crew[0].cs
	assert_true(bool(gs.move(BJumpDriver.DEV_LOSE)["ok"]))
	assert_true(bool(gs.move(BJumpDriver.MOVE_CONTINUE)["ok"]))
	assert_eq(EndCampaign.at(gs), EndCampaign.At.NOBODY_LEFT)
	assert_eq(EndCampaign.file(gs, _places()).closed_by, "no operative left")
	assert_eq(_names(EndCampaign.hq(gs, _places()).crew), [last], "who left before is not among them")


func test_won_names_the_winner_and_everybody() -> void:
	var gs := _play(_over)
	assert_eq(EndCampaign.at(gs), EndCampaign.At.WON)
	var f := EndCampaign.hq(gs, _places())
	assert_eq(f.who["name"], gs.c.op(gs.c.street.op).cs)
	var want := Array(gs.c.lost_ops)
	want.append_array(gs.c.crew.map(func(o: BOperativeState) -> String: return o.cs))
	var got := _names(f.crew)
	want.sort()
	got.sort()
	assert_eq(got, want)
	assert_eq(_names(f.row())[-1], f.who["name"])


func test_the_file_says_what_the_campaign_says() -> void:
	var gs := _play(_over)
	var page := BEndScreen.new()
	page.gs = gs
	for kind: String in ["won", "cell", "hq", "boss"]:
		gs.c.result = "won" if kind == "won" else "lost"
		gs.c.end_kind = kind
		gs.c.hq_hp = 0 if kind == "hq" else gs.c.hq_hp
		assert_eq(EndCampaign.at(gs), EndCampaign.ENDS[kind])
		var d := EndCampaign.file(gs, _places())
		assert_eq(d.won, page.is_won())
		assert_eq(d.home_now, page.hq_integrity())
		var caught := d.crew.filter(func(r: Dictionary) -> bool: return r.get("caught", false)).size()
		assert_eq(d.at_large(), page.crew_alive() - caught)
		assert_eq(d.crew.size(), page.personnel().size())
		for r in d.crew:
			for o in gs.c.crew:
				if o.cs == r["name"]:
					assert_eq([r["class_name"], r["rank"]], [o.cls.capitalize(), o.lv], "%s is what the roster says" % o.cs)
		assert_eq([d.held, d.taken], [page.territory().values().count("CELL"), page.territory().values().count("RETAKEN")])
		assert_eq(d.raids_won + d.raids_lost, page.raid_rows().size())
		assert_eq([d.heat, d.exploits_held], [gs.c.heat, gs.c.hacks.size()])
		assert_eq(d.crew.reduce(func(n: int, r: Dictionary) -> int: return n + r["runs"], 0), gs.streets_started)
	page.free()


func test_a_raid_on_the_city_is_told_as_it_went() -> void:
	var gs := FallenStand.campaign()
	var rules := RaidBCampaign.in_the_city()
	var told := func(left: int, hq: int) -> DossierFacts:
		gs.c.hq_hp = gs.c.hq_max
		var before := rules.stand(gs.c, gs.c.raid_b)
		var after := RaidBAftermath.new()
		after.stand = before.copy()
		after.stand.hq = hq
		after.result = RaidBResult.new()
		after.result.left = left
		after.result.clean = left == 0
		gs.c.raids.clear()
		rules.take(gs, before, after)
		return EndCampaign.file(gs, _places())
	var d: DossierFacts = told.call(0, RaidBCampaign.WHOLE)
	assert_eq([d.raid_log[0]["words"], d.raids_won, d.raids_lost], ["NOTHING FOUND", 1, 0])
	d = told.call(9, RaidBCampaign.WHOLE)
	assert_eq([d.raid_log[0]["words"], d.raids_won, d.raids_lost], ["EVIDENCE FOUND", 0, 1], "our HQ was not hit")
	d = told.call(9, RaidBCampaign.WHOLE / 2)
	assert_eq(d.raid_log[0]["words"], "EVIDENCE FOUND, HQ -%d" % (gs.c.hq_max - gs.c.hq_hp))
	d = told.call(9, 0)
	assert_eq([d.raid_log[0]["words"], d.raids_lost], ["HQ LOST", 1])


func test_a_raid_catches_another_than_the_last_runner() -> void:
	var gs := FallenStand.campaign()
	var ran := gs.c.crew[0]
	var caught := BOperativeState.new()
	caught.id = ran.id + 1
	caught.cs = "Second"
	caught.cls = ran.cls
	gs.c.crew.append(caught)
	gs.crew_book.sweep(gs)
	gs.crew_book._runner = ran.id
	gs.crew_book._place = "A1"
	var rules := RaidBCampaign.in_the_city()
	var before := rules.stand(gs.c, gs.c.raid_b)
	var after := RaidBAftermath.new()
	after.stand = before.copy()
	after.result = RaidBResult.new()
	after.result.left = 9
	after.people = [caught.cs]
	rules.take(gs, before, after)
	gs.crew_book.sweep(gs)
	assert_eq(_names(EndCampaign.lost(gs)), [caught.cs])
	assert_eq(gs.crew_book.person(ran.id)["fate"], BCrewBook.HERE, "nobody lost them")
	assert_eq(EndCampaign.hq(gs, _places()).fallen, [] as Array[Dictionary], "not up at their HQ")
	var d := EndCampaign.file(gs, _places())
	var row: Dictionary = d.crew.filter(func(r: Dictionary) -> bool: return r["name"] == caught.cs)[0]
	assert_eq([row["alive"], row["caught"], row["lost"]], [true, true, false], "they have them: CAPTURED, not DECEASED")
	assert_eq(AuditDossier.fate(row), "CAPTURED", "under the photo and on the sheet")
	assert_eq(AuditDossier.fate(d.crew[0]), "AT LARGE")
	assert_eq(AuditDossier.fate({"alive": false}), "DECEASED")
	assert_eq([d.deaths, d.at_large()], [1, gs.c.crew.size()])


func test_a_saved_campaign_remembers_them() -> void:
	var gs := _play(_over, 2)
	var again: Variant = BCampaignSave.load_save(BCampaignSave.from_text(BCampaignSave.to_text(BCampaignSave.save(gs))))
	assert_true(again is BCampaignSession, str(again))
	if again is BCampaignSession:
		assert_eq((again as BCampaignSession).crew_book.people, gs.crew_book.people)
		assert_eq((again as BCampaignSession).crew_book.won_by, gs.crew_book.won_by)
		assert_eq((again as BCampaignSession).crew_book.tries, gs.crew_book.tries)


func test_somebody_sold_has_left_and_is_not_dead() -> void:
	var gs := _play(func(g: BCampaignSession) -> bool: return g.c.screen == BCampaignState.SCREEN_MAP and g.c.adv.is_empty() and g.c.crew.size() > 1)
	var o := gs.c.crew[0]
	assert_true(bool(gs.move("sell:%d" % o.id)["ok"]))
	assert_eq(gs.crew_book.person(o.id)["fate"], BCrewBook.LEFT)
	assert_does_not_have(_names(EndCampaign.hq(gs, _places()).crew), o.cs)
