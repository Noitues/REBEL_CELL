extends GutTest
## SAVE2: the campaign saves itself after every applied move (and at a new campaign), through a temp file; a kill and a
## reload equals the run that never stopped; a broken temp file never replaces a good save; the session log has one line per
## action; only the newest 10 logs stay.

const SCENE := "res://scenes/b/b_game.tscn"
const SAVE := "user://gut_save2.save"
const LOGS := "user://gut_save2_logs"
const GOLDEN := "res://tools/proto_web/export/golden_port/campaigns/01_seed2_won.json"

var game: BGame = null


func before_each() -> void:
	_clean()
	game = add_child_autofree(load(SCENE).instantiate())
	game.save_path = SAVE
	game.log_dir = LOGS


func after_each() -> void:
	BView.free_buried()
	_clean()


func _clean() -> void:
	for p in [SAVE, SAVE + BSaveFile.TMP_SUFFIX]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	for f in DirAccess.get_files_at(LOGS):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(LOGS.path_join(f)))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(LOGS))


func _moves() -> Array:
	return (JSON.parse_string(FileAccess.get_file_as_string(GOLDEN)) as Dictionary)["moves"]


func _saved() -> Variant:
	return BCampaignSave.from_text(FileAccess.get_file_as_string(SAVE))


func test_new_campaign_and_each_move_are_saved_and_a_reload_continues_identically() -> void:
	game.new_campaign(2)
	assert_true(FileAccess.file_exists(SAVE), "a new campaign is saved at once")
	var n_ok: int = 0
	for m in _moves().slice(0, 80):
		var before: int = game.gs.inputs.size()
		game.apply_intent(String(m))
		if game.gs.inputs.size() > before:
			n_ok += 1
			var d: Variant = _saved()
			assert_eq((d as Dictionary)["inputs"].size(), game.gs.inputs.size(), "the save holds every input so far")
	assert_gt(n_ok, 20, "moves were applied")
	assert_false(FileAccess.file_exists(SAVE + BSaveFile.TMP_SUFFIX), "no temp file is left")
	# kill and reload: a new game loads the file (Continue) and plays on beside the session that never stopped
	var g2: Variant = BCampaignSave.load_save(_saved(), null, null, BCitySource.maker())
	assert_true(g2 is BCampaignSession, "the autosave loads")
	if not g2 is BCampaignSession:
		return
	assert_eq(RaidDigest.canon(BRaidState.normalize((g2 as BCampaignSession).digest())), RaidDigest.canon(BRaidState.normalize(game.gs.digest())), "same state after the reload")
	for m in _moves().slice(80, 160):
		game.gs.move(String(m))
		(g2 as BCampaignSession).move(String(m))
	assert_eq(RaidDigest.canon(BRaidState.normalize((g2 as BCampaignSession).digest())), RaidDigest.canon(BRaidState.normalize(game.gs.digest())), "and the same state after playing on")


func test_the_fight_type_survives_the_autosave() -> void:
	game.takeover_flag = false
	game.new_campaign(3)
	var d: Dictionary = _saved()
	assert_eq(String(d.get("netrunFight", "")), game.gs.netrun_fight)
	var g2: Variant = BCampaignSave.load_save(d, null, null, BCitySource.maker())
	assert_true(g2 is BCampaignSession)
	if g2 is BCampaignSession:
		assert_eq((g2 as BCampaignSession).netrun_fight, game.gs.netrun_fight, "the reload plays the same fight")
	game.takeover_flag = true
	game.new_campaign(3)
	assert_eq(String(_saved().get("netrunFight", "")), FwSeamConfigData.FIGHT_TAKEOVER)


func test_a_broken_temp_file_never_replaces_a_good_save() -> void:
	game.new_campaign(2)
	var good: String = FileAccess.get_file_as_string(SAVE)
	assert_true(BSaveFile.valid_text(good))
	assert_false(BSaveFile.write_atomic(SAVE, "{\"kind\": \"rebel_cell.camp"), "a half-written text is refused")
	assert_eq(FileAccess.get_file_as_string(SAVE), good, "the good save is untouched")
	assert_false(FileAccess.file_exists(SAVE + BSaveFile.TMP_SUFFIX), "the bad temp file is removed")
	# a stale broken temp file from a crash is not a save and does not get in the way of the next write
	var f := FileAccess.open(SAVE + BSaveFile.TMP_SUFFIX, FileAccess.WRITE)
	f.store_string("{broken")
	f.close()
	assert_eq(FileAccess.get_file_as_string(SAVE), good, "a crash before the rename leaves the old save")
	assert_true(BSaveFile.write_atomic(SAVE, good), "the next write goes through")
	assert_false(FileAccess.file_exists(SAVE + BSaveFile.TMP_SUFFIX))


func test_the_log_gets_a_line_per_action() -> void:
	game.new_campaign(2)
	var n: int = 0
	for m in _moves().slice(0, 12):
		game.apply_intent(String(m))
		n += 1
	assert_not_null(game.session_log)
	var lines: PackedStringArray = game.session_log.lines()
	assert_eq(lines.size(), n + 1, "a header and one line per action")
	assert_true(lines[0].contains("seed=2") and lines[0].contains("build=") and lines[0].contains("save="), lines[0])
	assert_true(lines[1].contains("] ") and lines[1].contains(String(_moves()[0])), lines[1])
	assert_true(game.session_log.path.begins_with(LOGS), "in the log folder")


func test_only_the_newest_ten_logs_stay() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(LOGS))
	for i in 13:
		var f := FileAccess.open(LOGS.path_join("%s2026-01-%02d_%d.log" % [BSessionLog.PREFIX, i + 1, i]), FileAccess.WRITE)
		f.store_line("x")
		f.close()
	BSessionLog.prune(LOGS, BSessionLog.KEEP)
	assert_eq(DirAccess.get_files_at(LOGS).size(), BSessionLog.KEEP)


func test_a_save_that_fails_is_said_and_nobody_leaves_without_knowing_it() -> void:
	RunManager.scene_switching_enabled = false  # the program stays for the test
	game.new_campaign(2)
	await wait_process_frames(1)
	watch_signals(SignalBus)
	game.open_menu()
	var menu: PauseMenu = WorldPanels.layer().pause_menu
	menu.confirm_quit()
	var asked := menu.exit_dialog
	asked.confirmed.emit()
	assert_signal_not_emitted(SignalBus, "save_failed")
	assert_eq(menu.exit_dialog, asked, "saved: it goes, nothing more is asked")
	var good := FileAccess.get_file_as_string(SAVE)
	DirAccess.make_dir_recursive_absolute(SAVE + BSaveFile.TMP_SUFFIX)  # a disk that takes nothing
	menu.confirm_quit()
	asked = menu.exit_dialog
	asked.confirmed.emit()
	assert_signal_emitted(SignalBus, "save_failed")
	assert_ne(menu.exit_dialog, asked)
	assert_eq(menu.exit_dialog.name, "NotSaved", "to the desktop: it says so and asks again")
	asked = menu.exit_dialog
	asked.decline()  # STAY
	for i in 120:
		if not is_instance_valid(asked):
			break
		await wait_process_frames(1)
	assert_false(is_instance_valid(asked), "STAY closes it")
	menu.quit_to_main()
	assert_eq(menu.exit_dialog.name, "NotSaved", "to the title: the same")
	assert_not_null(game.gs, "and it stays")
	menu.exit_dialog.confirmed.emit()
	assert_null(game.gs, "QUIT ANYWAY goes")
	assert_false(WorldPanels.layer().standing())
	assert_null(WorldPanels.place(), "the title has no panels")
	assert_eq(FileAccess.get_file_as_string(SAVE), good, "the last good save is as it was")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE + BSaveFile.TMP_SUFFIX))
	Fx.saved_failed = false
	RunManager.scene_switching_enabled = true
