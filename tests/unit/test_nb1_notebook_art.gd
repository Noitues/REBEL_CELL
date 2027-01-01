extends GutTest
## NB1: the notebook look kit (graffiti title, cover layer, page pieces, chips, circuit pieces).
## Rules: seeded scatter is deterministic (same text / seed = same drips, tags, routes), no global RNG,
## the cover keeps its label box clear, game words only, and every piece builds and draws.

const KIT_DIR := "res://scripts/ui/kit/notebook_art/"
const BANNED_WORDS: Array[String] = ["UNIT_", "SAMURAI", "CYBERNETIC", "NEON ARCADE", "PLACEHOLDER", "LOREM"]
## NB1j: the motif ids of the three NB1h heads (looked up in the category registry).
var skull_m: int = NbMotifs.id_of(&"skull")
var robot_m: int = NbMotifs.id_of(&"robot")
var mech_m: int = NbMotifs.id_of(&"mech")
var gear_m: int = NbMotifs.id_of(&"gear")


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


## NB1e.5: drips come in clumps (2-4 roots side by side on one letter, varied lengths) plus a few singles, and there are more of them
## than NB1d's 9 (ROSTER) / 12 (ARCHIVE); the roots of a clump are apart but close.
func test_drips_clump_and_there_are_more_of_them() -> void:
	assert_true(GraffitiTitle.drips_for("ROSTER", 100, NbHash.seed_of("ROSTER")).size() >= 12, "ROSTER has more drips than NB1d's 9")
	assert_true(GraffitiTitle.drips_for("ARCHIVE", 100, NbHash.seed_of("ARCHIVE")).size() >= 15, "ARCHIVE has more drips than NB1d's 12")
	var clumps: int = 0
	var singles: int = 0
	var sizes: Dictionary = {}
	for seed_i in 40:
		var drips: Array = GraffitiTitle.drips_for("BREAKER", 100, seed_i)
		var per: Dictionary = {}
		for d in drips:
			per[int(d[0])] = int(per.get(int(d[0]), 0)) + 1
		for i in per:
			var n: int = per[i]
			assert_true(n >= 1 and n <= 4, "a letter hangs 1-4 drips")
			sizes[n] = true
			if n >= 2:
				clumps += 1
			else:
				singles += 1
		for x in drips.size():
			for y in range(x + 1, drips.size()):
				if drips[x][0] == drips[y][0]:
					var gap: float = absf(float(drips[x][2]) - float(drips[y][2]))
					assert_true(gap >= GraffitiTitle.CLUMP_GAP.x - 0.001, "the roots of a clump are apart")
					assert_true(gap <= GraffitiTitle.CLUMP_GAP.y * 3.0 + 0.001, "and close (a clump, not a spread)")
	assert_true(clumps > singles and singles > 0, "mostly clumps, a few singles (%d / %d)" % [clumps, singles])
	assert_true(sizes.has(2) and sizes.has(3) and sizes.has(4), "clumps of two, three and four")
	var lens: Dictionary = {}
	for d in GraffitiTitle.drips_for("ARCHIVE", 100, 5):
		lens[snappedf(float(d[1]), 0.5)] = true
	assert_true(lens.size() >= 6, "the lengths vary within a title")


## NB1e.5: no stars, sparkles or spike flourishes are drawn on a title.
func test_title_has_no_stars() -> void:
	var src: String = FileAccess.get_file_as_string("res://scripts/ui/kit/notebook_art/graffiti_paint.gd")
	for banned in ["_sparkles", "_flourishes", "_spike(", "SPARKLES"]:
		assert_false(src.contains(banned), "graffiti_paint has no %s" % banned)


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
	assert_eq(a, NotebookCover.layout(11, size), "same seed + size = same cover")
	assert_ne(a, NotebookCover.layout(12, size), "another seed, another cover")
	assert_true(a.size() >= 25, "a cover of pieces, got %d" % a.size())
	var label := NotebookCover.label_for(size)
	for e in a:
		assert_false((e["rect"] as Rect2).intersects(label), "%s element stays out of the label box" % e["kind"])
	var kinds: Dictionary = {}
	for e in NotebookCover.layout(11, size, true):
		kinds[e["kind"]] = true
	for k in [&"tag", &"letter", &"motif", &"sticker", &"splat"]:
		assert_true(kinds.has(k), "the generated cover has %s" % k)


func test_cover_words_are_game_words_and_never_repeat() -> void:
	for seed_i in [1, 2, 3, 11, 24]:
		var seen: Dictionary = {}
		for e in NotebookCover.layout(seed_i, NotebookCover.DESIGN_SIZE, true):
			var t: String = e["text"]
			if t == "":
				continue
			if e["kind"] == &"letter":
				assert_true(NotebookCover.TAG_WORDS.has(t), "%s is a listed tag word" % t)
				continue
			assert_true(NotebookCover.word_pool().has(t) or NotebookCover.STAMPS.has(t), "%s is a listed game or category word" % t)
			if e["kind"] != &"stamp":
				assert_false(seen.has(t), "seed %d: %s shows once" % [seed_i, t])
				seen[t] = true
	for w in NotebookCover.word_pool():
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
	var label := NotebookCover.label_for(size, true)
	assert_almost_eq(label.size.x / size.x, NotebookCover.BAKED_LABEL_SHARE.x, 0.001)
	for e in a:
		assert_false((e["rect"] as Rect2).intersects(label), "baked art stays out of the label")


## NB1e.1: the whole cover is generated by code from (book, seed): the layout and its signature are pure functions, another seed
## is another layout, and the cover needs no image file (cover_art_path may stay empty; the PNGs are only a cache of this generator).
func test_cover_is_generated_by_code_from_the_seed() -> void:
	var size := Vector2(560.0, 740.0)
	assert_eq(NotebookCover.signature(11, size), NotebookCover.signature(11, size), "same (book, seed) = same signature")
	var sigs: Dictionary = {}
	for seed_i in [11, 13, 17, 19, 23, 29]:
		sigs[NotebookCover.signature(seed_i, size)] = true
	assert_eq(sigs.size(), 6, "different seeds, different covers")
	assert_eq(NotebookCover.seed_for("ROSTER", false), NotebookCover.seed_for("ROSTER", false))
	assert_ne(NotebookCover.seed_for("ROSTER", false), NotebookCover.seed_for("ARCHIVE", true))
	assert_ne(NotebookCover.lead_palette(NotebookCover.seed_for("ROSTER", false)), NotebookCover.lead_palette(NotebookCover.seed_for("ARCHIVE", true)), "the two books lead with different colours")
	var src: String = FileAccess.get_file_as_string("res://scripts/ui/kit/notebook_art/notebook_cover.gd")
	assert_false(src.contains("preload(") or src.contains("res://assets"), "the cover loads no image")


## NB1e.3: clutter like the references: on a finer grid (16 x 20) outside the label the share of cells with no piece's ink is a BAND
## (dark cover shows between the pieces, but no big empty areas), and no empty cluster of cells is large. NB1i.3: the band is retuned
## for a little less clutter (more marble), the hero's ink is its head (`NotebookCover.ink_rect`), and the biggest bare patch is smaller.
func test_generated_cover_density_is_a_band_with_no_big_hole() -> void:
	var size := Vector2(560.0, 740.0)
	var label := NotebookCover.label_for(size, true)
	for seed_i in [11, 24, 13, 17]:
		var a: Array[Dictionary] = NotebookCover.layout(seed_i, size, true)
		var ink: Array[Rect2] = []
		for e in a:
			ink.append(NotebookCover.ink_rect(e))
		var bare: Dictionary = {}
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
					bare[Vector2i(gx, gy)] = true
		var share: float = float(bare.size()) / float(cells)
		assert_true(share >= 0.12 and share <= 0.3, "seed %d: %.2f of the cells bare (a band, not a wall)" % [seed_i, share])
		# the largest 4-connected group of bare cells
		var worst: int = 0
		var seen: Dictionary = {}
		for c in bare:
			if seen.has(c):
				continue
			var stack: Array[Vector2i] = [c]
			seen[c] = true
			var n: int = 0
			while not stack.is_empty():
				var cur: Vector2i = stack.pop_back()
				n += 1
				for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var nx: Vector2i = cur + d
					if bare.has(nx) and not seen.has(nx):
						seen[nx] = true
						stack.append(nx)
			worst = maxi(worst, n)
		assert_true(worst <= 9, "seed %d: the biggest bare patch is %d cells" % [seed_i, worst])


## NB1e.2: the mix by box area is about words 35 %, motifs 30 %, stickers 15 %, coloured letters 20 %; at least 8 motifs exist and a
## cover shows several different ones.
func test_generated_cover_mix_and_motif_library() -> void:
	assert_true(NbMotifs.count() >= 8, "a motif library of at least 8")
	var size := Vector2(560.0, 740.0)
	var ids: Dictionary = {}
	for seed_i in [11, 24, 13, 17, 31, 40]:
		var a: Array[Dictionary] = NotebookCover.layout(seed_i, size, true)
		var mix: Dictionary = NotebookCover.mix_of(a)
		assert_true(absf(float(mix[&"word"]) - 0.29) <= 0.09, "seed %d: words %.2f" % [seed_i, float(mix[&"word"])])
		assert_true(absf(float(mix[&"motif"]) - 0.44) <= 0.1, "seed %d: motifs %.2f" % [seed_i, float(mix[&"motif"])])
		assert_true(absf(float(mix[&"sticker"]) - 0.15) <= 0.08, "seed %d: stickers %.2f" % [seed_i, float(mix[&"sticker"])])
		assert_true(absf(float(mix[&"letter"]) - 0.18) <= 0.09, "seed %d: letters %.2f" % [seed_i, float(mix[&"letter"])])
		var here: Dictionary = {}
		for e in a:
			if e["kind"] == &"motif":
				here[e["motif"]] = true
				ids[e["motif"]] = true
		assert_true(here.size() >= 3, "seed %d: %d different motifs" % [seed_i, here.size()])
	assert_true(ids.size() >= 8, "across seeds at least 8 motifs show (%d)" % ids.size())


## NB1e.4: the label box sits high (NB2: top edge 4-7 % down, the thin marble band; was 12-16 % in NB1e), the cloth binding is about 30 % wider and nothing is placed over it.
func test_label_is_high_and_the_binding_is_clear_and_wider() -> void:
	var size := Vector2(560.0, 740.0)
	for baked in [true, false]:
		var label := NotebookCover.label_for(size, baked)
		assert_true(label.position.y / size.y >= 0.04 and label.position.y / size.y <= 0.07, "label top at %.3f (NB2 band 0.04-0.07; NB1e's 0.12-0.16 was moved up by the designer, 2026-11-28 2.2)" % (label.position.y / size.y))
	assert_almost_eq(NotebookCover.SPINE_K / 0.065, 1.75, 0.01, "the binding of the stand-alone cover is 1.75 x the original")
	assert_almost_eq(NotebookCover.SPINE_WIDEN_K, 1.75, 0.001)
	var spine: float = size.x * NotebookCover.SPINE_K
	for e in NotebookCover.layout(11, size, false):
		assert_true((e["rect"] as Rect2).position.x >= spine, "%s stays right of the binding" % e["kind"])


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
		var name_up: String = ContentText.t(d, "display_name").to_upper()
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
	assert_true(GraffitiTitle.DRIP_TIP_K <= 1.0, "NB1e: small beads")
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


## NB1c.2: ROSTER (11) and ARCHIVE (24) lead with different hues.
func test_roster_and_archive_lead_with_different_hues() -> void:
	var size := Vector2(560.0, 740.0)
	var lead: Array = []
	for seed_i in [11, 24]:
		var counts: Dictionary = {}
		for e in NotebookCover.layout(seed_i, size, true):
			if e["kind"] == &"tag" or e["kind"] == &"throw" or e["kind"] == &"letter":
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


## NB1f.1 / NB1g.1: the base of the cover is a composition-book marble made by code from the seed: fine and tight, mostly black with
## many small white flecks and thin veins (not big grey blobs); same seed = same pixels, another seed another marble.
func test_cover_base_is_a_procedural_marble() -> void:
	var a: Image = NotebookCover.marble_image(11)
	assert_eq(a.get_data(), NotebookCover.marble_image(11).get_data(), "same seed, same marble pixels")
	assert_ne(a.get_data(), NotebookCover.marble_image(13).get_data(), "another seed, another marble")
	var dark: int = 0
	var light: int = 0
	var mid: int = 0
	var edges: int = 0
	for y in a.get_height():
		for x in a.get_width():
			var l: float = a.get_pixel(x, y).get_luminance()
			if l < 0.25:
				dark += 1
			elif l > 0.6:
				light += 1
			else:
				mid += 1
			if x > 0 and absf(l - a.get_pixel(x - 1, y).get_luminance()) > 0.3:
				edges += 1
	var n: float = float(a.get_width() * a.get_height())
	assert_true(float(dark) / n >= 0.6 and float(dark) / n <= 0.88, "mostly black: %.2f" % (float(dark) / n))
	assert_true(float(light) / n >= 0.08 and float(light) / n <= 0.3, "many white flecks and veins: %.2f" % (float(light) / n))
	assert_true(float(mid) / n <= 0.2, "no wide grey blobs: %.2f mid grey" % (float(mid) / n))
	# fine grain: black / white flips between horizontal neighbours are frequent (big blobs would flip rarely)
	assert_true(float(edges) / n >= 0.08, "a fine speckle: %.3f flips per pixel" % (float(edges) / n))


## NB1f.2 / NB1g.2: the painted images vary in size: NB1i.1: ONE hero (>= 38 % of the cover width), at most one more at the NB1h
## anchor size (22-32 %), several mid and several small ones (<= 8 %); nothing else above the NB1h anchor size.
func test_painted_images_vary_in_size() -> void:
	var size := Vector2(560.0, 740.0)
	for seed_i in [11, 13, 17, 19, 24, 31, 40, 52]:
		var big: int = 0
		var small: int = 0
		var mid: int = 0
		var heroes: int = 0
		for e in NotebookCover.layout(seed_i, size, true):
			if e["kind"] != &"motif":
				continue
			var w: float = (e["rect"] as Rect2).size.x / size.x
			if w >= 0.38:
				heroes += 1
				assert_true(e.get("hero", false), "seed %d: the one image of %.3f is the hero" % [seed_i, w])
				assert_true(NbMotifs.tiers_of(int(e["motif"])) & NbMotifCategory.Tier.HERO != 0, "seed %d: the hero is a hero-tier type" % seed_i)
				assert_true(w <= 0.5, "seed %d: the hero is %.3f of the width (about 40-50 %%)" % [seed_i, w])
				continue
			assert_true(w <= 0.32, "seed %d: no other image above the NB1h anchor size (%.3f)" % [seed_i, w])
			if w >= 0.21:
				big += 1
				assert_true(w >= 0.22 and w <= 0.32, "seed %d: an anchor of %.3f" % [seed_i, w])
				assert_true(NbMotifs.tiers_of(int(e["motif"])) & NbMotifCategory.Tier.HERO != 0, "seed %d: an anchor is a hero-tier type" % seed_i)
			elif w <= 0.08:
				small += 1
			else:
				mid += 1
		assert_eq(heroes, 1, "seed %d: exactly one hero image" % seed_i)
		assert_true(big <= 1, "seed %d: %d NB1h-size anchors besides the hero" % [seed_i, big])
		assert_true(small >= 3, "seed %d: %d small images" % [seed_i, small])
		assert_true(mid >= 2, "seed %d: %d mid images" % [seed_i, mid])


## NB1f.3: no lone letters: every text piece (words, tag words, stamps) is a whole word of at least 2 characters.
func test_no_lone_letters() -> void:
	for seed_i in [1, 2, 3, 11, 13, 17, 19, 24, 31, 40]:
		for e in NotebookCover.layout(seed_i, NotebookCover.DESIGN_SIZE, true):
			var t: String = e["text"]
			if t != "":
				assert_true(t.length() >= 2, "seed %d: '%s' is a whole word" % [seed_i, t])
	for w in NotebookCover.TAG_WORDS:
		assert_true(w.length() >= 3, "tag word %s" % w)


## NB1g.3: the drips are a per-pixel pass over the letters' own pixels: every drip pixel is connected, through drip pixels only, to a
## letter pixel (no floating roots, e.g. under the A's open counter), in the title and the operative names; deterministic.
func test_drips_are_attached_to_the_letters() -> void:
	for word in ["ROSTER", "ARCHIVE", "GHOST", "RIGGER", "SAPPER", "A", "HALCYON"]:
		var sd: int = NbHash.seed_of(word)
		var r: Dictionary = DripPass.build(word, 100, sd, -1)
		var mask: Image = r["mask"]
		var drips: Image = r["image"]
		var wd: int = mask.get_width()
		var ht: int = mask.get_height()
		assert_eq(drips.get_size(), mask.get_size(), "%s: one pixel grid" % word)
		var seen := PackedByteArray()
		seen.resize(wd * ht)
		var stack: Array[Vector2i] = []
		for y in ht:
			for x in wd:
				if mask.get_pixel(x, y).r > 0.5:
					seen[y * wd + x] = 1
					stack.append(Vector2i(x, y))
		while not stack.is_empty():
			var c: Vector2i = stack.pop_back()
			for dv in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q: Vector2i = c + dv
				if q.x < 0 or q.y < 0 or q.x >= wd or q.y >= ht or seen[q.y * wd + q.x] == 1:
					continue
				if drips.get_pixel(q.x, q.y).a > 0.0:
					seen[q.y * wd + q.x] = 1
					stack.append(q)
		var lone: int = 0
		var drip_px: int = 0
		for y in ht:
			for x in wd:
				if drips.get_pixel(x, y).a > 0.0 and mask.get_pixel(x, y).r < 0.5:
					drip_px += 1
					if seen[y * wd + x] == 0:
						lone += 1
		assert_eq(lone, 0, "%s: every drip pixel hangs from a letter pixel" % word)
		assert_true(drip_px > 0 or word == "A", "%s: has drips" % word)
		assert_true((r["roots"] as Array).size() >= 1, "%s: roots placed" % word)
		# a drip pixel needs ink in its own column above it (a column with no ink draws none)
		for y in ht:
			for x in wd:
				if drips.get_pixel(x, y).a > 0.0:
					var ink_above: bool = false
					for yy in range(y, -1, -1):
						if mask.get_pixel(x, yy).r > 0.5:
							ink_above = true
							break
					assert_true(ink_above, "%s: drip pixel (%d,%d) has ink above" % [word, x, y])
		assert_eq(DripPass.build(word, 100, sd, -1)["image"].get_data(), drips.get_data(), "%s: deterministic" % word)
	assert_ne(DripPass.build("ARCHIVE", 100, 5, -1)["image"].get_data(), DripPass.build("ARCHIVE", 100, 6, -1)["image"].get_data(), "another seed, other drips")


## NB1g.3: the beads are smaller than NB1f's (0.85 of the neck width), and a capped count keeps fewer roots.
func test_drip_beads_smaller_and_cap_keeps_fewer() -> void:
	assert_true(GraffitiTitle.DRIP_TIP_K <= 0.7, "smaller drops")
	var all_n: int = (DripPass.build("BREAKER", 60, 3, -1)["roots"] as Array).size()
	var few_n: int = (DripPass.build("BREAKER", 60, 3, 3)["roots"] as Array).size()
	assert_true(few_n < all_n and few_n >= 1, "cap 3 keeps a few clumps (%d of %d)" % [few_n, all_n])


# --- NB1h painted motifs ---------------------------------------------------------------------------

## The number of distinct colours in an image (a flat sticker shape has a handful; a shaded illustration has many).
func _tones(img: Image) -> int:
	var seen: Dictionary = {}
	for y in range(0, img.get_height(), 2):
		for x in range(0, img.get_width(), 2):
			var c: Color = img.get_pixel(x, y)
			if c.a > 0.9:
				seen[c.to_rgba32() & 0xF0F0F0F0] = true
	return seen.size()


## NB1h.1: a motif renders the same pixels for the same (motif, size, colours, key), other pixels for another key, and every motif
## is a shaded illustration (many tones, a heavy dark contour), not a few flat polygons.
func test_motif_render_is_deterministic_per_seed_and_shaded() -> void:
	var a := NbPalette.H_FF3DA8
	var b := NbPalette.H_5CE1FF
	for id in NbMotifs.count():
		var img: Image = NbMotifs.render(id, 48, a, b, 7)
		assert_eq(img.get_data(), NbMotifs.render(id, 48, a, b, 7).get_data(), "%s: same key, same pixels" % NbMotifs.name_of(id))
		assert_true(_tones(img) >= 24, "%s: shaded (%d tones)" % [NbMotifs.name_of(id), _tones(img)])
	for id in [skull_m, robot_m, mech_m]:
		assert_ne(NbMotifs.render(id, 48, a, b, 7).get_data(), NbMotifs.render(id, 48, a, b, 8).get_data(), "%s: another key differs" % NbMotifs.name_of(id))
	assert_true(_tones(NbMotifs.render(skull_m, 96, a, b, 3)) >= 60, "the skull has many bone tones, traces and hatching")


## NB1h.3: the robot head comes in at least 3 designs, picked by key.
func test_robot_heads_have_three_designs() -> void:
	var by_design: Dictionary = {}
	for k in 64:
		by_design[NbHash.index(k, 3, NbMotifArt.ROBOT_DESIGNS)] = k
	assert_true(NbMotifArt.ROBOT_DESIGNS >= 3 and by_design.size() == NbMotifArt.ROBOT_DESIGNS, "every design shows")
	var imgs: Array = []
	for d in by_design:
		imgs.append(NbMotifs.render(robot_m, 40, NbPalette.H_7CFF3A, NbPalette.H_FF8A2A, by_design[d]).get_data())
	for i in imgs.size():
		for j in range(i + 1, imgs.size()):
			assert_ne(imgs[i], imgs[j], "designs %d and %d differ" % [i, j])


## NB1h.1: the texture is painted once per (motif, size, colours, key) and then served from the cache; prewarm fills it.
func test_motif_texture_cache_hit() -> void:
	NbMotifs.clear_cache()
	var t1: ImageTexture = NbMotifs.texture(gear_m, 32, NbPalette.H_FF3DA8, NbPalette.H_5CE1FF, 5)
	var t2: ImageTexture = NbMotifs.texture(gear_m, 32, NbPalette.H_FF3DA8, NbPalette.H_5CE1FF, 5)
	assert_same(t1, t2, "same texture object")
	var st: Dictionary = NbMotifs.cache_stats()
	assert_eq([st["misses"], st["hits"], st["size"]], [1, 1, 1], "one paint, one hit")
	assert_eq(NbMotifs.half_px_for(29.0), NbMotifs.half_px_for(29.5), "nearby sizes share a texture")
	var n: int = NotebookCover.prewarm(11, Vector2(280.0, 370.0))
	var before: Dictionary = NbMotifs.cache_stats()
	assert_eq(NotebookCover.prewarm(11, Vector2(280.0, 370.0)), n, "same motifs")
	assert_eq(int(NbMotifs.cache_stats()["misses"]), int(before["misses"]), "warm: no new paints")
	NbMotifs.clear_cache()


# --- NB1i one hero image, less clutter -------------------------------------------------------------

## NB1i.1: the hero sits in the lower half below the label (like nb_ref_2's skull), a few tags / stickers overlap its edges and draw
## above it; the hero is painted with its own flag (its own cached texture).
func test_one_hero_below_the_label_with_pieces_over_its_edges() -> void:
	var size := Vector2(560.0, 740.0)
	var label := NotebookCover.label_for(size, true)
	for seed_i in [11, 13, 17, 19, 24, 31, 40, 52]:
		var a: Array[Dictionary] = NotebookCover.layout(seed_i, size, true)
		var hero: Dictionary = {}
		for e in a:
			if e.get("hero", false):
				assert_true(hero.is_empty(), "seed %d: one hero" % seed_i)
				hero = e
		assert_false(hero.is_empty(), "seed %d: has a hero" % seed_i)
		var hr: Rect2 = hero["rect"]
		assert_true(hr.position.y >= label.end.y, "seed %d: below the label" % seed_i)
		assert_true(hr.get_center().y >= size.y * 0.5, "seed %d: in the lower half" % seed_i)
		var over: int = 0
		var hero_at: int = a.find(hero)
		for i in a.size():
			var e: Dictionary = a[i]
			if e.get("over", false):
				assert_true((e["rect"] as Rect2).intersects(hr), "seed %d: an edge piece overlaps the hero" % seed_i)
				assert_true(i > hero_at, "seed %d: and draws above it" % seed_i)
				assert_true(e["grp"] == NotebookCover.G_STICKER or e["grp"] == NotebookCover.G_LETTER, "a tag or a sticker")
				over += 1
		assert_true(over >= 2 and over <= NotebookCover.HERO_EDGE_PIECES, "seed %d: %d pieces over its edges" % [seed_i, over])


## NB1i.3: about 15-20 % fewer pieces than NB1h (359 over these eight seeds, splats not counted).
func test_less_clutter_than_nb1h() -> void:
	var total: int = 0
	for seed_i in [11, 13, 17, 19, 24, 31, 40, 52]:
		for e in NotebookCover.layout(seed_i, NotebookCover.DESIGN_SIZE, true):
			if e["grp"] != NotebookCover.G_DECO:
				total += 1
	var k: float = float(total) / 359.0
	assert_true(k >= 0.78 and k <= 0.87, "%d pieces, %.2f of NB1h" % [total, k])


## The number of opaque pixels whose luminance steps by more than 0.08 to the right-hand neighbour (fine detail: pits, hairlines,
## scratches, tonal steps).
func _detail(img: Image) -> int:
	var n: int = 0
	for y in img.get_height():
		for x in img.get_width() - 1:
			var c: Color = img.get_pixel(x, y)
			if c.a > 0.9 and absf(c.get_luminance() - img.get_pixel(x + 1, y).get_luminance()) > 0.08:
				n += 1
	return n


## NB1i.2: the hero render adds its detail layers (tonal steps, pits, hairline cracks, thin traces; seams and wear on robots): finer
## detail than the same motif painted as a plain image at the same size, deterministic, and only when the size holds them.
func test_hero_render_has_more_detail() -> void:
	var a := NbPalette.H_FF3DA8
	var b := NbPalette.H_5CE1FF
	for id in [skull_m, robot_m, mech_m]:
		var plain: Image = NbMotifs.render(id, 160, a, b, 7)
		var hero: Image = NbMotifs.render(id, 160, a, b, 7, true)
		assert_eq(hero.get_data(), NbMotifs.render(id, 160, a, b, 7, true).get_data(), "%s: hero deterministic" % NbMotifs.name_of(id))
		assert_ne(hero.get_data(), plain.get_data(), "%s: the hero layers paint" % NbMotifs.name_of(id))
		assert_true(_detail(hero) > _detail(plain) * 1.15, "%s: finer detail (%d vs %d edges)" % [NbMotifs.name_of(id), _detail(hero), _detail(plain)])
	var tiny: Image = NbMotifs.render(skull_m, 24, a, b, 7, true)
	assert_eq(tiny.get_data(), NbMotifs.render(skull_m, 24, a, b, 7).get_data(), "too small for the hero layers: none painted")
	NbMotifs.clear_cache()
	assert_ne(NbMotifs.texture(skull_m, 64, a, b, 3, true), NbMotifs.texture(skull_m, 64, a, b, 3), "own cache entry")
	NbMotifs.clear_cache()



# --- NB1j skull teeth, image categories --------------------------------------------------------------

## NB1j.1: the teeth follow a C-shaped arch like nb_ref_2: largest at the centre, narrower and shorter toward the sides, the bite line
## lifting at the sides, each tooth tooth-shaped (crown wider than its root end), both rows, symmetric.
func test_skull_teeth_arch_and_tooth_shape() -> void:
	for n in [NbMotifArt.TEETH_N.x, NbMotifArt.TEETH_N.y]:
		for upper in [true, false]:
			var arch: Array[Dictionary] = NbMotifArt.teeth_arch(n, upper)
			assert_eq(arch.size(), n, "%d teeth in the row" % n)
			var mid: int = n / 2
			for i in range(mid, n - 1):  # centre out to the right
				assert_true(float(arch[i + 1]["w"]) < float(arch[i]["w"]), "n %d: tooth %d narrower than %d" % [n, i + 1, i])
				assert_true(float(arch[i + 1]["h"]) < float(arch[i]["h"]), "n %d: tooth %d shorter than %d" % [n, i + 1, i])
				assert_true((arch[i + 1]["pos"] as Vector2).y < (arch[i]["pos"] as Vector2).y, "n %d: the bite lifts toward the side (C)" % n)
			for i in range(1, mid):  # centre out to the left
				assert_true(float(arch[i - 1]["w"]) < float(arch[i]["w"]), "n %d: left tooth %d narrower" % [n, i - 1])
			for i in n:
				assert_almost_eq(float(arch[i]["w"]), float(arch[n - 1 - i]["w"]), 0.0001, "symmetric widths")
			assert_true(float(arch[mid]["w"]) > float(arch[n - 1]["w"]) * 1.8, "the centre tooth is much bigger than the end one")
			var shape: PackedVector2Array = NbMotifArt.tooth_shape(arch[mid], upper)
			var e: Dictionary = arch[mid]
			var crown_w: float = _span_at(shape, (e["pos"] as Vector2).y + (-1.0 if upper else 1.0) * float(e["h"]) * 0.3)
			var root_w: float = _span_at(shape, (e["pos"] as Vector2).y + (-1.0 if upper else 1.0) * float(e["h"]) * 0.95)
			assert_true(root_w < crown_w * 0.9, "a tooth tapers to its root (%.3f vs %.3f)" % [root_w, crown_w])


## The width of a polygon along the horizontal line at `y`.
func _span_at(poly: PackedVector2Array, y: float) -> float:
	var xs: Array[float] = []
	for i in poly.size():
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[(i + 1) % poly.size()]
		if (a.y - y) * (b.y - y) <= 0.0 and a.y != b.y:
			xs.append(lerpf(a.x, b.x, (y - a.y) / (b.y - a.y)))
	if xs.size() < 2:
		return 0.0
	return xs.max() - xs.min()


## NB1j.2: every category has 3-8 types (unique ids across categories), at least one per size tier, and 8-15 like-minded words
## (upper case, short, no placeholder words).
func test_categories_have_types_tiers_and_words() -> void:
	var cats: Array = NbMotifCategory.all()
	assert_true(cats.size() >= 4, "at least the four NB1j categories (%d)" % cats.size())
	for need in [&"skulls", &"machines", &"hacking", &"medical"]:
		assert_not_null(NbMotifCategory.find(need), "category %s" % need)
	var seen: Dictionary = {}
	for c in cats:
		var cat: NbMotifCategory = c
		assert_true(cat.types.size() >= NbMotifCategory.TYPES_MIN and cat.types.size() <= NbMotifCategory.TYPES_MAX, "%s: %d types" % [cat.id, cat.types.size()])
		assert_true(cat.words.size() >= NbMotifCategory.WORDS_MIN and cat.words.size() <= NbMotifCategory.WORDS_MAX, "%s: %d words" % [cat.id, cat.words.size()])
		assert_ne(cat.display_name, "", "%s has a display name" % cat.id)
		for tier in NbMotifCategory.TIERS:
			assert_false(cat.types_for(tier).is_empty(), "%s has a type for tier %d" % [cat.id, tier])
		for t in cat.type_ids():
			assert_false(seen.has(t), "type id %s is unique" % t)
			seen[t] = true
			assert_true(NbMotifs.id_of(t) >= 0, "%s is in the flat motif list" % t)
		for w in cat.words:
			assert_eq(w, w.to_upper(), "%s: %s is upper case" % [cat.id, w])
			assert_true(w.length() >= 2 and w.length() <= NbMotifCategory.WORD_LEN_MAX, "%s: %s length" % [cat.id, w])
			for banned in BANNED_WORDS:
				assert_false(w.contains(banned), "%s: no placeholder word %s" % [cat.id, w])
	assert_eq(seen.size(), NbMotifs.count(), "the flat list holds every type once")


## NB1j.2: every type renders deterministically at each tier it claims (hero with its hero layers), paints something and is shaded.
func test_every_category_type_renders_at_its_tiers() -> void:
	var a := NbPalette.H_7CFF3A
	var b := NbPalette.H_B04DFF
	var px: Array[int] = [112, 48, 24]
	for id in NbMotifs.count():
		for ti in NbMotifCategory.TIERS.size():
			if not (NbMotifs.tiers_of(id) & NbMotifCategory.TIERS[ti]):
				continue
			var img: Image = NbMotifs.render(id, px[ti], a, b, 5, ti == 0)
			assert_eq(img.get_data(), NbMotifs.render(id, px[ti], a, b, 5, ti == 0).get_data(), "%s %s: deterministic" % [NbMotifs.name_of(id), NbMotifCategory.TIER_NAMES[ti]])
			var opaque: int = 0
			for y in range(0, img.get_height(), 3):
				for x in range(0, img.get_width(), 3):
					if img.get_pixel(x, y).a > 0.9:
						opaque += 1
			assert_true(opaque > (img.get_width() * img.get_height()) / 90, "%s %s: paints (%d)" % [NbMotifs.name_of(id), NbMotifCategory.TIER_NAMES[ti], opaque])
			if ti == 0:
				assert_true(_tones(img) >= 40, "%s: hero shaded (%d tones)" % [NbMotifs.name_of(id), _tones(img)])


## Seeds searched for a lead of every category (12 categories: seeds 1..40 alone can miss one by chance).
const LEAD_SEARCH_SEEDS := 300


## NB1j.2: the cover's categories are picked by seed: a lead with a hero type (the hero is one of its types), 1-2 different supports;
## the images and most words come from them; every category leads some cover.
func test_cover_categories_are_seeded_and_lead_the_hero_and_words() -> void:
	var leads: Dictionary = {}
	var lead_words: int = 0
	var words: int = 0
	var in_cats: int = 0
	var images: int = 0
	for seed_i in range(1, 41):
		var cats: Array[StringName] = NotebookCover.cover_categories(seed_i)
		assert_eq(cats, NotebookCover.cover_categories(seed_i), "seed %d: same categories" % seed_i)
		assert_true(cats.size() >= 2 and cats.size() <= 3, "seed %d: a lead and 1-2 supports" % seed_i)
		var uniq: Dictionary = {}
		for c in cats:
			uniq[c] = true
		assert_eq(uniq.size(), cats.size(), "seed %d: all different" % seed_i)
		leads[cats[0]] = true
		if seed_i > 8:
			continue
		for e in NotebookCover.layout(seed_i, NotebookCover.DESIGN_SIZE, true):
			if e.get("hero", false):
				assert_eq(NbMotifs.category_of(int(e["motif"])), cats[0], "seed %d: the hero is of the lead category" % seed_i)
			elif e["kind"] == &"motif":
				images += 1
				if cats.has(NbMotifs.category_of(int(e["motif"]))):
					in_cats += 1
			elif e["grp"] == NotebookCover.G_WORD:
				words += 1
				if NbMotifCategory.find(cats[0]).words.has(String(e["text"])):
					lead_words += 1
	for seed_i in range(41, LEAD_SEARCH_SEEDS):
		leads[NotebookCover.cover_categories(seed_i)[0]] = true
	assert_eq(leads.size(), NbMotifCategory.all().size(), "every category leads some cover (%d)" % leads.size())
	assert_true(float(in_cats) >= float(images) * 0.85, "the images come from the cover's categories (%d / %d)" % [in_cats, images])
	assert_true(float(lead_words) >= float(words) * 0.4, "the lead gives most words (%d / %d)" % [lead_words, words])


# --- NB1m ship blockers ---------------------------------------------------------------------------

## Draws one generated cover (its title drips included) from its own _draw.
class CoverHost extends Control:
	var cover_seed: int = 1
	const SIZE := Vector2(420.0, 560.0)

	func _ready() -> void:
		NbFontWarm.attach(self)

	func _draw() -> void:
		NotebookCover.generate(self, Rect2(Vector2.ZERO, SIZE), cover_seed)
		GraffitiPaint.paint(self, Vector2(40.0, 120.0), "ROSTER", 72, 11)


## Share of an image's pixels (sampled on a grid of about 48 x 48) that are mostly opaque.
func _opaque_share(img: Image) -> float:
	if img == null or img.is_empty():
		return 0.0
	var step: int = maxi(1, mini(img.get_width(), img.get_height()) / 48)
	var n: int = 0
	var all: int = 0
	for y in range(0, img.get_height(), step):
		for x in range(0, img.get_width(), step):
			all += 1
			if img.get_pixel(x, y).a > 0.5:
				n += 1
	return float(n) / float(all)


## NB1m.1: twelve covers (one led by each category) drawn in one run keep every texture they drew alive after the kit's caches
## clear (a freed texture's RID draws as the renderer's white default: the solid tag / drip / motif rectangles of nb1l_roster_2),
## and no cached drip or motif texture is itself a solid fill.
func test_twelve_covers_keep_their_textures_through_cache_eviction() -> void:
	NbMotifs.clear_cache()
	DripPass.clear_cache()
	var hosts: Array[CoverHost] = []
	for c: NbMotifCategory in NbMotifCategory.all():
		for s in range(1, 600):
			if NotebookCover.cover_categories(s)[0] == c.id:
				var h := CoverHost.new()
				h.cover_seed = s
				add_child_autofree(h)
				hosts.append(h)
				break
	assert_true(hosts.size() >= 12, "a cover led by every category (%d)" % hosts.size())
	await wait_frames(3)
	var drawn: Array = []
	for t in NbMotifs.cached_textures() + DripPass.cached_textures():
		drawn.append(weakref(t))
	for h in hosts:
		assert_true(NbTexHold.held(h).size() > 3, "cover %d holds its textures (%d)" % [h.cover_seed, NbTexHold.held(h).size()])
	for h in hosts:
		for t: Texture2D in NbTexHold.held(h):
			if t is ImageTexture:
				var img2: Image = t.get_image()
				if img2 != null and t != NotebookCover.marble_texture(h.cover_seed):
					assert_lt(_opaque_share(img2), 0.9, "a held tag / drip / motif texture is not a solid fill (%dx%d)" % [t.get_width(), t.get_height()])
	NbMotifs.clear_cache()
	DripPass.clear_cache()
	var dead: int = 0
	for w: WeakRef in drawn:
		if w.get_ref() == null:
			dead += 1
	assert_eq(dead, 0, "no drawn texture is freed when the caches clear (%d of %d freed)" % [dead, drawn.size()])
	var pass_res: Dictionary = DripPass.for_word("ROSTER", 72, 11, -1)
	assert_lt(_opaque_share(pass_res["image"] as Image), 0.9, "the title's drip pass is not a solid box")


## NB1m.2: the wanted poster letters WANTED at hero and mid sizes and draws a plain header bar when too small to letter cleanly.
func test_wanted_header_is_lettered_at_hero_and_mid_and_plain_when_small() -> void:
	var rebel: GDScript = load(NbMotifCategory.DIR + "rebel.gd")
	assert_true(rebel.header_lettered(176.0), "hero lettered")
	assert_true(rebel.header_lettered(64.0), "mid lettered")
	assert_false(rebel.header_lettered(32.0), "small: a plain bar")
	var id: int = NbMotifs.id_of(&"wanted_poster")
	for k in 8:
		assert_false(NbMotifs.render(id, 32, NbPalette.H_FF3DA8, NbPalette.H_5CE1FF, k).is_empty(), "small poster renders")
