extends GutTest
## The same as test_raid_b_raid for the raids that take long: late ones, with many roadblocks to try for RUN's stops.

const FOLDER := "res://tests/fixtures/raid_b/raids_long"


func test_every_long_raid_is_the_browsers() -> void:
	var judge := RaidBJudge.new()
	var files := DirAccess.get_files_at(FOLDER)
	assert_gt(files.size(), 5)
	for name in files:
		judge.play(FOLDER.path_join(name))
	assert_gt(judge.moves, 100)
	assert_eq("\n".join(judge.wrong), "")
