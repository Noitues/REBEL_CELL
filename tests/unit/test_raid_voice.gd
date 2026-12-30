extends GutTest
## Raid board, package 5 Voice and dark (trap_orders, trap_dark, STAMPEDE, BOOMERANG, BLIND PANIC, MUTINY).
## Its cue lists and numbers are in content/config/raid_shots/voice.tres.

const SHOTS := preload("res://content/config/raid_shots/voice.tres")


func test_its_lists_are_whole_and_on_the_board() -> void:
	assert_true(RaidBoardView.LOOK.shot_files.has(SHOTS), "the look knows the file")
	assert_eq(RaidBoardCues.faults(SHOTS.lists), [] as Array[String])
	for key: StringName in SHOTS.lists:
		assert_eq(RaidBoardView.LOOK.list(key), SHOTS.lists[key], "%s stands in no other file" % key)
