class_name BSaveFile
extends RefCounted
## SAVE2: atomic write of a campaign save. The text goes to `<path>.tmp` first and is read back and checked as a campaign
## save; only then does it replace `path`. A failed or broken temp file never touches the good save.

const TMP_SUFFIX := ".tmp"
## The copy of a save that opens elsewhere than it was made (`BOldRaidSave`).
const COPY_SUFFIX := ".old_raid"


## Writes `text` to `path` through the temp file. True when `path` now holds `text`.
static func write_atomic(path: String, text: String) -> bool:
	var tmp: String = path + TMP_SUFFIX
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(text)
	f.close()
	if FileAccess.get_file_as_string(tmp) != text or not valid_text(text):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
		return false
	return commit(tmp, path)


## Lays a copy of the save at `path` beside it, never over another one. True when there is one with the same text.
static func keep_copy(path: String) -> bool:
	var text := FileAccess.get_file_as_string(path)
	var copy := path + COPY_SUFFIX
	var n := 1
	while FileAccess.file_exists(copy):
		if FileAccess.get_file_as_string(copy) == text:
			return true
		n += 1
		copy = path + COPY_SUFFIX + str(n)
	return not text.is_empty() and write_atomic(copy, text)


## Moves the checked temp file `tmp` over `path` (a rename; the old save is replaced only by a whole file).
static func commit(tmp: String, path: String) -> bool:
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(path)) == OK


## True when `text` parses as a campaign save of this game (kind + inputs).
static func valid_text(text: String) -> bool:
	var j := JSON.new()
	if j.parse(text) != OK:
		return false
	var d: Variant = j.data
	return d is Dictionary and String((d as Dictionary).get("kind", "")) == BCampaignSave.KIND \
			and (d as Dictionary).get("inputs") is Array
