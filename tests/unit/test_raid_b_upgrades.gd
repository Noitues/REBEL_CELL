extends GutTest
## How upgrades are won (`RaidBUpgrades`), against whole campaigns of the browser (`tools/raid_b/upgrades_fixture.js`), and how a campaign of the game
## does it (`RaidBGains`): what pays one, the choice as a move, the save, and an old save that knows nothing of it.

const ANSWERS := "res://tests/fixtures/raid_b/upgrades_won.json"
const DATA := preload("res://content/config/raid_b_after.tres")
const RULES := preload("res://content/config/raid_b.tres")


func test_upgrades_are_offered_and_taken_as_in_the_browser() -> void:
	var file: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ANSWERS))
	assert_eq(Array(DATA.upgrades), (file["powers"] as Array).map(func(q: Dictionary) -> String: return q["id"]))
	for q: Dictionary in file["powers"]:
		assert_eq(DATA.upgrade_class.get(q["id"], ""), q["cls"], q["id"])
		assert_eq(Array(DATA.upgrade_needs.get(q["id"], PackedStringArray())), q["needs"], q["id"])
	var offers := 0
	var full := 0
	for c: Dictionary in file["campaigns"]:
		var u := RaidBUpgrades.new(DATA, RULES)
		var stand := RaidBStand.new()
		var wins := RaidBWins.new()
		stand.campaign_seed = int(c["seed"])
		u.won_at_start(wins)
		for row: Dictionary in c["rows"]:
			var at := "campaign %d, offer %d" % [stand.campaign_seed, wins.dealt]
			if row["how"] == "site":
				u.won_site(wins, int(row["tier"]))
				continue
			if row["how"] == "raid":
				assert_eq(wins.owed, 0, at + ": all taken before the next raid")
				var result := RaidBResult.new()
				result.up = int(row["up"])
				u.won_raid(wins, result, int(row["kind"]))
				stand.upgrades = PackedStringArray(row["upgrades"])  # what a raid takes is RaidBAfter's, tested there
				continue
			stand.crew.assign((row["crew"] as Array).map(func(cls: String) -> RaidBPerson: return RaidBPerson.new("", cls)))
			assert_true(u.deal(stand, wins), at)
			assert_eq(Array(wins.offer), row["offer"], at)
			offers += 1
			for ask: Array in row["tries"]:
				var no := u.why(stand, wins, ask[0], ask[1])
				assert_eq(no, ask[2], at)
				if no.is_empty():
					full += 1 if u.must_drop(stand, ask[0]) and ask[0] != "" else 0
					u.take(stand, wins, ask[0], ask[1])
			assert_eq(Array(stand.upgrades), row["upgrades"], at)
	assert_gt(offers, 60)
	assert_gt(full, 10, "a full hand gives one up")


func test_a_copy_goes_its_own_way() -> void:
	var u := RaidBUpgrades.new(DATA, RULES)
	var stand := RaidBStand.new()
	var wins := RaidBWins.new()
	stand.crew = [RaidBPerson.new("MOTH", "FIXER")]
	u.won_at_start(wins)
	var other := wins.copy()
	u.deal(stand, wins)
	assert_true(other.offer.is_empty())
	var then := stand.copy()
	u.take(then, wins, wins.offer[0])
	assert_eq(stand.upgrades.size(), 0)
	assert_eq(then.upgrades.size(), 1)


func _campaign(seed_number: int = 2) -> BCampaignSession:
	var g := BCampaignSession.new_campaign(seed_number, null, null, BCitySource.maker())
	g.guided_first = false
	for i in g.pick_n():
		g.move("op:%s" % g.c.cand[i].cls)
	g.move("start")
	return g


## A site of `tier` won as a street does it at its end.
func _win(g: BCampaignSession, id: String) -> void:
	g.c.district = {"site": id}
	g.c.street = StreetState.new()
	g.c.street.op = g.c.crew[0].id
	g.c.street.done = true
	g._after_street("")


func test_a_new_campaign_opens_with_a_pick_and_a_site_of_tier_2_or_3_brings_one() -> void:
	var g := _campaign()
	assert_true(g.old_raid_out, "in the city, by the switch")
	assert_eq(RaidBGains.offer(g).size(), DATA.offered)
	assert_eq(RaidBGains.move(g, "NO SUCH"), RaidBUpgrades.NOT_OFFERED)
	var first: String = RaidBGains.offer(g)[0]["id"]
	assert_true(g.move(RaidBGains.move_of(first))["ok"])
	assert_eq(RaidBGains.carried(g), [{"id": first, "rank": 1}])
	assert_eq(RaidBGains.offer(g).size(), 0)
	assert_false(g.move(RaidBGains.move_of(""))["ok"], "nothing lies there")
	for row: Array in [["C1", 0], ["C2", 1], ["C3", 1]]:
		_win(g, row[0])
		assert_eq(g.c.raid_wins.owed, row[1], row[0])
		if row[1] > 0:
			g.c.screen = BCampaignState.SCREEN_MAP
			g.c.nr.clear()
			assert_true(g.move(RaidBGains.move_of(""))["ok"], "none of them is an answer too")
			assert_eq(g.c.raid_wins.owed, 0)
	assert_eq(RaidBGains.carried(g).size(), 1)


func test_with_all_places_taken_one_goes() -> void:
	var g := _campaign()
	g.c.raid_b.upgrades = PackedStringArray(Array(DATA.upgrades).filter(func(k: String) -> bool: return not g.c.raid_wins.offer.has(k)).slice(0, DATA.carried))
	var had := g.c.raid_b.upgrades.duplicate()
	var new := g.c.raid_wins.offer[0]
	assert_true(RaidBGains.offer(g)[0]["full"])
	assert_false(g.move(RaidBGains.move_of(new))["ok"], "which one goes?")
	assert_true(g.move(RaidBGains.move_of(new, had[1]))["ok"])
	assert_eq(Array(g.c.raid_b.upgrades), [had[0], had[2], had[3], new])


func test_the_raid_reads_what_is_carried_and_pieces_are_sold_before_it_is_called() -> void:
	var g := _campaign()
	g.move(RaidBGains.move_of(g.c.raid_wins.offer[0]))
	g.c.site("C1")["state"] = "claimed"
	g.c.site("C1")["claimedAt"] = 1
	g.c.credits = 100
	assert_true(g.move("%s:WALL" % RaidBBag.BUY)["ok"], "the ARMORY sells before a raid is called")
	assert_eq(RaidBBag.count(g, "WALL"), 1)
	g.heat_add(30)
	g.maybe_raid()
	var last := (load(RaidBGroundData.CONFIG_PATH) as RaidBGroundData).last_kind
	var now := RaidBCampaign.in_the_city().waiting(g, last)
	var next := RaidBNext.new(RaidBFought.ground())
	var order := next.order(next.ground.the_city(), now.stand, now.kind, now.hard)
	order.upgrades = PackedStringArray()  # its streets were found before the choice
	RaidBShop.hand_over(now.stand, order)
	assert_eq([order.upgrades, order.bought_blocks], [g.c.raid_b.upgrades, 1])


func test_nothing_sells_or_pays_a_weapon() -> void:
	var g := _campaign()
	g.c.credits = 1000
	for move: String in ["ws:slot:%d" % g.c.crew[0].id, "ws:inv", "ws:depot", "ws:vault", "ws:dev:%s" % g.cr.workshop_devices[0], "ws:order:SMG", "arm:w:HQ:0@%d" % g.c.crew[0].id, "arm:d:HQ:0"]:
		assert_false(g.move(move)["ok"], move)
	assert_eq(g.c.credits, 1000)
	assert_eq(g.armory.stations().size() + g.merge.moves().size(), 0)
	g.c.hq_hp -= 3
	for n in 60:
		g.roll_netrun_reward()
		assert_gt(g.c.nr.size(), 1, "no empty page")
		for e: Dictionary in g.c.nr:
			assert_true(e["kind"] in ["op", "imp", "impup"] or e["id"] == "repair", str(e["id"]))


func test_the_save_says_it_and_an_older_one_is_played_on_as_it_was() -> void:
	var g := _campaign()
	g.move(RaidBGains.move_of(g.c.raid_wins.offer[1]))
	var kept: Dictionary = JSON.parse_string(JSON.stringify(BCampaignSave.save(g)))
	assert_eq([int(kept["version"]), int(kept["raidUpgrades"])], [BCampaignSave.VERSION, 1])
	var again: Variant = BCampaignSave.load_save(kept, null, null, BCitySource.maker())
	assert_true(again is BCampaignSession, str(again))
	assert_eq(RaidBGains.carried(again), RaidBGains.carried(g))
	# format 14: the same campaign as it was played before there were raid upgrades
	var old := BCampaignSession.new_campaign(2, null, null, BCitySource.maker())
	old.old_raid_out = false
	for i in old.pick_n():
		old.move("op:%s" % old.c.cand[i].cls)
	old.move("start")
	var d: Dictionary = JSON.parse_string(JSON.stringify(BCampaignSave.save(old)))
	d["version"] = 14
	d.erase("raidUpgrades")
	var opened: Variant = BCampaignSave.load_save(d, null, null, BCitySource.maker())
	assert_true(opened is BCampaignSession, str(opened))
	assert_false((opened as BCampaignSession).old_raid_out)
	assert_null((opened as BCampaignSession).c.raid_wins)
	assert_gt((opened as BCampaignSession).armory.stations().size(), 0, "its armory sells weapons as before")
	assert_eq(int(BCampaignSave.save(opened)["raidUpgrades"]), 0, "saved again, it still says so")


func test_a_campaign_with_two_raids_behind_it_opens_and_has_the_new_ones_from_then_on(name: String = use_parameters(["saved_in_batch_30", "saved_in_batch_31"])) -> void:
	var was := BCampaignSession.dev_allowed
	BCampaignSession.dev_allowed = true  # the bot that played it won its fights by `dev:win`
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/raid_b/%s.json" % name))
	var then := []
	var opened: Variant = BCampaignSave.load_save(d, null, null, BCitySource.maker(), func(g: BCampaignSession, _at: int) -> void: then.append(g.c.raids_now))
	assert_true(opened is BCampaignSession, str(opened).left(300))
	if opened is BCampaignSession:
		var gs: BCampaignSession = opened
		assert_eq(gs.c.raids.size(), 2)
		assert_false(then.has(true), "what it had fought is played again as it was")
		assert_true(gs.c.raids_now)
		assert_eq(gs.raids_from, (d["inputs"] as Array).size())
		assert_false(RaidBCampaign.in_the_city().stand(gs.c).as_before)
		var kept: Dictionary = JSON.parse_string(JSON.stringify(BCampaignSave.save(gs)))
		assert_eq(int(kept["raidsFrom"]), gs.raids_from)
		var again: Variant = BCampaignSave.load_save(kept, null, null, BCitySource.maker())
		assert_true(again is BCampaignSession and (again as BCampaignSession).c.raids_now, str(again).left(300))
		d["raidsFrom"] = 0
		assert_false(BCampaignSave.load_save(d, null, null, BCitySource.maker()) is BCampaignSession, "without that the save would not open: the raids went another way")
	BCampaignSession.dev_allowed = was


func test_a_campaign_whose_raids_were_fought_as_today_opens_too_though_it_does_not_say_so() -> void:
	var was := BCampaignSession.dev_allowed
	BCampaignSession.dev_allowed = true
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/raid_b/saved_in_batch_32.json"))
	assert_false(d.has("raidsFrom"))
	var opened: Variant = BCampaignSave.load_save(d, null, null, BCitySource.maker())
	assert_true(opened is BCampaignSession, str(opened).left(300))
	if opened is BCampaignSession:
		assert_eq([(opened as BCampaignSession).c.raids.size(), (opened as BCampaignSession).raids_from], [2, 0])
	BCampaignSession.dev_allowed = was


func test_the_second_raid_has_our_evidence_and_only_what_is_compared_with_the_browser_has_its_own() -> void:
	var ground := RaidBFought.ground()
	var stand := RaidBStand.new()
	stand.campaign_seed = 2
	stand.held = PackedInt32Array([ground.the_city().start[0]])
	var next := RaidBNext.new(ground)
	assert_eq(next.order(ground.the_city(), stand, 1, false).more, ground.rules.wave_evidence[1])
	stand.as_before = true
	assert_eq(next.order(ground.the_city(), stand.copy(), 1, false).more, ground.rules.wave_evidence_before[1])
