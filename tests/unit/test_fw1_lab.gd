extends GutTest
## FW1 (tier fast): the four-wedge look lab loads the PK1 kit and builds the FORTIFY card and the wheel from it, no errors;
## the wedge drips follow the kit's root rule (rooted on the paint, stop line inside the die-cut paper, length >= the kit minimum).


func test_kit_loads() -> void:
	assert_false(FwKit.params().is_empty(), "port_params.json")
	assert_false(FwKit.card("FORTIFY").is_empty(), "FORTIFY layout")
	for s in FwKit.STILLS:
		assert_eq((FwKit.still_state(s).get("wedges", []) as Array).size(), 12, "12 wedges in %s" % s)


func test_card_builds_from_kit() -> void:
	var v := FwCardView.new()
	add_child_autofree(v)
	assert_true(v.build("FORTIFY"))
	assert_eq(v.size, Vector2(288, 288))
	for k in ["art", "number", "leaf", "title", "mark", "cost"]:
		assert_false(v.element(k).is_empty(), "element %s" % k)
	assert_false(v.build("NO_SUCH_CARD"))


func test_card_stacks_kit_layers_in_z_order() -> void:
	var v := FwCardView.new()
	add_child_autofree(v)
	assert_true(v.build("FORTIFY"))
	var roles: Array[String] = v.z_roles()
	assert_gt(roles.find("die_cut"), roles.find("shadow"), "die cut above the shadow")
	assert_gt(roles.find("sticker_body"), roles.find("die_cut"), "body above the die cut")
	assert_not_null(FwKit.card_layer("FORTIFY", "die_cut"), "layer SVG loads")


func test_svg_text_reads_positions_and_skips_clipped_highlights() -> void:
	var svg := "<svg><g transform=\"translate(10,20)\"><text x=\"5\" y=\"6\" text-anchor=\"middle\" font-size=\"12\" fill=\"#fff\">AB</text>" \
			+ "<g clip-path=\"url(#c)\"><text x=\"0\" y=\"0\" fill=\"#fff\">HI</text></g></g></svg>"
	var items: Array[Dictionary] = FwSvgText.parse(svg)
	assert_eq(items.size(), 1, "the clipped highlight is skipped")
	assert_eq(String(items[0]["text"]), "AB")
	assert_eq((items[0]["xf"] as Transform2D).origin, Vector2(10, 20))


func test_pen_layer_builds_marks_for_forecast_still() -> void:
	var v := FwWheelView.new()
	add_child_autofree(v)
	assert_true(v.build("idle"))
	assert_gt(v.pen_mark_count(), 0, "idle carries forecast pen strokes")


func test_wheel_builds_and_drips_follow_rule() -> void:
	var v := FwWheelView.new()
	add_child_autofree(v)
	assert_true(v.build("idle"))
	var ours: int = 0
	for w: Dictionary in FwKit.still_state("idle")["wedges"]:
		if String(w["side"]) == "ours":
			ours += 1
	assert_eq(v.baked_count(), ours)
	var per: int = int(FwKit.f(["drips", "count_per_wedge"], 6.0))
	assert_gt(v.drip_count(), 0)
	assert_lte(v.drip_count(), ours * per)
	var min_len: float = FwKit.f(["drips", "min_length_px"], 3.0)
	for d: Dictionary in v.drips():
		assert_gte(float(d["length"]), min_len)
		assert_gt((d["stop"] as Vector2).y, (d["root"] as Vector2).y)
		assert_eq((d["stop"] as Vector2).x, (d["root"] as Vector2).x)
	assert_false(v.build("no_such_still"))
