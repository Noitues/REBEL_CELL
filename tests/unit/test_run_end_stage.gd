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
	DemoSetup.walk(RunManager.netrun, RunManager.netrun.run.map.layer_count())
	assert_eq(RunManager.netrun.run.current_node_id, RunManager.netrun.run.map.final_node_id(), "the run stands at its TARGET")
	DemoSetup.end_run(RunManager.netrun, kind)
	net._show_current()
	await BoundedWait.until(get_tree(), func() -> bool: return net.run_end != null, 20.0)  # its street stands first
	await _frames()
	return net


## A lost runner's photo is dim and crossed out; one who came home keeps theirs whole.
func _check_print(stage: RunEndStage, crossed: bool) -> void:
	assert_eq(stage.photo.crossed, 1.0 if crossed else 0.0, "%s: the photo is %s" % [stage.edge, "crossed out" if crossed else "whole"])


func test_a_won_run_says_taken_and_goes_home() -> void:
	var net := await _ended("completed")
	var stage: RunEndStage = net.run_end
	assert_eq(stage.edge, RunEndStage.TAKEN)
	assert_true(stage.word.visible and stage.photo.visible and stage.verb.visible, "the end state shows at once without motion")
	assert_eq(stage.photo.caption, RunManager.netrun.run.operative.name, "the photo is the runner's")
	assert_eq(stage.photo.class_id, RunManager.netrun.run.operative.class_id, "and their class's face")
	_check_print(stage, false)
	assert_false(stage.waiting(), "nothing to wait for")
	var place := stage.place as EndWorld
	assert_not_null(place, "it is seen in the run's street")
	if place != null:
		var room: Dictionary = net.street_view.data.rooms()[String(RunManager.netrun.run.current_node_id)]
		assert_eq(place.room_id, String(room["bay"]), "the room is the run's own, also when the street stands one behind")
		assert_false(place.house.is_empty(), "so the house that changes hands is found")
	assert_false(stage.verb.disabled)
	stage.verb.grab_focus()
	assert_false(stage.verb.sticker.focus_halo, "no outline on a sticker, its corner peels")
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
	_check_print(stage, false)  # not before the player has read the fight
	assert_false(net.combat_scene.continue_shown(), "the fight offers the dead no next step")
	assert_false(stage.verb.visible)
	stage.go_on()
	await _frames()
	assert_false(stage.waiting())
	assert_null(net.combat_scene, "the fight is gone")
	assert_true(stage.verb.visible, "and the way home is there")
	assert_eq(Dialogue.default_owner(), stage, "what is said stands under the Heat line")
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
				stage.gauge.heat, stage.gauge.add, stage.photo.crossed, stage.position])
		assert_eq(pictures[0], pictures[1], "%s: one end state" % edge)
		assert_eq([int(pictures[1][5]), pictures[1][6]], [6, 8], "%s: the Heat line waits at the old Heat with this run's part hatched" % edge)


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


func test_the_pressed_verb_goes_once_and_ends_at_once_when_skipped() -> void:
	Motion.force_live = true
	var stage: RunEndStage = add_child_autofree(RunEndStage.new())
	stage.setup(RunEndStage.TAKEN, null, {"class_id": &"breaker", "id": &"op", "name": "HEX"}, {"from": 6, "to": 14, "max": 100})
	stage.complete_motion()
	watch_signals(stage)
	stage.verb.pressed.emit()
	assert_true(stage.verb.motion_running(), "it lifts and slams")
	stage.verb.pressed.emit()
	assert_signal_emit_count(stage, "verb_pressed", 1, "a second press asks for nothing again")
	stage.verb.complete_motion()
	assert_false(stage.verb.motion_running())
	assert_eq(stage.verb.sticker.scale, Vector2.ONE, "down on the wall")


func test_the_look_is_sound() -> void:
	var look := RunEndLookData.shipped()
	assert_eq(Array(look.validate()), [])
	assert_almost_eq(look.length(RunEndStage.TAKEN), 2.2, 0.001)
	assert_almost_eq(look.length(RunEndStage.DOWN), 3.6, 0.001)
	assert_almost_eq(look.length(RunEndStage.DOWN_STREET), 2.5, 0.001)


func test_our_ground_goes_dark_from_the_outside_in_and_the_hq_last() -> void:
	var campaign := CityLabCampaign.new()
	var city: World = add_child_autofree(World.new())
	city.size = Vector2(1280, 720)
	city.open(CityLabCampaign.CITY, CityLabCampaign.MAP, campaign.from, campaign.to, city.size)
	city.set_places(campaign.model())
	city.stand(Vector3(500, 300, 400))
	var fell := city.shown()
	var ground := LastGround.new(city, campaign.model(), RunEndLookData.shipped())
	ground.rise(0.0)
	assert_true(city.shown().same_as(fell), "the rise starts where the run ended, without a jump")
	ground.rise(1.0)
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
			ends.append([(lights.row.get_child(0) as Control).position.snappedf(0.01), lights.clock(), ground.home().snappedf(0.01)])
		assert_eq(ends[0], ends[1], "%s: played and skipped end the same" % edge)


## The safety net: the photo falls with the fight, is pulled back to where it was and never crossed out; the word is gone and says what it cost.
func test_the_safety_net_pulls_the_photo_back() -> void:
	var look := RunEndLookData.shipped()
	var pictures: Array = []
	for skip in [false, true]:
		var stage: RunEndStage = add_child_autofree(RunEndStage.new())
		stage.setup(RunEndStage.NET, null, {"class_id": &"breaker", "id": &"op", "name": "HEX"}, {"from": 6, "to": 14, "max": 100})
		var row: Dictionary = look.times["net"]
		stage.seek(float(row["slip"][0]))
		var stood := stage.photo.position
		if not skip:
			stage.seek(float(row["pull"][0]))
			assert_gt(stage.photo.position.y, stood.y + stage.size.y * 0.3, "it falls with the fight")
			for i in 25:
				stage.seek(look.length(RunEndStage.NET) * float(i) / 25.0)
		stage.complete_motion()
		assert_almost_eq(stage.photo.position.distance_to(stood), 0.0, 0.5, "and stands where it stood")
		assert_eq(stage.photo.crossed, 0.0, "nobody is lost")
		assert_false(stage.word.visible, "DOWN fell on")
		assert_true(stage.caught.visible)
		var picture := [stage.photo.position.snappedf(0.01), stage.photo.scale, snappedf(stage.photo.rotation_degrees, 0.01), stage.caught.position.snappedf(0.01),
			stage.caught.scale, stage.verb.modulate.a]  # a Control that is moved often drifts by a ten-thousandth of a pixel
		pictures.append(picture)
	assert_eq(pictures[0], pictures[1], "one end state")


## Enter presses the one button there is, though nothing takes the focus.
func test_enter_goes_on_and_then_leaves() -> void:
	var stage: RunEndStage = add_child_autofree(RunEndStage.new())
	stage.setup(RunEndStage.NET, null, {"class_id": &"breaker", "id": &"op", "name": "HEX"}, {"from": 6, "to": 14, "max": 100})
	watch_signals(stage)
	stage.play()
	assert_true(stage.waiting())
	assert_null(get_viewport().gui_get_focus_owner(), "nothing takes the focus")
	_enter()
	await _frames()
	assert_false(stage.waiting(), "CONTINUE")
	assert_signal_not_emitted(stage, "verb_pressed")
	_enter()
	await _frames()
	assert_signal_emitted(stage, "verb_pressed", "TO THE CITY")


func _enter() -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = KEY_ENTER
		e.pressed = down
		get_viewport().push_input(e)
