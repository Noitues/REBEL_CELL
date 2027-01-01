extends SceneTree
## Four-wedge importer (integration plan B1). Reads tools/proto_web/export_fourwedge/data/*.json, writes content/fourwedge/*.tres.
## Idempotent, rows sorted by id, exit 1 on an unknown field or id. Generated .tres files are never edited by hand.
##   godot --headless --path . -s tools/import_fw/import_fw.gd
## Options after `--`: --export <dir> --content <dir>.

const Lib := preload("res://tools/import_fw/fw_import_lib.gd")


func _init() -> void:
	var opts: Dictionary = parse_options(OS.get_cmdline_user_args())
	var lib: RefCounted = Lib.new()
	var ok: bool = lib.load_export(String(opts["export"])) and lib.build()
	if ok:
		lib.write_all(String(opts["content"]))
		ok = lib.errors.is_empty()
	var sm: Dictionary = lib.summary()
	for k in sm.keys():
		print("%-8s %3d rows  hash %s" % [k, sm[k]["count"], String(sm[k]["hash"]).left(12)])
	for e in lib.errors:
		printerr("  - ", e)
	print("IMPORT FW: ", "PASS" if ok else "FAIL (%d)" % lib.errors.size())
	quit(0 if ok else 1)


## `--key value` pairs over the defaults.
static func parse_options(args: PackedStringArray) -> Dictionary:
	var opts: Dictionary = {"export": Lib.DEFAULT_EXPORT, "content": Lib.DEFAULT_CONTENT}
	var i: int = 0
	while i < args.size():
		var key: String = args[i].trim_prefix("--")
		if opts.has(key) and i + 1 < args.size():
			opts[key] = args[i + 1]
			i += 2
		else:
			i += 1
	return opts
