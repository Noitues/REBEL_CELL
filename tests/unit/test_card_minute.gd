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
