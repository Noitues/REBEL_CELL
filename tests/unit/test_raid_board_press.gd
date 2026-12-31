extends GutTest
## What the raid's board says to somebody who has never played one (RaidBoardPress), tier fast: PRESS once, and why a card is grey.

const DIR := "res://tools/raid_board_lab/fixtures/"
const SCREEN := Vector2(1280, 720)


func after_each() -> void:
	Settings.by_mouse = false  # the clicks set it


func _open(learns: bool) -> RaidBoardView:
	var view := RaidBoardView.new()
	add_child_autofree(view)
	view.size = SCREEN
	var press := RaidBoardPress.new()
	press.learns = learns
	view.join(press)
	view.open(RaidBoardModel.read(DIR + "raid_first.json", RaidBoardCity.read(DIR + "city.json"), RaidBoardBook.read(DIR + "book.json")))
	return view


func _part(view: RaidBoardView) -> RaidBoardPress:
	return view.parts().filter(func(p: RaidBoardPart) -> bool: return p is RaidBoardPress)[0]


func _catches(f: Dictionary, corner: int) -> bool:
	return (f["reaches"] as Array).any(func(q: Dictionary) -> bool: return int(q.get("trap", -1)) == corner)


func test_press_stands_at_the_first_trap_that_can_go_off_and_never_again() -> void:
	var view := _open(true)
	var part := _part(view)
	var at := -1
	var gone := false
	for i in view.model.frames.size():
		view.show_frame(i, true)
		part.advance(0.1)
		var f: Dictionary = view.model.frames[i]
		if at < 0:
			at = part.corner
			assert_eq(at >= 0, (f["reaches"] as Array).any(func(q: Dictionary) -> bool: return q.has("trap")), "frame %d: with the first one" % i)
		gone = gone or (at >= 0 and not _catches(f, at))
		var says := at >= 0 and not gone
		assert_eq(part.corner >= 0, says, "frame %d" % i)
		if says and not view.at_event():
			assert_true(part.press.visible)
			assert_eq(part.press.text, "PRESS")
			assert_lt(part.press.get_rect().get_center().distance_to(view.marks.spot_of(RaidBoardHands.target("corner", at))), 120.0, "beside it")
		elif not says:
			assert_false(part.press.visible, "frame %d" % i)
	assert_true(gone, "the record goes past it")


func test_who_has_had_a_raid_is_told_nothing() -> void:
	var view := _open(false)
	for i in view.model.frames.size():
		view.show_frame(i, true)
		_part(view).advance(0.1)
		assert_false(_part(view).press.visible)


func test_a_grey_card_says_why() -> void:
	var f := {"phase": "run", "stock": {"roadblocks": 1, "traps": {"JAM": 2, "FOAM": 0}}, "used_up": {"roadblock": true, "trap": true}}
	assert_eq(RaidBoardPress.reason(f, "JAM"), "ONE TRAP A TURN")
	assert_eq(RaidBoardPress.reason(f, "WALL"), "ONE ROADBLOCK A TURN")
	assert_eq(RaidBoardPress.reason(f, "FOAM"), "NONE LEFT")
	f["used_up"] = {"roadblock": false, "trap": false}
	assert_eq(RaidBoardPress.reason(f, "JAM"), "", "one that can be taken has nothing to say")
	f["phase"] = "crew"
	assert_eq(RaidBoardPress.reason(f, "JAM"), "POST YOUR CREW FIRST")


func test_a_press_on_the_grey_card_itself_is_heard() -> void:
	var view := _open(false)
	view.show_frame(0, true)
	await get_tree().process_frame
	var card: RaidBoardCard = view.cards["JAM"]
	card.set_count(0)
	assert_true(card.disabled)
	var why := _part(view).why
	var own := gut.get_parent()  # GUT's own window lies over the card
	while own != null and not own is CanvasLayer:
		own = own.get_parent()
	if own != null:
		(own as CanvasLayer).hide()
	for down: bool in [true, false]:
		var b := InputEventMouseButton.new()
		b.button_index = MOUSE_BUTTON_LEFT
		b.pressed = down
		b.position = card.get_global_rect().get_center()
		b.global_position = b.position
		get_viewport().push_input(b, true)
	if own != null:
		(own as CanvasLayer).show()
	assert_true(card.disabled, "it stays as it is")
	assert_true(why.visible)
	assert_eq(why.text, "NONE LEFT")
	for c: RaidBoardCard in view.cards.values():
		assert_false(why.get_rect().intersects(Rect2(c.global_position - view.global_position, c.size)), "on no card: %s" % c.kind)
