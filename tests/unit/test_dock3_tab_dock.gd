extends GutTest
## DOCK3: NbTabDock: the book with its tabs and marbled edge. The tabs stay attached to the book through t, t = 0 is the parked dock, t = 1 is
## the open spread at its rest rect with the book upright, the marbled edge shows above the tabs when parked, and a headless open ends open.

## The game's logical frame (1920 x 1080 is this scaled 1.5x).
const SCREEN := Vector2(1280.0, 720.0)


func _dock() -> NbTabDock:
	var d := NbTabDock.new(SCREEN)
	add_child_autofree(d)
	return d


func _tab_global(d: NbTabDock, i: int) -> Transform2D:
	return d.tabs[i].get_global_transform()


func test_parked_matches_the_tab_rects_and_is_upright() -> void:
	var d: NbTabDock = _dock()
	d.set_pose(0.0)
	for i in 2:
		var r: Rect2 = NbTabSlide.tab_rect(i, SCREEN)
		var g: Transform2D = _tab_global(d, i)
		assert_almost_eq(g.origin.x, r.position.x, 0.01)
		assert_almost_eq(g.origin.y, r.position.y, 0.01)
		assert_almost_eq(g.get_rotation(), 0.0, 0.0001, "the parked tabs read upright")


func test_tabs_stay_attached_to_the_book_through_t() -> void:
	var d: NbTabDock = _dock()
	d.set_pose(0.0)
	var local0: Array[Vector2] = [d.tabs[0].position, d.tabs[1].position]
	var rot0: float = d.tabs[0].rotation
	for k in 11:
		var t: float = float(k) / 10.0
		d.set_pose(t)
		var pose: Dictionary = NbTabSlide.book_pose(SCREEN, t, NbTabSlide.closed_rest(d.rest))
		var frame := Transform2D(float(pose["rot"]), pose["pivot"])
		for i in 2:
			assert_eq(d.tabs[i].position, local0[i], "fixed in the book's frame")
			assert_almost_eq(d.tabs[i].rotation, rot0, 0.0001)
			var want: Vector2 = frame * local0[i]
			assert_almost_eq(_tab_global(d, i).origin.x, want.x, 0.05)
			assert_almost_eq(_tab_global(d, i).origin.y, want.y, 0.05)
	# the tabs turned with the book: upright book, tabs a quarter turn from where they were
	assert_almost_eq(_tab_global(d, 0).get_rotation(), -PI * 0.5, 0.0001)


func test_open_is_the_rest_rect_at_rotation_zero() -> void:
	var d: NbTabDock = _dock()
	d.set_pose(1.0)
	var pose: Dictionary = NbTabSlide.book_pose(SCREEN, 1.0, NbTabSlide.closed_rest(d.rest))
	assert_almost_eq(float(pose["rot"]), 0.0, 0.0001)
	var closed: Rect2 = NbTabSlide.closed_rest(d.rest)
	assert_eq(NbTabSlide.book_rect(SCREEN, 1.0, closed), closed)
	assert_almost_eq(NbTabSlide.flip_angle(1.0), PI, 0.0001, "flipped fully open")
	assert_false(d.cover.visible, "the cover has swung over")
	# the open spread (left page + right page) is d.rest
	assert_almost_eq(closed.position.x - closed.size.x, d.rest.position.x, 0.01)
	assert_almost_eq(closed.end.x, d.rest.end.x, 0.01)


func test_phases_overlap_and_the_motion_is_continuous() -> void:
	assert_true(NbTabSlide.TURN_SPAN.x < NbTabSlide.DROP_SPAN.y, "the turn starts before the drop ends")
	assert_true(NbTabSlide.FLIP_SPAN.x < NbTabSlide.TURN_SPAN.y, "the flip starts before the turn ends")
	var prev: Dictionary = NbTabSlide.book_pose(SCREEN, 0.0)
	for k in range(1, 101):
		var cur: Dictionary = NbTabSlide.book_pose(SCREEN, float(k) / 100.0)
		assert_lt(((cur["pivot"] as Vector2) - (prev["pivot"] as Vector2)).length(), 60.0, "no jump between steps")
		assert_lt(absf(float(cur["rot"]) - float(prev["rot"])), 0.1, "no snap in the turn")
		prev = cur


func test_the_marbled_edge_shows_above_the_tabs_when_parked() -> void:
	var d: NbTabDock = _dock()
	d.set_pose(0.0)
	var e: Rect2 = NbTabSlide.edge_rect(SCREEN)
	assert_almost_eq(e.size.y, NbTabSlide.EDGE_PEEK, 0.001)
	assert_almost_eq(e.position.y, NbTabSlide.TOP_INSET, 0.001)
	assert_lte(e.end.y, NbTabSlide.tab_rect(0, SCREEN).end.y - NbTabSlide.PEEK + 0.001, "the strip is above the tabs' heads")
	assert_not_null(d._marble, "the cover's marble")
	assert_true(d.cover.visible, "the book is there while parked")
	# the book's right edge band, rotated, lands on the strip
	var corners: Array[Vector2] = NbTabSlide.book_corners(SCREEN, 0.0, NbTabSlide.closed_rest(d.rest))
	assert_almost_eq(corners[1].y, NbTabSlide.TOP_INSET + NbTabSlide.EDGE_PEEK, 0.01, "the book's edge runs along the bar's lower edge + EDGE_PEEK")
	assert_almost_eq(corners[2].y, NbTabSlide.TOP_INSET + NbTabSlide.EDGE_PEEK, 0.01)


func test_headless_open_and_close_end_at_once() -> void:
	var d: NbTabDock = _dock()
	var got: Array[String] = []
	d.opened.connect(func() -> void: got.append("opened"))
	d.closed.connect(func() -> void: got.append("closed"))
	d.open()
	assert_eq(d.t, 1.0)
	d.close()
	assert_eq(d.t, 0.0)
	assert_eq(got, ["opened", "closed"])


func test_a_tab_press_is_signalled_with_its_slot() -> void:
	var d: NbTabDock = _dock()
	var seen: Array[int] = []
	d.tab_pressed.connect(func(s: int) -> void: seen.append(s))
	d.tabs[1].pressed.emit()
	assert_eq(seen, [1])


## DOCK3: the parked dock sits inside the HUD bar's height and covers none of the bar's real content at the game's 1280 x 720 frame: the
## bar is laid out with the dock's reserve, its widest content on (stat tags, captions, theme chip, daemons), and every visible control of
## the row and every stat tag / caption rect is checked against the dock's rect.
func test_parked_dock_is_inside_the_bar_and_clear_of_its_content() -> void:
	var s := Vector2(1280.0, 720.0)
	var host := Control.new()
	host.size = s
	add_child_autofree(host)
	var bar := HudBar.new()
	bar.size = Vector2(s.x, HudBar.BAND_HEIGHT)
	host.add_child(bar)
	bar.dock_reserve = NbTabSlide.dock_reserve()
	bar.set_heat(10, 100, [25, 50, 75], false)
	bar.set_stats([["HEAT", "12", "/100"], ["CREDITS", "20", ""], ["CREW", "1", "/6"], ["COREDAMAGE", "3", "/30"], ["INTEGRITY", "30", "/30"]])
	bar.daemon_button.visible = true
	bar.set_theme_chip("THEME", "9", 0)
	await wait_frames(3)
	var dock := NbTabDock.new(s)
	host.add_child(dock)
	dock.set_pose(0.0)
	var taken: Rect2 = NbTabSlide.dock_rect(s).merge(NbTabSlide.edge_rect(s))
	assert_lte(taken.end.y, HudBar.BAND_HEIGHT, "entirely inside the bar's height")
	assert_gte(taken.position.y, 0.0)
	assert_lte(taken.end.x, s.x, "inside the screen")
	var content: Array[Rect2] = []
	for n in bar.find_children("*", "Control", true, false):
		var c := n as Control
		if c == bar.stats or c is Container or c.name == "DockGap" or not c.is_visible_in_tree() or c.size.x <= 0.0 or c.size.x > s.x * 0.5:
			continue
		content.append(c.get_global_rect())
	var xf: Transform2D = bar.stats.get_global_transform()
	for r in bar.stats.tag_rects():
		content.append(xf * r)
	for r in bar.stats.caption_rects():
		content.append(xf * r)
	assert_gt(content.size(), 3, "the bar has content")
	for r in content:
		assert_false(taken.intersects(r), "the dock misses the bar's content %s" % str(r))
	# the book's clip starts at the screen's top edge (it comes out from above the screen)
	assert_true(dock._clip.clip_contents)
	assert_almost_eq(dock._clip.position.y, 0.0, 0.001)


## DOCK3: the parked dock also clears the HQ's right stack (REPAIR is the top panel): its real slot rects, laid out under the bar.
func test_parked_dock_clears_the_hq_right_stack() -> void:
	var s := Vector2(1280.0, 720.0)
	var g := BCampaignSession.new_campaign(2)
	g.move("op:" + g.cr.op_classes[0])
	g.move("op:" + g.cr.op_classes[1])
	g.move("start")
	var screen := (load("res://scenes/b/b_hq.tscn") as PackedScene).instantiate() as BHqScreen
	var holder := Control.new()
	holder.position = Vector2(0.0, HudBar.BAND_HEIGHT)
	holder.size = Vector2(s.x, s.y - HudBar.BAND_HEIGHT)
	add_child_autofree(holder)
	holder.add_child(screen)
	screen.setup(g)
	await wait_frames(3)
	var taken: Rect2 = NbTabSlide.dock_rect(s).merge(NbTabSlide.edge_rect(s))
	var seen: int = 0
	for n in screen.find_children("Slot_*", "Control", true, false):
		var c := n as Control
		if c.get_global_rect().size.x > 1.0 and c.get_global_rect().size.y > 1.0:
			seen += 1
			assert_false(taken.intersects(c.get_global_rect()), "the dock misses %s %s" % [c.name, str(c.get_global_rect())])
	assert_gt(seen, 4, "the HQ's panels were found")
	BView.free_buried()
