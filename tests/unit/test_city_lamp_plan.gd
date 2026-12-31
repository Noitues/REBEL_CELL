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
		built[Vector2i(4 + 3 * k, 6)] = true
	var lamps := CityLampPlan.lamps(streets, [], _no, _no, 2, built, 3)
	assert_eq(lamps.size(), 12 * 4, "all four corners of every built-up intersection")
	for q in lamps:
		assert_almost_eq(absf(fposmod(q.x, 1.0) - 0.5), CityLampPlan.CURB, 0.001)
		assert_almost_eq(absf(q.y - 5.5), CityLampPlan.CURB, 0.001, "on a corner of the intersection lot")


func test_lamps_form_a_line_along_each_built_kerb_and_are_deterministic() -> void:
	var a := CityLampPlan.lamps(_line(), [], _no, _no, 2, _built_beside(), 7)
	var b := CityLampPlan.lamps(_line(), [], _no, _no, 2, _built_beside(), 7)
	assert_eq(a, b)
	assert_eq(a.size(), 20 * 2, "two lamps per lot on the built kerb: the lamps merge into a continuous line")
	for i in range(1, a.size()):
		assert_true(a[i].y > a[i - 1].y or (a[i].y == a[i - 1].y and a[i].x >= a[i - 1].x), "sorted by (y, x)")
		assert_almost_eq(a[i].y - a[i - 1].y, 0.5, 0.001, "evenly spaced along the kerb")


func test_brightness_drifts_smoothly_and_outages_dim() -> void:
	var lamps := CityLampPlan.lamps(_line(), [], _no, _no, 2, _built_beside(), 7)
	var img := CityLampPlan.image(lamps, Rect2i(0, 0, 10, 20), 6.0, Vector2.ZERO, 3.0, 7, 0.45)
	var vals: Array[float] = []
	for q in lamps:
		vals.append(CityLampPlan.intensity(7, q, 0.45))
	for i in range(1, vals.size()):
		assert_lt(absf(vals[i] - vals[i - 1]), 0.2, "neighbouring lamps agree (no speckle)")
	var dim := 0
	for q in lamps:
		var px := img.get_pixel(floori(q.x * 2.0), floori(q.y * 2.0))
		if px.b > 0.5 and px.a < 0.2:
			dim += 1
	assert_gt(dim, 0, "some lots are in an outage (dim, not removed)")
	assert_lt(dim, lamps.size() / 2)
	var scaled := CityLampPlan.image(lamps, Rect2i(0, 0, 10, 20), 6.0, Vector2.ZERO, 3.0, 7, 0.45, {Vector2i(5, 3): 0.5})
	assert_lte(scaled.get_pixel(11, 7).a, img.get_pixel(11, 7).a + 0.001, "a dimmer street scales its lamps down")


func test_bridge_belongs_to_a_street_and_no_quay() -> void:
	var streets: Array = []
	for j in 30:
		streets.append(_street(5, j, true, false))
	var is_river := func(_i: int, j: int) -> bool: return j >= 12 and j < 18
	var built := {}
	for j in 30:
		if j < 10 or j >= 20:
			built[Vector2i(6, j)] = true
	var lamps := CityLampPlan.lamps(streets, [], is_river, _no, 1, built, 1)
	var on_bridge := 0
	for q in lamps:
		if q.y >= 12.0 and q.y < 18.0:
			on_bridge += 1
	assert_eq(on_bridge, 12, "a bridge carries a string of lamps: 2 per lot on each of both rails")
	var far := CityLampPlan.lamps(streets, [], is_river, _no, 1, {Vector2i(6, 0): true}, 1)
	var rails := {}
	for q in far:
		if q.y >= 12.0 and q.y < 18.0:
			rails[snappedf(q.x, 0.01)] = true
	assert_eq(rails.size(), 2, "both rails, even far from buildings: a bridge that carries a street is lit")


func test_plaza_edges_are_sparse_and_need_a_building() -> void:
	var plaza: Array = [Vector2i(20, 20), Vector2i(21, 20), Vector2i(22, 20), Vector2i(23, 20), Vector2i(24, 20), Vector2i(25, 20), Vector2i(26, 20), Vector2i(27, 20)]
	var open := CityLampPlan.lamps([], plaza, _no, _no, 2, {Vector2i(0, 0): true}, 3, 4)
	assert_eq(open.size(), 0, "a plaza with no building beside it stays dark")
	var built := {}
	for p: Vector2i in plaza:
		built[p + Vector2i(0, 1)] = true
	var some := CityLampPlan.lamps([], plaza, _no, _no, 2, built, 3, 4)
	var dense := CityLampPlan.lamps([], plaza, _no, _no, 2, built, 3, 1)
	assert_lt(some.size(), dense.size() + 1)
	assert_lte(some.size(), 2, "sparse: one per 4 lots at most")


func test_intensity_is_seeded_in_the_configured_range() -> void:
	var lo := 1.0
	var hi := 0.0
	for i in 200:
		var v := CityLampPlan.intensity(5, Vector2(i * 0.37, i * 0.11), 0.3)
		lo = minf(lo, v)
		hi = maxf(hi, v)
		assert_eq(v, CityLampPlan.intensity(5, Vector2(i * 0.37, i * 0.11), 0.3), "deterministic")
	assert_gte(lo, 0.3)
	assert_lt(lo, 0.4, "spreads over the range")
	assert_gt(hi, 0.9)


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
				assert_gte(img.get_pixel(x, y).a, 0.0)
	assert_gt(on, 0)
	assert_lte(on, kept.size())
