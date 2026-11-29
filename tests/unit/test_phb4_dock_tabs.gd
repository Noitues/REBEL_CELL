extends GutTest
## PHB4 / DOCK2: BHudBooks shows the kit's R / V index tabs parked at the top right, a tab press opens and closes its book.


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


func test_tabs_park_at_the_top_right_by_peek() -> void:
	var b: BHudBooks = _dock()
	assert_eq(b.tabs.size(), 2)
	assert_false(b.edge_left)
	for i in 2:
		assert_almost_eq(b.tabs[i].position.y + b.tabs[i].size.y, NbTabSlide.TOP_INSET + NbTabSlide.PEEK + NbTabSlide.EDGE_PEEK, 0.01)
		assert_almost_eq(b.tabs[i].position.x, NbTabSlide.tab_rect(i, b.size).position.x, 0.01)
	assert_eq(b.reserve, 0.0)


## DOCK2: a wall at the right no longer moves the dock or keeps a strip: the top right stays where it is.
func test_a_wall_at_the_right_does_not_move_the_dock() -> void:
	var b: BHudBooks = _dock()
	_wall(b.get_parent(), Rect2(b.size.x - 400.0, 60.0, 400.0, 600.0))
	b._scan()
	b._layout()
	assert_false(b.edge_left)
	assert_eq(b.reserve, 0.0)
	assert_almost_eq(b.tabs[0].position.x, NbTabSlide.tab_rect(0, b.size).position.x, 0.01)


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
	assert_almost_eq(b.tabs[1].position.x, NbTabSlide.tab_rect(1, b.size).position.x, 0.01, "the tab stays at the corner while its book is open")
	b.tabs[1].pressed.emit()
	if b.stage != null:
		b.stage.skip()
	assert_eq(b.open_id, &"")
	b._layout()
	assert_almost_eq(b.tabs[1].position.y + b.tabs[1].size.y, NbTabSlide.TOP_INSET + NbTabSlide.PEEK + NbTabSlide.EDGE_PEEK, 0.01, "parked again")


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
