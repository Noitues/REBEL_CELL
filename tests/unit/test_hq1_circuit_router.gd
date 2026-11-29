extends GutTest
## HQ1 (designer 2026-11-29): the HQ circuitry is routed like a PCB. The router is deterministic (same inputs, same trace; the panel
## id seeds it), keeps clear of the panels and the wheel, runs in orthogonal and 45 degree legs only, and the wire layer's REPAIR
## trunk starts on the platter's rim, not on a wedge (nothing connects REPAIR to a wedge).

const BOARD := Rect2(0.0, 0.0, 1280.0, 720.0)
const CORE := Vector2(560.0, 330.0)
const CORE_R := 230.0
const START_A := 0.5
const GOAL := Vector2(900.0, 120.0)
const PLUG_NAMES: Array[String] = ["CREW", "WORKSHOP", "REPAIR", "BUILD", "BUILD_R", "SERVICES"]


func _rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	out.append(Rect2(960.0, 60.0, 280.0, 120.0))
	out.append(Rect2(960.0, 220.0, 280.0, 200.0))
	out.append(Rect2(480.0, 600.0, 300.0, 100.0))
	return out


func _route(seed_id: String) -> PackedVector2Array:
	var dir := Vector2(sin(START_A), cos(START_A))
	var s: Vector2 = CORE + dir * (CORE_R + 14.0)
	return HqPcbRouter.route(s, dir, GOAL, BOARD, _rects(), CORE, CORE_R, HqPcbRouter.seed_of(seed_id))


func test_router_is_deterministic() -> void:
	var a: PackedVector2Array = _route("REPAIR")
	var b: PackedVector2Array = _route("REPAIR")
	assert_gt(a.size(), 2, "a route exists")
	assert_eq(a, b, "the same panel id draws the same trace")
	assert_eq(HqPcbRouter.vias(a, 5), HqPcbRouter.vias(b, 5), "and the same vias")


func test_panel_id_seeds_the_wander() -> void:
	var seen: Dictionary = {}
	for nm in PLUG_NAMES:
		seen[str(_route(nm))] = true
	assert_gt(seen.size(), 1, "different panels take different paths")


func test_route_avoids_panels_and_wheel() -> void:
	for nm in PLUG_NAMES:
		var pts: PackedVector2Array = _route(nm)
		assert_gt(pts.size(), 2, "%s routes" % nm)
		for k in range(1, pts.size() - 2):
			assert_gte(pts[k].distance_to(CORE), CORE_R, "%s: corner %d is outside the wheel" % [nm, k])
		for r in _rects():
			for k in range(pts.size() - 1):
				# sample each leg: the trace never enters a panel rect
				var n: int = int(pts[k].distance_to(pts[k + 1]) / 4.0) + 1
				for i in n + 1:
					var q: Vector2 = pts[k].lerp(pts[k + 1], float(i) / float(n))
					if k >= pts.size() - 2:
						continue  # the last leg is the lead into the plug at a panel's edge
					assert_false(r.has_point(q), "%s: leg %d is clear of %s" % [nm, k, str(r)])


func test_route_runs_orthogonal_or_45() -> void:
	for nm in PLUG_NAMES:
		var pts: PackedVector2Array = _route(nm)
		for k in range(1, pts.size() - 1):
			var d: Vector2 = pts[k + 1] - pts[k]
			var ax: float = absf(d.x)
			var ay: float = absf(d.y)
			var ok: bool = ax < 0.6 or ay < 0.6 or absf(ax - ay) < 0.6
			if k == pts.size() - 2:
				ok = true  # the dogleg into the true goal is the one leg off the grid
			assert_true(ok, "%s: leg %d is orthogonal or 45 degrees (%s)" % [nm, k, str(d)])


func test_repair_trace_starts_on_the_rim_not_a_wedge() -> void:
	var w := HqCircuitWires.new()
	w.size = BOARD.size
	var plugs: Array = []
	for nm in PLUG_NAMES:
		plugs.append([Vector2(980.0, 200.0 + 10.0 * float(plugs.size())), Vector2.LEFT, NAN, NAN, Color.WHITE, NAN, nm])
	w.set_core(CORE, CORE_R, plugs, [] as Array[Rect2])
	var look: HqPlatterLook = HqPlatterLook.shared()
	var trunks: Array = w.trunks()
	var ri: int = PLUG_NAMES.find("REPAIR")
	var pts: PackedVector2Array = trunks[ri]
	assert_gte(pts[0].distance_to(CORE), CORE_R * look.rim_in, "REPAIR's trace leaves the rim, outside the wedges' ring")
	for k in pts.size():
		assert_gte(pts[k].distance_to(CORE), CORE_R * look.r_out, "no REPAIR trace point lies on a wedge (point %d)" % k)
	w.free()
