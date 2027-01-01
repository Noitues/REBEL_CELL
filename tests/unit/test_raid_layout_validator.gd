extends GutTest
## Slice S6: the raid layout validator (PORT_SPEC 7.1). It accepts the 16 library layouts, rejects one counter-example
## per rule with that rule's reason, keeps the page's verdicts (`validator_errors` of every layout resource), builds the
## engine grid of any legal layout, and takes a layout cut from the real city streets (`content/city/city_A2.json`):
## it passes or is refused with a reason.

const CFG_PATH := "res://content/config/b_raid_config.tres"
const LAYOUT_DIR := "res://content/b/layout"
const CITY := "res://content/city/city_A2.json"

var cfg: BRaidConfigData = null
var library: Array[RaidLayout] = []


func before_all() -> void:
	cfg = load(CFG_PATH)
	var names: Array = Array(DirAccess.get_files_at(LAYOUT_DIR))
	names.sort()
	for f in names:
		var fn: String = String(f).trim_suffix(".remap")
		if fn.ends_with(".tres"):
			library.append(RaidLayout.from_data(load(LAYOUT_DIR.path_join(fn))))


## A small legal layout: 9 x 5, one straight street to the HQ at the east edge.
func _avenue() -> Dictionary:
	var cells: Array = []
	for x in 9:
		cells.append([x, 2])
	return {"id": "t", "W": 9, "H": 5, "hq": [8, 2], "paths": [{"cells": cells}], "sites": [[3, 2]], "noBuild": [], "spur": []}


func _rules(L: Variant) -> Array[StringName]:
	return RaidLayoutValidator.rule_ids(RaidLayoutValidator.check(L, cfg))


func _assert_rule(L: Variant, rule: StringName) -> void:
	var v: Array[Dictionary] = RaidLayoutValidator.check(L, cfg)
	var ids: Array[StringName] = RaidLayoutValidator.rule_ids(v)
	assert_true(ids.has(rule), "rule %s fires (got %s)" % [rule, str(ids)])
	for x in v:
		if x["rule"] == rule:
			assert_ne(String(x["text"]), "", "rule %s carries a reason" % rule)


func test_library_is_16_layouts_all_legal() -> void:
	assert_eq(library.size(), 16, "16 library layouts")
	for L in library:
		var e: Array[Dictionary] = RaidLayoutValidator.errors(L.to_dict(), cfg)
		assert_eq(e.size(), 0, "%s is legal: %s" % [L.id, str(e)])


func test_library_matches_the_page_verdicts() -> void:
	for f in DirAccess.get_files_at(LAYOUT_DIR):
		var fn: String = String(f).trim_suffix(".remap")
		var d: BLayoutData = load(LAYOUT_DIR.path_join(fn))
		var texts: PackedStringArray = PackedStringArray()
		for v in RaidLayoutValidator.errors(RaidLayout.from_data(d).to_dict(), cfg):
			texts.append(v["text"])
		assert_eq(texts, d.validator_errors, "%s: same verdict as the page" % d.proto_id)


func test_round_trip_keeps_the_layout() -> void:
	for L in library:
		var back: RaidLayout = RaidLayout.from_dict(L.to_dict())
		assert_eq(back.to_dict(), L.to_dict(), L.id)


func test_rule_grid_size() -> void:
	var L: Dictionary = _avenue()
	L["W"] = 2
	assert_eq(_rules(L), [&"grid_size"] as Array[StringName])
	L["W"] = 4.5
	assert_eq(_rules(L), [&"grid_size"] as Array[StringName])
	assert_eq(_rules(null), [&"grid_size"] as Array[StringName])


func test_rule_too_many_cells() -> void:
	var L: Dictionary = _avenue()
	L["H"] = cfg.layout_max_cells / 9 + 1
	_assert_rule(L, &"too_many_cells")


func test_rule_hq_outside() -> void:
	var L: Dictionary = _avenue()
	L["hq"] = [9, 2]
	assert_eq(_rules(L), [&"hq_outside"] as Array[StringName])


func test_rule_no_paths() -> void:
	var L: Dictionary = _avenue()
	L["paths"] = []
	assert_eq(_rules(L), [&"no_paths"] as Array[StringName])


func test_rule_too_many_paths() -> void:
	var L: Dictionary = _avenue()
	var p: Dictionary = (L["paths"] as Array)[0]
	L["paths"] = [p, p, p, p, p, p, p]
	_assert_rule(L, &"too_many_paths")


func test_rule_no_build_outside() -> void:
	var L: Dictionary = _avenue()
	L["noBuild"] = [[20, 0]]
	_assert_rule(L, &"no_build_outside")


func test_rule_path_short() -> void:
	var L: Dictionary = _avenue()
	(L["paths"] as Array).append({"cells": [[8, 2]]})
	_assert_rule(L, &"path_short")


func test_rule_path_leaves_grid() -> void:
	var L: Dictionary = _avenue()
	(L["paths"] as Array).append({"cells": [[0, -1], [0, 0]]})
	_assert_rule(L, &"path_leaves_grid")


func test_rule_path_step_diagonal() -> void:
	var L: Dictionary = _avenue()
	L["paths"] = [{"cells": [[0, 1], [1, 1], [2, 2], [3, 2], [4, 2], [5, 2], [6, 2], [7, 2], [8, 2]]}]
	_assert_rule(L, &"path_step")
	assert_true(String(RaidLayoutValidator.check(L, cfg)[0]["text"]).contains("diagonally"))


func test_rule_path_loop() -> void:
	var L: Dictionary = _avenue()
	L["paths"] = [{"cells": [[0, 2], [1, 2], [2, 2], [2, 1], [1, 1], [1, 2], [2, 2], [3, 2], [4, 2], [5, 2], [6, 2], [7, 2], [8, 2]]}]
	_assert_rule(L, &"path_loop")


func test_rule_path_end_not_hq() -> void:
	var L: Dictionary = _avenue()
	((L["paths"] as Array)[0]["cells"] as Array).pop_back()
	_assert_rule(L, &"path_end_not_hq")


func test_rule_path_through_hq() -> void:
	var L: Dictionary = _avenue()
	L["hq"] = [7, 2]
	_assert_rule(L, &"path_through_hq")


func test_rule_entry_in_camp() -> void:
	var L: Dictionary = _avenue()
	L["paths"] = [{"cells": [[7, 0], [8, 0], [8, 1], [8, 2]]}]
	_assert_rule(L, &"entry_in_camp")


func test_rule_same_path() -> void:
	var L: Dictionary = _avenue()
	var p: Dictionary = (L["paths"] as Array)[0]
	L["paths"] = [p, p.duplicate(true)]
	_assert_rule(L, &"same_path")


func test_rule_entry_on_other_path() -> void:
	var L: Dictionary = _avenue()
	(L["paths"] as Array).append({"cells": [[3, 2], [3, 3], [4, 3], [5, 3], [6, 3], [7, 3], [8, 3], [8, 2]]})
	_assert_rule(L, &"entry_on_other_path")


func test_rule_road_and_no_build() -> void:
	var L: Dictionary = _avenue()
	L["noBuild"] = [[4, 2]]
	_assert_rule(L, &"road_and_no_build")


func test_rule_site_outside() -> void:
	var L: Dictionary = _avenue()
	L["sites"] = [[30, 30]]
	_assert_rule(L, &"site_outside")


func test_rule_site_off_road() -> void:
	var L: Dictionary = _avenue()
	L["sites"] = [[3, 0]]
	_assert_rule(L, &"site_off_road")


func test_rule_site_is_hq() -> void:
	var L: Dictionary = _avenue()
	L["sites"] = [[8, 2]]
	_assert_rule(L, &"site_is_hq")


func test_rule_site_is_entry() -> void:
	var L: Dictionary = _avenue()
	L["sites"] = [[0, 2]]
	_assert_rule(L, &"site_is_entry")


func test_rule_site_twice() -> void:
	var L: Dictionary = _avenue()
	L["sites"] = [[3, 2], [3, 2]]
	_assert_rule(L, &"site_twice")


func test_rule_no_operative_cell() -> void:
	var L: Dictionary = _avenue()
	var nb: Array = []
	for x in 9:
		for y in [1, 3]:
			nb.append([x, y])
	L["noBuild"] = nb
	_assert_rule(L, &"no_operative_cell")


func test_warning_no_crossing_does_not_refuse() -> void:
	var lp: RaidLayout = null
	for L in library:
		if L.id == "parallel":
			lp = L
	assert_not_null(lp)
	assert_true(_rules(lp.to_dict()).has(&"warning_no_crossing"), "parallel streets never cross")
	assert_true(RaidLayoutValidator.is_legal(lp.to_dict(), cfg), "a warning does not refuse")


func test_every_rule_has_a_counter_example() -> void:
	# The rule ids this file covers: a new rule in the validator needs a counter-example test here.
	var covered: Array[StringName] = [&"grid_size", &"too_many_cells", &"hq_outside", &"no_paths", &"too_many_paths",
		&"no_build_outside", &"path_short", &"path_leaves_grid", &"path_step", &"path_loop", &"path_end_not_hq",
		&"path_through_hq", &"entry_in_camp", &"same_path", &"entry_on_other_path", &"road_and_no_build", &"site_outside",
		&"site_off_road", &"site_is_hq", &"site_is_entry", &"site_twice", &"no_operative_cell", &"warning_no_crossing"]
	var src: String = FileAccess.get_file_as_string("res://scripts/core/raid_layout_validator.gd")
	var rx := RegEx.new()
	rx.compile("_add\\(out, &\"([a-z_]+)\"")
	for m in rx.search_all(src):
		assert_true(covered.has(StringName(m.get_string(1))), "rule %s has a counter-example" % m.get_string(1))


func test_grid_of_every_library_layout() -> void:
	for L in library:
		var g: RaidGrid = RaidGrid.build(L, [], false, cfg.spot_beside)
		assert_eq(g.np, L.paths.size(), L.id)
		assert_true(g.cells[g.hq].hq, L.id)
		for p in g.paths:
			assert_eq(p.cells[p.n], g.hq, "%s: every path ends at the HQ" % L.id)
		assert_gt(g.spot_cells.size(), 0, "%s: operatives have cells" % L.id)
		for c in g.spot_cells:
			assert_false(g.cells[c].road or g.cells[c].water, "%s: a spot is never road or water" % L.id)


func test_real_city_cut_passes_or_says_why() -> void:
	var a2: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CITY))
	var roads: Array = a2["roads"]
	# The Old City: a 11 x 9 window of 120 m cells on the map center, the HQ at the center.
	var L: Dictionary = RaidCityCut.cut(roads, Vector2.ZERO, 120.0, 11, 9, Vector2.ZERO, 3, 3, "old_city")
	var v: Array[Dictionary] = RaidLayoutValidator.check(L, cfg)
	var errs: Array[Dictionary] = RaidLayoutValidator.errors(L, cfg)
	gut.p("city cut old_city: %d paths, verdict %s" % [(L["paths"] as Array).size(), "legal" if errs.is_empty() else str(errs)])
	for x in v:
		assert_ne(String(x["text"]), "", "every violation says why")
	if errs.is_empty():
		var g: RaidGrid = RaidGrid.build(RaidLayout.from_dict(L), [], false, cfg.spot_beside)
		assert_eq(g.np, (L["paths"] as Array).size())
	assert_eq(RaidCityCut.cut(roads, Vector2.ZERO, 120.0, 11, 9, Vector2.ZERO, 3, 3, "old_city"), L, "the cut is deterministic")
	# Verdict of record (2026-11-15): the plain cut is refused, because one entry street lies on another path's way.
	assert_eq(RaidLayoutValidator.rule_ids(errs), [&"entry_on_other_path"] as Array[StringName], "plain cut: refused, with its reason")
	# The cut that skips such entries is legal, and the engine grid builds on it.
	var L2: Dictionary = RaidCityCut.cut(roads, Vector2.ZERO, 120.0, 11, 9, Vector2.ZERO, 3, 3, "old_city_b", true)
	var e2: Array[Dictionary] = RaidLayoutValidator.errors(L2, cfg)
	gut.p("city cut old_city_b: %d paths, verdict %s" % [(L2["paths"] as Array).size(), "legal" if e2.is_empty() else str(e2)])
	assert_eq(e2.size(), 0, "the shared-entry-free cut is legal")
	var g2: RaidGrid = RaidGrid.build(RaidLayout.from_dict(L2), [], false, cfg.spot_beside)
	assert_gt(g2.spot_cells.size(), 0, "operatives have cells on the city cut")
