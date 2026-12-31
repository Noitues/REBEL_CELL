extends GutTest
## PHB4 / DOCK2 / PHB5 / PHB6: BHudBooks shows art's NbTabDock (the R / V index tabs on the parked book's edge) at the fixed top-right anchor;
## a tab press opens its book (the dock's set_pose t 0 -> 1: drop, turn, flip) and a second press closes it (the reverse); the tabs travel
## with the book.


func _session() -> BCampaignSession:
	var g := BCampaignSession.new_campaign(2)
	g.move("op:" + g.cr.op_classes[0])
	g.move("op:" + g.cr.op_classes[1])
	g.move("start")
	return g


func _dock() -> BHudBooks:
	var host := Control.new()
	host.size = Vector2(1280, 720)
	add_child_autofree(host)
	var books := BHudBooks.new()
	host.add_child(books)
	books.set_session(_session())
	return books


## A tab's rect on screen (its place in the dock's frame, through the frame's transform).
func _tab_screen_pos(b: BHudBooks, i: int) -> Vector2:
	var tab: NbIndexTab = b.tabs[i]
	return tab.get_global_transform().origin


func test_tabs_park_at_the_top_right_by_peek() -> void:
	var b: BHudBooks = _dock()
	assert_not_null(b.dock)
	assert_eq(b.tabs.size(), 2)
	for i in 2:
		var r: Rect2 = NbTabSlide.tab_rect(i, b.size)
		assert_almost_eq(r.position.y + r.size.y, NbTabSlide.TOP_INSET + NbTabSlide.PEEK + NbTabSlide.EDGE_PEEK, 0.01)
		assert_almost_eq(_tab_screen_pos(b, i).x, r.position.x, 1.0, "parked tab %d at the kit's anchor" % i)
	assert_eq(b.get_child(b.get_child_count() - 1), b.dock, "the dock is above everything")


func test_a_tab_press_opens_and_closes_its_book_and_the_tabs_travel() -> void:
	var b: BHudBooks = _dock()
	b.tabs[1].pressed.emit()
	assert_eq(b.open_id, BHudBooks.ARCHIVE)
	await wait_frames(2)
	b.complete_motion()
	# PT5a: the CLOSE sticker stands above the book and the tabs, so the dock is the top child below it
	var top: int = b.get_child_count() - 1
	assert_eq(b.get_child(top).name, &"CloseSticker", "the CLOSE sticker is the top child of the open book")
	assert_eq(b.get_child(top - 1), b.dock, "the dock stays above the book, under the CLOSE sticker")
	assert_eq(b.dock.t, 1.0, "open: the dock stands at t 1")
	b.tabs[0].pressed.emit()
	assert_eq(b.open_id, BHudBooks.ARCHIVE, "one book at a time")
	b.tabs[1].pressed.emit()
	b.complete_motion()
	assert_eq(b.open_id, &"")
	assert_eq(b.dock.t, 0.0, "parked again")
	assert_almost_eq(_tab_screen_pos(b, 1).x, NbTabSlide.tab_rect(1, b.size).position.x, 1.0)


## PHB6: the dock is posed by `NbTabDock.set_pose` while it drops: mid-way the book is turned and the tabs go with it.
func test_the_dock_poses_the_book_and_the_tabs() -> void:
	var b: BHudBooks = _dock()
	b.open_roster()
	await wait_frames(2)
	if b.drop_dir == 0:
		pending("the headless open lands at once")
		return
	b._drive(0.3)
	assert_almost_eq(b.dock.t, 0.3, 0.001)
	assert_gt(b.dock._frame.rotation, 0.0, "turned mid-drop")
	b.complete_motion()
	assert_almost_eq(b.dock._frame.rotation, 0.0, 0.001)
	assert_false(b.motion_running())
