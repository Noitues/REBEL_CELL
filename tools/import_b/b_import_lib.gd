extends RefCounted
## Campaign B importer library (PORT_SPEC 4.2, slice S1). Reads tools/proto_web/export/data/*.json and
## builds, in memory, every non-raid Campaign B resource and the three generated config classes; writes
## them as .tres / .gd text with fixed bytes (same input = same output) and compares them back.
## Fails loudly: an unknown field, an unknown operation, an unknown id or a table that disagrees with the
## levers is an error, never a skip. RAID HOLD (designer 2026-11-14): the raid kit files and every lever
## with config "raid" are listed as skipped, not imported.
## Used by import_b.gd (the tool), check_import.gd and the tuning test. No class_name: preload it.

const BContent := preload("res://scripts/data/b_content_data.gd")

const SCHEMA_DIR := "res://scripts/data"
const DEFAULT_EXPORT := "res://tools/proto_web/export/data"
const DEFAULT_CONTENT := "res://content/b"
const DEFAULT_CONFIG := "res://content/config"

## Export files of the raid kit: skipped while the RAID HOLD stands.
const RAID_HOLD_FILES: Array[String] = ["chains", "devices", "doctrines", "emplacements", "layouts", "mods",
	"raid_levels", "rbuilds", "ref_crews", "roles", "site_slots", "units", "weapons"]
## Export files that are not content: fixtures for later slices (parity, RNG, S1b) or the export's own info.
const NON_CONTENT_FILES: Array[String] = ["code_only", "export_info", "rng", "scenarios"]
## Ops slots each kind's `ops` field may hold (BOpData.validate_slots). Anything else fails.
const OPS_SLOTS: Dictionary = {
	"card": ["base", "up1", "up2"], "status": ["base"], "unique": ["power"], "implant": ["base"], "junk": ["base"],
	"protocol": ["proto", "fire", "passive"], "plan_step": ["base"], "talent": ["base"], "trait": ["base"],
}
## Kinds whose every row must carry ops (a talent / trait row may instead be held with the raid kit: ops_held).
const OPS_REQUIRED: Array[String] = ["card", "status", "unique", "implant", "junk", "protocol", "plan_step"]
## Levers whose value is a float (everything else numeric is an int: the prototype computes percents and
## multipliers in integers). Decided per lever from default and usage; a value that does not fit fails.
const FLOAT_LEVERS: Array[String] = ["broodHp"]
## The levers' config names that are imported; "raid" is on hold.
const CONFIGS: Array[String] = ["fight", "street", "campaign"]
const CONFIG_CLASSES: Dictionary = {"fight": "BFightConfigData", "street": "BStreetConfigData", "campaign": "BCampaignConfigData"}
const CONFIG_BLURB: Dictionary = {
	"fight": "Takeover (fight) levers: card, status, unique, plan and wheel rules.",
	"street": "Street levers: reward, offer, implant roll and upgrade price rules.",
	"campaign": "Campaign levers: city, Heat, raid timing, HQ integrity, recruit, prices, street generation.",
}
const GD_KEYWORDS: Array[String] = ["var", "func", "class", "extends", "signal", "const", "enum", "static", "match", "if", "else",
	"elif", "for", "while", "in", "is", "as", "self", "true", "false", "null", "pass", "return", "break", "continue", "and", "or",
	"not", "await", "yield", "void", "int", "float", "bool", "preload", "assert", "breakpoint", "super", "trait", "namespace",
	"seed", "max", "min", "abs", "round", "floor", "ceil", "str", "print", "range", "sign", "load", "hash", "type", "name"]
const OWN_NAMES: Array[String] = ["id", "proto_id", "kind_name", "validate", "to_canonical", "canonical_value", "PROTO_IDS"]

## One entry per per-row kind. `path` = key of the rows in the file ("" = the file is the row list),
## `dict_rows` = rows are a dictionary id -> value. `rename` maps an export key to a property; every other
## key is snake_cased. `drop` lists export keys that are not imported, each with a reason in the comment.
const KIND_SPECS: Array = [
	{"kind": "card", "file": "cards", "path": "cards", "script": "b_card_data", "klass": "BCardData", "rename": {"name": "display_name"}},
	{"kind": "implant", "file": "implants", "path": "implants", "script": "b_implant_data", "klass": "BImplantData", "rename": {"name": "display_name"}},
	{"kind": "unique", "file": "uniques", "path": "uniques", "script": "b_unique_data", "klass": "BUniqueData", "rename": {"name": "display_name", "class": "class_id"}},
	{"kind": "junk", "file": "junk", "path": "junk", "script": "b_junk_data", "klass": "BJunkData", "rename": {"name": "display_name"}},
	{"kind": "status", "file": "statuses", "path": "statuses", "script": "b_status_data", "klass": "BStatusData", "rename": {"name": "display_name"}},
	{"kind": "build", "file": "builds", "path": "builds", "script": "b_build_data", "klass": "BBuildData", "rename": {"cls": "class_id"}},
	{"kind": "class", "file": "classes", "path": "classes", "script": "b_class_data", "klass": "BClassData", "rename": {"name": "display_name"}},
	{"kind": "talent", "file": "talents", "path": "talents", "script": "b_talent_data", "klass": "BTalentData", "rename": {"n": "display_name", "tx": "text", "c": "class_id"}},
	{"kind": "trait", "file": "traits", "path": "traits", "script": "b_trait_data", "klass": "BTraitData", "rename": {"n": "display_name", "tx": "text"}},
	{"kind": "trait_synergy", "file": "traits", "path": "synergies", "script": "b_trait_synergy_data", "klass": "BTraitSynergyData", "rename": {"g": "weapon_group", "t": "trait_id", "tx": "text"}},
	{"kind": "wheel", "file": "wheels", "path": "wheels", "script": "b_wheel_data", "klass": "BWheelData", "rename": {"nm": "display_name"}},
	{"kind": "plan", "file": "plans", "path": "plans", "dict_rows": true, "script": "b_plan_data", "klass": "BPlanData", "rename": {}},
	{"kind": "plan_step", "file": "plans", "path": "steps", "script": "b_plan_step_data", "klass": "BPlanStepData", "rename": {"nm": "display_name"}},
	{"kind": "protocol", "file": "protocols", "path": "types", "script": "b_protocol_data", "klass": "BProtocolData", "rename": {}},
	{"kind": "strength_row", "file": "strength_table", "path": "rows", "dict_rows": true, "script": "b_strength_row_data", "klass": "BStrengthRowData", "rename": {}},
	{"kind": "ref_deck", "file": "ref_decks", "path": "decks", "script": "b_ref_deck_data", "klass": "BRefDeckData", "rename": {"class": "class_id"}},
	{"kind": "street_sample", "file": "street_gen", "path": "samples", "script": "b_street_sample_data", "klass": "BStreetSampleData", "rename": {"seed": "seed_value"}},
	{"kind": "relic", "file": "campaign", "path": "relics", "dict_rows": true, "script": "b_relic_data", "klass": "BRelicData", "rename": {"n": "display_name", "tx": "text"}},
]
## The singleton resources (one per file group): kind, script, class.
const SINGLETONS: Array = [
	{"kind": "takeover_rules", "script": "b_takeover_rules_data", "klass": "BTakeoverRulesData"},
	{"kind": "street_rules", "script": "b_street_rules_data", "klass": "BStreetRulesData"},
	{"kind": "campaign_rules", "script": "b_campaign_rules_data", "klass": "BCampaignRulesData"},
	{"kind": "op_vocabulary", "script": "b_op_vocabulary_data", "klass": "BOpVocabularyData"},
]
## Top-level keys of ops_vocabulary.json; each becomes a field of BOpVocabularyData.
const OP_VOCABULARY_KEYS: Array[String] = ["amt_forms", "cfg_values", "cond_params", "conditions", "count_params", "counts", "flags",
	"hook_doc", "hooks", "internal_statuses", "named_ops", "note", "op_mods", "ops", "rules", "sel_params", "selectors"]
## Top-level keys of each imported export file (anything else fails; `note` is prose, not imported).
const FILE_KEYS: Dictionary = {
	"cards": ["note", "classes", "neutral", "pool", "up2_riders", "cards"],
	"implants": ["note", "iupb", "implants"],
	"uniques": ["note", "uniques", "roll"],
	"junk": ["note", "junk", "uqJunk"],
	"statuses": ["note", "debuffs", "statuses"],
	"builds": ["builds", "v18b_map", "v18b_neutral", "v18b_imps", "counterK", "newK"],
	"wheels": ["note", "wheels"],
	"plans": ["note", "steps", "plans", "boss_phases", "boss_notes", "crush_types", "wave_levers", "boss_variants"],
	"strength_table": ["note", "columns", "rows", "selection_levers", "default_row_by_site_tier"],
	"protocols": ["note", "types", "kw", "pointer_levers", "wheel_rows"],
	"street_gen": ["note", "levers", "node_labels", "room_labels", "story_labels", "places_mid", "arch_pool_tier1",
		"arch_pool_tier2plus", "counter_wheels", "card_rarity_weights", "implant_rarity_weights", "offer_rules", "samples"],
	"campaign": ["note", "corps", "city", "heat", "heat_thresholds", "raid_schedule", "recruit", "prices", "relics",
		"starter_weapon_bias", "flow_code"],
	"classes": ["note", "levels", "classes", "talents_file"],
	"talents": ["note", "talents", "xp_levers"],
	"traits": ["note", "traits", "synergies", "class_signature", "pair_synergies"],
	"ref_decks": ["note", "cell_f", "boss_heat", "bands", "growth", "cells", "general_imps", "neutral_imps", "cores", "decks"],
	"levers": ["note", "levers"],
	"ops_vocabulary": OP_VOCABULARY_KEYS,
}

var errors: PackedStringArray = PackedStringArray()
var report: PackedStringArray = PackedStringArray()
## file name (no extension) -> parsed, normalized JSON.
var export: Dictionary = {}
## kind -> Array of {"id": String, "klass": String, "script": String, "props": Dictionary}, sorted by id.
var kinds: Dictionary = {}
## config name -> {"klass", "script", "fields": Array of {name, lever, type, group, desc, value}, "props": Dictionary}.
var configs: Dictionary = {}
var _info_cache: Dictionary = {}
var _seen_ids: Dictionary = {}
## lever id -> Array of {config, value} over ALL configs (raid too: used only to cross-check grouped tables).
var _lever_values: Dictionary = {}
var _skipped_raid_levers: int = 0
## op id -> uses at the top level of every ops list (set by build()).
var ops_used: Dictionary = {}


## Parses every export file under `dir`. Returns false (with errors) when a file is missing or unreadable.
func load_export(dir: String = DEFAULT_EXPORT) -> bool:
	export = {}
	var listing: PackedStringArray = DirAccess.get_files_at(dir)
	var names: Array[String] = []
	for f in listing:
		if f.get_extension() == "json":
			names.append(f.get_basename())
	names.sort()
	for n in names:
		var file := FileAccess.open(dir.path_join(n + ".json"), FileAccess.READ)
		if file == null:
			_err("cannot open %s.json" % n)
			continue
		var parsed: Variant = JSON.parse_string(file.get_as_text())
		if parsed == null:
			_err("%s.json is not valid JSON" % n)
			continue
		export[n] = norm(parsed)
	var known: Array[String] = []
	known.append_array(FILE_KEYS.keys())
	known.append_array(RAID_HOLD_FILES)
	known.append_array(NON_CONTENT_FILES)
	for n in names:
		if not known.has(n):
			_err("export file %s.json is neither imported, raid-hold nor non-content: classify it in b_import_lib.gd" % n)
	for n in FILE_KEYS.keys():
		if not export.has(n):
			_err("export file %s.json is missing" % n)
	for n in RAID_HOLD_FILES:
		if not export.has(n):
			_err("raid-hold export file %s.json is missing (the skip list must stay honest)" % n)
	return errors.is_empty()


## Builds every resource and config in memory. Returns false when any error was recorded.
func build() -> bool:
	kinds = {}
	configs = {}
	_seen_ids = {}
	_info_cache = {}
	report = PackedStringArray()
	if not errors.is_empty():
		return false
	for f in FILE_KEYS.keys():
		_expect_keys(f, FILE_KEYS[f])
	if not errors.is_empty():
		return false
	_collect_levers()
	_build_configs()
	for spec in KIND_SPECS:
		_build_kind(spec)
	_build_singletons()
	_cross_checks()
	_check_ops()
	for k in kinds.keys():
		kinds[k].sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return String(a["id"]) < String(b["id"]))
	_report_counts()
	return errors.is_empty()


# ---------------------------------------------------------------------------------------------------------
# Normalization, names, ids
# ---------------------------------------------------------------------------------------------------------

## JSON numbers arrive as floats; an integral float becomes an int, dictionary keys are sorted.
static func norm(v: Variant) -> Variant:
	if v is float:
		var f: float = v
		if f == floorf(f) and absf(f) < 1.0e15:
			return int(f)
		return f
	if v is Array:
		var a: Array = []
		for x in v:
			a.append(norm(x))
		return a
	if v is Dictionary:
		var keys: Array = v.keys()
		keys.sort_custom(func(x: Variant, y: Variant) -> bool: return String(x) < String(y))
		var d: Dictionary = {}
		for k in keys:
			d[String(k)] = norm(v[k])
		return d
	return v


## camelCase / PascalCase export key -> snake_case property name.
static func snake(s: String) -> String:
	var out: String = ""
	for i in s.length():
		var c: String = s[i]
		var is_upper: bool = c != c.to_lower()
		if is_upper and i > 0:
			var p: String = s[i - 1]
			if p == p.to_lower() and p != "_":
				out += "_"
		out += c.to_lower()
	return out


## "b_<kind>_<proto id lowercased, runs of non-alphanumerics as one underscore>".
static func make_id(kind: String, proto: String) -> String:
	var out: String = ""
	var last_us: bool = true
	for i in proto.length():
		var c: String = proto[i].to_lower()
		var ok: bool = (c >= "a" and c <= "z") or (c >= "0" and c <= "9")
		if ok:
			out += c
			last_us = false
		elif not last_us:
			out += "_"
			last_us = true
	while out.ends_with("_"):
		out = out.left(out.length() - 1)
	return "b_%s_%s" % [kind, out] if out != "" else ""


func _err(msg: String) -> void:
	errors.append(msg)


func _expect_keys(file: String, keys: Array) -> void:
	var j: Variant = export.get(file)
	if not j is Dictionary:
		_err("%s.json: top level is not an object" % file)
		return
	for k in j.keys():
		if not keys.has(k):
			_err("%s.json: unknown top-level key '%s'" % [file, k])
	for k in keys:
		if not j.has(k):
			_err("%s.json: top-level key '%s' is missing" % [file, k])


# ---------------------------------------------------------------------------------------------------------
# Levers -> typed config classes
# ---------------------------------------------------------------------------------------------------------

func _collect_levers() -> void:
	_lever_values = {}
	for lv in export["levers"]["levers"]:
		var lid: String = String(lv["id"])
		if not _lever_values.has(lid):
			_lever_values[lid] = []
		_lever_values[lid].append({"config": String(lv["config"]), "value": lv["default"]})


func _reserved_names() -> Array[String]:
	var out: Array[String] = []
	out.append_array(GD_KEYWORDS)
	out.append_array(OWN_NAMES)
	for p in ClassDB.class_get_property_list("Resource"):
		out.append(String(p["name"]))
	for m in ClassDB.class_get_method_list("Resource"):
		out.append(String(m["name"]))
	return out


func _build_configs() -> void:
	var reserved: Array[String] = _reserved_names()
	var by_cfg: Dictionary = {}
	for c in CONFIGS:
		by_cfg[c] = []
	_skipped_raid_levers = 0
	var seen_cfg_ids: Dictionary = {}
	for lv in export["levers"]["levers"]:
		var cfg: String = String(lv["config"])
		if cfg == "raid":
			_skipped_raid_levers += 1
			continue
		if not by_cfg.has(cfg):
			_err("lever %s: unknown config '%s'" % [lv["id"], cfg])
			continue
		var key: String = cfg + "/" + String(lv["id"])
		if seen_cfg_ids.has(key):
			_err("lever %s appears twice in config %s" % [lv["id"], cfg])
		seen_cfg_ids[key] = true
		by_cfg[cfg].append(lv)
	for cfg in CONFIGS:
		var fields: Array = []
		var names: Dictionary = {}
		var rows: Array = by_cfg[cfg]
		rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			var ga: String = String(a["group"]) if a["group"] != null else ""
			var gb: String = String(b["group"]) if b["group"] != null else ""
			if ga != gb:
				return ga < gb
			return String(a["id"]) < String(b["id"]))
		for lv in rows:
			var lid: String = String(lv["id"])
			var fname: String = snake(lid)
			if reserved.has(fname):
				_err("lever %s: field name '%s' is reserved" % [lid, fname])
			if names.has(fname):
				_err("levers %s and %s both map to field '%s' in config %s" % [names[fname], lid, fname, cfg])
			names[fname] = lid
			var v: Variant = lv["default"]
			var t: String = ""
			if v is String:
				t = "String"
			elif v is bool:
				t = "bool"
			elif FLOAT_LEVERS.has(lid):
				t = "float"
				if not (v is int or v is float):
					_err("lever %s: float lever with a non-number value" % lid)
				v = float(v)
			elif v is int:
				t = "int"
			else:
				_err("lever %s: value %s is not an int; list it in FLOAT_LEVERS if it is a float" % [lid, str(v)])
				continue
			var group: String = String(lv["group"]) if lv["group"] != null else "(no group)"
			fields.append({"name": fname, "lever": lid, "type": t, "group": group, "desc": String(lv["description"]), "value": v})
		var props: Dictionary = {"id": "b_%s_config" % cfg, "proto_id": cfg}
		for f in fields:
			props[f["name"]] = f["value"]
		configs[cfg] = {"klass": CONFIG_CLASSES[cfg], "script": "b_%s_config_data" % cfg, "fields": fields, "props": props}


## GDScript text of the generated config schema of `cfg`. It holds names, types, groups and descriptions
## only: tuning a lever changes the .tres, never this file.
func config_script_text(cfg: String) -> String:
	var c: Dictionary = configs[cfg]
	var lines: PackedStringArray = PackedStringArray()
	lines.append("class_name %s" % c["klass"])
	lines.append("extends BContentData")
	lines.append("## GENERATED by tools/import_b/import_b.gd from tools/proto_web/export/data/levers.json. Do not edit.")
	lines.append("## %s Fields are the prototype levers (snake_case of the lever id); PROTO_IDS maps field -> lever id." % CONFIG_BLURB[cfg])
	lines.append("## The values live in content/config/b_%s_config.tres; the defaults below are only the type's zero." % cfg)
	lines.append("## int unless the field says float: percents and multipliers are integers, as in the prototype.")
	lines.append("")
	var mapping: PackedStringArray = PackedStringArray()
	for f in c["fields"]:
		mapping.append("\t%s: %s," % [JSON.stringify(f["name"]), JSON.stringify(f["lever"])])
	lines.append("const PROTO_IDS: Dictionary = {")
	lines.append("\n".join(mapping))
	lines.append("}")
	var group: String = ""
	for f in c["fields"]:
		if f["group"] != group:
			group = f["group"]
			lines.append("")
			lines.append("@export_group(%s)" % JSON.stringify(group))
		var d: String = String(f["desc"]).replace("\r", " ").replace("\n", " ")
		lines.append("## %s" % d)
		var zero: String = "0" if f["type"] == "int" else ("0.0" if f["type"] == "float" else ("false" if f["type"] == "bool" else "\"\""))
		lines.append("@export var %s: %s = %s" % [f["name"], f["type"], zero])
	lines.append("")
	lines.append("")
	lines.append("func kind_name() -> String:")
	lines.append("\treturn \"%s_config\"" % cfg)
	lines.append("")
	lines.append("")
	lines.append("func validate() -> PackedStringArray:")
	lines.append("\tvar errors := super.validate()")
	lines.append("\tfor field in PROTO_IDS.keys():")
	lines.append("\t\tif not (field in self):")
	lines.append("\t\t\terrors.append(\"%s: no field '%%s' for lever '%%s'.\" %% [field, PROTO_IDS[field]])" % c["klass"])
	lines.append("\treturn errors")
	return "\n".join(lines) + "\n"


# ---------------------------------------------------------------------------------------------------------
# Schema introspection and coercion
# ---------------------------------------------------------------------------------------------------------

## {"types": name -> TYPE_*, "defaults": name -> default value, "order": [names]} of a schema script.
func _info(script_name: String) -> Dictionary:
	if _info_cache.has(script_name):
		return _info_cache[script_name]
	var path: String = "%s/%s.gd" % [SCHEMA_DIR, script_name]
	var script: Script = load(path)
	var info: Dictionary = {"types": {}, "defaults": {}, "order": []}
	if script == null:
		_err("cannot load schema %s" % path)
		return info
	var inst: Object = script.new()
	for p in inst.get_property_list():
		if (int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE) == 0:
			continue
		var n: String = String(p["name"])
		info["types"][n] = int(p["type"])
		info["defaults"][n] = BContent.canonical_value(inst.get(n)) if int(p["type"]) in [TYPE_ARRAY, TYPE_DICTIONARY] else inst.get(n)
		info["order"].append(n)
	_info_cache[script_name] = info
	return info


func _coerce(v: Variant, type: int, default_v: Variant, where: String) -> Variant:
	if v == null:
		return default_v
	match type:
		TYPE_INT:
			if (v is int) or (v is float and v == floorf(v)):
				return int(v)
		TYPE_FLOAT:
			if v is int or v is float:
				return float(v)
		TYPE_BOOL:
			if v is bool:
				return v
		TYPE_STRING:
			if v is String:
				return v
		TYPE_PACKED_STRING_ARRAY:
			if v is Array:
				var ps := PackedStringArray()
				for x in v:
					if not x is String:
						_err("%s: list holds a non-string %s" % [where, str(x)])
						return default_v
					ps.append(x)
				return ps
		TYPE_PACKED_INT32_ARRAY:
			if v is Array:
				var pi := PackedInt32Array()
				for x in v:
					if not x is int:
						_err("%s: list holds a non-integer %s" % [where, str(x)])
						return default_v
					pi.append(x)
				return pi
		TYPE_ARRAY:
			if v is Array:
				return norm(v)
		TYPE_DICTIONARY:
			if v is Dictionary:
				return norm(v)
	_err("%s: value %s does not fit field type %d" % [where, str(v).left(60), type])
	return default_v


## Maps one export row (already shaped by a hook) to a full property dictionary: every schema property
## present (explicit defaults), unknown keys an error.
func _map_row(spec: Dictionary, row: Dictionary, where: String) -> Dictionary:
	var info: Dictionary = _info(String(spec["script"]))
	var props: Dictionary = {}
	for n in info["order"]:
		props[n] = info["defaults"][n]
	var rename: Dictionary = spec.get("rename", {})
	for key in row.keys():
		var k: String = String(key)
		if k == "id":
			continue
		var pname: String = String(rename[k]) if rename.has(k) else snake(k)
		if pname == "id" or pname == "proto_id" or not info["types"].has(pname):
			_err("%s: unknown field '%s' (-> '%s') for %s" % [where, k, pname, spec["klass"]])
			continue
		props[pname] = _coerce(row[k], int(info["types"][pname]), info["defaults"][pname], "%s.%s" % [where, k])
	return props


func _add(kind: String, klass: String, script: String, proto: String, props: Dictionary, where: String) -> void:
	var rid: String = make_id(kind, proto) if not SINGLETONS.any(func(s: Dictionary) -> bool: return s["kind"] == kind) else "b_" + kind
	if rid == "":
		_err("%s: no usable id from '%s'" % [where, proto])
		return
	if _seen_ids.has(rid):
		_err("%s: id %s collides with %s" % [where, rid, _seen_ids[rid]])
		return
	_seen_ids[rid] = where
	props["id"] = rid
	props["proto_id"] = proto
	if not kinds.has(kind):
		kinds[kind] = []
	kinds[kind].append({"id": rid, "klass": klass, "script": script, "props": props})


# ---------------------------------------------------------------------------------------------------------
# Per-row kinds
# ---------------------------------------------------------------------------------------------------------

func _rows_of(spec: Dictionary) -> Array:
	var src: Variant = export[spec["file"]][spec["path"]]
	var rows: Array = []
	if spec.get("dict_rows", false):
		for k in (src as Dictionary).keys():
			var v: Variant = src[k]
			if spec["kind"] == "plan":
				rows.append({"id": k, "steps": v})
			elif v is Dictionary:
				var d: Dictionary = (v as Dictionary).duplicate(true)
				d["id"] = k
				rows.append(d)
			else:
				_err("%s: row %s is not an object" % [spec["kind"], k])
	else:
		for r in (src as Array):
			rows.append(r)
	return rows


func _build_kind(spec: Dictionary) -> void:
	var kind: String = String(spec["kind"])
	var rows: Array = _rows_of(spec)
	var n: int = 0
	for r in rows:
		if not r is Dictionary:
			_err("%s: a row is not an object" % kind)
			continue
		var row: Dictionary = (r as Dictionary).duplicate(true)
		var proto: String = _proto_of(kind, row)
		var where: String = "%s '%s'" % [kind, proto]
		row = _hook(kind, row, where)
		var props: Dictionary = _map_row(spec, row, where)
		_add(kind, spec["klass"], spec["script"], proto, props, where)
		n += 1


func _proto_of(kind: String, row: Dictionary) -> String:
	if kind == "street_sample":
		return "seed%d_tier%d%s" % [int(row.get("seed", -1)), int(row.get("site_tier", -1)), "_hq" if row.get("hq", false) else ""]
	if not row.has("id"):
		_err("%s: a row has no id" % kind)
		return ""
	return String(row["id"])


## Shapes the rows whose export form is not flat. Never changes a number; unknown keys are caught later.
func _hook(kind: String, row: Dictionary, where: String) -> Dictionary:
	match kind:
		"card":
			var code: Variant = row.get("code")
			row.erase("code")
			if not code is Dictionary or (code as Dictionary).keys().size() != 3:
				_err("%s: code is not {fn, tx, ok}" % where)
			else:
				for k in ["fn", "tx", "ok"]:
					var ref: Variant = (code as Dictionary).get(k)
					# ok is null exactly when the card has no ok rule (has_ok_rule false)
					var must: bool = k != "ok" or bool(row.get("has_ok_rule", false))
					if must and not (ref is String and (ref as String).begins_with("$fn:")):
						_err("%s: code.%s is not a $fn: reference" % [where, k])
					elif not must and ref != null:
						_err("%s: code.ok is set but has_ok_rule is false" % where)
			if bool(row.get("has_ok_rule", false)) and not bool(row.get("unique", false)) and not (row.get("ops_ok") is Array and (row["ops_ok"] as Array).size() == 3):
				_err("%s: has_ok_rule but no ops_ok for the three tiers" % where)
			for c in ["cost", "cost_up1"]:
				if row.get(c) is String:
					if row[c] != "X":
						_err("%s: %s '%s' is not an int or X" % [where, c, row[c]])
					row["cost_x" if c == "cost" else "cost_x_up1"] = true
					row[c] = -1
		"unique":
			var cd: Variant = row.get("cost_def")
			row.erase("cost_def")
			if not cd is Dictionary:
				_err("%s: no cost_def" % where)
			else:
				for k in (cd as Dictionary).keys():
					if not ["k", "n", "st", "card", "tx"].has(k):
						_err("%s: unknown cost_def key '%s'" % [where, k])
				row["cost_kind"] = cd.get("k")
				row["cost_n"] = cd.get("n")
				row["cost_status"] = cd.get("st")
				row["cost_card"] = cd.get("card")
				row["cost_text"] = cd.get("tx")
			# the power's own operations replace the prototype function: effect_fn is dropped, ops are required
			row.erase("effect_fn")
		"status":
			row["runner_debuff"] = (export["statuses"]["debuffs"] as Array).has(row["id"])
			row.erase("text_fn")
		"build":
			var iupb: Dictionary = export["implants"]["iupb"]
			var up: Variant = iupb.get(row["id"])
			if not up is Dictionary or not ((up as Dictionary).has("tx") and (up as Dictionary).get("ops") is Dictionary):
				_err("%s: no implant upgrade rider {tx, ops} in implants.json iupb" % where)
			else:
				row["implant_up_text"] = up["tx"]
				row["implant_up_ops"] = up["ops"]
			var v18: Variant = export["builds"]["v18b_map"].get(row["id"])
			if not v18 is Array:
				_err("%s: no entry in builds.json v18b_map" % where)
			else:
				row["v18b_cards"] = v18
		"class":
			var found: Dictionary = {}
			for c in export["cards"]["classes"]:
				if c["id"] == row["id"]:
					found = c
			if found.is_empty():
				_err("%s: no entry in cards.json classes" % where)
			else:
				if found["pool"] != row["class_pool"]:
					_err("%s: cards.json pool differs from classes.json class_pool" % where)
				row["starter_cards"] = found["starter"]
		"trait":
			var sig: Array = []
			var cs: Dictionary = export["traits"]["class_signature"]
			for c in cs.keys():
				if (cs[c] as Array).has(row["id"]):
					sig.append(c)
			row["signature_for"] = sig
		"trait_synergy":
			var ps: Dictionary = export["traits"]["pair_synergies"]
			if not ps.has(row["id"]):
				_err("%s: no entry in traits.json pair_synergies" % where)
			else:
				row["short_text"] = ps[row["id"]]
		"wheel":
			var wsr: Variant = row.get("wall_seal_rule")
			row.erase("wall_seal_rule")
			if wsr is Dictionary:
				for k in (wsr as Dictionary).keys():
					var target: String = {"w": "wall_rule", "wp": "wall_param", "s": "seal_rule", "sp": "seal_param", "fixed": "rule_fixed"}.get(k, "")
					if target == "":
						_err("%s: unknown wall_seal_rule key '%s'" % [where, k])
					else:
						row[target] = wsr[k]
			row["layout_counts"] = _parse_layout(String(row.get("layout", "")), where)
			if row.get("plan_id") != null:
				var plan: Variant = export["plans"]["plans"].get(row["plan_id"])
				if plan != row.get("plan_steps"):
					_err("%s: plan_steps differ from plans.json plans['%s']" % [where, row["plan_id"]])
		"plan_step":
			var effects: Array = []
			for fx in row["fx"]:
				if not fx is Dictionary or not fx.has("k"):
					_err("%s: an effect has no kind 'k'" % where)
					continue
				var params: Dictionary = (fx as Dictionary).duplicate(true)
				params.erase("k")
				effects.append({"kind": fx["k"], "params": params})
			row.erase("fx")
			row["effects"] = effects
			for e in effects:
				if not BContentPlanKinds.has(String(e["kind"])):
					_err("%s: unknown plan step operation '%s'" % [where, e["kind"]])
		"protocol":
			if not BContentSegmentTypes.has(String(row["id"])):
				_err("%s: unknown segment type" % where)
			row.erase("protocol_fn")
		"strength_row":
			pass
		"ref_deck":
			var known: Dictionary = _card_names()
			for entry in row["deck"]:
				var base: String = String(entry).rstrip("+")
				if not known.has(base):
					_err("%s: deck entry '%s' is no card id or name" % [where, entry])
			for imp in row["implants"]:
				if not _implant_ids().has(String(imp)):
					_err("%s: implant '%s' is unknown" % [where, imp])
		"street_sample":
			row.erase("id")
	return row


const BContentPlanKinds: Array[String] = ["aimc", "aimw", "charge", "crush", "inflict", "junk", "purge", "retake", "seal", "shield", "strike", "wall", "wave"]
const BContentSegmentTypes: Array[String] = ["CACHE", "CORE", "FIREWALL", "ICE", "NODE", "RELAY", "SPAWNER", "TURRET"]

var _card_names_cache: Dictionary = {}
var _implant_ids_cache: Dictionary = {}


func _card_names() -> Dictionary:
	if _card_names_cache.is_empty():
		for c in export["cards"]["cards"]:
			_card_names_cache[String(c["id"])] = true
			_card_names_cache[String(c["name"])] = true
	return _card_names_cache


func _implant_ids() -> Dictionary:
	if _implant_ids_cache.is_empty():
		for i in export["implants"]["implants"]:
			_implant_ids_cache[String(i["id"])] = true
	return _implant_ids_cache


func _parse_layout(layout: String, where: String) -> Dictionary:
	var out: Dictionary = {}
	for part in layout.split(","):
		var kv: PackedStringArray = part.split(":")
		if kv.size() != 2 or not BContentSegmentTypes.has(kv[0]) or not kv[1].is_valid_int():
			_err("%s: bad layout part '%s'" % [where, part])
			continue
		out[kv[0]] = int(kv[1])
	return norm(out)


# ---------------------------------------------------------------------------------------------------------
# Singletons and cross checks
# ---------------------------------------------------------------------------------------------------------

func _single(kind: String, fields: Dictionary) -> void:
	var spec: Dictionary = {}
	for s in SINGLETONS:
		if s["kind"] == kind:
			spec = s
	var info: Dictionary = _info(String(spec["script"]))
	var props: Dictionary = {}
	for n in info["order"]:
		props[n] = info["defaults"][n]
	for k in fields.keys():
		if not info["types"].has(k) or k == "id" or k == "proto_id":
			_err("%s: unknown field '%s'" % [kind, k])
			continue
		props[k] = _coerce(fields[k], int(info["types"][k]), info["defaults"][k], "%s.%s" % [kind, k])
	_add(kind, spec["klass"], spec["script"], kind, props, kind)


func _build_singletons() -> void:
	var cards: Dictionary = export["cards"]
	var st: Dictionary = export["strength_table"]
	var pl: Dictionary = export["plans"]
	var rd: Dictionary = export["ref_decks"]
	_single("takeover_rules", {
		"strength_columns": st["columns"],
		"default_row_by_site_tier": st["default_row_by_site_tier"],
		"strength_selection_levers": (st["selection_levers"] as Dictionary).keys(),
		"boss_phases": pl["boss_phases"],
		"boss_notes": pl["boss_notes"],
		"crush_types": pl["crush_types"],
		"wave_lever_names": (pl["wave_levers"] as Array).map(func(x: Dictionary) -> String: return String(x["id"])),
		"keyword_glossary": export["protocols"]["kw"],
		"pointer_levers": export["protocols"]["pointer_levers"],
		"up2_rider_texts": cards["up2_riders"],
		"neutral_cards": cards["neutral"],
		"pool_cards": cards["pool"],
		"build_v18b_neutral": export["builds"]["v18b_neutral"],
		"build_v18b_imps": export["builds"]["v18b_imps"],
		"counter_wheel_keys": export["builds"]["counterK"],
		"new_wheel_keys": export["builds"]["newK"],
		"unique_roll_refs": export["uniques"]["roll"],
		"unique_junk_ref": export["junk"]["uqJunk"],
		"ref_cell_rows": rd["cell_f"],
		"ref_boss_heat": rd["boss_heat"],
		"ref_bands": rd["bands"],
		"ref_cells": rd["cells"],
		"ref_growth": rd["growth"],
		"ref_general_implants": rd["general_imps"],
		"ref_neutral_implants": rd["neutral_imps"],
		"ref_cores": rd["cores"],
		"boss_variants": pl["boss_variants"],
		"wheel_row_ops": export["protocols"]["wheel_rows"],
	})
	var vocab_fields: Dictionary = {}
	for k in OP_VOCABULARY_KEYS:
		vocab_fields[k] = export["ops_vocabulary"][k]
	_single("op_vocabulary", vocab_fields)
	var sg: Dictionary = export["street_gen"]
	_single("street_rules", {
		"node_labels": sg["node_labels"],
		"room_labels": sg["room_labels"],
		"story_labels": sg["story_labels"],
		"places_mid": sg["places_mid"],
		"arch_pool_tier1": sg["arch_pool_tier1"],
		"arch_pool_tier2plus": sg["arch_pool_tier2plus"],
		"counter_wheels": sg["counter_wheels"],
		"offer_rules": sg["offer_rules"],
		"generation_note": sg["note"],
	})
	var cp: Dictionary = export["campaign"]
	var city: Dictionary = cp["city"]
	var ht: Dictionary = cp["heat_thresholds"]
	_single("campaign_rules", {
		"corps": cp["corps"],
		"city_chains": city["chains"],
		"avenue_names": city["avenue_names"],
		"cross_street_names": city["cross_street_names"],
		"district_names": city["district_names"],
		"hacks": city["hacks"],
		"heat_mark_levers": ht["levers"],
		"heat_marks": ht["values"],
		"xp_thresholds": export["classes"]["levels"]["xp"],
		"starter_weapon_bias": cp["starter_weapon_bias"],
		"flow_refs": cp["flow_code"],
	})


## Every grouped lever table of the export must equal the levers.json defaults (they are copies), and the
## cross references between files must resolve. Anything else fails.
func _cross_checks() -> void:
	var cp: Dictionary = export["campaign"]
	var city: Dictionary = (cp["city"] as Dictionary).duplicate()
	var grouped: Dictionary = {
		"campaign.heat": cp["heat"], "campaign.raid_schedule": cp["raid_schedule"], "campaign.recruit": cp["recruit"],
		"campaign.prices": cp["prices"], "campaign.city.site_levers": city["site_levers"],
		"street_gen.levers": export["street_gen"]["levers"], "street_gen.card_rarity_weights": export["street_gen"]["card_rarity_weights"],
		"street_gen.implant_rarity_weights": export["street_gen"]["implant_rarity_weights"],
		"strength_table.selection_levers": export["strength_table"]["selection_levers"],
		"classes.levels.runHpPerLv": {"runHpPerLv": export["classes"]["levels"]["runHpPerLv"]},
		"campaign.city.hack levers": {"hackBossHp": city["hackBossHp"], "hacksNeeded": city["hacksNeeded"]},
	}
	var waves: Dictionary = {}
	for w in export["plans"]["wave_levers"]:
		waves[String(w["id"])] = w["default"]
	grouped["plans.wave_levers"] = waves
	for label in grouped.keys():
		for lid in (grouped[label] as Dictionary).keys():
			if not _lever_values.has(lid):
				_err("%s: lever '%s' is not in levers.json" % [label, lid])
				continue
			var hit: bool = false
			for e in _lever_values[lid]:
				if e["value"] == grouped[label][lid]:
					hit = true
			if not hit:
				_err("%s: lever '%s' = %s differs from levers.json" % [label, lid, str(grouped[label][lid])])
	for lid in export["statuses"]["statuses"].map(func(s: Dictionary) -> Array: return s["levers"]).reduce(func(a: Array, b: Array) -> Array: return a + b, []):
		if not _lever_values.has(lid):
			_err("status lever '%s' is not in levers.json" % lid)
	var ht: Dictionary = cp["heat_thresholds"]
	for i in ht["levers"].size():
		if not _lever_values.has(ht["levers"][i]) or _lever_values[ht["levers"][i]][0]["value"] != ht["values"][i]:
			_err("heat_thresholds: %s differs from the lever" % ht["levers"][i])
	if export["classes"]["levels"]["xp"] != export["talents"]["xp_levers"]:
		_err("classes.json levels.xp differs from talents.json xp_levers")
	if (export["traits"]["pair_synergies"] as Dictionary).size() != (export["traits"]["synergies"] as Array).size():
		_err("traits.json: pair_synergies and synergies differ in size")
	for d in export["statuses"]["debuffs"]:
		if not export["statuses"]["statuses"].any(func(s: Dictionary) -> bool: return s["id"] == d):
			_err("statuses.json: debuff '%s' is not a status" % d)
	for b in export["builds"]["builds"]:
		for key in ["cards", "imps", "setup", "payoff", "scaling", "answers"]:
			for cid in b[key]:
				if key == "imps":
					if not _implant_ids().has(String(cid)):
						_err("build %s: implant '%s' unknown" % [b["id"], cid])
				elif key != "answers" and not _card_names().has(String(cid)):
					_err("build %s: %s card '%s' unknown" % [b["id"], key, cid])
	var wheel_ids: Array = export["wheels"]["wheels"].map(func(w: Dictionary) -> String: return String(w["id"]))
	for k in export["builds"]["counterK"] + export["builds"]["newK"] + export["street_gen"]["counter_wheels"]:
		if not wheel_ids.has(k):
			_err("wheel key '%s' of the build / street tables is not a wheel id" % k)
	for r in export["street_gen"]["arch_pool_tier2plus"]:
		if not wheel_ids.has(r):
			_err("archetype '%s' is not a wheel id" % r)
	for b in export["builds"]["builds"]:
		if not wheel_ids.has(String(b["counter"])):
			_err("build %s: counter wheel '%s' is not a wheel id" % [b["id"], b["counter"]])
	var step_ids: Array = export["plans"]["steps"].map(func(s: Dictionary) -> String: return String(s["id"]))
	for pid in export["plans"]["plans"].keys():
		for s in export["plans"]["plans"][pid]:
			if not step_ids.has(s):
				_err("plan %s: step '%s' unknown" % [pid, s])
	for ph in export["plans"]["boss_phases"]:
		for s in ph:
			if not step_ids.has(s):
				_err("boss phase: step '%s' unknown" % s)
	for dk in export["ref_decks"]["decks"]:
		if not export["strength_table"]["rows"].has(str(dk["strength_row"])):
			_err("reference deck %s: strength row %s unknown" % [dk["id"], dk["strength_row"]])


## Every ops field of every row checked against the vocabulary resource built from ops_vocabulary.json,
## with the export's own levers, cards and statuses as context. Mirrors tools/proto_web/export/ops_merge.js.
func _check_ops() -> void:
	if not errors.is_empty() or not kinds.has("op_vocabulary"):
		return
	var vocab := BOpVocabularyData.new()
	var vprops: Dictionary = kinds["op_vocabulary"][0]["props"]
	for k in OP_VOCABULARY_KEYS:
		vocab.set(k, vprops[k])
	vocab.id = &"b_op_vocabulary"
	vocab.proto_id = "op_vocabulary"
	for e in vocab.validate():
		_err("ops vocabulary: %s" % e)
	var ctx: Dictionary = {"levers": {}, "cards": {}, "statuses": {}}
	for lid in _lever_values.keys():
		ctx["levers"][lid] = true
	for c in export["cards"]["cards"]:
		ctx["cards"][String(c["id"])] = true
	for st in export["statuses"]["statuses"]:
		ctx["statuses"][String(st["id"])] = true
	var used: Dictionary = {}
	for kind in OPS_SLOTS.keys():
		for entry in kinds.get(kind, []):
			var props: Dictionary = entry["props"]
			var where: String = "%s '%s'" % [kind, entry["props"]["proto_id"]]
			var ops: Dictionary = props["ops"]
			if ops.is_empty() and OPS_REQUIRED.has(kind):
				_err("%s: no ops" % where)
			for e in BOpData.validate_slots(ops, OPS_SLOTS[kind], vocab, ctx, where):
				_err(e)
			if kind in ["talent", "trait"] and ops.is_empty() and String(props["ops_held"]) == "":
				_err("%s: neither ops nor held with the raid kit" % where)
			if kind in ["talent", "trait"] and not ops.is_empty() and String(props["ops_held"]) != "":
				_err("%s: both ops and ops_held" % where)
			if kind == "card":
				for conds in props["ops_ok"]:
					for e in BOpData.validate_cond(conds, vocab, ctx, where + ".ops_ok"):
						_err(e)
				for amt in props["ops_tgt_hp_max"]:
					for e in BOpData.validate_amount(amt, vocab, ctx, where + ".ops_tgt_hp_max"):
						_err(e)
			_count_ops(ops, used)
	for entry in kinds.get("build", []):
		var rider: Dictionary = entry["props"]["implant_up_ops"]
		var bwhere: String = "build '%s' implant rider" % entry["props"]["proto_id"]
		for e in BOpData.validate_slots(rider, ["base"], vocab, ctx, bwhere):
			_err(e)
		_count_ops(rider, used)
	var rules_props: Dictionary = kinds["takeover_rules"][0]["props"]
	for vid in (rules_props["boss_variants"] as Dictionary).keys():
		var variant: Variant = rules_props["boss_variants"][vid]
		if not variant is Dictionary or not (variant as Dictionary).get("ops") is Array:
			_err("boss variant '%s': no ops list" % vid)
			continue
		for e in BOpData.validate_ops(variant["ops"], vocab, ctx, "boss variant '%s'" % vid):
			_err(e)
		if variant.has("if"):
			for e in BOpData.validate_cond(variant["if"], vocab, ctx, "boss variant '%s'.if" % vid):
				_err(e)
		for e in BOpData.validate_amount(variant.get("every"), vocab, ctx, "boss variant '%s'.every" % vid):
			_err(e)
		_count_ops({"v": variant["ops"]}, used)
	for e in BOpData.validate_slots(rules_props["wheel_row_ops"], ["retake"], vocab, ctx, "wheel row ops"):
		_err(e)
	_count_ops(rules_props["wheel_row_ops"], used)
	for op_id in used.keys():
		if not vocab.ops.has(op_id):
			_err("ops: '%s' is used but not in the vocabulary" % op_id)
	ops_used = used


## op id -> times used, over a slot table's lists (nested then / do lists are not walked: top level only).
func _count_ops(ops: Dictionary, used: Dictionary) -> void:
	for slot in ops.keys():
		for o in ops[slot]:
			if o is Dictionary:
				used[String(o["op"])] = int(used.get(String(o["op"]), 0)) + 1


func _report_counts() -> void:
	var lines: PackedStringArray = PackedStringArray()
	var counts: Dictionary = export["export_info"]["counts"]
	var by_file: Dictionary = {}
	for k in kinds.keys():
		by_file[k] = kinds[k].size()
	lines.append("levers.json: %d levers = %d imported (fight %d, street %d, campaign %d) + %d skipped: raid hold" % [
		export["levers"]["levers"].size(), _imported_levers(), configs["fight"]["fields"].size(), configs["street"]["fields"].size(),
		configs["campaign"]["fields"].size(), _skipped_raid_levers])
	if int(counts["levers.json"]) != export["levers"]["levers"].size():
		_err("export_info says %d levers, levers.json has %d" % [counts["levers.json"], export["levers"]["levers"].size()])
	if int(counts["campaign.json"]) != configs["campaign"]["fields"].size():
		_err("export_info says %d campaign levers, config has %d" % [counts["campaign.json"], configs["campaign"]["fields"].size()])
	for pair in [["cards.json", "card"], ["implants.json", "implant"], ["uniques.json", "unique"], ["statuses.json", "status"],
			["builds.json", "build"], ["junk.json", "junk"], ["wheels.json", "wheel"], ["plans.json", "plan_step"],
			["strength_table.json", "strength_row"], ["protocols.json", "protocol"], ["street_gen.json", "street_sample"],
			["classes.json", "class"], ["talents.json", "talent"], ["traits.json", "trait"], ["ref_decks.json", "ref_deck"]]:
		var want: int = int(counts[pair[0]])
		var got: int = int(by_file.get(pair[1], 0))
		lines.append("%s: export %d, imported %d (%s)" % [pair[0], want, got, pair[1]])
		if want != got:
			_err("%s: export_info counts %d rows, %d imported" % [pair[0], want, got])
	for extra in [["plan", "plans.json plans"], ["trait_synergy", "traits.json synergies"], ["relic", "campaign.json relics"]]:
		lines.append("%s: imported %d (%s)" % [extra[1], by_file.get(extra[0], 0), extra[0]])
	for s in SINGLETONS:
		lines.append("singleton %s: 1" % s["kind"])
	var skipped: PackedStringArray = PackedStringArray()
	for f in RAID_HOLD_FILES:
		skipped.append("%s.json (%d)" % [f, int(counts.get(f + ".json", 0))])
	lines.append("skipped: raid hold: %s; %d raid levers" % [", ".join(skipped), _skipped_raid_levers])
	lines.append("not content (fixtures for later slices): code_only.json (S1b), rng.json (S2), scenarios.json, golden/")
	report = lines


func _imported_levers() -> int:
	var n: int = 0
	for c in CONFIGS:
		n += configs[c]["fields"].size()
	return n


# ---------------------------------------------------------------------------------------------------------
# Output: .tres text, files, hashes
# ---------------------------------------------------------------------------------------------------------

## The text of one .tres: header, script reference, every property in schema order.
func tres_text(entry: Dictionary) -> String:
	var info: Dictionary = _info(String(entry["script"]))
	var s: String = "[gd_resource type=\"Resource\" script_class=\"%s\" load_steps=2 format=3]\n\n" % entry["klass"]
	s += "[ext_resource type=\"Script\" path=\"%s/%s.gd\" id=\"1_b\"]\n\n[resource]\nscript = ExtResource(\"1_b\")\n" % [SCHEMA_DIR, entry["script"]]
	for n in info["order"]:
		var v: Variant = entry["props"][n]
		if n == "id":
			s += "id = &%s\n" % JSON.stringify(String(v))
		else:
			s += "%s = %s\n" % [n, var_to_str(v)]
	return s


## Every resource to write: {"path": relative path under its root, "root": "content" | "config", "text": ...}.
func outputs() -> Array:
	var out: Array = []
	for cfg in CONFIGS:
		var c: Dictionary = configs[cfg]
		var entry: Dictionary = {"klass": c["klass"], "script": c["script"], "props": c["props"]}
		# the config schema is generated: its property order is the field order, id / proto_id first
		out.append({"root": "config", "path": "b_%s_config.tres" % cfg, "text": _config_tres(cfg, entry)})
	var ks: Array = kinds.keys()
	ks.sort()
	for k in ks:
		for e in kinds[k]:
			out.append({"root": "content", "path": "%s/%s.tres" % [k, e["id"]], "text": tres_text(e)})
	return out


func _config_tres(cfg: String, entry: Dictionary) -> String:
	var c: Dictionary = configs[cfg]
	var s: String = "[gd_resource type=\"Resource\" script_class=\"%s\" load_steps=2 format=3]\n\n" % entry["klass"]
	s += "[ext_resource type=\"Script\" path=\"%s/%s.gd\" id=\"1_b\"]\n\n[resource]\nscript = ExtResource(\"1_b\")\n" % [SCHEMA_DIR, entry["script"]]
	s += "id = &%s\nproto_id = %s\n" % [JSON.stringify("b_%s_config" % cfg), JSON.stringify(cfg)]
	for f in c["fields"]:
		s += "%s = %s\n" % [f["name"], var_to_str(f["value"])]
	return s


## Writes everything. `scripts_dir` receives the generated config schemas. Stale files of a kind are removed.
func write_all(content_dir: String, config_dir: String, scripts_dir: String) -> void:
	for cfg in CONFIGS:
		_write(scripts_dir.path_join("b_%s_config_data.gd" % cfg), config_script_text(cfg))
	var wanted: Dictionary = {}
	for o in outputs():
		var root: String = content_dir if o["root"] == "content" else config_dir
		var full: String = root.path_join(String(o["path"]))
		wanted[full] = true
		_write(full, String(o["text"]))
	for k in kinds.keys():
		var dir: String = content_dir.path_join(k)
		for f in DirAccess.get_files_at(dir):
			if f.get_extension() == "tres" and not wanted.has(dir.path_join(f)):
				DirAccess.remove_absolute(dir.path_join(f))
	for d in DirAccess.get_directories_at(content_dir):
		if not kinds.has(d):
			errors.append("stale kind folder %s/%s (not produced by this export)" % [content_dir, d])


func _write(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var existing: FileAccess = FileAccess.open(path, FileAccess.READ) if FileAccess.file_exists(path) else null
	if existing != null:
		var same: bool = existing.get_as_text() == text
		existing.close()
		if same:
			return
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		_err("cannot write %s" % path)
		return
	f.store_string(text)
	f.close()


## Canonical JSON text (sorted keys) of one value.
static func canon(v: Variant) -> String:
	return JSON.stringify(BContent.canonical_value(v), "", true)


## Per kind: {"count": n, "hash": sha256 of "id\tcanonical props" lines in id order}, from the in-memory build.
func summary() -> Dictionary:
	var out: Dictionary = {}
	for k in kinds.keys():
		var lines: PackedStringArray = PackedStringArray()
		for e in kinds[k]:
			lines.append("%s\t%s" % [e["id"], canon(e["props"])])
		out[k] = {"count": kinds[k].size(), "hash": "\n".join(lines).sha256_text()}
	for cfg in CONFIGS:
		var lines2: PackedStringArray = PackedStringArray()
		for f in configs[cfg]["fields"]:
			lines2.append("%s\t%s\t%s" % [f["lever"], f["name"], canon(f["value"])])
		out["%s_config" % cfg] = {"count": configs[cfg]["fields"].size(), "hash": "\n".join(lines2).sha256_text()}
	return out


## Reads the written resources back (no cache) and returns the same summary shape, plus problems found.
static func summary_of_written(content_dir: String, config_dir: String) -> Dictionary:
	var out: Dictionary = {}
	for k in DirAccess.get_directories_at(content_dir):
		var ids: Array[String] = []
		for f in DirAccess.get_files_at(content_dir.path_join(k)):
			if f.get_extension() == "tres":
				ids.append(f)
		ids.sort()
		var lines: PackedStringArray = PackedStringArray()
		for f in ids:
			var res: Resource = ResourceLoader.load(content_dir.path_join(k).path_join(f), "", ResourceLoader.CACHE_MODE_IGNORE)
			if res == null or not res is BContent:
				lines.append("%s\t<unloadable>" % f)
				continue
			var props: Dictionary = res.to_canonical()
			lines.append("%s\t%s" % [props["id"], canon(props)])
		out[k] = {"count": ids.size(), "hash": "\n".join(lines).sha256_text()}
	for cfg in CONFIGS:
		var path: String = config_dir.path_join("b_%s_config.tres" % cfg)
		var res2: Resource = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE)
		var lines2: PackedStringArray = PackedStringArray()
		if res2 != null and res2 is BContent:
			var protos: Dictionary = res2.get_script().get_script_constant_map()["PROTO_IDS"]
			for fname in protos.keys():
				lines2.append("%s\t%s\t%s" % [protos[fname], fname, canon(res2.get(String(fname)))])
		out["%s_config" % cfg] = {"count": lines2.size(), "hash": "\n".join(lines2).sha256_text()}
	return out
