extends Control
## Films how a run ends inside the real run scene, which reads its own demo flags; this scene only presses CONTINUE and TO THE CITY as a
## player would, and stops. Flags: `--demo-end=completed` (D4), `--demo-end=died` (D3 without a fight), `--demo-combat --demo-end=lose` (D3);
## `--on-world`: the run is played in the World whatever the look data says.
## `--end=won|lost|aborted` instead: played to there by the game's own calls: the last fight won and its loot left, a first fight lost,
## or a raid in the run that takes our home. Prints which picture came, over which street.
##   bash tools/cloud/render.sh <out.avi> 12 res://tools/transition_lab/runend_game.tscn -- --demo-combat --demo-end=lose

const NETRUN := "res://scenes/netrun_map/netrun_scene.tscn"
const READ := 0.8
## The end picture stands this long before the press, and this much of the way home is filmed (seconds).
const STAND := 1.5
const HOME := 2.5

## No step of `--end` may take longer (s).
const LONGEST := 90.0

var _net: Control = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	AudioDirector.muted = true
	RunManager.scene_switching_enabled = false
	RunWorld.forced = "--on-world" in OS.get_cmdline_user_args()
	_net = (load(NETRUN) as PackedScene).instantiate() as Control
	add_child(_net)
	_net.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--end="):
			await _go_to(a.trim_prefix("--end="))
	_play()


## The run up to its end.
func _go_to(end: String) -> void:
	RunManager.save_slot = "runend_game"
	if end == "aborted":  # a tide raid (Solace) has no page inside a run
		RaidModelFixture.use_resolver()
	_net.new_campaign(34 if end == "aborted" else 1)  # 34: that raid reaches our home
	_net.start_run(1)
	var s := RunManager.netrun
	if end == "won":
		DemoSetup.walk(s, s.run.map.layer_count() - 1)
	elif end == "aborted":
		RunManager.campaign.grid.home_integrity = 1
		RunManager.campaign.pending_raids.append({"raid_id": "raid_heat_25", "source": RC.RaidTriggerSource.HEAT_THRESHOLD, "heat": 25})
		s.call(&"_maybe_raid_interlude")
	_net._show_current()
	if end == "aborted":
		await get_tree().create_timer(STAND).timeout
		(_net.find_child("StartDefense", true, false) as Button).pressed.emit()
		await get_tree().create_timer(HOME).timeout
		print("RUNEND outcome %s" % RunState.Outcome.keys()[s.run.outcome])
		_net._leave_raid_playout()
		return
	await _until(func() -> bool: return _net.street_view != null and _net.street_view.rig.is_prepared(), "the street")
	await get_tree().create_timer(READ).timeout
	var last: StringName = s.available_nodes()[0]
	print("RUNEND room %s, %s, frame %d" % [last, s.run.map.get_node(last)["type"], Engine.get_process_frames()])
	_net.select_route_node(last)
	_net.confirm_route_node()
	await _until(func() -> bool: return _net.combat_scene != null and _net.passage == null, "the fight")
	_net._demo_combat_end("win" if end == "won" else "lose")
	if end != "won":
		return
	await _until(func() -> bool: return s.run.phase != RunState.Phase.COMBAT, "the fight's end")
	await get_tree().create_timer(HOME).timeout
	if _net.combat_scene != null:
		_net._leave_fight()
	await _until(func() -> bool: return s.run.is_over() or s.run.phase == RunState.Phase.REWARD and _net.combat_scene == null, "the loot")
	await get_tree().create_timer(READ).timeout
	if not s.run.is_over():
		_net.proceed_rewards(true)
	print("RUNEND outcome %s" % RunState.Outcome.keys()[s.run.outcome])


func _until(done: Callable, what: String) -> void:
	var t := 0.0
	while not done.call():
		await get_tree().process_frame
		t += get_process_delta_time()
		if t > LONGEST:
			print("RUNEND never came: %s" % what)
			get_tree().quit(1)
			return


func _play() -> void:
	var page := func() -> Button: return _net.find_child("BackToHq", true, false) as Button
	await _until(func() -> bool: return _stage() != null or page.call() != null, "an end")
	print("RUNEND start frame %d, street %s" % [Engine.get_process_frames(), _net.street_view.get_script().get_global_name() if is_instance_valid(_net.street_view) else "none"])
	if _stage() == null:
		await _home(page)
		return
	print("RUNEND picture %s, place %s" % [_stage().edge, _stage().place.row() if _stage().place != null else &"none"])
	var stage := _stage()
	if stage.edge == RunEndStage.DOWN:
		while not stage.waiting():
			await get_tree().process_frame
		await get_tree().create_timer(READ).timeout
		stage.go_on()
	while stage.motion_running() or stage.verb.disabled or not stage.verb.visible:
		await get_tree().process_frame
	await _home(func() -> Object: return stage.verb)


## `verb` finds the way home at the press: its page may have been built again by then.
func _home(verb: Callable) -> void:
	await get_tree().create_timer(STAND).timeout
	print("RUNEND press frame %d" % Engine.get_process_frames())
	(verb.call() as Object).emit_signal(&"pressed")
	await get_tree().create_timer(HOME).timeout
	print("RUNEND end frame %d, run left: %s" % [Engine.get_process_frames(), RunManager.netrun != null])
	RunManager.delete_save()
	get_tree().quit()


func _stage() -> RunEndStage:
	var stage: Variant = _net.get(&"run_end")
	return stage as RunEndStage if is_instance_valid(stage) else null
