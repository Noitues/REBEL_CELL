extends GutTest
## What looks ahead beside the picture says the same as on the thread that plays, and leaves the raid alone.

const RAID := "res://tests/fixtures/raid_b/raids/campaign_5_3.json"
const When := RaidBOutlook.When


func test_beside_the_picture_it_is_the_same() -> void:
	var judge := RaidBJudge.new()
	var f: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(RAID))
	var raid := RaidB.open(judge.order_of(f), judge.ground, RaidBJudge.RULES)
	var other := RaidB.open(judge.order_of(f), judge.ground, RaidBJudge.RULES)
	var aside := RaidBAside.new()
	var stopped := 0
	for m: Array in f["moves"]:
		var events: Array[Dictionary] = []
		judge.move(raid, m, events)
		var same: Array[Dictionary] = []
		judge.move(other, m, same)
		if raid.state.phase == RaidBState.Phase.DONE:
			break
		var when := When.STEP if m[0] == "step" else When.START if m[0] == "start" else When.RUN if raid.state.phase == RaidBState.Phase.RUN else When.NEVER
		var was := JSON.stringify(RaidBTold.of(raid.state))
		var there := raid.beside()
		aside.ask(func() -> RaidBOutlook: return there.outlook(when, events))
		# this thread goes on asking the raid itself meanwhile
		var reach := raid.reach()
		var got: RaidBOutlook = aside.finish().value
		raid.take(got)
		var want := other.outlook(when, same)
		assert_eq(got.reach, reach)
		assert_eq(got.ahead.value, want.ahead.value)
		assert_eq(got.burns, want.burns)
		assert_eq(str(RaidBTold.stops(got.stops)), str(RaidBTold.stops(want.stops)))
		assert_eq(JSON.stringify(RaidBTold.of(raid.state)), was)
		stopped += got.stops.size()
	assert_gt(stopped, 0)


func test_only_the_newest_question_waits() -> void:
	var aside := RaidBAside.new()
	assert_null(aside.finish())
	var gate := Semaphore.new()
	aside.ask(func() -> int:
		gate.wait()
		return 1)
	aside.ask(func() -> int: return 2)
	aside.ask(func() -> int: return 3)
	assert_null(aside.take())
	gate.post()
	var first := aside.finish()
	assert_eq(first.value, 1)
	assert_false(aside.is_newest(first))
	var last := aside.finish()
	assert_eq(last.value, 3)
	assert_true(aside.is_newest(last))
	assert_false(aside.is_busy())
