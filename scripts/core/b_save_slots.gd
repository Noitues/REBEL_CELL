class_name BSaveSlots
extends RefCounted
## The three campaigns a player can have: one save file each, in the campaign's own format (`BCampaignSave`). The single save of the builds before the
## slots is copied into the first free one, once; that file itself is never changed or deleted.

## What `take_over` found: no old save to take, it is in a slot now, or it waits because no slot is free.
enum Old { NONE, TAKEN, WAITS }

const COUNT := BSlotFiles.COUNT
const OLD_FILE := "campaign_b.save"
const FILE := BSlotFiles.FILE
## Says that the old save has been taken over; written after the copy.
const TAKEN_FILE := "campaign_b.taken"
## Where a test run has its slots.
const TEST_DIR := "user://gut_slots"

## The folder of the saves (tests point it elsewhere).
var dir := "user://"
## `func(path) -> int`: when a file was written (Unix time).
var written := func(path: String) -> int: return FileAccess.get_modified_time(path)


func _init(p_dir: String = "user://") -> void:
	dir = p_dir


## The slots of whoever plays here. A test run never touches them: it has free slots of its own each time.
static func of_player() -> BSaveSlots:
	for a in OS.get_cmdline_args():
		if a.ends_with("gut_cmdln.gd"):
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(TEST_DIR))
			for f in DirAccess.get_files_at(TEST_DIR):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_DIR.path_join(f)))
			return BSaveSlots.new(TEST_DIR)
	return BSaveSlots.new()


## The save file of slot `slot` (1 .. COUNT).
func path_of(slot: int) -> String:
	return dir.path_join(FILE % slot)


## The slot whose file `path` is, or 0.
func slot_of(path: String) -> int:
	for slot in range(1, COUNT + 1):
		if path_of(slot) == path:
			return slot
	return 0


## True when slot `slot` has no file. One this build cannot read is not free.
func is_free(slot: int) -> bool:
	return not FileAccess.file_exists(path_of(slot))


## The first slot without a file, or 0.
func first_free() -> int:
	for slot in range(1, COUNT + 1):
		if is_free(slot):
			return slot
	return 0


## What slot `slot` holds: `BTitleSummary.of_text` and `saved_at` (Unix time); {} when it is free, {unreadable: why} when this build cannot read it.
func summary(slot: int) -> Dictionary:
	if is_free(slot):
		return {}
	var text := FileAccess.get_file_as_string(path_of(slot))
	var s := BTitleSummary.of_text(text)
	if s.is_empty():
		var why := BCampaignSave.why_not(BCampaignSave.from_text(text))
		return {"unreadable": String(why.get("text", "The save could not be read."))}
	s["saved_at"] = int(written.call(path_of(slot)))
	return s


## The slot saved last, or 0; the lower one of two saved in the same second. `running`: only a campaign that is not over.
func latest(running: bool = false) -> int:
	var best := 0
	var best_at := -1
	for slot in range(1, COUNT + 1):
		var s := summary(slot)
		if s.has("saved_at") and int(s["saved_at"]) > best_at and not (running and String(s["result"]) != ""):
			best = slot
			best_at = int(s["saved_at"])
	return best


## Deletes the campaign in slot `slot`. True when the slot is free then.
func delete(slot: int) -> bool:
	if not is_free(slot):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path_of(slot)))
	return is_free(slot)


## Copies the old single save into the first free slot, unless that has been done before.
func take_over() -> Old:
	var old := dir.path_join(OLD_FILE)
	if FileAccess.file_exists(dir.path_join(TAKEN_FILE)) or not FileAccess.file_exists(old):
		return Old.NONE
	var text := FileAccess.get_file_as_string(old)
	if not BSaveFile.valid_text(text):
		return Old.NONE
	for slot in range(1, COUNT + 1):
		if not is_free(slot) and FileAccess.get_file_as_string(path_of(slot)) == text:
			return Old.TAKEN if _note_taken() else Old.WAITS  # the copy was made, and the game went before it could say so
	var to := first_free()
	if to == 0 or not BSaveFile.write_atomic(path_of(to), text):
		return Old.WAITS
	if not _note_taken():
		delete(to)  # without the note it would come a second time
		return Old.WAITS
	return Old.TAKEN


func _note_taken() -> bool:
	var f := FileAccess.open(dir.path_join(TAKEN_FILE), FileAccess.WRITE)
	if f == null:
		return false
	f.store_string("1")
	f.close()
	return FileAccess.file_exists(dir.path_join(TAKEN_FILE))
