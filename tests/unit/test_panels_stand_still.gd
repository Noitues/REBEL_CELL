extends GutTest
## The stand-still of the panels always within reach (docs/storyboards/transitions/group_panels.md, section 5), per mode: opened in the
## middle of something, left open for three seconds, closed: the same state, the same moment, and no press leaks through.

const COMBAT := "res://scenes/combat/combat_scene.tscn"
const NETRUN := "res://scenes/netrun_map/netrun_scene.tscn"
const HQ := "res://scenes/hq/hq_scene.tscn"
const OPEN_S := 3.0
## Presses that do something in a mode when they reach it.
const LOUD: Array[int] = [KEY_1, KEY_2, KEY_Q, KEY_E, KEY_X, KEY_Z, KEY_R, KEY_TAB, KEY_SPACE, KEY_ENTER, KEY_M]


func before_each() -> void:
	AudioDirector.muted = true
	RunManager.save_slot = "gut_test_panels_still"
	RunManager.scene_switching_enabled = false
	RunManager.delete_save()
	RunManager.reset()
	RunManager.new_campaign(1)


func after_each() -> void:
	assert_false(get_tree().paused, "nothing leaves the tree standing")
	GameClock.go(get_tree())
	Motion.force_live = false
	PanelLayer.wanted = &""
	RunManager.delete_save()
	DirAccess.remove_absolute(RunManager.profile_path())
	RunManager.save_slot = RunManager.DEFAULT_SLOT
	RunManager.reset()
	RunManager.scene_switching_enabled = true
	AudioDirector.muted = false


func _frames(n: int = 3) -> void:
	for i in n:
		await get_tree().process_frame


func _key(code: int) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.keycode = code
		e.pressed = down
		get_viewport().push_input(e, true)


func _click(at: Vector2) -> void:
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = at
		e.global_position = at
		e.pressed = down
		get_viewport().push_input(e, true)


## Opens the panels over `scene` in the middle of a motion, presses everything, closes, and compares.
func _stands(scene: Control, snapshot: Callable, where: String) -> void:
	var fired := [0]
	var moved := Node2D.new()
	scene.add_child(moved)
	var tw := moved.create_tween()
	tw.tween_property(moved, "position:x", 100.0, 2.0)
	# fixed-wait-ok: nothing waits for it: it must stand still under the panel
	get_tree().create_timer(2.0, false).timeout.connect(func() -> void: fired[0] += 1)
	await _frames(6)
	var before := String(snapshot.call())
	_key(KEY_C)
	var layer: PanelLayer = scene.panels
	assert_eq(layer.current, &"crew", "%s: C opens CREW" % where)
	assert_true(get_tree().paused, "%s: the tree stands" % where)
	var x := moved.position.x
	var clock := GameClock.msec()
	assert_between(x, 0.01, 99.0, "%s: opened in the middle of a motion" % where)
	for k in LOUD:
		_key(k)
		await get_tree().process_frame
	var stirred := await BoundedWait.until(get_tree(), func() -> bool: return moved.position.x != x or GameClock.msec() != clock or fired[0] != 0, OPEN_S)
	assert_false(stirred, "%s: nothing of the game stirs while it is open" % where)
	assert_eq(layer.current, &"crew", "%s: a key of the game closes nothing" % where)
	_key(KEY_H)
	assert_eq(layer.current, &"hq", "%s: H turns over without closing" % where)
	assert_true(get_tree().paused, "%s: the game never runs in between" % where)
	assert_eq(moved.position.x, x, "%s: the motion stood" % where)
	assert_eq(GameClock.msec(), clock, "%s: the game's clock stood" % where)
	assert_eq(fired[0], 0, "%s: a timer of the game stood" % where)
	_click(Vector2(640, 716))  # beside everything: it closes, and counts for nothing else
	assert_eq(layer.current, &"", "%s: a press beside closes" % where)
	assert_false(get_tree().paused, "%s: the game goes on" % where)
	assert_almost_eq(float(GameClock.msec()), float(clock), 60.0, "%s: from the same moment" % where)
	assert_eq(String(snapshot.call()), before, "%s: the same state" % where)
	await _frames(4)
	assert_gt(moved.position.x, x, "%s: the motion goes on" % where)
	assert_lt(moved.position.x, 100.0, "%s: from where it stood, not from its end" % where)


## `rc_time` takes this number off TIME, which runs on under the paused tree.
func test_the_shaders_are_told_how_long_the_game_stood() -> void:
	assert_eq(ProjectSettings.get_setting("shader_globals/%s" % GameClock.SHADER_STOOD)["value"], 0.0, "0 where nobody sets it: a lab")
	assert_eq(GameClock.of_shaders(1500, 1.0), 1.5)
	assert_eq(GameClock.of_shaders(1500, 2.0), 3.0, "a raid shown twice as fast: so does TIME run")
	var told := GameClock.shaders_stood()
	GameClock.stop(get_tree())
	var clock := GameClock.msec()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_eq(GameClock.msec(), clock)
	GameClock.go(get_tree())
	assert_gt(GameClock.shaders_stood(), told)
	told = GameClock.shaders_stood()
	GameClock.go(get_tree())
	assert_eq(GameClock.shaders_stood(), told, "it ran already: nothing to take off")
