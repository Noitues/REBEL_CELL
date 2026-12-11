extends GutTest
## FWB39 (art NF19): the talent wheel kit look. Every kit talent has a family and a picto (core, lobes) or a name tag (thin rings) for
## each slot, the kit's slot polygons are TalentWheelGeom's, the kit talents are wheel talents, and an empty slot draws no paint.

const TOL := 0.06


func test_every_kit_talent_has_family_and_picto_or_name() -> void:
	var look: Dictionary = TalentWheelLook.data()
	assert_false(look.is_empty(), "the kit json loads")
	assert_eq(TalentWheelLook.talents().size(), 15)
	for t in TalentWheelLook.talents():
		var fam: String = TalentWheelLook.family_of(t)
		assert_true((look["families"] as Dictionary).has(fam), "%s family %s" % [t, fam])
		for sid in TalentWheelLook.slot_ids():
			assert_true(TalentWheelLook.drawable(t, sid), "%s draws on %s" % [t, sid])
			var fm: Dictionary = look["fills"][fam][sid]
			assert_true(FileAccess.file_exists(TalentWheelLook.DIR + String(fm["png"])), "fill png %s" % fm["png"])
			if String(TalentWheelLook.slot(sid)["kind"]) == "thin":
				assert_true(FileAccess.file_exists(TalentWheelLook.DIR + String(look["names"][t][sid]["png"])), "name %s %s" % [t, sid])
			else:
				assert_true(FileAccess.file_exists(TalentWheelLook.DIR + String(look["pictos"][t]["png"])), "picto %s" % t)
				assert_true((look["pictos"][t]["scale"] as Dictionary).has(sid), "picto scale %s %s" % [t, sid])


func test_kit_talents_are_wheel_talents() -> void:
	var ids: Dictionary = {}
	for id in TalentWheel2.cfg().w2_talents:
		ids[TalentWheelLook.key_of(String(id))] = true
	for t in TalentWheelLook.talents():
		assert_true(ids.has(t), "%s is a wheel talent" % t)


func test_slot_polygons_are_the_wheel_geometry() -> void:
	var slots: Array[String] = TalentWheelLook.slot_ids()
	assert_eq(slots.size(), 10)
	var cells: Array[int] = [TalentWheel.CORE]
	for c in 9:
		cells.append(c)
	for c in cells:
		var sid: String = TalentWheelLook.slot_of_cell(c)
		assert_true(slots.has(sid), "slot %s exists in the kit" % sid)
		var geo: PackedVector2Array = TalentWheelGeom.shape(Vector2.ZERO, 1.0, c, true)
		var kit: PackedVector2Array = TalentWheelLook.poly_ref(sid)
		assert_eq(kit.size(), geo.size(), "%s vertex count" % sid)
		var worst: float = 0.0
		for p in geo:  # every geometry vertex lies on a kit vertex (the start vertex may differ)
			var best: float = INF
			for q in kit:
				best = minf(best, p.distance_to(q))
			worst = maxf(worst, best)
		assert_lt(worst, TOL, "%s polygon equals the wheel geometry" % sid)


func test_empty_slots_draw_no_paint() -> void:
	var blank: Image = TalentWheelLook.compose({})
	assert_eq(blank.get_size(), Vector2i(TalentWheelLook.CANVAS, TalentWheelLook.CANVAS))
	assert_true(_all_clear(blank, Rect2i(0, 0, TalentWheelLook.CANVAS, TalentWheelLook.CANVAS)), "no assignment, no paint")
	var one: Image = TalentWheelLook.compose({"r0_0": "FRESH"})
	assert_false(_all_clear(one, _slot_box("r0_0", 1.0)), "the filled slot has paint")
	for sid in ["core", "r0_1", "r1_1", "r2_1"]:
		assert_true(_all_clear(one, _slot_box(sid, 0.5)), "%s is empty and has no paint" % sid)


## The centre box of the slot (png px), `share` of an 8 px radius.
func _slot_box(sid: String, share: float) -> Rect2i:
	var half: float = float(TalentWheelLook.CANVAS) * 0.5
	var ppr: float = TalentWheelLook.PNG_PER_GAME * TalentWheelLook.GAME_PER_REF
	var poly: PackedVector2Array = TalentWheelLook.poly_ref(sid)
	var c := Vector2.ZERO
	for p in poly:
		c += p
	c /= float(poly.size())
	var r: float = 8.0 * share
	return Rect2i(int(half + c.x * ppr - r), int(half + c.y * ppr - r), int(r * 2.0), int(r * 2.0))


func _all_clear(im: Image, box: Rect2i) -> bool:
	for y in range(box.position.y, box.end.y, 2):
		for x in range(box.position.x, box.end.x, 2):
			if im.get_pixel(x, y).a > 0.0:
				return false
	return true
