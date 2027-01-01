extends GutTest
## Raid board, package 4 Stuff that holds (unit_signatures, trap_foam, trap_fire, trap_jam, POWER).
## Its cue lists and numbers are in content/config/raid_shots/hold.tres.

const SHOTS := preload("res://content/config/raid_shots/hold.tres")


func test_its_lists_are_whole_and_on_the_board() -> void:
	assert_true(RaidBoardView.LOOK.shot_files.has(SHOTS), "the look knows the file")
	assert_eq(RaidBoardCues.faults(SHOTS.lists), [] as Array[String])
	for key: StringName in SHOTS.lists:
		assert_eq(RaidBoardView.LOOK.list(key), SHOTS.lists[key], "%s stands in no other file" % key)


# --- what each unit does (unit_signatures) --------------------------------------------------

const DIR := "res://tools/raid_board_lab/fixtures/"

static var _city: RaidBoardCity


func before_all() -> void:
	_city = RaidBoardCity.read(DIR + "city.json")


func after_all() -> void:
	_city = null


## The board on raid `raid`, at frame `at`.
func _open(raid: String, at: int) -> RaidBoardView:
	var view := RaidBoardView.new()
	add_child_autofree(view)
	view.size = Vector2(1280, 720)
	view.event.off = true
	view.open(RaidBoardModel.read(DIR + "raid_%s.json" % raid, _city, RaidBoardBook.read(DIR + "book.json")), at)
	return view


func _unit(view: RaidBoardView, id: int) -> Dictionary:
	for u: Dictionary in view.marks.frame()["units"]:
		if int(u["id"]) == id:
			return u
	return {}


func test_a_scout_takes_a_bite_a_step_and_the_trap_falls_in_two() -> void:
	var view := _open("first", 10)
	var steps := int(view.look.number(&"HOLD_CUT_STEPS"))
	var frames := view.model.frames
	var bites := range(10, 19).map(func(i: int) -> int: return RaidBoardBeads.bites_at(frames[i], 17, steps))
	assert_eq(bites, [0, 1, 1, 1, 1, 2, 3, 3, 3], "held it does not cut; the third is the last")
	assert_eq(RaidBoardBeads.cut_through(frames[18], frames[19]), [17] as Array[int])
	assert_eq(RaidBoardBeads.cut_through(frames[16], frames[17]), [] as Array[int], "one that was sprung was not cut")
	view.show_frame(18, true)
	view.show_frame(19)
	assert_true(view.marks._peels.is_empty(), "it does not peel off like one that went off")
	view.marks.beads.advance(0.01)
	assert_eq(view.marks.beads._cut.keys(), [17])


func test_the_scout_stands_beside_the_trap_it_cuts() -> void:
	var view := _open("first", 15)
	var beads := view.marks.beads
	assert_gt(beads.off(_unit(view, 0)).length(), view.look.trap_px * view.marks.k(), "off the sticker")
	assert_eq(beads.off(_unit(view, 2)), Vector2.ZERO, "others stand where they stand")


func test_a_commander_frees_before_anybody_walks() -> void:
	var view := _open("middle", 47)
	view.show_frame(48)
	var beads := view.marks.beads
	beads.advance(0.0)
	assert_eq(beads._freed, {4: 8}, "the truck, by the commander")
	assert_eq(view.marks.walk_share(), 0.0)
	view.marks._process(view.look.number(&"HOLD_FREE_WAITS") * 0.9)
	assert_eq(view.marks.walk_share(), 0.0, "the walk waits for the ring")
	assert_gt(beads._ring_in(4), 0.0, "it is still held")
	beads.advance(view.look.number(&"HOLD_RING"))
	assert_lt(beads._ring_in(4), 0.01, "and free as the ring has come")
	for n in 40:
		view.marks._process(0.05)
	assert_false(view.marks.walking())


func test_a_unit_before_a_shut_corner_waits() -> void:
	var view := _open("middle", 46)
	var beads := view.marks.beads
	beads.advance(0.0)
	assert_true(beads.waits(_unit(view, 1)), "28 burns")
	assert_false(beads.waits(_unit(view, 2)), "41 is open")
	view.show_frame(47, true)
	beads.advance(0.0)
	assert_false(beads.waits(_unit(view, 6)), "who is held does not wait")


func test_shown_at_once_nothing_is_on_its_way() -> void:
	var view := _open("middle", 47)
	view.show_frame(48, true)
	var beads := view.marks.beads
	beads.advance(0.0)
	assert_true(beads._freed.is_empty())
	assert_eq(beads._age, INF)
	assert_eq(view.marks.walk_share(), 1.0)


# --- traps alone (trap_foam, trap_fire, trap_jam) -------------------------------------------

## The seconds from the press until the camera leaves, as list `key` has it.
func _until_it_leaves(key: StringName) -> float:
	var down := 0.0
	var out := 0.0
	for q: Dictionary in SHOTS.lists[key]:
		if q["on"] == "called" and q["do"] == "look":
			down = q["to"]
		if q["do"] == "spring":
			down += float(q.get("after", 0.0))
		if q["do"] == "leave":
			out = float(q["after"]) + float(q["to"])
	return down + out


func test_each_trap_takes_as_long_as_its_board_says() -> void:
	var boards := {&"FOAM": 3.1, &"FOAM_LATER": 2.3, &"FIRE_ALONE": 3.2, &"FIRE_ALONE_LATER": 2.5, &"JAM": 4.1, &"JAM_LATER": 3.3, &"JAM_ALONE": 2.4}
	for key: StringName in boards:
		assert_almost_eq(_until_it_leaves(key), boards[key], 0.01, key)


func test_a_jam_turns_green_then_red_as_the_cars_touch() -> void:
	var view := _open("orders", 5)
	var jam := view.stage.props.jam
	view.show_frame(6)
	var n: int = view.model.frames[6]["jams"][0]["at"]
	assert_eq(jam.lamp(n), view.look.border)
	jam.advance(jam.contact() - 0.01)
	assert_eq(jam.lamp(n), view.look.border, "everyone drives")
	jam.advance(0.02)
	assert_eq(jam.lamp(n), view.look.enemy, "they touched")
	view.show_frame(6, true)
	assert_eq(jam.lamp(n), view.look.enemy, "at once it is jammed")


func test_whom_a_car_fire_stops_comes_up_shields_itself_and_backs_off() -> void:
	var view := _open("carfire", 0)
	view.event.off = false
	view.event.force = RaidBoardEvent.Length.FIRST
	view.show_frame(1)
	assert_true(view.at_event(), "somebody is before it: the camera goes down")
	var shy: RaidBoardShy = view._parts.filter(func(p: RaidBoardPart) -> bool: return p is RaidBoardShy)[0]
	assert_eq(shy._us, [0, 2, 3] as Array[int])
	var fire: Vector2 = view.model.corners[41]
	var nearest := INF
	var t := 0.0
	while view.cues.running() and view.at_event() and t < 6.0:
		simulate(view, 1, 0.02)
		t += 0.02
		if shy._t == INF or shy._t < 0.4:
			nearest = minf(nearest, (view.stage.figures._states.get(0, {"at": Vector2(9999, 9999)})["at"] as Vector2).distance_to(fire))
		if shy._t != INF and shy._t > 0.3:
			assert_gt(float(view.stage.figures._states[2]["at"].distance_to(fire)), look_from(view), "nobody walks into it")
	assert_gt((view.stage.figures._states[0]["at"] as Vector2).distance_to(fire), nearest + view.look.number(&"SHY_BACK") * 0.7, "it went back from it")
	simulate(view, 120, 0.02)
	assert_eq(view.stage.figures.glow_at, Vector4.ZERO, "its light is off them")


func look_from(view: RaidBoardView) -> float:
	return view.look.number(&"SHY_FROM") - 1.0


func test_a_car_fire_in_an_empty_street_stays_on_the_map() -> void:
	for q: Array in [["first", 35], ["middle", 31]]:
		var view := _open(q[0], q[1])
		view.event.off = false
		view.show_frame(int(q[1]) + 1)
		assert_false(view.at_event(), q[0])


func test_a_press_ends_a_trap_as_it_is_without_the_film() -> void:
	for q: Array in [["drop", 1], ["jamheld", 3], ["middle", 46], ["carfire", 0]]:
		var view := _open(q[0], q[1])
		view.event.off = false
		view.show_frame(int(q[1]) + 1)
		view.finish()
		assert_false(view.cues.running(), "%s: it has played out" % q[0])
		assert_false(view._waits, "%s: the trap has gone off" % q[0])
		assert_same(view.marks.frame(), view.model.frames[int(q[1]) + 1])


func test_the_bead_that_power_adds_comes_last_and_its_station_answers() -> void:
	var view := _open("drop", 1)
	view.show_frame(2)
	var beads := view.marks.beads
	beads.advance(0.0)
	assert_false(beads.power_for("FOAM").is_empty(), "somebody is on POWER there")
	assert_true(beads.power_for("ORDERS").all(func(i: int) -> bool: return view.model.data["sites"][i]["kind"] == "POWER"))
	var id: int = view.marks.caught[0]
	var last := view.marks.reaches().y
	assert_almost_eq(beads._late(_unit(view, id)), -last - view.look.number(&"HOLD_POWER_AFTER"), 0.001, "after everybody has theirs")
	view.show_frame(2, true)
	beads.advance(0.0)
	assert_eq(view.marks.since(_unit(view, id)), INF, "shown at once nothing is on its way: all beads are drawn")


func test_rows_of_beads_that_would_run_together_are_numbers() -> void:
	var view := _open("drop", 2)
	var beads := view.marks.beads
	beads.advance(0.0)
	var held := (view.marks.frame()["units"] as Array).filter(func(u: Dictionary) -> bool: return int(u["hold"]) > 0)
	assert_gt(held.size(), 1)
	assert_eq(beads._most(held[0]), int(view.look.number(&"HOLD_BEADS_CROWD")), "others are held beside it")
	var alone: Dictionary = (held[0] as Dictionary).duplicate()
	alone["corner"] = -2
	assert_eq(beads._most(alone), int(view.look.number(&"HOLD_BEADS")))


func test_the_camera_draws_nearer_without_a_step_aside() -> void:
	var view := _open("drop", 1)
	view._close = Rect2(10, 20, 100, 60)
	assert_eq(view._area_of({"look": "same", "share": 0.5}), Rect2(35, 35, 50, 30))


func test_on_the_map_nobody_has_beads_before_the_foam_is_there() -> void:
	var view := _open("drop", 1)
	view.show_frame(2)
	view.marks.beads.advance(0.0)
	assert_gt(view.marks.caught.size(), 1)
	for id in view.marks.caught:
		assert_lte(view.marks.since(_unit(view, id)), 0.0, "unit %d: it is on its way" % id)


func test_the_crossing_mirrors_the_light_of_its_jam_and_no_longer() -> void:
	var view := _open("drop", 1)
	var road := view.stage._mats["road"] as ShaderMaterial
	view.stage.wet_crossing(0, true, view.look.enemy)
	assert_eq((road.get_shader_parameter(&"crossing") as Vector4).w, 1.0)
	assert_eq(road.get_shader_parameter(&"signal_tone"), view.look.enemy)
	view.stage.wet_crossing(-1)
	assert_eq((road.get_shader_parameter(&"crossing") as Vector4).w, 0.0)


func _play_on(view: RaidBoardView, seconds: float) -> void:
	for i in ceili(seconds / 0.05):
		view._process(0.05)
		view.marks._process(0.05)


func test_the_camera_stays_while_the_second_half_of_a_combo_is_in_reach() -> void:
	var view := _open("turn", 10)
	view.event.off = false
	view.show_frame(11)
	_play_on(view, 6.0)
	assert_true(view.at_event(), "FIRE lies in the foam: it stays")
	assert_eq(view._stay, INF)
	assert_eq(view._set_up().size(), 1)
	for n: int in [70, 81]:
		assert_true(view.stage.room().has_point(view.stage.pixel(view.model.corners[n])), "corner %d is in the picture" % n)
	view.show_frame(12)
	_play_on(view, 5.0)
	assert_true(view.at_event(), "a step plays from there")
	view._gui_input(_click(MOUSE_BUTTON_LEFT, Vector2(200, 400)))
	assert_false(view.at_event(), "a press on empty ground leaves")


func _click(button: MouseButton, p: Vector2) -> InputEventMouseButton:
	var click := InputEventMouseButton.new()
	click.button_index = button
	click.pressed = true
	click.position = p
	return click


## The view of raid "turn" where FOAM has gone off, all is played, and FIRE lies in it.
func _at_the_foam() -> RaidBoardView:
	var view := _open("turn", 10)
	view.event.off = false
	view.show_frame(11)
	_play_on(view, 6.0)
	return view


func test_the_second_trap_is_pressed_where_it_lies_in_the_close_picture() -> void:
	var view := _at_the_foam()
	watch_signals(view)
	view._gui_input(_click(MOUSE_BUTTON_LEFT, view.stage.pixel(view.model.corners[70])))
	assert_signal_emitted_with_parameters(view, "played", [{"do": "spring", "trap": 70}])
	assert_true(view.at_event(), "the camera is still there for what comes")
	view.show_frame(12)
	view.show_frame(13)
	_play_on(view, 0.5)
	assert_true(view.at_event(), "FLASHOVER plays without the map between")


func test_the_wheel_leaves_a_combo_that_waits() -> void:
	var view := _at_the_foam()
	view._gui_input(_click(MOUSE_BUTTON_WHEEL_DOWN, Vector2(640, 360)))
	assert_false(view.at_event())
	_play_on(view, 3.0)
	assert_lt(view.stage.near(), 0.5, "on the map, and it does not come back down")


func test_the_camera_leaves_when_nothing_is_in_reach() -> void:
	var view := _open("drop", 1)
	view.event.off = false
	view.show_frame(2)
	assert_eq(view._set_up().size(), 0)
	_play_on(view, 8.0)
	assert_false(view.at_event())


## The scout burns first and is passed; the camera ends close on the others, and the one loop is round them.
func test_the_name_of_a_flashover_comes_once_to_the_last_who_burn() -> void:
	for how: int in [RaidBoardEvent.Length.FIRST, RaidBoardEvent.Length.LATER]:
		var view := _at_the_foam()
		view.show_frame(12)
		_play_on(view, 1.0)
		view.event.force = how as RaidBoardEvent.Length
		view.show_frame(13)
		var t := 0.0
		var acts := {}
		var wide := 0.0
		var first_seen := false
		var loops := 0
		var named := false
		while t < 9.0 and view.at_event():
			_play_on(view, 0.05)
			view.stage._process(0.05)
			view.stage.effects._process(0.05)  # the fire runs on
			t += 0.05
			if not view.at_event():
				break
			var room := view.stage.room()
			var all := view._points_of("all")
			if view.stage.near() > 0.99 and view.marks._edges.is_empty():
				wide = maxf(wide, view._seen().size.x)
				first_seen = first_seen or room.has_point(view.stage.pixel(all[0]))
			var now := view.marks._edges.keys().filter(func(k: Variant) -> bool: return str(k).begins_with("combo"))
			loops = maxi(loops, now.size())
			if now.is_empty():
				continue
			named = named or view.marks.named()
			assert_true(named, "no loop before all have their name")
			var line: PackedVector2Array = view.marks._edges[now[0]]
			for p: Vector2 in view._points_of("rest"):
				assert_true(room.grow(1.0).has_point(view.stage.pixel(p)), "each of the group is in the picture")
				assert_true(Geometry2D.is_point_in_polygon(view.stage.pixel(p), line), "and in the loop")
			assert_false(Geometry2D.is_point_in_polygon(view.stage.pixel(all[0]), line), "the scout is not")
			if acts.is_empty():
				for id: int in [1, 3, 4]:
					acts[view.stage.figures._states[id]["name"]] = true
				assert_lt(view._seen().size.x, wide * 0.6, "the camera has come close on them")
		assert_eq(loops, 1, "one loop")
		assert_true(first_seen, "the first who burns is passed at the start")
		assert_eq(acts.size(), 3, "no two of them do the same")


func test_the_arrow_that_power_adds_comes_last_and_its_station_answers() -> void:
	var view := _open("orders", 7)
	view.event.off = true
	view.show_frame(8)
	var arrows := view.stage.props.arrows
	assert_true(arrows.more, "somebody is on POWER there")
	assert_eq(arrows.written, 0.0)
	var seen := [false, false]
	for i in 200:
		view._process(0.02)
		var whole := is_equal_approx(arrows.written, arrows.without_power())
		seen[0] = seen[0] or (whole and arrows.flick == 0.0)
		if arrows.flick > 0.0:
			assert_true(seen[0], "all others are there first")
			assert_eq(arrows.written, INF)
			assert_true(arrows.added, "each symbol has its second one")
			seen[1] = true
	assert_eq(seen, [true, true])
	assert_eq(arrows.flick, 0.0, "its light goes out")
	view.show_frame(8, true)
	assert_eq([arrows.written, arrows.flick], [INF, 0.0], "shown at once it is there with the others")
	var none := _open("stampede", 7)
	none.show_frame(8)
	assert_false(none.stage.props.arrows.more, "nobody on POWER: no more than without it")


func test_a_trap_is_looked_at_only_with_somebody_in_the_picture() -> void:
	var view := _open("drop", 1)
	view.event.off = false
	var before: Dictionary = view.model.frames[1]
	var now: Dictionary = view.model.frames[2]
	assert_true(view.event.of(before, now)["dives"], "they stand in the FOAM")
	var alone: Dictionary = now.duplicate(true)
	for u: Dictionary in alone["units"]:
		u["corner"] = -1
	assert_false(view.event.of(before, alone)["dives"], "an empty street stays on the map")


## A JAM alone is about one of those it holds: it stands in the middle of the picture between two cars, the second stops after the first has struck
## it, nothing hits it before that, and neither the cars nor their light stay on the map.
func test_a_jam_has_one_of_them_between_two_bumpers() -> void:
	for how: String in ["first", "later", "press"]:
		var view := _open("jamheld", 3)
		view.event.off = false
		view.event.force = RaidBoardEvent.Length.LATER if how == "later" else RaidBoardEvent.Length.FIRST
		view.show_frame(4)
		var pinch: RaidBoardPinch = view._parts.filter(func(p: RaidBoardPart) -> bool: return p is RaidBoardPinch)[0]
		var struck := false
		var beats := false
		var t := 0.0
		while view.at_event() and t < 9.0:
			simulate(view, 1, 0.02)
			t += 0.02
			if pinch._cars.size() < 2:
				continue
			var room := Rect2(Vector2.ZERO, view.size)
			var q: Dictionary = view.stage.figures._states[pinch._who]
			if pinch.since() < 0.0:
				assert_eq(pinch._touched, 0, "no spark before a bumper touches")
			elif pinch.since() > 0.4 and view.stage.near() > 0.99:
				struck = true
				assert_gte(pinch._touched, 2)
				assert_true(room.has_point(view.stage.pixel(pinch._spot)), "it is in the picture")
				for car in pinch._cars.slice(0, 2):
					assert_true(room.has_point(view.stage.pixel(car["to"])), "and so are both cars")
				beats = beats or String(q["act"]["name"]).contains("BANGS") if q["act"] is Dictionary and q["act"].has("name") else beats
				if how == "press":
					view.finish()
		assert_true(struck, how)
		simulate(view, 60, 0.05)
		assert_true(pinch._cars.is_empty(), "%s: the two cars are away" % how)
		assert_true(pinch._hidden.is_empty(), "the jam has its own back")
		assert_eq(view.stage.figures.glow_at, Vector4.ZERO)
		assert_true(view.stage.props.jam.glare.is_empty())


func test_a_bitten_sticker_loses_no_more_than_slivers() -> void:
	var lost := 0
	for r: float in [14.0, 23.0, 40.0, 96.0]:
		var whole := absf(PageFlip.area(RaidBoardBeads.sheet(r)))
		for i in 48:
			for bites in [1, 2, 3]:
				for q: Array in [[RaidBoardBeads.EDGE, 0.0], [RaidBoardBeads.PRINT, RaidBoardBeads.EDGE - RaidBoardBeads.PRINT]]:
					for part in RaidBoardBeads._gnawed(RaidBoardBeads.sheet(r * float(q[0])), r, bites, Vector2.RIGHT.rotated(TAU * i / 48.0), q[1]):
						if Geometry2D.triangulate_polygon(part).is_empty():
							lost += 1
							assert_lt(absf(PageFlip.area(part)), whole * 0.01, "r %s, side %d, %d bites: what is not drawn is a sliver" % [r, i, bites])
	gut.p("%d slivers not drawn" % lost)
	assert_true(true)
