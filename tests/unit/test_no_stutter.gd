extends GutTest
## What kept a flight waiting and is not done any more: a city nobody sees works nothing out, and a link the camera flies past is drawn only where it is in sight.

const FAR := 1.0e6


func test_a_city_nobody_sees_builds_nothing_until_it_is_shown() -> void:
	var page := Control.new()
	page.visible = false
	add_child_autofree(page)
	var city := NeonCity.new()
	page.add_child(city)
	assert_true(city._asleep, "hidden from the start")
	page.visible = true
	assert_false(city._asleep, "it wakes when it is seen")
	page.visible = false
	assert_false(city._asleep, "and stays as it is from then on")


func test_only_what_is_in_sight_of_an_endless_link_is_drawn() -> void:
	var over := StreetRouteOverlay.new()
	autofree(over)
	over.size = Vector2(1280, 720)
	var short := PackedVector2Array([Vector2(100, 100), Vector2(900, 500)])
	assert_true(over._fits(short), "a link on the screen is drawn whole")
	var long := PackedVector2Array([Vector2(640, 360), Vector2(FAR, 360)])
	assert_false(over._fits(long))
	var seen := over._in_sight(long)
	assert_eq(seen.size(), 1)
	assert_eq(seen[0][0], Vector2(640, 360), "it begins where it did")
	assert_almost_eq(seen[0][-1].x, 1280.0 + StreetRouteOverlay.ROUND, 1.0, "and ends just out of sight")
	assert_true(over._in_sight(PackedVector2Array([Vector2(FAR, 0), Vector2(FAR, 700)])).is_empty())


func test_the_next_scene_is_ready_when_nobody_asked_for_it() -> void:
	assert_true(RunManager.is_warm("res://scenes/none.tscn"), "nothing to wait for")
