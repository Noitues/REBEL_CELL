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
	var boards := {&"FOAM": 2.9, &"FOAM_LATER": 2.3, &"FIRE_ALONE": 2.6, &"FIRE_ALONE_LATER": 2.0, &"JAM": 3.0, &"JAM_LATER": 2.2, &"JAM_ALONE": 2.4}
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


func test_a_press_ends_a_trap_as_it_is_without_the_film() -> void:
	for q: Array in [["drop", 1], ["orders", 5], ["middle", 31]]:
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
