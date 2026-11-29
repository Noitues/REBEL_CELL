extends GutTest
## PHB2 (designer 2026-11-29): the ROSTER spread and the reward deck page share one book size; V (not Tab / Ctrl+Tab) opens the
## ARCHIVE and R the ROSTER on every screen; the key binder never hands V / R to a screen's control; every doctrine slot is open
## from the start.


func _session() -> BCampaignSession:
	var g := BCampaignSession.new_campaign(2)
	g.move("op:" + g.cr.op_classes[0])
	g.move("op:" + g.cr.op_classes[1])
	g.move("start")
	return g


func _key(code: Key, ctrl: bool = false) -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = true
	e.ctrl_pressed = ctrl
	return e


func test_the_roster_spread_is_the_reward_deck_pages_size() -> void:
	var look: NotebookLook = NotebookLook.shared()
	assert_eq(BRosterBook.book_size(), look.book_rect.size, "one open-book size for both")
	var deck_book := NotebookBook.new(0.0)  # the reward screen's sticker-sheet page: the whole book
	autofree(deck_book)
	assert_eq(deck_book.size, BRosterBook.book_size())
	var host := Control.new()
	host.size = Vector2(1280, 720)
	add_child_autofree(host)
	var rb := BRosterBook.new().setup(_session(), -1)
	host.add_child(rb)
	assert_eq(rb.stage_node().size, BRosterBook.book_size())
	assert_lte(BRosterBook.book_size().y, 720.0, "it still fits at 1280 x 720")


func test_a_opens_the_archive_on_every_screen_and_tab_does_not() -> void:
	var g: BCampaignSession = _session()
	var host := Control.new()
	host.size = Vector2(1280, 720)
	add_child_autofree(host)
	var books := BHudBooks.new()
	host.add_child(books)
	books.set_session(g)
	for screen in [BCampaignState.SCREEN_MAP, BCampaignState.SCREEN_FIGHT, BCampaignState.SCREEN_RAID]:
		g.c.screen = screen
		books._key(_key(KEY_TAB))
		books._key(_key(KEY_TAB, true))
		assert_eq(books.open_id, &"", "Tab and Ctrl+Tab open nothing (%s)" % screen)
		books._key(_key(KEY_V))
		assert_eq(books.open_id, BHudBooks.ARCHIVE, "V opens the ARCHIVE (%s)" % screen)
		books.close_now()
	books._key(_key(KEY_R))
	assert_eq(books.open_id, BHudBooks.ROSTER, "R opens the ROSTER")
	books.close_now()
	books.blocked_of = func() -> bool: return true
	books._key(_key(KEY_V))
	assert_eq(books.open_id, &"", "a menu up: V is the menu's")


func test_the_key_binder_never_hands_v_or_r_to_a_screen() -> void:
	var b := Button.new()
	add_child_autofree(b)
	assert_null(KeyBind.attach(b, b, KEY_V), "V is the ARCHIVE's")
	assert_null(KeyBind.attach(b, b, KEY_R), "R is the ROSTER's")
	assert_false(b.has_meta(KeyBind.META))
	assert_not_null(KeyBind.attach(b, b, KEY_J), "other letters bind")
	assert_not_null(KeyBind.attach(b, b, KEY_A), "A stays free for the pause menu and the confirm")


func test_every_doctrine_slot_is_open_from_the_start() -> void:
	var g: BCampaignSession = _session()
	assert_true(g.c.doc_ms.is_empty(), "no milestone reached yet")
	var want: int = mini(BCellConfigData.shipped().slots_max, maxi(1, g.c.hq_max))
	assert_eq(g.cell.slots(), want)
	assert_gt(want, 1)
