extends GutTest
## PTT8 (designer 2026-11-30, "Ship it" for PTT7): the approved talent wheel look is in the game. Every tag of the wheel config has a
## sticker colour (data, validated), an untagged talent is black, the icon is ink on pink / purple / teal / green and paper on black,
## and the dashed guide, the D sticker, the core sticker and the seam highlighter draw without error.


class Canvas:
	extends Control
	var fn: Callable = Callable()
	var ran: bool = false

	func _draw() -> void:
		if fn.is_valid():
			fn.call(self)
			ran = true


func _canvas(fn: Callable) -> Canvas:
	var c := Canvas.new()
	c.size = Vector2(400.0, 300.0)
	c.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	c.fn = fn
	add_child_autofree(c)
	c.queue_redraw()
	return c


func test_every_config_tag_has_a_colour() -> void:
	var cfg: BTalentWheelConfigData = BTalentWheelConfigData.shipped()
	assert_eq(cfg.validate().size(), 0, "the shipped config validates")
	for t in cfg.tags:
		assert_true(cfg.tag_colors.has(t), "colour for " + t)
	assert_eq(cfg.tag_colors.size(), cfg.tags.size(), "no colour for a tag the config lacks")


func test_the_tag_colour_table() -> void:
	assert_eq(TalentStickerKit.tag_fill("DAMAGE"), Palette.CELL_PINK)
	assert_eq(TalentStickerKit.tag_fill("SHRED"), Palette.CELL_PINK)
	assert_eq(TalentStickerKit.tag_fill("SNIPE"), Palette.NEON_VIOLET)
	assert_eq(TalentStickerKit.tag_fill("BOMBARD"), Palette.NEON_VIOLET)
	assert_eq(TalentStickerKit.tag_fill("SLOW"), Palette.TALENT_TEAL)
	assert_eq(TalentStickerKit.tag_fill("SUPPORT"), Palette.TALENT_TEAL)
	assert_eq(TalentStickerKit.tag_fill("MEND"), Palette.TALENT_GREEN)
	assert_eq(TalentStickerKit.tag_fill("ECON"), Palette.TALENT_GREEN)
	assert_eq(TalentStickerKit.tag_fill("BLOCK"), Palette.INK)
	assert_eq(TalentStickerKit.tag_fill("KIT"), Palette.INK)
	assert_eq(Palette.TALENT_TEAL, Color("#00B3A4"))
	assert_eq(Palette.TALENT_GREEN, Color("#19C43A"))


func test_untagged_talents_are_black() -> void:
	assert_eq(TalentStickerKit.tag_fill(""), Palette.INK)
	assert_eq(TalentStickerKit.tag_fill("NOPE"), Palette.INK)
	var k: RaidContent = RaidContent.shared()
	var untagged: int = 0
	for id in k.talents:
		if TalentWheel.tag_of(String(id), k) == "":
			untagged += 1
			assert_eq(TalentStickerKit.tag_fill(TalentWheel.tag_of(String(id), k)), Palette.INK)
	assert_gt(untagged, 0, "some talents carry no tag")


func test_icon_colour_is_the_contrast_rule() -> void:
	var cfg: BTalentWheelConfigData = BTalentWheelConfigData.shipped()
	for t in cfg.tags:
		var f: Color = TalentStickerKit.tag_fill(t)
		var want: Color = Palette.PAPER if f == Palette.INK else Palette.INK
		assert_eq(TalentStickerKit.icon_ink(f), want, "icon ink on " + t)
		# the rule picks the higher contrast of the two
		var other: Color = Palette.INK if want == Palette.PAPER else Palette.PAPER
		assert_gte(TalentStickerKit.contrast(f, want), TalentStickerKit.contrast(f, other), "higher contrast on " + t)
	assert_eq(TalentStickerKit.icon_ink(Palette.CELL_PINK), Palette.INK)


func test_bad_config_colours_are_refused() -> void:
	var bad: BTalentWheelConfigData = BTalentWheelConfigData.shipped().duplicate(true)
	bad.tag_colors = {"DAMAGE": "NOPE"}
	var e: String = ",".join(bad.validate())
	assert_true(e.contains("NOPE"), "an unknown palette token is named")
	assert_true(e.contains("has no entry"), "a tag without a colour is named")


func test_dashed_guide_stickers_and_seam_draw() -> void:
	var wedge: PackedVector2Array = HqStickerKit.wedge_outer(Vector2(100.0, 220.0), 60.0, 120.0, 0.0, 54.0)
	var die: PackedVector2Array = TalentStickerKit.die_shape(wedge, 60.0)
	var c: Canvas = _canvas(func(ci: Canvas) -> void:
		TalentStickerKit.dashed(ci, die, 2.0, 8.0, 5.0)
		TalentStickerKit.dashed(ci, PackedVector2Array(), 2.0, 8.0, 5.0)
		TalentStickerKit.shadow(ci, die)
		TalentStickerKit.body(ci, die, 60.0, Palette.CELL_PINK, true)
		TalentStickerKit.body(ci, die, 60.0, Palette.INK, false)
		var keys: Array[String] = [TalentPictograms.NEUTRAL]
		for t in TalentPictograms.TAGS:
			keys.append(TalentPictograms.key_of(t))
		for i in keys.size():
			TalentStickerKit.icon(ci, keys[i], Rect2(Vector2(10.0 + 34.0 * float(i), 10.0), Vector2(30.0, 30.0)), Palette.CELL_PINK, 1.0)
			TalentStickerKit.icon(ci, keys[i], Rect2(Vector2(10.0 + 34.0 * float(i), 50.0), Vector2(30.0, 30.0)), Palette.INK, 1.0)
		var disc := PackedVector2Array()
		for i in 48:
			disc.append(Vector2(300.0, 220.0) + Vector2.from_angle(TAU * float(i) / 48.0) * 40.0)
		TalentStickerKit.core(ci, Vector2(300.0, 220.0), 40.0, disc, "tal_DAMAGE", Rect2(Vector2(280.0, 200.0), Vector2(40.0, 40.0)), 0.62, 4.0)
		TalentStickerKit.highlighter(ci, PackedVector2Array([Vector2(150.0, 150.0), Vector2(200.0, 170.0), Vector2(250.0, 160.0)]), 7.0,
			Color(Palette.CELL_ACID, 0.9), 31))
	await get_tree().process_frame
	await get_tree().process_frame
	assert_true(c.ran, "the canvas drew")
