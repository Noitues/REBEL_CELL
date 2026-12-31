extends GutTest
## Critic loop r1 (city 1-3) and C3 "Beacon city": the map's site beacons (BMapBeacon, on the site marker kit) and the
## advance stickers. Each state reads as its own look (locked: no beam; open: a beam growing with the tier; claimed and
## our HQ: a short beam on a plate) in the kit's marker words; the grade lights every site (no raid entry site is graded
## away); the STAY / GO sticker's subline sits outside its rect.


func test_beacon_states_map_onto_the_kit_marker_words() -> void:
	var locked: Dictionary = BMapBeacon.spec(BMapBeacon.ST_LOCKED, 3, "site", false)
	assert_eq(String(locked["avail"]), SiteMarker.AV_NOT_YET, "locked is the kit's not-yet")
	assert_eq(String(locked["status"]), SiteMarker.ST_CORPORATE)
	var open: Dictionary = BMapBeacon.spec(BMapBeacon.ST_OPEN, 2, "site", false)
	assert_eq(String(open["avail"]), SiteMarker.AV_NEXT, "open is selectable")
	var ours: Dictionary = BMapBeacon.spec(BMapBeacon.ST_CLAIMED, 1, "site", false)
	assert_eq(String(ours["status"]), SiteMarker.ST_CLAIMED, "claimed is ours")
	assert_eq(SiteMarker.pip_count(ours), 0, "a claimed site shows no tier pips (the kit's rule)")
	assert_eq(String(BMapBeacon.spec(BMapBeacon.ST_CLAIMED, 0, "", true)["kind"]), SiteMarker.KIND_CORE, "our HQ is the CORE")
	assert_eq(String(BMapBeacon.spec(BMapBeacon.ST_LOCKED, 4, "", false)["kind"]), SiteMarker.KIND_CENTRAL_SERVER, "the Corp HQ is the boss")
	assert_eq(SiteMarker.pip_count(open), 2, "an open T2 shows two tier pips")
	assert_lt(BMapBeacon.ring_radii(locked).x, BMapBeacon.ring_radii(open).x, "a locked beacon is the kit's smaller, receding marker")


func test_beams_follow_state_and_tier() -> void:
	assert_eq(BMapBeacon.beam_h(BMapBeacon.ST_LOCKED, 3, false, false), 0.0, "locked: no beam")
	var t1: float = BMapBeacon.beam_h(BMapBeacon.ST_OPEN, 1, false, false)
	var t2: float = BMapBeacon.beam_h(BMapBeacon.ST_OPEN, 2, false, false)
	var t3: float = BMapBeacon.beam_h(BMapBeacon.ST_OPEN, 3, false, false)
	assert_true(t1 > 0.0 and t1 < t2 and t2 < t3, "open: the beam grows with the tier")
	assert_eq(BMapBeacon.beam_h(BMapBeacon.ST_CLAIMED, 3, false, false), BMapLook.BEACON_SHORT_BEAM, "claimed: the short beam")
	assert_eq(BMapBeacon.beam_h(BMapBeacon.ST_CLAIMED, 0, true, false), BMapLook.BEACON_SHORT_BEAM, "our HQ: the short beam")
	assert_gt(BMapBeacon.beam_h(BMapBeacon.ST_LOCKED, 4, false, true), t3, "the Corp HQ stands tallest")


func test_beacon_inks_are_the_look_tokens() -> void:
	assert_eq(BMapBeacon.ink(BMapBeacon.ST_OPEN, false, false), BMapLook.OPEN)
	assert_eq(BMapBeacon.ink(BMapBeacon.ST_CLAIMED, false, false), BMapLook.CLAIMED)
	assert_eq(BMapBeacon.ink(BMapBeacon.ST_LOCKED, false, false), BMapLook.LOCKED)
	assert_eq(BMapBeacon.ink(BMapBeacon.ST_CLAIMED, true, false), BMapLook.HOME)
	assert_eq(BMapBeacon.ink(BMapBeacon.ST_LOCKED, false, true), Palette.HARM)
	assert_eq(BMapBeacon.ink(BMapBeacon.ST_TAKEN, false, false), Palette.HARM)


func test_chip_sits_under_its_ring_and_the_pick_box_holds_both() -> void:
	var sp: Dictionary = BMapBeacon.spec(BMapBeacon.ST_OPEN, 2, "site", false)
	var g := Vector2(300, 200)
	var sz: Vector2 = BMapBeacon.chip_size(BMapBeacon.chip_words("A2", 2, false, false, 20, 20), SiteMarker.pip_count(sp))
	var cr: Rect2 = BMapBeacon.chip_rect(g, sp, sz)
	assert_gt(cr.position.y, g.y + BMapBeacon.ring_radii(sp).y, "the chip hangs under the ground ring")
	assert_almost_eq(cr.get_center().x, g.x, 0.01, "centred under the beacon")
	var hit: Rect2 = BMapBeacon.hit_rect(g, sp).merge(cr)
	assert_true(hit.has_point(g) and hit.encloses(cr), "the pick box holds the ground point and the chip")
	assert_eq(BMapBeacon.chip_words("A2", 2, false, false, 20, 20), "A2 . T2")
	assert_eq(BMapBeacon.chip_words("_home", 0, true, false, 18, 20), "HQ . 18/20")


func test_grade_lights_every_site_and_shown_stops_after_them() -> void:
	var anchors: Dictionary = {}
	for i in BMapLook.GRADE_SPOTS + 5:
		anchors["S%02d" % i] = Vector2(i * 4, 100)
	var stops: Array[Dictionary] = [{"on": true, "anchor": Vector2(50, 50)}, {"on": false, "anchor": Vector2(9, 9)}]
	var vs := Vector2(1280, 720)
	var few: Dictionary = {"B1": Vector2(10, 20), "A1": Vector2(30, 40), "_home": Vector2(60, 80)}
	var pts: PackedVector2Array = BMapBeacon.grade_spots(few, stops, Vector2(0, 56), vs)
	assert_eq(pts.size(), 4, "every site and our HQ, plus the shown stop (the hidden one is not lit)")
	assert_eq(pts[0], (Vector2(30, 40) + Vector2(0, 56)) / vs, "id order: A1 first")
	assert_eq(pts[3], (Vector2(50, 50) + Vector2(0, 56)) / vs, "the stops after the sites")
	var many: PackedVector2Array = BMapBeacon.grade_spots(anchors, stops, Vector2.ZERO, vs)
	assert_eq(many.size(), BMapLook.GRADE_SPOTS, "capped at the shader's array")
	assert_eq(many[BMapLook.GRADE_SPOTS - 1], Vector2((BMapLook.GRADE_SPOTS - 1) * 4, 100) / vs, "sites fill the cap before any stop")


func test_advance_sticker_rect_is_the_slab_and_its_subline_hangs_below() -> void:
	var s: BAdvanceSticker = autofree(BAdvanceSticker.new("STAY", Palette.TEXT_HI, -3.0, "hold our HQ"))
	assert_gt(s.size.x, 0.0)
	var sr: Rect2 = s.subline_rect()
	assert_true(sr.position.y >= s.size.y, "the subline is under the slab, outside the control's rect")
	var none: BAdvanceSticker = autofree(BAdvanceSticker.new("GO", Palette.CELL_ACID, 3.0))
	assert_false(none.subline_rect().has_area(), "no subline: no chip")


func test_every_site_kind_has_a_kit_pictogram_over_its_beam() -> void:
	for k in BMapLook.GLYPH_OF:
		var g: StringName = BMapLook.GLYPH_OF[k]
		assert_ne(GlyphIcon.table().cell_region(g).size, Vector2.ZERO, "%s's pictogram %s is in the kit's glyph atlas" % [k, g])
	assert_ne(GlyphIcon.table().cell_region(BMapLook.GLYPH_CORP).size, Vector2.ZERO, "the Corp HQ's stamp is in the atlas")
	assert_lt(BMapLook.BEACON_GLYPH_LIFT, BMapLook.BEACON_BEAM_BASE, "the pictogram sits on the shortest open beam")
