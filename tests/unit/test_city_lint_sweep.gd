extends GutTest
## CityLint over the 25 sweep seeds (CityLintSweep.SEEDS). REPORTS only: layout violations are the build team's to fix, so
## nothing here fails on a count. It fails only if the lint cannot run (no A2 plan, a rule missing from a result).
##
## Report runner: with the environment variable CITY_LINT_REPORT set to a file path the sweep also writes the markdown report
## there (optional CITY_LINT_BEFORE: a JSON {rule: total} from an earlier sweep, for the before/after table; the totals are
## written next to the report as <name>_totals.json). `python tools/city_lint_report.py [out] [before_json]` sets them.


func test_sweep_reports_a_summary_table() -> void:
	var by_seed := {}
	for s in CityLintSweep.SEEDS:
		var inp := CityLintFeed.inputs(s)
		assert_false(inp.is_empty(), "seed %d has an A2 layout" % s)
		var res := CityLint.run(inp)
		for rule: StringName in CityLint.RULES:
			assert_true(res.has(rule), "seed %d result holds %s" % [s, rule])
		by_seed[s] = res
	gut.p("CityLint sweep, %d seeds (rule, count per seed, total, seeds over budget):" % CityLintSweep.SEEDS.size())
	gut.p(CityLintReport.table(by_seed, CityLintSweep.SEEDS))
	gut.p("Ranked by total:")
	for row: Dictionary in CityLintReport.ranked(by_seed, CityLintSweep.SEEDS):
		gut.p("  %-26s total %6d, over budget on %2d seeds%s" % [row["rule"], row["total"], row["failing"], "  STRUCTURAL" if row["structural"] else ""])
	assert_eq(by_seed.size(), CityLintSweep.SEEDS.size(), "every seed linted")
	var out_path := OS.get_environment("CITY_LINT_REPORT")
	if out_path != "":
		_write_report(by_seed, out_path)


func _write_report(by_seed: Dictionary, out_path: String) -> void:
	var before := {}
	var bp := OS.get_environment("CITY_LINT_BEFORE")
	if bp != "" and FileAccess.file_exists(bp):
		before = JSON.parse_string(FileAccess.get_file_as_string(bp))
	var totals := {}
	for rule: StringName in CityLint.RULES:
		var t := 0
		for s in CityLintSweep.SEEDS:
			t += int((by_seed[s] as Dictionary)[rule]["count"])
		totals[String(rule)] = t
	var f := FileAccess.open(out_path, FileAccess.WRITE)
	assert_not_null(f, "report file %s opens" % out_path)
	if f == null:
		return
	var p1 := OS.get_environment("CITY_LINT_NOTES") == "p1"
	f.store_string(CityLintReport.markdown(by_seed, CityLintSweep.SEEDS, "City lint sweep, after the P1 layout rules" if p1 else "City lint sweep", before,
		CityLintReport.P1_NOTES if p1 else CityLintReport.P0_NOTES))
	f.close()
	var tj := FileAccess.open(out_path.get_basename() + "_totals.json", FileAccess.WRITE)
	if tj != null:
		tj.store_string(JSON.stringify(totals, "\t"))
		tj.close()
