extends GutTest
## The three save slots of the campaign and the old single save that comes into one of them, once. Tier fast.

const DIR := "user://gut_b_slots"

var slots: BSaveSlots


func before_each() -> void:
	slots = BSaveSlots.new(DIR)
	_wipe()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))


func after_all() -> void:
	_wipe()


func _wipe() -> void:
	var at := ProjectSettings.globalize_path(DIR)
	if not DirAccess.dir_exists_absolute(at):
		return
	for f in DirAccess.get_files_at(at):
		DirAccess.remove_absolute(at.path_join(f))
	DirAccess.remove_absolute(at)


func _text(p_seed: int, result: String = "") -> String:
	var gs := BCampaignSession.new_campaign(p_seed)
	gs.c.result = result
	return BCampaignSave.to_text(BCampaignSave.save(gs))


func _put(file: String, text: String) -> void:
	var f := FileAccess.open(DIR.path_join(file), FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _read(file: String) -> String:
	return FileAccess.get_file_as_string(DIR.path_join(file))


func _old(text: String) -> void:
	_put(BSaveSlots.OLD_FILE, text)


func test_the_old_save_comes_into_the_first_free_slot_and_stays_where_it_is() -> void:
	var text := _text(7)
	_old(text)
	_put(BSaveSlots.FILE % 1, _text(3))
	assert_eq(slots.take_over(), BSaveSlots.Old.TAKEN)
	assert_eq(int(slots.summary(2)["seed"]), 7)
	assert_eq(_read(BSaveSlots.FILE % 2), text, "byte for byte: it resumes as it was")
	assert_eq(_read(BSaveSlots.OLD_FILE), text, "the old file is not touched")
	assert_eq(int(slots.summary(1)["seed"]), 3, "nor is a campaign that was there")


func test_it_comes_once_even_when_its_slot_is_deleted() -> void:
	_old(_text(7))
	slots.take_over()
	assert_true(slots.delete(1))
	assert_eq(slots.take_over(), BSaveSlots.Old.NONE)
	assert_eq(slots.first_free(), 1)


func test_it_waits_while_no_slot_is_free() -> void:
	_old(_text(7))
	for slot in range(1, BSaveSlots.COUNT + 1):
		_put(BSaveSlots.FILE % slot, _text(slot))
	assert_eq(slots.take_over(), BSaveSlots.Old.WAITS)
	assert_eq(slots.first_free(), 0)
	slots.delete(2)
	assert_eq(slots.take_over(), BSaveSlots.Old.TAKEN)
	assert_eq(int(slots.summary(2)["seed"]), 7)


func test_a_copy_that_was_not_noted_is_not_made_twice() -> void:
	var text := _text(7)
	_old(text)
	_put(BSaveSlots.FILE % 1, text)
	assert_eq(slots.take_over(), BSaveSlots.Old.TAKEN)
	assert_true(slots.is_free(2))


func test_a_file_that_is_no_save_is_not_taken_over() -> void:
	_old("{}")
	assert_eq(slots.take_over(), BSaveSlots.Old.NONE)
	assert_eq(slots.first_free(), 1)


func test_a_save_this_build_cannot_read_keeps_its_slot() -> void:
	_put(BSaveSlots.FILE % 1, "{\"kind\": \"%s\", \"version\": 1, \"seed\": 1, \"inputs\": []}" % BCampaignSave.KIND)
	assert_true(slots.summary(1).has("unreadable"))
	assert_false(slots.is_free(1))
	assert_eq(slots.first_free(), 2)
	assert_eq(slots.latest(), 0)


func test_the_latest_is_the_one_saved_last_and_the_running_one_leaves_out_what_is_over() -> void:
	assert_eq(slots.latest(), 0)
	_put(BSaveSlots.FILE % 1, _text(1))
	assert_eq(slots.latest(), 1)
	slots.written = func(path: String) -> int: return slots.slot_of(path)
	_put(BSaveSlots.FILE % 3, _text(3, "won"))
	assert_eq(slots.latest(), 3)
	assert_eq(slots.latest(true), 1)
	assert_eq(slots.slot_of(slots.path_of(3)), 3)
	assert_eq(slots.slot_of("user://elsewhere.save"), 0)


func test_a_test_run_has_free_slots_of_its_own() -> void:
	var mine := BSaveSlots.of_player()
	assert_ne(mine.dir, "user://", "never the player's")
	var f := FileAccess.open(mine.path_of(1), FileAccess.WRITE)
	f.store_string("x")
	f.close()
	assert_eq(BSaveSlots.of_player().first_free(), 1)
