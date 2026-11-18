extends GutTest
## HQ B7 wire layer (HqCircuitWires; user rulings 2026-11-18, A-194 and A-197, PORT NOTES B7): every trace leaves the
## /root wheel's rim in its lower third (no stand, no socket); the back traces reach the screen's left, right and bottom edges
## at about 30 % brightness, bend PCB-style (no corner sharper than 45 deg) and draw the same board every time; the bright
## trunks end at the BUILD / WORKSHOP plugs, carry bits both ways (out from the core and back in) that stand still when
## the clock does, and a plug flashes as a bit enters it.

const VIEW := Vector2(1280, 720)
const CORE := Vector2(540, 200)
const R := 160.0


func _board() -> HqCircuitWires:
	var w := HqCircuitWires.new()
	w.moving = false
	w.size = VIEW
	add_child_autofree(w)
	w.set_core(CORE, R, [[Vector2(480, 420), Vector2.RIGHT], [Vector2(600, 420), Vector2.LEFT], [Vector2(600, 530), Vector2.UP]])
	return w


func _on_low_rim(p: Vector2) -> bool:
	return absf(p.distance_to(CORE) - R) < 1.0 and p.y >= CORE.y + R * cos(HqCircuitWires.FOOT_SPREAD) - 1.0


func test_back_traces_leave_the_rim_and_reach_every_edge() -> void:
	var w := _board()
	var all: Array = w.traces()
	assert_eq(all.size(), HqCircuitWires.TRACES, "every back trace is drawn")
	assert_lt(HqCircuitWires.DIM_A, 0.4, "the back traces sit dim")
	var edges := {"left": false, "right": false, "bottom": false}
	for t in all:
		var pts: PackedVector2Array = t
		assert_true(_on_low_rim(pts[0]), "a trace leaves the rim's lower third: %s" % str(pts[0]))
		var end: Vector2 = pts[pts.size() - 1]
		if end.x <= 0.5:
			edges["left"] = true
		elif end.x >= VIEW.x - 0.5:
			edges["right"] = true
		elif end.y >= VIEW.y - 0.5:
			edges["bottom"] = true
		else:
			fail_test("a trace ends on an edge: %s" % str(end))
		for k in range(1, pts.size()):
			assert_gte(pts[k].y, CORE.y, "the board keeps under the wheel's centre")
	for e in edges:
		assert_true(edges[e], "an exit on the %s edge" % e)


func test_bends_are_pcb_cuts_and_the_board_is_fixed() -> void:
	var w := _board()
	for t in w.traces() + w.trunks():
		var pts: PackedVector2Array = t
		for k in range(1, pts.size() - 1):
			var a: Vector2 = (pts[k] - pts[k - 1]).normalized()
			var b: Vector2 = (pts[k + 1] - pts[k]).normalized()
			assert_gte(a.dot(b), cos(deg_to_rad(45.0)) - 0.01, "no corner sharper than 45 deg: corner %d of %s" % [k, str(pts)])
	var again := _board()
	assert_eq(str(again.traces()), str(w.traces()), "the same board every time (a hash, no RNG stream)")
	assert_eq(str(again.trunks()), str(w.trunks()), "the same trunks every time")


func test_trunks_plug_in_and_bits_flow_both_ways() -> void:
	var w := _board()
	var tr: Array = w.trunks()
	assert_eq(tr.size(), 3, "a trunk to each plug")
	for j in tr.size():
		var pts: PackedVector2Array = tr[j]
		assert_true(_on_low_rim(pts[0]), "trunk %d leaves the rim's lower third" % j)
		assert_eq(pts[pts.size() - 1], w.plugs[j][0], "trunk %d ends in its plug" % j)
	var out0: Array = w.heads(0, 0)
	var in0: Array = w.heads(0, 1)
	assert_false(out0.is_empty() or in0.is_empty(), "both streams carry bits")
	w._process(0.25)
	assert_eq(w.heads(0, 0), out0, "a frozen clock holds the bits still")
	w.moving = true
	w._process(0.1)
	var out1: Array = w.heads(0, 0)
	var in1: Array = w.heads(0, 1)
	var sp0: float = HqCircuitWires.STREAM_SPACING[0]
	var sp1: float = HqCircuitWires.STREAM_SPACING[1]
	assert_almost_eq(fposmod(float(out1[0]) - float(out0[0]), sp0), HqCircuitWires.STREAM_SPEED[0] * 0.1, 0.5,
		"the outbound stream moves away from the core")
	assert_almost_eq(fposmod(float(in0[0]) - float(in1[0]), sp1), HqCircuitWires.STREAM_SPEED[1] * 0.1, 0.5,
		"the inbound stream moves back toward the core")


func test_a_plug_flashes_as_a_bit_enters() -> void:
	var w := _board()
	var peak: float = 0.0
	var step: float = 1.0 / 60.0
	for f in int(HqCircuitWires.STREAM_SPACING[0] / HqCircuitWires.STREAM_SPEED[0] / step) + 2:
		w.clock = float(f) * step
		peak = maxf(peak, w.flash(0))
	assert_gt(peak, 0.8, "the plug flashes as a bit arrives")


## HQ B9a2 (A-198 / A-200): every wire is live: the back traces carry bits both ways too; a trunk takes its panel's
## colour and may leave the rim at its own angle and run at its stub's height (REPAIR's: across, then up into the foot).
func test_b9a2_back_bits_trunk_colour_and_repair_route() -> void:
	var w := HqCircuitWires.new()
	w.moving = false
	w.size = VIEW
	add_child_autofree(w)
	var foot := Vector2(820, 280)
	w.set_core(CORE, R, [[Vector2(480, 420), Vector2.RIGHT, 420.0, NAN, Palette.ROUTE_ELITE],
		[foot, Vector2.DOWN, NAN, NAN, Palette.CELL_PINK, 0.6]])
	assert_eq(w.trunk_colour(0), Palette.ROUTE_ELITE, "a trunk in its panel's colour")
	var rep: PackedVector2Array = w.trunks()[1]
	assert_almost_eq(rep[0].distance_to(CORE + Vector2(sin(0.6), cos(0.6)) * R), 0.0, 0.5, "REPAIR's trunk leaves the rim at its angle")
	assert_eq(rep[rep.size() - 1], foot, "and ends in the panel's foot")
	assert_lt(rep[rep.size() - 2].y, rep[rep.size() - 3].y, "climbing into it from under")
	for i in w.traces().size():
		assert_false(w.back_heads(i, 0).is_empty() and w.back_heads(i, 1).is_empty(), "back trace %d carries bits" % i)


## A-202: the panel board is the concept's own router (HqBoard, from b8_parts `_board`): seeded by the panel's id (the
## same panel draws the same board; another panel another), inside its box and inset, on the grid, every turn a 45 deg
## jump between straight runs, at least MIN_CELLS cells long, the traces never sharing a cell.
func test_a202_board_is_the_concepts_router() -> void:
	var box := Rect2(0, 0, 300, 380)
	var a: Array = HqBoard.paths(box, "CREW")
	assert_gt(a.size(), 20, "a full board")
	assert_eq(str(HqBoard.paths(box, "CREW")), str(a), "the same panel draws the same board")
	assert_ne(str(HqBoard.paths(box, "ORDER")), str(a), "another panel another")
	var g: float = HqBoard.GRID * HqBoard.KIT_SCALE
	var inset: float = HqBoard.INSET * HqBoard.KIT_SCALE
	var cells: Dictionary = {}
	for pl in a:
		var pts: PackedVector2Array = pl[0]
		for p in pts:
			assert_true(box.grow(-inset + 0.01).has_point(p), "inside the box's inset: %s" % str(p))
			var c := Vector2((p.x - inset) / g - 0.5, (p.y - inset) / g - 0.5)
			assert_almost_eq(c, c.round(), Vector2(0.01, 0.01), "on the grid")
		for k in range(1, pts.size()):
			var d: Vector2 = pts[k] - pts[k - 1]
			var diag: bool = absf(absf(d.x) - absf(d.y)) < 0.01
			assert_true(diag or absf(d.x) < 0.01 or absf(d.y) < 0.01, "straight runs and 45 deg jumps only")
		assert_true(pl[1] is bool, "a pad or a via on its end")
