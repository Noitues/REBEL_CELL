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


## A camera at 0 that looks along z.
class Ahead extends RouteRig:
	func to_screen(p: Array, _at: NetrunPose = null) -> Vector2:
		return Vector2(640, 360) + Vector2(p[0], p[1]) / p[2] * 500.0


## Found by the mouse that plays: with something of the World before it such a link was still searched px by px, and CONTINUE in the run at their HQ
## stood still for minutes.
func test_what_hides_an_endless_link_is_looked_for_only_in_sight() -> void:
	var over := StreetRouteOverlay.new()
	autofree(over)
	over.size = Vector2(1280, 720)
	var rig := Ahead.new()
	autofree(rig)
	over.rig = rig
	var asked := [0]
	over.behind = func(p: Vector3) -> bool:
		asked[0] += 1
		return p.x / p.z > 0.4  # right of 840 px
	var path := [[0.0, 0.0, 10.0], [100.0, 0.0, 0.00001]]
	var line := PackedVector2Array([rig.to_screen(path[0]), rig.to_screen(path[1])])
	assert_false(over._fits(line))
	var piece := PencilShapes.resample(over._in_sight(line)[0], 4.0)
	var seen := over._seen_parts(path, piece, true)
	assert_lt(asked[0], 2000)
	assert_eq(seen.size(), 1)
	assert_almost_eq(seen[0][0].x, 640.0, 1.0)
	assert_almost_eq(seen[0][-1].x, 840.0, 10.0, "it ends where something hides it")
