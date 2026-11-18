extends GutTest
## Campaign B HQ integrity art (ART_CANDIDATES 3.6, "damage shown to the place"): the stages come from the look's
## integrity thresholds, never go down as integrity falls, start intact and end at the last stage; the art shows the
## stage of what `set_integrity` gave it, its pencil tallies the stages fallen, and the HQ screen's art follows the
## session's integrity. The place picture is an existing asset.

const VIEW := Vector2(1280, 720)


func after_each() -> void:
	BView.free_buried()


func test_the_look_loads_with_ordered_thresholds_and_its_picture() -> void:
	var L := BHqDamageLook.shared()
	assert_not_null(L, "content/config/b_hq_damage_look.tres loads as BHqDamageLook")
	assert_true(L.stage_count() >= 4, "4+ damage stages after intact (%d)" % L.stage_count())
	for i in L.stage_count():
		assert_true(L.stage_shares[i] > 0.0 and L.stage_shares[i] < 1.0, "threshold %d inside (0, 1)" % i)
		if i > 0:
			assert_true(L.stage_shares[i] < L.stage_shares[i - 1], "thresholds fall stage by stage")
	assert_true(ResourceLoader.exists(L.picture_path), "the place picture exists: %s" % L.picture_path)
	assert_not_null(load(L.picture_path) as Texture2D, "and loads as a texture")
	assert_true(L.crack_points.size() >= 1 and L.tape_panes.size() >= 1 and L.scorch_points.size() >= 1, "each stage has marks")


func test_integrity_maps_to_a_stage_monotonically() -> void:
	var L := BHqDamageLook.shared()
	for hp_max in [1, 5, 12, 20, 33]:
		assert_eq(L.stage_of(hp_max, hp_max), 0, "full integrity is intact (max %d)" % hp_max)
		assert_eq(L.stage_of(0, hp_max), L.stage_count(), "integrity 0 is the last stage (max %d)" % hp_max)
		var last: int = 0
		for hp in range(hp_max, -1, -1):
			var s: int = L.stage_of(hp, hp_max)
			assert_true(s >= last, "stage never goes down as integrity falls (%d / %d -> %d after %d)" % [hp, hp_max, s, last])
			last = s
	# every stage is reached on the campaign's own integrity (hqStart 20)
	var seen: Dictionary = {}
	for hp in range(20, -1, -1):
		seen[L.stage_of(hp, 20)] = true
	assert_eq(seen.size(), L.stage_count() + 1, "every stage shows on a 20-point HQ")
	assert_eq(L.stage_of(25, 20), 0, "over the most is intact")
	assert_eq(L.stage_of(-3, 20), L.stage_count(), "under 0 is the last stage")


func test_the_art_shows_the_stage_and_tallies_it() -> void:
	var art := BHqIntegrityArt.new()
	art.size = Vector2(160, 72)
	add_child_autofree(art)
	var L := art.look
	for hp in [20, 16, 12, 8, 4, 1, 0]:
		art.set_integrity(hp, 20)
		assert_eq(art.stage, L.stage_of(hp, 20), "art stage at %d / 20" % hp)
		var n: int = art.tally_strokes().size()
		assert_eq(n, art.stage + (1 if hp <= 0 else 0), "pencil tally at %d / 20: one stroke per stage, struck at 0" % hp)
		for st in art.tally_strokes():
			for p in st:
				assert_true(Rect2(Vector2.ZERO, art.size).has_point(p), "tally inside the art at %d" % hp)
	art.set_integrity(5, 0)
	assert_eq(art.hp_max, 1, "a zero most is read as 1")


func test_the_hq_screen_art_follows_the_session() -> void:
	var g := BCampaignSession.new_campaign(5)
	var holder := Control.new()
	holder.size = VIEW
	add_child_autofree(holder)
	var s := (load("res://scenes/b/b_hq.tscn") as PackedScene).instantiate() as BHqScreen
	holder.add_child(s)
	for hp in [g.c.hq_max, g.c.hq_max / 2, 0]:
		g.c.hq_hp = hp  # the test stands in for raids hitting the HQ
		s.setup(g)
		var pl := s.platter_slot.get_child(0) as BHqDiskPlatter
		assert_eq(pl.integrity, hp, "HQ screen platter integrity at %d" % hp)
		assert_eq(pl.max_integrity, g.c.hq_max, "one wedge per integrity point")
		assert_eq(pl.next_repair, BHqDiskPlatter.next_of(hp, g.c.hq_max), "the next wedge REPAIR fixes")
