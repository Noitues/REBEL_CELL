extends GutTest
## The slow-burn raid in the game's own rules is the browser's raid, move by move (tests/fixtures/raid_b/raids, written by
## tools/raid_b/raid_record.js; for more raids see tools/raid_b/compare_raid.gd).

const FOLDER := "res://tests/fixtures/raid_b/raids"

static var judge: RaidBJudge = null


func before_all() -> void:
	judge = RaidBJudge.new()


func after_all() -> void:
	judge = null


func test_every_raid_is_the_browsers() -> void:
	var files := DirAccess.get_files_at(FOLDER)
	assert_gt(files.size(), 5)
	for name in files:
		judge.play(FOLDER.path_join(name))
	assert_gt(judge.moves, 100)
	assert_eq("\n".join(judge.wrong), "")


## Without this a judge that sees nothing would pass everything.
func test_the_judge_sees_a_difference() -> void:
	var f: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FOLDER.path_join("alone_1_2.json")))
	f["then"][3]["was"]["ev"] = 1
	var path := "user://raid_b_judge.json"
	FileAccess.open(path, FileAccess.WRITE).store_string(JSON.stringify(f))
	var other := RaidBJudge.new()
	other.play(path)
	DirAccess.remove_absolute(path)
	assert_eq(other.wrong.size(), 1)
	assert_string_contains(other.wrong[0], "ev is")


## A look ahead shares the raid's lists: whoever changes one in place instead of replacing it changes the raid itself.
func test_looking_ahead_leaves_the_raid_as_it_is() -> void:
	var f: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FOLDER.path_join("campaign_5_3.json")))
	var raid := RaidB.open(judge.order_of(f), judge.ground, RaidBJudge.RULES)
	var changed := PackedInt32Array()
	for i: int in f["moves"].size():
		var events: Array[Dictionary] = []
		judge.move(raid, f["moves"][i], events)
		if raid.state.phase != RaidBState.Phase.RUN:
			continue
		var was := JSON.stringify(RaidBTold.of(raid.state))
		var c := raid.state.copy()
		for x in RaidBTargets.ready(c):
			RaidBSpring.spring(c, x)
		for k in 12:
			RaidBWalk.advance(c)
		if JSON.stringify(RaidBTold.of(raid.state)) != was:
			changed.append(i)
	assert_eq(changed, PackedInt32Array())
