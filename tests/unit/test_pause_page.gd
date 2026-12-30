extends GutTest
## The pause page (docs/storyboards/transitions/P1_pause.md): it stands and works from its first frame, and nothing of it is cut off.

var _live := false


func before_each() -> void:
	_live = Motion.force_live
	Motion.force_live = true
	RunManager.scene_switching_enabled = false
	RunManager.new_campaign(51)


func after_each() -> void:
	Motion.force_live = _live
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
	var scroll := menu.resume_button.get_parent() as Control
	while not scroll is ScrollContainer:
		scroll = scroll.get_parent() as Control
	var room := scroll.get_global_rect()
	for b: Control in menu._stickers:
		assert_true(room.encloses(b.get_global_rect().grow(VinylSticker.FOCUS_HALO_PX)), "%s with its halo" % b.name)
