extends GutTest
## NF44P (art NF44): the guide tape and arrow, the bench assist sheet and the boss marks drawn from the kit. The rules stay where they were: the guide's steps
## are still forced and pulse (test_fwb36_guide), the assists gate on the rules (test_fwb37_boss); this checks the new look reads the same data, no label is
## clipped (the text blocks fit their rooms), the tallies are the uses left, a used sticker is grey and disabled, and the marks read the board.

const SCENE := "res://scenes/fw/fw_fight.tscn"
const BENCH: Array = ["GUNNER", "SAPPER", "HACKER", "FIXER"]


func _screen(enemy: String, held: Array, bench: Array, bound: bool = false) -> FwFightScreen:
	var scr: FwFightScreen = (load(SCENE) as PackedScene).instantiate()
	scr.bound = bound
	add_child_autofree(scr)
	await get_tree().process_frame
	scr.start(FwFightController.start(enemy, 3 if enemy != "training" else 1, "virus", "block", PackedStringArray(), null, {"held": held, "bench": bench}))
	return scr


func test_the_guide_note_fits_every_line_of_the_guide_and_sits_in_its_rect() -> void:
	var scr: FwFightScreen = await _screen("training", [], [])
	var g: FwGuideOverlay = scr.guide
	assert_true(g.sticker.visible)
	assert_true(g.skip_button.visible)
	assert_eq(g.sticker.get_rect(), g.from_rect, "the hit area is the note's rect")
	for at: String in ["wheel", "card", "send", "forecast", "taken", "corp", "defend"]:
		var rect: Rect2 = FwGuideOverlay.rect_for(at)
		for w: String in FwGuideOverlay.words():
			g.from_rect = rect
			g.line = w
			g.more = true
			g._build_sticker()
			assert_lte(g.text_node.height(), g.text_room + 0.01, "'%s' fits the %s note" % [w, at])
			assert_gte(g.text_node.px, FwGuideOverlay.MIN_PX, "the shrunk text stays readable")
	var sk: Rect2 = FwGuideOverlay.SKIP_RECT
	assert_true(Rect2(Vector2.ZERO, FwFightView.FRAME).encloses(sk), "SKIP GUIDE is on the screen")


func test_a_refused_move_swaps_the_arrow_to_the_hot_pen_and_the_next_line_cools_it() -> void:
	var scr: FwFightScreen = await _screen("training", [], [])
	var g: FwGuideOverlay = scr.guide
	var cool: Texture2D = g._shaft.texture
	assert_gte(g._shaft.points.size(), 2, "the shaft is drawn")
	scr._on_send_it()
	assert_true(g.pulsing)
	assert_ne(g._shaft.texture, cool, "the hot shaft")
	assert_gt(g._shaft.width, 0.0)
	g.show_moment(g._seq, "another moment", g._tip_for, g._over_for)
	assert_false(g.pulsing)
	assert_eq(g._shaft.texture, cool, "a new moment cools the pen")


func test_the_assist_sheet_has_one_sticker_per_class_with_the_uses_left_as_tally() -> void:
	var scr: FwFightScreen = await _screen("autoclave", [], BENCH)
	var v: FwFightView = scr.view
	assert_true(v.assist_panel.visible)
	assert_eq(v.assist_buttons.keys().size(), 4)
	var rows: Array[Dictionary] = FwBossModel.assist_rows(scr.controller.state, scr.controller.content)
	for r: Dictionary in rows:
		var b: Button = v.assist_buttons[String(r["cls"])]
		var tally: Node = b.find_child("tally_*", true, false)
		assert_not_null(tally, "uses left are drawn")
		assert_eq(tally.name, "tally_%d" % clampi(int(r["left"]), 1, 5))
		assert_eq(b.disabled, int(r["left"]) <= 0 or not bool(r["any"]), "gated by the rules")
		assert_eq(b.tooltip_text, "", "no grey box of the engine")
		var does := b.find_child("Does", true, false) as FwNf44Text
		assert_eq(does.text, FwBossModel.NO_WEDGE if String(r["why"]) == "no_wedge" else FwBossModel.brief_of(String(r["cls"]), scr.controller.content.cfg))
		assert_lt(does.position.x + does.line_w(), (tally as Control).position.x, "clear of the tally")
		assert_lte(does.position.y + does.height(), b.size.y, "on its sticker")
	assert_lte(v.assist_hint.height(), 30.01, "the hint fits its room")


func test_a_used_assist_is_grey_without_a_tally_and_the_hint_fits_a_long_line() -> void:
	var scr: FwFightScreen = await _screen("autoclave", [], BENCH)
	var v: FwFightView = scr.view
	scr.controller.state.as_left["FIXER"] = 0
	scr.controller.changed.emit()
	var b: Button = v.assist_buttons["FIXER"]
	assert_true(b.disabled)
	assert_null(b.find_child("tally_*", true, false), "a used sticker has no tally")
	assert_not_null(b.find_child("plate_used", true, false))
	scr._on_assist_picked("SAPPER")
	var longest: String = FwBossModel.line_of("SAPPER")
	assert_lte(v.assist_hint.height(), 30.01, "'%s' fits" % longest)
	assert_gte(v.assist_hint.px, FwFightView.ASSIST_HINT_MIN_PX)


func test_boss_marks_read_the_board_and_the_sealed_tag_holds_its_word() -> void:
	var scr: FwFightScreen = await _screen("autoclave", ["B3"], BENCH)
	var o: FwFightOverlay = scr.view.overlay
	var mk: Dictionary = FwBossModel.marks(scr.controller.state, scr.controller.content)
	assert_eq(o.bars, Array(mk["bars"]).map(func(x: Variant) -> int: return int(x)))
	assert_eq(o.sealed.keys().size(), (mk["sealed"] as Dictionary).size())
	var md: Dictionary = FwFightOverlay.marks_data()
	assert_gte(float(md["barrier"]["tag"]["text"]["px"]), float(md["cap_min_px"]), "the BARRIER word's size is at least the kit's cap floor")
	var wide: Vector2 = FwFightOverlay.seal_tag_size("SEALED 99")
	var t: Dictionary = md["sealed"]["tag"]["text"]
	var w: float = FwNf44.font("ShareTechMono-Regular").get_string_size("SEALED 99", HORIZONTAL_ALIGNMENT_LEFT, -1, int(t["px"])).x
	assert_gte(wide.x, float(md["sealed"]["tag"]["pad"]) * 2.0 + float(t["x_from_body_left"]) + w, "no word runs out of its tag")
	o.sealed = {2: 3, 7: 1}
	o.bars.assign([3, 9])
	o.queue_redraw()
	await get_tree().process_frame
	assert_not_null(FwNf44.tex("boss_marks", "veil_hatch"))
	assert_not_null(FwNf44.tex("boss_marks", "barrier_rule"))
