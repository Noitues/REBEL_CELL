extends GutTest
## KVG2: the BLOCK / PATCH die-cut sticker and the TAKEN / LOST stamp are pure functions of their key (no global RNG) and keep the kit's ratios.

const ST := {"wedge": 4, "t0": 2.5, "kind": "act", "type": "BLOCK"}


func test_same_key_same_sticker() -> void:
	var a: PackedVector2Array = FwSenditStickerArt.paper_poly(FwSenditStickerArt.rng_for(ST, 4, "sticker"))
	var b: PackedVector2Array = FwSenditStickerArt.paper_poly(FwSenditStickerArt.rng_for(ST, 4, "sticker"))
	assert_eq(a, b)
	assert_ne(a, FwSenditStickerArt.paper_poly(FwSenditStickerArt.rng_for(ST, 5, "sticker")), "another target is another cut")
	assert_eq(FwSenditStickerArt.tilt_deg(FwSenditStickerArt.rng_for(ST, 4, "t")), FwSenditStickerArt.tilt_deg(FwSenditStickerArt.rng_for(ST, 4, "t")))


func test_paper_margin_surrounds_the_slab() -> void:
	var p: PackedVector2Array = FwSenditStickerArt.paper_poly(FwSenditStickerArt.rng_for(ST, 1, "sticker"))
	var lo := Vector2(1e9, 1e9)
	var hi := Vector2(-1e9, -1e9)
	for q: Vector2 in p:
		lo = lo.min(q)
		hi = hi.max(q)
	var want: Vector2 = FwSenditStickerArt.SLAB * 0.5 + Vector2.ONE * FwKit.DIE_CUT_PX
	assert_almost_eq(hi.x, want.x, FwSenditStickerArt.WOBBLE_PX * 2.0)
	assert_almost_eq(-lo.y, want.y, FwSenditStickerArt.WOBBLE_PX * 2.0)


func test_tilt_is_bounded() -> void:
	for i in 12:
		assert_lte(absf(FwSenditStickerArt.tilt_deg(FwSenditStickerArt.rng_for(ST, i, "t"))), FwSenditStickerArt.TILT_DEG)


func test_stamp_is_ring_plus_glyph_in_kit_ratios() -> void:
	var items: Array[Dictionary] = FwSenditStickerArt.stamp_items(Vector2(100, 100), 53.857, Color("#ff2a4a"), 6)
	assert_eq(items.size(), 2)
	assert_eq(String(items[0]["class"]), "ring")
	assert_eq(items[0]["filters"], ["wvTornP2"])
	assert_almost_eq(float(items[0]["stroke_width_px"]), 7.09, 0.02)
	assert_almost_eq(float(items[1]["scale"]), 0.8105, 0.002)
	assert_eq(String(items[1]["sprite"]), "shape_01")
