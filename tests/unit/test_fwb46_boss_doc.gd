extends GutTest
## FWB46 (art NF40 / NF41): the boss panel as a stolen, partly redacted corporate document. The bar rules over a seeded AUTOCLAVE fight (a held site's
## ability stays barred all fight; reaching phase 2 lifts the phase 2 box and the mend line and they stay lifted; the clocks and the seal length are
## never barred), every label's cap height >= 10 px, the paper clear of the wheel, the legend and SEND IT, the kit's icons all there, the fight view
## wiring (rows, tooltip, hidden outside a boss fight).

const SEED := 2
const ABIL: Array[String] = ["SECOND", "LONG", "REGROW", "MEND", "DEFUSE"]

var _c: FwContent = null


func before_all() -> void:
	_c = FwContent.shared()


func _boss(held: Array = []) -> FwState:
	var deck: PackedStringArray = FwStreetAdapter.deck_for("virus", FwSeamConfigData.shipped())
	return FwFight.new_fight(_c, "autoclave", SEED, "virus", deck, "block", -1, {"held": held, "bench": []})


func _doc() -> FwBossDoc:
	var d := FwBossDoc.new()
	add_child_autofree(d)
	d.setup(1280.0)
	return d


func _ids(d: FwBossDoc) -> Array[String]:
	var out: Array[String] = []
	for b: Dictionary in d.bars:
		out.append(String(b["id"]))
	out.sort()
	return out


## Hands the corp's wedges over until `corp` are left (the phase follows the corp wedges left), then runs the boss's turn.
func _to_corp_left(s: FwState, corp: int) -> void:
	for w in s.wedges:
		if s.owned("C") <= corp:
			break
		if w.o == "C":
			w.o = "P"
	FwBoss.boss_turn(s, _c)


func test_the_panel_carries_its_numbers_as_numbers() -> void:
	var s: FwState = _boss()
	var p: Dictionary = FwBossModel.boss_panel(s, _c)
	assert_eq(p["phase"], 1)
	assert_eq(p["bars"], [3, 9], "both barriers from the start with every ability on")
	assert_eq(p["life"], 2)
	assert_eq(p["mend"], 0, "no mend line before phase 2")
	assert_eq((p["plan_rows"] as Array).size(), 3)
	assert_eq(p["abilities"].size(), 5)
	_to_corp_left(s, 6)
	p = FwBossModel.boss_panel(s, _c)
	assert_eq(p["phase"], 2)
	assert_gt(int(p["mend"]), 0)


func test_a_held_site_bars_its_ability_for_the_whole_fight() -> void:
	var s: FwState = _boss(["A3"])   # A3 switches SECOND BARRIER off
	var d: FwBossDoc = _doc()
	for turn in 4:
		d.show_panel(FwBossModel.boss_panel(s, _c), "AUTOCLAVE")
		assert_has(_ids(d), "ability_0", "turn %d: the held site's ability stays barred" % turn)
		assert_eq(_ids(d).filter(func(i: String) -> bool: return i.begins_with("ability_")).size(), 1, "only that one")
		assert_false(bool(d.rows["SECOND"].get_meta("on")))
		assert_eq(d.rows["SECOND"].get_meta("site"), "A3")
		FwBoss.boss_turn(s, _c)
	_to_corp_left(s, 6)
	d.show_panel(FwBossModel.boss_panel(s, _c), "AUTOCLAVE")
	assert_has(_ids(d), "ability_0", "phase 2: still barred")
	_to_corp_left(s, 3)
	d.show_panel(FwBossModel.boss_panel(s, _c), "AUTOCLAVE")
	assert_has(_ids(d), "ability_0", "phase 3: still barred")


func test_every_ability_off_is_a_bar_and_every_ability_on_prints_its_name() -> void:
	var s: FwState = _boss(FwBoss.rules(_boss(), _c)["sites"].keys())
	var p: Dictionary = FwBossModel.boss_panel(s, _c)
	var d: FwBossDoc = _doc()
	d.show_panel(p, "AUTOCLAVE")
	var off: int = 0
	for a: Dictionary in p["abilities"]:
		var printed: bool = d.labels.any(func(l: Dictionary) -> bool: return String(l["t"]) == String(a["name"]))
		assert_eq(printed, bool(a["on"]), "%s: printed exactly when on" % a["id"])
		if not bool(a["on"]):
			off += 1
	assert_eq(_ids(d).filter(func(i: String) -> bool: return i.begins_with("ability_")).size(), off)


func test_phase_boxes_and_the_mend_line_lift_with_the_phase_and_stay_lifted() -> void:
	var s: FwState = _boss()
	var d: FwBossDoc = _doc()
	d.show_panel(FwBossModel.boss_panel(s, _c), "AUTOCLAVE")
	assert_eq(_ids(d), ["mend", "phase_2", "phase_3"], "phase 1: boxes 2 and 3 and the mend line are barred")
	_to_corp_left(s, 6)
	d.show_panel(FwBossModel.boss_panel(s, _c), "AUTOCLAVE")
	assert_eq(_ids(d), ["phase_3"], "phase 2 lifts box 2 and the mend line")
	_to_corp_left(s, 3)
	d.show_panel(FwBossModel.boss_panel(s, _c), "AUTOCLAVE")
	assert_eq(_ids(d), [], "phase 3 lifts the last box")
	for w in s.wedges:
		if w.o == "P":
			w.o = "C"   # the corp takes them back: the phase (and so the bars) stay
	FwBoss.boss_turn(s, _c)
	d.show_panel(FwBossModel.boss_panel(s, _c), "AUTOCLAVE")
	assert_eq(_ids(d), [], "a lifted bar stays lifted")


func test_the_clocks_and_the_seal_length_are_never_barred() -> void:
	var s: FwState = _boss(["A3", "A1"])
	var d: FwBossDoc = _doc()
	for turn in 5:
		d.show_panel(FwBossModel.boss_panel(s, _c), "AUTOCLAVE")
		for b: Dictionary in d.bars:
			var r: Rect2 = b["rect"]
			for zone: Rect2 in [Rect2(0, 100, 130, 80), Rect2(10, 190, 312, 85), Rect2(130, 110, 100, 36)]:
				assert_false(r.intersects(zone), "bar %s must not cover a clock or the seal length" % b["id"])
		if turn == 1:
			_to_corp_left(s, 6)
		else:
			FwBoss.boss_turn(s, _c)


func test_every_label_cap_is_at_least_ten_px() -> void:
	var s: FwState = _boss(["A3"])
	var d: FwBossDoc = _doc()
	var min_cap: float = float(FwBossDoc.params()["cap_min_px"])
	for step in 3:
		d.show_panel(FwBossModel.boss_panel(s, _c), "AUTOCLAVE")
		assert_gt(d.labels.size(), 10, "the document has its words")
		for l: Dictionary in d.labels:
			assert_gte(float(l["cap"]), min_cap - 0.0001, "%s at %s px reads %.1f" % [l["t"], l["px"], l["cap"]])
		_to_corp_left(s, 6 if step == 0 else 3)
	assert_gte(FwBossDoc.title_px("AUTOCLAVE"), int(FwBossDoc.params()["layout"]["title"]["min_px"]))
	assert_gte(FwBossDoc.cap_of("plex", float(FwBossDoc.params()["layout"]["title"]["min_px"])), min_cap, "the title's floor is a legible cap")


func test_the_values_are_the_models_values() -> void:
	var s: FwState = _boss(["A3"])
	_to_corp_left(s, 6)
	var p: Dictionary = FwBossModel.boss_panel(s, _c)
	var d: FwBossDoc = _doc()
	d.show_panel(p, "AUTOCLAVE")
	var words := PackedStringArray()
	for l: Dictionary in d.labels:
		words.append(String(l["t"]))
	assert_has(words, "AUTOCLAVE")
	for b in p["bars"]:
		assert_has(words, str(int(b)), "the barrier callout %d" % int(b))
	var boxes: int = 0
	for n: Node in d._dyn.get_children():
		if (n as Node).name.begins_with("Box"):
			boxes += 1
	assert_eq(boxes, int(p["life"]) + int(p["mend"]), "one box per seal turn and per mend")


func test_the_paper_is_clear_of_the_wheel_the_legend_and_send_it() -> void:
	var j: Dictionary = FwBossDoc.params()
	var poly: PackedVector2Array = _doc().paper_polygon()
	var clear: Dictionary = j["panel"]["clear_of"]
	var wd: Array = clear["wheel_disc"]
	var centre := Vector2(float(wd[0]), float(wd[1]))
	var r: float = float(wd[2])
	for i in 4:
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[(i + 1) % 4]
		var q: Vector2 = Geometry2D.get_closest_point_to_segment(centre, a, b)
		assert_gt(centre.distance_to(q), r, "edge %d clears the wheel disc" % i)
	var top: float = 1.0e9
	var bottom: float = -1.0e9
	for p: Vector2 in poly:
		top = minf(top, p.y)
		bottom = maxf(bottom, p.y)
	assert_gt(top, float(clear["legend"][3]), "under the legend")
	assert_lt(bottom, float(clear["send_it"][1]), "above SEND IT")
	# the real controls of the fight view (frame 1920 x 1080 -> the kit's 1280 x 720)
	var k: float = 1280.0 / FwFightView.FRAME.x
	var send := Rect2(FwFightView.SEND_RECT.position * k, FwFightView.SEND_RECT.size * k)
	assert_lt(bottom, send.position.y, "above the real SEND IT button")
	var lg: Dictionary = FwFightHeader.params()["legend"]
	assert_true(lg.has("rows"))


func test_the_kits_icons_all_load_and_the_five_abilities_have_theirs() -> void:
	var j: Dictionary = FwBossDoc.params()
	assert_eq(j["icons"].size(), 21)
	for ic: Dictionary in j["icons"]:
		assert_not_null(FwKit.texture("boss_doc/%s@2x.png" % ic["file"]), "%s loads" % ic["file"])
		assert_not_null(FwKit.texture("boss_doc/%s.png" % ic["file"]), "%s loads at 1x" % ic["file"])
	for i in 5:
		assert_eq(FwBossDoc.icon_file("AUTOCLAVE", i), "icons/autoclave_%s" % ABIL[i].to_lower())
	assert_ne(FwBossDoc.icon_file("THE WARD", 0), "", "the other corps' icons load by slot order (not wired)")
	for n in ["paper", "fold", "shadow", "letterhead", "tape_0", "tape_1", "bar", "clock_face_big", "clock_seg_big", "clock_face_small", "clock_seg_small",
			"mark_solid", "mark_ring", "mark_dashed", "seal_pie", "life_box", "phase_open", "phase_cur", "phase_barred", "check", "tick", "arrow", "dim_line",
			"grease_phase", "grease_clock"]:
		assert_not_null(FwKit.texture("boss_doc/%s@2x.png" % n), n)


func test_the_fight_view_shows_the_document_in_a_boss_fight_only() -> void:
	var scr := (load("res://scenes/fw/fw_fight.tscn") as PackedScene).instantiate() as FwFightScreen
	scr.bound = false
	add_child_autofree(scr)
	await get_tree().process_frame
	scr.start(FwFightController.start("autoclave", 1, "virus", "block", PackedStringArray(), null, {"held": ["A3"], "bench": []}))
	var v: FwFightView = scr.view
	assert_true(v.boss_panel.visible)
	assert_eq(v.boss_abil_box.get_child_count(), 5)
	assert_eq(v.boss_panel.rows["SECOND"].tooltip_text, "the 9 o'clock barrier is up from the start", "hover keeps the rule line")
	var title: Label = v.boss_panel.paper_node().find_child("Title", true, false)
	assert_eq(title.text, String(scr.hud_data()["enemy_name"]))
	scr.start(FwFightController.start("intake", 1, "virus", "block", PackedStringArray(), null, {}))
	assert_false(v.boss_panel.visible, "an enemy that is no boss: no document")
