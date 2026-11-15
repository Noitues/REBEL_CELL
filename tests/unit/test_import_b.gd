extends GutTest
## Port S1 (PORT_SPEC 1, 4.2; tier importer): the Campaign B importer is idempotent, the shipped resources equal
## what the export implies (counts and a content hash per kind), ids never collide with old content, the raid
## hold is honored, the importer fails loudly, and "tuning is data only" holds at the importer level: three
## levers (one per config) and one card changed in a copy of the export change exactly those generated
## resources and no script. Card NUMBERS are still inside the prototype functions until S1b: this proves the
## rule for levers, wheels, strength rows, prices, street rules and reference decks, not yet for card effects.

const Lib := preload("res://tools/import_b/b_import_lib.gd")
const Check := preload("res://tools/import_b/check_import.gd")
const WORK := "user://b_import_test"

var _lib: RefCounted = null


func before_all() -> void:
	_lib = Lib.new()
	assert_true(_lib.load_export() and _lib.build(), "the real export builds: %s" % ", ".join(_lib.errors))


func after_all() -> void:
	_rm_tree(WORK)


func test_shipped_resources_equal_the_export_counts_and_hash() -> void:
	var problems: PackedStringArray = Check.compare(_lib, Lib.DEFAULT_CONTENT, Lib.DEFAULT_CONFIG, Lib.SCHEMA_DIR)
	assert_eq(problems.size(), 0, "check_import finds no difference: %s" % "; ".join(problems))
	var summary: Dictionary = _lib.summary()
	assert_eq(int(summary["card"]["count"]), 180)
	assert_eq(int(summary["fight_config"]["count"]) + int(summary["street_config"]["count"]) + int(summary["campaign_config"]["count"]), 499, "499 non-raid levers")


func test_import_is_idempotent_and_equals_the_shipped_bytes() -> void:
	var first: Dictionary = _write_to("idem_a", Lib.DEFAULT_EXPORT)
	var second: Dictionary = _write_to("idem_b", Lib.DEFAULT_EXPORT)
	assert_eq(first.keys().size(), second.keys().size())
	var differing: Array[String] = []
	for k in first.keys():
		if first[k] != second.get(k):
			differing.append(k)
	assert_eq(differing.size(), 0, "two runs give identical bytes: %s" % ", ".join(differing))
	# the committed files are exactly what a fresh run writes (nothing hand-edited, nothing stale)
	var shipped: Dictionary = _read_tree(Lib.DEFAULT_CONTENT)
	var fresh_content: Dictionary = {}
	for k in first.keys():
		if String(k).begins_with("content/"):
			fresh_content[String(k).trim_prefix("content/")] = first[k]
	assert_eq(shipped.keys().size(), fresh_content.keys().size(), "same set of files")
	for k in fresh_content.keys():
		assert_eq(shipped.get(k), fresh_content[k], "shipped %s equals a fresh import" % k)


func test_every_id_is_namespaced_and_collides_with_no_old_content() -> void:
	var registry: Node = preload("res://scripts/autoload/content_registry.gd").new()
	var errors: PackedStringArray = registry.scan_directory("res://content")
	assert_eq(errors.size(), 0, "scanning all of content/ finds no duplicate id: %s" % "; ".join(errors))
	var b_ids: int = 0
	for id in registry.all_ids():
		var is_b: bool = String(id).begins_with("b_") and registry.get_content(id) is BContentData
		if is_b:
			b_ids += 1
		else:
			assert_false(String(id).begins_with("b_card_") or String(id).begins_with("b_wheel_"), "old content id %s must not look like Campaign B" % id)
	var expected: int = 3
	for k in _lib.kinds.keys():
		expected += _lib.kinds[k].size()
	assert_eq(b_ids, expected, "every Campaign B resource is registered once")
	registry.free()


func test_the_raid_hold_is_honored() -> void:
	for kind in ["weapon", "mod", "device", "emplacement", "unit", "doctrine", "raid_level", "chain", "role", "rbuild", "layout", "site_slot", "ref_crew"]:
		assert_false(_lib.kinds.has(kind), "no %s resources while the raid hold stands" % kind)
		assert_false(DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(Lib.DEFAULT_CONTENT).path_join(kind)), "no content/b/%s folder" % kind)
	var report: String = "\n".join(_lib.report)
	assert_true(report.contains("skipped: raid hold"), "the report lists the skipped raid kinds")
	assert_true(report.contains("263 raid levers"), "and the raid levers")
	for cfg in Lib.CONFIGS:
		for f in _lib.configs[cfg]["fields"]:
			for e in _lib.export["levers"]["levers"]:
				if e["id"] == f["lever"] and e["config"] == cfg:
					assert_ne(e["config"], "raid")


func test_the_importer_fails_loudly() -> void:
	var cases: Array = [
		["unknown card field", "cards", func(j: Dictionary) -> void: j["cards"][0]["mystery"] = 1, "unknown field"],
		["unknown plan operation", "plans", func(j: Dictionary) -> void: j["steps"][0]["fx"][0]["k"] = "teleport", "unknown plan step operation"],
		["unknown top-level key", "wheels", func(j: Dictionary) -> void: j["surprise"] = [], "unknown top-level key"],
		["duplicate id", "cards", func(j: Dictionary) -> void: j["cards"][1]["id"] = j["cards"][0]["id"], "collides"],
		["unknown segment type in a layout", "wheels", func(j: Dictionary) -> void: j["wheels"][0]["layout"] = "LASER:12", "bad layout part"],
		["a grouped lever table that disagrees", "campaign", func(j: Dictionary) -> void: j["prices"]["buyDepot"] = 999, "differs from levers.json"],
		["an unknown card in a reference deck", "ref_decks", func(j: Dictionary) -> void: j["decks"][0]["deck"][0] = "NOSUCHCARD", "no card id or name"],
		["a float where the schema has an int", "cards", func(j: Dictionary) -> void: j["cards"][0]["price_credits"] = 12.5, "does not fit"],
	]
	var n: int = 0
	for c in cases:
		n += 1
		var dir: String = _tuned_copy("loud_%d" % n, [[c[1], c[2]]])
		var lib: RefCounted = Lib.new()
		var ok: bool = lib.load_export(dir) and lib.build()
		assert_false(ok, "%s: must fail" % c[0])
		assert_true(" | ".join(lib.errors).contains(String(c[3])), "%s: message names '%s' (got %s)" % [c[0], c[3], " | ".join(lib.errors).left(200)])
	# an export file nobody classified fails too
	var dir2: String = _tuned_copy("loud_file", [])
	var f := FileAccess.open(dir2.path_join("mystery.json"), FileAccess.WRITE)
	f.store_string("{}")
	f.close()
	var lib2: RefCounted = Lib.new()
	assert_false(lib2.load_export(dir2), "an unclassified export file fails")


func test_tuning_is_data_only_at_the_importer_level() -> void:
	var scripts_before: String = _tree_hash("res://scripts")
	var base: Dictionary = _write_to("tune_base", Lib.DEFAULT_EXPORT)
	var edits: Array = [
		["levers", func(j: Dictionary) -> void:
			_set_lever(j, "fight", "bulwark", 2)
			_set_lever(j, "street", "rwC1", 41)
			_set_lever(j, "campaign", "buyDepot", 19)],
		["campaign", func(j: Dictionary) -> void: j["prices"]["buyDepot"] = 19],
		["street_gen", func(j: Dictionary) -> void: j["card_rarity_weights"]["rwC1"] = 41],
		["cards", func(j: Dictionary) -> void:
			for c in j["cards"]:
				if c["id"] == "ABLATIVE":
					c["cost"] = 2
					c["text_base"] = String(c["text_base"]).replace("PLATING 1", "PLATING 3")],
	]
	var dir: String = _tuned_copy("tune_copy", edits)
	var tuned: Dictionary = _write_to("tune_new", dir)
	var changed: Array[String] = []
	for k in base.keys():
		if base[k] != tuned.get(k):
			changed.append(String(k))
	changed.sort()
	assert_eq(tuned.keys().size(), base.keys().size(), "same set of files")
	assert_eq(changed, [
		"config/b_campaign_config.tres", "config/b_fight_config.tres", "config/b_street_config.tres",
		"content/card/b_card_ablative.tres"], "exactly the three configs and the one card changed")
	# and exactly the tuned lines inside them
	assert_eq(_changed_lines(String(base["config/b_fight_config.tres"]), String(tuned["config/b_fight_config.tres"])), ["bulwark = 1 -> bulwark = 2"])
	assert_eq(_changed_lines(String(base["config/b_street_config.tres"]), String(tuned["config/b_street_config.tres"])), ["rw_c1 = 40 -> rw_c1 = 41"])
	assert_eq(_changed_lines(String(base["config/b_campaign_config.tres"]), String(tuned["config/b_campaign_config.tres"])), ["buy_depot = 18 -> buy_depot = 19"])
	var card_lines: Array[String] = _changed_lines(String(base["content/card/b_card_ablative.tres"]), String(tuned["content/card/b_card_ablative.tres"]))
	assert_eq(card_lines.size(), 2, "the cost line and the text line")
	# no script changed: the generated schemas are byte-equal to the shipped ones, and nothing under scripts/ moved
	for cfg in Lib.CONFIGS:
		var name: String = "b_%s_config_data.gd" % cfg
		assert_eq(String(tuned["scripts/" + name]), String(base["scripts/" + name]), "%s does not change when a value is tuned" % name)
		assert_eq(String(tuned["scripts/" + name]), FileAccess.get_file_as_string(Lib.SCHEMA_DIR.path_join(name)), "%s equals the shipped schema" % name)
	assert_eq(_tree_hash("res://scripts"), scripts_before, "the importer wrote nothing under scripts/")


# --- helpers -------------------------------------------------------------------------------------------

## Imports `export_dir` into WORK/<name>/{content,config,scripts}; returns relative path -> text of every file.
func _write_to(name: String, export_dir: String) -> Dictionary:
	var root: String = WORK.path_join(name)
	_rm_tree(root)
	var lib: RefCounted = Lib.new()
	var ok: bool = lib.load_export(export_dir) and lib.build()
	assert_true(ok, "%s builds: %s" % [name, ", ".join(lib.errors)])
	lib.write_all(root.path_join("content"), root.path_join("config"), root.path_join("scripts"))
	var out: Dictionary = {}
	for sub in ["content", "config", "scripts"]:
		var files: Dictionary = _read_tree(root.path_join(sub))
		for k in files.keys():
			out[sub + "/" + String(k)] = files[k]
	return out


## Copies the export into WORK/<name>/export applying [[file, Callable(json)]...]; returns the folder.
func _tuned_copy(name: String, edits: Array) -> String:
	var dir: String = WORK.path_join(name).path_join("export")
	_rm_tree(WORK.path_join(name))
	DirAccess.make_dir_recursive_absolute(dir)
	var by_file: Dictionary = {}
	for e in edits:
		if not by_file.has(e[0]):
			by_file[e[0]] = []
		by_file[e[0]].append(e[1])
	for f in DirAccess.get_files_at(Lib.DEFAULT_EXPORT):
		if f.get_extension() != "json":
			continue
		var text: String = FileAccess.get_file_as_string(Lib.DEFAULT_EXPORT.path_join(f))
		var key: String = f.get_basename()
		if by_file.has(key):
			var parsed: Variant = JSON.parse_string(text)
			for fn in by_file[key]:
				(fn as Callable).call(parsed)
			text = JSON.stringify(parsed, "", true)
		var out := FileAccess.open(dir.path_join(f), FileAccess.WRITE)
		out.store_string(text)
		out.close()
	return dir


func _set_lever(j: Dictionary, config: String, id: String, value: int) -> void:
	var hit: int = 0
	for lv in j["levers"]:
		if lv["id"] == id and lv["config"] == config:
			lv["default"] = value
			hit += 1
	assert_eq(hit, 1, "lever %s in %s found once" % [id, config])


func _changed_lines(a: String, b: String) -> Array[String]:
	var la: PackedStringArray = a.split("\n")
	var lb: PackedStringArray = b.split("\n")
	var out: Array[String] = []
	assert_eq(la.size(), lb.size(), "same line count")
	for i in mini(la.size(), lb.size()):
		if la[i] != lb[i]:
			out.append("%s -> %s" % [la[i], lb[i]])
	return out


func _read_tree(root: String) -> Dictionary:
	var out: Dictionary = {}
	for f in DirAccess.get_files_at(root):
		out[f] = FileAccess.get_file_as_string(root.path_join(f))
	for d in DirAccess.get_directories_at(root):
		var sub: Dictionary = _read_tree(root.path_join(d))
		for k in sub.keys():
			out[d + "/" + String(k)] = sub[k]
	return out


func _tree_hash(root: String) -> String:
	var tree: Dictionary = _read_tree_hashes(root)
	var keys: Array = tree.keys()
	keys.sort()
	var lines: PackedStringArray = PackedStringArray()
	for k in keys:
		lines.append("%s %s" % [k, tree[k]])
	return "\n".join(lines).sha256_text()


func _read_tree_hashes(root: String) -> Dictionary:
	var out: Dictionary = {}
	for f in DirAccess.get_files_at(root):
		if f.get_extension() == "gd":
			out[root.path_join(f)] = FileAccess.get_sha256(root.path_join(f))
	for d in DirAccess.get_directories_at(root):
		out.merge(_read_tree_hashes(root.path_join(d)))
	return out


func _rm_tree(root: String) -> void:
	if not DirAccess.dir_exists_absolute(root):
		return
	for f in DirAccess.get_files_at(root):
		DirAccess.remove_absolute(root.path_join(f))
	for d in DirAccess.get_directories_at(root):
		_rm_tree(root.path_join(d))
	DirAccess.remove_absolute(root)
