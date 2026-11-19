extends GutTest
## A-202 title option A (round 33, designer-locked): the baked title plan stickers (tools/art/title_sticker_baker.tscn).
## - the index lists BREACH, SIMULATE (rest = calm + the look's burst frames) and OVERTHROW, and every image exists;
## - SIMULATE's calm and burst frames share ONE die-cut: the same size and the same alpha, pixel for pixel (the
##   burst still differs from the calm);
## - the glitch never changes alpha and never touches pixels outside the lettering (synthetic image);
## - OVERTHROW carries the REBEL_CELL red fist; the bake uses no game RNG.


func _img(path: String) -> Image:
	var img := Image.load_from_file(ProjectSettings.globalize_path(path))
	if img != null:
		img.convert(Image.FORMAT_RGBA8)
	return img


func test_index_lists_the_three_words() -> void:
	var idx: TitleStickerIndex = load(TitleStickerIndex.PATH) as TitleStickerIndex
	assert_not_null(idx, "the baker wrote the index")
	for w: String in ["BREACH", "SIMULATE", "OVERTHROW"]:
		assert_true(idx.entries.has(w), w)
		var e: Dictionary = idx.entries[w]
		assert_not_null(_img(String(e["rest"])), "%s at rest exists" % w)
		assert_gt(float(e["lettering_px"]), 0.0)
	assert_eq((idx.entries["SIMULATE"]["bursts"] as Array).size(), TitleStickerLook.shared().burst_frames)
	assert_true((idx.entries["BREACH"]["bursts"] as Array).is_empty())


func test_simulate_frames_share_one_die_cut() -> void:
	var idx: TitleStickerIndex = load(TitleStickerIndex.PATH) as TitleStickerIndex
	var calm: Image = _img(String(idx.entries["SIMULATE"]["rest"]))
	var a: PackedByteArray = calm.get_data()
	for p in (idx.entries["SIMULATE"]["bursts"] as Array):
		var b: Image = _img(String(p))
		assert_eq(b.get_size(), calm.get_size(), "%s: same size as the calm frame" % p)
		var d: PackedByteArray = b.get_data()
		var alpha_diff: int = 0
		var rgb_diff: int = 0
		for i in range(0, a.size(), 4):
			if a[i + 3] != d[i + 3]:
				alpha_diff += 1
			var changed: bool = a[i] != d[i] or a[i + 1] != d[i + 1] or a[i + 2] != d[i + 2]
			if changed:
				rgb_diff += 1
		assert_eq(alpha_diff, 0, "%s: the die-cut silhouette is identical to the calm frame's" % p)
		assert_gt(rgb_diff, 0, "%s: the burst shows (it is not the calm frame)" % p)


func test_glitch_keeps_alpha_and_stays_inside_the_letters() -> void:
	var look := TitleStickerLook.shared()
	var w := 200
	var h := 80
	var art := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var letters := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var fill := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var cut: bool = x > 4 and x < w - 4 and y > 4 and y < h - 4
			var inl: bool = x > 20 and x < w - 20 and y > 15 and y < h - 15
			var inf: bool = x > 28 and x < w - 28 and y > 22 and y < h - 22
			art.set_pixel(x, y, Color(1, 1, 1, 1) if cut and not inl else (Color(0.1, 0.1, 0.1, 1) if inl and not inf else (Color(0.9, 0.9, 0.95, 1) if inf else Color(0, 0, 0, 0))))
			# a varied fill, so a shifted band shows
			if inf and (x / 7) % 2 == 0:
				art.set_pixel(x, y, Color(0.5, 0.6, 0.7, 1))
			letters.set_pixel(x, y, Color(1, 1, 1, 1) if inl else Color(0, 0, 0, 0))
			fill.set_pixel(x, y, Color(1, 1, 1, 1) if inf else Color(0, 0, 0, 0))
	var out: Image = TitleStickerGlitch.apply(art, letters, fill, 0, look.burst_strength, look)
	var changed: int = 0
	for y in h:
		for x in w:
			var c0: Color = art.get_pixel(x, y)
			var c1: Color = out.get_pixel(x, y)
			assert_eq(c1.a, c0.a)
			if c0 != c1:
				changed += 1
				assert_true(TitleStickerGlitch.inside(letters, x, y), "changed only inside the lettering (%d, %d)" % [x, y])
	assert_gt(changed, 0, "the burst glitch shows")
	assert_eq(TitleStickerGlitch.apply(art, letters, fill, 0, 0.0, look).get_data(), art.get_data(), "strength 0: unchanged")


func test_overthrow_carries_the_red_fist() -> void:
	var idx: TitleStickerIndex = load(TitleStickerIndex.PATH) as TitleStickerIndex
	var img: Image = _img(String(idx.entries["OVERTHROW"]["rest"]))
	var red: int = 0
	var want: Color = Palette.CORP_REBEL_CELL
	for y in range(0, img.get_height(), 2):
		for x in range(0, img.get_width(), 2):
			var c: Color = img.get_pixel(x, y)
			if c.a > 0.9 and absf(c.h - want.h) < 0.03 and c.s > 0.6 and c.v > 0.5:
				red += 1
	assert_gt(red, 100, "the fist's REBEL_CELL red is on the sticker")


func test_bake_uses_no_game_rng() -> void:
	for p: String in ["res://tools/art/title_sticker_baker.gd", "res://scripts/ui/kit/materials/title_sticker_canvas.gd",
			"res://scripts/ui/kit/materials/title_sticker_glitch.gd", "res://scripts/ui/kit/materials/fist_pictogram.gd"]:
		var src: String = FileAccess.get_file_as_string(p)
		for bad: String in ["randf(", "randi(", "randomize(", "RandomNumberGenerator"]:
			assert_false(src.contains(bad), "%s uses %s" % [p, bad])
