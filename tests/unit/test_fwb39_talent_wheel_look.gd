extends GutTest
## FWB39 (art NF19): the talent wheel kit look. Every kit talent has a family and a picto (core, lobes) or a name tag (thin rings) for
## each slot, the kit's slot polygons are TalentWheelGeom's, the kit talents are wheel talents, and an empty slot draws no paint.

const TOL := 0.06


func test_every_kit_talent_has_family_and_picto_or_name() -> void:
	var look: Dictionary = TalentWheelLook.data()
	assert_false(look.is_empty(), "the kit json loads")
	assert_eq(TalentWheelLook.talents().size(), 73, "NF30: all 73 talents")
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


## FWB41 (kit NF22): the kit's two golden layouts.
func _layout(nm: String) -> Dictionary:
	return (TalentWheelLook.data()["layouts"] as Dictionary)[nm]


func test_every_kit_talent_has_a_fleck_layer() -> void:
	var look: Dictionary = TalentWheelLook.data()
	assert_eq(String(look["version"]), "nf37")
	for fam in (look["families"] as Dictionary):
		for sid in TalentWheelLook.slot_ids():
			var fk: Dictionary = look["flecks"][fam][sid]
			assert_true(FileAccess.file_exists(TalentWheelLook.DIR + String(fk["png"])), "fleck png %s" % fk["png"])
	assert_eq((look["layer_order"] as Array).size(), 5, "the kit lists five layer steps")


## The clash drip: lowest rank[talent][slot] over the filled slots (ties: slot order), first drip, hue 0 of the family two on.
func test_clash_pick_matches_the_rule_all_filled_and_half_empty() -> void:
	var look: Dictionary = TalentWheelLook.data()
	var cl: Dictionary = (look["drips_rule"] as Dictionary)["clash"]
	var cyc: Array = cl["family_cycle"]
	for nm in ["golden_all_filled", "golden_half_empty"]:
		var assign: Dictionary = _layout(nm)
		var want_slot: String = ""
		var want_rank: int = 1 << 30
		for sid in TalentWheelLook.slot_ids():  # draw order = tie order, strict < keeps the earlier slot
			if assign.has(sid) and int(cl["rank"][assign[sid]][sid]) < want_rank:
				want_rank = int(cl["rank"][assign[sid]][sid])
				want_slot = sid
		var pick: Dictionary = TalentWheelLook.clash_pick(assign)
		assert_eq(String(pick["slot"]), want_slot, "%s clash slot" % nm)
		assert_eq(int(pick["drip"]), 0)
		var fam: String = TalentWheelLook.family_of(String(assign[want_slot]))
		assert_eq(String(pick["family"]), String(cyc[(cyc.find(fam) + 2) % 4]), "%s clash family" % nm)
		assert_eq(int(pick["hue"]), int(cl["hue"]))
		var kit: Dictionary = (look["layouts_clash"] as Dictionary)[nm]  # the kit's own answer
		assert_eq(String(pick["slot"]), String(kit["slot"]))
		assert_eq(String(pick["talent"]), String(kit["talent"]))
		assert_eq(String(pick["family"]), String(kit["family"]))
	assert_true(TalentWheelLook.clash_pick({}).is_empty(), "an empty wheel has no clash drip")
	var fams: Dictionary = {"ATTACK": "HEAL", "DEFEND": "STATUS", "HEAL": "ATTACK", "STATUS": "DEFEND"}
	for f in fams:
		var t: String = ""
		for k in TalentWheelLook.talents():
			if TalentWheelLook.family_of(k) == f:
				t = k
				break
		assert_eq(String(TalentWheelLook.clash_pick({"core": t})["family"]), String(fams[f]), "%s clashes with %s" % [f, fams[f]])


func test_drip_tint_maps_to_the_family_hue() -> void:
	var look: Dictionary = TalentWheelLook.data()
	for fam in (look["families"] as Dictionary):
		for k in 4:
			var c: Color = Color.html(String(look["families"][fam]["hues"][k]))
			var v: Vector3 = TalentWheelLook.hue_colour(fam, k)
			assert_almost_eq(v.x, c.r * 0.93, 0.0001)
			assert_almost_eq(v.y, c.g * 0.93, 0.0001)
			assert_almost_eq(v.z, c.b * 0.93, 0.0001)
	for s in (look["slots"] as Array):
		for d in (s["drips"] as Array):
			assert_between(int(d["tint"]), 0, 3, "tint is 0..3")


## Fleck layers come after every fill (a fleck lies over its neighbour's paint), before the pictos and names.
func test_flecks_draw_after_all_fills() -> void:
	var look: Dictionary = TalentWheelLook.data()
	var assign: Dictionary = _layout("golden_all_filled")
	var img: Image = TalentWheelLook.compose(assign)
	var half: int = TalentWheelLook.CANVAS / 2
	var order: Array[String] = TalentWheelLook.slot_ids()
	var hits: int = 0
	var same: int = 0
	for a in order:
		var fk: Dictionary = look["flecks"][TalentWheelLook.family_of(String(assign[a]))][a]
		var fim: Image = FwKit.load_png(TalentWheelLook.DIR + String(fk["png"]))
		if fim.get_format() != Image.FORMAT_RGBA8:
			fim.convert(Image.FORMAT_RGBA8)
		var ox: int = roundi(half + float(fk["x"]) * 2.0)
		var oy: int = roundi(half + float(fk["y"]) * 2.0)
		for b in order.slice(order.find(a) + 1):  # a later slot's fill would cover the fleck in a one-pass draw
			var fm: Dictionary = look["fills"][TalentWheelLook.family_of(String(assign[b]))][b]
			var bim: Image = FwKit.load_png(TalentWheelLook.DIR + String(fm["png"]))
			var bx: int = roundi(half + float(fm["x"]) * 2.0)
			var by: int = roundi(half + float(fm["y"]) * 2.0)
			for y in range(0, fim.get_height()):
				for x in range(0, fim.get_width()):
					var fc: Color = fim.get_pixel(x, y)
					var px: int = ox + x
					var py: int = oy + y
					if fc.a < 0.9 or px < bx or py < by or px - bx >= bim.get_width() or py - by >= bim.get_height():
						continue
					if bim.get_pixel(px - bx, py - by).a < 0.3:
						continue
					hits += 1
					var got: Color = img.get_pixel(px, py)
					if absf(got.r - fc.r) < 0.02 and absf(got.g - fc.g) < 0.02 and absf(got.b - fc.b) < 0.02:
						same += 1
	assert_gt(hits, 0, "some fleck pixels lie over a later slot's fill")
	assert_gt(float(same) / float(maxi(hits, 1)), 0.4, "they show the fleck colour (the rest is under a picto, name or drip)")


## FWB43 (art NF30): every talent of the wheel (the content's wheel stickers) has a kit entry: a family, a picto (core, lobes) and six name tags.
func test_every_wheel_talent_has_a_kit_entry() -> void:
	var look: Dictionary = TalentWheelLook.data()
	assert_eq(String(look["version"]), "nf37")
	var n: int = 0
	for id in TalentWheel2.cfg().w2_talents:
		var k: String = TalentWheelLook.key_of(String(id))
		n += 1
		assert_true(TalentWheelLook.has(String(id)), "%s has a kit entry" % id)
		assert_ne(TalentWheelLook.family_of(String(id)), "", "%s has a family" % id)
		assert_true((look["pictos"] as Dictionary).has(k), "%s has a picto" % id)
		assert_eq(((look["names"] as Dictionary).get(k, {}) as Dictionary).size(), 6, "%s has six name tags" % id)
		for sid in TalentWheelLook.slot_ids():
			assert_true(TalentWheelLook.drawable(String(id), sid), "%s draws on %s" % [id, sid])
	assert_eq(n, 73)


## No player text carries an "XT" or the old "CROSS-TRAINED:" prefix: a copy shows its signature's name, in the wheel's name tags and in
## the sticker words (TalentW2Text), and the kit marks it with the half-disc badge baked into the picto.
func test_cross_trained_copies_show_the_signature_name() -> void:
	var look: Dictionary = TalentWheelLook.data()
	var copies: int = 0
	for key in TalentWheelLook.talents():
		var kt: Dictionary = (look["talents"] as Dictionary)[key]
		for w in [String(kt["name"]), String(TalentW2Text.name_of(key))]:
			assert_false(_has_xt(w) or w.contains("CROSS"), "%s: no XT in the name '%s'" % [key, w])
		for sid in (look["names"][key] as Dictionary):
			for line in (look["names"][key][sid]["lines"] as Array):
				assert_false(_has_xt(String(line)), "%s %s: no XT in a tag line" % [key, sid])
		if not kt.has("cross_of"):
			continue
		copies += 1
		var sig: String = String(kt["cross_of"])
		assert_eq(String(kt["name"]), String((look["talents"] as Dictionary)[sig]["name"]), "%s is named as %s" % [key, sig])
		assert_eq(TalentW2Text.name_of(key), TalentW2Text.name_of(sig), "%s sticker words name the signature" % key)
		assert_eq(TalentWheelLook.family_of(key), TalentWheelLook.family_of(sig), "%s keeps the signature's family" % key)
		assert_ne(String(look["pictos"][key]["png"]), String(look["pictos"][sig]["png"]), "%s has its own picto (the badge)" % key)
	assert_eq(copies, 12)


## The kit's nine_new golden layout (all four families, three copies) composes and its clash drip follows the rule over the new ranks.
func test_nine_new_layout_composes_with_the_rule_clash() -> void:
	var look: Dictionary = TalentWheelLook.data()
	var assign: Dictionary = _layout("golden_nine_new")
	assert_eq(assign.size(), 10)
	var fams: Dictionary = {}
	for sid in assign:
		assert_true(TalentWheelLook.drawable(String(assign[sid]), String(sid)))
		fams[TalentWheelLook.family_of(String(assign[sid]))] = true
	assert_eq(fams.size(), 4, "all four families")
	var cl: Dictionary = (look["drips_rule"] as Dictionary)["clash"]
	var want_slot: String = ""
	var want_rank: int = 1 << 30
	for sid in TalentWheelLook.slot_ids():
		if assign.has(sid) and int(cl["rank"][assign[sid]][sid]) < want_rank:
			want_rank = int(cl["rank"][assign[sid]][sid])
			want_slot = sid
	assert_eq(String(TalentWheelLook.clash_pick(assign)["slot"]), want_slot)
	var img: Image = TalentWheelLook.compose(assign)
	assert_eq(img.get_size(), Vector2i(TalentWheelLook.CANVAS, TalentWheelLook.CANVAS))
	assert_false(_all_clear(img, Rect2i(0, 0, TalentWheelLook.CANVAS, TalentWheelLook.CANVAS)), "ten filled slots have paint")


## True when `w` has the word XT (a whole word: EXTRA MAG does not count).
func _has_xt(w: String) -> bool:
	var t: String = " " + w.replace("-", " ").replace(":", " ") + " "
	return t.contains(" XT ")
