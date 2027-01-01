extends GutTest
## FWB32: four-wedge is the shipped street fight. A new campaign (no switch set by the test) opens its first street fight on
## four-wedge; the dev fallback (`--takeover`, BGame._fw_switch) gives Takeover; saves made on either fight load and replay
## alike (an old save with no `netrunFight` key was a Takeover run and loads as one); `--fw` is a no-op.

const StreetRun := preload("res://tests/integration/test_fwb9_street_run.gd")
const SEED := 2
const MAX_MOVES := 600

var _dev: bool = false


func before_each() -> void:
	_dev = BCampaignSession.dev_allowed


func after_each() -> void:
	BCampaignSession.dev_allowed = _dev


## A new golden-mode campaign (its switch as the config or `pre` made it) driven to its first street fight screen.
func _to_first_fight(gs: BCampaignSession) -> bool:
	BJumpDriver.enable()
	var d := BJumpDriver.new()
	d.gs = gs
	for i in MAX_MOVES:
		if gs.c.screen == BCampaignState.SCREEN_FIGHT and gs.ss != null:
			return true
		var m: String = StreetRun.next_move(d)
		if m == "" or not bool(gs.move(m)["ok"]):
			return false
	return false


func test_a_new_campaign_with_no_args_opens_its_first_street_fight_on_four_wedge() -> void:
	var gs := BCampaignSession.new_campaign(SEED)
	assert_eq(gs.netrun_fight, FwSeamConfigData.FIGHT_FOUR_WEDGE)
	assert_true(_to_first_fight(gs), "reached a street fight")
	assert_not_null(gs.ss.fw, "the first street fight is four-wedge")
	assert_null(gs.ss.fs, "no Takeover fight beside it")


func test_the_takeover_fallback_gives_takeover() -> void:
	var game: BGame = add_child_autofree(load("res://scenes/b/b_game.tscn").instantiate())
	var gs := BCampaignSession.new_campaign(SEED)
	game.takeover_flag = false
	game._fw_switch(gs)
	assert_eq(gs.netrun_fight, FwSeamConfigData.FIGHT_FOUR_WEDGE, "no flag keeps the shipped switch (and --fw is no flag)")
	game.takeover_flag = true
	game._fw_switch(gs)
	assert_eq(gs.netrun_fight, FwSeamConfigData.FIGHT_TAKEOVER)
	assert_true(_to_first_fight(gs), "reached a street fight")
	assert_not_null(gs.ss.fs, "the fallback's first street fight is Takeover")
	assert_null(gs.ss.fw)


func test_a_takeover_save_mid_fight_loads_and_replays() -> void:
	# RED1: the fight goes in at creation (the FWB34 perk-pool rolls inside new_campaign depend on it)
	var gs := BCampaignSession.new_campaign(SEED, null, null, Callable(), true, FwSeamConfigData.FIGHT_TAKEOVER)
	assert_true(_to_first_fight(gs))
	var d: Dictionary = BCampaignSave.save(gs)
	assert_eq(d["netrunFight"], FwSeamConfigData.FIGHT_TAKEOVER)
	var g2: Variant = BCampaignSave.load_save(BCampaignSave.from_text(BCampaignSave.to_text(d)))
	assert_true(g2 is BCampaignSession, str(g2))
	if not g2 is BCampaignSession:
		return
	var gl: BCampaignSession = g2
	assert_eq(gl.netrun_fight, FwSeamConfigData.FIGHT_TAKEOVER)
	assert_not_null(gl.ss.fs, "the loaded campaign is in the same Takeover fight")
	assert_eq(gl.ss.fs.s.segs.size(), gs.ss.fs.s.segs.size())


func test_a_four_wedge_save_mid_fight_loads_and_replays() -> void:
	var gs := BCampaignSession.new_campaign(SEED)
	assert_true(_to_first_fight(gs))
	var d: Dictionary = BCampaignSave.save(gs)
	var g2: Variant = BCampaignSave.load_save(BCampaignSave.from_text(BCampaignSave.to_text(d)))
	assert_true(g2 is BCampaignSession, str(g2))
	if not g2 is BCampaignSession:
		return
	var gl: BCampaignSession = g2
	assert_eq(gl.netrun_fight, FwSeamConfigData.FIGHT_FOUR_WEDGE)
	assert_eq(FwFight.digest(gl.ss.fw.state), FwFight.digest(gs.ss.fw.state))


func test_a_save_with_no_fight_key_is_an_old_takeover_run() -> void:
	var gs := BCampaignSession.new_campaign(SEED)
	assert_true(_to_first_fight(gs))
	var d: Dictionary = BCampaignSave.save(gs)
	d.erase("netrunFight")
	var g2: Variant = BCampaignSave.load_save(BCampaignSave.from_text(BCampaignSave.to_text(d)))
	if g2 is BCampaignSession:
		assert_eq((g2 as BCampaignSession).netrun_fight, FwSeamConfigData.FIGHT_TAKEOVER, "an old save keeps its Takeover rules")
	else:
		assert_true(g2 is Dictionary and not bool((g2 as Dictionary)["ok"]), "or is refused cleanly")
