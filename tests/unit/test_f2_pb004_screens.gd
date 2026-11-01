extends GutTest
## F2 (PB-V2-004 P1/P2, screens + route): flow tests. B2 Continue mid-fight lands in the fight (the jack-in cover is running
## when the netrun page asks for the Waves scene: MO2's cover_switch refused it, leaving a blank netrun page).

const D := preload("res://tests/helpers/waves_netrun_driver.gd")
const NETRUN := "res://scenes/netrun_map/netrun_scene.tscn"
const SLOT := "gut_f2_screens"
const NetrunRouteScript := preload("res://scripts/ui/netrun_scene.gd")

var _asked: Array[String] = []


func before_all() -> void:
	await StrayScene.clear(get_tree())


func before_each() -> void:
	AudioDirector.muted = true
	RunManager.save_slot = SLOT
	RunManager.scene_switching_enabled = false
	RunManager.delete_save()
	RunManager.reset()
	RunManager.focus_corp_override = &"solace"
	_asked.clear()
	SignalBus.scene_change_requested.connect(_on_scene)


func after_each() -> void:
	NetrunRouteScript.force_street_error = ""
	if SignalBus.scene_change_requested.is_connected(_on_scene):
		SignalBus.scene_change_requested.disconnect(_on_scene)
	Fx._set_jacking(false)
	Fx.transition_rect.color.a = 0.0
	RunManager.delete_save()
	DirAccess.remove_absolute(RunManager.profile_path())
	RunManager.focus_corp_override = &""
	RunManager.save_slot = RunManager.DEFAULT_SLOT
	RunManager.reset()
	RunManager.scene_switching_enabled = true
	AudioDirector.muted = false


func _on_scene(path: String) -> void:
	_asked.append(path)


func _frames(n: int = 4) -> void:
	for i in n:
		await get_tree().process_frame


## B2: a save made mid-fight, resumed while the jack-in cover runs (Continue from the title): the netrun page hands over to the
## Waves scene at once instead of staying blank.
func test_b2_continue_mid_fight_hands_over_to_the_fight_under_the_jack_cover() -> void:
	RunManager.new_campaign(2, &"solace")
	var s := RunManager.start_run()
	var n := 0
	while not s.run.is_over() and s.run.phase != RunState.Phase.COMBAT and n < D.STEP_CAP:
		n += 1
		if not D.play_step(s, WavesBot.Policy.GREEDY, 4):
			break
	assert_eq(s.run.phase, RunState.Phase.COMBAT, "a fight is entered")
	assert_eq(RunManager.autosave(), OK)
	RunManager.campaign = null
	RunManager.netrun = null
	assert_true(RunManager.resume())
	assert_true(RunManager.has_active_run())
	Fx._set_jacking(true)  # the jack-in cover (Continue -> go_to_netrun) is running
	var holder: Control = add_child_autofree(Control.new())
	holder.size = Vector2(1280, 720)
	var scene: Control = load(NETRUN).instantiate()
	holder.add_child(scene)
	await _frames()
	assert_true(_asked.has(RunManager.WAVES_SCENE), "the fight scene was asked for: %s" % [_asked])


func _netrun() -> Control:
	NetrunRouteScript.force_street_error = "test seam: no street"
	var holder: Control = add_child_autofree(Control.new())
	holder.size = Vector2(1280, 720)
	var scene: Control = load(NETRUN).instantiate()
	holder.add_child(scene)
	scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scene.new_campaign(1)
	scene.start_run(1)
	await _frames()
	return scene


## B3 / C2: a room the current room does not link to says why (the prompt line), a pickable one restores the prompt.
func test_b3_a_room_that_cannot_be_picked_says_why() -> void:
	var scene := await _netrun()
	var s: NetrunSession = RunManager.netrun
	var open: Array = s.available_nodes()
	assert_false(open.is_empty())
	var other := ""
	for n in s.run.map.all_nodes():
		var id := String(n["id"])
		if not open.has(StringName(id)) and id != String(s.run.current_node_id) and not s.run.visited.has(StringName(id)):
			other = id
			break
	assert_ne(other, "", "a room that is not linked from here exists")
	assert_eq(scene.route_blocked_reason(String(open[0])), "", "a pickable room needs no reason")
	assert_eq(scene.route_blocked_reason(""), "")
	var why: String = scene.route_blocked_reason(other)
	assert_true(why.begins_with("NOT LINKED FROM HERE"), why)
	assert_true(why.contains("keys 1"), why)
	scene._route_prompt = Label.new()
	scene.add_child(scene._route_prompt)
	scene.route_hint(other)
	assert_eq(scene._route_prompt.text, why, "the prompt line shows it")
	scene.route_hint(String(open[0]))
	assert_eq(scene._route_prompt.text, scene.tr(NetrunRouteScript.STREET_PROMPT), "a pickable room restores the prompt")
	if s.run.current_node_id != &"":
		assert_true(scene.route_blocked_reason(String(s.run.current_node_id)).begins_with("YOU ARE HERE"))
