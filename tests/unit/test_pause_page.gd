extends GutTest
## The pause page (docs/storyboards/transitions/P1_pause.md): it stands and works from its first frame, and nothing of it is cut off.

var _live := false


func before_each() -> void:
	_live = Motion.force_live
	Motion.force_live = true
	RunManager.scene_switching_enabled = false


func after_each() -> void:
	Settings.by_mouse = false
	Motion.force_live = _live
	Settings.by_mouse = false  # the clicks set it
	RunManager.reset()
	RunManager.scene_switching_enabled = true


func test_it_stands_in_its_first_frame_and_a_page_from_it_too() -> void:
	var menu := PauseMenu.new()
	add_child_autofree(menu)
	assert_false(PageTransition.running(menu._panel), "no entrance")
	assert_eq(menu._panel.modulate.a, 1.0)
	menu.show_options()
	assert_false(PageTransition.running(menu.settings_panel), "nor for options: no empty frame between")
	assert_true(menu.settings_panel.is_visible_in_tree())


func test_no_sticker_or_halo_is_cut_off() -> void:
	var menu := PauseMenu.new()
	add_child_autofree(menu)
	await wait_process_frames(3)
	menu.offer_restart()
	await wait_process_frames(2)
	for b: Control in menu._stickers:
		assert_true((b.get_parent() as Control).get_global_rect().encloses(b.get_global_rect().grow(PauseMenu.PEEL_ROOM)), "%s with its peel" % b.name)
		var key := b.get_node(KeyBind.HINT_NAME) as Label
		assert_true((b.get_parent() as Control).get_global_rect().encloses(key.get_global_rect()), "%s: its key is on the paper" % b.name)
		assert_false(b.get_global_rect().intersects(key.get_global_rect()), "%s: beside it" % b.name)
	for words: Label in menu._panel.right_page.find_children("*", "Label", true, false):
		assert_true(menu._panel.right_page.get_global_rect().encloses(words.get_global_rect()), "'%s' is on the paper" % words.text)


func _click(at: Vector2) -> void:
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = at
		e.global_position = at
		get_viewport().push_input(e, true)


func _on_top() -> PauseMenu:
	var over: CanvasLayer = add_child_autofree(CanvasLayer.new())
	over.layer = 200  # over the test runner's own window
	var menu := PauseMenu.new()
	over.add_child(menu)
	return menu


func test_options_is_a_spread_of_the_book_and_a_press_counts() -> void:
	var before := Settings.snapshot()
	var menu := _on_top()
	menu.show_options()
	await wait_process_frames(2)
	assert_false(menu._panel.visible, "PAUSE waits under it")
	var row := menu.settings_panel.rows[&"vsync"] as PenChoice
	var was := Settings.vsync
	_click(row.global_position + row.box(1 if was else 0).get_center())
	assert_eq(Settings.vsync, not was)
	var music := menu.settings_panel.rows[&"music_volume"] as PenSlider
	_click(music.global_position + Vector2(menu.look.choice_x + menu.look.slider_w * 0.5, music.size.y * 0.5))
	assert_almost_eq(Settings.music_volume, 0.5, 0.001)
	menu.settings_panel.reset_all()
	assert_eq(row.chosen, 0, "the row follows: V-sync is on by default")
	for r: Control in menu.settings_panel.rows.values():
		if r is PenChoice:
			var last := (r as PenChoice).box((r as PenChoice).words.size() - 1)
			assert_lt(r.position.x + last.end.x, (r.get_parent() as Control).size.x, "its last answer is on the paper")
	menu.settings_panel.back_button.pressed.emit()
	assert_null(menu.settings_panel)
	assert_true(menu._panel.visible)
	Settings.restore(before)


func test_codex_tells_the_rules_of_this_campaign() -> void:
	var menu := _on_top()
	menu.show_codex()
	await wait_process_frames(2)
	var codex := menu.codex_note
	var glossary := BCardText.glossary()
	assert_gt(codex.entries.size(), glossary.size(), "the words and what a segment can carry")
	var at := codex.entries.size() - 1
	_click(codex.names[at].get_global_rect().get_center())
	assert_eq(codex.open, at)
	for i in codex.entries.size():
		codex.show_entry(i)
		await wait_process_frames(1)
		assert_true(codex.book.left_page.get_global_rect().encloses(codex.names[i].get_global_rect()), "'%s' is on the paper" % codex.entries[i][0])
		for l: Label in codex._page.find_children("*", "Label", true, false):
			if not l.is_queued_for_deletion():
				assert_lt(l.get_global_rect().end.y, codex.back_button.global_position.y, "%s: what it says ends above BACK" % codex.entries[i][0])
