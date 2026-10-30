extends GutTest
## S2 flow test for the Waves fight lab: the scene loads, and a seeded Router, Elite and Rack are each played to a win or a
## loss through the WavesFight controller with simulated key input (number keys, Tab, Enter, Space, Z). Every play and END
## TURN the controller compared with its preview matched (preview == result), and the views drew the final state.

const LAB := preload("res://tools/design_lab/waves_lab.tscn")
const STEP_CAP := 900


func _key(code: int, shift: bool = false) -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = true
	e.shift_pressed = shift
	return e


func _play_fight(lab: Node, node_index: int, seed_value: int) -> void:
	lab._node_pick.select(node_index)
	lab._seed_box.value = seed_value
	lab.restart_fight()
	var fight: WavesFight = lab.fight
	var bot := RandomNumberGenerator.new()
	bot.seed = seed_value * 31 + 7
	var steps := 0
	while not fight.session.is_over() and steps < STEP_CAP:
		steps += 1
		var roll := bot.randi_range(0, 9)
		if roll < 6 and not fight.session.state.hand.is_empty():
			fight._unhandled_input(_key(KEY_1 + bot.randi_range(0, fight.session.state.hand.size() - 1)))
			if fight.armed >= 0:
				for t in bot.randi_range(0, 2):
					fight._unhandled_input(_key(KEY_TAB))
				fight._unhandled_input(_key(KEY_ENTER))
				if fight.armed >= 0:
					fight._unhandled_input(_key(KEY_ESCAPE))
		elif roll == 6 and fight.session.can_rewind():
			fight._unhandled_input(_key(KEY_Z))
		else:
			fight._unhandled_input(_key(KEY_SPACE))
	assert_true(fight.session.is_over(), "fight %d seed %d ended" % [node_index, seed_value])
	assert_true(fight.session.status() != WavesResolver.Status.ONGOING)
	assert_gt(fight.previews_checked, 0, "previews were compared")
	assert_eq(fight.preview_mismatches, 0, "preview == result on every played turn")
	assert_eq(fight.spinner.state, fight.session.state, "the wheel shows the final state")


func test_scene_loads_and_three_fights_play_to_an_end() -> void:
	var lab: Node = LAB.instantiate()
	add_child_autofree(lab)
	await get_tree().process_frame
	assert_not_null(lab.fight)
	assert_true(ResourceLoader.exists(WavesLookData.CONFIG_PATH))
	assert_eq(load(WavesLookData.CONFIG_PATH).validate().size(), 0)
	for i in 3:
		_play_fight(lab, i, i + 1)
	# Rewind never crosses the draw: after a rewind the hand is the turn's drawn hand.
	lab._node_pick.select(0)
	lab.restart_fight()
	var hand_before: Array = lab.fight.session.state.hand.duplicate()
	var plays: Array[WavesAction] = lab.fight.session.legal_plays()
	if not plays.is_empty():
		lab.fight.play(plays[0])
	lab.fight.rewind()
	assert_eq(lab.fight.session.state.hand, hand_before)


## S7 (coordinator call, GDD 9.5): Q / W / E pick next turn's SET step, the same key again returns to printed, and
## Shift+1..6 toggles soak on that tower slice, all from the keyboard.
func test_set_and_soak_have_keys() -> void:
	var lab: Node = LAB.instantiate()
	add_child_autofree(lab)
	await get_tree().process_frame
	lab._node_pick.select(0)
	lab._seed_box.value = 1
	lab.restart_fight()
	var fight: WavesFight = lab.fight
	var choices := WavesResolver.set_choices(fight.session.state, fight.rules)
	var vals: PackedInt32Array = fight.rules.config.set_steps
	var idx := vals.find(choices[0]) if not choices.is_empty() else -1
	if idx >= 0:
		fight._unhandled_input(_key(WavesFight.SET_KEYS[idx]))
		assert_eq(fight.end_set, vals[idx], "the key sets the step")
		fight._unhandled_input(_key(WavesFight.SET_KEYS[idx]))
		assert_eq(fight.end_set, -1, "again: back to printed")
	var soaks := WavesResolver.soak_slices(fight.session.state, fight.rules)
	if not soaks.is_empty():
		fight._unhandled_input(_key(KEY_1 + soaks[0], true))
		assert_true(fight.end_soak.has(soaks[0]), "Shift+N marks slice N to soak")
		fight._unhandled_input(_key(KEY_1 + soaks[0], true))
		assert_false(fight.end_soak.has(soaks[0]), "again: unmarked")
	assert_eq(fight.armed, -1, "Shift+N never arms a card")
