extends GutTest
## SC8b flow + rules test (CP-001.1): the campaign end screen as the B7 "Threat Assessment". Its fields reconcile with the
## session for a win (golden seed 2), a loss at our HQ, at the boss and with no cell left; the fate words follow their
## rules; the raid words follow grade and the HQ after the raid; the territory header counts the CELL cells; the dial's
## needle is 180 x heat / max; the deface shows on a win only; no SAME SEED control; no red; the layout seams do not overlap.

const Golden := preload("res://tests/unit/test_campaign_golden.gd")
const SCENE := "res://scenes/b/b_end.tscn"
const VIEW := Vector2(1280, 720)
const CAMPAIGN_SEED := 5


func after_each() -> void:
	BView.free_buried()


func _mount(g: BCampaignSession) -> BEndScreen:
	var s := (load(SCENE) as PackedScene).instantiate() as BEndScreen
	var holder := Control.new()
	holder.size = VIEW
	add_child_autofree(holder)
	holder.add_child(s)
	s.setup(g)
	return s


func _won() -> BCampaignSession:
	var rp: Dictionary = Golden.replay("01_seed2_won.json")
	assert_eq(String(rp["diff"]), "", "the golden replays")
	return rp["session"]


func _lost(kind: String) -> BCampaignSession:
	var g: BCampaignSession = _won()
	g.c.result = "lost"
	g.c.end_kind = kind
	if kind == "hq":
		g.c.hq_hp = 0
	return g


func _walk(n: Node, out: Array) -> void:
	out.append(n)
	for ch in n.get_children():
		_walk(ch, out)


func _texts(s: Node) -> Array:
	var all: Array = []
	_walk(s, all)
	var out: Array = []
	for n in all:
		if n is Label:
			out.append((n as Label).text)
		elif n is Button:
			out.append((n as Button).text)
	return out


func test_a_won_campaign_reconciles_with_the_session_and_starts_the_next() -> void:
	var g := _won()
	var s := _mount(g)
	await get_tree().process_frame
	assert_eq(s.headline(), "THE CORP HQ FELL TO THE CELL")
	assert_eq(s.verdict_word(), "THREAT: LOW / CONTAINED")
	assert_eq(s.stamp_word(), "UNDER CONTROL")
	assert_eq(s.hq_figure.text, "%d/%d" % [g.c.hq_hp, g.c.hq_max])
	assert_eq(s.hacks_head.text, "%d/%d" % [g.c.hacks.size(), g.cr.hacks.size()])
	assert_eq(s.hacks_unlock.text, "the corp HQ unlocks at %d hacks" % g.K.lv("hacksNeeded"))
	assert_true(s.subline().contains("Heat %d" % g.c.heat))
	assert_eq(s.crew_alive_label.text, "%d CREW ALIVE" % g.c.crew.size())
	assert_eq(s.dial.heat, g.c.heat)
	assert_eq(s.photo.get_parent().get_parent(), s.column, "the photo is in the column")
	assert_false(s.buttons.has("replay"), "no SAME SEED AGAIN")
	var all: Array = []
	_walk(s, all)
	for n in all:
		assert_false(n is SpinBox, "no seed field")
	assert_eq(s.seed_text.text, "next seed %d" % (g.c.seed + 1))
	watch_signals(s)
	(s.buttons["new"] as Button).pressed.emit()
	assert_signal_emitted_with_parameters(s, "new_campaign", [g.c.seed + 1])
	(s.buttons["close"] as Button).pressed.emit()
	assert_signal_emitted(s, "closed")
	s.hud.menu_pressed.emit()
	assert_signal_emitted(s, "menu_requested")


func test_the_seed_shows_in_both_states() -> void:
	for g: BCampaignSession in [_won(), _lost("hq")]:
		var s := _mount(g)
		assert_true(_texts(s).has(str(g.c.seed)), "field 3 shows the seed")
		assert_true(s.crumb.text.contains("SEED %d" % g.c.seed), "the crumb shows the seed")


func test_each_way_to_lose_has_its_cause_and_stamp() -> void:
	var causes: Dictionary = {}
	var stamps: Dictionary = {}
	for k in ["boss", "cell", "hq"]:
		var s := _mount(_lost(k))
		assert_eq(s.verdict_word(), "CAMPAIGN LOST")
		assert_eq(s.verdict_label.get_theme_color("font_color"), Palette.END_TYPE_INK, "%s: a loss is not inked the win green" % k)
		causes[s.headline()] = true
		stamps[s.stamp_word()] = true
		assert_not_null(s.filed_stamp, "%s: FILED lands between the cause and the territory" % k)
		assert_true(s.anchors.has("exhibit_slot") and s.sheet.find_child("ExhibitNote", true, false) != null, "%s: the crew's note" % k)
	assert_eq(causes.size(), 3, "three causes")
	assert_eq(stamps.size(), 3, "three stamps")
	assert_eq(_mount(_lost("hq")).stamp_word(), "INCURSION REPELLED")


func test_the_deface_shows_on_a_win_only() -> void:
	assert_true(_mount(_won()).deface.visible)
	assert_true(_mount(_won()).deface.get_child_count() > 0, "the marks exist")
	for k in ["boss", "cell", "hq"]:
		var s := _mount(_lost(k))
		assert_false(s.deface.visible, k)
		assert_eq(s.deface.get_child_count(), 0, "%s: no marks" % k)


func test_no_node_uses_the_stamp_red() -> void:
	for g: BCampaignSession in [_won(), _lost("hq")]:
		var all: Array = []
		_walk(_mount(g), all)
		for n in all:
			if n is ColorRect:
				assert_ne((n as ColorRect).color, Palette.END_STAMP_RED)
			if n is Label and (n as Label).has_theme_color_override("font_color"):
				assert_ne((n as Label).get_theme_color("font_color"), Palette.END_STAMP_RED)
			if n is RubberStamp:
				assert_ne((n as RubberStamp).color, Palette.END_STAMP_RED)


func test_the_needle_is_180_times_heat_over_max() -> void:
	var g := _won()
	for h in [0, 25, 81, 100]:
		g.c.heat = h
		var s := _mount(g)
		assert_almost_eq(s.dial.needle_degrees(), 180.0 * h / float(g.K.lv("heatMax")), 0.001)


func test_fates_follow_their_rules() -> void:
	var g := _lost("boss")
	var crew: Array = g.c.crew
	assert_true(crew.size() >= 2, "the golden ends with a crew")
	g.c.lost_ops.append("ZED")
	g.c.lost_ops.append(crew[1].cs)  # in both lists: one operative, listed with the crew
	var site_id: String = ""
	for st in g.c.sites:
		if String(st["id"]) != BCampaignState.HQ:
			site_id = String(st["id"])
			break
	g.c.stn_at[crew[0].id] = site_id
	g.c.stn_at[crew[1].id] = BCampaignState.HQ
	var s := _mount(g)
	assert_eq((s.fate_labels[crew[0].cs] as Label).text, "AT LARGE")
	assert_eq((s.fate_details[crew[0].cs] as Label).text, "last seen %s" % site_id)
	assert_eq((s.fate_labels[crew[1].cs] as Label).text, "CAPTURED")
	assert_eq((s.fate_labels["ZED"] as Label).text, "DECEASED")
	assert_eq(s.fate_labels.size(), s.personnel().size(), "one mug per operative")
	assert_eq(s.crew_alive_label.text, "%d CREW ALIVE" % crew.size(), "a captured operative is alive")
	var w := _mount(_won())
	for cs in w.fate_labels:
		assert_eq((w.fate_labels[cs] as Label).text, "AT LARGE", "won: the crew is at large")
	assert_eq(w.hud.stats.items[2][1], str(w.gs.c.crew.size()), "the HUD crew stat is n of the places")
	assert_eq(w.hud.stats.items[2][2], "/%d" % w.gs.K.lv("crewPlaces"))


func test_raid_words_follow_grade_and_the_hq_after() -> void:
	var g := _lost("hq")
	var hmax: int = g.K.lv("heatMax")
	g.c.raids.clear()
	g.c.hq_max = 20
	g.c.raids.append({"grade": BCampaignRaid.GRADE_HELD, "heat": 27, "hqDmg": 0})
	g.c.raids.append({"grade": BCampaignRaid.GRADE_OVERRUN, "heat": 51, "hqDmg": 6})
	g.c.raids.append({"grade": BCampaignRaid.GRADE_REACHED, "heat": 76, "hqDmg": 5})
	g.c.raids.append({"grade": BCampaignRaid.GRADE_OVERRUN, "heat": hmax, "hqDmg": 9})
	var s := _mount(g)
	var rows: Array = s.raid_rows()
	assert_eq(rows[0]["word"], "HELD")
	assert_eq(rows[1]["word"], "OVERRUN, CELL SURVIVED")
	assert_eq(rows[2]["word"], "HQ BREACHED, HELD")
	assert_eq(rows[3]["word"], "PURGE: OVERRUN, HQ LOST")
	assert_eq(s.raid_labels.size(), 4)
	for i in 4:
		assert_eq(s.raid_labels[i].text, rows[i]["word"])
	assert_eq(rows[3]["hq_after"], 0)
	# a record that carries hqAfter wins over the running sum
	g.c.raids[1]["hqAfter"] = 0
	assert_eq(_mount(g).raid_rows()[1]["word"], "OVERRUN, HQ LOST")
	# WIN: an overrun the cell survived gets the footnote line
	var w := _won()
	w.c.raids.clear()
	w.c.raids.append({"grade": BCampaignRaid.GRADE_OVERRUN, "heat": 30, "hqDmg": 4})
	var ws := _mount(w)
	assert_eq(ws.raid_notes.size(), 1)
	assert_eq(ws.raid_notes[0].text, "HQ took 4 damage, the cell held on")
	assert_eq(_mount(g).raid_notes.size(), 0, "LOSE has no footnote line")


func test_the_raid_record_keeps_the_hq_after_each_raid() -> void:
	var g := _won()
	assert_false(g.c.raids.is_empty())
	for r in g.c.raids:
		assert_true(r.has("hqAfter"), "every raid record stores the HQ integrity after it")
		assert_true(int(r["hqAfter"]) >= int(r["hq0"]) - int(r["hqDmg"]), "after >= before - damage (repair only adds)")
		assert_true(int(r["hqAfter"]) <= g.c.hq_max)


func test_the_hq_column_reads_the_session_and_a_repair_between_raids() -> void:
	var g := _won()
	var rows: Array = _mount(g).raid_rows()
	assert_eq(rows.size(), g.c.raids.size())
	assert_true(int(rows[rows.size() - 1]["hq_after"]) <= g.c.hq_hp, "the figure is the HQ now (repairs between raids add), the row the HQ after that raid")
	for i in rows.size():
		var r: Dictionary = g.c.raids[i]
		assert_eq(rows[i]["hq_after"], int(r["hqAfter"]), "each row reads its record's hqAfter")
		assert_eq(rows[i]["repaired"], int(r["hqAfter"]) - (int(r["hq0"]) - int(r["hqDmg"])), "repair = after - (before - damage)")
	# a held-and-repaired raid reads as repaired, not as an HQ still at full for no reason
	var w := _won()
	w.c.raids.clear()
	w.c.hq_max = 20
	w.c.raids.append({"grade": BCampaignRaid.GRADE_OVERRUN, "heat": 30, "hqDmg": 1, "hq0": 20, "hqAfter": 20})
	var ws := _mount(w)
	assert_eq(ws.raid_notes.size(), 1)
	assert_eq(ws.raid_notes[0].text, "HQ took 1 damage, repaired to 20/20, the cell held on")


func test_the_survey_print_has_no_title_block_and_no_red_pencil() -> void:
	var sv := BEndSurvey.new("", true)
	add_child_autofree(sv)
	assert_false(sv.show_title_block, "B7 has no title block by default")
	assert_ne(GreasePencilMark.ink_color(BEndSurvey.INK), Palette.PENCIL_THREAT, "red is reserved")


func test_the_territory_header_counts_the_cells_of_the_table() -> void:
	for g: BCampaignSession in [_won(), _lost("hq")]:
		var s := _mount(g)
		var cell: int = 0
		var retaken: int = 0
		for id in s.cells:
			match (s.cells[id] as Label).text:
				"CELL":
					cell += 1
				"RETAKEN":
					retaken += 1
		assert_true(s.territory_head.text.begins_with("%d of %d" % [cell, s.cells.size()]), s.territory_head.text)
		assert_true(s.territory_legend.text.begins_with("CELL %d    RETAKEN %d" % [cell, retaken]), s.territory_legend.text)


func test_the_form_and_the_sticky_show_one_copy_number() -> void:
	var s := _mount(_lost("hq"))
	assert_eq(s.copy_label_form.text, s.copy_label_sticky.text)
	assert_eq(s.copy_label_form.text, s.copy_text())


func test_the_field_boxes_are_four_strip_boxes_and_four_below_and_the_footer() -> void:
	var s := _mount(_won())
	var below: int = 0
	var strip: int = 0
	for n in s.fields:
		if int(n) >= 5:
			below += 1
		else:
			strip += 1
	assert_eq(strip, 4)
	assert_eq(below, 4)
	assert_not_null(s.sign_label, "the footer line signs")


func test_the_papers_keep_clear_of_the_hud_the_stamp_of_the_signature_and_the_crew_mark_of_the_column() -> void:
	for g: BCampaignSession in [_won(), _lost("hq")]:
		var s := _mount(g)
		await get_tree().process_frame
		assert_false(s.hud_rect().intersects(s.sheet_rect()), "the sheet starts below the HUD bar")
		assert_false(s.stamp.get_global_rect().intersects(s.sign_label.get_global_rect()), "the stamp stays off the signature")
		assert_true(s.sheet_rect().grow(UiTheme.SP_XS).encloses(s.stamp.get_global_rect()), "the stamp is inside the sheet")
	assert_true(BEndScreen.CREW_MARK.end.x + BEndScreen.CLEAR_COLUMN <= BEndScreen.COLUMN_X, "the crew mark clears the column")
	var s2 := _mount(_won())
	await get_tree().process_frame
	var mark: Control = s2.deface.get_node("CrewMark")
	var page: Label = null
	var all: Array = []
	_walk(s2.attachment, all)
	for n in all:
		if n is Label and (n as Label).text == "page 2 of 2":
			page = n
	assert_not_null(page)
	assert_false(mark.get_global_rect().intersects(page.get_global_rect()), "page 2 of 2 stays visible")


func before_all() -> void:
	TakeoverFightConfig.proto_replay = true  # PTB1 CB28: the golden moves were recorded under the prototype draw rule


func after_all() -> void:
	TakeoverFightConfig.proto_replay = false
