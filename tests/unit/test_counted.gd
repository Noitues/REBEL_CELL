extends GutTest
## Counted: one of a thing is singular in every text.


func test_one_is_singular_and_every_other_number_is_not() -> void:
	assert_eq(Counted.of(1, "run"), "1 run")
	assert_eq(Counted.of(0, "run"), "0 runs")
	assert_eq(Counted.of(2, "run"), "2 runs")
	assert_eq(Counted.of(-1, "credit"), "-1 credit")
	assert_eq(Counted.of(1, "RUN"), "1 RUN")
	assert_eq(Counted.of(4, "RUN"), "4 RUNS", "capitals stay capitals")
	assert_eq(Counted.of(1, "way on", "ways on"), "1 way on")
	assert_eq(Counted.of(3, "way on", "ways on"), "3 ways on")
	assert_eq(Counted.word(1, "ENTRY", "ENTRIES"), "ENTRY")
