extends GutTest
## HQ B7 wire layer (HqCircuitWires; user rulings 2026-11-18 and A-194, PORT NOTES B7): every trace leaves the
## circuit-pad socket under the /root wheel (no stand); the back traces reach the screen's left, right and bottom edges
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


func test_back_traces_leave_the_socket_and_reach_every_edge() -> void:
	var w := _board()
	var sock: Rect2 = w.socket_rect()
	assert_gt(sock.position.y, CORE.y + R - 1.0, "the socket sits under the drum")
	assert_lt(sock.size.y, R * 0.2, "a pad, never a stand")
	var all: Array = w.traces()
	assert_eq(all.size(), HqCircuitWires.TRACES, "every back trace is drawn")
	assert_lt(HqCircuitWires.DIM_A, 0.4, "the back traces sit dim")
	var edges := {"left": false, "right": false, "bottom": false}
	for t in all:
		var pts: PackedVector2Array = t
		assert_true(sock.grow(1.0).has_point(pts[0]), "a trace leaves the socket's foot")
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
			assert_gte(a.dot(b), cos(deg_to_rad(45.0)) - 0.01, "no corner sharper than 45 deg")
	var again := _board()
	assert_eq(str(again.traces()), str(w.traces()), "the same board every time (a hash, no RNG stream)")
	assert_eq(str(again.trunks()), str(w.trunks()), "the same trunks every time")


func test_trunks_plug_in_and_bits_flow_both_ways() -> void:
	var w := _board()
	var tr: Array = w.trunks()
	assert_eq(tr.size(), 3, "a trunk to each plug")
	for j in tr.size():
		var pts: PackedVector2Array = tr[j]
		assert_true(w.socket_rect().grow(1.0).has_point(pts[0]), "trunk %d leaves the socket" % j)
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
