extends GutTest
## FWB44 (art NF32, designer "1 default": tray 4A, drag 5, highlight 6B): the talent wheel's tray, drag and highlight kit. The name rule holds
## for all 73 names; MAJOR tray items carry the taped picto sticker and MINOR items do not; the drag look follows the talent's kind
## (stencil card / sticker); the highlight strokes are a hash of the slot id (stable, inside the recipe) and only the slots the rules mark
## valid are scribbled.

var K: RaidContent = null
## The stroke count the art compositor (export_nf32.py scribble) draws on each slot, counted by its own code.
const REF_STROKES := {"r0_0": 12, "r0_1": 16, "r0_2": 16, "r1_0": 22, "r1_1": 22, "r1_2": 17, "r2_0": 12, "r2_1": 28, "r2_2": 27}


func before_all() -> void:
	K = RaidContent.shared()


## The content ids of the 73 kit talents (the wheel talents whose key the kit draws).
func _kit_ids() -> Array[String]:
	var out: Array[String] = []
	for id in TalentWheel2.cfg().w2_talents:
		if TalentWheelUi.has(String(id)):
			out.append(String(id))
	IdSort.sort_ids(out)
	return out


func test_the_kit_loads_and_covers_all_73_talents() -> void:
	assert_true(TalentWheelUi.on())
	assert_eq(String(TalentWheelUi.data()["version"]), "nf37")
	assert_eq(((TalentWheelUi.data()["tray"] as Dictionary)["names"] as Dictionary).size(), 73)
	assert_eq(TalentWheelLook.talents().size(), 73)
	var keys: Dictionary = {}
	for id in _kit_ids():
		keys[TalentWheelUi.key_of(id)] = true
	assert_eq(keys.size(), 73, "every kit talent is a wheel talent with a tray row")


func test_the_name_rule_holds_for_all_73_names() -> void:
	var r: Dictionary = (TalentWheelUi.data()["tray"] as Dictionary)["name_rule"]
	assert_eq(int(r["cap_min"]), 30)
	assert_eq(int(r["one_line_max_text_w"]), 252)
	var two: int = 0
	var worst_cap: int = 99
	for k in ((TalentWheelUi.data()["tray"] as Dictionary)["names"] as Dictionary):
		assert_eq(TalentWheelUi.rule_error(String(k)), "", "%s obeys the name rule" % k)
		var row: Dictionary = TalentWheelUi.name_row(String(k))
		worst_cap = mini(worst_cap, int(row["cap_px"]))
		if (row["lines"] as Array).size() == 2:
			two += 1
		assert_true(FileAccess.file_exists(TalentWheelUi.DIR + String(row["png"])), "%s name png" % k)
	assert_gte(worst_cap, 30, "the name is never shrunk under 15 game px")
	assert_eq(two, 36, "36 of the 73 run on two lines (NF37: the full content names; NF32 had 27)")


func test_the_name_rule_catches_a_broken_row() -> void:
	var data: Dictionary = TalentWheelUi.data()
	var row: Dictionary = ((data["tray"] as Dictionary)["names"] as Dictionary)["AP"]
	var keep: int = int(row["cap_px"])
	row["cap_px"] = 20
	assert_ne(TalentWheelUi.rule_error("AP"), "", "a cap under the minimum is refused")
	row["cap_px"] = keep
	assert_eq(TalentWheelUi.rule_error("AP"), "")


func test_majors_get_the_taped_picto_sticker_and_minors_do_not() -> void:
	var majors: int = 0
	var minors: int = 0
	for id in _kit_ids():
		var lay: Dictionary = TalentWheelUiItem.layout(id)
		assert_false(lay.is_empty(), "%s lays out" % id)
		var n: int = (lay["layers"] as Array).size()
		if TalentWheelUi.is_major(id):
			majors += 1
			assert_eq(n, 3, "%s: name sticker, picto sticker, tape" % id)
			var pic: Dictionary = (lay["layers"] as Array)[1]
			var nam: Dictionary = (lay["layers"] as Array)[0]
			assert_lt((pic["off"] as Vector2).x, (nam["off"] as Vector2).x, "%s: the picto sticker sits on the name's left end" % id)
		else:
			minors += 1
			assert_eq(n, 1, "%s: one sticker, no picto sticker or tape" % id)
	assert_gt(majors, 0)
	assert_gt(minors, 0)


func test_the_major_join_and_tilts_come_from_the_kit() -> void:
	var id: String = ""
	for k in _kit_ids():
		if TalentWheelUi.is_major(k):
			id = k
			break
	var mj: Dictionary = (TalentWheelUi.data()["tray"] as Dictionary)["major"]
	var lay: Dictionary = TalentWheelUiItem.layout(id)
	var pic: Dictionary = (lay["layers"] as Array)[1]
	var nam: Dictionary = (lay["layers"] as Array)[0]
	var w: float = float(TalentWheelUi.name_row(id)["major_sticker"][0])
	# the picto body centre is 21 - 42 png px from the name body's left edge
	var dx: float = (pic["off"] as Vector2).x - (nam["off"] as Vector2).x
	assert_almost_eq(dx, -w * 0.5 + float(mj["join_overlap"]) - float(mj["picto_sticker_body"]) * 0.5, 0.01)
	assert_almost_eq(float(pic["rot"]), -deg_to_rad(7.0), 0.0001, "+7 deg of the kit is 7 deg counter-clockwise")
	assert_almost_eq(float(((lay["layers"] as Array)[2] as Dictionary)["rot"]), deg_to_rad(22.0), 0.0001, "the tape -22 deg of the kit")
	assert_almost_eq(float((TalentWheelUi.data()["tray"] as Dictionary)["tray_scale"]), 0.8, 0.0001)


func test_the_drag_look_follows_the_kind() -> void:
	for id in _kit_ids():
		var want: String = TalentWheelUi.DRAG_STENCIL if TalentWheel2.kind_of(id) == TalentWheel2.KIND_MAJOR else TalentWheelUi.DRAG_STICKER
		assert_eq(TalentWheelUi.drag_kind(id), want, "%s drag look" % id)
	var drag: Dictionary = TalentWheelUi.data()["drag"]
	assert_almost_eq(float((drag["minor"] as Dictionary)["scale"]), 1.35, 0.0001)
	assert_eq(int((drag["major"] as Dictionary)["card_rot_deg"]), -5)
	assert_true(FileAccess.file_exists(TalentWheelUi.DIR + String((drag["stencil_card"] as Dictionary)["png"])))


func test_one_major_and_one_minor_tile_have_ink_and_text() -> void:
	var seen: Dictionary = {}
	for id in _kit_ids():
		var major: bool = TalentWheelUi.is_major(id)
		if seen.has(major):
			continue
		seen[major] = true
		var im: Image = TalentWheelUi.tile(id, "name_major" if major else "minor").get_image()
		var opaque: int = 0
		for y in range(0, im.get_height(), 4):
			for x in range(0, im.get_width(), 4):
				if im.get_pixel(x, y).a > 0.9:
					opaque += 1
		assert_gt(opaque, 50, "%s tile has a body" % id)
		if seen.size() == 2:
			break


# ------------------------------------------------------------------ highlight

func test_the_hash_is_zlib_crc32() -> void:
	assert_eq(TalentWheelHighlight.crc32("123456789"), 0xCBF43926, "the standard CRC-32 check value")
	assert_eq(TalentWheelHighlight.crc32(""), 0)
	var v: float = TalentWheelHighlight.u("r0_0", 0)
	assert_eq(v, float(TalentWheelHighlight.crc32("r0_0:0") % 10007) / 10007.0)
	assert_gte(v, 0.0)
	assert_lt(v, 1.0)


func test_strokes_are_stable_per_slot_and_inside_the_recipe() -> void:
	var hl: Dictionary = TalentWheelHighlight.recipe()
	var wr: Array = hl["width"]["range"]
	var ar: Array = hl["angle_deg"]["range"]
	for sid in TalentWheelLook.slot_ids():
		if not REF_STROKES.has(sid):
			continue
		var a: Array[Dictionary] = TalentWheelHighlight.strokes(sid)
		TalentWheelHighlight.reset()
		var b: Array[Dictionary] = TalentWheelHighlight.strokes(sid)
		assert_eq(a.size(), b.size(), "%s: same stroke count again" % sid)
		assert_almost_eq(float(a.size()), float(REF_STROKES[sid]), 1.0, "%s: the compositor's stroke count (export_nf32 scribble)" % sid)
		for i in a.size():
			assert_eq(a[i]["pts"], b[i]["pts"], "%s stroke %d is the same hash again" % [sid, i])
			assert_eq((a[i]["pts"] as PackedVector2Array).size(), 14)
			assert_gte(float(a[i]["width"]), float(wr[0]) * 0.85 - 0.001)
			assert_lte(float(a[i]["width"]), float(wr[1]) * 1.15 + 0.001)
			assert_gte(float(a[i]["alpha"]), 0.62)
			assert_lte(float(a[i]["alpha"]), 0.78)
			var ov: Array = a[i]["overshoot"]
			assert_lte(float(ov[0]), 24.0, "%s overshoot at the start" % sid)
			assert_lte(float(ov[1]), 24.0)
			assert_eq(bool(a[i]["short"]), int(a[i]["index"]) % 5 == 3, "every fifth stroke stops short")
		var ang: float = absf(float(a[0]["angle"]))
		assert_gte(ang, float(ar[0]) - 0.001)
		assert_lte(ang, float(ar[1]) + 0.001)
		assert_not_null(TalentWheelHighlight.mesh(sid), "%s has a mesh" % sid)
	assert_ne(TalentWheelHighlight.strokes("r0_0")[0]["pts"], TalentWheelHighlight.strokes("r0_1")[0]["pts"], "another slot, another scribble")


func test_the_scribble_goes_only_where_the_rules_allow() -> void:
	var offer: Array = _sheet_offer()
	var rec: Dictionary = {"id": 1, "cs": "T-1", "cls": "GUNNER", "lv": 3, "xp": 0, "traits": [], "tal": [], "offers": offer, "wheel": TalentWheel2.empty()}
	var v := TalentWheelView.new()
	v.size = Vector2(560.0, 600.0)
	add_child_autofree(v)
	v.setup(K, rec, TalentWheelView.Mode.PLACE)
	v.begin_place(offer[0][0])
	assert_true(v._ui_on(), "the kit look is on for a wheel2 view")
	# nothing in hand: the cells the sheet may fill are marked; the highlight follows them (and no other)
	var lit: Array[int] = []
	for c in (rec["wheel"]["seg"] as Array).size():
		if v._target_ok(c) and not v.placed.has(c):
			lit.append(c)
	assert_gt(lit.size(), 0)
	v._sync_hl(lit)
	var want: Array[int] = lit.duplicate()
	want.sort()
	assert_eq(v._hl_cells, want, "the scribble marks the valid slots")
	assert_true(v._hl_node.visible)
	for c in v._hl_cells:
		assert_true(v._target_ok(c), "cell %d is a slot the rules take" % c)
	v._sync_hl([] as Array[int])
	assert_true(v._hl_cells.is_empty(), "no valid slot, no scribble")
	assert_false(v._hl_node.visible)


func _sheet_offer() -> Array:
	var C: BTalentWheelConfigData = TalentWheel2.cfg()
	var majors: Array = []
	var minors: Array = []
	for id in C.w2_talents:
		var r: Dictionary = C.w2_talents[id]
		if bool(r.get("fw_only", false)):
			continue
		if String(r.get("kind", "")) == TalentWheel2.KIND_MAJOR and not r.has("cross_of") and not bool(r.get("bench_major", false)):
			majors.append(String(id))
		elif String(r.get("kind", "")) == TalentWheel2.KIND_MINOR:
			minors.append(String(id))
	IdSort.sort_ids(majors)
	IdSort.sort_ids(minors)
	return [[{"k": majors[0], "m": [minors[0], minors[1]], "ring": 0}]]


func test_the_tray_lays_out_the_kit_items_and_hits_follow() -> void:
	var offer: Array = _sheet_offer()
	var rec: Dictionary = {"id": 1, "cs": "T-1", "cls": "GUNNER", "lv": 3, "xp": 0, "traits": [], "tal": [], "offers": offer, "wheel": TalentWheel2.empty()}
	var v := TalentWheelView.new()
	v.size = Vector2(560.0, 600.0)
	add_child_autofree(v)
	v.setup(K, rec, TalentWheelView.Mode.PLACE)
	v.begin_place(offer[0][0])
	var total: float = 0.0
	for j in 3:
		var shape: PackedVector2Array = v._tray_shape(j)
		assert_eq(shape.size(), 4, "tray item %d has a box" % j)
		total += v._tray_w(j)
	assert_lt(total, v.size.x, "the three items fit the strip")
	# the MAJOR is wider than a bare sticker: it carries the picto sticker
	assert_gt(TalentWheelUiItem.item_size(String(TalentWheel.stickers(offer[0][0])[0])).x,
		float(TalentWheelUi.name_row(String(TalentWheel.stickers(offer[0][0])[0]))["major_sticker"][0]))
