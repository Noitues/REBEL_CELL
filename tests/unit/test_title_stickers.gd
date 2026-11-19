extends GutTest
## A-202 title option A (round 33, designer-locked): the baked title plan stickers (tools/art/title_sticker_baker.tscn).
## - the index lists every word the look bakes (A-217: BREACH only; SIMULATE is off the title, its key "" so it is not
##   baked, the baker rebuilds it when keyed), each image named as VerbSticker loads it (TITLE1 b_title_look
##   `verb_art`: <key>.png, <key>_burst_N.png) and existing;
## - a glitch set's calm and burst frames share ONE die-cut: every baked burst has the calm frame's size and alpha, pixel
##   for pixel (and differs in colour); the baker's keep_alpha gives that on any image (synthetic);
## - the glitch never changes alpha and never touches pixels outside the lettering (synthetic image);
## - every baked word carries its own soft drop shadow (under 0.5 alpha, so VerbSticker finds the die-cut body) on its
##   far side; the bake uses no game RNG.


func _img(path: String) -> Image:
	var img := Image.load_from_file(ProjectSettings.globalize_path(path))
	if img != null:
		img.convert(Image.FORMAT_RGBA8)
	return img


func test_index_lists_the_baked_words() -> void:
	var idx: TitleStickerIndex = load(TitleStickerIndex.PATH) as TitleStickerIndex
	assert_not_null(idx, "the baker wrote the index")
	var look := TitleStickerLook.shared()
	for w: String in look.bake_keys:
		var key := String(look.bake_keys[w])
		assert_eq(idx.entries.has(w), key != "", w)
		if key == "":
			continue
		var e: Dictionary = idx.entries[w]
		assert_eq(String(e["rest"]), VerbSticker.ART_DIR + key + ".png", "%s: VerbSticker's name" % w)
		assert_not_null(_img(String(e["rest"])), "%s at rest exists" % w)
		for n in (e["bursts"] as Array).size():
			assert_eq(String(e["bursts"][n]), VerbSticker.ART_DIR + "%s_burst_%d.png" % [key, n])
		assert_gt(float(e["lettering_px"]), 0.0)
	assert_true((idx.entries["BREACH"]["bursts"] as Array).is_empty())
	assert_false(idx.entries.has("SIMULATE"), "A-217: SIMULATE is not baked")
	assert_false(ResourceLoader.exists(VerbSticker.ART_DIR + "simulate.png"), "A-217: no SIMULATE art left")
	var verb_art: Dictionary = load("res://content/config/b_title_look.tres").get("verb_art")
	for w: String in idx.entries:
		var b: Array = idx.entries[w]["bursts"]
		assert_true(b.is_empty() or b.size() == look.burst_frames, "%s: the look's burst frames" % w)
		assert_true(verb_art.values().has(String(look.bake_keys[w])), "the title's verb_art reads the %s key" % w)


func test_glitch_frames_share_one_die_cut() -> void:
	var idx: TitleStickerIndex = load(TitleStickerIndex.PATH) as TitleStickerIndex
	for w: String in idx.entries:
		_same_die_cut(String(idx.entries[w]["rest"]), idx.entries[w]["bursts"] as Array)
	# The baker's rule on any image: keep_alpha gives a burst the calm frame's alpha, pixel for pixel.
	var calm := Image.create(40, 20, false, Image.FORMAT_RGBA8)
	var burst := Image.create(40, 20, false, Image.FORMAT_RGBA8)
	for y in 20:
		for x in 40:
			calm.set_pixel(x, y, Color(1, 1, 1, 1.0 if x > 4 and x < 35 else 0.0))
			burst.set_pixel(x, y, Color(0.9, 0.2, 0.5, 1.0 if x > 2 and x < 37 else 0.0))
	TitleStickerGlitch.keep_alpha(burst, calm)
	var off := 0
	for y in 20:
		for x in 40:
			if burst.get_pixel(x, y).a != calm.get_pixel(x, y).a:
				off += 1
	assert_eq(off, 0, "keep_alpha: the burst's die-cut is the calm frame's")


func _same_die_cut(rest: String, bursts: Array) -> void:
	var calm: Image = _img(rest)
	var a: PackedByteArray = calm.get_data()
	for p in bursts:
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


func test_baked_words_carry_their_own_shadow() -> void:
	var idx: TitleStickerIndex = load(TitleStickerIndex.PATH) as TitleStickerIndex
	for w: String in idx.entries:
		var img: Image = _img(String(idx.entries[w]["rest"]))
		var body: Rect2 = VerbSticker._opaque_rect(img)
		var shade: int = 0
		for y in range(int(body.end.y), img.get_height()):
			for x in range(int(body.position.x), int(body.end.x)):
				var a: float = img.get_pixel(x, y).a
				assert_true(a <= 0.5, "%s: the shadow stays under the body's alpha cut" % w)
				if a > 0.05:
					shade += 1
		assert_gt(shade, 0, "%s: a shadow falls below the die-cut" % w)
		var mid := int(body.get_center().y)
		var right: float = img.get_pixel(int(body.end.x) + 2, mid).a
		var left: float = img.get_pixel(int(body.position.x) - 3, mid).a
		assert_gt(right, left, "%s: the shadow falls to the right" % w)


func test_bake_uses_no_game_rng() -> void:
	for p: String in ["res://tools/art/title_sticker_baker.gd", "res://scripts/ui/kit/materials/title_sticker_canvas.gd",
			"res://scripts/ui/kit/materials/title_sticker_glitch.gd", "res://scripts/ui/kit/materials/fist_pictogram.gd",
			"res://scripts/ui/kit/materials/title_sticker_shadow.gd"]:
		var src: String = FileAccess.get_file_as_string(p)
		for bad: String in ["randf(", "randi(", "randomize(", "RandomNumberGenerator"]:
			assert_false(src.contains(bad), "%s uses %s" % [p, bad])
