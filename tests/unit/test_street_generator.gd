extends GutTest
## Slice S5 rules: StreetGenerator equals the page's streetGen bit for bit on the generator golden
## (tests/fixtures/b_street/street_gen.json, written by tools/proto_web/export/street_fixture.js from the page:
## 24 seeds x every site tier x street / heat / reclaim / HQ / HQ with PLANS), on the export's own samples, and on
## every street the three campaign goldens generate (their snapshots); the boss wheel id exists in the data.

const GEN := "res://tests/fixtures/b_street/street_gen.json"
const CAMPAIGNS: Array[String] = ["res://tests/fixtures/b_street/streets_seed2.json", "res://tests/fixtures/b_street/streets_seed3.json",
	"res://tests/fixtures/b_street/streets_seed4.json"]

var C: TakeoverContent = null


func before_all() -> void:
	C = TakeoverContent.shared()


static func read_json(p: String) -> Variant:
	var f := FileAccess.open(p, FileAccess.READ)
	assert(f != null, "missing fixture " + p)
	return JSON.parse_string(f.get_as_text())


func test_generator_golden_matches_every_row() -> void:
	var rows: Array = (read_json(GEN) as Dictionary)["rows"]
	var bad: int = 0
	var kinds: Dictionary = {}
	for row in rows:
		var o: Dictionary = row["opt"]
		var opt: Dictionary = StreetGenerator.options(int(o["depth"]), bool(o["boss"]), PackedStringArray(), bool(o["no_elite"]), int(o["elite_pct"]))
		var got: Dictionary = StreetGenerator.generate(int(row["seed"]), int(row["st"]), opt, C).street_digest()
		var d: String = _diff(got, row["street"])
		if d != "":
			bad += 1
			if bad <= 3:
				fail_test("%s seed %d st %d: %s" % [row["kind"], int(row["seed"]), int(row["st"]), d])
		kinds[row["kind"]] = true
	assert_eq(bad, 0, "generator rows that differ (of %d)" % rows.size())
	assert_eq(kinds.size(), 5, "street / heat / reclaim / hq / hq_plans")
	assert_gt(rows.size(), 250)


func test_campaign_streets_generate_from_the_run_seed() -> void:
	var n: int = 0
	for p in CAMPAIGNS:
		var fx: Dictionary = read_json(p)
		for sx in fx["streets"]:
			var snap: Dictionary = sx["start"]
			if String(sx["move"]) == "continue":
				continue
			var dd: Dictionary = snap["district"]
			var seed: int = StreetGenerator.run_seed(int(snap["seed"]), int(dd["seed"]), int(dd["street_no"]), C)
			var got: Dictionary = StreetGenerator.generate(seed, int(dd["st"]), StreetSession.gen_options(snap, C), C).street_digest()
			assert_eq(_diff(got, snap["street"]), "", "%s street at move %d" % [p.get_file(), int(sx["at"])])
			n += 1
	assert_gt(n, 35, "campaign streets checked")


func test_boss_wheel_exists_in_the_data() -> void:
	assert_true(C.wheels.has(StreetNodeState.T_BOSS), "the boss node's wheel id is a wheel")
	assert_false(C.street_rules.asset_keys.is_empty())


static func _diff(got: Variant, want: Variant, path: String = "") -> String:
	if want is Dictionary:
		if not got is Dictionary:
			return "%s: not an object" % path
		var ks: Array = (want as Dictionary).keys()
		ks.sort()
		for k in ks:
			if not (got as Dictionary).has(k):
				return "%s.%s missing" % [path, k]
			var d: String = _diff(got[k], want[k], "%s.%s" % [path, k])
			if d != "":
				return d
		return ""
	if want is Array:
		if not got is Array or (got as Array).size() != (want as Array).size():
			return "%s: %s vs %s" % [path, str(got), str(want)]
		for i in (want as Array).size():
			var d2: String = _diff(got[i], want[i], "%s[%d]" % [path, i])
			if d2 != "":
				return d2
		return ""
	if want == null:
		return "" if got == null else "%s: %s vs null" % [path, str(got)]
	if want is float or want is int:
		if not (got is float or got is int) or float(got) != float(want):
			return "%s: %s vs %s" % [path, str(got), str(want)]
		return ""
	if want is bool:
		return "" if got is bool and got == want else "%s: %s vs %s" % [path, str(got), str(want)]
	return "" if str(got) == str(want) else "%s: %s vs %s" % [path, str(got), str(want)]
