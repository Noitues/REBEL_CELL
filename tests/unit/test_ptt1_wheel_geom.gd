extends GutTest
## PTT1b: the sketch wheel's brickwork. Every segment of ring 2 and up overlaps exactly 2 segments of the ring inside it, and the shared
## arc of each pair is a real arc inside both segments.

const Geom := preload("res://tools/b_capture/ptt1/wheel_geom.gd")


func test_every_outer_segment_overlaps_exactly_two_inner() -> void:
	assert_true(Geom.COUNTS.size() >= 2, "a core and at least two rings")
	for ring in range(1, Geom.COUNTS.size()):
		for idx in Geom.COUNTS[ring]:
			assert_eq(Geom.overlaps(ring, idx).size(), 2, "ring %d segment %d overlaps exactly 2 inner segments" % [ring, idx])


func test_ring_zero_sits_on_the_core() -> void:
	assert_true(Geom.overlaps(0, 0).is_empty())


func test_shared_arc_lies_in_both_segments() -> void:
	for ring in range(1, Geom.COUNTS.size()):
		for idx in Geom.COUNTS[ring]:
			for j in Geom.overlaps(ring, idx):
				var arc: Array[float] = Geom.shared_arc(ring, idx, j)
				assert_eq(arc.size(), 2, "ring %d seg %d x inner %d has a shared arc" % [ring, idx, j])
				assert_gt(arc[1] - arc[0], 0.0)
				assert_lte(arc[1] - arc[0], minf(Geom.pitch(ring), Geom.pitch(ring - 1)) + 0.001)


func test_rings_do_not_collide() -> void:
	assert_lt(Geom.CORE_R, Geom.RING_R0[0])
	for ring in Geom.COUNTS.size():
		assert_lt(Geom.RING_R0[ring], Geom.RING_R1[ring])
		if ring > 0:
			assert_lt(Geom.RING_R1[ring - 1], Geom.RING_R0[ring])


func test_three_segments_per_ring_turned_half_a_segment() -> void:
	for ring in Geom.COUNTS.size():
		assert_eq(Geom.COUNTS[ring], 3, "ring %d has 3 segments" % ring)
		if ring > 0:
			assert_almost_eq(fposmod(Geom.OFFSETS[ring] - Geom.OFFSETS[ring - 1], Geom.pitch(ring)), Geom.pitch(ring) * 0.5, 0.001, "ring %d is turned half a segment" % ring)
