extends GutTest
## Raid board, package 1 Clock of the raid (raid_open, start_walk, turn_end).
## Its cue lists and numbers are in content/config/raid_shots/clock.tres.

const SHOTS := preload("res://content/config/raid_shots/clock.tres")
const DIR := "res://tools/raid_board_lab/fixtures/"
const TICK := 0.02

static var _city: RaidBoardCity

var _motion := false


class Held:
	extends RaidBoardRound
	var down := false

	func _go_down() -> bool:
		return down


func before_all() -> void:
	_city = RaidBoardCity.read(DIR + "city.json")


func after_all() -> void:
	_city = null


func before_each() -> void:
	_motion = Settings.reduce_motion
	Settings.reduce_motion = false


func after_each() -> void:
	Settings.reduce_motion = _motion


func _view(raid: String, at: int, part: RaidBoardPart) -> RaidBoardView:
	var view := RaidBoardView.new()
	add_child_autofree(view)
	view.set_process(false)
	view.marks.set_process(false)
	view.size = Vector2(1280, 720)
	view.join(part)
	view.event.off = true
	view.open(RaidBoardModel.read(DIR + "raid_%s.json" % raid, _city, RaidBoardBook.read(DIR + "book.json")), at)
	return view


func _run(view: RaidBoardView, seconds: float) -> void:
	for i in roundi(seconds / TICK):
		view._process(TICK)
		view.marks._process(TICK)
		view._column._process(TICK)


func test_its_lists_are_whole_and_on_the_board() -> void:
	assert_true(RaidBoardView.LOOK.shot_files.has(SHOTS), "the look knows the file")
	assert_eq(RaidBoardCues.faults(SHOTS.lists), [] as Array[String])
	for key: StringName in SHOTS.lists:
		assert_eq(RaidBoardView.LOOK.list(key), SHOTS.lists[key], "%s stands in no other file" % key)


func test_start_lights_the_stack_and_takes_the_first_step() -> void:
	var view := _view("first", 7, RaidBoardRound.new())
	watch_signals(view)
	assert_false(view.fuse._lit, "nothing burns while they plan")
	view.show_frame(8)
	assert_false(view.go.visible, "the button is off")
	_run(view, 0.3)
	assert_true(view.fuse._lit, "it burns before a sheet is gone")
	assert_signal_emit_count(view, "go_pressed", 0)
	_run(view, 0.4)
	assert_signal_emit_count(view, "go_pressed", 1, "one press, and they go")
	view.show_frame(9)
	assert_false(view.go.visible)
	_run(view, 0.5)
	assert_true(view.go.visible, "STEP is there once they stand")
	assert_eq(view.go.text, "STEP")


func test_a_press_after_start_sends_them_off_once() -> void:
	var part := RaidBoardRound.new()
	var view := _view("first", 7, part)
	watch_signals(view)
	view.show_frame(8)
	assert_true(part.pressed())
	assert_signal_emit_count(view, "go_pressed", 1)
	view.show_frame(9)
	_run(view, 1.0)
	assert_signal_emit_count(view, "go_pressed", 1)


func test_a_step_is_no_longer_than_before_and_the_head_goes_first() -> void:
	var view := _view("middle", 36, RaidBoardRound.new())
	view.show_frame(37)
	_run(view, 0.2)
	var order := RaidBoardRound.order(view.model.frames[37])
	assert_gt(view.marks.share_of(order[0]), view.marks.share_of(order[-1]))
	assert_almost_eq(view.marks._walk_seconds, view.look.step_seconds, 0.001)
	assert_eq(view.marks.walk_share(), view.marks.share_of(order[0]), "the line goes with the head")


func test_new_ones_drive_in_and_nothing_glows_before_they_stand() -> void:
	var view := _view("first", 9, RaidBoardRound.new())
	view.show_frame(10)
	assert_eq(view.marks.newcomers(), [1, 2] as Array[int])
	for id in view.marks.newcomers():
		var way: PackedVector2Array = view.marks._walks[id]
		assert_almost_eq(way[-1].distance_to(view.model.corners[21]), 0.0, 0.1)
		assert_gt(way[0].distance_to(way[-1]), 50.0, "from outside")


func test_the_crosshair_knocks_near_the_site_only() -> void:
	var view := _view("middle", 61, RaidBoardRound.new())
	view.show_frame(62)
	_run(view, 0.46)
	assert_true(view.marks.crosses.is_empty(), "five corners off")
	view.show_frame(68, true)
	view.show_frame(69)
	assert_true(view.marks.crosses.is_empty(), "not while they walk")
	_run(view, 0.48)
	assert_gt(float(view.marks.crosses.get(0, 1.0)), 1.0)
	_run(view, 0.2)
	assert_true(view.marks.crosses.is_empty())


func test_a_step_where_nobody_moves_is_short() -> void:
	var view := _view("first", 7, RaidBoardRound.new())
	view.model.frames[9] = (view.model.frames[8] as Dictionary).duplicate(true)
	view.model.frames[9]["did"] = "step"
	view.show_frame(8, true)
	watch_signals(view)
	view.show_frame(9)
	_run(view, 0.3)
	assert_signal_emitted(view, "played_out")


func test_step_held_walks_on_until_there_is_something_to_decide() -> void:
	var part := Held.new()
	var view := _view("first", 8, part)
	var at := [8]
	view.go_pressed.connect(func() -> void:
		at[0] += 1
		view.show_frame(at[0]))
	view.show_frame(8, true)
	part.down = true
	_run(view, 3.0)
	assert_eq(at[0], 9, "a trap would catch somebody: it stops")
	assert_true(part.pressed(), "letting go is no step more")
	assert_false(part.pressed(), "the next press is")


func test_the_round_ends_one_thing_after_another() -> void:
	var view := _view("first", 19, RaidBoardRound.new())
	assert_eq(view.marks.rings, [1] as Array[int], "the third group is not given away")
	assert_true(view._column.is_barred(2))
	var wall: RaidBoardCard = view.cards["WALL"]
	view.show_frame(20)
	assert_false(view.go.visible, "STEP does not come back")
	assert_eq(view.marks.rings, [1] as Array[int], "the ring stands until they come out of it")
	assert_eq(view.marks.share_of(4), 0.0, "they wait for the last step")
	_run(view, 0.5)
	assert_eq(view.marks.rings, [] as Array[int])
	assert_true(view._column.is_barred(2))
	_run(view, 0.45)
	assert_false(view.marks.walking(), "they are here")
	_run(view, 0.45)
	assert_false(view._column.is_barred(2))
	assert_eq(view.marks.rings, [2] as Array[int])
	assert_eq(wall._count, 0)
	_run(view, 0.3)
	assert_eq(wall._count, 3)
	assert_false(wall.disabled)
	_run(view, 0.2)
	assert_true(view.go.visible)
	assert_eq(view.go.text, "START")


## What the end of a round leaves on the board.
func _state(view: RaidBoardView) -> Array:
	return [view.marks.rings, view.marks.missing, view._column.is_barred(2), view._column._ink, view.go.visible, view.go.text,
		view.cards.values().map(func(c: RaidBoardCard) -> Array: return [c._count, c.disabled])]


func test_a_press_reduce_motion_and_a_jump_end_the_round_alike() -> void:
	var part := RaidBoardRound.new()
	var view := _view("first", 19, part)
	view.show_frame(20, true)
	var want := _state(view)
	view.show_frame(19, true)
	view.show_frame(20)
	_run(view, 0.6)
	assert_false(part.pressed(), "and the press counts as what it was meant for")
	assert_eq(_state(view), want)
	view.show_frame(19, true)
	view.show_frame(20)
	_run(view, 2.2)
	assert_eq(_state(view), want, "played to its end")
	view.show_frame(19, true)
	Settings.reduce_motion = true
	view.show_frame(20)
	assert_eq(_state(view), want)


func test_a_card_can_be_taken_while_the_round_ends() -> void:
	var view := _view("middle", 37, RaidBoardRound.new())
	view.show_frame(38)
	_run(view, 1.0 - TICK)
	var foam: RaidBoardCard = view.cards["FOAM"]
	assert_false(foam.disabled)
	foam.button_pressed = true
	foam.pressed.emit()
	assert_eq(view.marks.hands.held, "FOAM")
	assert_eq((view.cards["WALL"] as RaidBoardCard)._count, 4, "all of the hand is there")
	assert_true(view.go.visible)
