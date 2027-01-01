extends GutTest
## VP1P: the panel pictograms (bench assist classes, Autoclave boss panel) draw every key without error at row size and sheet size, the
## keys are the kit's own (none of the talent keys), and the class map covers the four bench classes.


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


func test_ten_keys_and_no_clash_with_the_talent_kit() -> void:
	assert_eq(PanelPictograms.KEYS.size(), 10)
	for k in PanelPictograms.KEYS:
		assert_true(PanelPictograms.has_key(k), k)
		assert_true(String(k).begins_with(PanelPictograms.PREFIX))
		assert_false(TalentPictograms.has_key(k), k + " is not a talent key")
	assert_false(PanelPictograms.has_key("tal_DAMAGE"))


func test_class_keys_cover_the_four_bench_classes() -> void:
	for cls in [BenchAssist.CLS_SAPPER, BenchAssist.CLS_HACKER, BenchAssist.CLS_GUNNER, BenchAssist.CLS_FIXER]:
		assert_true(PanelPictograms.has_key(PanelPictograms.class_key(String(cls))), String(cls))
	assert_eq(PanelPictograms.class_key("NOPE"), "")


func test_every_key_draws_at_row_size_and_sheet_size() -> void:
	var c: Canvas = _canvas(func(ci: CanvasItem) -> void:
		for k in PanelPictograms.KEYS:
			PanelPictograms.draw(ci, k, Rect2(10.0, 10.0, 12.0, 12.0), Palette.INK, Palette.PAPER)
			PanelPictograms.draw(ci, k, Rect2(40.0, 40.0, 192.0, 192.0), Palette.INK, Palette.PAPER, 0.8, 1.0)
			PanelPictograms.draw(ci, k, Rect2(40.0, 40.0, 48.0, 48.0), Palette.PAPER, Palette.INK, 1.0, 4.0)
		PanelPictograms.draw(ci, "nope", Rect2(0.0, 0.0, 20.0, 20.0), Palette.INK, Palette.PAPER))
	await wait_frames(2)
	assert_true(c.ran, "drew")
