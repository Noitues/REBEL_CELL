extends GutTest
## RAR4 (art NF52): the rarity is a spray halo painted on the page behind the sticker, one size and shape for every tier (the tier is the
## color only), 3 variants + mirror picked by crc32(card id), slot cap A on the reward row, page-paint motion; the NF50 band is gone.

const TIERS: Array = ["uncommon", "rare", "epic", "unique"]
const BOX := Vector2(148, 108)


func _alpha_equal(a: Image, b: Image) -> bool:
	if a.get_size() != b.get_size():
		return false
	for y in a.get_height():
		for x in a.get_width():
			if not is_equal_approx(a.get_pixel(x, y).a, b.get_pixel(x, y).a):
				return false
	return true


func _sticker(rarity5: String, key: String = "RAR4_DEMO") -> BRewardSticker:
	var d := BCardData.new()
	d.kind = "ATTACK"
	d.rarity5 = rarity5
	var st: BRewardSticker = BRewardSticker.new().setup(key, 0, d, BOX)
	add_child_autofree(st)
	return st


func test_crc32_matches_the_known_check_value() -> void:
	assert_eq(TalentWheelHighlight.crc32("123456789"), 0xCBF43926)


func test_variant_comes_from_the_card_id_crc32_never_the_tier() -> void:
	var seen: Dictionary = {}
	for id in ["ACIDRAIN", "FIRESTORM", "BULWARK", "TIMEBOMB", "TOXIN", "ANCHOR", "AEGIS", "PROBE", "FORTIFY", "X1", "X2", "X3"]:
		var vm: Dictionary = RarityHalo.variant_of(id)
		var h: int = TalentWheelHighlight.crc32(id)
		assert_eq(int(vm["v"]), h % 3, id)
		assert_eq(bool(vm["mirror"]), ((h >> 8) & 1) == 1, id)
		seen[int(vm["v"])] = true
		for t in TIERS:
			assert_true(_alpha_equal(RarityHalo.image(t, id, BOX), RarityHalo.image("uncommon", id, BOX)), "%s %s: same shape on every tier" % [id, t])
	assert_eq(seen.size(), 3, "all three variants are used")


func test_tier_is_the_color_only_p2() -> void:
	var want: Dictionary = {"uncommon": [45, 60, 150], "rare": [135, 95, 10], "epic": [140, 25, 50], "unique": [22, 20, 30]}
	for t in TIERS:
		var c: Color = RarityHalo.tier_color(t)
		assert_eq([c.r8, c.g8, c.b8], want[t], t)
		var img: Image = RarityHalo.image(t, "AEGIS", BOX)
		var found: bool = false
		for y in img.get_height():
			for x in img.get_width():
				var px: Color = img.get_pixel(x, y)
				if px.a > 0.5:
					assert_eq([px.r8, px.g8, px.b8], want[t], "%s paints only its color" % t)
					found = true
					break
			if found:
				break
		assert_true(found, t)
	assert_false(RarityHalo.has_halo("common"))
	assert_null(RarityHalo.image("common", "AEGIS", BOX))


func test_one_size_for_every_tier_scaled_by_the_box() -> void:
	var c: Vector2 = RarityHalo.canvas_px(BOX)
	assert_eq(c, Vector2(276, 236))
	for t in TIERS:
		assert_eq(Vector2(RarityHalo.image(t, "PROBE", BOX).get_size()), c, t)
	assert_eq(RarityHalo.canvas_px(BOX * 2.0), Vector2(552, 472), "a bigger box scales the same canvas")
	assert_gt(RarityHalo.image("rare", "PROBE", BOX * 2.0).get_width(), 276, "the 2x texture above 1.5x")


func test_slot_cap_fades_to_nothing_at_the_midline_on_a_neighbour_side() -> void:
	var ramp: float = RarityHalo.ramp_px(BOX)
	assert_eq(ramp, 16.0)
	assert_eq(RarityHalo.cap_factor(0.0, 56.0, 56.0, ramp), 1.0)
	assert_eq(RarityHalo.cap_factor(56.0, 56.0, 56.0, ramp), 0.0, "0 at the right midline")
	assert_eq(RarityHalo.cap_factor(-56.0, 56.0, 56.0, ramp), 0.0, "0 at the left midline")
	assert_almost_eq(RarityHalo.cap_factor(48.0, 56.0, 56.0, ramp), 0.5, 0.001, "half over the ramp")
	assert_eq(RarityHalo.cap_factor(40.0, 56.0, 56.0, ramp), 1.0, "free up to the ramp's start")
	assert_eq(RarityHalo.cap_factor(90.0, -1.0, -1.0, ramp), 1.0, "a free side is not cut")
	assert_eq(RarityHalo.cap_factor(90.0, 56.0, -1.0, ramp), 1.0, "only the neighbour's side is cut")
	var free: Image = RarityHalo.image("rare", "AEGIS", BOX)
	var cut: Image = RarityHalo.image("rare", "AEGIS", BOX, 56.0, 56.0)
	var mid: int = free.get_width() / 2
	for dx in range(56, mid):
		for y in cut.get_height():
			assert_eq(cut.get_pixel(mid + dx, y).a, 0.0, "nothing past the midline (right)")
			assert_eq(cut.get_pixel(mid - 1 - dx, y).a, 0.0, "nothing past the midline (left)")
	var same: int = 0
	for y in free.get_height():
		for x in range(mid - 30, mid + 30):
			if is_equal_approx(free.get_pixel(x, y).a, cut.get_pixel(x, y).a):
				same += 1
	assert_eq(same, free.get_height() * 60, "inside the slot the halo is untouched")
	var half: Image = RarityHalo.image("rare", "AEGIS", BOX, -1.0, 56.0)
	assert_true(_alpha_equal(half.get_region(Rect2i(0, 0, mid, half.get_height())), free.get_region(Rect2i(0, 0, mid, free.get_height()))), "the free (left) side is untouched")


func test_a_lift_leaves_the_halo_a_slam_puffs_it_the_dissolve_fades_it() -> void:
	var st := StickerFxState.new()
	st.reduce_motion = false
	st.set_lifted(true)
	st.step(400.0)
	assert_gt(st.lift_k, 0.5)
	assert_eq(RarityHalo.pose(st), {"scale": 1.0, "alpha": 1.0}, "the halo stays when the sticker lifts")
	st.set_lifted(false)
	st.execute()
	st.step(20.0)
	var p1: Dictionary = RarityHalo.pose(st)
	assert_gt(p1["scale"], 1.0)
	assert_lt(p1["alpha"], 1.0)
	st.step(40.0)   # 3 frames at 60 fps: the full puff
	var p2: Dictionary = RarityHalo.pose(st)
	assert_almost_eq(p2["scale"], 1.08, 0.0001)
	assert_almost_eq(p2["alpha"], 0.7, 0.0001)
	st.step(40.0)   # the sticker has landed
	assert_eq(RarityHalo.pose(st), {"scale": 1.0, "alpha": 1.0})
	var last: float = 1.0
	for i in 100:
		st.step(10.0)
		var a: float = RarityHalo.pose(st)["alpha"]
		assert_lte(a, last + 0.0001, "the fade only falls")
		last = a
		if st.phase == StickerFxState.Phase.DONE:
			break
	assert_eq(st.phase, StickerFxState.Phase.DONE)
	assert_eq(RarityHalo.pose(st)["alpha"], 0.0, "gone with the sticker")
	var half := StickerFxState.new()
	half.reduce_motion = false
	half.execute()
	half.scrub(300.0, 0.5)
	assert_almost_eq(RarityHalo.pose(half)["alpha"], 0.4, 0.0001, "x0.4 half-way")
	assert_eq(RarityHalo.pose(half)["scale"], 1.0, "no scale change in the dissolve")


func test_a_staying_sticker_keeps_its_halo_after_the_slam() -> void:
	var st := StickerFxState.new()
	st.reduce_motion = false
	st.execute(true)
	st.land()
	assert_eq(st.phase, StickerFxState.Phase.REST)
	assert_eq(RarityHalo.pose(st), {"scale": 1.0, "alpha": 1.0})


func test_the_sticker_carries_its_halo_layer_behind_its_paint() -> void:
	var st: BRewardSticker = _sticker("EPIC")
	assert_not_null(st.halo_layer)
	assert_eq(st.halo_layer.tier, "epic")
	assert_lt(st.halo_layer.get_index(), st.get_node("Paint").get_index(), "page paint: under the sticker")
	assert_eq(st.halo_layer.box, BOX)
	assert_null(_sticker("COMMON", "RAR4_C").halo_layer, "common has none")
	st.set_rarity_cap(56.0, -1.0)
	assert_eq(st.halo_layer.cap_left, 56.0)
	st.fx.set_lifted(true)
	assert_eq(st.halo_layer.current_pose()["alpha"], 1.0, "the halo stays on lift")
	st.fx.set_lifted(false)
	st.fx.execute()
	st.fx.complete_motion()   # MotionSkip lands the end state: the sticker and its halo are gone together
	assert_eq(st.halo_layer.current_pose()["alpha"], 0.0)


func test_the_nf50_band_is_gone() -> void:
	assert_false(FileAccess.file_exists("res://scripts/ui/b_reward/rarity_band.gd"))
	assert_false(DirAccess.dir_exists_absolute("res://assets/ui/rarity_ring"))
	var v := FwCardView.new()
	assert_false("band_tier" in v, "the loot face has no band")
	v.free()
	for c in ProjectSettings.get_global_class_list():
		assert_ne(String(c["class"]), "RarityBand")


func test_a_spray_beside_a_neighbour_is_narrower_not_cut() -> void:
	var st := BRewardSticker.new()
	add_child_autofree(st)
	var layer := RarityHaloLayer.new().setup("rare", "X", Vector2(148.0, 108.0))
	st.add_child(layer)
	var free := layer.spray_size()
	assert_eq(free, RarityHalo.canvas_px(layer.box))
	layer.set_cap(56.0, -1.0)
	assert_almost_eq(layer.spray_size().x * RarityHaloLayer.SPRAYED, 112.0, 0.01, "its paint ends half way to the neighbour")
	assert_eq(layer.spray_size().y, free.y)
	layer.set_cap(-1.0, 1000.0)
	assert_eq(layer.spray_size(), free)


func test_the_line_for_what_a_fight_took() -> void:
	assert_eq(BRewardScreen.told_fight(1, 0), "won in 1 turn")
	assert_eq(BRewardScreen.told_fight(5, 3), "won in 5 turns, 3 health lost")
