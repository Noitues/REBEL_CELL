extends GutTest
## OPTS1 (alpha audit M5, L3, S3): the Campaign B options panel. Four tabs; no row the old game's panel carries
## that Campaign B does not read; every shown setting changes the Settings value Campaign B reads; every
## shown key is one Campaign B's views handle.

var _saved: Dictionary


func before_each() -> void:
	_saved = Settings.snapshot()


func after_each() -> void:
	Settings.restore(_saved)


func _panel() -> SettingsPanel:
	var p := SettingsPanel.new(true)
	add_child_autofree(p)
	return p


func test_b_mode_has_four_tabs_and_the_old_panel_keeps_its_five() -> void:
	var p := _panel()
	assert_eq(p.sections(), ["Video", "Audio", "Controls", "Effects"])
	assert_eq(p.section, "Video")
	var old := SettingsPanel.new()
	add_child_autofree(old)
	assert_eq(old.sections().size(), 5, "main's panel is unchanged")


func test_b_mode_shows_none_of_the_dropped_rows() -> void:
	var p := _panel()
	var dropped: Array = [p.scale_slider, p.colorblind_tiles, p.resolve_tiles, p.glyph_option, p.subtitles_check, p.typing_check,
		p.assist_check, p.glitch_preview, p.heat_glitch_check, p.high_contrast_check, p.skin_option, p.legend_check, p.log_check,
		p.language_option]
	for tab in p.sections():
		p.show_section(tab)
		for w in dropped:
			assert_false((w as Control).is_inside_tree(), "%s: a dropped row is not on the tab" % tab)


func test_every_shown_setting_changes_what_campaign_b_reads() -> void:
	var p := _panel()
	p.show_section("Effects")
	for pair in [[p.reduce_check, "reduce_effects"], [p.reduce_motion_check, "reduce_motion"], [p.flash_check, "flash_limiter"]]:
		var w: CheckButton = pair[0]
		assert_true(w.is_inside_tree(), "%s shown on Effects" % pair[1])
		var before: bool = Settings.get(pair[1])
		w.button_pressed = not before
		assert_eq(Settings.get(pair[1]), not before, "%s follows its row" % pair[1])
	p.show_section("Audio")
	var i := 0
	for pair in [[p.master_slider, "master_volume"], [p.music_slider, "music_volume"], [p.sfx_slider, "sfx_volume"]]:
		var s: HSlider = pair[0]
		assert_true(s.is_inside_tree())
		s.value = 0.25 + 0.1 * i
		assert_almost_eq(float(Settings.get(pair[1])), 0.25 + 0.1 * i, 0.001, "%s follows its slider" % pair[1])
		i += 1
	p.show_section("Video")
	for pair in [[p.vsync_check, "vsync"], [p.fps_check, "show_fps"]]:
		var w: CheckButton = pair[0]
		assert_true(w.is_inside_tree())
		var before: bool = Settings.get(pair[1])
		w.button_pressed = not before
		assert_eq(Settings.get(pair[1]), not before, "%s follows its row" % pair[1])
	assert_true(p.mode_option.is_inside_tree() and p.resolution_option.is_inside_tree())


func test_reset_puts_back_only_the_b_settings() -> void:
	var p := _panel()
	Settings.set_reduce_motion(true)
	Settings.set_master_volume(0.1)
	Settings.set_text_scale(1.3)
	p.reset_all_tabs()
	assert_false(Settings.reduce_motion)
	assert_gt(Settings.master_volume, 0.1, "volume back to its default")
	assert_almost_eq(Settings.text_scale, 1.3, 0.001, "a deferred setting is not the B panel's to reset")


func test_every_shown_key_is_one_campaign_b_handles() -> void:
	var p := _panel()
	p.show_section("Controls")
	assert_not_null(p.find_child("KeyList", true, false))
	for row in SettingsPanel.B_KEYS:
		var src := FileAccess.get_file_as_string("res://" + String(row[3]))
		assert_true(src.contains(String(row[2])), "%s: %s is read in %s" % [row[0], row[2], row[3]])
	assert_null(p.find_child("ResetKeys", true, false), "nothing is rebindable in B: no key buttons")


func test_title_more_window_lists_only_rows_with_a_screen() -> void:
	var src := FileAccess.get_file_as_string("res://scripts/ui/b/b_title_view.gd")
	for word in ["Campaign slots", "Codex", "Stats"]:
		assert_false(src.contains('tr("%s")' % word), "%s has no row" % word)
