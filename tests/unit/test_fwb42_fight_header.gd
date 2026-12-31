extends GutTest
## FWB42 (art NF28, designer "1C"): the four-wedge fight header and the wordless legend. The shrink rule over every enemy name in the content (one
## line, size per rule), the tape growing with the signature word, the turn tab and the ring reading the fight state, the legend without text.

const SLACK := 1.5   ## px of advance the kit's PIL sums and Godot's glyph advances may differ by


var _c: FwContent = null


func before_all() -> void:
	_c = FwContent.shared()


func _header() -> FwFightHeader:
	var h := FwFightHeader.new()
	add_child_autofree(h)
	h.setup(1280.0)
	return h


func test_the_shrink_rule_holds_for_every_enemy_name() -> void:
	var nm: Dictionary = FwFightHeader.params()["name"]
	var mx: float = float(nm["shrink"]["max_advance_w"])
	var known: Dictionary = nm["shrink"]["advance_w_at_44"]
	var seen: int = 0
	for id: String in _c.enemies.keys():
		var e: FwEnemyData = _c.enemies[id]
		var text: String = ContentText.t(e, "display_name")
		var fit: Dictionary = FwFightHeader.name_fit(text)
		var w44: float = FwFightHeader.advance(text, FwKit.font_for("Anton"), float(nm["size_px"]), float(nm["track_px"]))
		if known.has(text):
			assert_almost_eq(w44, float(known[text]), SLACK, "%s advances as the kit measured it" % text)
		if w44 <= mx:
			assert_eq(int(fit["size"]), int(nm["size_px"]), "%s fits at 44" % text)
		else:
			assert_eq(int(fit["size"]), int(floor(float(nm["size_px"]) * mx / w44)), "%s shrinks by the rule" % text)
			assert_almost_eq(float(fit["track"]), float(nm["track_px"]) * float(fit["size"]) / float(nm["size_px"]), 0.001)
		assert_lte(float(fit["advance"]), mx + 1.0, "%s is one line within the name box" % text)
		assert_gte(int(fit["size"]), int(nm["shrink"]["min_size_px"]), "%s stays above the floor" % text)
		seen += 1
	assert_gt(seen, 10, "the content's enemies were checked")
	assert_eq(int(FwFightHeader.name_fit("QUARANTINE WARDEN")["size"]), 38, "the longest name reads 38 px")


func test_the_name_is_one_label_line_at_the_rule_size() -> void:
	var h: FwFightHeader = _header()
	h.show_state("QUARANTINE WARDEN", 12, 3, "JAM")
	var lb: Label = h.name_label()
	assert_eq(lb.text, "QUARANTINE WARDEN")
	assert_eq(lb.label_settings.font_size, 38 * FwFightHeader.SUPERSAMPLE)
	assert_eq(lb.autowrap_mode, TextServer.AUTOWRAP_OFF)
	assert_lt(lb.get_line_count(), 2, "one line")
	h.show_state("AUTOCLAVE", 1, 6, "")
	assert_eq(lb.label_settings.font_size, 44 * FwFightHeader.SUPERSAMPLE)


func test_the_tape_grows_with_the_signature_word() -> void:
	var tp: Dictionary = FwFightHeader.params()["tape"]
	var last: float = 0.0
	for sig: String in ["JAM", "MARK", "VIRUS", "TOXIN", "CORRODE", "WEAKENED"]:
		var n: int = FwFightHeader.tape_cells(sig)
		assert_gte(n, 4)
		assert_eq(FwFightHeader.tape_width(sig), 52.0 + 18.0 * n, "%s: W = 52 + 18 n" % sig)
		assert_lte(FwFightHeader.tape_width(sig), 178.0 + 0.1, "no signature needs more than 7 cells")
	assert_gt(FwFightHeader.tape_width("WEAKENED"), FwFightHeader.tape_width("JAM"), "a longer word, a longer tape")
	assert_eq(FwFightHeader.tape_width("JAM"), float(tp["size_px"][0]) + 18.0 * 3.0, "the short word sits on the 4 cell floor (70 + 54)")
	var h: FwFightHeader = _header()
	h.show_state("AUTOCLAVE", 1, 6, "JAM")
	var short_w: float = h.tape_node().size.x
	h.show_state("AUTOCLAVE", 1, 6, "WEAKENED")
	assert_gt(h.tape_node().size.x, short_w, "the node grows with the word")
	assert_eq(h.tape_word().text, "WEAKENED")
	h.show_state("AUTOCLAVE", 1, 6, "")
	assert_false(h.tape_node().visible, "no signature, no tape")


func test_the_tab_and_the_ring_read_the_fight_state() -> void:
	var h: FwFightHeader = _header()
	h.show_state("STERILE FIELD", 3, 6, "CORRODE")
	assert_eq(h.tab_number().text, "3")
	assert_eq(h.ring_number().text, "6")
	var one_digit: float = h.tab_node().size.x
	h.show_state("STERILE FIELD", 12, 3, "CORRODE")
	assert_eq(h.tab_number().text, "12")
	assert_eq(h.ring_number().text, "3")
	assert_gte(h.tab_node().size.x, one_digit, "a two-digit turn never narrows the tab")
	assert_eq(h.ring_texture().texture, FwKit.texture("fight_header/ring_f3@2x.png"), "the ring shows 3 bright arcs")
	assert_almost_eq(h.tab_node().rotation_degrees, -3.0, 0.001)
	assert_eq(FwFightHeader.ring_frame(9), 6, "a count past six reads as the full ring")


func test_the_fight_screen_hands_the_header_the_real_state() -> void:
	var scr: FwFightScreen = (load("res://scenes/fw/fw_fight.tscn") as PackedScene).instantiate() as FwFightScreen
	add_child_autofree(scr)
	await get_tree().process_frame
	scr.start(FwFightController.start("sterile", 1, "virus", "block", PackedStringArray(), null, {}))
	var s: FwState = scr.controller.state
	var d: Dictionary = scr.hud_data()
	assert_eq(int(d["turn"]), s.turn)
	assert_eq(int(d["corp_wedges"]), s.owned("C"))
	var hd: FwFightHeader = scr.view.header
	assert_eq(hd.shown["turn"], s.turn)
	assert_eq(hd.shown["corp"], s.owned("C"))
	assert_eq(hd.ring_number().text, str(s.owned("C")))
	assert_eq(hd.name_label().text, String(d["enemy_name"]))


func test_the_legend_is_wordless_and_has_four_rows() -> void:
	var lg := FwFightLegend.new()
	add_child_autofree(lg)
	lg.setup(1280.0)
	var labels: int = 0
	var stack: Array[Node] = [lg]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Label or n is RichTextLabel or n is Button:
			labels += 1
		stack.append_array(n.get_children())
	assert_eq(labels, 0, "no text anywhere in the legend")
	assert_eq(lg.get_child_count(), 8, "a tail and a head picto for each of the four rows")
	var rows: Array = FwFightHeader.params()["legend"]["rows"]
	assert_eq(rows.size(), 4)
	var pts: Dictionary = lg.arrow_points(rows[0])
	var barbs: Array[Vector2] = pts["barbs"]
	assert_eq(barbs.size(), 3)
	assert_almost_eq(barbs[0].distance_to(barbs[1]), float(rows[0]["arrow"]["head_len_px"]), 0.001, "the barbs are head_len long")
	for c in lg.get_children():
		assert_not_null((c as TextureRect).texture, "a picto is loaded")
