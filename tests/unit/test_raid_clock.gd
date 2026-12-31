extends GutTest
## Raid board, package 1 Clock of the raid (raid_open, start_walk, turn_end).
## Its cue lists and numbers are in content/config/raid_shots/clock.tres.

const SHOTS := preload("res://content/config/raid_shots/clock.tres")
const DIR := "res://tools/raid_board_lab/fixtures/"
const TICK := 0.02

static var _city: RaidBoardCity
static var _places: Dictionary = {}  # panel -> [whether it is there, where], on a board that is simply there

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


func test_the_plain_way_is_walked_faster_and_never_the_first_steps_or_one_near_a_trap_or_the_site() -> void:
	var plain := 0
	var full := 0
	for raid in ["middle", "late"]:
		var part := RaidBoardRound.new()
		var view := _view(raid, 0, part)
		var left := RaidBoardRound.streets_left(view.model)
		for i in range(1, view.model.frames.size()):
			var was: Dictionary = view.model.frames[i - 1]
			var now: Dictionary = view.model.frames[i]
			if now["did"] != "step":
				continue
			part._steps = 1
			assert_false(part._is_plain(was, now), "%s %d: the first steps after START are not hurried" % [raid, i])
			part._steps = 9
			var near := RaidBoardRound.near_corners(view.model, now, 2, left)
			var by := (now["units"] as Array).any(func(u: Dictionary) -> bool: return not u["out"] and near.has(int(u["corner"])))
			if part._is_plain(was, now):
				plain += 1
				assert_false(by, "%s %d: nobody has a trap or the site within two streets ahead" % [raid, i])
			else:
				full += 1
	assert_gt(plain, 10)
	assert_gt(full, 10)
	var part := RaidBoardRound.new()
	var view := _view("middle", 0, part)
	for i in range(1, view.model.frames.size()):
		part._steps = 9
		if view.model.frames[i]["did"] == "step" and part._is_plain(view.model.frames[i - 1], view.model.frames[i]):
			view.show_frame(i - 1, true)
			part._steps = 9
			view.show_frame(i)
			if view.marks.walking():
				assert_almost_eq(view.marks._walk_seconds, float(SHOTS.numbers[&"PLAIN_SECONDS"]), 0.001)
				return
	fail_test("no plain step was walked")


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


func test_step_says_that_it_can_be_held_and_stays_in_while_they_walk_on() -> void:
	var part := Held.new()
	var view := _view("first", 8, part)
	var quiet := 0
	for i in view.model.frames.size():
		var f: Dictionary = view.model.frames[i]
		if f["phase"] != "run":
			continue
		view.show_frame(i, true)
		_run(view, 0.1)
		if part._arrow.visible:
			quiet += 1
			assert_eq(f["reaches"], [], "frame %d: nobody is near a piece of ours" % i)
			assert_eq(f["ask"], {})
	assert_gt(quiet, 0, "there are steps with nothing to do")
	view.show_frame(8, true)
	part._ran = true
	part._news = false
	part.down = true
	_run(view, 0.1)
	assert_lt(view.go.scale.x, 1.0, "pressed in")
	part._news = true
	_run(view, 0.2)
	assert_eq(view.go.scale.x, 1.0, "it lets go by itself")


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
	_run(view, 0.3)
	assert_true(view._column.is_barred(2), "their order first")
	_run(view, 0.25)
	assert_false(view.marks.walking(), "they are here")
	assert_false(view._column.is_barred(2))
	assert_eq(view.marks.rings, [2] as Array[int])
	assert_eq(wall._count, 0)
	assert_false(view.go.visible)
	_run(view, 0.12)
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


# --- raid_open ------------------------------------------------------------------------------

## The board as raid `raid` is opened: with the camera's way in, or (`city`) going on from the city's; `length`: RaidBoardEvent.Length.
func _opened(raid: String, length: int, city: bool = false) -> RaidBoardView:
	var view := RaidBoardView.new()
	add_child_autofree(view)
	view.set_process(false)
	view.marks.set_process(false)
	view.size = Vector2(1280, 720)
	var part := RaidBoardOpening.new()
	view.join(part)
	view.event.force = length
	part.from_city = city
	view.open(RaidBoardModel.read(DIR + "raid_%s.json" % raid, _city, RaidBoardBook.read(DIR + "book.json")), 0, not city)
	return view


func _panels(view: RaidBoardView) -> Dictionary[String, Control]:
	return {"paper": view._paper, "fuse": view.fuse, "crew": view.crew, "hand": view._hand, "page": view.page_tab, "carried": view._carried, "extra": view._extra, "go": view.go}


## Everything that the opening holds back is there, where it stands when no opening plays.
func _assert_all_there(view: RaidBoardView, why: String) -> void:
	if _places.is_empty():
		var plain := _view("hand", 0, RaidBoardRound.new())
		var stand := _panels(plain)
		for key: String in stand:
			_places[key] = [stand[key].visible, stand[key].position, stand[key].rotation]
	assert_eq(view.marks.missing, [] as Array[StringName], why + ": the map is whole")
	assert_true(view.marks.sizes.is_empty() and view.marks.crosses.is_empty(), why + ": at their size")
	assert_eq(view.marks.route.drawn, -1.0, why + ": the line is as any other")
	assert_true(view.marks._pencil.visible, why + ": the pencil shows")
	assert_eq(view.fuse._filled, 1.0, why + ": the stack is whole")
	assert_true(view._paper.paper.stamp_slot.visible, why + ": stamped")
	assert_eq(view._paper.scale, Vector2.ONE)
	assert_almost_eq(view._paper.rotation, _places["paper"][2], 0.001)
	var panels := _panels(view)
	for key: String in panels:
		assert_eq(panels[key].visible, _places[key][0], "%s: %s is there or not" % [why, key])
		assert_almost_eq(panels[key].position, _places[key][1], Vector2.ONE * 0.5, "%s: %s in its place" % [why, key])
	assert_eq(view.stage.nearer(), 1.0, why + ": the camera is still")
	assert_almost_eq(view.stage.camera.yaw_deg, view.look.yaw_deg, 0.01)


func test_the_board_opens_one_thing_after_another() -> void:
	var view := _opened("hand", RaidBoardEvent.Length.FIRST)
	watch_signals(view)
	assert_eq(view.marks.modulate.a, 1.0, "the raided site is there from the first frame")
	assert_eq(view.marks.missing.size(), 5, "and nothing else on the map")
	for c: Control in [view._paper, view.fuse, view.crew, view._hand]:
		assert_false(c.visible, "nor round it: %s" % c.name)
	var plan: MeshInstance3D = view.stage._meshes["plan"]
	assert_false(plan.visible, "no blueprint yet")
	assert_false(view.stage._meshes["road"].visible, "nor black gaps where it will be: the city's own streets are lit")
	_run(view, 1.3 + TICK)
	assert_eq(view.stage.nearer(), 1.0)
	assert_true(plan.visible and view.stage._meshes["road"].visible)
	_run(view, 0.3)
	assert_true(view._paper.visible, "their order")
	assert_false(view._paper.paper.stamp_slot.visible, "not stamped yet")
	assert_true(view.crew.visible and view._hand.visible, "the crew and the hand come with it")
	_run(view, 0.3)
	assert_true(view._paper.paper.stamp_slot.visible)
	assert_eq(float(view.marks.sizes[0]), 0.0, "nobody yet")
	_run(view, 0.45)
	assert_true(view.marks.sizes.is_empty(), "they are here")
	assert_true(view.marks.missing.has(RaidBoardMarks.ROUTES))
	_run(view, 0.5)
	assert_between(view.marks.route.drawn, 0.2, 0.8, "their line is being written")
	assert_false(view.fuse.visible)
	_run(view, 0.5)
	assert_gt(float(view.marks.crosses[0]), 1.0, "it is for this site")
	_run(view, 0.7)
	assert_true(view.fuse.visible, "what they are after")
	assert_lt(view.fuse._filled, 1.0)
	assert_signal_not_emitted(view, "played_out")
	_run(view, 1.1)
	assert_signal_emitted(view, "played_out", "5 seconds in all")
	_assert_all_there(view, "played out")


func test_a_click_on_a_trap_opens_the_board_and_springs_it() -> void:
	var view := _opened("two", RaidBoardEvent.Length.FIRST)
	var trap := RaidBoardHands.target("corner", int(view.model.frames[0]["reaches"][0]["trap"]))
	_run(view, 1.5)
	assert_true(view.cues.running(), "it still plays")
	assert_true(view.marks.missing.has(RaidBoardMarks.PIECES), "the other pieces are still to come, the traps lie there")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = view.marks.spot_of(trap)
	watch_signals(view)
	for part: RaidBoardPart in view._parts:
		if part is RaidBoardOpening:
			(part as RaidBoardOpening)._on_shield(click)
	assert_signal_emitted_with_parameters(view, "played", [{"do": "spring", "trap": int(trap["id"])}])


func test_a_click_on_a_card_opens_the_board_and_takes_it() -> void:
	var view := _opened("first", RaidBoardEvent.Length.FIRST)
	_run(view, 1.3 + 0.1 + view.look.number(&"SLIDE_SECONDS") + TICK)
	assert_lt(1.3 + 0.1 + view.look.number(&"SLIDE_SECONDS"), 2.5)
	var card: RaidBoardCard = view.cards["WALL"]
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.global_position = card.get_global_rect().get_center()
	for part: RaidBoardPart in view._parts:
		if part is RaidBoardOpening:
			(part as RaidBoardOpening)._on_shield(press)
	assert_false(view.cues.running(), "all of it is there")
	assert_eq(view.marks.hands.held, "WALL")


func test_later_raids_open_in_three_seconds() -> void:
	var view := _opened("hand", -1)
	assert_true(view.event.seen.is_empty())
	_run(view, 1.4)
	assert_true(view.event.seen.has("OPENING"), "the campaign remembers that it has seen it")
	view = _opened("hand", RaidBoardEvent.Length.LATER)
	watch_signals(view)
	_run(view, 2.8)
	assert_signal_not_emitted(view, "played_out")
	_run(view, 0.3)
	assert_signal_emitted(view, "played_out")
	_assert_all_there(view, "later")


func test_a_press_opens_the_board_at_once_and_does_nothing_else() -> void:
	for at: float in [0.0, 0.7, 1.7, 2.8, 4.0]:
		var view := _opened("hand", RaidBoardEvent.Length.FIRST)
		watch_signals(view)
		_run(view, at)
		var press := InputEventMouseButton.new()
		press.button_index = MOUSE_BUTTON_LEFT
		press.pressed = true
		press.position = view.marks.site_pixel(0)
		view._gui_input(press)
		_assert_all_there(view, "pressed at %.1f" % at)
		assert_signal_not_emitted(view, "played")
		assert_eq(view.marks._pencil.mark("join1").progress, 1.0, "the ring is drawn")
		assert_false(view.cues.running())
		_run(view, 1.0)
		_assert_all_there(view, "a second after %.1f" % at)
		assert_false(view._parts.any(func(p: RaidBoardPart) -> bool: return p.pressed()), "the next press is for the board")


func test_it_goes_on_from_the_city() -> void:
	var view := _opened("hand", RaidBoardEvent.Length.FIRST, true)
	watch_signals(view)
	assert_true(view._paper.visible and view._paper.paper.stamp_slot.visible, "the order lies there")
	assert_eq(view.marks.missing, [RaidBoardMarks.RINGS, RaidBoardMarks.PLACES, RaidBoardMarks.PIECES, RaidBoardMarks.POSTS] as Array[StringName], "and the line")
	assert_eq(float(view.marks.sizes[0]), 0.0, "nobody stands there yet")
	assert_false(view.fuse.visible or view.crew.visible or view._hand.visible)
	_run(view, 2.3)
	assert_signal_emitted(view, "played_out")
	_assert_all_there(view, "from the city")
	view.open(view.model, 0)
	assert_true(view.crew.visible, "only once: the next raid is simply there")


func test_the_way_in_starts_where_the_city_looked() -> void:
	var view := _opened("hand", RaidBoardEvent.Length.FIRST)
	var from := view.stage.camera.copy()
	from.ortho *= 2.0
	from.target += Vector3(40, 0, 10)
	(view._parts.back() as RaidBoardOpening).from_pose = from
	view.open(view.model, 0, true)
	assert_almost_eq(view.stage.camera.ortho, from.ortho, 0.01)
	assert_almost_eq(view.stage.camera.target, from.target, Vector3.ONE * 0.01)
	_run(view, 1.4)
	assert_eq(view.stage.nearer(), 1.0, "and ends over the raid")
	view.open(view.model, 0, true)
	assert_eq(view.stage.camera.yaw_deg, view.look.arrive_from.x, "that was for one raid")


func test_the_last_raid_marks_all_it_is_after() -> void:
	var view := _opened("last", RaidBoardEvent.Length.LATER)
	watch_signals(view)
	_run(view, 1.3)
	assert_false(view.go.visible, "START waits")
	for i in 3:
		_run(view, 2.1 if i == 0 else 0.4)
		assert_true(view.marks.crosses.has(i), "site %d is meant" % i)
		assert_eq(view.marks.crosses.size(), 1, "one after another")
	_run(view, 2.0)
	assert_signal_emitted(view, "played_out", "6 seconds")
	assert_true(view.go.visible)


func test_the_raid_goes_on_over_the_opening() -> void:
	var view := _opened("hand", RaidBoardEvent.Length.FIRST)
	_run(view, 0.5)
	view.show_frame(1, true)
	assert_eq(view.marks.missing, [] as Array[StringName])
	assert_true(view._paper.visible and view.crew.visible and view.fuse.visible)
	assert_false(view.cues.running())


func test_without_motion_the_board_is_there() -> void:
	Settings.reduce_motion = true
	for city: bool in [false, true]:
		var view := _opened("hand", RaidBoardEvent.Length.FIRST, city)
		_assert_all_there(view, "no motion")


func test_who_came_during_an_event_appears_when_the_camera_is_back() -> void:
	var view := _view("last", 15, RaidBoardRound.new())
	view.event.off = false
	view.show_frame(16)
	for i in 200:  # until the camera is down there, however long its list is
		if view._in >= 1.0:
			break
		_run(view, TICK)
	_run(view, 0.6)
	view.show_frame(17)
	var fresh: Array = (view.model.frames[17]["units"] as Array).filter(func(u: Dictionary) -> bool: return int(u["group"]) == 1 and int(u["corner"]) >= 0)
	var id := int(fresh[0]["id"])
	assert_true(view.at_event(), "they are still down there")
	assert_eq(float(view.marks.sizes[id]), 0.0)
	for i in 400:
		if view._in <= 0.0:
			break
		_run(view, TICK)
	assert_false(view.at_event())
	assert_eq(view.marks.rings, [1] as Array[int], "back, the ring still says where")
	assert_eq(float(view.marks.sizes[id]), 0.0)
	_run(view, 0.2)
	assert_gt(float(view.marks.sizes[id]), 1.0, "there they are")
	assert_eq(view.marks.rings, [] as Array[int])
	_run(view, 1.7)
	assert_true(view.marks.sizes.is_empty())
	assert_true(view.go.visible)


func test_the_city_is_in_the_first_picture() -> void:
	var view := _view("hand", 0, RaidBoardRound.new())
	var city: SubViewport = view.stage._view
	assert_eq(city.render_target_update_mode, SubViewport.UPDATE_ALWAYS, "a board just opened draws its city at once")
	RenderingServer.frame_post_draw.emit()
	assert_eq(city.render_target_update_mode, SubViewport.UPDATE_WHEN_VISIBLE, "and after that only while it is seen")
	view.stage.show_raid(view.model, view.size)
	view.stage.freeze(true)
	RenderingServer.frame_post_draw.emit()
	assert_eq(city.render_target_update_mode, SubViewport.UPDATE_DISABLED, "a panel over it keeps it still")
	view.stage.show_raid(view.model, view.size)
	assert_eq(city.render_target_update_mode, SubViewport.UPDATE_DISABLED, "nor does a new raid wake it")
