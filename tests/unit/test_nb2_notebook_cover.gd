extends GutTest
## NB2: the closed notebook's cover composition (designer 2026-11-28 2.2-2.4): the title box sits high (a thin marble band above
## it), the title word in the upper part of the box, no graffiti piece on the word, a parked book never shows the box bottom.

const SIZES: Array[Vector2] = [Vector2(560.0, 740.0), Vector2(1120.0, 1480.0)]


func _seeds() -> Array[int]:
	var out: Array[int] = []
	for i in 6:
		out.append(NotebookCover.seed_for("SLAP STACK %d" % i, i % 2 == 0))
	out.append(NotebookCover.seed_for("ROSTER", false))
	out.append(NotebookCover.seed_for("ARCHIVE", true))
	return out


func test_label_top_is_a_thin_marble_band() -> void:
	for sz in SIZES:
		var lab := NotebookCover.label_for(sz, true)
		var k: float = lab.position.y / sz.y
		assert_true(k >= 0.04 and k <= 0.07, "label top %.3f of the cover height is 4-7 %%" % k)
		assert_almost_eq(lab.size.x / sz.x, NotebookCover.BAKED_LABEL_SHARE.x, 0.001, "box width kept")
		assert_almost_eq(lab.size.y / sz.y, NotebookCover.BAKED_LABEL_SHARE.y, 0.001, "box height kept")


func test_title_word_sits_in_the_upper_half_of_the_box() -> void:
	for big in [false, true]:
		var lab := NotebookCover.label_for(Vector2(560.0, 740.0), true, 1.4 if big else 1.0)
		var px: float = lab.size.y * (0.3 if big else 0.42)  # the host's largest lettering
		var band: Vector2 = NotebookCover.title_band(lab, px, big)
		assert_true(band.x >= lab.position.y, "word top inside the box")
		assert_true(band.y <= lab.position.y + lab.size.y * 0.5, "word bottom in the upper half (big=%s)" % big)
		assert_almost_eq(NotebookCover.title_baseline_y(lab, px, big), band.y, 0.001)


func test_no_piece_touches_the_title_word_for_eight_seeds_and_both_books() -> void:
	for sz in SIZES:
		for s in _seeds():
			var lab := NotebookCover.label_for(sz, true)
			var word := Rect2(lab.position.x, lab.position.y, lab.size.x, lab.size.y * 0.55)
			for e in NotebookCover.layout(s, sz, true):
				assert_false((e["rect"] as Rect2).intersects(word), "seed %d %s: %s keeps off the title" % [s, sz, e["kind"]])
				assert_false(NotebookCover.ink_rect(e).intersects(word), "seed %d: ink keeps off the title" % s)


func test_parked_strip_shows_band_and_most_of_the_box_never_its_bottom() -> void:
	for sz in SIZES:
		for hm in [1.0, 1.4]:
			var lab := NotebookCover.label_for(sz, true, hm)
			var vis: float = NotebookCover.parked_visible_h(sz.y, hm)
			assert_true(vis < lab.end.y - lab.size.y * 0.1, "the box bottom is never visible")
			assert_true(vis > lab.position.y + lab.size.y * 0.7, "most of the box shows")
			assert_true(vis > NotebookCover.title_band(lab, lab.size.y * 0.42).y, "the whole title shows")


func test_parked_strip_graffiti_never_dominates() -> void:
	var sz := SIZES[0]
	var vis: float = NotebookCover.parked_visible_h(sz.y)
	for s in _seeds():
		var cover_area: float = sz.x * vis
		var ink: float = 0.0
		for e in NotebookCover.layout(s, sz, true):
			var r: Rect2 = NotebookCover.ink_rect(e).intersection(Rect2(0.0, 0.0, sz.x, vis))
			if r.has_area():
				ink += r.get_area()
		assert_true(ink < cover_area * 0.6, "seed %d: graffiti %.2f of the strip never dominates" % [s, ink / cover_area])
