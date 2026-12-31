extends GutTest
## EXPORT1 (alpha audit B3): the Windows preset excludes tools/*, so nothing under scripts/ or scenes/ may read res://tools/ at runtime
## (the four-wedge kit lives in assets/fw/kit, shipped through the preset's include_filter and read through FileAccess on res://).
## Dev-only readers that cope with a missing file are listed in DEV_ONLY.

const DEV_ONLY: Array[String] = ["res://scripts/dev/b_boss1_scenarios.gd"]
const ROOTS: Array[String] = ["res://scripts", "res://scenes"]
const EXTS: Array[String] = ["gd", "tscn", "tres"]


func _files(dir: String, out: Array[String]) -> void:
	for sub in DirAccess.get_directories_at(dir):
		_files(dir.path_join(sub), out)
	for f in DirAccess.get_files_at(dir):
		if f.get_extension() in EXTS:
			out.append(dir.path_join(f))


func test_no_runtime_read_of_res_tools() -> void:
	var files: Array[String] = []
	for r in ROOTS:
		_files(r, files)
	assert_gt(files.size(), 100, "scanned the project")
	var bad: Array[String] = []
	for p in files:
		if p in DEV_ONLY:
			continue
		for line in FileAccess.get_file_as_string(p).split("\n"):
			var code: String = line.strip_edges()
			if code.begins_with("#"):
				continue
			if code.contains("res://tools"):
				bad.append("%s: %s" % [p, code])
	assert_eq(bad, [] as Array[String], "files under scripts/ or scenes/ that read res://tools/")


func test_kit_ships_and_preset_includes_it() -> void:
	assert_eq(FwKit.KIT_DIR, "res://assets/fw/kit")
	assert_true(FileAccess.file_exists(FwKit.KIT_DIR + "/port_params.json"))
	var cfg: String = FileAccess.get_file_as_string("res://export_presets.cfg")
	assert_true(cfg.contains("assets/fw/kit/*"), "the Windows preset includes the kit's raw files")
	assert_false(FileAccess.file_exists(FwKit.KIT_DIR + "/.gdignore"), "a .gdignore would keep the kit out of the pck")
