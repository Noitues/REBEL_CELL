extends GutTest
## V1g (designer 2026-10-30): a tide raid queued during a netrun is met by zooming out to the city (GRID VIEW), where the HQ's tide
## screen plays it; zooming back in resumes the run where it was. The raid is the HQ's: same flow, same stream, same result.

const NETRUN := "res://scenes/netrun_map/netrun_scene.tscn"
const SCREEN := Vector2(1280, 720)

var _saved_slot: String
var _focus: StringName


func before_each() -> void:
	AudioDirector.muted = true
	_saved_slot = RunManager.save_slot
	_focus = RunManager.focus_corp_override
	RunManager.save_slot = "gut_v1g_midrun_raid"
	RunManager.scene_switching_enabled = false
	RunManager.delete_save()
	RunManager.reset()


func after_each() -> void:
	RunManager.focus_corp_override = _focus
	Dialogue.clear()
	RunManager.delete_save()
	DirAccess.remove_absolute(RunManager.profile_path())
	RunManager.save_slot = _saved_slot
	RunManager.reset()
	RunManager.scene_switching_enabled = true
	AudioDirector.muted = false


func _frames(n: int = 3) -> void:
	for i in n:
		await get_tree().process_frame


func _campaign_with_raid() -> CampaignState:
	RunManager.focus_corp_override = &"solace"
	RunManager.new_campaign(7, &"solace")
	var c := RunManager.campaign
	var corp := RunManager.corporation
	var ring: Array[StringName] = []
	for l in corp.city_grid.get_site(corp.city_grid.home_site_id).links:
		ring.append(l)
	ring.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	for id in ring.slice(0, 3):
		var run := RunState.new()
		run.site_id = id
		CampaignRules.on_run_completed(c, corp, RunManager.config(), run)
	c.pending_raids.clear()
	c.schematics = 300
	c.pending_raids.append({"raid_id": "raid_claim", "source": RC.RaidTriggerSource.TERRITORY_CLAIM, "site_id": "", "corporation": "solace", "model": "tide"})
	return c


## The flow played to its end by the HQ's presses (the fast resolve); returns the raid's record.
func _play(flow: TideRaidFlow) -> Dictionary:
	while flow.phase in [TideRaidFlow.Phase.DECAY, TideRaidFlow.Phase.DRAW]:
		flow.advance()
	assert_eq(flow.phase, TideRaidFlow.Phase.PLAN)
	assert_true(flow.to_forecast())
	flow.launch()
	if flow.phase == TideRaidFlow.Phase.FORECAST:
		flow.launch()
	if flow.phase == TideRaidFlow.Phase.REVEAL:
		flow.reveal_done()
	assert_eq(flow.commit([TideRaidFlow.HOLD], true), "committed")
	return RunManager.campaign.last_raid.duplicate(true)


func test_a_raid_played_in_a_netrun_equals_the_raid_played_at_the_hq() -> void:
	var c := _campaign_with_raid()
	var at_hq := _play(TideRaidFlow.open(c, RunManager.corporation, RunManager.config(), RunManager.pending_raid()))
	assert_false(at_hq.is_empty(), "the HQ raid resolved")
	RunManager.reset()
	c = _campaign_with_raid()
	var s := RunManager.start_run()
	assert_not_null(s, "the run started")
	assert_true(s.tide_raid_waiting(), "the raid waits on the map")
	assert_eq(c.pending_raids.size(), 1, "starting the run does not play the raid")
	var in_run := _play(TideRaidFlow.open(c, RunManager.corporation, RunManager.config(), RunManager.pending_raid()))
	assert_eq(var_to_str(in_run), var_to_str(at_hq), "same stream, same result")
	assert_false(s.tide_raid_waiting(), "the raid is dealt with")


func test_zooming_out_in_a_netrun_with_a_queued_raid_plays_it_and_zooming_in_resumes_the_run() -> void:
	var c := _campaign_with_raid()
	var holder: Control = add_child_autofree(Control.new())
	holder.size = SCREEN
	var scene: Control = load(NETRUN).instantiate()
	holder.add_child(scene)
	scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scene.start_run(1)
	await _frames(6)
	var s := RunManager.netrun
	assert_not_null(s)
	# V1d B1: the map page has content (no blank panel) and says a raid is waiting.
	assert_gt(scene._panel.find_children("*", "Control", true, false).size(), 3, "the page has content")
	assert_not_null(scene._panel.find_child("TideWaiting", true, false), "the page says a raid is waiting")
	assert_null(scene.tide_screen, "the raid is not forced on the player")
	var run_before := var_to_str(s.run.to_dict())
	scene._grid_zoomed = true
	scene._show_map()
	await _frames(6)
	var screen: TideRaidScreen = scene.tide_screen
	assert_not_null(screen, "zooming out opens the tide screen")
	assert_eq(scene._shown_screen, "netrun_tide")
	var flow: TideRaidFlow = screen.flow
	assert_eq(flow.phase, TideRaidFlow.Phase.DECAY)
	screen.cont()
	screen.cont()
	assert_eq(flow.phase, TideRaidFlow.Phase.PLAN, "the PLAN shows")
	assert_gt(screen.hand_row.get_child_count(), 0, "the hand row shows the cards")
	screen.to_forecast()
	var forecast_tier := ""
	assert_eq(flow.forecast().size(), 12)
	screen.launch()
	if flow.phase == TideRaidFlow.Phase.FORECAST:
		screen.launch()
	if flow.phase == TideRaidFlow.Phase.REVEAL:
		flow.reveal_done()
		screen._rebuild()
	if flow.phase == TideRaidFlow.Phase.RESPONSE:
		screen.select_group(0)
		screen.commit()
		if flow.phase == TideRaidFlow.Phase.RESPONSE:
			screen.commit()
	await _frames()
	if flow.phase == TideRaidFlow.Phase.PLAYOUT:
		flow.playout_done()
		screen._rebuild()
	assert_true(c.pending_raids.is_empty(), "the raid resolved")
	assert_eq(String(flow.aftermath()["tier"]), String(c.last_raid["tier"]), "forecast == playout")
	forecast_tier = String(c.last_raid["tier"])
	screen.cont()
	if flow.phase == TideRaidFlow.Phase.HQ_STEP:
		screen.done_hq()
	await _frames(6)
	assert_null(scene.tide_screen, "the tide screen is gone")
	assert_false(scene._grid_zoomed, "zoomed back in")
	assert_eq(RunManager.netrun, s, "the same run")
	assert_eq(var_to_str(s.run.to_dict()), run_before, "the run is where it was")
	assert_eq(s.run.phase, RunState.Phase.MAP)
	assert_eq(scene._shown_screen, "route", "the route is back (%s)" % forecast_tier)
	assert_null(scene._panel.find_child("TideWaiting", true, false), "no raid waits any more")


func test_a_raid_never_opened_in_the_run_is_still_queued_for_the_hq() -> void:
	var c := _campaign_with_raid()
	var s := RunManager.start_run()
	assert_not_null(s)
	s._maybe_raid_interlude()
	assert_eq(s.run.phase, RunState.Phase.MAP, "no blank RAID page for a tide raid")
	assert_eq(c.pending_raids.size(), 1, "the raid is not lost")
	assert_true(s.tide_raid_waiting())
