extends "res://tools/transition_lab/doors_today.gd"
## Films the city as the campaign's map in the real game (`CityCampaignMap`), with the real scenes, rules and scene changes, in a private slot.
##   --edge=MAP: title, CONTINUE, city, place, person, JACK IN, street     --edge=HOME: the run is over, TO THE CITY, the news, QUIT, title
##   --edge=PAGES: the city, NETWORK, TO THE CITY, the market, a raid at hand
##   --edge=LEFT: a run is left in its street and taken up again, then it is lost
##   --edge=START: title, OVERTHROW, the page of choices, START, the city
##   --edge=LOST: the campaign is lost on the city, its file, MAIN MENU, the dark title, OVERTHROW, START     --edge=WON: won, MAIN MENU
##   --edge=AGAIN: won, NEW CAMPAIGN on the file     --edge=FILE: a lost campaign is opened from the slots of the dark title, and closed
##   --edge=STOP: the campaign is abandoned from PAUSE     --edge=OTHER: a run of another campaign from the dark title and back
##   --edge=OUT: a campaign that is lost with a run in its street     --edge=BOSS: won, out of the boss's run
##   bash tools/cloud/render.sh out.avi 20 res://tools/transition_lab/campaign_map_game.tscn -- --edge=MAP

const THINKS := 0.9


func _hq_scene() -> Node:
	return await _arrived(RunManager.HQ_SCENE, 0.0)


func _choose(hq: Node, stay: float = THINKS) -> void:
	var view: CityView = hq.city_map.round.view
	view.pick_site(view.model.places()[0])
	_say("a place")
	await _stay(stay)
	view.send_person(view.model.at_hand()[0])
	_say("a person")
	await _stay(stay)


func _map() -> void:
	CityCampaignMap.forced = true
	_save(false)
	RunManager.reset()
	var t: Node = await _title(1.0)
	_say("CONTINUE")
	t.load_slot(SLOT)
	var hq := await _hq_scene()
	await _stay(1.2)
	await _choose(hq)
	_say("JACK IN")
	hq.city_map.round.view.go()
	await _arrived(RunManager.NETRUN_SCENE, 3.0)


func _home() -> void:
	CityCampaignMap.forced = true
	_save(false)
	var hq: Node = await _open(RunManager.HQ_SCENE)
	await _stay(0.5)
	await _choose(hq, 0.3)
	hq.city_map.round.view.go()
	var net := await _arrived(RunManager.NETRUN_SCENE, 0.8)
	_say("the run is won")
	hq = await _end_run(net, "completed", 0)
	_say("told")
	await _stay(1.2)
	hq.open_settings()
	await _stay(0.6)
	_say("QUIT TO MAIN MENU")
	hq._settings_panel.quit_to_title.emit()
	await _arrived(RunManager.TITLE_SCENE, 4.0)


## The open run ends by the session's own ending after `rooms` rooms (0: all) and its verb is pressed; the city has told it when this is over.
func _end_run(net: Node, kind: String, rooms: int) -> Node:
	var s := RunManager.netrun
	DemoSetup.walk(s, rooms if rooms > 0 else s.run.map.layer_count())
	DemoSetup.end_run(s, kind)
	net._report(s.last_events)
	net._show_current()
	while net.run_end == null or net.run_end.motion_running() or net.run_end.verb.disabled or not net.run_end.verb.visible:
		await get_tree().process_frame
		if net.run_end != null and net.run_end.waiting():
			net.run_end.go_on()
	await _stay(0.8)
	_say("TO THE CITY")
	net.run_end.verb.pressed.emit()
	var hq := await _hq_scene()
	await hq.city_map.round.free
	return hq


func _left() -> void:
	CityCampaignMap.forced = true
	_save(false)
	RunManager.start_run()
	RunManager.autosave()
	var net: Node = await _open(RunManager.NETRUN_SCENE)
	await _stay(1.5)
	_say("SAVE & QUIT")
	net.save_and_quit()
	var hq := await _hq_scene()
	await hq.city_map.round.free
	await _stay(1.0)
	_say("BACK TO THE RUN")
	hq._urgent_in_city()
	net = await _arrived(RunManager.NETRUN_SCENE, 0.8)
	_say("the run is lost")
	await _end_run(net, "died", 3)
	_say("told")
	await _stay(1.2)


func _pages() -> void:
	CityCampaignMap.forced = true
	_save(false)
	DemoSetup.set_schematics(RunManager.campaign, 200)
	var hq: Node = await _open(RunManager.HQ_SCENE)
	await _stay(1.0)
	hq.city_map.round.view.show_market(true)
	await _stay(0.8)
	hq._buy_in_city("recruit")
	await _stay(1.0)
	_say("NETWORK")
	hq.open_network()
	await _stay(1.2)
	_say("TO THE CITY")
	hq.close_network()
	await _stay(0.8)
	CampaignRules.queue_raid(RunManager.campaign, RunManager.corporation, RC.RaidTriggerSource.STORY, &"", "lab")
	hq.show_city()
	await _stay(1.2)
	_say("DEFEND")
	hq._urgent_in_city()
	await _stay(1.2)


## Title, CONTINUE, the city, QUIT, title, CONTINUE again.
func _back() -> void:
	CityCampaignMap.forced = true
	_save(false)
	RunManager.reset()
	var t: Node = await _title(1.0)
	for i in 2:
		_say("CONTINUE")
		t.load_slot(SLOT)
		var hq := await _hq_scene()
		await _stay(1.6)
		if i == 0:
			hq.open_settings()
			await _stay(0.6)
			_say("QUIT TO MAIN MENU")
			hq._settings_panel.quit_to_title.emit()
			t = await _arrived(RunManager.TITLE_SCENE, 3.0)


## A new campaign from the title: the camera goes from their Core to the city view.
func _start() -> void:
	var t: Node = await _title()
	_say("OVERTHROW")
	t.choose_campaign(SLOT)
	while t.panel_name != "new":
		await get_tree().process_frame
	await _stay(2.0)
	_say("START")
	(t.find_child("CampaignPage", true, false) as CampaignPage).start.pressed.emit()
	await _arrived(RunManager.HQ_SCENE, 5.0)


func _over(outcome: CampaignState.Outcome) -> Node:
	CityCampaignMap.forced = true
	_save(false)
	var hq: Node = await _open(RunManager.HQ_SCENE)
	await _stay(0.8)
	DemoSetup.end_campaign(RunManager.campaign, outcome)
	RunManager.autosave()
	_say("it is over")
	hq.show_end()
	await _lies(hq)
	return hq


func _lies(hq: Node) -> void:
	while hq.city_end == null or hq.city_end.file == null or hq.city_end.file.motion_running():
		await get_tree().process_frame
	_say("the file lies")
	await _stay(1.0)


func _start_from(t: Node) -> void:
	while t.panel_name != "new":
		await get_tree().process_frame
	await _stay(1.6)
	_say("START")
	(t.find_child("CampaignPage", true, false) as CampaignPage).start.pressed.emit()
	await _arrived(RunManager.HQ_SCENE, 3.5)


func _lost() -> void:
	var hq := await _over(CampaignState.Outcome.LOST)
	_say("MAIN MENU")
	hq.city_end.file.main_menu_pressed.emit()
	var t := await _arrived(RunManager.TITLE_SCENE, 4.5)
	_say("OVERTHROW")
	t.choose_campaign(SLOT)
	await _start_from(t)


func _won() -> void:
	var hq := await _over(CampaignState.Outcome.WON)
	_say("MAIN MENU")
	hq.city_end.file.main_menu_pressed.emit()
	await _arrived(RunManager.TITLE_SCENE, 4.0)


func _again() -> void:
	var hq := await _over(CampaignState.Outcome.WON)
	_say("NEW CAMPAIGN")
	hq.city_end.file.new_campaign_pressed.emit()
	await _start_from(await _arrived(RunManager.TITLE_SCENE, 0.5))


func _file() -> void:
	CityCampaignMap.forced = true
	_save(false)
	DemoSetup.end_campaign(RunManager.campaign, CampaignState.Outcome.LOST)
	RunManager.autosave()
	RunManager.reset()
	var t: Node = await _title(1.5)
	t.show_slots()
	await _stay(1.0)
	_say("LOAD")
	t.load_slot(SLOT)
	var hq := await _arrived(RunManager.HQ_SCENE, 0.0)
	await _lies(hq)
	_say("MAIN MENU")
	hq.city_end.file.main_menu_pressed.emit()
	await _arrived(RunManager.TITLE_SCENE, 3.0)


func _stop() -> void:
	CityCampaignMap.forced = true
	_save(false)
	var hq: Node = await _open(RunManager.HQ_SCENE)
	await _stay(0.8)
	hq.open_settings()
	await _stay(0.6)
	hq._settings_panel.confirm_abandon_campaign()
	await _stay(0.6)
	_say("BURN IT")
	hq._settings_panel.exit_dialog.confirmed.emit()
	hq = await _arrived(RunManager.HQ_SCENE, 0.0)
	await _lies(hq)


## A campaign that ends straight out of a run in its street: the run's photo goes with the camera up to the file.
func _out() -> void:
	CityCampaignMap.forced = true
	_save(false)
	RunManager.start_run()
	var net: Node = await _open(RunManager.NETRUN_SCENE)
	await _stay(1.0)
	var s := RunManager.netrun
	DemoSetup.walk(s, 3)
	DemoSetup.end_run(s, "died")
	DemoSetup.end_campaign(RunManager.campaign, CampaignState.Outcome.LOST)
	RunManager.autosave()
	await _leave_run(net)


## The boss is beaten in the fight's own room, which is not in the city yet: the real rules end the campaign.
func _boss() -> void:
	CityCampaignMap.forced = true
	_save(false)
	var boss: SiteData = null
	for site in RunManager.corporation.city_grid.sites:
		if site.objective == RC.SiteObjective.CENTRAL_SERVER:
			boss = site
	var c := RunManager.campaign
	c.exploits.append_array([0, 1, 2])
	for id in c.grid.neighbors(boss.id, RunManager.corporation.city_grid):
		c.grid.site(id)["status"] = GridState.SiteStatus.CLEARED
	DemoSetup.set_rank(c.roster[0], 5)
	RunManager.start_run(RunManager.campaign.roster[0].id, boss.id)
	var net: Node = await _open(RunManager.NETRUN_SCENE)
	await _stay(1.0)
	DemoSetup.walk(RunManager.netrun, RunManager.netrun.run.map.layer_count())
	DemoSetup.end_run(RunManager.netrun, "completed")
	_say("outcome %d" % RunManager.campaign.outcome)
	RunManager.autosave()
	await _leave_run(net)


func _leave_run(net: Node) -> void:
	net._report(RunManager.netrun.last_events)
	net._show_current()
	while net.run_end == null or net.run_end.motion_running() or net.run_end.verb.disabled or not net.run_end.verb.visible:
		await get_tree().process_frame
		if net.run_end != null and net.run_end.waiting():
			net.run_end.go_on()
	await _stay(0.8)
	_say("the verb")
	net.run_end.verb.pressed.emit()
	await _lies(await _arrived(RunManager.HQ_SCENE, 0.0))


## The title is dark after a loss, a run of another campaign is open: BREACH, its street, SAVE & QUIT, and the title is lit.
func _other() -> void:
	CityCampaignMap.forced = true
	_save(false)
	RunManager.start_run()
	RunManager.autosave()
	RunManager.save_slot = "gut_doors_2"
	RunManager.reset()
	_save(false)
	DemoSetup.end_campaign(RunManager.campaign, CampaignState.Outcome.LOST)
	RunManager.autosave()
	RunManager.reset()
	var t: Node = await _title(1.0)
	_say("BREACH")
	t.load_slot(SLOT)
	var net := await _arrived(RunManager.NETRUN_SCENE, 1.2)
	_say("QUIT TO MAIN MENU")
	RunManager.delete_slot("gut_doors_2")
	net._to_title()
	await _arrived(RunManager.TITLE_SCENE, 3.0)
