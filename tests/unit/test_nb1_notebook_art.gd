extends GutTest
## NB1: the notebook look kit (graffiti title, cover layer, page pieces, chips, circuit pieces).
## Rules: seeded scatter is deterministic (same text / seed = same drips, tags, routes), no global RNG,
## the cover keeps its label box clear, game words only, and every piece builds and draws.

const KIT_DIR := "res://scripts/ui/kit/notebook_art/"
const BANNED_WORDS: Array[String] = ["UNIT_", "SAMURAI", "CYBERNETIC", "NEON ARCADE", "PLACEHOLDER", "LOREM"]


func _kit_sources() -> Array[String]:
	var out: Array[String] = []
	for f in DirAccess.get_files_at(KIT_DIR):
		if f.ends_with(".gd"):
			out.append(KIT_DIR + f)
	return out


# --- NB1.1 title ----------------------------------------------------------------------------------

func test_drips_are_deterministic_for_the_same_text_and_seed() -> void:
	var a: Array = GraffitiTitle.drips_for("ROSTER", 100, 11)
	var b: Array = GraffitiTitle.drips_for("ROSTER", 100, 11)
	assert_eq(a, b, "same text + seed = same drips")
	assert_true(a.size() >= 6, "NB1d: many drips")
	assert_ne(a, GraffitiTitle.drips_for("ROSTER", 100, 12), "another seed hangs them elsewhere")
	assert_ne(a, GraffitiTitle.drips_for("ARCHIVE", 100, 11), "another word differs")


func test_drips_are_controlled() -> void:
	for word in ["ROSTER", "ARCHIVE", "GHOST", "BREAKER", "A", "NO ONE"]:
		var drips: Array = GraffitiTitle.drips_for(word, 100, NbHash.seed_of(word))
		var last: int = -1
		for d in drips:
			var i: int = d[0]
			assert_ne(word[i], " ", "%s: a drip hangs from a letter" % word)
			assert_true(i >= last, "%s: in letter order" % word)
			last = i
			assert_true(float(d[1]) >= 100.0 * GraffitiTitle.DRIP_LEN_K.x - 0.001 and float(d[1]) <= 100.0 * GraffitiTitle.DRIP_LEN_K.y + 0.001, "%s: length in range" % word)
			assert_true(float(d[2]) >= GraffitiTitle.DRIP_ANCHOR.x - 0.001 and float(d[2]) <= GraffitiTitle.DRIP_ANCHOR.y + 0.001, "%s: anchored inside the letter" % word)


## NB1d.1: about 1.5-2 drips per letter, roots spread along each letter's bottom (two drips on one letter are apart).
func test_drips_are_about_one_and_a_half_to_two_per_letter() -> void:
	for word in ["ROSTER", "ARCHIVE"]:
		var drips: Array = GraffitiTitle.drips_for(word, 100, NbHash.seed_of(word))  # the seed the cover title draws with
		var per: float = float(drips.size()) / float(word.length())
		assert_true(per >= 1.4 and per <= 2.2, "%s: %.2f drips a letter (%d)" % [word, per, drips.size()])
		for x in drips.size():
			for y in range(x + 1, drips.size()):
				if drips[x][0] == drips[y][0]:
					assert_true(absf(float(drips[x][2]) - float(drips[y][2])) >= 0.08, "%s: two roots on one letter are apart" % word)
	var total: int = 0
	var letters: int = 0
	for seed_i in 60:
		total += GraffitiTitle.drips_for("BREAKER", 100, seed_i).size()
		letters += 7
	assert_true(float(total) / float(letters) >= 1.5 and float(total) / float(letters) <= 2.1, "on average 1.5-2 a letter (%d / %d)" % [total, letters])


func test_title_node_follows_its_text_and_is_deterministic() -> void:
	var t1 := GraffitiTitle.new("ROSTER", 96, 5)
	var t2 := GraffitiTitle.new("ROSTER", 96, 5)
	add_child_autofree(t1)
	add_child_autofree(t2)
	assert_eq(t1.drips(), t2.drips())
	assert_true(t1.size.x > 100.0 and t1.size.y > 96.0, "the control holds the lettering and its drips")
	t1.fit_width(300.0)
	assert_true(t1.font_size < 96, "fit_width shrinks the lettering")
	assert_eq(t1.mouse_filter, Control.MOUSE_FILTER_IGNORE)


func test_default_seed_comes_from_the_text() -> void:
	var a := GraffitiTitle.new("ARCHIVE", 80)
	var b := GraffitiTitle.new("ARCHIVE", 80)
	add_child_autofree(a)
	add_child_autofree(b)
	assert_eq(a.drips(), b.drips(), "same text, same drips, without naming a seed")


func test_no_global_rng_in_the_kit() -> void:
	for path in _kit_sources():
		var src: String = FileAccess.get_file_as_string(path)
		for banned in ["randi(", "randf(", "randomize(", "RandomNumberGenerator", "randf_range(", "randi_range("]:
			assert_false(src.contains(banned), "%s must not call %s" % [path, banned])


func test_hash_is_stable_and_in_range() -> void:
	assert_eq(NbHash.unit(7, 3), NbHash.unit(7, 3))
	assert_ne(NbHash.unit(7, 3), NbHash.unit(7, 4))
	for k in 200:
		var u: float = NbHash.unit(99, k)
		assert_true(u >= 0.0 and u <= 1.0)
	assert_eq(NbHash.seed_of("ROSTER"), NbHash.seed_of("ROSTER"))
	assert_eq(NbHash.index(1, 1, 1), 0)


# --- NB1.2 cover ----------------------------------------------------------------------------------

func test_cover_layout_is_deterministic_and_keeps_the_label_clear() -> void:
	var size := Vector2(560.0, 740.0)
	var a: Array[Dictionary] = NotebookCover.layout(11, size)
	var b: Array[Dictionary] = NotebookCover.layout(11, size)
	assert_eq(a, b, "same seed + size = same cover")
	assert_ne(a, NotebookCover.layout(12, size), "another seed, another cover")
	assert_true(a.size() >= 30, "a dense sticker-bomb, got %d elements" % a.size())
	var label := NotebookCover.label_for(size)
	var kinds: Dictionary = {}
	for e in a:
		kinds[e["kind"]] = true
		assert_false((e["rect"] as Rect2).intersects(label), "%s element stays out of the label box" % e["kind"])
	for k in [&"tag", &"splat", &"sticker", &"stamp", &"scribble", &"circuit"]:
		assert_true(kinds.has(k), "the cover has %s" % k)


func test_cover_tags_use_game_words_only() -> void:
	for seed_i in [1, 2, 3, 11, 24]:
		for e in NotebookCover.layout(seed_i, NotebookCover.DESIGN_SIZE):
			var t: String = e["text"]
			if t == "":
				continue
			assert_true(NotebookCover.WORDS.has(t) or NotebookCover.STAMPS.has(t), "%s is a listed game word" % t)
	for w in NotebookCover.WORDS:
		for banned in BANNED_WORDS:
			assert_false(w.contains(banned), "no placeholder word %s" % w)


func test_cover_scales_with_its_size() -> void:
	var big := NotebookCover.label_for(Vector2(1120.0, 1480.0))
	var small := NotebookCover.label_for(Vector2(560.0, 740.0))
	assert_almost_eq(big.size.x / small.size.x, 2.0, 0.01)
	var c := NotebookCover.new(4, Vector2(560.0, 740.0))
	add_child_autofree(c)
	assert_eq(c.label_rect(), small)
	assert_true(c.body_rect().position.x > 0.0, "the cloth spine takes the left edge")


# --- NB1.3 page pieces ----------------------------------------------------------------------------

func test_page_pieces_build_and_hold_their_slots() -> void:
	var paper := NbLinedPaper.new(Vector2(400.0, 500.0))
	var spine := NbClothSpine.new()
	var tape := NbTape.new(Vector2(100.0, 30.0), 3)
	var photo := NbPhotoFrame.new(Vector2(200.0, 240.0))
	var hi := NbHighlighter.new()
	for c in [paper, spine, tape, photo, hi]:
		add_child_autofree(c as Node)
	assert_true(paper.line_y(1) > paper.line_y(0))
	assert_true(Rect2(Vector2.ZERO, photo.size).encloses(photo.window_rect()), "the photo window sits inside its card")
	assert_true(photo.window_rect().size.y > photo.window_rect().size.x * 0.9, "a near-square print window")
	assert_eq(tape.outline(), NbTape.outline_for(tape.size, 3), "tape tears the same every time")
	var hi2 := NbHighlighter.new(hi.size, hi.swipe_color, hi.swipe_seed)
	add_child_autofree(hi2)
	assert_eq(hi.band(), hi2.band(), "the swipe is seeded")


func test_post_its_come_in_five_colours() -> void:
	assert_eq(NbPostIt.COLOURS.size(), 5)
	var seen: Dictionary = {}
	for i in NbPostIt.COLOURS.size():
		var p := NbPostIt.new(i as NbPostIt.Colour, Vector2(120.0, 120.0))
		add_child_autofree(p)
		seen[p.face_color().to_html()] = true
		assert_true(Rect2(Vector2.ZERO, p.size).encloses(p.text_rect()))
	assert_eq(seen.size(), 5, "five distinct colours")


func test_pen_arrows_are_deterministic_and_reach_their_target() -> void:
	var a: Array[PackedVector2Array] = NbPenMarks.arrow_strokes(Vector2(0, 0), Vector2(100, 40), 3)
	var b: Array[PackedVector2Array] = NbPenMarks.arrow_strokes(Vector2(0, 0), Vector2(100, 40), 3)
	assert_eq(a, b)
	assert_eq(a.size(), 3, "a shaft and a two-stroke head")
	var tip: Vector2 = a[0][a[0].size() - 1]
	assert_almost_eq(tip.x, 100.0, 0.01)
	assert_almost_eq(tip.y, 40.0, 0.01)
	assert_eq(a[1][1], tip, "the head's strokes meet at the tip")
	assert_eq(NbPenMarks.underline_stroke(Vector2.ZERO, Vector2(80, 0), 2), NbPenMarks.underline_stroke(Vector2.ZERO, Vector2(80, 0), 2))


# --- NB1.4 chips and circuit pieces ---------------------------------------------------------------

func test_chip_colourways_and_pins() -> void:
	assert_eq(NbChip.BOARDS.size(), 4, "four colourways")
	var small := NbChip.new(NbChip.Colourway.GREEN, Vector2(96.0, 96.0))
	var big := NbChip.new(NbChip.Colourway.GOLD, Vector2(240.0, 240.0))
	add_child_autofree(small)
	add_child_autofree(big)
	assert_true(small.pin_count() >= 4 and small.pin_count() <= big.pin_count(), "pins follow the size")
	for c in [small, big]:
		assert_true(Rect2(Vector2.ZERO, (c as NbChip).size).encloses((c as NbChip).body_rect()), "pins fit inside the control")
		assert_true((c as NbChip).body_rect().encloses((c as NbChip).window_rect()), "the die window is inside the body")


func test_circuit_traces_are_deterministic_and_join_their_ends() -> void:
	var a: PackedVector2Array = NbTrace.route(Vector2(0, 0), Vector2(200, 80), 4)
	assert_eq(a, NbTrace.route(Vector2(0, 0), Vector2(200, 80), 4))
	assert_ne(a, NbTrace.route(Vector2(0, 0), Vector2(200, 80), 5), "another seed wobbles differently")
	assert_eq(a[0], Vector2(0, 0), "starts on its pin")
	assert_eq(a[a.size() - 1], Vector2(200, 80), "ends on its pin")
	var flat: PackedVector2Array = NbTrace.route(Vector2(0, 10), Vector2(100, 10), 1)
	assert_eq(flat[flat.size() - 1], Vector2(100, 10))
	var node := NbCircuitNode.new("GHOST", NbCircuitNode.Tone.CYAN, Vector2(150.0, 100.0))
	add_child_autofree(node)
	var pins: PackedVector2Array = node.pin_points(NbCircuitNode.Edge.RIGHT, 3)
	assert_eq(pins.size(), 3)
	for p in pins:
		assert_eq(p.x, node.size.x, "right pins sit on the right edge")


# --- the swap slots (build's NotebookLook art-pass slots) -------------------------------------------

func test_baked_cover_keeps_the_builds_label_clear_and_is_deterministic() -> void:
	var size := Vector2(560.0, 740.0)
	var a: Array[Dictionary] = NotebookCover.layout(11, size, true)
	assert_eq(a, NotebookCover.layout(11, size, true))
	assert_true(a.size() > NotebookCover.layout(11, size, false).size(), "the baked cover is denser")
	var label := NotebookCover.label_for(size, true)
	assert_almost_eq(label.size.x / size.x, NotebookCover.BAKED_LABEL_SHARE.x, 0.001)
	for e in a:
		assert_false((e["rect"] as Rect2).intersects(label), "baked art stays out of the label")


## NB1b.2: a dense wall (little black showing): many elements, and every cell of an 8 x 10 grid outside the label box is under
## some element's box (the strips beside the label too, not only the top and bottom).
func test_baked_cover_is_dense_and_spread_over_the_whole_front() -> void:
	var size := Vector2(560.0, 740.0)
	for seed_i in [11, 24]:
		var a: Array[Dictionary] = NotebookCover.layout(seed_i, size, true)
		assert_true(a.size() >= 160, "seed %d: a dense wall, got %d" % [seed_i, a.size()])
		var label := NotebookCover.label_for(size, true)
		var empty: int = 0
		var cells: int = 0
		for gx in 8:
			for gy in 10:
				var cell := Rect2(size.x * float(gx) / 8.0, size.y * float(gy) / 10.0, size.x / 8.0, size.y / 10.0)
				if cell.intersects(label):
					continue
				cells += 1
				var hit: bool = false
				for e in a:
					if (e["rect"] as Rect2).intersects(cell):
						hit = true
						break
				if not hit:
					empty += 1
		assert_true(float(empty) / float(cells) <= 0.05, "seed %d: %d of %d cells have no art" % [seed_i, empty, cells])


## NB1d.3: the wall fills edge to edge: on a finer grid (16 x 20) outside the label no more than 2 % of the cells are bare of art,
## counting an element's ink (its box shrunk to FILL_INK), not the whole box; the label box stays clear.
func test_baked_cover_fills_edge_to_edge() -> void:
	var size := Vector2(560.0, 740.0)
	var label := NotebookCover.label_for(size, true)
	for seed_i in [11, 24]:
		var a: Array[Dictionary] = NotebookCover.layout(seed_i, size, true)
		var ink: Array[Rect2] = []
		for e in a:
			var r: Rect2 = e["rect"]
			assert_false(r.intersects(label), "seed %d: the label stays clear" % seed_i)
			var k: float = (1.0 - NotebookCover.FILL_INK) * 0.5
			ink.append(r.grow_individual(-r.size.x * k, -r.size.y * k, -r.size.x * k, -r.size.y * k))
		var empty: int = 0
		var cells: int = 0
		for gx in 16:
			for gy in 20:
				var cell := Rect2(size.x * float(gx) / 16.0, size.y * float(gy) / 20.0, size.x / 16.0, size.y / 20.0)
				if cell.intersects(label):
					continue
				cells += 1
				var hit: bool = false
				for r in ink:
					if r.intersects(cell):
						hit = true
						break
				if not hit:
					empty += 1
		assert_true(float(empty) / float(cells) <= 0.02, "seed %d: %d of %d finer cells bare" % [seed_i, empty, cells])


func test_each_notebook_has_its_own_baked_cover() -> void:
	var r := load("res://assets/ui/notebook/nb_cover_art.png") as Texture2D
	var ar := load("res://assets/ui/notebook/nb_cover_art_archive.png") as Texture2D
	assert_not_null(ar)
	assert_eq(ar.get_size(), r.get_size())
	assert_ne(ar.get_image().get_data(), r.get_image().get_data(), "ROSTER and ARCHIVE covers differ")
	assert_ne(NotebookCover.layout(11, Vector2(560.0, 740.0), true), NotebookCover.layout(24, Vector2(560.0, 740.0), true))


func test_baked_slot_textures_exist_with_their_sizes() -> void:
	var cover := load("res://assets/ui/notebook/nb_cover_art.png") as Texture2D
	assert_not_null(cover)
	assert_eq(cover.get_size(), Vector2(560.0, 740.0))
	for way in ["green", "blue", "magenta", "gold"]:
		var t := load("res://assets/ui/notebook/nb_chip_%s.png" % way) as Texture2D
		assert_not_null(t, way)
		assert_eq(t.get_size(), Vector2(256.0, 256.0), "chip %s is square" % way)
	var frame := load("res://assets/ui/notebook/nb_photo_frame.png") as Texture2D
	assert_not_null(frame)
	assert_true(frame.get_size().y > frame.get_size().x, "the photo card is taller than wide")


func test_graffiti_paint_draws_in_a_draw_callback_and_returns_the_text_width() -> void:
	var host := PaintHost.new()
	add_child_autofree(host)
	await wait_frames(2)
	var plain: float = GraffitiTitle.face().get_string_size("ROSTER", HORIZONTAL_ALIGNMENT_LEFT, -1, 80).x
	assert_true(host.width > plain * 0.8 and host.width <= plain, "the lettered word is the plain width less the letters' overlap (%f of %f)" % [host.width, plain])


## NB1b.3: every implant's full name fits its post-it (wrapped / shrunk, never cut): the longest names included.
func test_every_implant_name_fits_its_post_it() -> void:
	var longest: String = ""
	var count: int = 0
	var dir := DirAccess.open("res://content/b/implant")
	for fn in dir.get_files():
		if not fn.ends_with(".tres"):
			continue
		var d := load("res://content/b/implant/" + fn) as BImplantData
		var name_up: String = TextDb.t(d, "display_name").to_upper()
		count += 1
		if name_up.length() > longest.length():
			longest = name_up
		for die in [92.0, 120.0]:
			var post: Control = NotebookPieces.post_it(name_up, Vector2(die * 0.95, die * 0.52), 1, 0.0, NotebookLook.shared().note_px)
			add_child_autofree(post)
			var l: Label = post.get_child(0) as Label
			var px: int = l.get_theme_font_size("font_size")
			assert_true(px >= NbPostIt.MIN_PX, "%s at die %d: readable size" % [name_up, int(die)])
			assert_true(NbPostIt.fits(Palette.hand(), name_up, l.size.x, l.size.y, px), "%s at die %d fits its note in full (px %d)" % [name_up, int(die), px])
			await wait_frames(1)
			assert_eq(l.get_visible_line_count(), l.get_line_count(), "%s at die %d: the Label shows every line it wraps to" % [name_up, int(die)])
	assert_true(count >= 40 and longest.length() >= 12, "checked the real implants (%d, longest %s)" % [count, longest])
	# the note piece itself wraps and shrinks too
	var note := NbPostIt.new(NbPostIt.Colour.YELLOW, Vector2(96.0, 50.0))
	add_child_autofree(note)
	assert_true(NbPostIt.fit_px(Palette.hand(), longest, note.text_rect().size.x, note.text_rect().size.y, 20) >= NbPostIt.MIN_PX)


## NB1b.5: thin drips, many, in the outline's colour.
func test_drips_are_thin_many_and_dark() -> void:
	assert_true(GraffitiTitle.DRIP_W_K <= 0.05, "thin drips")
	assert_true(GraffitiTitle.drips_for("ROSTER", 100, 11).size() >= 8, "more drips per word")
	assert_true(GraffitiTitle.drips_for("ARCHIVE", 100, 3).size() >= 10)
	assert_eq(GraffitiTitle.OUTLINE_DARK, NbPalette.N_0p03_0p02_0p06_1p0, "drips are drawn in the dark outline colour")


## NB1b.6: a near-black outer outline, wider than the white ring, so the title separates from a white label.
func test_outer_outline_is_near_black_and_strong() -> void:
	var c: Color = GraffitiTitle.OUTLINE_DARK
	assert_true(c.get_luminance() < 0.05, "near black")
	assert_true(GraffitiTitle.DARK_K >= GraffitiTitle.WHITE_K * 2.0, "the black ring is the strong one")


## NB1b.7: wildstyle-lite form: letters tilt and bounce, overlap, and the layout is a pure function of text + seed.
func test_wildstyle_layout_tilts_bounces_overlaps_and_is_deterministic() -> void:
	var f := GraffitiTitle.face()
	var a: Array[Dictionary] = GraffitiPaint.layout(f, "ROSTER", 100, 11)
	assert_eq(a, GraffitiPaint.layout(f, "ROSTER", 100, 11), "same text + seed = same letters")
	assert_ne(a, GraffitiPaint.layout(f, "ROSTER", 100, 12), "another seed tilts them differently")
	assert_eq(a.size(), 6)
	var tilted: int = 0
	for l in a:
		assert_true(absf(float(l["rot"])) <= GraffitiPaint.TILT_RAD + 0.0001)
		assert_true(absf(float(l["dy"])) <= GraffitiPaint.BOUNCE_K * 100.0 + 0.0001)
		if absf(float(l["rot"])) > 0.01:
			tilted += 1
	assert_true(tilted >= 4, "most letters are tilted")
	var gap: float = float(a[1]["x"]) - float(a[0]["x"])
	assert_true(gap < (float(a[0]["adv"]) + float(a[1]["adv"])) * 0.5, "letters overlap their neighbours")


## Paints once from its own _draw (canvas drawing is only legal there).
class PaintHost extends Control:
	var width: float = -1.0

	func _ready() -> void:
		NbFontWarm.attach(self)

	func _draw() -> void:
		width = GraffitiPaint.paint(self, Vector2(10.0, 100.0), "ROSTER", 80, 11)


## NB1c.1: a tag wall, not an icon wall: tags / throw-ups are the bulk, die-cut stickers about 10-15 % (a minority).
func test_baked_cover_is_a_tag_wall_with_a_minority_of_stickers() -> void:
	var size := Vector2(560.0, 740.0)
	for seed_i in [11, 24]:
		var a: Array[Dictionary] = NotebookCover.layout(seed_i, size, true)
		var words: int = 0
		var stickers: int = 0
		for e in a:
			if e["kind"] == &"tag" or e["kind"] == &"throw":
				words += 1
			elif e["kind"] == &"sticker" or e["kind"] == &"mini":
				stickers += 1
		var share: float = float(stickers) / float(a.size())
		assert_true(float(words) / float(a.size()) >= 0.55, "seed %d: tags and throw-ups are most of it (%d of %d)" % [seed_i, words, a.size()])
		assert_true(share >= 0.05 and share <= 0.16, "seed %d: stickers are an accent (%.2f)" % [seed_i, share])


## NB1c.2: ROSTER (11) and ARCHIVE (24) lead with different hues.
func test_roster_and_archive_lead_with_different_hues() -> void:
	var size := Vector2(560.0, 740.0)
	var lead: Array = []
	for seed_i in [11, 24]:
		var counts: Dictionary = {}
		for e in NotebookCover.layout(seed_i, size, true):
			if e["kind"] == &"tag" or e["kind"] == &"throw":
				counts[e["col"]] = int(counts.get(e["col"], 0)) + 1
		var best: Color = Color.BLACK
		var n: int = -1
		for c in counts:
			if int(counts[c]) > n:
				n = int(counts[c])
				best = c
		lead.append(best)
	assert_ne(lead[0], lead[1], "the lead hue differs")
	assert_ne(NotebookCover.lead_palette(11), NotebookCover.lead_palette(24))


## NB1c.3: drips taper from a wider root, vary in length (some short, a few long) and end in a bead.
func test_drips_taper_vary_and_end_in_a_bead() -> void:
	var poly: PackedVector2Array = GraffitiTitle.drip_poly(Vector2.ZERO, 60.0, 4.0)
	var root_w: float = absf(poly[1].x - poly[0].x)
	var neck_w: float = absf(poly[5].x - poly[6].x)
	assert_true(root_w > neck_w * 2.0, "wider at the letter than at the neck (%f vs %f)" % [root_w, neck_w])
	assert_true(GraffitiTitle.DRIP_TIP_K * 4.0 * 2.0 > neck_w, "the bead is wider than the neck")
	var short_n: int = 0
	var long_n: int = 0
	for seed_i in 40:
		for d in GraffitiTitle.drips_for("BREAKER", 100, seed_i):
			var k: float = float(d[1]) / 100.0
			assert_true(k >= GraffitiTitle.DRIP_LEN_K.x - 0.001 and k <= GraffitiTitle.DRIP_LEN_K.y + 0.001)
			if k < GraffitiTitle.DRIP_SHORT_K.y + 0.001:
				short_n += 1
			elif k >= GraffitiTitle.DRIP_LONG_K.x - 0.001:
				long_n += 1
	assert_true(short_n > long_n and long_n > 0, "many short, a few long (%d short, %d long)" % [short_n, long_n])


## NB1c.4: the GraffitiTitle node draws through GraffitiPaint (same look as the draw-callback path), with room for the flourishes.
func test_title_node_draws_through_graffiti_paint() -> void:
	var t := GraffitiTitle.new("ROSTER", 100, 11)
	add_child_autofree(t)
	await wait_frames(2)
	var plain: float = GraffitiTitle.face().get_string_size("ROSTER", HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x
	assert_true(t.size.x > plain * 0.9, "holds the lettered word and its flourishes")
