extends GutTest
## The table a player sends from their own computer (`CardMinute`): its numbers are what their names say.

func test_a_line_tells_the_usual_the_slow_and_the_jerks() -> void:
	var took: Array[float] = []
	for i in 198:
		took.append(10.0)
	took.append(40.0)
	took.append(80.0)
	var line := CardMinute.line_of("city", took, 7.5, 355, 306).split(" ", false)
	assert_eq(Array(line), ["city", "95.2", "10.0", "40.0", "80.0", "2", "7.5", "355", "306"])


func test_one_picture_is_enough_for_a_line() -> void:
	var took: Array[float] = [20.0]
	assert_eq(Array(CardMinute.line_of("raid", took, 1.0, 2, 3).split(" ", false)), ["raid", "50.0", "20.0", "20.0", "20.0", "0", "1.0", "2", "3"])


func test_a_jerk_tells_when_it_came_and_how_its_time_was_spent() -> void:
	var list := JerkList.new(33.4)
	assert_eq(list.tell("city").size(), 0, "no jerks, no lines")
	var plain := {"game": 1.0, "draw": 2.0, "rest": 3.0, "card": 4.0, "processor": 5.0, "late": 0, "beside": 0, "draws": 0, "nodes": 0, "video": 0.0}
	for i in JerkList.TOLD + 2:
		list.jerks.append(plain.merged({"at": 3.5 + i * 0.1, "ms": 40.0 + i}, true))
	list.jerks.append(plain.merged({"at": 1.25, "ms": 5000.0, "draw": 4990.0, "late": 2}, true))
	var told := list.tell("city")
	assert_eq(told[0], "city: 13 jerks. In which second how many: 1: 1, 3: 5, 4: 7")
	assert_eq(told.size(), 1 + JerkList.TOLD, "the longest only")
	assert_string_contains(told[1], "at   1.25 s  5000.0 ms: game 1.0, draw 4990.0, rest 3.0")
	assert_string_contains(told[1], "programs waited for 2")
	assert_string_contains(told[2], "51.0 ms")
