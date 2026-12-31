extends GutTest
## CityLint (CITY_GEN_EVAL layer 1): every check on a tiny hand-built grid (a known offender is caught, a clean grid
## passes), plus determinism on a real seed. The 25-seed sweep, which only reports: test_city_lint_sweep.gd.
##
## Grid legend (one char per lot, '.' ground): '#' street, '+' plaza, '~' sea, 'r' river, 'P' park lot, 'p' street in a
## park, 'o' bare, 'B' building (10 BU), '1'-'9' building of that many x10 BU.

const ORIGIN := Vector2i(0, 0)


func _grid(rows: Array[String], extra: Dictionary = {}) -> Dictionary:
	var h := rows.size()
	var w := rows[0].length()
	var kind := PackedByteArray()
	var water := PackedByteArray()
	var park := PackedByteArray()
	var ones := PackedByteArray()
	for a: PackedByteArray in [kind, water, park, ones]:
		a.resize(w * h)
	ones.fill(1)
	var cells: Array = []
	for j in h:
		for i in w:
			var k := j * w + i
			var ch := rows[j][i]
			match ch:
				"#": kind[k] = CityLint.K_STREET
				"+": kind[k] = CityLint.K_PLAZA
				"~":
					kind[k] = CityLint.K_WATER
					water[k] = 1
				"r":
					kind[k] = CityLint.K_WATER
					water[k] = 2
				"P":
					kind[k] = CityLint.K_PARK
					park[k] = 1
				"p":
					kind[k] = CityLint.K_STREET
					park[k] = 1
				"o": kind[k] = CityLint.K_BARE
				_:
					if ch == "B" or (ch >= "1" and ch <= "9"):
						kind[k] = CityLint.K_BUILDING
						var hh := 10.0 if ch == "B" else float(int(ch)) * 10.0
						cells.append({"cell": Rect2i(i, j, 1, 1), "h": hh})
	var inp := {"rect": Rect2i(0, 0, w, h), "kind": kind, "water": water, "park": park, "dense": ones, "in_ring": ones, "cells": cells}
	for key: String in extra:
		inp[key] = extra[key]
	return inp


func _count(inp: Dictionary, rule: StringName) -> int:
	return CityLint.run(inp)[rule]["count"]


func test_street_touching_sea() -> void:
	assert_eq(_count(_grid(["~~~", "###", "..."] as Array[String]), &"street_touches_sea"), 3, "a street beside the sea is caught")
	assert_eq(_count(_grid(["~~~", "...", "###"] as Array[String]), &"street_touches_sea"), 0, "a street one lot inland passes")
	assert_eq(_count(_grid(["~~~", "###", "..."] as Array[String], {"bridge_lots": {Vector2i(0, 1): true, Vector2i(1, 1): true, Vector2i(2, 1): true}}),
		&"street_touches_sea"), 0, "a declared bridge lot is exempt")
	assert_eq(_count(_grid(["rrr", "###", "..."] as Array[String]), &"street_touches_sea"), 0, "rivers are bridged by design")


func test_street_inside_park() -> void:
	var bad := _grid(["PPP", "PpP", "PPP"] as Array[String])
	assert_eq(_count(bad, &"street_in_park"), 1, "a street in the middle of a park is caught")
	var edge := _grid(["...", "ppp", "..."] as Array[String])
	assert_eq(_count(edge, &"street_in_park"), 0, "a street on a park's boundary is not inside it")
	assert_eq(_count(_grid(["PPP", "PPP"] as Array[String]), &"street_in_park"), 0, "a clean park passes")


func test_dead_ends() -> void:
	assert_eq(_count(_grid([".#.", ".#.", ".#."] as Array[String]), &"dead_end"), 0, "a street that leaves the grid at both ends has no dead end")
	assert_eq(_count(_grid(["...", ".#.", "..."] as Array[String]), &"dead_end"), 1, "a lone street lot is a dead end")
	assert_eq(_count(_grid(["...", ".##", "..."] as Array[String]), &"dead_end"), 1, "a stub: the end with one neighbour (the other leaves the grid)")
	assert_eq(_count(_grid([".....", ".###.", "....."] as Array[String]), &"dead_end"), 2, "both ends of a closed street run")
	assert_eq(_count(_grid([".....", ".##+.", "....."] as Array[String]), &"dead_end"), 1, "a plaza ends a street without a dead end")


func test_connected_components() -> void:
	assert_eq(_count(_grid([".....", ".##..", ".....", ".##..", "....."] as Array[String]), &"street_components"), 1, "two separate streets: one stray component")
	assert_eq(_count(_grid([".###.", ".#.#.", ".###."] as Array[String]), &"street_components"), 0, "one connected network")
	assert_eq(CityLint.run(_grid(["##.#"] as Array[String]))[&"street_components"]["info"]["components"], 2, "components counted")
	assert_eq(_count(_grid(["###", "...", "###"] as Array[String]), &"street_components"), 0, "islands that reach the grid edge go on beyond it")
	var isl := _grid([".....", ".##..", ".....", ".##..", "....."] as Array[String], {"bridge_lots": {Vector2i(1, 3): true}})
	assert_eq(_count(isl, &"street_components"), 0, "an island with a declared bridge passes")


func test_flagged_ends_are_declared() -> void:
	var rows: Array[String] = ["~~~", "###", "..."]
	assert_eq(_count(_grid(rows, {"flagged": {Vector2i(0, 1): "quay", Vector2i(1, 1): "quay", Vector2i(2, 1): "quay"}}), &"street_touches_sea"), 0, "flagged quay lots may touch the sea")
	assert_eq(_count(_grid(["...", ".#.", "..."] as Array[String], {"flagged": {Vector2i(1, 1): "cul_de_sac"}}), &"dead_end"), 0, "a flagged cul-de-sac is no dead end")
	assert_eq(_count(_grid(["PPP", "PpP", "PPP"] as Array[String], {"road": PackedByteArray([0, 0, 0, 0, 1, 0, 0, 0, 0])}), &"street_in_park"), 0, "an A2 road may cross a park by the plan")


func test_site_needs_a_street() -> void:
	var sites := {"sites": {Vector2i(1, 1): true}}
	assert_eq(_count(_grid(["...", ".B.", "..."] as Array[String], sites), &"site_without_street"), 1, "a Site with no street beside it")
	assert_eq(_count(_grid(["...", ".B#", "..."] as Array[String], sites), &"site_without_street"), 0, "a street beside it passes")
	assert_eq(_count(_grid(["...", ".B.", "..."] as Array[String], {"sites": {Vector2i(1, 1): true}, "site_exempt": {Vector2i(1, 1): true}}), &"site_without_street"), 0, "the Solace lawn Site is exempt")


func test_corridor_clears_buildings() -> void:
	var line := {"corridors": [{"class": &"rail", "id": &"r", "points": PackedVector2Array([Vector2(0, 1.5), Vector2(5, 1.5)])}]}
	var g := _grid(["BBBBB", "BBBBB", "BBBBB", "BBBBB"] as Array[String], line)
	# The line crosses row 1 (y 1..2) and, with 0.25 lot clearance, no lot of row 0 or 2 (y distance 0.5).
	assert_eq(_count(g, &"corridor_rail"), 5, "the five buildings under the rail line are caught")
	var clear := _grid(["BBBBB", ".....", "BBBBB", "BBBBB"] as Array[String], line)
	assert_eq(_count(clear, &"corridor_rail"), 0, "a cleared corridor passes")
	var near := _grid(["BBBBB", ".....", "BBBBB"] as Array[String], {"corridors": [{"class": &"rail", "id": &"r",
		"points": PackedVector2Array([Vector2(0, 1.9), Vector2(5, 1.9)])}]})
	assert_eq(_count(near, &"corridor_rail"), 5, "buildings in the next row within the clearance are caught")
	assert_eq(_count(g, &"corridor_highway"), 0, "other classes are independent")


func test_corridor_reads_footprints_when_the_cells_carry_them() -> void:
	# COV4: a cell with `bases` is measured by its ground footprint, not its lot square: with the line 0.1 lot above row 2, the lot
	# squares are all inside the 0.25 lot clearance, but only the footprints that reach up to the line are caught
	var line := {"corridors": [{"class": &"rail", "id": &"r", "points": PackedVector2Array([Vector2(0, 1.9), Vector2(5, 1.9)])}]}
	var inp := _grid([".....", ".....", "BBBBB"] as Array[String], line)
	assert_eq(_count(inp, &"corridor_rail"), 5, "by lot square all five are caught")
	var cells: Array = []
	for i in 5:
		var inset := 0.4 if i < 3 else 0.0
		var base := PackedVector2Array([Vector2(i + 0.1, 2.0 + inset), Vector2(i + 0.9, 2.0 + inset), Vector2(i + 0.9, 3.0), Vector2(i + 0.1, 3.0)])
		cells.append({"cell": Rect2i(i, 2, 1, 1), "h": 10.0, "bases": [base] as Array[PackedVector2Array]})
	inp["cells"] = cells
	assert_eq(_count(inp, &"corridor_rail"), 2, "by footprint only the two within the clearance are caught")


func test_ramp_and_interchange_ends() -> void:
	var g := _grid(["###", "BP~", "..."] as Array[String], {"ramps": [
		{"id": &"a", "src": "t", "a": Vector2(0.5, 0.5), "b": Vector2(0.5, 1.5)},
		{"id": &"b", "src": "t", "a": Vector2(1.5, 1.5), "b": Vector2(2.5, 1.5)},
		{"id": &"c", "src": "t", "a": Vector2(0.5, 2.5), "b": Vector2(1.5, 0.5)}],
		"interchanges": [{"id": &"x", "at": Vector2(1.5, 1.5)}, {"id": &"y", "at": Vector2(1.5, 0.5)}]})
	var res := CityLint.run(g)
	assert_eq(res[&"ramp_end_off_land"]["count"], 3, "a building, a park and a sea end are caught; road and ground ends pass")
	assert_eq(res[&"interchange_off_land"]["count"], 1, "an interchange on a park is caught, one on a street passes")


func test_park_with_streets_on_both_sides() -> void:
	assert_eq(_count(_grid(["#P#"] as Array[String]), &"park_street_both_sides"), 1, "a park lot flanked W and E")
	assert_eq(_count(_grid(["#P.", ".P.", ".P."] as Array[String]), &"park_street_both_sides"), 0, "a street on one side only passes")
	assert_eq(_count(_grid([".#.", ".P.", ".#."] as Array[String]), &"park_street_both_sides"), 1, "flanked N and S")


func test_bare_in_dense_zone() -> void:
	var dense := _grid(["BoB", "BBB"] as Array[String])
	assert_eq(_count(dense, &"bare_in_dense"), 1, "a bare lot in the dense zone")
	var sprawl := _grid(["BoB", "BBB"] as Array[String], {"dense": PackedByteArray([0, 0, 0, 0, 0, 0])})
	assert_eq(_count(sprawl, &"bare_in_dense"), 0, "a bare lot outside the dense zone passes")


func test_singleton_buildings() -> void:
	var g := _grid(["B......", ".......", ".......", ".......", "...BB.."] as Array[String])
	assert_eq(_count(g, &"singleton_building"), 1, "the lone building is caught, the pair is not")
	assert_eq(_count(_grid(["BB", "BB"] as Array[String]), &"singleton_building"), 0, "a cluster passes")


func test_height_cliffs() -> void:
	assert_eq(_count(_grid(["1B9"] as Array[String]), &"height_cliff"), 1, "10 BU beside 90 BU (x9, 80 BU) is a cliff; the 10 vs 10 step is not")
	assert_eq(_count(_grid(["999"] as Array[String]), &"height_cliff"), 0, "level roofs pass")
	assert_eq(_count(_grid(["12"] as Array[String]), &"height_cliff"), 0, "a x2 step passes")
	assert_eq(_count(_grid(["B4"] as Array[String]), &"height_cliff"), 1, "a x4 step of 30 BU is over both thresholds")


func test_low_rise_share_band() -> void:
	var rows: Array[String] = []
	var s := ""
	for i in 40:
		s += "9"
	rows.append(s)
	var res := CityLint.run(_grid(rows))
	assert_eq(res[&"low_rise_share"]["info"]["share"], 0.0, "a flat tower field has no low-rise breaks")
	assert_eq(res[&"low_rise_share"]["count"], 1, "share 0 is under the 3% band")
	var mixed: Array[String] = ["99999999999999999999999999999991"]
	var m2 := CityLint.run(_grid(mixed))
	assert_almost_eq(float(m2[&"low_rise_share"]["info"]["share"]), 1.0 / 32.0, 0.0001, "one break in 32 is 3.1%")
	assert_eq(m2[&"low_rise_share"]["count"], 0, "inside the band")


func test_no_frontage() -> void:
	assert_eq(_count(_grid(["B.", ".."] as Array[String]), &"no_frontage"), 1, "a building with no street neighbour")
	assert_eq(_count(_grid(["B#"] as Array[String]), &"no_frontage"), 0, "a building next to a street passes")
	assert_eq(_count(_grid(["B+"] as Array[String]), &"no_frontage"), 0, "a plaza counts as frontage")


func test_site_on_road_or_park() -> void:
	var g := _grid(["#P.", "..."] as Array[String], {"sites": {Vector2i(0, 0): true, Vector2i(1, 0): true, Vector2i(2, 0): true, Vector2i(0, 1): true},
		"road": PackedByteArray([0, 0, 0, 1, 0, 0])})
	var res := CityLint.run(g)
	assert_eq(res[&"site_on_road_or_park"]["count"], 2, "an A2 park Site and an A2 road Site are caught; the local street Site and the plain ground Site pass")
	assert_eq(res[&"site_on_road_or_park"]["info"]["on_local_street"], 1, "the local street Site is counted, not an offender")
	var lawn := _grid(["PP"] as Array[String], {"sites": {Vector2i(0, 0): true}, "site_exempt": {Vector2i(0, 0): true}})
	assert_eq(_count(lawn, &"site_on_road_or_park"), 0, "the Solace lawn Site is exempt")


func test_view_skip_lists() -> void:
	var g := _grid(["BBB"] as Array[String], {"skip_lots": {"wall_skip": [Vector2i(0, 0), Vector2i(1, 0)], "pocket_lots": [Vector2i(2, 0)]}})
	var res := CityLint.run(g)
	assert_eq(res[&"view_skip_lists"]["count"], 3, "every skipped lot counts")
	assert_eq(res[&"view_skip_lists"]["info"]["sizes"]["wall_skip"], 2, "sizes per list")
	assert_eq(_count(_grid(["BBB"] as Array[String]), &"view_skip_lists"), 0, "no skip list: clean")


func test_clean_grid_passes_every_rule() -> void:
	var g := _grid(["~~~~~~~", "ooooooo", "#######", "#BBBBB#", "#BBBBB#", "#######"] as Array[String], {"dense": PackedByteArray()})
	var res := CityLint.run(g)
	for rule: StringName in CityLint.RULES:
		if rule == &"low_rise_share":
			continue
		assert_true(res[rule]["ok"], "%s passes on a clean grid (count %d)" % [rule, res[rule]["count"]])


func test_run_is_deterministic_on_a_real_seed() -> void:
	var a := CityLint.run(CityLintFeed.inputs(1, false))
	var b := CityLint.run(CityLintFeed.inputs(1, false))
	assert_eq(JSON.stringify(_plain(a)), JSON.stringify(_plain(b)), "same seed, same lint result")
	for rule: StringName in CityLint.RULES:
		assert_true(a.has(rule), "result holds %s" % rule)


func test_feed_kind_codes_match_the_builder() -> void:
	assert_eq(CityLint.K_STREET, CityA2Builder.K_STREET)
	assert_eq(CityLint.K_PLAZA, CityA2Builder.K_PLAZA)
	assert_eq(CityLint.K_BUILDING, CityA2Builder.K_BUILDING)
	assert_eq(CityLint.K_WATER, CityA2Builder.K_WATER)
	assert_eq(CityLint.K_PARK, CityA2Builder.K_PARK)
	assert_eq(CityLint.K_BARE, CityA2Builder.K_BARE)
	assert_eq(CityLint.K_GROUND, CityA2Builder.K_GROUND)


func _plain(res: Dictionary) -> Array:
	var out: Array = []
	for rule: StringName in CityLint.RULES:
		var r: Dictionary = res[rule]
		var ws: Array = []
		for w: Dictionary in r["worst"]:
			ws.append([w["lot"].x, w["lot"].y, w["score"], w["note"]])
		out.append([String(rule), r["count"], r["budget"], r["population"], ws, r["lots"].size()])
	return out
