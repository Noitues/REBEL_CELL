class_name BSessionLog
extends RefCounted
## SAVE2: the session log a tester can send. One readable line per player action and result, appended to
## `<dir>/session_<date>_<seed>.log` (the first line names the seed, build and save path). The newest KEEP logs stay.

const DIR := "user://logs"
const KEEP := 10
const PREFIX := "session_"

var dir: String = DIR
var path: String = ""
var seed_n: int = 0


## Starts (or continues, the same seed on the same day) the log of campaign `p_seed`; prunes old logs.
func open(p_seed: int, save_path: String, fight: String, p_dir: String = DIR) -> void:
	dir = p_dir
	seed_n = p_seed
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var d: Dictionary = Time.get_date_dict_from_system()
	path = dir.path_join("%s%04d-%02d-%02d_%d.log" % [PREFIX, int(d["year"]), int(d["month"]), int(d["day"]), p_seed])
	add("session seed=%d fight=%s build=%s save=%s" % [p_seed, fight, build_id(), ProjectSettings.globalize_path(save_path)])
	prune(dir, KEEP, path)


## One line, stamped with the time. False when the file cannot be written.
func add(text: String) -> bool:
	if path == "":
		return false
	var f := FileAccess.open(path, FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE)
	if f == null:
		return false
	f.seek_end()
	f.store_line("%s %s" % [Time.get_time_string_from_system(), text])
	f.close()
	return true


## The action line: screen before, the move, the answer, the screen after.
func action(screen: String, move: String, ok: bool, outcome: String, screen_after: String) -> bool:
	return add("[%s] %s -> %s%s [%s]" % [screen, move, "ok" if ok else "refused", (" (" + outcome + ")") if outcome != "" else "", screen_after])


## The lines of the log so far.
func lines() -> PackedStringArray:
	if path == "" or not FileAccess.file_exists(path):
		return PackedStringArray()
	return FileAccess.get_file_as_string(path).split("\n", false)


## The build the game says it is (the project version).
static func build_id() -> String:
	return str(ProjectSettings.get_setting("application/config/version", "dev"))


## Keeps the newest `keep` logs of `p_dir` (by file time, name as the tie-break), never `spare`.
static func prune(p_dir: String, keep: int, spare: String = "") -> void:
	var rows: Array = []
	for fn in DirAccess.get_files_at(p_dir):
		if fn.begins_with(PREFIX) and fn.ends_with(".log"):
			var p: String = p_dir.path_join(fn)
			rows.append([FileAccess.get_modified_time(p), fn, p])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0] or (a[0] == b[0] and String(a[1]) > String(b[1])))
	for i in range(keep, rows.size()):
		if rows[i][2] != spare:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(rows[i][2]))
