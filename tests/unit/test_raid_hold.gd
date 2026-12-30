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
