extends GutTest
## What lies under the pointer is found in a table of the streets (`RaidBoardBars`): the same answers as looking at every street anew, wherever the
## camera is, and it is made only once while nothing moves.

const DIR := "res://tools/raid_board_lab/fixtures/"
const GRID := 24


func _open(raid: String) -> RaidBoardView:
	var view := RaidBoardView.new()
	add_child_autofree(view)
	view.size = Vector2(1920, 1080)
	view.open(RaidBoardModel.read(DIR + "raid_%s.json" % raid, RaidBoardCity.read(DIR + "city.json"), RaidBoardBook.read(DIR + "book.json")))
	return view


## As it was found before there was a table.
func _slow_bar(m: RaidBoardMarks, e: int) -> Vector2:
	var off_sites := func(p: Vector2) -> float:
		return m._site_grounds().reduce(func(least: float, g: Array) -> float: return minf(least, minf((g[0] as Vector2).distance_to(p) - float(g[1]), p.distance_to(p.clamp(g[2].position, g[2].end)) + m.look.site_px * m.k() if (g[2] as Rect2).has_area() else INF)), INF)
	var mid := m.model.middle(e)
	var at := mid[0]
	var clear := (m.look.site_px + m.look.barrier_px * 0.5 + RaidBoardBars.GAP) * m.k()
	var most := minf(off_sites.call(m.stage.pixel(at)), clear)
	var best := 0.0
	var line := m.model.course(e)
	if most < clear:
		for i in range(1, line.size()):
			var steps := maxi(1, ceili(line[i - 1].distance_to(line[i]) / RaidBoardBars.STEP))
			for j in steps + 1:
				var p := line[i - 1].lerp(line[i], float(j) / steps)
				if minf(p.distance_to(line[0]), p.distance_to(line[-1])) < RaidBoardBars.STEP:
					continue
				var off := minf(off_sites.call(m.stage.pixel(p)), clear)
				if off > most or (off == most and p.distance_to(mid[0]) < best):
					most = off
					best = p.distance_to(mid[0])
					at = p
	return m.stage.pixel(at)


func _same(view: RaidBoardView, said: String) -> void:
	var m := view.marks
	var most := m.hands._reach() * RaidBoardHands.CATCH_STREET
	var bars: Array[Vector2] = []
	for e in (m.model.data["streets"] as Array).size():
		bars.append(_slow_bar(m, e))
	var wrong := 0
	var hits := 0
	for x in GRID:
		for y in GRID:
			var p := Vector2(x + 0.5, y + 0.5) / GRID * view.size
			var best := -1
			var near := most
			for e in bars.size():
				if bars[e].distance_to(p) < near:
					near = bars[e].distance_to(p)
					best = e
			wrong += int(m.hands._street(p) != best)
			hits += int(best >= 0)
	assert_eq(wrong, 0, said)
	assert_gt(hits, 0, "%s: streets lie under the grid" % said)


func test_the_same_street_as_without_the_table_wherever_the_camera_is() -> void:
	for raid: String in ["middle", "last"]:
		var view := _open(raid)
		_same(view, raid)
		var c := view.stage.camera
		c.ortho *= 0.6
		_same(view, raid + ", closer")
		c.target += Vector3(30, 0, -20)
		_same(view, raid + ", moved")
		c.yaw_deg += 12.0
		_same(view, raid + ", turned")
		c.fov_deg = 30.0
		_same(view, raid + ", in perspective")


func test_the_table_is_kept_while_nothing_moves_and_made_anew_when_the_camera_does() -> void:
	var view := _open("last")
	var first := view.marks.bar_at(3)
	view.marks.hands.hold(RaidBoardHands.WALL)
	view.marks.hands.aim(view.size * 0.3)
	assert_true(is_same(first, view.marks.bar_at(3)), "kept")
	view.stage.camera.ortho *= 0.9
	assert_false(is_same(first, view.marks.bar_at(3)), "the camera moved")
