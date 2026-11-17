extends GutTest
## Critic loop r1 (city 1-3): the map's site badges and the advance stickers. The declutter is deterministic (id order,
## never dictionary order), lays no two badges over each other where room exists, and collapses a badge only when its
## stalk cannot grow clear. The pictogram of every site kind is in the glyph atlas. The STAY / GO sticker's tail ends at
## its target, and its subline sits outside its rect.


func _anchors_crowded() -> Dictionary:
	# three sites on one building point and two neighbours: the stalks must grow and one must collapse
	return {"B2": Vector2(400, 300), "A1": Vector2(400, 300), "C3": Vector2(400, 300), "D1": Vector2(600, 300), "E1": Vector2(640, 310)}


func _chips(a: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for id in a:
		out[id] = "T2"
	return out


func test_declutter_is_deterministic_and_id_ordered() -> void:
	var a: Dictionary = _anchors_crowded()
	var one: Dictionary = BMapSiteBadge.declutter(a, _chips(a))
	var b: Dictionary = {}
	for id in ["E1", "D1", "C3", "B2", "A1"]:
		b[id] = a[id]
	var two: Dictionary = BMapSiteBadge.declutter(b, _chips(b))
	for id in a:
		assert_eq(one[id], two[id], "%s lands the same whatever the dictionary order" % id)
	assert_eq(Vector2(one["A1"]["c"]), Vector2(400, 300) - Vector2(0, BMapSiteBadge.STEM_REST), "the first id keeps the rest stalk")
	assert_false(bool(one["A1"]["collapsed"]), "the first id keeps its chip")
	assert_true(Vector2(one["B2"]["c"]).y < Vector2(one["A1"]["c"]).y, "the next one up the same stalk grows clear")


func test_declutter_leaves_no_overlap_where_room_exists() -> void:
	var a: Dictionary = {"A1": Vector2(100, 400), "A2": Vector2(130, 400), "A3": Vector2(400, 400), "B1": Vector2(160, 410)}
	var ch: Dictionary = _chips(a)
	var laid: Dictionary = BMapSiteBadge.declutter(a, ch)
	var ids: Array = laid.keys()
	IdSort.sort_ids(ids)
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			var p: Dictionary = laid[ids[i]]
			var q: Dictionary = laid[ids[j]]
			var rp := BMapSiteBadge.footprint(bool(p["collapsed"]), String(ch[ids[i]]))
			var rq := BMapSiteBadge.footprint(bool(q["collapsed"]), String(ch[ids[j]]))
			rp.position += Vector2(p["c"])
			rq.position += Vector2(q["c"])
			assert_false(rp.intersects(rq), "%s and %s do not overlap" % [ids[i], ids[j]])
	for id in ids:
		var lift: float = Vector2(a[id]).y - Vector2(laid[id]["c"]).y
		assert_between(lift, BMapSiteBadge.STEM_REST, BMapSiteBadge.STEM_MAX, "%s's stalk stays within its range" % id)


func test_every_site_kind_has_an_atlas_pictogram() -> void:
	for k in BMapSiteBadge.GLYPH_OF:
		var g: StringName = BMapSiteBadge.glyph_of(String(k))
		assert_ne(GlyphIcon.table().cell_region(g).size, Vector2.ZERO, "%s's pictogram %s is in the atlas" % [k, g])
	assert_ne(GlyphIcon.table().cell_region(BMapSiteBadge.GLYPH_CORP).size, Vector2.ZERO, "the Corp HQ's stamp is in the atlas")
	assert_ne(GlyphIcon.table().cell_region(BMapSiteBadge.GLYPH_LOCK).size, Vector2.ZERO, "the padlock is in the atlas")


func test_advance_sticker_rect_is_the_slab_and_its_subline_hangs_below() -> void:
	var s: BAdvanceSticker = autofree(BAdvanceSticker.new("STAY", Palette.TEXT_HI, -3.0, "hold our HQ"))
	assert_gt(s.size.x, 0.0)
	var sr: Rect2 = s.subline_rect()
	assert_true(sr.position.y >= s.size.y, "the subline is under the slab, outside the control's rect")
	var none: BAdvanceSticker = autofree(BAdvanceSticker.new("GO", Palette.CELL_ACID, 3.0))
	assert_false(none.subline_rect().has_area(), "no subline: no chip")
