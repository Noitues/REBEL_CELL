extends GutTest
## HQ2 (designer 2026-11-29): the side panels' circuitry runs down to the grouping point under the wheel (the bus), then up into the
## wheel: straight runs, right-angle turns, no trace across the wheel but its final rise, no two traces crossing, the same every time.
## The doctrine stickers are wedge-shaped and lie inside the wedge they sit on.

const CORE := Vector2(560.0, 240.0)
const CORE_R := 140.0
const LEAD := 22.0


func _panels() -> Array[Rect2]:
	var out: Array[Rect2] = []
	out.append(Rect2(40.0, 0.0, 280.0, 640.0))      # crew (left)
	out.append(Rect2(900.0, 0.0, 300.0, 70.0))      # repair
	out.append(Rect2(900.0, 84.0, 300.0, 150.0))    # build
	out.append(Rect2(900.0, 248.0, 300.0, 150.0))   # build_r
	out.append(Rect2(900.0, 412.0, 300.0, 230.0))   # services
	out.append(Rect2(330.0, 400.0, 540.0, 200.0))   # workshop
	return out


func _entries() -> Array:
	var p: Array[Rect2] = _panels()
	return [
		{"at": Vector2(p[0].end.x, 60.0), "normal": Vector2.RIGHT, "lead": LEAD},
		{"at": Vector2(p[1].position.x, 35.0), "normal": Vector2.LEFT, "lead": LEAD},
		{"at": Vector2(p[2].position.x, 160.0), "normal": Vector2.LEFT, "lead": LEAD},
		{"at": Vector2(p[3].position.x, 320.0), "normal": Vector2.LEFT, "lead": LEAD},
		{"at": Vector2(p[4].position.x, 520.0), "normal": Vector2.LEFT, "lead": LEAD},
		{"at": Vector2(600.0, p[5].position.y), "normal": Vector2.UP, "lead": LEAD},
	]


func _routes() -> Array:
	return HqPcbRouter.routes(CORE, CORE_R, _entries(), _panels())


func test_router_is_deterministic() -> void:
	assert_eq(str(_routes()), str(_routes()), "the same inputs draw the same traces")
	assert_eq(_routes().size(), _entries().size(), "a route for every entry")


func test_every_side_trace_passes_the_bus_then_rises_into_the_wheel() -> void:
	var bus: float = HqPcbRouter.bus_y(CORE, CORE_R)
	var routes: Array = _routes()
	for i in routes.size():
		var pts: PackedVector2Array = routes[i]
		assert_eq(pts[pts.size() - 1], (_entries()[i] as Dictionary)["at"], "trace %d ends at its panel" % i)
		assert_almost_eq(pts[0].distance_to(CORE), CORE_R, 0.5, "trace %d leaves the rim" % i)
		if i == routes.size() - 1:
			continue  # the workshop's plug is already under the wheel: it rises straight in
		var low: float = 0.0
		for p in pts:
			low = maxf(low, p.y)
		assert_gte(low, bus - 0.5, "side trace %d runs down to the bus under the wheel" % i)
		assert_gt(pts[1].y, pts[0].y, "and rises from it into the rim (its last run is vertical)")
		assert_almost_eq(pts[1].x, pts[0].x, 0.5, "straight up")


func test_no_run_crosses_the_wheel_but_the_final_rise() -> void:
	for i in _routes().size():
		var pts: PackedVector2Array = _routes()[i]
		for k in range(1, pts.size() - 1):
			var n: int = int(pts[k].distance_to(pts[k + 1]) / 3.0) + 1
			for s in n + 1:
				var q: Vector2 = pts[k].lerp(pts[k + 1], float(s) / float(n))
				assert_gte(q.distance_to(CORE), CORE_R - 0.5, "trace %d run %d stays out of the wheel" % [i, k])


func test_runs_are_straight_and_turn_square() -> void:
	for i in _routes().size():
		var pts: PackedVector2Array = _routes()[i]
		for k in range(pts.size() - 1):
			var d: Vector2 = pts[k + 1] - pts[k]
			assert_true(absf(d.x) < 0.01 or absf(d.y) < 0.01, "trace %d run %d is horizontal or vertical" % [i, k])


func test_no_two_traces_cross() -> void:
	var routes: Array = _routes()
	for i in routes.size():
		for j in range(i + 1, routes.size()):
			var a: PackedVector2Array = routes[i]
			var b: PackedVector2Array = routes[j]
			for k in range(a.size() - 1):
				for m in range(b.size() - 1):
					var hit: Variant = Geometry2D.segment_intersects_segment(a[k], a[k + 1], b[m], b[m + 1])
					assert_null(hit, "traces %d and %d do not cross (%d / %d)" % [i, j, k, m])


func test_drop_columns_keep_clear_of_the_panels_above_the_bus() -> void:
	var bus: float = HqPcbRouter.bus_y(CORE, CORE_R)
	var routes: Array = _routes()
	for i in routes.size() - 1:
		var pts: PackedVector2Array = routes[i]
		for k in range(2, pts.size() - 2):
			var a: Vector2 = pts[k]
			var b: Vector2 = pts[k + 1]
			if absf(a.x - b.x) > 0.01:
				continue
			var top: float = minf(a.y, b.y)
			var bot: float = minf(maxf(a.y, b.y), bus)
			if bot <= top:
				continue
			for r in _panels():
				assert_false(r.intersects(Rect2(a.x - 0.1, top, 0.2, bot - top)), "trace %d column %d clears %s" % [i, k, str(r)])


func test_doctrine_sticker_lies_inside_its_wedge() -> void:
	var c := Vector2(300.0, 300.0)
	var r0: float = 100.0
	var r1: float = 260.0
	for w in 20:
		var deg: float = (float(w) + 0.5) * 18.0
		var poly: PackedVector2Array = HqStickerKit.wedge_outer(c, r0, r1, deg, 18.0)
		assert_gt(poly.size(), 8, "a polygon")
		for p in poly:
			var q: Vector2 = p - c
			assert_gte(q.length(), r0 - 0.01, "wedge %d: outside the inner radius" % w)
			assert_lte(q.length(), r1 + 0.01, "wedge %d: inside the outer radius" % w)
			var th: float = rad_to_deg(atan2(q.x, -q.y))
			assert_lte(absf(wrapf(th - deg, -180.0, 180.0)), 9.0 + 0.01, "wedge %d: inside the wedge's angle" % w)
		var area: float = absf(_area(poly))
		var full: float = absf(_area(HqStickerKit.sector(c, r0, r1, deg, 18.0, 10)))
		assert_gt(area, full * 0.85, "wedge %d: the sticker fills the wedge" % w)


func _area(poly: PackedVector2Array) -> float:
	var a: float = 0.0
	for i in poly.size():
		var p: Vector2 = poly[i]
		var q: Vector2 = poly[(i + 1) % poly.size()]
		a += p.x * q.y - q.x * p.y
	return a * 0.5


## HQ3 (designer 2026-11-29): a side panel's drop column runs right beside its own panel (its lead, less the nesting steps), not out in the open.
func test_drop_column_stays_beside_its_panel() -> void:
	var routes: Array = _routes()
	var ents: Array = _entries()
	var panels: Array[Rect2] = _panels()
	for i in 5:
		var pts: PackedVector2Array = routes[i]
		var at: Vector2 = (ents[i] as Dictionary)["at"]
		var cx: float = pts[2].x if pts.size() > 3 else pts[1].x
		assert_lte(absf(cx - at.x), LEAD + HqPcbRouter.COL_STEP * 4.0, "trace %d: drop column %.0f px from its panel edge" % [i, absf(cx - at.x)])
		assert_gt(panels.size(), 0)


## HQ3: no combo tab, no outer arc; the combo is a seam on the shared radial edge of its two wedges, inside the wheel's rim.
func test_combo_is_a_seam_on_the_shared_border_only() -> void:
	var layer := RootDoctrineLayer.new()
	add_child_autofree(layer)
	layer.size = Vector2(600.0, 600.0)
	var pl := HqPlatter.new()
	add_child_autofree(pl)
	pl.max_integrity = 20
	layer.platter = pl
	assert_eq(layer.texts().size(), 0, "no combo name")
	if pl.wedge_count() <= 0 or pl.look == null:
		pending("platter has no look in this harness")
		return
	var n: int = pl.wedge_count()
	for w in [0, n - 1]:
		var other: int = (w + 1) % n
		var cb := {"id": "x", "wedges": [w, other]}
		var ends: PackedVector2Array = layer.seam_ends(cb)
		var c: Vector2 = layer.size * 0.5
		assert_almost_eq(ends[0].distance_to(c), pl.look.r_in * 300.0, 0.5, "starts at the inner radius")
		assert_almost_eq(ends[1].distance_to(c), pl.look.r_out * 300.0, 0.5, "ends at the outer radius (nothing past the rim)")
		var q: Vector2 = ends[1] - c
		var th: float = rad_to_deg(atan2(q.x, -q.y))
		var edge: float = pl.wedge_deg(w) + 180.0 / float(n)
		assert_almost_eq(absf(wrapf(th - edge, -180.0, 180.0)), 0.0, 0.01, "on the radial edge the two wedges share")
