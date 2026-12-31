extends GutTest
## PTT3 (designer 2026-11-29: art-pass makes the art new items need): the talent pictograms, the round core sticker and the two helpers
## now live in the sticker kit. Every tag of the wheel config has a pictogram, a talent with no tag gets the neutral one (not a doctrine
## one), and the pictograms, the core sticker, the rotated tag and the pen loop draw without error.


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
	c.size = Vector2(300.0, 300.0)
	c.fn = fn
	add_child_autofree(c)
	c.queue_redraw()
	return c


func test_every_config_tag_has_a_pictogram() -> void:
	var tags: PackedStringArray = TalentWheel.cfg().tags
	assert_eq(tags.size(), 10, "the config lists ten tags")
	for t in tags:
		assert_true(TalentPictograms.TAGS.has(t), "pictogram for " + t)
		var k: String = TalentPictograms.key_of(t)
		assert_ne(k, TalentPictograms.NEUTRAL, t + " is not neutral")
		assert_true(TalentPictograms.has_key(k))
	assert_eq(TalentPictograms.TAGS.size(), tags.size(), "the kit has no tag the config lacks")


func test_untagged_talent_gets_the_neutral_pictogram() -> void:
	assert_eq(TalentPictograms.key_of(""), TalentPictograms.NEUTRAL)
	assert_eq(TalentPictograms.key_of("NOPE"), TalentPictograms.NEUTRAL)
	var k: RaidContent = RaidContent.shared()
	var untagged: int = 0
	for id in k.talents:
		if TalentWheel.tag_of(String(id), k) == "":
			untagged += 1
			assert_eq(TalentPictograms.key_of(TalentWheel.tag_of(String(id), k)), TalentPictograms.NEUTRAL)
			assert_false(HqStickerKit.MOTIFS.has(TalentPictograms.key_of("").trim_prefix("b_cell_doctrine_")), "never a doctrine motif")
	assert_gt(untagged, 0, "some talents carry no tag")


func test_pictograms_core_and_helpers_draw() -> void:
	var keys: Array[String] = [TalentPictograms.NEUTRAL]
	for t in TalentPictograms.TAGS:
		keys.append(TalentPictograms.key_of(t))
	var c: Canvas = _canvas(func(ci: Canvas) -> void:
		for i in keys.size():
			HqStickerKit.motif(ci, keys[i], Rect2(Vector2(10.0 + 24.0 * float(i % 10), 10.0 + 24.0 * float(i / 10)), Vector2(20.0, 20.0)),
				Palette.INK, Palette.PAPER)
			TalentPictograms.draw(ci, keys[i], Rect2(Vector2(10.0, 60.0), Vector2(30.0, 30.0)), Palette.INK, Palette.PAPER, 0.5)
		HqStickerKit.core_sticker(ci, Vector2(100.0, 150.0), 46.0, Palette.CELL_PINK, Palette.INK, "tal_DAMAGE")
		HqStickerKit.core_sticker(ci, Vector2(200.0, 150.0), 30.0, Palette.CELL_PINK, Palette.STICKER_DIE_CUT, "", true)
		var font: Font = Palette.display()
		var sz: Vector2 = HqStickerKit.bench_tag_size(font, "BENCH", 11)
		HqStickerKit.bench_tag_rot(ci, Vector2(100.0, 250.0), 30.0, sz, "BENCH", font, 11)
		HqStickerKit.bench_tag_rot(ci, Vector2(200.0, 250.0), 200.0, sz, "BENCH", font, 11)
		HqStickerKit.pen_loop(ci, HqStickerKit.wedge_outer(Vector2(150.0, 150.0), 50.0, 90.0, 0.0, 54.0), 3)
		HqStickerKit.pen_loop(ci, PackedVector2Array(), 1))
	await get_tree().process_frame
	await get_tree().process_frame
	assert_true(c.ran, "the canvas drew")
