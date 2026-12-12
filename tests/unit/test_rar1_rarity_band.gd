extends GutTest
## RAR1 (art NF50): the rarity ring is a patterned band on the sticker's own inset border: width and inset from the kit recipe,
## each tier its own pattern, the band following the die-cut contour (bursts included), no polyline ring left.

const BODY := Vector2(118.4, 86.4)
const K := 0.8222
const SS := RarityBand.SS


func _row(mask: PackedByteArray, y: int, w: int) -> PackedInt32Array:
	var runs := PackedInt32Array()   # start, length, start, length ...
	var x: int = 0
	while x < w:
		if mask[y * w + x] == 1:
			var s: int = x
			while x < w and mask[y * w + x] == 1:
				x += 1
			runs.append(s)
			runs.append(x - s)
		else:
			x += 1
	return runs


func test_only_the_four_tiers_carry_a_band() -> void:
	for t in ["uncommon", "rare", "epic", "unique"]:
		assert_true(RarityBand.has_band(t), t)
	for t in ["common", "starter", "junk", ""]:
		assert_false(RarityBand.has_band(t), "no band on '%s'" % t)
		assert_null(RarityBand.bake("tag", DefaceDraw.silhouette("tag", BODY), BODY, K, t))


func test_band_width_and_inset_come_from_the_recipe() -> void:
	var r: Dictionary = RarityBand.recipe()
	assert_eq(float(r["inset_base"]), 2.0)
	assert_almost_eq(float(r["band_base"]), 9.72, 0.001)
	assert_almost_eq(RarityBand.band_px(K) / 86.4, 0.0925, 0.002, "9.25 % of the body's min side")
	var shape: PackedVector2Array = DefaceDraw.silhouette("tag", BODY)   # tag: straight edges at mid-height
	var mask: PackedByteArray = RarityBand.band_mask(shape, BODY, K, 0.0)
	var w: int = int(ceil(BODY.x)) * SS
	var h: int = int(ceil(BODY.y)) * SS
	var runs: PackedInt32Array = _row(mask, h / 2, w)
	assert_eq(runs.size(), 4, "a left and a right band on the middle row")
	var right_edge: float = float(w) / SS * 0.5 + BODY.x * 0.5   # the tag's right side is straight (its left is the slanted cut)
	assert_almost_eq(float(runs[2] + runs[3]) / SS, right_edge - RarityBand.inset_px(K), 1.5 / SS, "inset")
	assert_almost_eq(float(runs[3]) / SS, RarityBand.band_px(K), 1.5 / SS, "band width")


func test_band_follows_the_burst_contour_and_closes_at_the_tips() -> void:
	var shape: PackedVector2Array = DefaceDraw.silhouette("burst", BODY)
	var mask: PackedByteArray = RarityBand.band_mask(shape, BODY, K, 0.0)
	var w: int = int(ceil(BODY.x)) * SS
	var h: int = int(ceil(BODY.y)) * SS
	var outer: Array = Geometry2D.offset_polygon(shape, -RarityBand.inset_px(K), Geometry2D.JOIN_ROUND)
	var inner: Array = Geometry2D.offset_polygon(shape, -(RarityBand.inset_px(K) + RarityBand.band_px(K)), Geometry2D.JOIN_ROUND)
	var checked: int = 0
	var bad: int = 0
	for y in range(0, h, 3):
		for x in range(0, w, 3):
			var p := Vector2((float(x) + 0.5) / SS - float(w) / 2.0 / SS, (float(y) + 0.5) / SS - float(h) / 2.0 / SS)
			var near_edge: bool = false
			var in_outer: bool = false
			var in_inner: bool = false
			for o in outer:
				in_outer = in_outer or Geometry2D.is_point_in_polygon(p, o)
			for o in inner:
				in_inner = in_inner or Geometry2D.is_point_in_polygon(p, o)
			for o in outer + inner:
				var pts: PackedVector2Array = o
				for i in pts.size():
					var c: Vector2 = Geometry2D.get_closest_point_to_segment(p, pts[i], pts[(i + 1) % pts.size()])
					near_edge = near_edge or c.distance_to(p) < 1.5 / SS
			if near_edge:
				continue
			checked += 1
			if (mask[y * w + x] == 1) != (in_outer and not in_inner):
				bad += 1
	assert_gt(checked, 500)
	assert_eq(bad, 0, "the band is exactly outer minus inner")
	var tip: Vector2 = shape[0] * ((shape[0].length() - 3.0) / shape[0].length())   # just inside a spike tip
	var ti := Vector2i(int(tip.x * SS + w / 2.0), int(tip.y * SS + h / 2.0))
	assert_eq(mask[ti.y * w + ti.x], 1, "the band is solid at a spike tip")
	assert_eq(mask[(h / 2) * w + w / 2], 0, "no band at the centre")


func test_each_tier_has_its_own_pattern_and_color() -> void:
	var shape: PackedVector2Array = DefaceDraw.silhouette("tag", BODY)
	var covers: Dictionary = {}
	var imgs: Array[Image] = []
	for t in ["uncommon", "rare", "epic", "unique"]:
		var img: Image = RarityBand.bake("tag", shape, BODY, K, t)
		assert_not_null(img, t)
		imgs.append(img)
		var tier_px: int = 0
		var ink_px: int = 0
		var col: Color = RarityBand.tier_color(t)
		for y in img.get_height():
			for x in img.get_width():
				var c: Color = img.get_pixel(x, y)
				if c.a > 0.99 and c.is_equal_approx(col):
					tier_px += 1
				elif c.a > 0.99 and c.r < 0.1 and c.g < 0.1:
					ink_px += 1
		covers[t] = tier_px
		assert_gt(tier_px, 50, "%s paints its color" % t)
		assert_gt(ink_px, 20, "%s has a black outline on its shapes" % t)
	assert_lt(covers["uncommon"], covers["rare"], "sparse diagonal vs dense diagonal")
	for i in 4:
		for j in range(i + 1, 4):
			var diff: int = 0
			for y in range(0, imgs[i].get_height(), 2):
				for x in range(0, imgs[i].get_width(), 2):
					if (imgs[i].get_pixel(x, y).a > 0.5) != (imgs[j].get_pixel(x, y).a > 0.5):
						diff += 1
			assert_gt(diff, 100, "tiers %d and %d differ as masks" % [i, j])


func test_no_polyline_ring_is_left_in_the_sticker() -> void:
	var src: String = FileAccess.get_file_as_string("res://scripts/ui/b_reward/b_reward_sticker.gd")
	assert_false(src.contains("RARITY_RING_PX"))
	assert_false(src.contains("RARITY_INSET_PX"))
	assert_true(src.contains("RarityBand.draw"))
