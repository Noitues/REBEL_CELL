extends GutTest
## Critic r1 (raid_08 / raid_10): the stop marks' chips are laid in route order and never overlap each other or an
## earlier stop's mark; a crowded chip moves deterministically (sideways, then under its ring) and stays on the board.


func _layer(anchors: Array) -> RaidStopMarksLayer:
	var l: RaidStopMarksLayer = autofree(RaidStopMarksLayer.new())
	l.board = Rect2(0, 0, 800, 600)
	var roles: Array = [RaidStopMarks.TARGET, RaidStopMarks.THEN, RaidStopMarks.END]
	var st: Array[Dictionary] = []
	for i in anchors.size():
		var a: Vector2 = anchors[i]
		st.append({"id": "S%d" % i, "i": i, "role": roles[mini(i, roles.size() - 1)], "state": RaidStopMarks.NEXT, "on": true,
			"anchor": a, "c": a, "r_px": 20.0, "parts": [], "hq": false})
	l.stops = st
	return l


func test_close_stops_get_chips_that_do_not_overlap() -> void:
	var l: RaidStopMarksLayer = _layer([Vector2(400, 300), Vector2(410, 340), Vector2(395, 380)])
	var at: Array[Vector2] = l.label_centres()
	for i in at.size():
		var ri := Rect2(at[i] - l.label_size(l.stops[i]) * 0.5, l.label_size(l.stops[i]))
		assert_true(l.board.encloses(ri), "chip %d stays on the board" % i)
		for j in range(i + 1, at.size()):
			var rj := Rect2(at[j] - l.label_size(l.stops[j]) * 0.5, l.label_size(l.stops[j]))
			assert_false(ri.intersects(rj), "chips %d and %d do not overlap" % [i, j])
	assert_eq(l.label_centres(), at, "the same stops lay the same chips")


func test_a_lone_stop_keeps_its_chip_over_its_ring() -> void:
	var l: RaidStopMarksLayer = _layer([Vector2(400, 300)])
	var sz: Vector2 = l.label_size(l.stops[0])
	assert_eq(l.label_centres()[0], l.label_centre(l.stops[0], sz), "no crowding: the chip stands over its ring")
