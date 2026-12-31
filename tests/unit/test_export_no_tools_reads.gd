extends GutTest
## What is exported runs by itself: nothing of the game names a file or a class of the folders the presets leave out, and what the game reads as
## a raw file goes along in every preset. One class named from tools/ and the shipped game does not start (Png16, 2026-12-31).

const PRESETS := "res://export_presets.cfg"
## Dev-only readers that cope with a missing file.
const DEV_ONLY: Array[String] = ["res://scripts/dev/b_boss1_scenarios.gd"]
const EXTS: Array[String] = ["gd", "tscn", "tres", "gdshader", "gdshaderinc"]
## The player's saves while the game runs from its source (SaveService); an exported game keeps them in user://.
const SAVES := "res://saves"

var _out: PackedStringArray = []


func _presets() -> Array[ConfigFile]:
	var all := ConfigFile.new()
	assert_eq(all.load(PRESETS), OK)
	var found: Array[ConfigFile] = []
	for section in all.get_sections():
		if section.ends_with(".options"):
			continue
		var one := ConfigFile.new()
		for key in all.get_section_keys(section):
			one.set_value("p", key, all.get_value(section, key))
		found.append(one)
	return found


func _list(preset: ConfigFile, key: String) -> PackedStringArray:
	var out: PackedStringArray = []
	for part in String(preset.get_value("p", key, "")).split(",", false):
		out.append(part.strip_edges())
	return out


## The files below `dir` with one of `exts`, without what no preset ships unless `left_out`.
func _files(dir: String, exts: Array[String], left_out: bool, out: Array[String]) -> void:
	for sub in DirAccess.get_directories_at(dir):
		var at := dir.path_join(sub)
		if not sub.begins_with(".") and (left_out or not _out.has(at)):
			_files(at, exts, left_out, out)
	for f in DirAccess.get_files_at(dir):
		if f.get_extension() in exts:
			out.append(dir.path_join(f))


func before_all() -> void:
	for part in _list(_presets()[0], "exclude_filter"):
		assert_true(part.ends_with("/*"), part)
		_out.append("res://" + part.trim_suffix("/*"))


func test_every_preset_ships_the_same_files() -> void:
	var all := _presets()
	assert_gt(all.size(), 1)
	for one in all:
		for key: String in ["export_filter", "include_filter", "exclude_filter"]:
			assert_eq(one.get_value("p", key, ""), all[0].get_value("p", key, ""), "%s: %s" % [one.get_value("p", "name"), key])


func test_the_game_names_nothing_that_stays_behind() -> void:
	var behind: Array[String] = []
	for dir in _out:
		if DirAccess.dir_exists_absolute(dir):
			_files(dir, ["gd"] as Array[String], true, behind)
	var classes := {}
	var named := RegEx.create_from_string("(?m)^class_name (\\w+)")
	for path in behind:
		var m := named.search(FileAccess.get_file_as_string(path))
		if m != null:
			classes[m.get_string(1)] = path
	assert_gt(classes.size(), 0)
	var used := RegEx.create_from_string("\\b(?:%s)\\b" % "|".join(PackedStringArray(classes.keys())))
	var no_code := RegEx.create_from_string("\"(?:[^\"\\\\\\n]|\\\\.)*\"|#[^\\n]*")
	var paths := RegEx.create_from_string("(?m)^(?!\\s*#).*?((?:%s)\\b[^\"']*)" % "|".join(_out))
	var files: Array[String] = []
	_files("res://", EXTS, false, files)
	assert_gt(files.size(), 1000)
	var bad: Array[String] = []
	for path in files:
		var text := FileAccess.get_file_as_string(path)
		if not path in DEV_ONLY:
			for m in paths.search_all(text):
				if m.get_string(1) != SAVES:
					bad.append("%s reads %s" % [path, m.get_string(1)])
		if path.ends_with(".gd"):
			for m in used.search_all(no_code.sub(text, "\"\"", true)):
				bad.append("%s uses %s of %s" % [path, m.get_string(), classes[m.get_string()]])
	assert_eq(bad, [] as Array[String])


func test_the_kit_ships() -> void:
	assert_eq(FwKit.KIT_DIR, "res://assets/fw/kit")
	assert_true(FileAccess.file_exists(FwKit.KIT_DIR + "/port_params.json"))
	for one in _presets():
		assert_has(_list(one, "include_filter"), "assets/fw/kit/*", "%s takes the kit's raw files" % one.get_value("p", "name"))
	assert_false(FileAccess.file_exists(FwKit.KIT_DIR + "/.gdignore"), "a .gdignore would keep the kit out of the pck")


func test_the_kit_s_pictures_are_the_same_without_their_files() -> void:
	var pictures: Array[String] = []
	_files(FwKit.KIT_DIR, ["png"] as Array[String], false, pictures)
	var folders := {}
	for path in pictures:
		var how := ConfigFile.new()
		assert_eq(how.load(path + ".import"), OK, path)
		if how.get_value("remap", "importer") == "keep":
			continue
		assert_eq(int(how.get_value("params", "compress/mode")), 0, "without loss: " + path)
		if folders.has(path.get_base_dir()):
			continue
		folders[path.get_base_dir()] = true
		var file := FwKit.load_png(path)
		var kept := FwKit.imported(path)
		assert_eq(kept.get_size(), file.get_size(), path)
		for at: Vector2i in [file.get_size() / 2, file.get_size() / 3, file.get_size() / 4]:
			assert_almost_eq(kept.get_pixelv(at).a, file.get_pixelv(at).a, 0.001, path)
			if file.get_pixelv(at).a > 0.1:  # the importer evens out the colour of what is next to invisible
				assert_true(kept.get_pixelv(at).is_equal_approx(file.get_pixelv(at)), "%s at %s" % [path, at])
	assert_gt(folders.size(), 5)
