extends GutTest
## ENT1 (designer 2026-11-29: art-pass makes the art new items need): the "entrench" doctrine motif. The cell doctrine
## b_cell_doctrine_entrench maps to the motif "entrench", the kit lists it, and its pictogram (and a wedge carrying it) draws.


class Canvas:
	extends Control
	var fn: Callable = Callable()
	var ran: bool = false

	func _draw() -> void:
		if fn.is_valid():
			fn.call(self)
			ran = true


func test_entrench_doctrine_maps_to_its_motif() -> void:
	assert_eq(HqStickerKit.motif_key("b_cell_doctrine_entrench"), "entrench")
	assert_true(HqStickerKit.MOTIFS.has("entrench"))
	for k in ["discipline", "ghost", "hardline", "leak", "open_source", "scorched"]:
		assert_true(HqStickerKit.MOTIFS.has(k), k + " is kept")
	assert_false(TalentPictograms.has_key("entrench"), "a doctrine motif, not a talent pictogram")


func test_entrench_motif_and_wedge_draw() -> void:
	var c := Canvas.new()
	c.size = Vector2(300.0, 300.0)
	c.fn = func(ci: Canvas) -> void:
		HqStickerKit.motif(ci, "entrench", Rect2(Vector2(10.0, 10.0), Vector2(40.0, 40.0)), Palette.INK, Palette.PAPER)
		HqStickerKit.motif(ci, "entrench", Rect2(Vector2(60.0, 10.0), Vector2(20.0, 20.0)), Palette.INK, Palette.PAPER, 0.55)
		var poly: PackedVector2Array = HqStickerKit.doctrine_wedge(ci, Vector2(150.0, 200.0), 60.0, 110.0, 0.0, 50.0,
			"b_cell_doctrine_entrench", Palette.CRT_AMBER)
		assert_gt(poly.size(), 3, "the wedge has an outline")
	add_child_autofree(c)
	c.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_true(c.ran, "the canvas drew")
