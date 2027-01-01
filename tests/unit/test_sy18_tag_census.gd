extends GutTest
## SY18 (prototype TS-A tag schema, data only): the imported tag fields equal the export's own census (tag_check: 445 tagged rows, 468
## hooked ops rows, export_info tags.hook_rows / tags.hook_null_rows), so a later drop of the export cannot lose a field silently.
## Also: every shipped row sits inside the closed vocabulary (TagVocab), the enemy rows hold the defaults the export leaves out, and
## the port-owned tag_colors of the wheel config survive a re-import.

const CONTENT := "res://content"
## tag_check.js (tools/proto_web/export): "ok (457 tagged rows, 480 rows with ops, 480 hooked)".
const TAGGED_ROWS := 476  # RED1: +9 fw_only implants (FWB34: ballast, bloodbank, lastline, leech, quickchange, reclaim, remote, spareparts, stray); SY36: +2 FORM (card, junk); SY35: +1 TRIAGE
const HOOKED_ROWS := 484  # SY36: +1 FORM card; SY35: +1 TRIAGE
## Folders of content/b whose rows count as tagged (they carry an object_type), besides the wheel talents and doctrines.
const OBJECT_KINDS: Array[String] = ["card", "junk", "unique", "implant", "weapon", "mod", "device", "trait", "trait_synergy", "chain",
	"talent", "class", "relic"]

var _rows: Dictionary = {}


func before_all() -> void:
	for k in OBJECT_KINDS + ["status", "raid_counter", "protocol", "plan_step", "device_link", "unit", "doctrine", "role", "enemy"]:
		_rows[k] = _load_dir("%s/b/%s" % [CONTENT, k])
	_rows["talent_wheel"] = _load_dir("%s/talent_wheel" % CONTENT)
	_rows["cell_doctrine"] = _load_dir("%s/cell_doctrine" % CONTENT)


func _load_dir(dir: String) -> Array:
	var out: Array = []
	var files: Array[String] = []
	for f in DirAccess.get_files_at(dir):
		if f.get_extension() == "tres":
			files.append(f)
	files.sort()
	for f in files:
		out.append(ResourceLoader.load(dir.path_join(f), "", ResourceLoader.CACHE_MODE_IGNORE))
	return out


func _export_counts() -> Dictionary:
	var j: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://tools/proto_web/export/data/export_info.json"))
	return (j as Dictionary)["counts"]


func test_tagged_rows_equal_the_export_census() -> void:
	var n: int = 0
	for k in OBJECT_KINDS + ["talent_wheel", "cell_doctrine"]:
		for r in _rows[k]:
			assert_ne(String(r.object_type), "", "%s carries an object type" % r.id)
			n += 1
	var raid_rules: BRaidRulesData = load("%s/b/raid_rules/b_raid_rules.tres" % CONTENT)
	for a in raid_rules.site_asset_rows:
		assert_eq(String(a["object_type"]), "SITE_ASSET")
		n += 1
	n += _rows["status"].size() + _rows["raid_counter"].size()  # tagged by state_id / answered_by_*, no object type
	assert_eq(n, TAGGED_ROWS, "467 tagged rows (tag_check.js; SY33: +2 weapons POD / ORBIT; SY29: +5 doctrines; SY24: +8 weapons; SY23: +4 units)")
	# SY19 (A2): every status has a state word and a state holder (the 12 null state_ids are mapped).
	var v: BTagVocabData = TagVocab.vocab()
	var holders: Dictionary = {}
	var statuses_json: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/proto_web/export/data/statuses.json"))
	for s in statuses_json["statuses"]:
		holders[String(s["id"])] = s
	for r in _rows["status"]:
		var st: BStatusData = r
		assert_ne(st.state_id, "", "%s has a state_id (A2 maps all 25)" % st.id)
		assert_true(v.words("state_id").has(st.state_id), "%s state_id %s in the vocabulary" % [st.id, st.state_id])
		assert_true(v.words("holder").has(st.state_holder), "%s state_holder '%s' in the holder axis" % [st.id, st.state_holder])
		var src: Dictionary = holders[st.proto_id]
		assert_eq(st.state_holder, String(src["state_holder"]), "%s state_holder equals the export" % st.id)
		assert_eq(st.holder, String(src["holder"]), "%s keeps the old holder the port reads" % st.id)
	assert_eq(_rows["status"].size(), 25)
	var src: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/proto_web/export/data/raid_counter.json"))
	for i in _rows["raid_counter"].size():
		var c: BRaidCounterData = _rows["raid_counter"][i]
		var want: Dictionary = {}
		for row in src["counters"]:
			if String(row["unit"]) == c.unit:
				want = row
		assert_eq(Array(c.answered_by_family), want["answered_by_family"], "%s answered_by_family" % c.unit)
		assert_eq(Array(c.answered_by_damage_type), want["answered_by_damage_type"], "%s answered_by_damage_type" % c.unit)
		assert_eq(Array(c.answered_by_damage_tag), want["answered_by_damage_tag"], "%s answered_by_damage_tag" % c.unit)


func test_hooked_rows_equal_the_export_census() -> void:
	var hooked: int = 0
	var null_rows: int = 0
	for k in _rows.keys():
		if k in ["raid_counter", "enemy", "relic", "cell_doctrine", "class"]:
			continue
		for r in _rows[k]:
			if (r as BTaggedData).tag_hook.is_empty():
				null_rows += 1
			else:
				hooked += 1
	var raid_rules: BRaidRulesData = load("%s/b/raid_rules/b_raid_rules.tres" % CONTENT)
	hooked += raid_rules.emplacement_hooks.size()
	assert_eq(hooked, HOOKED_ROWS, "484 hooked rows (tag_check.js; SY33: +2 weapons; SY24: +8 weapons; SY23: +4 units)")
	var counts: Dictionary = _export_counts()
	assert_eq(hooked, int(counts["tags.hook_rows"]), "export_info tags.hook_rows")
	assert_eq(null_rows, int(counts["tags.hook_null_rows"]), "export_info tags.hook_null_rows")


func test_every_shipped_row_is_inside_the_closed_vocabulary() -> void:
	TagVocab.reset()
	var v: BTagVocabData = TagVocab.vocab()
	assert_not_null(v, "the vocabulary resource ships")
	assert_eq(v.validate().size(), 0, "the vocabulary validates")
	var problems: PackedStringArray = TagVocab.check_all()
	assert_eq(problems.size(), 0, "no unknown tag on any row: %s" % "; ".join(problems.slice(0, 5)))
	assert_eq(v.families.size(), int(_export_counts()["tags.json"]), "13 family entries (12 + colorless)")
	assert_eq(v.triggers.size() + v.filters.size() + v.scalers.size() + v.verbs.size(), int(_export_counts()["hooks.json"]), "76 hook words")


func test_sy19_the_v1_1_vocabulary_is_imported() -> void:
	TagVocab.reset()
	var v: BTagVocabData = TagVocab.vocab()
	var h: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/proto_web/export/data/hooks.json"))
	assert_eq(v.hook_ids("verbs").size(), 17, "17 verbs (A2: + CLEAR PREVENT MOVE_CARD CAPTURE ADVANCE)")
	assert_eq(v.hook_ids("triggers").size(), (h["triggers"] as Array).size(), "every trigger of hooks.json is imported")
	assert_eq(v.triggers.size() + v.filters.size() + v.scalers.size() + v.verbs.size(), 85, "85 hook words (export_info hooks.json)")
	for verb in ["CLEAR", "PREVENT", "CAPTURE", "MOVE_CARD", "ADVANCE"]:
		assert_true(v.hook_ids("verbs").has(verb), verb)
	for trig in ["ON_ENEMY_ACTS", "ON_TICK", "ON_RAID_END", "ON_FIGHT_END"]:
		assert_true(v.hook_ids("triggers").has(trig), trig)
	assert_eq(v.counts.size(), (h["counts"] as Array).size(), "the counts list is imported whole")
	var ids: Array = v.counts.map(func(c: Dictionary) -> String: return String(c["id"]))
	for want in ["kills", "shots", "armed_traps", "charges", "LEFT"]:
		assert_true(ids.has(want), "count %s" % want)
	for st in ["EMPOWERED", "HASTED", "DRAINED", "RESISTANT"]:
		assert_true(v.words("state_id").has(st), st)
	assert_eq(v.words("state_id").size(), 26, "26 state words")
	assert_eq(v.words("holder"), ["YOU", "YOURS", "CORP", "UNIT", "THEIRS"])
	assert_true((v.legacy_map["trigger_approx"] as Dictionary).is_empty() and (v.legacy_map["op_no_word"] as Dictionary).is_empty(), "no legacy approximation left")
	assert_eq(v.template_sha, "d1e51e68c", "template v1.1 sha")


func test_an_unknown_tag_is_refused() -> void:
	var v: BTagVocabData = TagVocab.vocab()
	var r: BCardData = _rows["card"][0]
	var props: Dictionary = r.to_canonical()
	assert_eq(TagVocab.check_row(v, "x", props).size(), 0, "a shipped card passes")
	props["family"] = ["NOSUCH"]
	assert_eq(TagVocab.check_row(v, "x", props).size(), 1, "an unknown family is an error")
	props = r.to_canonical()
	props["tag_hook"] = {"trigger": "ON_NOSUCH", "filters": [], "verb": "DAMAGE", "scaler": null}
	assert_eq(TagVocab.check_row(v, "x", props).size(), 1, "an unknown hook trigger is an error")


func test_enemy_rows_take_the_behavior_defaults() -> void:
	var v: BTagVocabData = TagVocab.vocab()
	assert_eq(_rows["enemy"].size(), 14, "14 raid units (SY23: +A, Z, K, N)")
	var pairs: Dictionary = v.axes["enemy_behavior"]
	var fresh := BEnemyData.new()
	for pair in pairs.keys():
		assert_eq(String(fresh.get(pair)), String(pairs[pair][0]), "the schema default of %s is the first value of the pair" % pair)
	var by_proto: Dictionary = {}
	for r in _rows["enemy"]:
		by_proto[(r as BEnemyData).proto_id] = r
	var emp: BEnemyData = by_proto["E"]
	assert_eq([emp.body, emp.layer, emp.reach, emp.focus, emp.hp], ["ROBOT", "FLYING", "RANGED", "OPERATIVES", 8], "the EMP drone")
	assert_eq([emp.speed, emp.approach, emp.entry, emp.group], ["NORMAL", "DIRECT", "FRONT", "SOLO"], "the defaults the export leaves out")


func test_the_port_owned_tag_colors_survive_the_import() -> void:
	var cfg: BTalentWheelConfigData = load("res://content/config/b_talent_wheel_config.tres")
	assert_eq(cfg.tag_colors.size(), cfg.tags.size(), "every wheel tag keeps its sticker color")
	assert_true(cfg.tag_colors.has("BOMBARD"))
