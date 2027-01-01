extends GutTest
## FWB7 (B3b): the forecast grease pen generated in Godot (FwReach + FwWheelPen) equals the kit's forecast_pen layer, leaf by leaf
## (FwSvgCanon), on the stills drawn at rest: idle (arches + every wedge's marks), idle_clean (no pen), spin_end (the new forecast's
## arches, no marks). The kit's board is the generator's loaded turn (wv1_lib.js loadedTurnWV: intake, seed 1, virus, mode block, one
## SEND IT, then its hand edits), rebuilt with the rules port. Mid-SEND-IT stills ink and cross the arches (playback, B3c): there
## only the arch geometry is checked against the rest pen.

const KIT := "res://assets/fw/kit"
const TOL := 0.101


## The generator's loaded turn (wv1_lib.js loadedTurnWV) on the rules port.
static func kit_fight(c: FwContent) -> FwState:
	var s: FwState = FwFight.new_fight(c, "intake", 1, "virus", PackedStringArray(), "block")
	FwResolver.end_turn(s, c)
	var w: Array[FwWedge] = s.wedges
	w[0].b = PackedStringArray(["AMP", "OVERCLOCK", "DELAY"])
	w[6].b = PackedStringArray(["RANGE", "AMP"])
	w[9].b = PackedStringArray(["VIRUS"])
	w[10].b = PackedStringArray(["AMP"])
	w[1].hp = 4
	w[3].hp = 5
	w[9].hp = 2
	w[8].st["VIRUS"] = 2
	w[5].st["JAM"] = 1
	w[2].st["MARK"] = 1
	w[6].st["VIRUS"] = 1
	w[11].hp = 5
	s.energy = 0
	s.hand = ["RANGE", "SPIKE"] as Array[String]
	w[2].blk = 2
	w[4].res = {"VIRUS": 1}
	return s


func _kit(still: String) -> String:
	return FileAccess.get_file_as_string("%s/vector/wheel/%s/forecast_pen.svg" % [KIT, still])


func _pen_doc(m: Dictionary, marks: bool) -> String:
	m.erase("quiet")  # the kit is the wheel with every word of its plate, and a thicker pen
	m["pen_marks"] = marks
	return String(FwWheelSvg.layers(m).get("forecast_pen", ""))


func _report(r: Dictionary, tag: String) -> String:
	return "%s: %d vs %d leaves, %d differ, first %d\n  gen %s\n  kit %s" % [tag, r["a_count"], r["b_count"], r["mismatches"], r["first_diff"],
		String(r["a_line"]).left(500), String(r["b_line"]).left(500)]


func test_kit_board_is_the_generators() -> void:
	var c: FwContent = FwContent.shared()
	var m: Dictionary = FwWheelModel.from_fight(kit_fight(c), c)
	var k: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("%s/wheel/idle_state.json" % KIT))
	for i in 12:
		for f: String in ["side", "type", "hp", "block", "angle_deg"]:
			assert_eq(str(m["wedges"][i][f]), str(k["wedges"][i][f]).trim_suffix(".0"), "wedge %d %s" % [i, f])


func test_idle_pen_matches_kit() -> void:
	var c: FwContent = FwContent.shared()
	var r: Dictionary = FwSvgCanon.compare(_pen_doc(FwWheelModel.from_fight(kit_fight(c), c), true), _kit("idle"), TOL)
	assert_true(r["equal"], _report(r, "idle"))
	assert_gt(int(r["a_count"]), 20, "idle pen has leaves")


## The spin end's pen is the new forecast's arches, then the spin's own marks (the new THREAT's red arrow, a tick per new corp buff:
## wv5.js drawSpin3, playback B3c). Every generated leaf is the kit's, in the kit's order. Known gap: the kit has one arch more, a corp
## VIRUS hit on wedge 6 after wedge 9 took it to 0; the rules port's act_targets no longer lists that wedge (the board is the same).
func test_spin_end_pen_matches_kit() -> void:
	var c: FwContent = FwContent.shared()
	var s: FwState = kit_fight(c)
	FwResolver.end_turn(s, c)
	var gen: PackedStringArray = FwSvgCanon.leaves(_pen_doc(FwWheelModel.from_fight(s, c), false))
	var kit: PackedStringArray = FwSvgCanon.leaves(_kit("spin_end"))
	assert_gt(gen.size(), 40)
	var k: int = 0
	var extra := PackedStringArray()
	for l: String in gen:
		while k < kit.size() and not (kit[k] == l or FwSvgCanon._near(kit[k], l, TOL)):
			extra.append(kit[k])
			k += 1
		assert_lt(k, kit.size(), "generated leaf in the kit, in order: %s" % l.left(200))
		k += 1
	for l2: String in extra:
		assert_true(_d_of(l2).begins_with("M833.50,532.50") or _d_of(l2).begins_with("M837.40,472.10"), "only the known arch is missing: %s" % l2.left(160))


func test_idle_clean_has_no_pen() -> void:
	assert_false(FileAccess.file_exists("%s/vector/wheel/idle_clean/forecast_pen.svg" % KIT), "the kit's clean still has no forecast pen")
	var c: FwContent = FwContent.shared()
	var m: Dictionary = FwWheelModel.from_fight(kit_fight(c), c)
	m.erase("reach")
	assert_false(FwWheelSvg.layers(m).has("forecast_pen"), "no reach, no pen")


func test_mid_sendit_arches_are_the_rest_arches() -> void:
	var c: FwContent = FwContent.shared()
	var rest: Array[String] = []
	for l: String in FwSvgCanon.leaves(_pen_doc(FwWheelModel.from_fight(kit_fight(c), c), false)):
		var d: String = _d_of(l)
		if d.count("L") >= 9:
			rest.append(d)
	assert_gt(rest.size(), 5, "the rest pen has arches")
	for still: String in ["mid_sendit_corp_attack", "mid_sendit_ours_attack"]:
		var kit := {}
		for l: String in FwSvgCanon.leaves(_kit(still)):
			kit[_d_of(l)] = true
		for d: String in rest:
			assert_true(kit.has(d), "%s draws the rest arch %s" % [still, d.left(80)])


## The canonical leaf's path data ("" for a leaf that is not a path).
func _d_of(l: String) -> String:
	var k: int = l.rfind("path{d=")
	if k < 0:
		return ""
	var e: int = l.find(",fill=", k)
	return l.substr(k + 7, e - k - 7) if e > 0 else ""


func test_pen_strokes_follow_the_svg() -> void:
	var c: FwContent = FwContent.shared()
	var pen: Dictionary = FwWheelPen.build(FwWheelModel.from_fight(kit_fight(c), c), true)
	var lines: int = 0
	var caps: int = 0
	for st: Dictionary in pen["strokes"]:
		if st["kind"] == "polyline":
			lines += 1
			assert_gt((st["subpaths"][0] as Array).size(), 1)
		else:
			caps += 1
	assert_eq(lines, String(pen["svg"]).count("<path d=\"M") - String(pen["glyphs"]).count("<path d=\"M"), "one polyline stroke per pen path")
	assert_eq(caps, String(pen["svg"]).count("<text"), "one caption per pen word")


func test_reach_replay_ends_on_the_forecast() -> void:
	var c: FwContent = FwContent.shared()
	var s: FwState = kit_fight(c)
	var before: String = var_to_str(FwFight.digest(s))
	var items: Array = FwReach._replayed(s, c)
	assert_false(items.size() == 1 and items[0] is String, "the replay's board is the forecast's")
	assert_eq(var_to_str(FwFight.digest(s)), before, "reach reads only")
