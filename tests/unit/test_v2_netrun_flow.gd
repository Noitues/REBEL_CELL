extends GutTest
## v2 port S5 flow test (one per screen): a Solace netrun launched through RunManager plays on Shifting Waves. The route
## page carries the Waves notes (the final Rack's danger label, run HP), entering a fight routes to the Waves scene, which
## hosts the S2 fight views on the netrun's own session; the fight is played there, settled by the netrun, saved, and
## CONTINUE returns to the netrun page. A resume mid-fight lands back on the same fight. Headless, nothing waits.

const NETRUN := "res://scenes/netrun_map/netrun_scene.tscn"
const WAVES := "res://scenes/waves/waves_scene.tscn"
const SLOT := "gut_v2_netrun_flow"
const BOT_SEED := 5

var _asked: Array[String] = []


func before_each() -> void:
	Motion.force_live = false
	AudioDirector.muted = true
	RunManager.save_slot = SLOT
	RunManager.scene_switching_enabled = false
	RunManager.delete_save()
	RunManager.reset()
	RunManager.combat_model = &"waves"
	CityBakeCache.shutdown()
	_asked.clear()
	SignalBus.scene_change_requested.connect(_on_scene_asked)


func after_each() -> void:
	RunManager.combat_model = &""
	SignalBus.scene_change_requested.disconnect(_on_scene_asked)
	CityBakeCache.shutdown()
	AudioDirector.muted = false
	RunManager.delete_save()
	DirAccess.remove_absolute(RunManager.profile_path())
	RunManager.save_slot = RunManager.DEFAULT_SLOT
	RunManager.reset()
	RunManager.focus_corp_override = &""
	RunManager.scene_switching_enabled = true


func _on_scene_asked(path: String) -> void:
	_asked.append(path)


func _mount(path: String) -> Control:
	var holder: Control = add_child_autofree(Control.new())
	holder.size = Vector2(1280, 720)
	var scene: Control = load(path).instantiate()
	holder.add_child(scene)
	scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await get_tree().process_frame
	return scene


func test_a_waves_netrun_fight_plays_on_the_waves_scene_and_returns() -> void:
	RunManager.focus_corp_override = &"solace"
	RunManager.new_campaign(1, &"solace")
	var netrun_page: Control = await _mount(NETRUN)
	netrun_page.start_run(1)
	await get_tree().process_frame
	var s := RunManager.netrun
	assert_not_null(s)
	assert_true(s.is_waves(), "RunManager launches Waves netruns (combat_model waves)")
	var box: Control = netrun_page.find_child("WavesRouteBox", true, false)
	assert_not_null(box, "the route window carries the Waves notes")
	assert_not_null(box.find_child("FinalRack", true, false), "the final Rack's danger label, from launch")
	var fight_id: StringName = &""
	for id in s.available_nodes():
		if int(s.run.map.get_node(id)["type"]) == RC.InfilNodeType.ROUTER:
			fight_id = id
	netrun_page.enter_node(fight_id)
	assert_true(s.in_combat())
	await get_tree().process_frame  # the scene swap is deferred (no remove_child mid-signal)
	assert_true(_asked.has(WAVES), "the fight routes to the Waves scene")
	var page: WavesScene = await _mount(WAVES)
	assert_eq(page.fight.session, s.waves, "the S2 views host the netrun's own session")
	# a resume mid-fight lands on the same fight (the save is the Waves checkpoint)
	page.fight.end_turn()
	assert_true(RunManager.has_save())
	var hash_now := s.waves.state.state_hash() if s.waves != null else ""
	if s.waves != null:
		assert_true(RunManager.resume())
		assert_eq(RunManager.netrun.waves.state.state_hash(), hash_now, "resumed mid-fight on the same state")
		s = RunManager.netrun
		page = await _mount(WAVES)
	var guard := 0
	while s.waves != null and guard < 60:
		guard += 1
		var bot := WavesBot.make(s.waves_rules, WavesBot.Policy.GREEDY, NetrunWaves.fight_stream(BOT_SEED + guard))
		bot.play_turn(page.fight.session)
		page.fight.refresh()
		page.fight.acted.emit()
	assert_null(s.waves, "the netrun settled the fight")
	assert_false(s.in_combat())
	var cont: Button = page.find_child("Continue", true, false)
	assert_true(cont.visible, "CONTINUE once the fight is over")
	_asked.clear()
	cont.pressed.emit()
	await get_tree().process_frame
	assert_true(_asked.has(NETRUN), "back to the netrun page")
	assert_true(s.run.is_over() or [RunState.Phase.REWARD, RunState.Phase.MAP].has(s.run.phase))
