extends "res://tools/transition_lab/doors_today.gd"
## Films how a run ends in the real game, with its own scenes, rules and scene changes: played to there by the game's own calls, the
## verbs pressed as a player would, up to the city and what it tells. Prints which picture came and what came after it.
##   --edge=WON: the last fight won, its loot left, TAKEN (D4)     --edge=LOST: a first fight lost, CONTINUE, DOWN (D3)
##   --edge=OWED: as WON, and our HQ has an event for us           --edge=OVER: as LOST, and it was the end of the campaign
##   --edge=ABORTED: a raid of the old model in the run takes our home
##   bash tools/cloud/render.sh <out.avi> 12 res://tools/transition_lab/runend_game.tscn -- --edge=LOST

const READ := 0.8
const HOME := 2.5
## No step may take longer (s).
const LONGEST := 90.0

var _net: Node = null


func _won() -> void:
	await _start(1)
	DemoSetup.walk(RunManager.netrun, RunManager.netrun.run.map.layer_count() - 1)
	await _fight("win")
	await _loot()
	await _picture()
	await _told()


func _lost() -> void:
	await _start(1)
	await _fight("lose")
	await _picture()
	await _told()


func _owed() -> void:
	await _start(1)
	RunManager.campaign.runs_completed = RunManager.config().hq_event_every_runs - 1
	DemoSetup.walk(RunManager.netrun, RunManager.netrun.run.map.layer_count() - 1)
	await _fight("win")
	await _loot()
	print("RUNEND an event is owed: %s" % (RunManager.campaign.venue_event_due >= 0))
	await _picture()
	await _told()
	await _until(func() -> bool: return _is(RunManager.NETRUN_SCENE), "the event")
	await _stay(HOME)
	print("RUNEND the event is there, bridge left: %s" % (RunBridge.under_way() != null))


func _over() -> void:
	await _start(1)
	await _fight("lose")
	DemoSetup.end_campaign(RunManager.campaign, CampaignState.Outcome.LOST)
	await _picture()
	await _until(func() -> bool: return _is(RunManager.HQ_SCENE) and RunBridge.under_way() == null, "the campaign's end")
	await _stay(HOME)
	print("RUNEND page %s" % get_tree().current_scene.get(&"panel_name"))


func _aborted() -> void:
	RaidModelFixture.use_resolver()  # a tide raid (Solace) has no page inside a run
	RunManager.new_campaign(34)  # that raid reaches our home
	RunManager.start_run()
	RunManager.campaign.grid.home_integrity = 1
	RunManager.campaign.pending_raids.append({"raid_id": "raid_heat_25", "source": RC.RaidTriggerSource.HEAT_THRESHOLD, "heat": 25})
	RunManager.netrun.call(&"_maybe_raid_interlude")
	_net = await _open(RunManager.NETRUN_SCENE)
	await _stay(1.5)
	(_net.find_child("StartDefense", true, false) as Button).pressed.emit()
	await _stay(HOME)
	_net._leave_raid_playout()
	await _until(func() -> bool: return _net.find_child("BackToHq", true, false) != null, "its page")
	await _stay(READ)
	(_net.find_child("BackToHq", true, false) as Button).pressed.emit()
	await _until(func() -> bool: return _is(RunManager.HQ_SCENE), "our HQ")
	await _stay(HOME)


## A run that stands in its street.
func _start(campaign_seed: int) -> void:
	RunManager.new_campaign(campaign_seed)
	var before := CityCampaignMap.now()
	RunManager.start_run()
	CityRunMemory.keep(RunManager.netrun, before)
	RunManager.autosave()


## Into the next room's fight and to its end: "win" or "lose".
func _fight(end: String) -> void:
	_net = await _open(RunManager.NETRUN_SCENE)
	await _until(func() -> bool: return _net.street_view != null and _net.street_view.rig.is_prepared(), "the street")
	await _stay(READ)
	print("RUNEND room frame %d" % Engine.get_process_frames())
	_net.select_route_node(RunManager.netrun.available_nodes()[0])
	_net.confirm_route_node()
	await _until(func() -> bool: return _net.combat_scene != null and _net.passage == null, "the fight")
	_net._demo_combat_end(end)


func _loot() -> void:
	var s := RunManager.netrun
	await _until(func() -> bool: return s.run.phase != RunState.Phase.COMBAT, "the fight's end")
	await _stay(HOME)
	if _net.combat_scene != null:
		_net._leave_fight()
	await _until(func() -> bool: return s.run.is_over() or s.run.phase == RunState.Phase.REWARD and _net.combat_scene == null, "the loot")
	await _stay(READ)
	if not s.run.is_over():
		_net.proceed_rewards(true)


## The run's last picture, up to its verb and the press.
func _picture() -> void:
	await _until(func() -> bool: return is_instance_valid(_net.run_end), "an end")
	var stage: RunEndStage = _net.run_end
	print("RUNEND picture %s, place %s, outcome %s" % [stage.edge, stage.place.row() if stage.place != null else &"none", RunState.Outcome.keys()[RunManager.netrun.run.outcome]])
	await _until(func() -> bool: return stage.waiting() or not (stage.motion_running() or stage.verb.disabled or not stage.verb.visible), "a verb")
	if stage.waiting():
		await _stay(READ)
		stage.go_on()
		await _until(func() -> bool: return not (stage.motion_running() or stage.verb.disabled or not stage.verb.visible), "the last verb")
	await _stay(READ)
	print("RUNEND TO THE CITY frame %d" % Engine.get_process_frames())
	stage.verb.pressed.emit()
	var saved := SaveService.load_dict(RunManager.save_path())
	print("RUNEND at the press the save has %s, runs done %s" % ["a run" if not (saved["run"] as Dictionary).is_empty() else "no run", saved["campaign"].get("runs_completed")])


## The city has told what the run changed.
func _told() -> void:
	await _until(func() -> bool: return _is(RunManager.HQ_SCENE), "our HQ")
	var map: CityCampaignMap = get_tree().current_scene.city_map
	print("RUNEND the city's page: %s, frame %d" % [get_tree().current_scene.panel_name, Engine.get_process_frames()])
	await map.round.free
	print("RUNEND told frame %d, bridge left: %s" % [Engine.get_process_frames(), RunBridge.under_way() != null])
	await _stay(1.5)


func _is(path: String) -> bool:
	return get_tree().current_scene != null and get_tree().current_scene.scene_file_path == path


func _until(done: Callable, what: String) -> void:
	var t := 0.0
	while not done.call():
		await get_tree().process_frame
		t += get_process_delta_time()
		if t > LONGEST:
			print("RUNEND never came: %s; bridge left: %s" % [what, RunBridge.under_way() != null])
			get_tree().quit(1)
			await get_tree().create_timer(LONGEST).timeout
