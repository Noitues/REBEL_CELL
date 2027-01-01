extends GutTest
## The sentences the board says before a click. The facts in them are compared with the browser's in test_raid_b_raid.

const RAID := "res://tests/fixtures/raid_b/raids/alone_212_1.json"


func test_a_warning_says_what_a_roadblock_spoils_and_changes_nothing() -> void:
	var judge := RaidBJudge.new()
	var f: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(RAID))
	var raid := RaidB.open(judge.order_of(f), judge.ground, RaidBJudge.RULES)
	var shorter := 0
	var missed := 0
	for i: int in f["moves"].size():
		var events: Array[Dictionary] = []
		judge.move(raid, f["moves"][i], events)
		var s := raid.state
		var was := JSON.stringify(RaidBTold.of(s))
		for q: Array in f["then"][i]["asks"]:
			if q[0] == "shorter" and not q[3].is_empty():
				var first := s.units[int(q[3][0][0])]
				assert_string_starts_with(RaidBWarnings.of_block(s, int(q[1]), int(q[2])), "%s: %d shorter" % [RaidBNames.unit(first), q[3][0][1]])
				shorter += 1
			if q[0] == "missedShut" and not q[2].is_empty():
				var t := RaidBTraps.at(s, int(q[2][0]))
				var said := RaidBWarnings.of_shut(s, int(q[1]))
				assert_string_starts_with(said, "Nobody would pass any more: ")
				assert_string_contains(said, s.rules.trap_titles[t.kind])
				missed += 1
		assert_eq(JSON.stringify(RaidBTold.of(s)), was)
	assert_gt(shorter, 0)
	assert_gt(missed, 0)
