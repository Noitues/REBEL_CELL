extends GutTest
## F2 (PB-V2-004 P1/P2, screens + route): flow tests. B2 Continue mid-fight lands in the fight (the jack-in cover is running
## when the netrun page asks for the Waves scene: MO2's cover_switch refused it, leaving a blank netrun page).

const D := preload("res://tests/helpers/waves_netrun_driver.gd")
const NETRUN := "res://scenes/netrun_map/netrun_scene.tscn"
const SLOT := "gut_f2_screens"
const NetrunRouteScript := preload("res://scripts/ui/netrun_scene.gd")

var _asked: Array[String] = []
var _reduce: bool = false


func before_all() -> void:
	await StrayScene.clear(get_tree())
	_reduce = Settings.reduce_effects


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
	Motion.force_live = false
	if Settings.reduce_effects != _reduce:
		Settings.set_reduce_effects(_reduce)
	Fx.apply_settings()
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


## A real key press (the input pipeline).
func _key(code: Key, physical: bool = true) -> void:
	for pressed in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		if physical:
			e.physical_keycode = code
		e.pressed = pressed
		Input.parse_input_event(e)
	await _frames(2)


## B12: the OVERVIEW opens and closes with Z (its CLOSE [Z] label), and Esc closes it too.
func test_b12_z_closes_the_overview_its_label_names() -> void:
	var scene := await _netrun()
	assert_true(scene.toggle_route_overview(), "opens")
	await _frames(2)
	assert_not_null(scene.route_overview)
	await _key(KEY_Z)
	assert_null(scene.route_overview, "Z closes it")
	assert_true(scene.toggle_route_overview())
	await _frames(2)
	await _key(KEY_ESCAPE)
	assert_null(scene.route_overview, "Esc closes it")


## B12: a Terminal event's choices take their number keys (the Wellness Kiosk had no key to go on with).
func test_b12_event_choices_take_number_keys() -> void:
	var scene := await _netrun()
	var s: NetrunSession = RunManager.netrun
	DemoSetup.open_event(s, &"ev_wellness_kiosk")
	scene._show_current()
	await _frames(4)
	assert_eq(s.run.phase, RunState.Phase.EVENT)
	await _key(KEY_1)
	await _frames(3)
	assert_ne(s.run.phase, RunState.Phase.EVENT, "key 1 took the first choice")


## B6: after a pick the page holds (inert, dimmed) only while its offers fall; when it ends CONTINUE is live and Enter takes the lit
## sticker (MO2's "wait for the CARDS tick" never leaves the page held).
func test_b6_continue_and_enter_work_once_the_pick_has_landed() -> void:
	pending(TestScope.NO_FOCUS_REASON)  # FOCUS1: pins UI focus
	return
	var scene := await _netrun()
	if Settings.reduce_effects:
		Settings.set_reduce_effects(false)
	Fx.apply_settings()
	Motion.force_live = true
	var s: NetrunSession = RunManager.netrun
	DemoSetup.offer_loot(s, ["twist", "jam", "cache"])
	DemoSetup.offer_loot(s, ["twist", "jam", "cache"])
	scene._show_current()
	await _frames(3)
	scene.open_reward(0)
	await _frames(4)
	scene.choose_reward(1)
	var ended := await BoundedWait.until(get_tree(), func() -> bool: return not scene.loot_leaving(), 6.0)
	Motion.force_live = false
	assert_true(ended, "the page's hold ends")
	assert_eq(s.run.pending_rewards.size(), 1, "one offer left")
	await _frames(3)
	var page: Node = scene._panel
	assert_null(page.find_child("LootLeaving", true, false), "nothing blocks the page")
	scene.open_reward(0)
	await _frames(4)
	var go := scene._panel.find_child("Continue", true, false) as Button
	assert_not_null(go, "CONTINUE is on the page")
	assert_false(go.disabled)
	await _key(KEY_ENTER)
	await _frames(4)
	assert_eq(s.run.pending_rewards.size(), 0, "Enter took the lit sticker as CONTINUE does")



## B7: the Continue line's run number counts the netruns started (flatlined ones too), not the completed ones.
func test_b7_continue_line_run_number_counts_started_netruns() -> void:
	var title := preload("res://scripts/ui/title_scene.gd")
	assert_eq(title.current_run_number({"started": 13, "runs": 0, "in_run": false}), 14, "13 flatlined: the next is run 14, not run 1")
	assert_eq(title.current_run_number({"started": 3, "runs": 2, "in_run": true}), 3, "in a run: that run")
	RunManager.new_campaign(1, &"solace")
	RunManager.start_run()
	RunManager.autosave()
	var sm := RunManager.slot_summary(SLOT)
	assert_eq(int(sm["started"]), 1)
	assert_eq(title.current_run_number(sm), 1, "the saved run in progress is run 1")


## C8: MAP KEY pinned open folds back to its one line on Esc, its rows hidden and the box small (it stayed a big empty panel).
func test_c8_map_key_folds_back_after_esc() -> void:
	if Settings.reduce_effects:
		Settings.set_reduce_effects(false)
	Fx.apply_settings()
	Motion.force_live = true
	var area: Control = add_child_autofree(Control.new())
	area.size = Vector2(1280, 720)
	var legend := MapLegend.pin_key_line(area, &"solace")
	legend.use_site_markers(true)
	await _frames(3)
	var folded_h := legend.get_combined_minimum_size().y
	legend._on_hover_open()  # the pointer opens it
	await _frames(2)
	legend._on_key_pressed()  # a click pins it
	await BoundedWait.until(get_tree(), func() -> bool: return legend.fold_slide >= 1.0, 3.0)
	assert_true(legend.is_pinned())
	assert_gt(legend.get_combined_minimum_size().y, folded_h, "open is taller")
	await _key(KEY_ESCAPE)
	var done := await BoundedWait.until(get_tree(), func() -> bool: return not legend._grid.visible, 3.0)
	assert_true(done, "the rows hide when the fold ends")
	assert_false(legend.opened)
	assert_almost_eq(legend.get_combined_minimum_size().y, folded_h, 1.0, "back to the one line")
	assert_eq(legend.fold_slide, 1.0)
