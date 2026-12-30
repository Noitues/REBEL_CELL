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


func test_a_fight_stands_still() -> void:
	var scene: Control = add_child_autofree(load(COMBAT).instantiate())
	scene.start_fight(&"triage_unit", 7)
	await _frames()
	await _stands(scene, func() -> String: return JSON.stringify(scene.engine.state().to_dict()), "fight")


func test_a_street_and_its_fight_stand_still() -> void:
	var scene: Control = add_child_autofree(load(NETRUN).instantiate())
	scene.start_run(1)
	await _frames()
	var run := func() -> String: return JSON.stringify(RunManager.netrun.run.to_dict())
	await _stands(scene, run, "street")
	scene.enter_node(RunManager.netrun.available_nodes()[0])
	await _frames()
	assert_same(scene.combat_scene.panels, scene.panels, "a run and its fight share one layer")
	assert_eq(scene.panels.mode_of.call(), &"fight")
	await _stands(scene, run, "a run's fight")


func test_the_city_stands_still() -> void:
	var scene: Control = add_child_autofree(load(HQ).instantiate())
	await _frames()
	await _stands(scene, func() -> String: return JSON.stringify(RunManager.campaign.to_dict()), "city")


func test_a_card_in_hand_stays_there() -> void:
	var scene: Control = add_child_autofree(load(COMBAT).instantiate())
	scene.start_fight(&"triage_unit", 7)
	await _frames()
	for i in scene.engine.state().hand.size():
		scene.select_card(i)
		if scene.selecting >= 0:
			break
	var held: int = scene.selecting
	assert_gt(held, -1, "a card is aimed")
	_key(KEY_C)
	_key(KEY_C)
	assert_eq(scene.selecting, held, "still aimed after a look")


func test_a_scene_change_lets_the_game_go() -> void:
	var scene: Control = add_child_autofree(load(COMBAT).instantiate())
	scene.start_fight(&"triage_unit", 7)
	await _frames()
	scene.open_settings()
	assert_true(get_tree().paused)
	RunManager.change_scene(RunManager.TITLE_SCENE)
	assert_false(get_tree().paused)
	assert_null(scene._settings_panel)
	scene.open_settings()
	scene.queue_free()
	await _frames()
	assert_false(get_tree().paused, "a scene that goes takes its panel along")


func test_a_press_while_it_closes_counts_at_once() -> void:
	Motion.force_live = true
	var scene: Control = add_child_autofree(load(HQ).instantiate())
	await _frames()
	scene.panels.open(&"crew")
	scene.panels.close()
	assert_true(scene.panels.standing(), "it lifts off")
	_key(KEY_H)
	assert_eq(scene.panels.current, &"hq", "H opens again at once")
	scene.panels.close()
	_key(KEY_F5)
	assert_false(scene.panels.standing(), "any press ends the closing")


func test_a_key_under_a_cover_is_kept() -> void:
	var e := InputEventKey.new()
	e.physical_keycode = KEY_C
	e.keycode = KEY_C
	e.pressed = true
	assert_true(PanelLayer.remember(e))
	var scene: Control = add_child_autofree(load(HQ).instantiate())
	await _frames()
	assert_eq(scene.panels.current, &"crew", "it opens once the scene can be seen")
	scene.panels.close()


func test_nothing_of_a_bar_stands_under_the_tabs() -> void:
	var place := PanelLayer.LOOK.tabs_at
	for path: String in [HQ, NETRUN]:
		var scene: Control = add_child_autofree(load(path).instantiate())
		if path == NETRUN:
			scene.start_run(1)
		scene.hud.set_theme_chip("FRONT", "4.0", 0)
		await _frames(6)
		assert_eq(scene.size, Vector2(1280, 720), "measured at the layout size")
		for c in scene.hud.find_children("*", "Control", true, false):
			var ctl := c as Control
			if not ctl.is_visible_in_tree() or ctl is Label and (ctl as Label).text.strip_edges() == "" or not (ctl is Button or ctl is Label or ctl is HudStats or ctl is ThemeChip or ctl is HeatGauge or ctl is VerbSticker):
				continue
			assert_false(ctl.get_global_rect().intersects(place), "%s: %s %s keeps clear of the tabs" % [path.get_file(), ctl.name, ctl.get_global_rect()])
	assert_true(Fx.avoid_rects(get_tree().root).has(place), "the SAVED stamp keeps clear of them too")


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
