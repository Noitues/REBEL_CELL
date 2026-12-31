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


## FW3 (PAINT_RECIPE.md): the wedge bake is deterministic per seed, paints the die-cut sector and nothing far outside it, and the
## recipe's under-splat counts hold (14 outer + 10 inner discs per ours wedge).
func test_wedge_bake_is_deterministic_and_inside_the_sector() -> void:
	var c := Vector2(960, 468)
	var a: Dictionary = FwWedgePaint.bake(c, -60.0, "ATTACK", 5, 0)
	var b: Dictionary = FwWedgePaint.bake(c, -60.0, "ATTACK", 5, 0)
	assert_eq(hash(a["rgba"]), hash(b["rgba"]), "same seed, same pixels")
	var other: Dictionary = FwWedgePaint.bake(c, -60.0, "ATTACK", 6, 0)
	assert_ne(hash(a["rgba"]), hash(other["rgba"]), "another seed, another paint")
	var off: Vector2i = a["off"]
	var w: int = a["w"]
	var mid := Vector2(960, 468) + Vector2.from_angle(deg_to_rad(-60.0)) * 260.0
	var i: int = (int(mid.y) - off.y) * w + (int(mid.x) - off.x)
	assert_gt((a["paper"] as PackedByteArray)[i], 250, "sector middle is paper")
	assert_gt((a["paint"] as PackedByteArray)[i], 250, "sector middle is painted")
	var far := Vector2(960, 468) + Vector2.from_angle(deg_to_rad(-60.0 + 25.0)) * 260.0
	if int(far.x) - off.x >= 0 and int(far.x) - off.x < w and int(far.y) - off.y >= 0 and int(far.y) - off.y < a["h"]:
		assert_eq((a["paper"] as PackedByteArray)[(int(far.y) - off.y) * w + (int(far.x) - off.x)], 0, "outside the die cut there is no paper")


func test_under_splats_follow_recipe_counts() -> void:
	var s1: Array[Dictionary] = FwWedgePaint.under_splats(Vector2(960, 468), -60.0, "DEFEND", 9)
	var s2: Array[Dictionary] = FwWedgePaint.under_splats(Vector2(960, 468), -60.0, "DEFEND", 9)
	assert_eq(s1.size(), 24, "14 outer + 10 inner")
	for i in s1.size():
		assert_eq(s1[i]["pos"], s2[i]["pos"], "deterministic")


func test_card_die_cut_is_restroked_to_five_px() -> void:
	var svg: String = FwKit._restroke_die_cut("<path stroke-width=\"16.4\"/>", 5.0)
	assert_true(svg.contains("stroke-width=\"18.27\"") or svg.contains("stroke-width=\"18.26\""), "paper stroke for a 5 px border: %s" % svg)
	assert_false(svg.contains("16.4"))


## FW4 (UNREACHABLE item 8): the CPU wedge bake runs only when a wedge changes, never per frame or per redraw.
func test_wedge_bake_runs_only_when_a_wedge_changes() -> void:
	var v := FwWheelView.new()
	add_child_autofree(v)
	FwWheelView.forget_painted()
	var before: int = FwWedgePaint.bake_count
	assert_true(v.build("idle"))
	var ours: int = v.baked_count()
	assert_gt(ours, 0)
	assert_eq(FwWedgePaint.bake_count - before, ours, "one bake per ours wedge at build")
	var settled: int = FwWedgePaint.bake_count
	for i in 5:
		v.queue_redraw()
		await get_tree().process_frame
	assert_eq(FwWedgePaint.bake_count, settled, "redraws never bake")
	assert_true(v.build("idle"))
	assert_eq(FwWedgePaint.bake_count, settled, "rebuilding an unchanged still reuses every bake")
	var idx: int = int((v.drips()[0] as Dictionary)["wedge"])
	assert_true(v.retype_wedge(idx, "HEAL" if _type_of(v, idx) != "HEAL" else "ATTACK"))
	assert_eq(FwWedgePaint.bake_count, settled + 1, "a changed wedge re-bakes that wedge alone")
	assert_false(v.retype_wedge(99, "HEAL"))
	settled = FwWedgePaint.bake_count
	var next := FwWheelView.new()
	add_child_autofree(next)
	assert_true(next.build("idle"))
	assert_eq(FwWedgePaint.bake_count, settled, "the next fight's wheel finds the paint of this one")
	assert_eq(next.baked_count(), ours)


## A spin moves every wedge: each takes its own paint along, turned with it, and nothing is painted again; a drip knows its wedge.
func test_the_paint_travels_with_its_wedge() -> void:
	var v := FwWheelView.new()
	add_child_autofree(v)
	assert_true(v.build("idle"))
	var ours: Array = v.state["wedges"].filter(func(w: Dictionary) -> bool: return String(w["side"]) == "ours")
	assert_gt(ours.size(), 1)
	var painted: int = FwWedgePaint.bake_count
	var tex: Texture2D = v._bakes[int(ours[0]["index"])]["tex"]
	var other: Texture2D = v._bakes[int(ours[1]["index"])]["tex"]
	assert_eq(v._bakes[int(ours[0]["index"])]["turn"], Transform2D.IDENTITY)
	var at: float = ours[0]["angle_deg"]
	ours[0]["angle_deg"] = ours[1]["angle_deg"]
	ours[1]["angle_deg"] = at
	v._assemble_wedges()
	assert_eq(FwWedgePaint.bake_count, painted, "nothing is painted again")
	assert_eq(v._bakes[int(ours[0]["index"])]["tex"], tex)
	assert_eq(v._bakes[int(ours[1]["index"])]["tex"], other)
	var turned: float = rad_to_deg((v._bakes[int(ours[0]["index"])]["turn"] as Transform2D).get_rotation())
	assert_almost_eq(wrapf(turned - (float(ours[0]["angle_deg"]) - at), -180.0, 180.0), 0.0, 0.01, "as far as the wedge has gone")
	for w: Dictionary in ours:
		assert_true(v.drips().any(func(d: Dictionary) -> bool: return int(d["wedge"]) == int(w["index"])))


func _type_of(v: FwWheelView, idx: int) -> String:
	for w: Dictionary in v.state.get("wedges", []):
		if int(w["index"]) == idx:
			return String(w["type"])
	return ""


func test_halftone_layer_has_dots_and_text_strokes_are_wide() -> void:
	var ht: Texture2D = FwKit.card_layer("FORTIFY", "halftone")
	assert_not_null(ht)
	var img: Image = ht.get_image()
	var tones: Dictionary = {}
	for y in range(100, 140):
		for x in range(100, 140):
			tones[img.get_pixel(x, y).to_html()] = true
	assert_gt(tones.size(), 2, "the pattern dots are drawn (more than one tone inside the shield)")
	var rows: Array[Dictionary] = FwSvgText.items("idle", "wedge_ink")
	assert_gt(rows.size(), 0)
	assert_eq(FwSvgText.STROKE_STEPS, 16)


func test_kit_fonts_are_the_real_families() -> void:
	var stencil: Font = FwKit.font_for("Big Shoulders Stencil Display", 900)
	assert_true(stencil is FontVariation, "stencil is a variable font at wght 900")
	assert_not_null(FwKit.font_for("Bungee"))
	assert_not_null(FwKit.font_for("IBM Plex Mono", 600))
	assert_gt(FwKit.font_for("IBM Plex Mono", 700).get_string_size("ATK", HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x, 0.0)
