extends GutTest
## PERF5f (tier fast): the prism index (CityPrismGrid) gives the street camera's per-pose reads the answers of the full walks over
## every prism of the city: the occluder classification, the sky beams' towers, the staged road's hidden prisms and the wet
## forecourt's occupancy window.

const CITY_CONFIG := preload("res://content/config/city_config.tres")
const N := 900
const GRID_W := 30


## A city of N prisms on a 30 x 30 lot grid, some of them 2 x 2 lots, with varied heights; deterministic.
func _prisms() -> Array[Dictionary]:
	var cfg: CityConfig = CITY_CONFIG
	var out: Array[Dictionary] = []
	for k in N:
		var lx: int = (k % GRID_W) * 3
		var ly: int = (k / GRID_W) * 3
		var size: int = 2 if k % 7 == 0 else 1
		var cell := Rect2i(lx, ly, size, size)
		var centre := Vector2((float(lx) + float(size) * 0.5) * cfg.lot_bu, (float(ly) + float(size) * 0.5) * cfg.lot_bu)
		var half: float = float(size) * cfg.lot_bu * 0.4
		var poly := PackedVector2Array([centre + Vector2(-half, -half), centre + Vector2(half, -half), centre + Vector2(half, half), centre + Vector2(-half, half)])
		out.append({"poly": poly, "y0": 0.0, "h": 20.0 + float((k * 37) % 90), "taper": 1.0, "centre": centre, "cell": cell, "key": 1000 + k, "hq": k % 211 == 0})
	return out


func test_near_is_a_superset_of_the_prisms_within_the_radius() -> void:
	var cfg: CityConfig = CITY_CONFIG
	var prisms := _prisms()
	var grid := CityPrismGrid.build(cfg, prisms)
	for eye: Vector2 in [Vector2(300.0, 300.0), Vector2(1200.0, 2100.0), Vector2(-50.0, 40.0)]:
		for radius: float in [60.0, 400.0, 1500.0]:
			var got := {}
			for n: int in grid.near(eye, radius):
				got[n] = true
			for n in prisms.size():
				if (prisms[n]["centre"] as Vector2).distance_to(eye) <= radius:
					assert_true(got.has(n), "prism %d within %.0f of %s is offered" % [n, radius, str(eye)])


func test_classify_with_the_grid_equals_the_full_walk() -> void:
	var cfg: CityConfig = CITY_CONFIG
	var prisms := _prisms()
	var grid := CityPrismGrid.build(cfg, prisms)
	var eye := Vector3(40.0 * cfg.lot_bu, 2.0, 30.0 * cfg.lot_bu)
	var look := Vector2(0.0, 1.0)
	var focus := Vector3(eye.x, 0.0, eye.z + 8.0 * cfg.lot_bu)
	var hosts := {1000 + 400: true}
	var full := CityZoomOcclude.classify(cfg, prisms, eye, look, focus, hosts, 65.8)
	var fast := CityZoomOcclude.classify(cfg, prisms, eye, look, focus, hosts, 65.8, grid)
	assert_false(full.is_empty(), "the scene has prisms to classify")
	assert_eq(fast.keys(), full.keys(), "the same prisms in the same order")
	for n: int in full:
		assert_eq(int(fast[n]["cls"]), int(full[n]["cls"]), "prism %d class" % n)
		assert_eq(int(fast[n]["treat"]), int(full[n]["treat"]), "prism %d treatment" % n)
		assert_eq(float(fast[n]["dist"]), float(full[n]["dist"]), "prism %d distance" % n)


func test_beam_towers_with_the_grid_equal_the_full_walk() -> void:
	var cfg: CityConfig = CITY_CONFIG
	var prisms := _prisms()
	var grid := CityPrismGrid.build(cfg, prisms)
	var eye := Vector2(40.0 * cfg.lot_bu, 30.0 * cfg.lot_bu)
	for look: Vector2 in [Vector2(0.0, 1.0), Vector2(1.0, 0.0), Vector2(-1.0, 1.0).normalized()]:
		var full := CityZoomSky.beam_towers(cfg, prisms, eye, look, 40.0, 360.0, 8)
		var fast := CityZoomSky.beam_towers(cfg, prisms, eye, look, 40.0, 360.0, 8, grid)
		assert_eq(fast, full, "the beams' towers, looking %s" % str(look))


func test_hidden_prisms_with_the_grid_equal_the_full_walk() -> void:
	var cfg: CityConfig = CITY_CONFIG
	var prisms := _prisms()
	var grid := CityPrismGrid.build(cfg, prisms)
	var cells := {}
	for x in range(20, 60):
		for y in range(31, 35):
			cells[Vector2i(x, y)] = {"axis": 1, "off": 0, "w": 4, "cross": 0}
	var full := CityZoomStage.hidden_prisms(prisms, cells)
	var fast := CityZoomStage.hidden_prisms(prisms, cells, grid)
	assert_false(full.is_empty(), "the road row touches prisms")
	assert_eq(fast, full, "the same prisms, ascending")


func test_occupancy_window_equals_the_full_occupancy_in_the_window() -> void:
	var cfg: CityConfig = CITY_CONFIG
	var prisms := _prisms()
	var grid := CityPrismGrid.build(cfg, prisms)
	var hidden := {}
	var flat := {}
	for n in prisms.size():
		if n % 11 == 0:
			hidden[n] = true
		elif n % 13 == 0:
			flat[n] = true
	var vis: Array = []
	for n in prisms.size():
		if not hidden.has(n) and not flat.has(n):
			vis.append(prisms[n])
	var full := CityZoomFrame.occupancy(vis)
	var win := Rect2i(30, 20, 31, 29)
	var part := CityZoomFrame.occupancy_in(grid, prisms, win, hidden, flat)
	for y in range(win.position.y, win.end.y):
		for x in range(win.position.x, win.end.x):
			var k := Vector2i(x, y)
			assert_eq(part.has(k), full.has(k), "lot %s covered" % str(k))
			if full.has(k):
				assert_eq(float(part[k]), float(full[k]), "lot %s height" % str(k))


func test_plaza_lots_read_the_same_from_the_window() -> void:
	var cfg: CityConfig = CITY_CONFIG
	var prisms := _prisms()
	var grid := CityPrismGrid.build(cfg, prisms)
	var eye_lot := Vector2(44.3, 31.7)
	var look := Vector2(0.0, 1.0)
	var reach := 9.0
	var r := CityZoomFrame.plaza_radius(cfg, reach)
	var win := Rect2i(floori(eye_lot.x) - r, floori(eye_lot.y) - r, 2 * r + 1, 2 * r + 1)
	var full := CityZoomFrame.plaza_lots(cfg, eye_lot, look, CityZoomFrame.occupancy(prisms), reach)
	var part := CityZoomFrame.plaza_lots(cfg, eye_lot, look, CityZoomFrame.occupancy_in(grid, prisms, win, {}, {}), reach)
	assert_false(full.is_empty(), "the wedge has open lots")
	assert_eq(part.keys(), full.keys(), "the same forecourt lots")
