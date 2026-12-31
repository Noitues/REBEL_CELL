extends GutTest
## DOCK2: the index-tab dock (NbTabSlide / NbIndexTab): two overlapping tabs at the top right of every screen, the notebook off screen at
## t = 0 and open and upright (the open rect) at t = 1, and no marbled book edge.

## The game's logical frame (project viewport; 1920 x 1080 is this scaled 1.5x by the stretch).
const SCREENS: Array[Vector2] = [Vector2(1280.0, 720.0)]


func test_anchor_is_top_right_on_both_screens() -> void:
	for s in SCREENS:
		var d: Rect2 = NbTabSlide.dock_rect(s)
		assert_almost_eq(d.position.y, NbTabSlide.TOP_INSET, 0.001, "hangs from the screen's top edge, inside the bar")
		assert_almost_eq(d.end.y, NbTabSlide.TOP_INSET + NbTabSlide.PEEK + NbTabSlide.EDGE_PEEK, 0.001, "parked peek under the marbled edge")
		assert_almost_eq(d.end.x, s.x - NbTabSlide.RIGHT_MARGIN, 0.001, "right margin")
		assert_gt(d.position.x, s.x * 0.5, "in the right half")
		assert_lte(d.end.y, HudBar.BAND_HEIGHT, "the whole parked dock fits the bar's height")
		assert_lt(d.size.x, s.x * 0.2, "a small corner")


func test_tabs_overlap_and_hover_pulls_out() -> void:
	for s in SCREENS:
		var a: Rect2 = NbTabSlide.tab_rect(0, s)
		var b: Rect2 = NbTabSlide.tab_rect(1, s)
		assert_true(a.intersects(b), "tabs overlap")
		assert_almost_eq(a.end.x - b.position.x, NbTabSlide.TAB_OVERLAP, 0.001)
		assert_lt(a.position.x, b.position.x, "roster left of archive")
		assert_almost_eq(NbTabSlide.tab_rect(1, s, 0.0, true).end.y - b.end.y, NbTabSlide.HOVER_PULL, 0.001)
		assert_lte(NbTabSlide.tab_rect(1, s, 0.0, true).end.y, HudBar.BAND_HEIGHT, "hovered it still fits the bar")


func test_transform_off_screen_at_zero_and_open_rect_at_one() -> void:
	for s in SCREENS:
		for c in NbTabSlide.book_corners(s, 0.0):
			assert_lte(c.y, NbTabSlide.TOP_INSET + NbTabSlide.EDGE_PEEK + 0.001, "parked: the notebook is above the screen but for its edge strip")
		var p0: Dictionary = NbTabSlide.book_pose(s, 0.0)
		assert_eq(p0["pivot"], NbTabSlide.anchor(s), "t=0 at the corner anchor")
		var rest := Rect2(Vector2(s.x * 0.3, s.y * 0.1), Vector2(s.x * 0.5, s.y * 0.7))
		var p1: Dictionary = NbTabSlide.book_pose(s, 1.0, rest)
		assert_almost_eq(float(p1["rot"]), 0.0, 0.0001, "upright when open")
		assert_eq(NbTabSlide.book_rect(s, 1.0, rest), rest)
		assert_eq(NbTabSlide.book_rect(s, 1.0), NbTabSlide.closed_rest(NbTabSlide.book_rest(s)))
		var prev_rot: float = 10.0
		for i in 11:
			var rot: float = NbTabSlide.book_pose(s, float(i) / 10.0)["rot"]
			assert_true(rot <= prev_rot + 0.0001, "turns monotonically")
			prev_rot = rot


func test_tabs_do_not_move_for_screens_or_open_book() -> void:
	var s := Vector2(1280.0, 720.0)
	var panel: Array[Rect2] = [Rect2(s.x - 400.0, 0.0, 400.0, 400.0)]
	assert_eq(NbTabSlide.tab_rect(0, s, 0.5, false, panel), NbTabSlide.tab_rect(0, s))
	assert_eq(NbTabSlide.tab_riding(1, s, 100.0, panel), NbTabSlide.tab_rect(1, s))
	assert_true(NbTabSlide.fits(s, panel))
	assert_eq(NbTabSlide.reserve_px(), 0.0)


func test_keys_are_r_and_v_and_no_red() -> void:
	assert_eq(NbTabSlide.TABS[0]["key"], "R")
	assert_eq(NbTabSlide.TABS[1]["key"], "V")
	for t in NbTabSlide.TABS:
		var c: Color = t["color"]
		assert_false(c.r > 0.8 and c.g < 0.3 and c.b < 0.3, "no red tab")


func test_no_marble_draw() -> void:
	var src: String = FileAccess.get_file_as_string("res://scripts/ui/kit/notebook_art/nb_index_tab.gd")
	assert_false(src.contains("marble"), "the tab draws no marbled edge")
	assert_false(src.contains("NotebookCover"), "no cover texture on the tab")
	var tab := NbIndexTab.new(0)
	add_child_autofree(tab)
	assert_eq(tab.size, NbTabSlide.TAB_SIZE)
	assert_eq(NbIndexTab.head_polygon(tab.size).size(), 6, "head with angled shoulders")
