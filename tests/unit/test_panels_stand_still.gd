extends GutTest
## The clock the panels always within reach stop (GameClock), as the shaders are told of it. The stand-still of the game itself, per mode:
## tests/integration/test_panels_port.gd.


func before_each() -> void:
	AudioDirector.muted = true
	RunManager.save_slot = "gut_test_panels_still"
	RunManager.scene_switching_enabled = false
	RunManager.delete_save()
	RunManager.reset()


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
