extends GutTest
## G1 round 9 (tier fast): the streetlights come from the road graph (CityLampPlan), never from a scatter. Each kerb lamp stands on a street lot's edge, intersections get their corners,
## open ground gets none, the result is deterministic and sorted, and highway zones are empty of lamps.

func _street(i: int, j: int, ai: bool, aj: bool) -> Dictionary:
	return {"lot": Vector2i(i, j), "along_i": ai, "along_j": aj}


func _no(_i: int, _j: int) -> bool:
	return false


## A street along y at x = 5 (lots j 0..19) with a building row at x = 4.
func _line() -> Array:
	var streets: Array = []
	for j in 20:
		streets.append(_street(5, j, true, false))
	return streets


func _built_beside() -> Dictionary:
	var b := {}
	for j in 20:
		b[Vector2i(4, j)] = true
	return b


func test_kerb_lamps_stand_on_the_street_edge_beside_a_building() -> void:
	var lamps := CityLampPlan.lamps(_line(), [], _no, _no, 2, _built_beside(), 7)
	assert_gt(lamps.size(), 3)
	for q in lamps:
		assert_almost_eq(absf(q.x - 5.5), CityLampPlan.CURB, 0.001, "on the kerb, never on the centre line or in a lot interior")
		assert_lt(q.x, 5.5, "on the built side of the street")


func test_open_ground_gets_no_lamps() -> void:
	var lamps := CityLampPlan.lamps(_line(), [], _no, _no, 2, {Vector2i(40, 40): true}, 7)
	assert_eq(lamps.size(), 0, "a street through open ground stays dark")


func test_intersections_get_corner_lamps_when_built_up() -> void:
	var streets: Array = []
	var built := {}
	for k in 12:
		streets.append(_street(5 + 3 * k, 5, true, true))
		built[Vector2i(4 + 3 * k, 5)] = true
	var lamps := CityLampPlan.lamps(streets, [], _no, _no, 2, built, 3)
	assert_between(lamps.size(), 14, 26, "two opposite corners each, about 13 % out")
	for q in lamps:
		assert_almost_eq(absf(fposmod(q.x, 1.0) - 0.5), CityLampPlan.CURB, 0.001)
		assert_almost_eq(absf(q.y - 5.5), CityLampPlan.CURB, 0.001, "on a corner of the intersection lot")


func test_lamps_are_deterministic_sorted_and_not_a_lattice() -> void:
	var a := CityLampPlan.lamps(_line(), [], _no, _no, 2, _built_beside(), 7)
	var b := CityLampPlan.lamps(_line(), [], _no, _no, 2, _built_beside(), 7)
	assert_eq(a, b)
	for i in range(1, a.size()):
		assert_true(a[i - 1].y < a[i].y or (is_equal_approx(a[i - 1].y, a[i].y) and a[i - 1].x <= a[i].x))
	var c := CityLampPlan.lamps(_line(), [], _no, _no, 2, _built_beside(), 8)
	assert_ne(a, c, "another city seed breaks the pattern differently")
	var gaps := {}
	for i in range(1, a.size()):
		gaps[snappedf(a[i].y - a[i - 1].y, 0.05)] = true
	assert_gt(gaps.size(), 2, "spacing is jittered")


func test_bridge_rails_and_quay() -> void:
	var streets: Array = []
	for j in 20:
		streets.append(_street(5, j, true, false))
	var is_river := func(_i: int, j: int) -> bool: return j >= 5 and j < 15
	var lamps := CityLampPlan.lamps(streets, [], is_river, _no, 2, {}, 1)
	var rails := 0
	for q in lamps:
		if q.y >= 5.0 and q.y < 15.5 and absf(absf(q.x - 5.5) - CityLampPlan.RAIL) < 0.001:
			rails += 1
	assert_gt(rails, 2, "lamps on both rails of a bridge")
	var river: Array = [Vector2i(10, 3), Vector2i(10, 4)]
	var land := func(i: int, _j: int) -> bool: return i == 11
	var quay := CityLampPlan.quay(river, land, 1, 1)
	for q in quay:
		assert_between(q.x, 11.0, 11.5, "on the bank, inside the land lot")


func test_highway_zone_removes_lamps_and_image_marks_the_rest() -> void:
	var lamps := CityLampPlan.lamps(_line(), [], _no, _no, 1, _built_beside(), 7)
	var zone := CityLampPlan.highway_zone([Vector2i(5, 10)], 2)
	var kept := CityLampPlan.without(lamps, zone)
	assert_lt(kept.size(), lamps.size())
	for q in kept:
		assert_false(zone.has(Vector2i(floori(q.x), floori(q.y))))
	var img := CityLampPlan.image(kept, Rect2i(0, 0, 10, 20), 6.0, Vector2.ZERO, 3.0, 7)
	var on := 0
	for y in img.get_height():
		for x in img.get_width():
			if img.get_pixel(x, y).b > 0.5:
				on += 1
				assert_gte(img.get_pixel(x, y).a, CityLampPlan.INTENSITY_MIN - 0.01)
	assert_gt(on, 0)
	assert_lte(on, kept.size())
