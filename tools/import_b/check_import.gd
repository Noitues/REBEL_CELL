extends SceneTree
## Campaign B import check (slice S1, G1). Rebuilds the expected resources from the export in memory,
## reads the written resources back with ResourceLoader, and compares counts and a content hash per kind
## (and per config). Also checks that the generated config schemas on disk equal what the export implies,
## and that every written resource passes validate(). Exits 1 on any difference.
##   godot --headless --path . -s tools/import_b/check_import.gd
## Options after `--`: --export <dir> --content <dir> --config <dir> --scripts <dir> --out <dir>.

const Lib := preload("res://tools/import_b/b_import_lib.gd")
const Importer := preload("res://tools/import_b/import_b.gd")


func _init() -> void:
	var opts: Dictionary = Importer.parse_options(OS.get_cmdline_user_args())
	var lib: RefCounted = Lib.new()
	var problems: PackedStringArray = PackedStringArray()
	if not (lib.load_export(String(opts["export"])) and lib.build()):
		problems.append_array(lib.errors)
	else:
		problems.append_array(compare(lib, String(opts["content"]), String(opts["config"]), String(opts["scripts"]), String(opts["out"])))
	for line in lib.report:
		print(line)
	for p in problems:
		printerr("  - ", p)
	print("IMPORT CHECK: ", "PASS" if problems.is_empty() else "FAIL (%d)" % problems.size())
	quit(0 if problems.is_empty() else 1)


## The differences between the in-memory build of `lib` and what is on disk. Empty = equal.
static func compare(lib: RefCounted, content_dir: String, config_dir: String, scripts_dir: String, out_dir: String = Lib.DEFAULT_OUT) -> PackedStringArray:
	var problems: PackedStringArray = PackedStringArray()
	var want: Dictionary = lib.summary()
	var got: Dictionary = Lib.summary_of_written(content_dir, config_dir)
	var names: Array = want.keys()
	for k in got.keys():
		if not want.has(k):
			names.append(k)
	IdSort.sort_ids(names)
	for k in names:
		if not want.has(k):
			problems.append("%s: on disk but not in the export (stale)" % k)
		elif not got.has(k):
			problems.append("%s: in the export (%d) but not on disk" % [k, want[k]["count"]])
		elif int(want[k]["count"]) != int(got[k]["count"]):
			problems.append("%s: export %d, disk %d" % [k, want[k]["count"], got[k]["count"]])
		elif String(want[k]["hash"]) != String(got[k]["hash"]):
			problems.append("%s: content hash differs (export %s, disk %s)" % [k, String(want[k]["hash"]).left(12), String(got[k]["hash"]).left(12)])
		else:
			print("%-16s %4d rows  hash %s" % [k, want[k]["count"], String(want[k]["hash"]).left(12)])
	for cfg in Lib.CONFIGS:
		var path: String = scripts_dir.path_join("b_%s_config_data.gd" % cfg)
		var f: FileAccess = FileAccess.open(path, FileAccess.READ) if FileAccess.file_exists(path) else null
		if f == null:
			problems.append("%s: generated schema missing" % path)
		elif f.get_as_text() != lib.config_script_text(cfg):
			problems.append("%s: differs from the schema the levers imply (re-run import_b)" % path)
	var list_path: String = out_dir.path_join(Lib.NEW_LIST_FILE)
	var lf: FileAccess = FileAccess.open(list_path, FileAccess.READ) if FileAccess.file_exists(list_path) else null
	if lf == null:
		problems.append("%s: missing (re-run import_b)" % list_path)
	elif lf.get_as_text() != lib.new_list_text():
		problems.append("%s: differs from the ids tagged %s in the export (re-run import_b)" % [list_path, Lib.NEW_FLAG])
	else:
		var n_new: int = 0
		for k in lib.new_tagged.keys():
			n_new += (lib.new_tagged[k] as Array).size()
		print("%-16s %4d ids tagged %s" % ["new_list", n_new, Lib.NEW_FLAG])
	var list_path30: String = out_dir.path_join(Lib.NEW_LIST_FILE_1130)
	var lf30: FileAccess = FileAccess.open(list_path30, FileAccess.READ) if FileAccess.file_exists(list_path30) else null
	if lf30 == null:
		problems.append("%s: missing (re-run import_b)" % list_path30)
	elif lf30.get_as_text() != lib.new_list_text(lib.new_tagged_1130):
		problems.append("%s: differs from the ids tagged %s in the export (re-run import_b)" % [list_path30, Lib.NEW_FLAG_1130])
	else:
		var n_new30: int = 0
		for k in lib.new_tagged_1130.keys():
			n_new30 += (lib.new_tagged_1130[k] as Array).size()
		print("%-16s %4d ids tagged %s" % ["new_list_1130", n_new30, Lib.NEW_FLAG_1130])
	problems.append_array(_validate_all(content_dir, config_dir))
	return problems


static func _validate_all(content_dir: String, config_dir: String) -> PackedStringArray:
	var problems: PackedStringArray = PackedStringArray()
	var paths: Array[String] = []
	for k in DirAccess.get_directories_at(content_dir):
		for f in DirAccess.get_files_at(content_dir.path_join(k)):
			if f.get_extension() == "tres":
				paths.append(content_dir.path_join(k).path_join(f))
	for cfg in Lib.CONFIGS:
		paths.append(config_dir.path_join("b_%s_config.tres" % cfg))
	paths.append(config_dir.path_join(Lib.START_CONFIG_FILE))
	paths.append(config_dir.path_join(Lib.CELL_CONFIG_FILE))
	var cdir: String = Lib.cell_doctrine_dir(content_dir)
	for f in DirAccess.get_files_at(cdir):
		if f.get_extension() == "tres":
			paths.append(cdir.path_join(f))
	paths.append(config_dir.path_join(Lib.WHEEL_CONFIG_FILE))
	var wdir: String = Lib.wheel_talent_dir(content_dir)
	for f in DirAccess.get_files_at(wdir):
		if f.get_extension() == "tres":
			paths.append(wdir.path_join(f))
	IdSort.sort_ids(paths)
	for p in paths:
		var res: Resource = ResourceLoader.load(p, "", ResourceLoader.CACHE_MODE_IGNORE)
		if res == null or not res.has_method("validate"):
			problems.append("%s: cannot load as Campaign B content" % p)
			continue
		for e in res.validate():
			problems.append("%s: %s" % [p.get_file(), e])
	return problems
