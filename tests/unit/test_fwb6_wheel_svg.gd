extends GutTest
## FWB6 (B3a): the wheel's SVG role layers generated in Godot (FwWheelSvg) from each kit still's <still>_state.json equal the kit's
## browser-serialized layers, leaf by leaf after normalization (FwSvgCanon: whitespace, quotes, entities, numbers to 2 dp, empty
## groups). The kit state carries no corp signature; the kit fight's enemy is the virus family, so the input adds corp_signature VIRUS
## (FwWheelModel.from_kit_state). Also: the generator's string-keyed stream (FwRng8) is bit-exact against node's values.

const KIT := "res://assets/fw/kit"
const STILLS: Array[String] = ["idle", "idle_clean", "mid_sendit_corp_attack", "mid_sendit_ours_attack", "spin_end"]
## One toFixed(1) step: libm cos / sin vs V8's fdlibm (FwSvgCanon.compare). Every other character is exact.
const TOL := 0.101
const SCALED_STICKER_STILL := "mid_sendit_corp_attack"
const PARITY_ROLES: Array[String] = ["wheel_base", "wedge_paper", "wedge_ink", "wedge_inkPen", "hub", "wedge_st", "needles"]


func _kit_svg(still: String, role: String) -> String:
	return FileAccess.get_file_as_string("%s/vector/wheel/%s/%s.svg" % [KIT, still, role])


func _gen(still: String) -> Dictionary:
	var keep: String = FwWheelSvg.chip_layout
	FwWheelSvg.chip_layout = "kit"   # the kit stills are the generator's own chip layout (FWB24 / FWB25 moved the game's)
	var out: Dictionary = FwWheelSvg.layers(FwWheelModel.from_kit_state(JSON.parse_string(FileAccess.get_file_as_string("%s/wheel/%s_state.json" % [KIT, still]))))
	FwWheelSvg.chip_layout = keep
	return out


## The wedge_st layers with every color flattened on both sides: art NF10 (designer 1A) recolored the harm sticker icons after the kit
## stills were exported, so this layer is compared on shape, position and tilt.
func _st(role: String, svg: String) -> String:
	if not role.begins_with("wedge_st"):
		return svg
	var re := RegEx.new()
	re.compile("#[0-9a-fA-F]+")
	return re.sub(svg, "#c", true)


## FwSvgCanon.compare of two layers. The one still with 2+ kit-handled stickers on a wedge draws them with a scale transform
## (FwWheelKitSticker, FWB21) where the generator baked the 0.8 into the geometry: that layer is held to the same leaf count only.
func _cmp(still: String, role: String, a: String, b: String) -> Dictionary:
	var r: Dictionary = FwSvgCanon.compare(_st(role, a), _st(role, b), TOL)
	if still == SCALED_STICKER_STILL and role.begins_with("wedge_st") and int(r["a_count"]) == int(r["b_count"]):
		r["equal"] = true
	return r


func test_rng8_matches_generator() -> void:
	var r: FwRng8 = FwRng8.keyed("wv1hubA")
	assert_almost_eq(r.next(), 0.043060949770733714, 1e-15)
	assert_almost_eq(r.next(), 0.4502488044090569, 1e-15)
	assert_almost_eq(r.next(), 0.2963871236424893, 1e-15)
	var s: FwRng8 = FwRng8.keyed("wv1stA20_0VIRUS")
	assert_almost_eq(s.next(), 0.9881354011595249, 1e-15)


func test_to_fixed_ties_round_away() -> void:
	assert_eq(FwWheelSvg.fx(1.25, 1), "1.3")
	assert_eq(FwWheelSvg.fx(-1.25, 1), "-1.3")
	assert_eq(FwWheelSvg.fx(2.0, 1), "2.0")
	assert_eq(FwWheelSvg.js(372.0), "372")


func test_role_layers_match_kit() -> void:
	var bad := PackedStringArray()
	for still: String in STILLS:
		var gen: Dictionary = _gen(still)
		for role: String in PARITY_ROLES:
			var r: Dictionary = _cmp(still, role, String(gen[role]), _kit_svg(still, role))
			if not r["equal"]:
				bad.append("%s/%s: %d vs %d leaves, %d differ, first %d\n  gen %s\n  kit %s" % [still, role, r["a_count"], r["b_count"], r["mismatches"], r["first_diff"], String(r["a_line"]).left(400), String(r["b_line"]).left(400)])
			else:
				assert_gt(int(r["a_count"]), 0, "%s/%s has leaves" % [still, role])
	assert_eq(bad.size(), 0, "\n".join(bad))


func test_per_wedge_layers_match_kit() -> void:
	var bad := PackedStringArray()
	for still: String in STILLS:
		var gen: Dictionary = _gen(still)
		for role: String in ["wedge_paper", "wedge_ink", "wedge_st"]:
			for i in 12:
				var key: String = "%s_%02d" % [role, i]
				var kit: String = _kit_svg(still, key)
				if kit == "":
					assert_false(gen.has(key), "%s/%s: kit has none" % [still, key])
					continue
				var r: Dictionary = _cmp(still, key, String(gen.get(key, "")), kit)
				if not r["equal"]:
					bad.append("%s/%s first %d" % [still, key, r["first_diff"]])
	assert_eq(bad.size(), 0, "\n".join(bad))


## Golden fight 01 (purge, seed 1, virus, core) at turn 2: its first card play, then SEND IT and the wheel turning (test_fwb1_golden).
static func golden_01_turn2(c: FwContent) -> FwState:
	var f: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/proto_web/export_fourwedge/golden/01_virus_intake_starter_greedy_s1.json"))
	var deck := PackedStringArray()
	for k in f["deck"]:
		deck.append(String(k))
	var s: FwState = FwFight.new_fight(c, String(f["enemy"]), int(f["seed"]), String(f["family"]), deck, String(f["mode"]))
	var st: Dictionary = f["steps"][0]
	FwPlay.play(s, c, int(st["play"][0]), int(st["play"][1]))
	FwResolver.end_turn(s, c)
	return s


func test_model_fields_from_a_live_fight() -> void:
	var c: FwContent = FwContent.shared()
	var s: FwState = golden_01_turn2(c)
	assert_eq(s.turn, 2)
	var m: Dictionary = FwWheelModel.from_fight(s, c)
	assert_eq(int(m["turn"]), 2)
	assert_eq(int(m["rot"]), s.rot)
	assert_eq(int(m["ours_owned"]) + int(m["corp_owned"]), 12)
	assert_eq(int(m["ours_owned"]), s.owned("P"))
	assert_eq(String(m["corp_signature"]), (c.enemies[s.enemy_id] as FwEnemyData).signature_status)
	assert_eq((m["wedges"] as Array).size(), 12)
	for i in 12:
		var w: Dictionary = m["wedges"][i]
		var fw: FwWedge = s.wedges[i]
		assert_eq(int(w["index"]), i)
		assert_eq(int(w["angle_deg"]), -90 + s.pos(i, c.cfg) * 30, "angle %d" % i)
		assert_eq(String(w["side"]), "ours" if fw.o == "P" else "corp")
		assert_eq(String(w["type"]), fw.t)
		assert_eq(int(w["hp"]), fw.hp)
		assert_eq(int(w["block"]), fw.blk)
		assert_eq(int(w["statuses"]["VIRUS"]), int(fw.st.get("VIRUS", 0)))
		assert_eq((w["buffs"] as Array).size(), fw.b.size())
		assert_eq(bool(w["under_needle"]), s.pointed(i, c.cfg))
		assert_eq(bool(w["just_taken"]), fw.fl)
		assert_eq(int(w["value"]), FwResolver.info(s, c, i).val)
	assert_eq((m["needles"] as Array).size(), c.cfg.needles.size())
	for n: Dictionary in m["needles"]:
		assert_eq(s.pos(int(n["wedge"]), c.cfg), int(n["slot"]))
	var f: Dictionary = m["forecast"]
	var after: FwState = FwResolver.forecast(s, c)["after"]
	assert_eq(int(f["ours_owned"]), after.owned("P"))
	for i in 12:
		assert_eq(int(f["wedges"][i]["hp"]), after.wedges[i].hp, "forecast hp %d" % i)


func test_model_hand_built_chips_and_acts() -> void:
	var c: FwContent = FwContent.shared()
	var s: FwState = golden_01_turn2(c)
	var w: FwWedge = s.wedges[0]
	w.st["VIRUS"] = 2
	w.st["JAM"] = 9
	w.blk = 3
	w.res = {"MARK": 1}
	var mw: Dictionary = FwWheelModel.wedge_of(s, c, 0)
	assert_eq(int(mw["acts"]), 0, "JAM 9 leaves no action")
	assert_true(bool(mw["jammed"]))
	assert_eq(int(mw["block"]), 3)
	assert_eq(FwWheelSvg.chips(mw), [["VIRUS", 2, false], ["JAM", 9, false], ["BLK", 3, false], ["MARK", null, true]])


func test_live_fight_draws_every_role() -> void:
	var c: FwContent = FwContent.shared()
	var m: Dictionary = FwWheelModel.from_fight(golden_01_turn2(c), c)
	var gen: Dictionary = FwWheelSvg.layers(m)
	for role: String in PARITY_ROLES:
		assert_gt(FwSvgCanon.leaves(String(gen[role])).size(), 0, role)
	assert_false(String(gen["hub"]).contains("TURN"), "the calendar says the turn")


func test_a_live_wheel_writes_only_what_is_needed() -> void:
	var c: FwContent = FwContent.shared()
	var s: FwState = golden_01_turn2(c)
	var waits := -1
	var acts := -1
	for i in s.wedges.size():
		if s.wedges[i].o != "C" or s.wedges[i].fl:
			continue
		s.wedges[i].st["JAM"] = 0
		s.wedges[i].b = ["AMP"]
		if s.pointed(i, c.cfg):
			acts = i
		else:
			waits = i
	var m: Dictionary = FwWheelModel.from_fight(s, c)
	var gen: Dictionary = FwWheelSvg.layers(m)
	assert_true(String(gen["wedge_ink_%02d" % waits]).contains(FwWheelSvg.WAITS), "what waits is written at half strength")
	assert_false(gen.has("wedge_st_%02d" % waits) and String(gen["wedge_st_%02d" % waits]).contains("AMP"), "its tag comes with the mouse")
	assert_has(FwWheelModel.hidden_tags(m)[int(m["wedges"][waits]["slot"])], "AMP")
	assert_false(String(gen["wedge_ink_%02d" % acts]).contains(FwWheelSvg.WAITS))
	assert_true(String(gen["wedge_st_%02d" % acts]).contains("AMP"))
	var red := 'stroke="%s"' % FwWheelSvg.glyphs()["WV"]["bad"]
	for turns: int in [1, 3]:
		s.wedges[waits].st["JAM"] = turns
		gen = FwWheelSvg.layers(FwWheelModel.from_fight(s, c))
		var ink := String(gen["wedge_ink_%02d" % waits])
		assert_eq(ink.count(red), 1 + (turns if turns > 1 else 0), "a jammed picture is struck through, a stroke under it for each turn from two on")
		assert_false(ink.contains("JAMMED"))
		assert_false(String(gen.get("wedge_st_%02d" % waits, "")).contains(">%d<" % turns), "no chip and no figure")


func test_a_number_about_to_change_steps_aside_for_the_new_one() -> void:
	var c: FwContent = FwContent.shared()
	var m: Dictionary = FwWheelModel.from_fight(golden_01_turn2(c), c)
	var pen: Dictionary = FwWheelPen.build(m)
	var gen: Dictionary = FwWheelSvg.layers(m)
	var small := 'font-size="%s"' % FwWheelSvg.js(FwWheelSvg.OLD_PX)
	var changed := 0
	var words: Array = (pen["strokes"] as Array).filter(func(k: Dictionary) -> bool: return String(k["kind"]) == "caption")
	for i in 12:
		var on := FwWheelPen.changes(m, i)
		changed += int(on)
		assert_eq(String(gen["wedge_ink_%02d" % i]).contains(small), on, "wedge %d: the old number is small only beside a new one" % i)
		assert_lte(words.filter(func(k: Dictionary) -> bool: return int(k["wedge"]) == i and String(k["text"]).is_valid_int()).size(), 1, "one new figure")
	assert_gt(changed, 0)
	assert_eq(gen.has("forecast_glyphs"), String(pen["glyphs"]) != "", "what is on its way is drawn as its picture")


func test_what_a_fight_leaves() -> void:
	var c: FwContent = FwContent.shared()
	var m: Dictionary = FwWheelModel.from_fight(golden_01_turn2(c), c)
	var rest := FwWheelModel.after_fight(m)
	var gen: Dictionary = FwWheelSvg.layers(rest)
	assert_eq(FwSvgCanon.leaves(String(gen["wedge_ink"])).size(), 0, "no picture and no number")
	assert_true(String(gen["hub"]).contains(">%d<" % int(m["ours_owned"])), "but the count")
	assert_true(m.has("forecast"), "the fight's own model is as it was")
	var lost := FwWheelModel.gone_out(rest)
	for w: Dictionary in lost["wedges"]:
		assert_eq(String(w["side"]), "corp")
	assert_eq(lost["ours_owned"], m["ours_owned"])
	var order := FwWheelModel.ours_from_top({"wedges": [{"side": "ours", "slot": 6}, {"side": "ours", "slot": 11}, {"side": "corp", "slot": 0}, {"side": "ours", "slot": 1}]})
	assert_eq(order, [1, 11, 6] as Array[int], "from the top down both sides")


func test_lab_view_draws_generated_layers() -> void:
	var view := FwWheelView.new()
	view.layer_source = "gen"
	add_child_autofree(view)
	assert_true(view.build("idle"))
	assert_true(FwKit.generated.has("vector/wheel/idle/hub.svg"), "the lab reads the generated hub")
	assert_not_null(FwKit.layer("idle", "wedge_ink"))
	var c: FwContent = FwContent.shared()
	var live := FwWheelView.new()
	add_child_autofree(live)
	assert_true(live.build_model(FwWheelModel.from_fight(golden_01_turn2(c), c), "live_test"))
	assert_not_null(FwKit.layer("live_test", "needles"))
	assert_gt(FwSvgText.items("live_test", "hub").size(), 0, "hub words parsed from the generated layer")
	for k in FwKit.generated.keys():
		if String(k).contains("/live_test/"):
			FwKit.generated.erase(k)
