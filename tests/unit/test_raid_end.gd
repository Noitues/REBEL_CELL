extends GutTest
## How a raid ends (tier fast): the house at the site. It gets a lot clear of every street of the raid, the same one each time; its floors
## show a share of the HQ, never none or all by rounding.

const DIR := "res://tools/raid_board_lab/fixtures/"
const RAIDS := ["burned", "found", "stay", "last", "middle", "first", "wall", "turn", "cut"]

static var _city: RaidBoardCity


func before_all() -> void:
	_city = RaidBoardCity.read(DIR + "city.json")


func after_all() -> void:
	_city = null


func _model(raid: String) -> RaidBoardModel:
	return RaidBoardModel.read(DIR + "raid_%s.json" % raid, _city)


func test_every_site_has_a_lot_beside_its_streets() -> void:
	var look: RaidBoardLookData = RaidBoardView.LOOK
	for raid: String in RAIDS:
		var m := _model(raid)
		for g: Dictionary in m.data["targets"]:
			var size := RaidBoardHouse.ground_of(g["kind"])
			var lot := RaidBoardLot.find(m, int(g["corner"]), look, size, RaidBoardHouse.LOOK.set_back)
			assert_not_null(lot, "%s: %s has a lot" % [raid, g["name"]])
			if lot == null:
				continue
			assert_eq(RaidBoardLot.find(m, int(g["corner"]), look, size, RaidBoardHouse.LOOK.set_back).ring, lot.ring, "the same lot again")
			for i in (m.data["streets"] as Array).size():
				if m.data["streets"][i]["kind"] != "tunnel":
					assert_true(Geometry2D.intersect_polyline_with_polygon(m.course(i), lot.ring).is_empty(), "%s: street %d does not run through it" % [raid, i])


func test_the_house_shows_a_share_as_whole_floors() -> void:
	var house: RaidBoardHouse = autofree(RaidBoardHouse.new())
	house.build(RaidBoardHouse.HQ, "HQ")
	assert_eq(house.floor_share(0.0), 0.0)
	assert_eq(house.floor_share(1.0), 1.0)
	assert_gt(house.floor_share(0.01), 0.0, "a little is never nothing")
	assert_lt(house.floor_share(0.99), 1.0, "nearly all is never all")
	assert_almost_eq(house.floor_share(0.83), 7.0 / 8.0, 0.001, "83 % is seven of eight floors")


func test_every_kind_of_site_has_its_house() -> void:
	for kind: String in RaidBoardHouse.LOOK.trade:
		var house: RaidBoardHouse = autofree(RaidBoardHouse.new())
		house.build(kind, "STAR MAST")
		house.turn(RaidBoardHouse.Light.AMBER, RaidBoardHouse.Light.COLD, 0.5)
		assert_gt((house.get_node("Body") as MeshInstance3D).mesh.get_surface_count(), 0, kind)


func _report() -> RaidBoardReport:
	var r := RaidBoardReport.new()
	add_child_autofree(r)
	r.size = Vector2(1280, 720)
	return r


func _result(more: Dictionary = {}) -> Dictionary:
	var out := {"left": 47, "share": 53, "back": 0, "clean": false, "late": false, "stayed": false, "who": "DRIFT", "gone": true}
	out.merge(more, true)
	return out


func _shown(r: RaidBoardReport) -> int:
	return r._rows.filter(func(q: Dictionary) -> bool: return (q["row"] as Control).modulate.a > 0.0).size()


func test_the_report_tells_its_rows_in_order_and_the_verdict_last() -> void:
	var look := RaidBoardReport.LOOK
	var r := _report()
	watch_signals(r)
	r.open(&"solace", "CHROME GARAGE", _result(), Vector2(300, 360), false)
	assert_eq(_shown(r), 0, "it comes up with empty rows")
	r._process(look.report_up + 0.1)
	assert_eq(_shown(r), 1, "first what they found")
	assert_lt(int(r._evidence.text), 47, "which is counted")
	r._process(look.report_cost - r._age + 0.01)
	assert_eq([_shown(r), r._evidence.text], [2, "47"], "then the HQ")
	r._process(look.report_next_row)
	assert_eq(_shown(r), 3, "then who is gone")
	assert_eq(r.paper.paper.stamp_slot.modulate.a, 0.0, "no verdict yet")
	r._process(look.report_verdict + look.report_stamp.x - r._age)
	assert_almost_eq(r.paper.paper.stamp_slot.modulate.a, 1.0, 0.001, "the verdict is last")
	assert_signal_not_emitted(r, "told_all")
	r._process(look.report_told)
	assert_signal_emit_count(r, "told_all", 1)
	assert_false(r.motion_running())


func test_a_press_shows_all_of_the_report() -> void:
	var r := _report()
	watch_signals(r)
	r.open(&"solace", "CHROME GARAGE", _result({"clean": true, "left": 0, "share": 0, "gone": false}), Vector2(300, 360), false)
	r._process(0.1)
	r.complete_motion()
	assert_eq(_shown(r), 3)
	assert_true(r.sticker.visible, "our sticker is on it")
	assert_signal_emit_count(r, "told_all", 1)
	r.complete_motion()
	assert_signal_emit_count(r, "told_all", 1, "once")


func test_the_last_report_names_every_person_and_place() -> void:
	var r := _report()
	r.open(&"solace", "HQ", _result({"share": 30, "back": 5, "holds": true, "people": [{"who": "KITE", "gone": true}, {"who": "DRIFT", "gone": false}],
		"places": [{"name": "CRANE YARD", "taken": true}, {"name": "CHROME GARAGE", "taken": false}]}), Vector2(300, 360), true)
	assert_eq(r._rows.map(func(q: Dictionary) -> String: return (q["value"] as Label).text), ["47", "-25%", "TAKEN", "GOT AWAY", "TAKEN", "HELD OUT"])
	assert_string_contains(((r._rows[1]["row"] as Control).get_child(0) as Label).text, "5%", "what the HQ won back is said")
	assert_eq(r.sticker.text, "CELL HOLDS")
	await wait_process_frames(3)  # its words wrap once they are laid out
	assert_true(Rect2(Vector2.ZERO, r.size).encloses(Rect2(r._home, r.paper.size)), "all of it is on the screen")


func test_a_lost_upgrade_is_clipped_to_the_report() -> void:
	var r := _report()
	r.open(&"solace", "HQ", _result(), Vector2(300, 360), false)
	r.lose(RaidUpgradeSticker.new(RaidBoardView.LOOK, RaidBoardBook.read(DIR + "book.json"), "BONFIRE", 1), Vector2(1200, 600))
	assert_false(r.lost.visible, "it comes after the verdict")
	r.complete_motion()
	assert_true(r.lost.visible and r.lost.struck)
	assert_true(Rect2(r.paper.position, r.paper.size).has_point(r.lost.position + r.lost.size * 0.5), "it lies on their paper")
	r.clear()
	assert_null(r.lost)
