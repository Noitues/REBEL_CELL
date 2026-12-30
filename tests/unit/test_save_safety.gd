extends GutTest
## A save is never risked (docs/storyboards/transitions/group_doors.md 4, step 3): written beside, read back, renamed; the last good
## one is kept; whatever stops it, the campaign resumes as it was. A save that failed is said, and nobody leaves without knowing it.

const SLOT := "gut_safety"


## The service on a disk that fails, or in a game that dies, at a chosen step.
class BadDisk extends "res://scripts/autoload/save_service.gd":
	## Writes only half and says it was fine; refuses to write; refuses these renames (1 = the first of a save).
	var halves := false
	var refuses := false
	var rename_fails: Array = []
	## The game dies before this step of a save (1: write, 2: old to backup, 3: new to its name; 0 = never).
	var dies_at := 0
	var _step := 0
	var _dead := false

	func begin(at: int) -> void:
		dies_at = at
		_step = 0
		_dead = false

	func _dies() -> bool:
		_step += 1
		_dead = _dead or _step == dies_at
		return _dead

	func _write_text(path: String, text: String) -> Error:
		if _dies():
			super(path, text.left(text.length() / 2))  # it died while writing
			return OK
		if refuses:
			return ERR_FILE_CANT_WRITE
		return super(path, text.left(text.length() / 2) if halves else text)

	func _move(from: String, to: String) -> Error:
		if _dies():
			return OK
		if _step - 1 in rename_fails:
			return ERR_FILE_CANT_WRITE
		return super(from, to)

	func _remove(path: String) -> void:
		if not _dead:
			super(path)


var _dir := "user://test_save_safety_%d" % OS.get_process_id()
var _path := _dir.path_join("campaign_x.json")
var _disk: BadDisk


func before_each() -> void:
	_disk = autofree(BadDisk.new())
	RunManager.save_slot = SLOT
	RunManager.scene_switching_enabled = false
	RunManager.delete_save()
	RunManager.reset()


func after_each() -> void:
	_disk_ok()
	RunManager.delete_save()
	RunManager.reset()
	RunManager.save_slot = RunManager.DEFAULT_SLOT
	RunManager.scene_switching_enabled = true
	SaveService._remove_tree(_dir)
	Fx.saved_failed = false
	Fx.saved_label.modulate.a = 0.0


func _write(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _n(service: Node) -> int:
	return int((service.load_dict(_path) as Dictionary).get("n", -1))


## No save of the running campaign can be written: a folder has the name the new file needs.
func _full_disk() -> void:
	for p: String in [RunManager.save_path(), RunManager.profile_path()]:
		DirAccess.make_dir_recursive_absolute(p + SaveService.NEW_EXT)


func _disk_ok() -> void:
	for p: String in [RunManager.save_path(), RunManager.profile_path()]:
		if DirAccess.dir_exists_absolute(p + SaveService.NEW_EXT):
			DirAccess.remove_absolute(p + SaveService.NEW_EXT)


func _asks_unsaved(menu: PauseMenu) -> bool:
	return (menu.exit_dialog.find_child("Question", true, false) as Label).text == tr("NOT SAVED. TRY AGAIN")


func test_a_save_keeps_the_one_before_it() -> void:
	for i in 3:
		assert_eq(_disk.save_dict(_path, {"n": i}), OK)
	assert_eq(_n(_disk), 2)
	assert_eq(int(_disk._read_json(_path + _disk.BACKUP_EXT)["n"]), 1)
	assert_false(FileAccess.file_exists(_path + _disk.NEW_EXT))


func test_a_broken_file_gives_way_to_the_last_good_one() -> void:
	_disk.save_dict(_path, {"n": 1})
	_disk.save_dict(_path, {"n": 2})
	for broken in ["", "{\"n\": 2, \"ver", "[1]"]:
		_write(_path, broken)
		assert_eq(_n(_disk), 1, "broken: '%s'" % broken)
	assert_eq(_disk.save_dict(_path, {"n": 3}), OK)
	assert_eq(_n(_disk), 3)
	assert_eq(int(_disk._read_json(_path + _disk.BACKUP_EXT)["n"]), 1, "the broken one never took the good one's place")


func test_a_failing_disk_leaves_the_save_as_it_was() -> void:
	_disk.save_dict(_path, {"n": 1})
	_disk.save_dict(_path, {"n": 2})
	watch_signals(SignalBus)
	var fails := 0
	for how: Dictionary in [{"halves": true}, {"refuses": true}, {"rename_fails": [1]}, {"rename_fails": [2]}]:
		var disk: BadDisk = autofree(BadDisk.new())
		for k: String in how:
			disk.set(k, how[k])
		assert_ne(disk.save_dict(_path, {"n": 3}), OK, "it says so: %s" % how)
		fails += 1
		assert_signal_emit_count(SignalBus, "save_failed", fails)
		assert_signal_emit_count(SignalBus, "save_completed", 0)
		assert_eq(_n(autofree(BadDisk.new())), 2, "the save is the one before: %s" % how)
	assert_eq(_disk.save_dict(_path, {"n": 4}), OK, "and the next one works")
	assert_eq(_n(_disk), 4)


func test_a_disk_that_fails_twice_loses_nothing() -> void:
	_disk.save_dict(_path, {"n": 1})
	_disk.begin(0)
	_disk.rename_fails = [2, 3]  # the new file's name, and giving the old one its name back
	assert_ne(_disk.save_dict(_path, {"n": 2}), OK)
	var next: BadDisk = autofree(BadDisk.new())
	assert_true(next.has_save(_path), "not taken for a deleted one")
	assert_eq(_n(next), 2)


func test_a_crash_at_any_step_leaves_a_whole_save() -> void:
	for at in [1, 2, 3]:
		_disk.begin(0)
		_disk.delete_save(_path)
		_disk.save_dict(_path, {"n": 1})
		_disk.save_dict(_path, {"n": 2})
		_disk.begin(at)
		_disk.save_dict(_path, {"n": 3})
		var next: BadDisk = autofree(BadDisk.new())
		next.save_dir = _dir
		assert_eq(next.list_campaign_slots(), PackedStringArray(["x"]), "the slot is still there (step %d)" % at)
		assert_true(next.has_save(_path))
		assert_eq(_n(next), 3 if at == 3 else 2, "died before step %d" % at)
		assert_eq(next.save_dict(_path, {"n": 4}), OK)
		assert_eq(_n(next), 4, "and it goes on from there")


func test_a_deleted_save_stays_deleted() -> void:
	_disk.save_dict(_path, {"n": 1})
	_disk.save_dict(_path, {"n": 2})
	DirAccess.remove_absolute(_path)
	assert_false(_disk.has_save(_path), "deleted by hand: the backup does not bring it back")
	_disk.save_dict(_path, {"n": 3})
	_disk.save_dict(_path, {"n": 4})
	assert_eq(_disk.delete_save(_path), OK)
	assert_eq(DirAccess.get_files_at(_dir), PackedStringArray(), "nothing of it is left")


func test_a_campaign_resumes_exactly_from_its_backup() -> void:
	RunManager.new_campaign(47)
	RunManager.start_run()
	assert_eq(RunManager.autosave(), OK)
	var campaign := RunManager.campaign.state_hash()
	var run := RunManager.netrun.state_hash()
	assert_eq(RunManager.autosave(), OK)
	_write(RunManager.save_path(), "{")
	RunManager.reset()
	assert_true(RunManager.resume())
	assert_eq(RunManager.campaign.state_hash(), campaign)
	assert_eq(RunManager.netrun.state_hash(), run)


func test_a_failed_save_is_said_and_quitting_is_refused() -> void:
	RunManager.new_campaign(48)
	_full_disk()
	assert_false(RunManager.quit_game(), "the game stays")
	await wait_until(func() -> bool: return Fx.saved_showing(), 2.0)
	assert_string_contains(Fx.saved_label.text, tr("NOT SAVED"))
	assert_true(RunManager.quit_game(true), "unless told to go anyway")
	_disk_ok()
	assert_true(RunManager.quit_game(), "it works again")


func test_a_save_that_works_does_not_hide_the_one_that_failed() -> void:
	SignalBus.save_failed.emit("x", ERR_FILE_CANT_WRITE)
	SignalBus.save_completed.emit("y")
	await wait_until(func() -> bool: return Fx.saved_showing(), 2.0)
	assert_string_contains(Fx.saved_label.text, tr("NOT SAVED"))


func test_the_pause_menu_asks_before_it_leaves_unsaved() -> void:
	RunManager.new_campaign(49)
	var menu := PauseMenu.new()
	add_child_autofree(menu)
	watch_signals(menu)
	_full_disk()
	var row := menu.find_child("QuitMain", true, false) as Button
	row.pressed.emit()
	assert_signal_not_emitted(menu, "quit_to_title", "it stays")
	assert_true(_asks_unsaved(menu))
	menu.exit_dialog.no_button.pressed.emit()
	assert_signal_not_emitted(menu, "quit_to_title", "STAY stays")
	row.pressed.emit()
	menu.exit_dialog.yes_button.pressed.emit()
	assert_signal_emit_count(menu, "quit_to_title", 1, "QUIT ANYWAY goes")
	# Quit to desktop: its own question first, then the same one.
	menu.confirm_quit()
	menu.exit_dialog.yes_button.pressed.emit()
	assert_true(_asks_unsaved(menu), "quitting asks too")
	_disk_ok()
	row.pressed.emit()
	assert_signal_emit_count(menu, "quit_to_title", 2, "a save that works leaves at once")
