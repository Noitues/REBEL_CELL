extends GutTest
## An exported game leaves folders out (export_presets.cfg): no script it holds may name a class or load a file from there, or it does not compile,
## and with it everything that leans on it; and no exported list may be declared in the way that arrives empty there. The editor and every other test would
## not notice.

const PRESETS := "res://export_presets.cfg"
const GAME: Array[String] = ["res://scripts", "res://scenes", "res://content"]

var _word := RegEx.create_from_string("\\b[A-Z]\\w+")
var _text := RegEx.create_from_string("\"[^\"\\n]*\"")
var _note := RegEx.create_from_string("(?m)#.*$")
var _load := RegEx.create_from_string("load\\(\"(res://[^\"]+)\"")


## The folders every preset leaves out.
func _left_out() -> Array[String]:
	var file := ConfigFile.new()
	assert_eq(file.load(PRESETS), OK)
	var out: Array[String] = []
	for section in file.get_sections():
		for part: String in String(file.get_value(section, "exclude_filter", "")).split(",", false):
			var at := "res://" + part.strip_edges().trim_suffix("*")
			if at.ends_with("/") and not at in out:
				out.append(at)
	return out


func _scripts(at: String) -> Array[String]:
	var out: Array[String] = []
	for file in DirAccess.get_files_at(at):
		if file.get_extension() == "gd":
			out.append(at.path_join(file))
	for next in DirAccess.get_directories_at(at):
		out.append_array(_scripts(at.path_join(next)))
	return out


func test_no_script_of_the_game_leans_on_what_is_left_out() -> void:
	var gone := _left_out()
	assert_has(gone, "res://tools/")
	var away := {}
	for c: Dictionary in ProjectSettings.get_global_class_list():
		if gone.any(func(g: String) -> bool: return String(c["path"]).begins_with(g)):
			away[String(c["class"])] = c["path"]
	assert_gt(away.size(), 0, "there are classes out there")
	var wrong: Array[String] = []
	for root in GAME:
		for path in _scripts(root):
			var code := FileAccess.get_file_as_string(path)
			for m in _load.search_all(code):
				if gone.any(func(g: String) -> bool: return m.get_string(1).begins_with(g)):
					wrong.append("%s loads %s" % [path, m.get_string(1)])
			for m in _word.search_all(_note.sub(_text.sub(code, "", true), "", true)):
				if away.has(m.get_string()):
					wrong.append("%s names %s" % [path, away[m.get_string()]])
	assert_eq(wrong, [] as Array[String])


## `@export var x: PackedInt32Array = []` works in the editor, but the list's values in a .tres are lost when it is exported (Godot 4.7.2; measured
## 2026-12-31: 65 lists in 33 files, all of the raid's numbers among them). `= PackedInt32Array()` keeps them.
func test_no_exported_packed_list_starts_as_a_plain_one() -> void:
	var plain := RegEx.create_from_string("(?m)^@export[^\\n]* var (\\w+) *: *Packed\\w+Array *= *\\[")
	var wrong: Array[String] = []
	for path in _scripts("res://scripts"):
		for m in plain.search_all(FileAccess.get_file_as_string(path)):
			wrong.append("%s: %s" % [path, m.get_string(1)])
	assert_eq(wrong, [] as Array[String])
