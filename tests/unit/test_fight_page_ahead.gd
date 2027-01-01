extends GutTest
## The page of a fight that is made while the camera flies in: unseen and deaf until it is taken, and then the page that would have been made at once.

const PIECES := 60  # more pictures than it has pieces

var _body: Control
var _ahead: FightPageAhead


func before_each() -> void:
	Motion.force_live = true
	_body = Control.new()
	_body.size = Vector2(1280, 720)
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child_autofree(_body)
	_ahead = FightPageAhead.new()
	_ahead.body = _body
	add_child_autofree(_ahead)


func after_each() -> void:
	Motion.force_live = false


func _fight() -> FwFightController:
	return FwFightController.start(FwFightController.DEFAULT_ENEMY, FwFightController.DEFAULT_SEED, FwFightController.DEFAULT_FAMILY, FwFightController.DEFAULT_MODE, PackedStringArray())


func _at_once(fight: FwFightController) -> FwFightScreen:
	var page := (load(BGame.FW_FIGHT_PATH) as PackedScene).instantiate() as FwFightScreen
	page.bound = true
	_body.add_child(page)
	page.bind(fight.state, fight.content)
	page.view.wheel.clear = true
	return page


## Everything on the page that is there to be seen: its place, its size, whether it shows, what it says.
func _told(page: FwFightScreen) -> PackedStringArray:
	var out := PackedStringArray()
	for n: Node in page.find_children("*", "CanvasItem", true, false):
		var c := n as CanvasItem
		if c.get_viewport() != page.get_viewport():
			continue  # where the faces of the cards are made: no part of the page
		var at := (c as Control).get_rect() if c is Control else Rect2()
		out.append("%s %s %s %s %s" % [c.get_class(), c.visible, at, c.modulate, c.get("text")])
	return out


## The width of every mark on the ring.
func _pen(page: FwFightScreen) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for n: Node in page.view.wheel.find_children("*", "", true, false):
		if n is GreasePencilMark:
			out.append((n as GreasePencilMark).width())
	assert_gt(out.size(), 0)
	return out


func _same(page: FwFightScreen, other: FwFightScreen) -> void:
	var a := _told(page)
	var b := _told(other)
	assert_eq(a.size(), b.size(), "as many things")
	for i in mini(a.size(), b.size()):
		if a[i] != b[i]:
			fail_test("thing %d: %s, made at once: %s" % [i, a[i], b[i]])


func test_it_comes_piece_by_piece_and_nobody_sees_or_feels_it() -> void:
	var fight := _fight()
	_ahead.start(fight.state, fight.content)
	assert_eq(_body.get_child_count(), 0, "nothing in the picture in which it begins")
	await wait_process_frames(PIECES)
	assert_true(_ahead._left.is_empty(), "all its pieces are there")
	var page := _body.get_child(0) as FwFightScreen
	assert_eq(page.modulate.a, 0.0)
	assert_false(page.can_process(), "no key and no motion")
	assert_eq(page.get_mouse_filter_with_override(), Control.MOUSE_FILTER_IGNORE)
	assert_eq(_body.mouse_filter, Control.MOUSE_FILTER_IGNORE, "the street still has the mouse")


func test_taken_it_is_the_page_that_is_made_at_once() -> void:
	var fight := _fight()
	_ahead.start(fight.state, fight.content)
	await wait_process_frames(PIECES)
	var page := _ahead.take(fight.state)
	var other := _at_once(fight)
	await wait_process_frames(2)
	_same(page, other)
	assert_eq(str(page.view.wheel.state), str(other.view.wheel.state), "the same ring")
	assert_eq(_pen(page), _pen(other), "drawn with the same pen")
	assert_eq(page.modulate.a, 1.0)
	assert_true(page.can_process())
	assert_eq(_body.mouse_filter, Control.MOUSE_FILTER_STOP)
	assert_null(_ahead.take(fight.state), "it is given away once")


func test_the_pen_is_as_wide_on_every_ring_and_in_every_window() -> void:
	var fight := _fight()
	var first := _at_once(fight)
	var pen := _pen(first)
	await wait_process_frames(2)
	assert_eq(_pen(first), pen, "the page fitted to the window changes nothing")
	first.view.show_wheel(first.controller.model())
	await wait_process_frames(2)  # the marks of the ring before are gone
	assert_eq(_pen(first), pen, "a later ring of the fight")
	_body.size = Vector2(1920, 1080)
	var large := _at_once(fight)
	await wait_process_frames(2)
	assert_eq(large.view.frame.scale, Vector2.ONE)
	assert_eq(_pen(large), pen, "the size it was approved at")
	var door := RingPicture.of(fight.model(), "door")
	add_child_autofree(door)
	var on_door := PackedFloat32Array()
	for n: Node in door.find_children("*", "", true, false):
		if n is GreasePencilMark:
			on_door.append((n as GreasePencilMark).width())
	assert_eq(on_door, pen, "the ring on the door")


func test_who_comes_early_gets_it_whole() -> void:
	var fight := _fight()
	_ahead.start(fight.state, fight.content)
	await wait_process_frames(2)
	var page := _ahead.take(fight.state)
	var other := _at_once(fight)
	await wait_process_frames(2)
	_same(page, other)


func test_the_page_of_another_fight_is_thrown_away() -> void:
	var fight := _fight()
	_ahead.start(fight.state, fight.content)
	await wait_process_frames(PIECES)
	assert_null(_ahead.take(_fight().state))
	await wait_process_frames(1)
	assert_eq(_body.get_child_count(), 0)


func test_without_motion_nothing_is_made_ahead() -> void:
	Motion.force_live = false
	var fight := _fight()
	_ahead.start(fight.state, fight.content)
	await wait_process_frames(3)
	assert_eq(_body.get_child_count(), 0)
	assert_null(_ahead.take(fight.state))
