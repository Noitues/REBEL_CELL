extends GutTest
## Critic r2 raid (the designer's B5 hybrid: B4's HUD over B3's map marks): the raid route's leg styles per state (the
## corp's approach dotted with heads, a travelled leg dim dashes, a called-off one grey dashes), the grease-pencil ring
## each stop takes (red TARGET, white THEN, pink HQ; none on a fallen, taken, held or called-off stop), faint slot
## previews only at the later stops of the plan, and the previews lying on their lot.


func _st(states: Array) -> Array[Dictionary]:
	var roles: Array = [RaidStopMarks.TARGET, RaidStopMarks.THEN, RaidStopMarks.END]
	var out: Array[Dictionary] = []
	for i in states.size():
		out.append({"i": i, "id": "S%d" % i, "role": roles[mini(i, roles.size() - 1)], "state": states[i], "hq": i == states.size() - 1})
	return out


func _styles(st: Array) -> Array:
	return RaidStopMarks.legs(st).map(func(l: Dictionary) -> String: return String(l["style"]))


func test_route_legs_take_their_style_from_the_stops() -> void:
	assert_eq(_styles(_st([RaidStopMarks.CUR, RaidStopMarks.NEXT, RaidStopMarks.HQ_END])),
		[RaidStopMarks.STYLE_APPROACH, RaidStopMarks.STYLE_APPROACH], "ahead of the raid: the corp's approach")
	assert_eq(_styles(_st([RaidStopMarks.FELL, RaidStopMarks.CUR, RaidStopMarks.HQ_END])),
		[RaidStopMarks.STYLE_PASSED, RaidStopMarks.STYLE_APPROACH], "out of a fallen stop: travelled")
	assert_eq(_styles(_st([RaidStopMarks.TAKEN, RaidStopMarks.TAKEN, RaidStopMarks.HQ_END])),
		[RaidStopMarks.STYLE_PASSED, RaidStopMarks.STYLE_PASSED], "a lost raid's legs were all travelled")
	assert_eq(_styles(_st([RaidStopMarks.HELD, RaidStopMarks.CALLED_OFF, RaidStopMarks.HQ_END])),
		[RaidStopMarks.STYLE_OFF, RaidStopMarks.STYLE_OFF], "past our hold: called off")
	for l in RaidStopMarks.legs(_st([RaidStopMarks.HELD, RaidStopMarks.CALLED_OFF, RaidStopMarks.HQ_END])):
		assert_true(bool(l["off"]), "the old `off` flag still agrees")


func test_each_stop_in_the_plan_gets_its_pencil_ring_by_role() -> void:
	var st: Array[Dictionary] = _st([RaidStopMarks.CUR, RaidStopMarks.NEXT, RaidStopMarks.HQ_END])
	assert_eq(RaidStopMarks.pencil_ink(st[0]), GreasePencilMark.Ink.THREAT, "TARGET red")
	assert_eq(RaidStopMarks.pencil_ink(st[1]), GreasePencilMark.Ink.NOTE, "THEN white")
	assert_eq(RaidStopMarks.pencil_ink(st[2]), GreasePencilMark.Ink.HOME, "END . HQ pink")
	for done in [RaidStopMarks.FELL, RaidStopMarks.TAKEN, RaidStopMarks.HELD, RaidStopMarks.CALLED_OFF]:
		assert_eq(RaidStopMarks.pencil_ink(_st([done, RaidStopMarks.CUR, RaidStopMarks.HQ_END])[0]), -1, "%s keeps its crisp mark" % done)
	assert_eq(GreasePencilMark.ink_color(GreasePencilMark.Ink.NOTE), Palette.STICKER_DIE_CUT, "the white ring is the die-cut white token")
	assert_eq(GreasePencilMark.ink_color(GreasePencilMark.Ink.HOME), Palette.CELL_PINK, "the pink ring is our pink token")


func test_the_layer_hands_one_pencil_ring_per_planned_stop_on_the_board() -> void:
	var l: RaidStopMarksLayer = autofree(RaidStopMarksLayer.new())
	l.board = Rect2(0, 0, 800, 600)
	l.pencil_rings_on = true
	var st: Array[Dictionary] = _st([RaidStopMarks.FELL, RaidStopMarks.CUR, RaidStopMarks.HQ_END])
	for i in st.size():
		var c := Vector2(200 + i * 150, 300)
		st[i].merge({"c": c, "anchor": c, "r_px": 20.0, "parts": [], "on": i != 2})
	l.stops = st
	var rings: Array[Dictionary] = l.pencil_rings()
	assert_eq(rings.size(), 1, "the fallen stop keeps its crisp mark, the off-board HQ stop has none")
	assert_eq(String(rings[0]["key"]), "ring_S1")
	assert_eq(int(rings[0]["ink"]), GreasePencilMark.Ink.NOTE)
	assert_gt(Vector2(rings[0]["radii"]).x, 20.0, "a hand ring a little wider than the crisp one")
	l.pencil_rings_on = false
	assert_eq(l.pencil_rings().size(), 0, "a host that lays no pencil (the city map) keeps the crisp rings")


func test_slot_previews_only_at_the_later_stops() -> void:
	assert_eq(RaidStopMarks.previews(_st([RaidStopMarks.CUR, RaidStopMarks.NEXT, RaidStopMarks.HQ_END]), "plan"), [1, 2] as Array[int])
	assert_eq(RaidStopMarks.previews(_st([RaidStopMarks.FELL, RaidStopMarks.CUR, RaidStopMarks.HQ_END]), "plan"), [2] as Array[int],
		"never the stop being fought, never a fallen one")
	assert_eq(RaidStopMarks.previews(_st([RaidStopMarks.FELL, RaidStopMarks.FELL, RaidStopMarks.CUR]), "plan"), [] as Array[int], "the last stop: none")
	assert_eq(RaidStopMarks.previews(_st([RaidStopMarks.CUR, RaidStopMarks.NEXT, RaidStopMarks.HQ_END]), RaidStopMarks.STEP_AFTER), [] as Array[int],
		"none in the aftermath")
	assert_eq(RaidStopMarks.previews(_st([RaidStopMarks.HELD, RaidStopMarks.CALLED_OFF, RaidStopMarks.HQ_END]), "plan"), [] as Array[int],
		"no stop being fought: none")


func test_preview_slots_lie_on_their_lot() -> void:
	var quad := PackedVector2Array([Vector2(100, 50), Vector2(180, 90), Vector2(100, 130), Vector2(20, 90)])
	var pattern: Array[Vector2] = [Vector2(0.3, 0.3), Vector2(0.7, 0.3), Vector2(0.3, 0.7), Vector2(0.7, 0.7)]
	var sl: Array[PackedVector2Array] = RaidStopMarks.preview_slots(quad, pattern, 0.12)
	assert_eq(sl.size(), pattern.size(), "one square per pattern spot")
	for q in sl:
		assert_eq(q.size(), 4)
		for p in q:
			assert_true(Geometry2D.is_point_in_polygon(p, quad), "every corner on the lot (%s)" % p)
	assert_eq(RaidStopMarks.preview_slots(PackedVector2Array([Vector2.ZERO]), pattern, 0.1).size(), 0, "no lot: no slots")


func test_dashes_cut_a_leg_into_pieces_no_longer_than_a_dash() -> void:
	var d: Array[PackedVector2Array] = RaidStopMarksLayer.dashes(PackedVector2Array([Vector2(0, 0), Vector2(60, 0), Vector2(60, 40)]), 10.0, 8.0)
	assert_gt(d.size(), 3, "several dashes")
	for piece in d:
		var ln: float = 0.0
		for i in range(1, piece.size()):
			ln += piece[i - 1].distance_to(piece[i])
		assert_true(ln <= 10.0 + 0.01, "a dash is at most its length (%.2f)" % ln)
	assert_eq(RaidStopMarksLayer.dashes(PackedVector2Array([Vector2.ZERO]), 10.0, 8.0).size(), 0)


func test_city_arrow_band_covers_the_curve() -> void:
	var curve := PackedVector2Array([Vector2(10, 100), Vector2(60, 70), Vector2(120, 60)])
	var band: Array[Rect2] = BMapBeacon.arrow_band(curve, 10.0, Vector2(0, 50))
	assert_eq(band.size(), 2, "one box per segment")
	for p in curve:
		var hit: bool = false
		for r in band:
			hit = hit or r.has_point(p - Vector2(0, 50))
		assert_true(hit, "the band holds the curve's point %s (site layer px)" % p)
