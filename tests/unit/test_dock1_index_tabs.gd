extends GutTest
## DOCK1: the index-tab dock layout (NbTabSlide): the tabs stick out of the right edge by PEEK parked and PEEK + HOVER_PULL hovered, never
## overlap, ride the book's edge while it slides, and the book is fully off screen at t = 0 and in place at t = 1.

const SCREENS: Array[Vector2] = [Vector2(1920.0, 1080.0), Vector2(1280.0, 720.0)]


func test_parked_and_hovered_stick_out_by_the_constants() -> void:
	for s in SCREENS:
		for slot in NbTabSlide.TABS.size():
			assert_almost_eq(s.x - NbTabSlide.tab_rect(slot, s).position.x, NbTabSlide.PEEK, 0.001)
			assert_almost_eq(s.x - NbTabSlide.tab_rect(slot, s, 0.0, true).position.x, NbTabSlide.PEEK + NbTabSlide.HOVER_PULL, 0.001)


func test_tabs_do_not_overlap_and_fit_the_screen() -> void:
	for s in SCREENS:
		var a: Rect2 = NbTabSlide.tab_rect(0, s)
		var b: Rect2 = NbTabSlide.tab_rect(1, s)
		assert_false(a.intersects(b), "tabs apart")
		assert_true(b.end.y <= s.y, "inside the screen")


func test_book_slides_from_off_screen_to_rest() -> void:
	for s in SCREENS:
		assert_almost_eq(NbTabSlide.book_rect(s, 0.0).position.x, s.x, 0.001)
		assert_eq(NbTabSlide.book_rect(s, 1.0), NbTabSlide.book_rest(s))
		var prev: float = s.x + 1.0
		for i in 11:
			var x: float = NbTabSlide.book_rect(s, float(i) / 10.0).position.x
			assert_true(x <= prev, "monotonic")
			prev = x


func test_tab_rides_the_book_edge_and_is_deterministic() -> void:
	var s := Vector2(1920.0, 1080.0)
	var t1: Rect2 = NbTabSlide.tab_rect(0, s, 1.0)
	assert_almost_eq(t1.end.x - NbTabSlide.RIDE_OVERLAP, NbTabSlide.book_rest(s).position.x, 0.001)
	assert_eq(NbTabSlide.tab_rect(1, s, 0.5, true), NbTabSlide.tab_rect(1, s, 0.5, true))


func test_keys_are_r_and_v_and_no_red() -> void:
	assert_eq(NbTabSlide.TABS[0]["key"], "R")
	assert_eq(NbTabSlide.TABS[1]["key"], "V")
	for t in NbTabSlide.TABS:
		var c: Color = t["color"]
		assert_false(c.r > 0.8 and c.g < 0.3 and c.b < 0.3, "no red tab")


func test_stack_avoids_hud_panels_and_reports_when_no_band_is_free() -> void:
	var s := Vector2(1920.0, 1080.0)
	var none: Array[Rect2] = []
	assert_almost_eq(NbTabSlide.stack_top(s, none), roundf(s.y * NbTabSlide.TAB_TOP_K), 0.001)
	var low: Array[Rect2] = [Rect2(s.x - 400.0, 0.0, 400.0, 400.0)]
	var top: float = NbTabSlide.stack_top(s, low)
	assert_true(top >= 400.0 and top + NbTabSlide.stack_h() <= s.y, "stack moved below the panel")
	assert_true(NbTabSlide.fits(s, low))
	var wall: Array[Rect2] = [Rect2(s.x - 400.0, 100.0, 400.0, 900.0)]
	assert_false(NbTabSlide.fits(s, wall), "no free band: the host keeps reserve_px free")
	assert_true(NbTabSlide.reserve_px() >= NbTabSlide.PEEK + NbTabSlide.HOVER_PULL)


func test_hover_pulls_out_and_lifts() -> void:
	var s := Vector2(1920.0, 1080.0)
	var a: Rect2 = NbTabSlide.tab_rect(0, s)
	var b: Rect2 = NbTabSlide.tab_rect(0, s, 0.0, true)
	assert_true(b.position.x < a.position.x - NbTabSlide.HOVER_PULL + 0.5)
	assert_true(b.position.y < a.position.y)
	assert_true(NbTabSlide.PEEK >= 90.0 and NbTabSlide.KEY_PX >= 28)


## Build PHB4: a left-edge tab is the right-edge tab mirrored (scale.x = -1); `mirrored` counter-flips its text, so the
## letter and the word are never drawn mirror-image, the letter tilts with the mirrored sticker, and the word reads top to bottom.
func test_mirrored_tab_text_reads_the_right_way_round() -> void:
	var flip := Transform2D(Vector2(-1.0, 0.0), Vector2(0.0, 1.0), Vector2.ZERO)
	var tilt: float = deg_to_rad(NbTabSlide.STICKER_TILT_DEG)
	for rot: float in [tilt, tilt + PI * 0.5]:
		var a: float = NbIndexTab.text_rot_mirrored(rot)
		var local := Transform2D(a, Vector2(-1.0, 1.0), 0.0, Vector2.ZERO)
		var total: Transform2D = flip * local
		assert_gt(total.determinant(), 0.0, "text is not mirror-image (rot %.2f)" % rot)
		# the text runs along the mirrored line of the right-edge text, in its reading direction (letter left to right,
		# word top to bottom)
		var right_edge: Vector2 = Vector2.RIGHT.rotated(rot)
		var mirror_line := Vector2(-right_edge.x, right_edge.y)
		var shown: Vector2 = total.basis_xform(Vector2.RIGHT)
		assert_almost_eq(absf(shown.dot(mirror_line)), 1.0, 0.001, "along the mirrored line (rot %.2f)" % rot)
		if absf(rot) < PI * 0.25:
			assert_gt(shown.x, 0.0, "the letter reads left to right")
		else:
			assert_gt(shown.y, 0.0, "the word reads top to bottom")
	var tab := NbIndexTab.new(1)
	tab.mirrored = true
	assert_true(tab.mirrored)
	tab.free()
