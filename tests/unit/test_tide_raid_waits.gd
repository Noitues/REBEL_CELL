extends GutTest
## While a tide raid waits nobody is sent (orchestrator 2026-12-30): the rules refuse a run and say why, HQ then always has the raid itself on
## show, an older save that has the raid inside its run gets both back, and raids of the old model keep their interlude.

const HQ := "res://scenes/hq/hq_scene.tscn"
const NETRUN := "res://scenes/netrun_map/netrun_scene.tscn"
const MOST_RUNS := 10

var _slot := ""


func before_each() -> void:
	AudioDirector.muted = true
	_slot = RunManager.save_slot
	RunManager.save_slot = "gut_tide_waits"
	RunManager.scene_switching_enabled = false
	RunManager.delete_save()
	RunManager.reset()


func after_each() -> void:
	RaidModelFixture.restore()
	RunManager.delete_save()
	DirAccess.remove_absolute(RunManager.profile_path())
	RunManager.save_slot = _slot
	RunManager.reset()
	RunManager.scene_switching_enabled = true
	AudioDirector.muted = false


## A Solace campaign that has closed runs until a raid is due.
func _raid_due() -> CampaignState:
	RunManager.new_campaign(1)
	var c := RunManager.campaign
	for i in MOST_RUNS:
		if c.pending_raids.is_empty():
			c.runs_completed += 1
			SolaceTideCampaign.netrun_closed(c, RunManager.corporation, RunManager.config(), false)
	assert_eq(c.pending_raids.size(), 1, "a raid is due")
	return c


func _refusal() -> String:
	return RunManager.launch_error(RunManager.campaign.living_operatives()[0].id, RunManager.launchable_sites()[0].id)


func _open(path: String) -> Control:
	var holder: Control = add_child_autofree(Control.new())
	holder.size = Vector2(1280, 720)
	var scene: Control = load(path).instantiate()
	holder.add_child(scene)
	scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return scene


## The save of a run that an older version opened on its raid.
func _old_save() -> void:
	RunManager.new_campaign(1)
	RunManager.start_run()
	RunManager.campaign.pending_raids.append({"raid_id": "", "source": RC.RaidTriggerSource.TERRITORY_CLAIM, "site_id": "",
		"corporation": "solace", "model": "tide"})
	RunManager.netrun.run.phase = RunState.Phase.RAID


func test_no_run_starts_while_the_raid_waits() -> void:
	RunManager.new_campaign(1)
	assert_eq(_refusal(), "", "free to go before")
	var c := _raid_due()
	assert_eq(_refusal(), CampaignRules.TIDE_RAID_WAITS)
	for site in RunManager.launchable_sites():
		assert_false(CampaignRules.can_deploy(c, RunManager.corporation, RunManager.config(), RunManager.lookup(), site), String(site.id))
	c.pending_raids.clear()
	assert_eq(_refusal(), "", "free to go after it")


func test_hq_has_the_raid_on_show_whichever_hand_is_asked_for() -> void:
	_raid_due()
	var hq := _open(HQ)
	await wait_process_frames(3)
	assert_not_null(hq.tide_screen, "HQ opens on it")
	for hand: int in hq.HandTab.values():
		hq.open_hand(hand)
		await wait_process_frames(2)
		assert_true(is_instance_valid(hq.tide_screen) and hq.tide_screen.is_inside_tree(), "hand %d: the raid can be begun" % hand)
	hq.show_hq()
	await wait_process_frames(2)
	assert_true(is_instance_valid(hq.tide_screen) and hq.tide_screen.is_inside_tree(), "and from the HQ page")


func test_an_older_save_gets_its_run_and_its_raid_back() -> void:
	_old_save()
	var s := RunManager.netrun
	var node := s.run.current_node_id
	var cycles := s.run.cycles
	var deck := s.run.operative.deck.duplicate()
	RunManager.autosave()
	RunManager.reset()
	assert_true(RunManager.resume())
	assert_true(RunManager.netrun.in_raid(), "as the old version left it")
	_open(NETRUN)
	await wait_process_frames(4)
	s = RunManager.netrun
	assert_not_null(s, "the run is kept")
	assert_eq(s.run.phase, RunState.Phase.MAP)
	assert_eq([s.run.current_node_id, s.run.cycles, s.run.operative.deck], [node, cycles, deck], "nothing of it is lost")
	assert_eq(RunManager.campaign.pending_raids.size(), 1, "the raid waits")
	RunManager.reset()
	assert_true(RunManager.resume())
	assert_eq(RunManager.netrun.run.phase, RunState.Phase.MAP, "saved so")
	var hq := _open(HQ)
	await wait_process_frames(3)
	assert_not_null(hq.tide_screen, "HQ has the raid")
	assert_true(RunManager.has_active_run(), "and the run waits behind it")


func test_the_run_that_waited_goes_on_without_a_raid_in_it() -> void:
	_old_save()
	var s := RunManager.netrun
	assert_true(s.put_off_tide_raid())
	assert_false(s.put_off_tide_raid(), "once")
	s._maybe_raid_interlude()
	assert_eq(s.run.phase, RunState.Phase.MAP, "it does not come back into the run")
	assert_false(s.available_nodes().is_empty())


func test_raids_of_the_old_model_keep_their_interlude() -> void:
	RaidModelFixture.use_resolver()
	RunManager.new_campaign(34)
	RunManager.campaign.pending_raids.append({"raid_id": "raid_heat_25", "source": RC.RaidTriggerSource.HEAT_THRESHOLD, "heat": 25})
	assert_eq(_refusal(), "")
	var s := RunManager.start_run()
	assert_true(s.in_raid())
	assert_false(s.put_off_tide_raid())
	assert_not_null(s.raid_projection())
