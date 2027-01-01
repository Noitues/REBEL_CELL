extends GutTest
## FWB19 (designer 2026-12-09 ruling 3): the end panel is the VICTORY / DEFEAT stencil stamp. The timeline is the kit's (no typed timings),
## a win and a loss both show it, one press lands its final frame (MotionSkip), and the end button still starts the next fight.

const GOLDEN_01 := "res://tools/proto_web/export_fourwedge/golden/01_virus_intake_starter_greedy_s1.json"
const SCENE := "res://scenes/fw/fw_fight.tscn"

var _live: bool = false
var _f: Dictionary = {}


func before_all() -> void:
	_f = JSON.parse_string(FileAccess.get_file_as_string(GOLDEN_01))


func before_each() -> void:
	_live = Motion.force_live
	Motion.force_live = true


func after_each() -> void:
	Motion.force_live = _live


func _space() -> InputEventKey:
	var ev := InputEventKey.new()
	ev.keycode = KEY_SPACE
	ev.physical_keycode = KEY_SPACE
	ev.pressed = true
	return ev


func _screen() -> FwFightScreen:
	var deck := PackedStringArray()
	for k in _f["deck"]:
		deck.append(String(k))
	var screen: FwFightScreen = (load(SCENE) as PackedScene).instantiate()
	add_child_autofree(screen)
	await wait_physics_frames(2)
	screen.start(FwFightController.start(String(_f["enemy"]), int(_f["seed"]), String(_f["family"]), String(_f["mode"]), deck))
	return screen


func test_the_timeline_comes_from_the_kit_and_ends_on_the_painted_word() -> void:
	var m: Dictionary = FwEndStampTimeline.motion()
	assert_false(m.is_empty(), "end_stamp_motion.json is in the kit")
	assert_almost_eq(float(m["total_s"]), 1.0, 0.0001)
	assert_almost_eq(float(m["stamp"]["angle_deg"]), -7.0, 0.0001)
	var s0: Dictionary = FwEndStampTimeline.state_at(m, "VICTORY", 0.0)
	assert_eq(float(s0["paint"][0]) + float(s0["paint"][1]) + float(s0["paint"][2]), 0.0, "no paint at 0")
	assert_almost_eq(float(s0["sheet_alpha"]), 0.0, 0.0001, "the stencil comes in at 0")
	var mid: Dictionary = FwEndStampTimeline.state_at(m, "VICTORY", 0.45)
	assert_gt(float(mid["paint"][0]), 0.99, "coat 1 is on by 0.45")
	assert_gt(float(mid["paint"][2]), 0.0, "coat 3 is going on")
	assert_lt(float(mid["paint"][2]), 1.0)
	assert_true(bool(mid["sheet_visible"]) and not bool(mid["peeling"]), "the stencil sits down, not yet peeling")
	var peel: Dictionary = FwEndStampTimeline.state_at(m, "DEFEAT", 0.8)
	assert_true(bool(peel["peeling"]), "peeling at 0.8")
	var end: Dictionary = FwEndStampTimeline.state_at(m, "DEFEAT", 1.0)
	assert_eq(float(end["paint"][0]) + float(end["paint"][1]) + float(end["paint"][2]), 3.0, "all three coats on at 1.0")
	assert_false(bool(end["sheet_visible"]), "the stencil is gone at 1.0")


func test_defeat_colours_are_a_kit_param_red_by_default_blue_the_alternative() -> void:
	var m: Dictionary = FwEndStampTimeline.motion()
	assert_eq(FwEndStampTimeline.default_defeat_palette(), "red")
	var blue: PackedStringArray = FwEndStampTimeline.paints(m, "DEFEAT", "blue")
	var red: PackedStringArray = FwEndStampTimeline.paints(m, "DEFEAT", "red")
	assert_eq(blue, FwEndStampTimeline.paints(m, "DEFEAT"))
	assert_ne(blue, red)
	assert_eq(FwEndStampTimeline.paints(m, "VICTORY", "red"), FwEndStampTimeline.paints(m, "VICTORY"), "VICTORY never takes the DEFEAT palette")


func test_a_win_shows_the_stamp_a_press_lands_it_and_the_button_continues() -> void:
	var screen: FwFightScreen = await _screen()
	var view: FwFightView = screen.view
	var ctl: FwFightController = screen.controller
	for step: Dictionary in _f["steps"]:
		if step.has("play"):
			view.number_key.emit(int(step["play"][0]), ctl.state.pos(int(step["play"][1]), ctl.content.cfg))
		else:
			view.send_it_pressed.emit()
			if view.is_playing():
				get_viewport().push_input(_space())
	assert_eq(ctl.outcome(), String(_f["end"]["outcome"]))
	var stamp: FwEndStamp = view.end_stamp
	assert_false(view.end_panel.visible, "the button waits: it lies where SEND IT was")
	assert_true(stamp.visible, "the stamp shows")
	assert_eq(stamp.word, "VICTORY" if ctl.outcome() == "win" else "DEFEAT")
	assert_true(stamp.is_running(), "the stamp plays once the playback has landed")
	get_viewport().push_input(_space())
	assert_false(stamp.is_running(), "a press lands the final frame")
	assert_almost_eq(stamp.t, 1.0, 0.0001)
	assert_true(stamp.visible, "the painted word stays")
	assert_true(await BoundedWait.until(get_tree(), func() -> bool: return view.end_panel.visible, 3.0), "then it is there")
	view.end_button.pressed.emit()
	assert_false(stamp.visible, "a new fight clears the stamp")
	assert_false(view.end_panel.visible)


func test_a_loss_shows_defeat_and_skips_to_the_final_frame() -> void:
	var screen: FwFightScreen = await _screen()
	var view: FwFightView = screen.view
	view.show_hud({"outcome": "lose", "hand": [], "end_sub": ""})
	var stamp: FwEndStamp = view.end_stamp
	assert_true(stamp.visible)
	assert_eq(stamp.word, "DEFEAT")
	assert_true(stamp.is_running())
	assert_true(view.wheel.state["bare"], "nothing is written on the ring any more")
	assert_true(await BoundedWait.until(get_tree(), func() -> bool: return not view.overlay.out.is_empty(), 3.0), "our wedges go out one after another")
	get_viewport().push_input(_space())
	assert_false(stamp.is_running())
	assert_almost_eq(stamp.t, 1.0, 0.0001)
	view.show_hud({"outcome": "lose", "hand": [], "end_sub": ""})
	assert_false(stamp.is_running(), "a repeated hud does not restart the stamp")


func test_without_motion_the_stamp_shows_its_final_frame_at_once() -> void:
	Motion.force_live = false
	var screen: FwFightScreen = await _screen()
	screen.view.show_hud({"outcome": "win", "hand": [], "end_sub": ""})
	assert_true(screen.view.end_stamp.visible)
	assert_false(screen.view.end_stamp.is_running())
	assert_almost_eq(screen.view.end_stamp.t, 1.0, 0.0001)
