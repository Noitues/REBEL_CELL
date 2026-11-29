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
