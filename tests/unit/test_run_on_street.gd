extends GutTest
## The seam between the campaign and the World's street (`RunOnStreet`): what a run says of itself at every screen, and that every street of the
## campaign fits the street of the city it is shown on.

const SIZE := Vector2(1280, 720)
const MOVES := 6000


## Plays the pilot's campaign of `seed_` up to tier 3 and gives every street it went into once, before its first step.
func _streets(seed_: int, check: Callable) -> int:
	BJumpDriver.enable()
	var d := BJumpDriver.new()
	d.gs = BCampaignSession.new_campaign(seed_, null, null, Callable(), true)
	var seen := {}
	for i in MOVES:
		if d.is_state(BJumpDriver.NETRUN_BOSS):
			break
		var run := RunOnStreet.of(d.gs)
		if run != null and d.gs.c.screen in BCampaignSession.STREET_SCREENS:
			var first := not seen.has(run.site) and run.current == ""
			if first:
				seen[run.site] = true
			check.call(run, d.gs, first)
		var move := d.next_move(BJumpDriver.NETRUN_BOSS)
		if move == "" or not bool(d.gs.move(move)["ok"]):
			break
	return seen.size()


func test_a_run_says_where_it_stands_and_what_it_may_choose() -> void:
	var rooms := [0]
	var fights := [0]
	var streets := _streets(2, func(run: RunOnStreet, gs: BCampaignSession, _first: bool) -> void:
		var st: StreetState = gs.c.street
		assert_eq((run.graph["nodes"] as Array).size(), st.nodes().size())
		assert_eq(run.in_room, gs.c.screen != BCampaignState.SCREEN_NETRUN)
		assert_eq(run.options.size(), 0 if run.in_room else st.next_nodes().size())
		assert_ne(String(run.who["name"]), "")
		assert_true(PortraitBust.has_class(run.who["class_id"]), "their own face: %s" % run.who["class_id"])
		if run.in_room:
			rooms[0] += 1
			assert_eq(run.current, str(st.cur))
		for n in st.nodes():
			assert_eq(run.enemies.has(str(n.id)), n.type in [StreetNodeState.T_FIGHT, StreetNodeState.T_ELITE], "a fight and an elite say who waits, nothing else does")
		if gs.c.screen == BCampaignState.SCREEN_FIGHT and gs.ss.fw != null and not gs.ss.guided:
			var foe: FwEnemyData = FwContent.shared().enemies[gs.ss.fw.enemy_id]
			var told: Array = (run.graph["nodes"] as Array).filter(func(n: Dictionary) -> bool: return n["id"] == str(st.cur))
			assert_eq(told[0]["foe"], gs.ss.fw.enemy_id, "the street knows who waits, whatever the room is")
			if run.enemies.has(str(st.cur)):
				assert_eq(run.enemies[str(st.cur)], foe.display_name, "the name its fight has")
			fights[0] += 1)
	assert_gt(fights[0], 2)
	assert_gt(streets, 1)
	assert_gt(rooms[0], 5)
	assert_null(RunOnStreet.of(null))


func test_every_street_of_a_campaign_stands_on_the_worlds_street() -> void:
	var streets := 0
	for seed_ in [2, 5]:
		streets += _streets(seed_, func(run: RunOnStreet, _gs: BCampaignSession, first: bool) -> void:
			if not first:
				return
			var data := RunWorld.route(run, SIZE)
			assert_eq(data.error, "", "%s, tier %d" % [run.site, run.tier])
			if data.error == "":
				assert_eq(data.rooms().size(), (run.graph["nodes"] as Array).size())
				assert_not_null(RunBridge.stand_of(data, run, SIZE)))
	assert_gt(streets, 3)
	World.of_session().drop_street()


## Which site a campaign opens first is its own affair: any of its streets has to fit any site's place.
func test_every_place_holds_a_street_of_the_campaign() -> void:
	var one: Array[RunOnStreet] = []
	_streets(2, func(run: RunOnStreet, _gs: BCampaignSession, first: bool) -> void:
		if first:
			one.append(run))
	assert_gt(one.size(), 1)
	for chain: String in ["A", "B", "C", "D", "E"]:
		for tier in range(1, 4):
			var run := one[mini(tier, one.size()) - 1]
			run.site = chain + str(tier)
			run.place = CityCampaign.place_of(run.site)
			var data := RunWorld.route(run, SIZE)
			assert_eq(data.error, "", run.site)
			if data.error == "":
				assert_not_null(RunBridge.stand_of(data, run, SIZE), run.site)
	World.of_session().drop_street()
