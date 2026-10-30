extends GutTest
## Netrun rules added by the vertical-slice fixes: Routers drop common Firmware some of
## the time (GDD 6.3; fights are Waves fights, v2 port S10), Reclaim runs do not raise Rank (decision 2026-09-24), and
## RunManager starts campaigns at a chosen ICE on a chosen home server.

var _resolver: GameContext
var _cfg: CampaignConfigData


func before_all() -> void:
	_resolver = CombatFixture.resolver()
	_cfg = _resolver.config


func before_each() -> void:
	RunManager.save_slot = "gut_test"
	RunManager.scene_switching_enabled = false
	RunManager.delete_save()
	RunManager.reset()


func after_each() -> void:
	RunManager.delete_save()
	RunManager.reset()
	RunManager.save_slot = RunManager.DEFAULT_SLOT
	RunManager.scene_switching_enabled = true


func _campaign() -> CampaignState:
	var c := CampaignState.new()
	c.campaign_seed = 4
	c.schematics = 20
	c.recruit(ContentRegistry.get_content(&"breaker") as ClassData, "Vex")
	return c


func _win_first_router(s: NetrunSession) -> void:
	s.enter_node(s.available_nodes()[0])
	WavesNetrunDriver.play_fight(s, WavesBot.Policy.GREEDY, 3)


func test_reclaim_runs_do_not_raise_rank() -> void:
	var c := _campaign()
	var s := NetrunSession.start_special(_resolver, c, &"op_1", "reclaim", &"t1_a", 1, 9, &"triage_unit", {})
	_win_first_router(s)
	assert_eq(s.run.outcome, RunState.Outcome.COMPLETED)
	assert_eq(c.get_operative(&"op_1").rank, 0, "one fight is not a netrun")
	assert_eq(c.get_operative(&"op_1").runs_completed, 1)


func test_run_manager_starts_campaigns_at_a_chosen_ice_on_an_unlocked_home() -> void:
	assert_eq(RunManager.ice_cap(), 3)
	var c := RunManager.new_campaign(11, &"solace", 9)
	assert_eq(c.ice_level, 3, "clamped to the profile cap")
	assert_eq(RunManager.available_home_variants().size(), 1, "only the standard home without the unlock")
	RunManager.profile.add_unlock(&"unlock_home_bunker")
	assert_eq(RunManager.available_home_variants().size(), 2)
	c = RunManager.new_campaign(11, &"solace", 2, &"home_bunker")
	assert_eq(c.ice_level, 2)
	assert_eq(c.home_variant_id, &"home_bunker")
	assert_eq(c.grid.home_max_integrity, 70)
	assert_true(RunManager.resume(), "the campaign was autosaved")
	assert_eq(RunManager.campaign.home_variant_id, &"home_bunker")
	assert_eq(RunManager.campaign.ice_level, 2)
