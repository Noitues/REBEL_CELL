extends GutTest
## How a raid ends (tier fast): the house at the site. It gets a lot clear of every street of the raid, the same one each time; its floors
## show a share of the HQ, never none or all by rounding.

const DIR := "res://tools/raid_board_lab/fixtures/"
const RAIDS := ["burned", "found", "stay", "last", "middle", "first", "wall", "turn", "cut"]

static var _city: RaidBoardCity
static var _book: RaidBoardBook


func before_all() -> void:
	_city = RaidBoardCity.read(DIR + "city.json")
	_book = RaidBoardBook.read(DIR + "book.json")


func after_all() -> void:
	_city = null
	_book = null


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


func _values(r: RaidBoardReport) -> Array:
	return r._rows.map(func(q: Dictionary) -> String: return (q["value"] as Label).text)


func test_the_report_has_a_line_for_each_combo() -> void:
	var r := _report()
	r.open(&"solace", "RADIO MAST", _result({"combos": [{"word": "CAR FIRE", "times": 2}, {"word": "FLOAT", "times": 1}]}), Vector2(300, 360), true)
	assert_eq(_values(r), ["47", "-53%", "CAUGHT", "×2", "×1"])
	assert_eq(((r._rows[3]["row"] as Control).get_child(0) as Label).text, "CAR FIRE")


func test_the_last_report_names_every_person_and_target() -> void:
	var r := _report()
	r.open(&"solace", "HQ", _result({"share": 30, "back": 5, "holds": true, "hq": {"before": 80, "after": 55}, "people": [{"who": "KITE", "gone": true}, {"who": "DRIFT", "gone": false}],
		"places": [{"name": "CRANE YARD", "taken": true}, {"name": "CHROME GARAGE", "taken": false}, {"name": "PLUM MARKET", "taken": false}]}), Vector2(300, 360), true, ["CRANE YARD", "CHROME GARAGE"])
	assert_eq(_values(r), ["47", "-25%", "CAUGHT", "STAYED BEHIND", "LOST", "HELD OUT"], "no word of a place they did not go for")
	assert_string_contains(((r._rows[1]["row"] as Control).get_child(0) as Label).text, "5%", "what the HQ won back is said")
	assert_eq(r.sticker.text, "CELL HOLDS")
	assert_true(r.sticker is RaidPrint, "stamped on the paper, no button (ONE HAND)")
	await wait_process_frames(3)  # its words wrap once they are laid out
	assert_true(Rect2(Vector2.ZERO, r.size).encloses(Rect2(r._home, r.paper.size)), "all of it is on the screen")


func test_the_recorded_raids_have_their_report() -> void:
	var want := {"found": ["47", "-53%", "CAUGHT"], "burned": ["0", "NO DAMAGE", "GOT AWAY"], "held": ["0", "+2%", "GOT AWAY"], "hq0": ["28", "0% LEFT", "CAUGHT"]}
	for raid: String in want:
		var r := _report()
		var done: Dictionary = _model(raid).frames.filter(func(f: Dictionary) -> bool: return f["phase"] == "done")[0]["result"]
		r.open(&"solace", "X", done, Vector2(300, 360), true)
		assert_eq(_values(r), want[raid], raid)
		assert_eq(r.sticker.text if r.sticker != null else "", {"burned": "ALL BURNED", "held": "CELL HOLDS"}.get(raid, ""), raid)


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


func _spoils(jump: bool) -> RaidBoardSpoils:
	var m := _model("burned")
	var plays: Array = m.frames.filter(func(f: Dictionary) -> bool: return f["phase"] == "keep")[0]["keep"].duplicate(true)
	var s := RaidBoardSpoils.new(RaidBoardView.LOOK)
	add_child_autofree(s)
	s.size = Vector2(1280, 720)
	watch_signals(s)
	s.open(plays, func(_kind: String, id: int) -> Vector2: return Vector2(100 + id * 7 % 1000, 300), jump)
	return s


func test_plays_come_back_and_turn_into_what_they_leave() -> void:
	var s := _spoils(false)
	s._process(RaidBoardSpoils.LOOK.keep_slap)
	assert_true(s._stickers[0].visible and not s._stickers.back().visible, "one after the other")
	assert_true(s._stickers[0].get_meta(&"front", true), "first the trap that did it")
	s.point(0)
	assert_eq(s.pointed, -1, "nothing to choose yet")
	s.complete_motion()
	assert_signal_emit_count(s, "dealt", 1)
	assert_signal_not_emitted(s, "chosen", "a press that deals them never chooses")
	assert_false(s._stickers[0].get_meta(&"front", true), "then the work it leaves")
	for i in s.plays.size():
		assert_eq(s.at(s.seat(i)), i, "no sticker lies on another")


func test_pointing_rings_every_place_and_one_is_kept() -> void:
	var s := _spoils(true)
	s.point(1)
	assert_eq(s._wax._marks.size(), (s.plays[1]["all"] as Array).size(), "a ring for every place it takes")
	assert_almost_eq(s._stickers[0].modulate.a, RaidBoardSpoils.LOOK.keep_rest, 0.01, "the others step back")
	s.keep(1, true)
	s.complete_motion()
	assert_eq(s._wax._marks.size(), 0, "the pencil is wiped")
	assert_signal_emit_count(s, "over", 1, "it stands there: it goes on")
	assert_eq(s.gone.keys(), [1], "a second one may be kept")
	s.keep(0)
	s._process(RaidBoardSpoils.LOOK.keep_build + 0.01)
	assert_signal_emit_count(s, "over", 2)
	assert_eq(s.gone.size(), s.plays.size())


func test_every_work_says_what_it_does_in_two_short_lines() -> void:
	var rules: RaidBData = RaidBoardSpoils.RULES
	for kind: String in (load("res://content/config/raid_b_after.tres") as RaidBAfterData).titles:
		if kind == "WRECK":  # never offered
			continue
		var lines := RaidBoardSpoils.does(kind)
		assert_between(lines.size(), 1, 2, kind)
		for line in lines:
			assert_lte(Palette.body_medium().get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, RaidBoardSpoils.LOOK.keep_line_px).x, RaidBoardSpoils.LOOK.keep_line_wide, line)
	assert_string_contains(" ".join(RaidBoardSpoils.does("RUBBLE")), "%d steps" % rules.rubble)
	assert_string_contains(" ".join(RaidBoardSpoils.does("GRID")), "%d steps" % rules.gridlock)


func test_keep_none_takes_all_of_them_away() -> void:
	var s := _spoils(true)
	s.keep_none()
	s._process(RaidBoardSpoils.LOOK.keep_peel + 0.01)
	assert_signal_emit_count(s, "over", 1)
	assert_false(s.motion_running())


func test_a_picked_upgrade_lies_in_the_gap_of_the_old_one() -> void:
	var m := _model("spoils")
	var pick := RaidBoardPick.new(RaidBoardView.LOOK)
	add_child_autofree(pick)
	pick.size = Vector2(1280, 720)
	pick.leaves = true
	watch_signals(pick)
	var gain: Dictionary = m.frames.filter(func(f: Dictionary) -> bool: return f["phase"] == "gain")[0]
	var gained: Dictionary = m.frames.filter(func(f: Dictionary) -> bool: return f["phase"] == "gained")[0]
	pick.open(m.book, gain, true)
	assert_eq(pick.carried.keys()[0], "LOOSE")
	pick.open(m.book, gained, true)
	assert_eq(pick.carried.keys(), ["LIGHTS", "NIGHT", "TALK", "ROADS"])
	assert_true(pick.offers.values().all(func(b: Control) -> bool: return b.modulate.a == 0.0), "what was not picked has fallen off")
	pick._process(RaidBoardPick.LOOK.gain_rest)
	pick.complete_motion()
	assert_signal_emit_count(pick, "over", 1, "it goes on by itself")


func test_what_is_carried_is_shown_once_there_is_something() -> void:
	var m := _model("spoils")
	var pick := RaidBoardPick.new(RaidBoardView.LOOK)
	add_child_autofree(pick)
	pick.size = Vector2(1280, 720)
	var gain: Dictionary = m.frames.filter(func(f: Dictionary) -> bool: return f["phase"] == "gain")[0]
	pick.open(m.book, gain, true)
	assert_true(pick._strip.visible)
	var first := gain.duplicate(true)
	first["carried"] = []
	pick.open(m.book, first, true)
	assert_false(pick._strip.visible, "no row of empty places before the first one")


func test_a_burning_house_has_flames_until_it_is_whole_again() -> void:
	var house := RaidBoardHouse.new()
	add_child_autofree(house)
	house.build("GARAGE", "CHROME GARAGE")
	house.transform = Transform3D(Basis.from_scale(Vector3.ONE * 0.1), Vector3(5, 0, 7))
	assert_null(house.fire, "nothing burns yet")
	house.turn(RaidBoardHouse.Light.AMBER, RaidBoardHouse.Light.FIRE, 0.5)
	assert_true(house.fire.visible)
	assert_eq(house.fire.global_transform, Transform3D.IDENTITY, "flames are placed in the city, not in the house")
	house.light(RaidBoardHouse.Light.AMBER)
	assert_false(house.fire.visible)


func test_the_paper_leaves_the_house_whole_on_either_side() -> void:
	for house: Rect2 in [Rect2(560, 200, 300, 300), Rect2(420, 200, 300, 300)]:
		var r := _report()
		r.house = house
		var left := house.position.x > 500.0
		r.open(&"solace", "X", _result({}), Vector2(300 if left else 980, 360), true)
		await wait_process_frames(3)
		var lies := Rect2(r._home, r.paper.size)
		assert_false(lies.grow(RaidBoardReport.LOOK.report_air - 0.5).intersects(house), str(house))
		assert_true(Rect2(Vector2.ZERO, r.size).encloses(lies))


func test_only_a_person_has_a_photo() -> void:
	var r := _report()
	r.faces = {"KITE": &"wrecker"}
	r.open(&"solace", "HQ", _result({"people": [{"who": "KITE", "gone": true}], "places": [{"name": "CRANE YARD", "taken": true}]}), Vector2(300, 360), true, ["CRANE YARD"])
	assert_eq(r._rows.map(func(q: Dictionary) -> bool: return (q["row"] as Node).has_node("Photo")), [false, false, true, false])


## The board on `raid`, `before` frames before the one that is over.
func _board(raid: String, before: int = 1) -> RaidBoardView:
	var view := RaidBoardView.new()
	add_child_autofree(view)
	view.size = Vector2(1280, 720)
	var m := RaidBoardModel.read(DIR + "raid_%s.json" % raid, _city, _book)
	view.open(m, _over_at(m) - before)
	return view


func _over_at(m: RaidBoardModel) -> int:
	for i in m.frames.size():
		if m.frames[i]["phase"] == "done":
			return i
	return -1


func _endings(view: RaidBoardView) -> RaidBoardEndings:
	return view._parts.filter(func(p: RaidBoardPart) -> bool: return p is RaidBoardEndings)[0]


func _until(view: RaidBoardView, phase: StringName) -> void:
	for n in 300:
		if view.phase == phase:
			return
		view.marks._process(0.05)
		view._process(0.05)


func test_each_result_has_its_own_ending() -> void:
	for q: Array in [["found", RaidBoardEndings.How.FOUND], ["stay", RaidBoardEndings.How.FOUND], ["spoils", RaidBoardEndings.How.BURNED],
			["last", RaidBoardEndings.How.HQ_HURT], ["held", RaidBoardEndings.How.HELD]]:
		var view := _board(q[0], 0)
		var ends := _endings(view)
		assert_eq(ends._how, q[1], q[0])
		assert_eq(ends.houses.size(), (view.model.data["targets"] as Array).size(), "a house at every site they go for")
		assert_not_null(view.report.paper, q[0])
		assert_eq(ends._wax._marks.size(), 0 if q[0] == "last" else 1, "%s: an HQ that stands is not crossed out" % q[0])
		assert_true(view.go.visible)
		view._dim_go(0.0)
		assert_eq(view.go.z_index, 1, "the report's dark does not lie over NEXT")


func test_an_ending_is_told_before_the_report() -> void:
	var view := _board("found")
	var ends := _endings(view)
	view.show_frame(view._index + 1)
	_until(view, RaidBoardPart.ENDING)
	assert_eq(view.phase, RaidBoardPart.ENDING)
	assert_true(ends.motion_running())
	assert_null(view.report.paper, "first the house")
	assert_eq(view.marks.houses[ends._target]["still"], "DRIFT", "who is caught is there until they go")
	assert_eq(ends._wax._marks.size(), 0, "nothing is crossed out yet")
	_until(view, RaidBoardPart.REPORT)
	assert_not_null(view.report.paper)
	assert_eq(view.marks.houses[ends._target]["still"], "")
	assert_true(ends.motion_running(), "the report is written while the house still burns")
	assert_false(view.go.visible, "not before it has told all")
	ends.complete_motion()
	assert_eq(ends._wax._marks.size(), 1)
	assert_true(view.go.visible, "one press ends both")


func test_a_press_shows_the_end_of_it_with_their_report() -> void:
	var view := _board("found")
	view.show_frame(view._index + 1)
	_until(view, RaidBoardPart.ENDING)
	_endings(view).complete_motion()
	assert_eq(view.phase, RaidBoardPart.REPORT)
	assert_false(_endings(view).motion_running() or view.report.motion_running())
	assert_true(view.go.visible)
	await wait_process_frames(3)
	var slot := view.report.paper.paper.stamp_slot
	assert_almost_eq(slot.position.y, view.report.paper.size.y - RaidBoardReport.VERDICT.y - CorpPaperPanel.STAMP_SLOT.y * 0.5, 1.0, "the stamp is in its place")


func test_nobody_reports_on_a_cell_that_is_gone() -> void:
	var view := _board("hq0", 0)
	assert_eq(int(view._frame["result"]["hq"]["after"]), 0)
	assert_null(view.report.paper)
	assert_true(view.go.visible, "but it goes on")


func test_two_plays_are_kept_one_after_the_other() -> void:
	var view := _board("two", 0)
	var ends := _endings(view)
	watch_signals(view)
	var i := view._index
	while view.model.frames[i]["phase"] != "keep":
		i += 1
	view.show_frame(i, true)
	assert_eq(ends.spoils.plays.size(), (view.model.frames[i]["keep"] as Array).size())
	ends.spoils.chosen.emit(0)
	assert_signal_emitted_with_parameters(view, "played", [{"do": "keep", "play": 0}])
	view.show_frame(i + 1)
	ends.spoils.complete_motion()
	assert_signal_emit_count(view, "go_pressed", 1, "it stands: on to the next")
	view.show_frame(i + 2)
	await wait_process_frames(2)
	assert_eq(ends.spoils.plays.size(), (view.model.frames[i + 2]["keep"] as Array).size())
	assert_true(view.go.visible)


func _run_on(view: RaidBoardView, seconds: float) -> void:
	for n in ceili(seconds / 0.05):
		view.marks._process(0.05)
		view._process(0.05)


func test_those_who_come_too_late_come_after_the_fire() -> void:
	var view := _board("spoils")
	var ends := _endings(view)
	view.show_frame(view._index + 1)
	_until(view, RaidBoardPart.ENDING)
	var all := {}
	for u: Dictionary in view._frame["units"]:
		if not u["out"]:
			all[int(u["id"])] = {"unit": u, "at": Vector2(5, 5), "look": Vector2.ZERO}
	var now := all.duplicate(true)
	ends.stands(now, 0.0)
	assert_eq(now.size(), 0, "nobody is there when it catches fire")
	ends._age = INF
	now = all.duplicate(true)
	ends.stands(now, 0.0)
	assert_eq(now.size(), RaidBoardSpoils.LOOK.late_seen, "a few of them watch")
	for id: int in now:
		assert_eq(now[id]["at"], Vector2(5, 5), "where the rules have them")


func test_no_house_stands_before_the_street_they_come_up() -> void:
	var view := _board("spoils")
	var ends := _endings(view)
	view.show_frame(view._index + 1)
	_until(view, RaidBoardPart.ENDING)
	assert_ne(view._open_on, Vector2.INF)
	assert_eq(view._open_wide, RaidBoardSpoils.LOOK.late_open)
	var first: Dictionary = ends._runners[0]
	var at: Vector2 = view.marks.spots()[first["id"]]
	assert_lt(Geometry2D.get_closest_point_to_segment(view._open_on, at, at + first["from"]).distance_to(view._open_on), view._open_wide, "round where it runs")


func test_no_leg_of_a_standing_scout_points_away_from_us() -> void:
	for i in 24:
		var yaw := i * TAU / 24.0 + 0.05
		var stands := RaidBoardFigures.squared(yaw)
		assert_lt(absf(sin(2.0 * stands)), sin(deg_to_rad(30.0)), "square to us from %f" % yaw)
		assert_lt(absf(stands - yaw), PI * 0.25, "and still looks about that way")


func test_a_place_that_falls_is_crossed_out_and_stamped_after_the_question() -> void:
	var view := _board_at("fell", 3)
	assert_eq(view.stamps.size(), 3, "the order says all they go for")
	view.show_frame(4)
	_run_on(view, 3.0)
	assert_eq(view.stamps[0].share, 0.0, "first the one who holds it is asked")
	assert_true(view.marks.houses[0]["wait"])
	view.show_frame(5)
	_run_on(view, 4.0)
	assert_eq(view.stamps[0].share, 1.0)
	assert_false(view.marks.houses[0]["wait"])
	assert_eq(view.stamps[1].share, 0.0)
	view.show_frame(3, true)
	assert_eq(view.stamps[0].share, 0.0, "a step back takes it off")
	view.show_frame(5, true)
	assert_eq(view.stamps[0].share, 1.0, "and it is there at once when it is not played")


func test_an_hq_with_nothing_left_goes_dark_and_hands_over() -> void:
	var view := _board_at("hqfalls", 0)
	var i := _over_at(view.model)
	view.show_frame(i - 1, true)
	watch_signals(view)
	view.show_frame(i)
	_until(view, RaidBoardPart.ENDING)
	var ends := _endings(view)
	assert_eq(ends._how, RaidBoardEndings.How.HQ_FELL)
	assert_ne(view._open_on, Vector2.INF, "what stands before our house is out of the way")
	var house: RaidBoardHouse = ends.houses[ends._target]
	ends._age = ends._late + ends.LOOK.hq_falls + ends.LOOK.hq_falling + 0.05
	ends._show()
	assert_eq(house.skin.get_shader_parameter(&"share"), 1.001, "every floor is out")
	assert_eq(house.skin.get_shader_parameter(&"sign_on"), 1.0, "and our sign burns alone")
	ends._age = ends._late + ends.LOOK.hq_out + 0.01
	ends._show()
	assert_eq(house.skin.get_shader_parameter(&"sign_on"), 0.0, "it goes last")
	_until(view, RaidBoardPart.REPORT)
	await wait_process_frames(2)
	assert_null(view.report.paper)
	assert_false(view.go.visible)
	assert_signal_emit_count(view, "go_pressed", 1, "the campaign's end goes on")


func test_the_fallen_hq_goes_up_to_where_the_case_file_starts() -> void:
	var campaign := CityLabCampaign.new()
	CityMeshes.of_session().open(CityLabCampaign.CITY, RaidBoardView.LOOK)
	var world := World.of_session()
	world.open(CityLabCampaign.CITY, CityLabCampaign.MAP, campaign.from, campaign.to, Vector2(1280, 720))
	world.set_places(campaign.model())
	var view := _board("hqfalls", 0)
	view.show_frame(view.model.frames.size() - 1, true)
	CityMeshes.of_session().prepare_near("hqfalls", view.model)
	var stands := CityPose.of(view.stage.camera)
	assert_gt(view.stage.near(), 0.9, "at the door")
	var lost := HqLost.new()
	add_child_autofree(lost)
	watch_signals(lost)
	Motion.force_live = true
	lost.play(world, view, "hqfalls", [0, 1] as Array[int])
	assert_true(lost.motion_running())
	assert_null(world.raid, "the board shows its own picture until the World has been drawn")
	assert_true(view.stage.is_visible_in_tree() and view.stage.texture != null)
	for i in HqLost.WARM:
		lost._process(0.0)
	assert_true(world.shown().same_as(WorldPose.from(stands)), "the first picture is the board's last")
	assert_eq(world._shared[0].get_shader_parameter(&"front_rest"), Vector4.ZERO, "only what was ours shines, and goes out")
	var was := world.shown().wide
	for i in 40:
		lost.show_at(lost.seconds() * i / 40.0)
		assert_gt(world.shown().wide, was - 0.01, "only ever up")
		was = world.shown().wide
	lost.complete_motion()
	lost.complete_motion()
	Motion.force_live = false
	assert_signal_emit_count(lost, "ended", 1)
	assert_true(world.shown().same_as(HqPose.far().world_pose(world.look.metre)), "where H6 stands")
	assert_null(world.raid, "the raid has left the World")
	assert_false(view.visible)


func test_a_raid_that_stood_in_the_world_already_falls_without_a_picture_in_between() -> void:
	var campaign := CityLabCampaign.new()
	CityMeshes.of_session().open(CityLabCampaign.CITY, RaidBoardView.LOOK)
	var world := World.of_session()
	world.open(CityLabCampaign.CITY, CityLabCampaign.MAP, campaign.from, campaign.to, Vector2(1280, 720))
	world.set_places(campaign.model())
	var view := _board("hqfalls", 0)
	view.show_frame(view.model.frames.size() - 1, true)
	CityMeshes.of_session().prepare_near("hqfalls", view.model)
	var ours := world.build_house()
	world.open_raid(view.stage, CityMeshes.of_session().borrow_near("hqfalls"))
	world.raid.front(world.at(CityViewModel.HOME), WorldRaid.FULL)
	assert_false(ours.visible, "our house stands there once, and it is the raid's")
	view.stage.push(view.closest(), 1.0)
	var stood := WorldPose.from(CityPose.of(view.stage.camera))
	world.stand(world.rest(campaign.model()))  # the map lets go of the raid: its camera is home
	var lost := HqLost.new()
	add_child_autofree(lost)
	Motion.force_live = true
	lost.play(world, view, "hqfalls", [0, 1] as Array[int])
	assert_true(world.shown().same_as(stood), "at the black door again before anything is drawn")
	lost.complete_motion()
	assert_true(ours.visible, "the raid is gone, the city has its own again")
	Motion.force_live = false


func test_the_board_is_left_with_what_the_city_needs() -> void:
	for raid: String in ["found", "spoils", "held", "stay"]:
		var view := _board(raid, 0)
		view.show_frame(view.model.frames.size() - 1, true)
		var stood := CityPose.of(view.stage.camera)
		var got: Array[RaidOverRecord] = []
		view.left.connect(func(r: RaidOverRecord) -> void: got.append(r))
		view.leave_board()
		view.leave_board()
		if not Settings.reduce_motion:
			_run_on(view, 0.2)
			assert_eq(got.size(), 0, "not at once")
		_run_on(view, 3.0)
		assert_eq(got.size(), 1, raid)
		if got.is_empty():
			continue
		var r := got[0]
		var last := r.marks.back() as Dictionary
		assert_eq(last["kind"], RaidOverRecord.Mark.CROSS if raid in ["found", "stay"] else RaidOverRecord.Mark.LOOP, raid)
		assert_gt((last["half"] as Vector2).x, 0.0)
		assert_eq(last["at"], view.marks.houses[r.marks.size() - 1]["middle"])
		assert_eq(r.embers.size(), 1 if raid == "spoils" else 0)
		assert_eq(r.holds, raid == "held")
		assert_eq(r.people.size(), 1 if raid in ["found", "stay"] else 0)
		if raid == "held":  # the last picture is the house's: from there it goes on
			assert_gt(view.stage.near(), 0.9)
			assert_true(CityPose.of(view.stage.camera).same_as(stood), "the camera has not moved")
			assert_gt((last["half"] as Vector2).y, view.marks.mark_size(true).y, "the loop is as large as the house")
			assert_lt(view.stage.pixel(last["under"]).distance_to(view.size * 0.5), 640.0)
		else:
			assert_almost_eq(float(r.pose["pitch"]), view.look.pitch_deg, 0.01, "from the map: there it was chosen what is kept")
		assert_eq(view.marks.modulate.a, 0.0)
		assert_false(view.leaving())


func test_a_press_leaves_the_board_at_once() -> void:
	var view := _board("found", 0)
	watch_signals(view)
	view.leave_board()
	_endings(view).complete_motion()
	assert_signal_emit_count(view, "left", 1)
	assert_eq(view.stage.near(), 1.0, "at the house, where its ending stood")


func _board_at(raid: String, i: int) -> RaidBoardView:
	var view := RaidBoardView.new()
	add_child_autofree(view)
	view.size = Vector2(1280, 720)
	view.open(RaidBoardModel.read(DIR + "raid_%s.json" % raid, _city, _book), i)
	return view


func test_an_hq_that_stands_has_not_fallen_in_any_raid() -> void:
	var order := RaidBOrder.new()
	order.world = RaidBWorld.new()
	order.world.home = 4
	order.streets = RaidBStreets.new()
	order.streets.target = 4
	assert_true(RaidLiveAfter.holds(order, 91), "they came for our HQ")
	assert_false(RaidLiveAfter.holds(order, 0), "nothing is left of it")
	order.streets.target = 2
	assert_false(RaidLiveAfter.holds(order, 91), "they came for another place")
	order.streets.last = true
	assert_true(RaidLiveAfter.holds(order, 91), "the last raid ends at our HQ")


func test_whoever_stayed_is_caught_in_their_own_time_and_the_rest_goes_faster() -> void:
	var look := RaidBoardEndings.LOOK
	var takes: Dictionary[int, float] = {}
	for raid: int in [1, 3]:
		var view := RaidBoardView.new()
		add_child_autofree(view)
		view.size = Vector2(1920, 1080)
		var model := _model("stay")
		model.data["raid"] = raid
		view.open(model)
		view.show_frame(5, true)
		var ends: RaidBoardEndings = view._parts.filter(func(p: RaidBoardPart) -> bool: return p is RaidBoardEndings)[0]
		view.show_frame(6)
		var soon := look.person_goes + look.person_burns
		takes[raid] = ends.ending_seconds(view._frame) + look.report_told / maxf(ends._pace(), look.report_again if raid > 1 else 1.0)
		assert_almost_eq(ends._seconds(soon), soon, 0.001, "the catch keeps its time")
		assert_lt(ends._seconds(ends._lasts_for), ends._lasts_for)
	assert_lt(takes[1], 2.0, "a first raid")
	assert_lt(takes[3], takes[1], "a later one")


func test_a_play_that_may_stay_lies_clear_of_the_bar_and_the_signs() -> void:
	var s := RaidBoardSpoils.new(RaidBoardView.LOOK)
	add_child_autofree(s)
	s.size = Vector2(1920, 1080)
	var bar := Rect2(560, 0, 800, 60)
	var sign_ := Rect2(900, 60, 90, 90)
	s.clear_of = func() -> Array[Rect2]: return [Rect2(Vector2.ZERO, s.size), bar, sign_]
	var places := [Vector2(940, 50), Vector2(945, 90), Vector2(300, 700)]
	var plays: Array = range(3).map(func(i: int) -> Dictionary: return {"kind": "GRID", "piece": "", "corner": i, "street": -1, "all": [[i, -1]]})
	s.open(plays, func(_kind: String, id: int) -> Vector2: return places[id], true)
	for i in 3:
		var box := RaidBoardSpoils._box(s.seat(i))
		assert_false(box.intersects(bar) or box.intersects(sign_), "play %d can be seen and pressed" % i)
		assert_true(Rect2(Vector2.ZERO, s.size).encloses(box))
		assert_eq(s.at(s.seat(i)), i)
	assert_eq(s.seat(2), places[2], "one that lies free stays where it is")
	assert_lt(s.seat(0).distance_to(places[0]), 200.0, "near its place")
