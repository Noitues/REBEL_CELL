extends GutTest
## Found by the mouse that plays: a raid left in the middle was an engine error for each ribbon of fire that had gone before its owner.


func test_it_goes_quietly_when_its_ribbons_went_first() -> void:
	var part := RaidBoardBackfire.new()
	part.trails.free()
	part.jet.free()
	part.free()
	assert_engine_error_count(0, "nothing is asked of what is gone")


func test_ribbons_that_never_came_into_a_city_go_with_it() -> void:
	var part := RaidBoardBackfire.new()
	var trails: WeakRef = weakref(part.trails)
	var jet: WeakRef = weakref(part.jet)
	part.free()
	assert_null(trails.get_ref())
	assert_null(jet.get_ref())
