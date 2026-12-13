extends GutTest
## RAR2 (art NF50): the rarity band on the loot offer's kit card faces. The band is the face's own die-cut alpha offset in by the inset
## minus offset in by inset + band (scaled by the drawn scale), the tier pattern with a black outline, printed after the face's paper
## layer; common has none.

const SS := RarityBand.SS


func _view(id: String, tier: String, u: float) -> FwCardView:
	var v := FwCardView.new()
	v.band_tier = tier
	v.band_u = u
	assert_true(v.build(id), id)
	return v


func _cover(img: Image, col: Color) -> int:
	var n: int = 0
	for y in img.get_height():
		for x in img.get_width():
			var c: Color = img.get_pixel(x, y)
			if c.a > 0.99 and c.is_equal_approx(col):
				n += 1
	return n


func test_a_face_at_each_tier_bakes_its_pattern() -> void:
	var covers: Dictionary = {}
	for t in ["uncommon", "rare", "epic", "unique"]:
		var v: FwCardView = _view("FORTIFY", t, 0.8)
		var img: Image = v.band_image()
		assert_not_null(img, t)
		if img != null:
			assert_eq(img.get_width(), 288 * SS)
			covers[t] = _cover(img, RarityBand.tier_color(t))
			assert_gt(covers[t], 200, "%s paints its color" % t)
		v.free()
	if covers.has("uncommon") and covers.has("rare"):
		assert_lt(covers["uncommon"], covers["rare"], "sparse vs dense diagonal")


func test_no_band_on_common() -> void:
	var v: FwCardView = _view("FORTIFY", "common", 0.8)
	assert_null(v.band_image())
	v.free()
	var bare := FwCardView.new()
	assert_null(bare.band_image())
	bare.free()


func test_band_follows_the_alpha_and_its_width_scales_with_the_face() -> void:
	var sil := Image.create(120, 100, false, Image.FORMAT_RGBA8)
	sil.fill_rect(Rect2i(10, 10, 100, 80), Color(1, 1, 1, 1))
	var widths: Array[float] = []
	for u in [0.5, 1.0]:
		var m: Array = RarityBand.alpha_masks(sil, u)
		var band: PackedByteArray = m[0]
		var w: int = int(m[2])
		var y: int = int(m[3]) / 2
		var first: int = -1
		var n: int = 0
		for x in w:
			if band[y * w + x] == 1:
				if first < 0:
					first = x
					assert_almost_eq(float(x) / SS, 10.0 + RarityBand.inset_px(u), 1.5 / SS, "inset at u=%s" % u)
				n += 1
			elif first >= 0:
				break
		widths.append(float(n) / SS)
		assert_almost_eq(float(n) / SS, RarityBand.band_px(u), 1.5 / SS, "band width at u=%s" % u)
	assert_almost_eq(widths[1] / widths[0], 2.0, 0.15, "band width scales with the face scale")


func test_the_band_is_painted_after_the_paper_layer() -> void:
	for pair in [["FORTIFY", "halftone"], ["DRAIN", "zine"], ["SPIKE", ""]]:
		var v: FwCardView = _view(pair[0], "rare", 0.8)
		assert_eq(v.band_after_role(), pair[1], pair[0])
		v.free()


func test_the_sticker_maps_the_card_rarity_to_a_tier_and_a_band_scale() -> void:
	var tiers: Dictionary = {"ALL": "uncommon", "AMPLIFIER": "rare", "BRAND": "unique", "FORTIFY": ""}
	for id in tiers:
		var s: BRewardSticker = BRewardSticker.new().setup(id, 0, null, Vector2(180, 180))
		assert_eq(s.fw_band_tier(), tiers[id], id)
		assert_gt(s.fw_band_u(), 0.0)
		s.free()
	# the band on screen = u (face px per base px) x the drawn scale: a smaller face has a thinner band
	var big: BRewardSticker = BRewardSticker.new().setup("ALL", 0, null, Vector2(180, 180))
	var small: BRewardSticker = BRewardSticker.new().setup("ALL", 0, null, Vector2(90, 90))
	var k_big: float = big.fw_band_u() * (180.0 * 0.8 * 1.25 / 288.0)
	var k_small: float = small.fw_band_u() * (90.0 * 0.8 * 1.25 / 288.0)
	assert_lt(k_small, k_big)
	big.free()
	small.free()
