extends GutTest
## The city view as the map of the real campaign (`CityCampaignMap`, switched on): HQ scene, a purchase, the old page and back, somebody sent into a run,
## and the city that tells what it brought. Off: the old page as it was. Tier fast.

const HQ := "res://scenes/hq/hq_scene.tscn"

var _hq: Control


func before_each() -> void:
	RunManager.save_slot = "gut_city_map"
	RunManager.scene_switching_enabled = false
	RunManager.delete_save()
	RunManager.reset()
	RunManager.new_campaign(1)
	CityRunMemory.forget()
	CityCampaignMap.forced = true


func after_each() -> void:
	CityCampaignMap.forced = false
	CityRunMemory.forget()
	RunManager.delete_save()
	DirAccess.remove_absolute(RunManager.profile_path())
	RunManager.save_slot = RunManager.DEFAULT_SLOT
	RunManager.reset()
	RunManager.scene_switching_enabled = true
	World.of_session().drop_street()


func _open() -> void:
	var holder: Control = add_child_autofree(Control.new())
	holder.size = Vector2(1280, 720)
	_hq = load(HQ).instantiate()
	holder.add_child(_hq)
	_hq.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await get_tree().process_frame


func test_off_the_old_page_is_as_it_was() -> void:
	CityCampaignMap.forced = false
	await _open()
	assert_eq(CityCampaignMap.is_on(), false)
	assert_eq(_hq.panel_name, "hq")
	assert_null(_hq.city_map)
	assert_true(_hq.wireframe.visible)
	assert_true(_hq.hud.visible)


func test_the_city_is_the_page_and_the_old_one_opens_over_it() -> void:
	await _open()
	assert_eq(_hq.panel_name, _hq.CITY_PAGE)
	assert_not_null(_hq.city_map)
	assert_false(_hq.wireframe.visible or _hq.background.visible or _hq.hud.visible)
	_hq.city_map.network_pressed.emit()
	assert_eq(_hq.panel_name, "hq")
	assert_null(_hq.city_map)
	assert_true(_hq.wireframe.visible and _hq.hud.visible)
	assert_not_null(_hq.get_node_or_null("ToCity"))
	_hq.buy_heat_reduction()
	assert_eq(_hq.panel_name, "hq", "what is done there stays there")
	(_hq.get_node("ToCity") as RaidSticker).pressed.emit()
	assert_eq(_hq.panel_name, _hq.CITY_PAGE)


func test_a_purchase_is_the_rules_own_and_a_raid_at_hand_opens_its_setup() -> void:
	RunManager.campaign.schematics = 500
	await _open()
	var crew := RunManager.campaign.roster.size()
	_hq.city_map.round.view.bought.emit("recruit")
	assert_eq(RunManager.campaign.roster.size(), crew + 1)
	assert_eq(_hq.city_map.facts.model.crew.size(), crew + 1)
	assert_eq(_hq.city_map.round.view.model.money, RunManager.campaign.schematics)
	CampaignRules.queue_raid(RunManager.campaign, RunManager.corporation, RC.RaidTriggerSource.STORY, &"", "test")
	assert_false(RunManager.campaign.pending_raids.is_empty())
	_hq.show_city()
	assert_true(_hq.city_map.round.view.model.places().is_empty())
	var home_all := RunManager.launch_error(RunManager.campaign.roster[0].id, RunManager.launchable_sites()[0].id)
	assert_true(RunManager.corporation.uses_tide(), "a campaign whose raids are tide raids")
	assert_eq(home_all, CampaignRules.TIDE_RAID_WAITS)
	assert_eq(_hq.city_map._word, CityCampaignMap.DEFEND, "the raid can always be started")
	_hq.city_map.urgent_pressed.emit()
	assert_eq(_hq.panel_name, "raid_tide", "DEFEND starts the tide raid that keeps everybody at home")
	assert_null(_hq.city_map)


func test_a_run_from_the_city_and_back() -> void:
	await _open()
	var map: CityCampaignMap = _hq.city_map
	var view := map.round.view
	var place := CityViewModel.NOWHERE
	var stretch := 0
	for p: int in view.model.places():
		var its := RunWorld.place_of(RunManager.corporation, map.facts.runs[p]).y
		if place == CityViewModel.NOWHERE or its > stretch:
			place = p
			stretch = its
	assert_gt(stretch, 0, "a site that does not take the first street of its place")
	watch_signals(map)
	assert_true(view.pick_site(place))
	assert_true(view.send_person(0))
	assert_true(view.go())
	var s := RunManager.netrun
	assert_not_null(s, "the real run is started")
	assert_eq(s.run.site_id, map.facts.runs[place])
	assert_eq(s.run.operative.id, map.facts.people[0])
	assert_true(CityRunMemory.knows(s))
	assert_true(view.world().has_street(place, stretch), "the street of the run itself, still there on arrival")
	assert_false(view.world().street.kinds.is_empty(), "with the run's rooms in it")
	await get_tree().process_frame
	assert_signal_emitted(map, "in_street")
	assert_true(view.world().shown().same_as(_hq._stand_of_run()), "where the run's page will have its camera")
	# the run is won, by the rules
	s.run.outcome = RunState.Outcome.COMPLETED
	CampaignRules.on_run_completed(RunManager.campaign, RunManager.corporation, RunManager.config(), s.run, RunManager.lookup())
	var after := CityCampaignMap.now()
	var turn := CityRunMemory.take(after, RunManager.corporation)
	assert_eq(turn.site, place)
	assert_false(turn.lost)
	assert_eq(turn.after.heat, RunManager.campaign.heat)
	assert_does_not_have(turn.before.ours, place)
	assert_has(turn.after.ours, place)
	map.tell(turn, null)
	assert_eq(view.model.heat, RunManager.campaign.heat)
	assert_null(view.world().street, "the city is the player's again")


func test_who_may_not_go_stays() -> void:
	await _open()
	var map: CityCampaignMap = _hq.city_map
	RunManager.start_run()
	var run := RunManager.netrun
	map.round.view.pick_site(map.round.view.model.places()[0])
	map.round.view.send_person(0)
	map.round.view.go()
	assert_eq(RunManager.netrun, run, "one run at a time")
	assert_true(map.round.view.visible)
	var note := _hq.get_node_or_null(ToastNote.NODE_NAME) as ToastNote
	assert_not_null(note, "and is told why")
	assert_ne(note.label.text, "")
	assert_gt(note.get_index(), map.get_index(), "over the city")
