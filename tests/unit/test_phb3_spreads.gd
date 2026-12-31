extends GutTest
## PHB3 (designer 2026-11-29): the ROSTER spread and the reward screen's deck book are open spreads of two equal pages that mirror
## about the spine, and nothing lies over the spread.

const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const MAX_MOVES := 400


func _session() -> BCampaignSession:
	var g := BCampaignSession.new_campaign(2)
	g.move("op:" + g.cr.op_classes[0])
	g.move("op:" + g.cr.op_classes[1])
	g.move("start")
	return g


func _assert_equal_mirrored(book: NotebookBook, what: String) -> void:
	var l: Rect2 = book.left_page_rect()
	var r: Rect2 = book.right_page_rect()
	assert_eq(l.size, r.size, "%s: the two pages are the same size" % what)
	assert_almost_eq(book.gutter() - l.end.x, r.position.x - book.gutter(), 0.01, "%s: the gap to the spine mirrors" % what)
	assert_almost_eq(l.position.x, book.size.x - r.end.x, 0.01, "%s: the outer margin mirrors" % what)
	assert_eq(l.position.y, r.position.y, "%s: same top" % what)


func test_roster_pages_are_equal_on_the_crew_page_and_an_operative_spread() -> void:
	var g: BCampaignSession = _session()
	var host := Control.new()
	host.size = Vector2(1280, 720)
	add_child_autofree(host)
	var rb := BRosterBook.new().setup(g, -1)
	host.add_child(rb)
	var book: NotebookBook = rb.stage_node().get_child(0) as NotebookBook
	assert_not_null(book)
	_assert_equal_mirrored(book, "crew page")
	assert_true(rb.open_op(g.c.crew[0].id))
	await wait_frames(2)
	book = rb.stage_node().get_child(0) as NotebookBook
	_assert_equal_mirrored(book, "operative spread")
	assert_eq(rb.stage_node().size, BRosterBook.book_size())
	assert_lte(book.size.y, 720.0)


func test_reward_deck_book_is_an_open_spread_with_nothing_over_it() -> void:
	var gs := BCampaignSession.new_campaign(7)
	for n in MAX_MOVES:
		if gs.c.screen == BCampaignState.SCREEN_REWARD:
			break
		var m: String = Driver.next_move(gs)
		if m == "" or not bool(gs.move(m)["ok"]):
			break
	assert_eq(gs.c.screen, BCampaignState.SCREEN_REWARD)
	var v := BRewardScreen.new()
	v.size = Vector2(1280, 720)
	add_child_autofree(v)
	v.refresh(gs)
	v.open_stack()
	var book: NotebookBook = v.find_child("NotebookBook", true, false) as NotebookBook
	assert_not_null(book)
	_assert_equal_mirrored(book, "deck book")
	assert_eq(book.size.x, BRosterBook.book_size().x, "the same width as the ROSTER spread")
	assert_not_null(v.find_child("StackSheetRight", true, false), "the right page carries deck stickers too")
	var rect: Rect2 = book.get_global_rect()
	assert_true(Rect2(Vector2.ZERO, Vector2(1280, 720)).encloses(rect), "the spread lies whole on the screen")
	for ch in book.get_parent().get_children():
		if ch != book and ch is Control and (ch as Control).visible:
			assert_false((ch as Control).get_global_rect().intersects(rect), "nothing over the spread: %s" % ch.name)
	v.close_stack()
	BView.free_buried()  # a rebuild buries the old nodes until the next move


func test_hq_archive_book_sits_lower_than_its_peek() -> void:
	assert_gt(BHqScreen.ARCHIVE_SINK, 0.0)
	assert_gt(BHqScreen.archive_peek() - BHqScreen.ARCHIVE_SINK, 20.0, "enough of the book shows to click")
