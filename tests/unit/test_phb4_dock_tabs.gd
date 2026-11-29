extends GutTest
## PHB4 / DOCK2 / PHB5: BHudBooks shows the kit's R / V index tabs parked at the fixed top-right anchor; a tab press drops the notebook in
## (book_pose t 0 -> 1) and opens its book; a second press closes it (the drop in reverse).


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


func test_tabs_park_at_the_top_right_by_peek() -> void:
	var b: BHudBooks = _dock()
	assert_eq(b.tabs.size(), 2)
	for i in 2:
		assert_almost_eq(b.tabs[i].position.y + b.tabs[i].size.y, NbTabSlide.TOP_INSET + NbTabSlide.PEEK + NbTabSlide.EDGE_PEEK, 0.01)
		assert_almost_eq(b.tabs[i].position.x, NbTabSlide.tab_rect(i, b.size).position.x, 0.01)


func test_a_tab_press_opens_and_closes_its_book_and_the_tabs_stay() -> void:
	var b: BHudBooks = _dock()
	b.tabs[1].pressed.emit()
	assert_eq(b.open_id, BHudBooks.ARCHIVE)
	assert_eq(b.get_child(b.get_child_count() - 1), b.tabs[1], "tabs stay above the book")
	b.tabs[0].pressed.emit()
	assert_eq(b.open_id, BHudBooks.ARCHIVE, "one book at a time")
	await wait_frames(2)
	b.complete_motion()
	if b.stage != null:
		b.stage.skip()
	b._layout()
	assert_almost_eq(b.tabs[1].position.x, NbTabSlide.tab_rect(1, b.size).position.x, 0.01, "the tab stays at the corner while its book is open")
	b.tabs[1].pressed.emit()
	if b.stage != null:
		b.stage.skip()
	b.complete_motion()
	assert_eq(b.open_id, &"")
	b._layout()
	assert_almost_eq(b.tabs[1].position.y + b.tabs[1].size.y, NbTabSlide.TOP_INSET + NbTabSlide.PEEK + NbTabSlide.EDGE_PEEK, 0.01, "parked again")


## PHB5: the cover is posed by `NbTabSlide.book_pose` while it drops: mid-drop it is turned, at 1 it is upright on the open rect.
func test_the_drop_poses_the_cover_by_the_kit() -> void:
	var b: BHudBooks = _dock()
	b.open_roster()
	await wait_frames(2)
	if b.stage == null or b.stage.state != NotebookStage.State.PARKED:
		pending("the headless open lands at once")
		return
	b.drop_dir = 1
	b._drop_to(0.5)
	var pose: Dictionary = NbTabSlide.book_pose(b.size, 0.5, b._rest)
	assert_almost_eq(b.stage.cover.rotation, float(pose["rot"]), 0.001)
	assert_gt(b.stage.cover.rotation, 0.0, "turned mid-drop")
	assert_almost_eq(b.stage.cover.position.x, (pose["pivot"] as Vector2).x - b.stage.cover.size.x, 0.5)
	b.complete_motion()
	assert_almost_eq(b.stage.cover.rotation, 0.0, 0.001)
	assert_false(b.motion_running())
