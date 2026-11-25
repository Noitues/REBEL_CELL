extends GutTest
## JS1: each jump start state is reached from its fixed seed under the CURRENT rules and meets its predicate; the dev moves are
## refused outside a jump / test; the state's save text loads again (the dev moves replay) and only while the dev gate is on.


func before_each() -> void:
	BCampaignSession.dev_allowed = false


func after_all() -> void:
	BCampaignSession.dev_allowed = false


func test_every_jump_state_is_reached_and_meets_its_predicate() -> void:
	for st in BJumpDriver.STATES:
		var d := BJumpDriver.new()
		var gs: BCampaignSession = d.run(st)
		assert_not_null(gs, "%s reached (%s)" % [st, d.failure])
		if gs == null:
			continue
		assert_true(d.is_state(st), "%s predicate holds" % st)
		gut.p("%s: %d inputs, screen %s" % [st, gs.inputs.size(), gs.c.screen])


func test_the_states_are_reached_on_the_city_the_window_uses() -> void:
	# the start command builds the campaign on the real city (BCitySource.maker): the pilot must cope with that map too
	for st in BJumpDriver.STATES:
		var d := BJumpDriver.new()
		var gs: BCampaignSession = d.run(st, BCitySource.maker())
		assert_not_null(gs, "%s reached on the city (%s)" % [st, d.failure])
		if gs != null:
			assert_true(d.is_state(st), "%s predicate holds on the city" % st)


func test_the_state_matches_its_meaning() -> void:
	var d := BJumpDriver.new()
	var gs: BCampaignSession = d.run(BJumpDriver.HQ_READY)
	assert_not_null(gs, d.failure)
	if gs != null:
		assert_gte(gs.c.hacks.size(), gs.K.lv("hacksNeeded"), "hq_ready: the hacks the HQ needs are in")
	var r: BJumpDriver = BJumpDriver.new()
	var g2: BCampaignSession = r.run(BJumpDriver.RAID_INCOMING)
	assert_not_null(g2, r.failure)
	if g2 != null:
		assert_eq(g2.c.screen, BCampaignState.SCREEN_BRIEF, "raid_incoming: on the raid brief")
		assert_false(g2.claimed_ids().is_empty(), "raid_incoming: a claimed site to defend")


func test_dev_moves_are_refused_outside_a_jump() -> void:
	var gs := BCampaignSession.new_campaign(2)
	for m in ["dev:win", "dev:calm", "dev:heat:5"]:
		var r: Dictionary = gs.move(m)
		assert_false(bool(r["ok"]), "%s refused with the gate off" % m)
		assert_eq(String(r["why"]), BCampaignSession.WHY_DEV)
	assert_eq(gs.c.heat, 0, "no Heat from a refused dev move")


func test_a_jump_save_loads_through_its_text_only_with_the_gate_on() -> void:
	var d := BJumpDriver.new()
	var gs: BCampaignSession = d.run(BJumpDriver.NETRUN_BOSS)
	assert_not_null(gs, d.failure)
	if gs == null:
		return
	var txt: String = BCampaignSave.to_text(BCampaignSave.save(gs))
	var ld: Variant = BCampaignSave.load_save(BCampaignSave.from_text(txt))
	assert_true(ld is BCampaignSession, "the jump save replays its dev moves: %s" % str(ld))
	if ld is BCampaignSession:
		assert_eq(RaidDigest.canon((ld as BCampaignSession).digest()), RaidDigest.canon(BRaidState.normalize(gs.digest())), "the same state after the load")
	BCampaignSession.dev_allowed = false
	var refused: Variant = BCampaignSave.load_save(BCampaignSave.from_text(txt))
	assert_true(refused is Dictionary and String(refused["why"]) == BCampaignSave.WHY_DEV, "a normal run refuses the jump save: %s" % str(refused))


func test_a_normal_save_has_no_dev_mark() -> void:
	var gs := BCampaignSession.new_campaign(2)
	gs.move("op:%s" % gs.c.cand[0].cls)
	assert_false(BCampaignSave.save(gs).has("dev"))


func test_the_command_line_names_the_state() -> void:
	assert_eq(BJumpDriver.state_of_args(PackedStringArray(["--x", "--jump=hq_ready"])), "hq_ready")
	assert_eq(BJumpDriver.state_of_args(PackedStringArray(["--x"])), "")


func test_the_game_opens_into_a_state_writes_its_slot_and_loads_it_back() -> void:
	var game: BGame = add_child_autofree(load("res://scenes/b/b_game.tscn").instantiate())
	var slot: String = BJumpDriver.slot_path(BJumpDriver.RAID_INCOMING)
	assert_true(game.start_jump(BJumpDriver.RAID_INCOMING), "the start works")
	assert_eq(game.save_path, slot, "the game saves to the jump slot, not the real one")
	assert_true(FileAccess.file_exists(slot), "the slot is written")
	assert_eq(game.gs.c.screen, BCampaignState.SCREEN_BRIEF)
	var digest: String = RaidDigest.canon(BRaidState.normalize(game.gs.digest()))
	game.gs = null
	assert_true(game.load_game(), "the in-game LOAD reads the slot")
	assert_eq(RaidDigest.canon(BRaidState.normalize(game.gs.digest())), digest, "and lands on the same state")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(slot))
