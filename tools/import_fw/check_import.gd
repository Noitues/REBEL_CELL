extends SceneTree
## Four-wedge import check: rebuilds the expected rows from the export in memory, reads the written .tres back and compares counts and
## a content hash per kind; every written resource must pass validate(). Exit 1 on any difference.
##   godot --headless --path . -s tools/import_fw/check_import.gd
## Options after `--`: --export <dir> --content <dir>.

const Lib := preload("res://tools/import_fw/fw_import_lib.gd")
const Importer := preload("res://tools/import_fw/import_fw.gd")


func _init() -> void:
	var opts: Dictionary = Importer.parse_options(OS.get_cmdline_user_args())
	var lib: RefCounted = Lib.new()
	var problems: PackedStringArray = PackedStringArray()
	if not (lib.load_export(String(opts["export"])) and lib.build()):
		problems.append_array(lib.errors)
	else:
		problems.append_array(compare(lib, String(opts["content"])))
	for p in problems:
		printerr("  - ", p)
	print("IMPORT CHECK FW: ", "PASS" if problems.is_empty() else "FAIL (%d)" % problems.size())
	quit(0 if problems.is_empty() else 1)


## The differences between the in-memory build and what is on disk. Empty = equal.
static func compare(lib: RefCounted, content_dir: String) -> PackedStringArray:
	var problems: PackedStringArray = PackedStringArray()
	var want: Dictionary = lib.summary()
	var got: Dictionary = Lib.summary_of_written(content_dir)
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
			print("%-8s %3d rows  hash %s" % [k, want[k]["count"], String(want[k]["hash"]).left(12)])
	for r in lib.rows:
		var path: String = content_dir + (String(Lib.SINGLE_FILES[r["kind"]]) if Lib.SINGLE_FILES.has(r["kind"]) else "%s/%s.tres" % [r["kind"], r["id"]])
		var res: Resource = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE)
		if res != null and res.has_method("validate"):
			for e in res.validate():
				problems.append(String(e))
	return problems
