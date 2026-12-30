extends GutTest
## How a run ends (storyboards D3 DOWN, D4 TAKEN): the flow of each ending from the rules' outcome to the verb that goes home,
## and the rule that a played edge, a skipped one and one under reduce effects all land on the same picture.

const NETRUN := "res://scenes/netrun_map/netrun_scene.tscn"


func before_each() -> void:
	Motion.force_live = false
	AudioDirector.muted = true
	RunManager.save_slot = "gut_run_end_stage"
	RunManager.scene_switching_enabled = false
	RunManager.delete_save()
	RunManager.reset()


func after_each() -> void:
	Motion.force_live = false
	Fx._set_jacking(false)
	Dialogue.clear()
	AudioDirector.muted = false
	RunManager.delete_save()
	DirAccess.remove_absolute(RunManager.profile_path())
	RunManager.save_slot = RunManager.DEFAULT_SLOT
	RunManager.reset()
	RunManager.scene_switching_enabled = true


func _frames(n: int = 3) -> void:
	for i in n:
		await get_tree().process_frame


func _netrun() -> Control:
	var holder: Control = add_child_autofree(Control.new())
	holder.size = Vector2(1280, 720)
	var net: Control = load(NETRUN).instantiate()
	holder.add_child(net)
	net.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	net.new_campaign(1)
	net.start_run(1)
	await _frames()
	return net


func _ended(kind: String) -> Control:
	var net := await _netrun()
	DemoSetup.end_run(RunManager.netrun, kind)
	net._show_current()
	await _frames()
	return net


## A lost runner's frame holds nothing but the blank print; one who came home keeps their face.
func _check_print(stage: RunEndStage, empty: bool) -> void:
	assert_eq(stage.print_is_empty(), empty, "%s: the print is %s" % [stage.edge, "empty" if empty else "not empty"])
	var blank := stage.photo.portrait as GradientTexture1D
	if not empty:
		assert_null(stage.photo.portrait, "nothing lies over the drawn face")
		return
	assert_not_null(blank, "the blank print lies over the drawn face")
	if blank != null:
		var tone := RunEndLookData.shipped().empty_print
		assert_eq(blank.gradient.colors, PackedColorArray([tone, tone]), "one flat tone")


func test_a_won_run_says_taken_and_goes_home() -> void:
	var net := await _ended("completed")
	var stage: RunEndStage = net.run_end
	assert_eq(stage.edge, RunEndStage.TAKEN)
	assert_true(stage.word.visible and stage.photo.visible and stage.verb.visible, "the end state shows at once without motion")
	assert_eq(stage.photo.caption, RunManager.netrun.run.operative.name, "the photo is the runner's")
	assert_eq(StringName(stage.photo.subject["class_id"]), RunManager.netrun.run.operative.class_id, "and their class's face")
	_check_print(stage, false)
	assert_false(stage.waiting(), "nothing to wait for")
	assert_false(stage.verb.disabled)
	stage.verb.pressed.emit()
	await _frames()
	assert_null(RunManager.netrun, "TO THE CITY leaves the run")


func test_a_run_lost_outside_a_fight_says_down_without_a_wait() -> void:
	var net := await _ended("died")
	var stage: RunEndStage = net.run_end
	assert_eq(stage.edge, RunEndStage.DOWN_STREET)
	_check_print(stage, true)
	assert_false(stage.waiting())
	assert_true(stage.verb.visible)
	assert_string_contains(stage.photo.tooltip_text, RunManager.netrun.run.operative.name, "the numbers are on hover over the photo")


func test_a_lost_fight_waits_then_falls() -> void:
	var net := await _netrun()
	net.enter_node(RunManager.netrun.available_nodes()[0])
	await BoundedWait.until(get_tree(), func() -> bool: return net.combat_scene != null, 5.0)
	net._demo_combat_end("lose")
	await BoundedWait.until(get_tree(), func() -> bool: return net.run_end != null, 8.0)
	var stage: RunEndStage = net.run_end
	assert_not_null(stage, "the lost fight brings the stage up")
	if stage == null:
		return
	assert_eq(stage.edge, RunEndStage.DOWN)
	assert_true(stage.waiting(), "the player reads the lost fight")
	assert_not_null(net.combat_scene, "the fight still stands")
	assert_false(stage.print_is_empty(), "their face is still there while the player reads")
	assert_false(net.combat_scene.continue_shown(), "the fight offers the dead no next step")
	assert_false(stage.verb.visible)
	stage.go_on()
	await _frames()
	assert_false(stage.waiting())
	assert_null(net.combat_scene, "the fight is gone")
	assert_true(stage.verb.visible, "and the way home is there")
	_check_print(stage, true)


func test_played_and_skipped_end_the_same() -> void:
	var look := RunEndLookData.shipped()
	for edge: StringName in [RunEndStage.TAKEN, RunEndStage.DOWN_STREET]:
		var pictures: Array = []
		for skip in [false, true]:
			var stage: RunEndStage = add_child_autofree(RunEndStage.new())
			stage.setup(edge, null, {"class_id": &"breaker", "id": &"op", "name": "HEX"}, {"from": 6, "to": 14, "max": 100})
			if not skip:
				for i in 25:
					stage.seek(look.length(edge) * float(i) / 25.0)
			stage.complete_motion()
			pictures.append([stage.photo.position, stage.photo.scale, stage.photo.rotation_degrees, stage.word.scale, stage.verb.modulate.a,
				stage.gauge.heat, stage.gauge.owed, stage.position])
		assert_eq(pictures[0], pictures[1], "%s: one end state" % edge)
		assert_eq([pictures[1][5], pictures[1][6]], [6, 8], "%s: the Heat line waits at the old Heat with this run's part hatched" % edge)


func test_a_press_ends_the_edge() -> void:
	Motion.force_live = true
	var stage: RunEndStage = add_child_autofree(RunEndStage.new())
	stage.setup(RunEndStage.TAKEN, null, {"class_id": &"breaker", "id": &"op", "name": "HEX"}, {"from": 6, "to": 14, "max": 100})
	watch_signals(stage)
	stage.play()
	assert_true(stage.motion_running())
	stage.complete_motion()
	assert_false(stage.motion_running())
	assert_signal_emitted(stage, "rested")
	assert_signal_not_emitted(stage, "verb_pressed", "the press that ends it does nothing else")


func test_the_look_is_sound() -> void:
	var look := RunEndLookData.shipped()
	assert_eq(Array(look.validate()), [])
	assert_almost_eq(look.length(RunEndStage.TAKEN), 2.2, 0.001)
	assert_almost_eq(look.length(RunEndStage.DOWN), 3.6, 0.001)
	assert_almost_eq(look.length(RunEndStage.DOWN_STREET), 2.5, 0.001)


func test_our_ground_goes_dark_from_the_outside_in_and_the_hq_last() -> void:
	var campaign := CityLabCampaign.new()
	var city: CityViewStage = add_child_autofree(CityViewStage.new(load(CityViewLookData.CONFIG_PATH) as CityViewLookData))
	city.size = Vector2(1280, 720)
	city.open(CityLabCampaign.city, CityLabCampaign.MAP, campaign.from, campaign.to, city.size)
	var ground := LastGround.new(city, campaign.model(), RunEndLookData.shipped())
	var order := ground.order()
	assert_eq(order.size(), campaign.ours.size(), "every district of ours")
	assert_eq(order[-1], CityViewModel.HOME, "the HQ is the last one")
	for i in order.size():
		assert_eq(ground.power(i, 0.0), 1.0, "all burn at first")
		assert_eq(ground.power(i, 1.0), 0.0, "all are dark in the end")
		if i > 0:
			assert_gte(ground.power(i, 0.5), ground.power(i - 1, 0.5), "never dark before one that lies farther out")
	for edge: StringName in [LastLightsStage.LAST, LastLightsStage.STOP]:
		var ends: Array = []
		for skip in [false, true]:
			var lights: LastLightsStage = add_child_autofree(LastLightsStage.new())
			lights.setup(edge, ground, [{"class_id": &"breaker", "id": &"a", "name": "HEX"}, {"class_id": &"breaker", "id": &"b", "name": "JAX"}] as Array[Dictionary])
			watch_signals(lights)
			if not skip:
				for i in 20:
					lights.seek(RunEndLookData.shipped().length(edge) * i / 20.0)
			lights.complete_motion()
			assert_signal_emitted(lights, "rested")
			ends.append([lights.row.get_child(0).get(&"position"), lights.clock(), ground.home()])
		assert_eq(ends[0], ends[1], "%s: played and skipped end the same" % edge)
