extends GutTest
## Raid board, package 6 From above, and sites (CRUSH, ROADBLOCK FOR GOOD, FREIGHT, MARKET, MARKET DAY, HARBOR, RADIO).
## Its cue lists and numbers are in content/config/raid_shots/above.tres.

const SHOTS := preload("res://content/config/raid_shots/above.tres")


func test_its_lists_are_whole_and_on_the_board() -> void:
	assert_true(RaidBoardView.LOOK.shot_files.has(SHOTS), "the look knows the file")
	assert_eq(RaidBoardCues.faults(SHOTS.lists), [] as Array[String])
	for key: StringName in SHOTS.lists:
		assert_eq(RaidBoardView.LOOK.list(key), SHOTS.lists[key], "%s stands in no other file" % key)
