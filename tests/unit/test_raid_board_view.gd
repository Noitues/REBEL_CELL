extends GutTest
## The slow-burn raid board (look B2), tier fast: one flow test for the screen on a recorded raid of the browser build.
## It opens, every frame can be shown, the pieces in hand follow the frame, a trap in hand is set down where the
## player points, and the view never changes the raid it draws.

const DIR := "res://tools/raid_board_lab/fixtures/"
const SCREEN := Vector2(1280, 720)

static var _city: RaidBoardCity


func before_all() -> void:
	_city = RaidBoardCity.read(DIR + "city.json")


func after_all() -> void:
	_city = null


func _open(raid: String) -> RaidBoardView:
	var view := RaidBoardView.new()
	add_child_autofree(view)
	view.size = SCREEN
	view.open(RaidBoardModel.read(DIR + "raid_%s.json" % raid, _city))
	return view


func _frame_with(m: RaidBoardModel, ok: Callable) -> int:
	for i in m.frames.size():
		if ok.call(m.frames[i]):
			return i
	return -1


func test_a_recorded_raid_plays_through_on_the_board() -> void:
	var view := _open("first")
	var before := hash(view.model.data)
	for i in view.model.frames.size():
		view.show_frame(i)
		await get_tree().process_frame
	assert_eq(view.model.frames.back()["phase"], "done", "the record ends with the raid")
	assert_false(view.go.visible, "nothing left to press")
	assert_eq(hash(view.model.data), before, "the board only draws")


func test_every_street_of_the_raid_is_on_the_free_part_of_the_screen() -> void:
	for raid: String in ["first", "middle", "last"]:
		var view := _open(raid)
		var k := SCREEN.y / 1080.0
		var s := view.look.safe * k
		var room := Rect2(s.x, s.y, SCREEN.x - s.x - s.z, SCREEN.y - s.y - s.w).grow(1.0)
		for c in view.model.corners:
			assert_true(room.has_point(view.stage.pixel(c)), "%s: corner %s in the safe room" % [raid, c])
		var p := view.model.corners[0]
		assert_almost_eq(view.stage.city_point(view.stage.pixel(p)), p, Vector2.ONE, "pointing finds the corner again")


func test_a_trap_in_hand_goes_to_the_slot_under_the_pointer() -> void:
	var view := _open("first")
	var i := _frame_with(view.model, func(f: Dictionary) -> bool:
		return f["phase"] == "plan" and not (f["slots"] as Array).is_empty() and int(f["stock"]["traps"]["FIRE"]) > 0)
	assert_gt(i, -1, "a planning frame with a CAR FIRE in hand")
	view.show_frame(i, true)
	watch_signals(view)
	var slot := int(view.model.frames[i]["slots"][0])
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = view.stage.pixel(view.model.corners[slot])
	view._gui_input(click)
	assert_signal_not_emitted(view, "trap_placed", "nothing in hand yet")
	var card: RaidBoardCard = view.cards["FIRE"]
	card.button_pressed = true
	card.pressed.emit()
	view._gui_input(click)
	assert_signal_emitted_with_parameters(view, "trap_placed", ["FIRE", slot])
	view.go.pressed.emit()
	assert_signal_emitted(view, "go_pressed")


func test_the_evidence_bands_follow_the_marks() -> void:
	var m := RaidBoardModel.read(DIR + "raid_first.json", _city)
	var bands: Array = m.data["bands"]
	assert_eq(m.band(int(m.data["evidence"])), 0, "nothing burned")
	assert_eq(m.band(int(bands[0])), 1, "on the first mark")
	assert_eq(m.band(0), 5, "all burned")


func test_a_file_that_is_no_raid_is_refused() -> void:
	assert_null(RaidBoardModel.read(DIR + "city.json", _city))
	assert_null(RaidBoardCity.read(DIR + "raid_first.json"))
	assert_null(RaidBoardModel.read(DIR + "missing.json", _city))
