extends SceneTree
## Campaign B importer (PORT_SPEC 4.2, slice S1). Reads tools/proto_web/export/data/*.json and writes
##   content/b/<kind>/<id>.tres            every non-raid content row and the three rules singletons
##   content/config/b_{fight,street,campaign}_config.tres   the levers, typed
##   scripts/data/b_{fight,street,campaign}_config_data.gd  the generated lever schemas
##   content/config/b_start_config.tres  from start_config.json (SY7); tools/import_b/out/new_1129.json  the ids tagged new_1129
## Idempotent (same input = same bytes), rows sorted by id, explicit defaults, fails loudly (exit 1) on an
## unknown field, operation or id. The raid kit is on hold and reported as skipped.
##   godot --headless --path . -s tools/import_b/import_b.gd
## Options after `--`: --export <dir> --content <dir> --config <dir> --scripts <dir> --out <dir> (defaults: the project).
## Generated .tres files are never edited by hand: tune the prototype, re-export, re-import.

const Lib := preload("res://tools/import_b/b_import_lib.gd")


func _init() -> void:
	var opts: Dictionary = parse_options(OS.get_cmdline_user_args())
	var lib: RefCounted = Lib.new()
	var ok: bool = lib.load_export(String(opts["export"])) and lib.build()
	if ok:
		lib.write_all(String(opts["content"]), String(opts["config"]), String(opts["scripts"]), String(opts["out"]))
		ok = lib.errors.is_empty()
	for line in lib.report:
		print(line)
	for e in lib.errors:
		printerr("  - ", e)
	print("IMPORT B: ", "PASS" if ok else "FAIL (%d)" % lib.errors.size())
	quit(0 if ok else 1)


## `--key value` pairs over the defaults.
static func parse_options(args: PackedStringArray) -> Dictionary:
	var opts: Dictionary = {
		"export": Lib.DEFAULT_EXPORT, "content": Lib.DEFAULT_CONTENT, "config": Lib.DEFAULT_CONFIG, "scripts": Lib.SCHEMA_DIR, "out": Lib.DEFAULT_OUT,
	}
	var i: int = 0
	while i < args.size():
		var key: String = args[i].trim_prefix("--")
		if opts.has(key) and i + 1 < args.size():
			opts[key] = args[i + 1]
			i += 2
		else:
			i += 1
	return opts
