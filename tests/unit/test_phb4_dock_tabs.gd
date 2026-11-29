extends GutTest
## PHB4: BHudBooks shows the kit's R / V index tabs parked at the right edge (left where the right has no free band), a tab press opens
## and closes its book, and the open book's tab rides its edge.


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


func _wall(parent: Node, rect: Rect2) -> void:
	var wall := Control.new()
	parent.add_child(wall)
	wall.position = rect.position
	wall.size = rect.size
	wall.mouse_filter = Control.MOUSE_FILTER_STOP


func test_tabs_park_at_the_right_edge_by_peek() -> void:
	var b: BHudBooks = _dock()
	assert_eq(b.tabs.size(), 2)
	assert_false(b.edge_left)
	for i in 2:
		assert_almost_eq(b.size.x - b.tabs[i].position.x, NbTabSlide.PEEK, 0.01)
	assert_eq(b.reserve, 0.0)


func test_a_wall_at_the_right_moves_the_dock_to_the_left_edge() -> void:
	var b: BHudBooks = _dock()
	_wall(b.get_parent(), Rect2(b.size.x - 400.0, 60.0, 400.0, 600.0))
	b._scan()
	b._layout()
	assert_true(b.edge_left, "the right has no free band")
	assert_eq(b.reserve, 0.0)
	assert_almost_eq(b.tabs[0].position.x, NbTabSlide.PEEK, 0.01, "mirrored: the tab sticks out of the left edge")
	_wall(b.get_parent(), Rect2(0.0, 60.0, 400.0, 600.0))
	b._scan()
	assert_false(b.edge_left)
	assert_gt(b.reserve, 0.0, "neither edge is free: the reserve strip")


func test_a_tab_press_opens_and_closes_its_book_and_the_tab_rides() -> void:
	var b: BHudBooks = _dock()
	b.tabs[1].pressed.emit()
	assert_eq(b.open_id, BHudBooks.ARCHIVE)
	assert_eq(b.get_child(b.get_child_count() - 1), b.tabs[1], "tabs stay above the book")
	b.tabs[0].pressed.emit()
	assert_eq(b.open_id, BHudBooks.ARCHIVE, "one book at a time")
	await wait_frames(2)
	b.stage.skip()
	b._layout()
	assert_lt(b.tabs[1].position.x, b.size.x - NbTabSlide.PEEK, "the open book's tab rides its edge")
	b.tabs[1].pressed.emit()
	if b.stage != null:
		b.stage.skip()
	assert_eq(b.open_id, &"")
	b._layout()
	assert_almost_eq(b.size.x - b.tabs[1].position.x, NbTabSlide.PEEK, 0.01, "parked again")


## PHB4b: the HQ stage stops at the kit's reserve strip, so no HQ panel reaches the tabs' edge.
func test_hq_panels_keep_the_reserve_strip_free() -> void:
	var g := _session()
	var screen := (load("res://scenes/b/b_hq.tscn") as PackedScene).instantiate() as BHqScreen
	var holder := Control.new()
	holder.size = Vector2(1280, 720)
	add_child_autofree(holder)
	holder.add_child(screen)
	screen.setup(g)
	await wait_frames(2)
	var stage: Control = screen.find_child("Stage", true, false) as Control
	assert_not_null(stage)
	assert_lte(stage.get_global_rect().end.x, 1280.0 - NbTabSlide.reserve_px() + 1.0, "the stage ends before the strip")
	BView.free_buried()
