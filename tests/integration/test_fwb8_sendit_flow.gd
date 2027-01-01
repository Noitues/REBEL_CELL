extends GutTest
## FWB8 (B3c) flow test: golden fight 01 through the scene's signals with the SEND IT playback ON (Motion.force_live): every SEND IT
## starts the playback (turn-start board first, input locked: a number key, a card pick and SEND IT do nothing), one Space press
## lands it (MotionSkip) on the core's end state, and the fight reaches golden 01's end. Playback OFF (headless, no force) is
## test_fwb7_fight_flow, unchanged.

const GOLDEN_01 := "res://tools/proto_web/export_fourwedge/golden/01_virus_intake_starter_greedy_s1.json"
const SCENE := "res://scenes/fw/fw_fight.tscn"

var _f: Dictionary = {}
var _live: bool = false


func before_all() -> void:
	_f = JSON.parse_string(FileAccess.get_file_as_string(GOLDEN_01))


func before_each() -> void:
	_live = Motion.force_live
	Motion.force_live = true


func after_each() -> void:
	Motion.force_live = _live


func _ctl() -> FwFightController:
	var deck := PackedStringArray()
	for k in _f["deck"]:
		deck.append(String(k))
	return FwFightController.start(String(_f["enemy"]), int(_f["seed"]), String(_f["family"]), String(_f["mode"]), deck)


func _space() -> InputEventKey:
	var ev := InputEventKey.new()
	ev.keycode = KEY_SPACE
	ev.physical_keycode = KEY_SPACE
	ev.pressed = true
	return ev


func test_golden_01_with_playback_on_skipped_reaches_the_golden_end() -> void:
	assert_true(Motion.animating(), "motion is on for this test")
	var screen: FwFightScreen = (load(SCENE) as PackedScene).instantiate()
	add_child_autofree(screen)
	await wait_physics_frames(2)
	screen.start(_ctl())
	var view: FwFightView = screen.view
	var ctl: FwFightController = screen.controller
	var sends: int = 0
	for i in (_f["steps"] as Array).size():
		var step: Dictionary = _f["steps"][i]
		if step.has("play"):
			view.number_key.emit(int(step["play"][0]), ctl.state.pos(int(step["play"][1]), ctl.content.cfg))
		else:
			var start_model: String = JSON.stringify(ctl.model())
			var turn := ctl.state.turn
			view.send_it_pressed.emit()
			sends += 1
			assert_true(view.is_playing(), "SEND IT %d plays" % sends)
			assert_not_null(ctl.playback, "the controller made the playback")
			assert_eq(JSON.stringify(view.wheel.state), start_model, "the playback starts on the turn-start board")
			assert_true(view.send_button.disabled, "SEND IT is off while it plays")
			assert_eq(view.header.shown["turn"], turn, "the calendar still says this turn")
			# input is locked while it plays
			var before: String = JSON.stringify(FwFight.digest(ctl.state))
			view.number_key.emit(0, 0)
			view.card_picked.emit(0)
			view.send_it_pressed.emit()
			assert_eq(JSON.stringify(FwFight.digest(ctl.state)), before, "nothing plays while SEND IT plays")
			assert_eq(ctl.picked, -1, "no card is picked while SEND IT plays")
			# one press lands it on the core's end state
			get_viewport().push_input(_space())
			assert_false(view.is_playing(), "a Space press lands the playback")
			if ctl.outcome() == "":
				assert_eq(JSON.stringify(view.wheel.state), JSON.stringify(ctl.model()), "the wheel ends on the core's end state")
			assert_eq(int(view.wheel.state["ours_owned"]), ctl.state.owned("P"), "and on its count")
			assert_eq(view.header.shown["turn"], ctl.state.turn, "the calendar turns with it")
			assert_eq(view.wheel.spin_deg, 0.0, "the wheel is at rest")
			assert_eq(view.wheel.scale, Vector2.ONE, "the camera is back")
		assert_true(_same(FwFight.digest(ctl.state), step["digest"]), "step %d with playback on" % (i + 1))
	assert_gt(sends, 0)
	assert_eq(ctl.outcome(), String(_f["end"]["outcome"]))
	assert_true(await BoundedWait.until(get_tree(), func() -> bool: return view.end_panel.visible, 3.0), "the button comes once the last playback has landed")


func test_playback_runs_to_its_end_on_its_own() -> void:
	var screen: FwFightScreen = (load(SCENE) as PackedScene).instantiate()
	add_child_autofree(screen)
	await wait_physics_frames(2)
	screen.start(_ctl())
	var view: FwFightView = screen.view
	var ctl: FwFightController = screen.controller
	var first: Dictionary = _f["steps"][0]
	view.number_key.emit(int(first["play"][0]), ctl.state.pos(int(first["play"][1]), ctl.content.cfg))
	view.send_it_pressed.emit()
	assert_true(view.is_playing())
	var tl: FwSenditTimeline = ctl.playback.timeline
	# step the player's clock by hand to just before the end: the spin's new board shows, then it lands by itself
	view.player.t = tl.total - 0.05
	view.player._process(0.01)
	assert_true(view.is_playing(), "still playing just before the end")
	assert_eq(JSON.stringify(view.wheel.state), JSON.stringify(ctl.model()), "after the spin the board is the core's")
	view.player._process(0.1)
	assert_false(view.is_playing(), "the playback lands at its end")


## Digest equality as test_fwb1_golden reads it.
func _same(a: Variant, b: Variant) -> bool:
	return JSON.parse_string(JSON.stringify(a)) == JSON.parse_string(JSON.stringify(b))
