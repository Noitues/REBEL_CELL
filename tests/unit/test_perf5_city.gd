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


## PERF5g: the old full walk of BStreetStage.foreground_keys, for the equality below.
func _foreground_by_every_prism(cfg: CityConfig, pose: Dictionary, prisms: Array[Dictionary], margin: float, with_hq: bool) -> Dictionary:
	var out: Dictionary = {}
	var cam: CityIsoCamera = pose["cam"]
	var look: Vector2 = pose["look"]
	var front: Vector2 = pose["frontage"]
	var el: Vector2 = CityIsoCamera.world_to_lot(cfg, cam.eye())
	var depth: float = (front - el).dot(look)
	var half_w: float = depth * tan(deg_to_rad(cam.fov_deg) * 0.5) + margin
	if bool(pose.get("b4", false)):
		half_w = cfg.zr_b4_flat_reach_lots
	var across := Vector2(-look.y, look.x)
	for n in prisms.size():
		var c: Rect2i = prisms[n]["cell"]
		var cc: Vector2 = Vector2(c.position) + Vector2(c.size) * 0.5
		if bool(prisms[n].get("hq", false)):
			if not with_hq:
				continue
			var nearest: Vector2 = el.clamp(Vector2(c.position), Vector2(c.end))
			var fn: float = (nearest - el).dot(look)
			if fn > depth - 0.5 or absf((nearest - el).dot(Vector2(-look.y, look.x))) > half_w:
				continue
			out[n] = true
			continue
		var f: float = (cc - el).dot(look)
		if f < (-half_w if bool(pose.get("b4", false)) else -margin) or f > depth - 0.5:
			continue
		if absf((cc - el).dot(across)) > half_w:
			continue
		out[n] = true
	return out


func test_render_step_draws_one_frame_in_n_and_releases() -> void:
	assert_true(RenderStep.draws_now(1), "a step of 1 draws every frame")
	var root := Node.new()
	var live := SubViewport.new()
	live.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var off := SubViewport.new()
	off.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(live)
	root.add_child(off)
	add_child_autofree(root)
	var step := RenderStep.new()
	step.apply(root, 2)
	assert_eq(off.render_target_update_mode, SubViewport.UPDATE_DISABLED, "a viewport that was not drawing is left alone")
	step.release()
	assert_eq(live.render_target_update_mode, SubViewport.UPDATE_ALWAYS, "released: drawing every frame again")
	assert_eq(off.render_target_update_mode, SubViewport.UPDATE_DISABLED, "released: the idle one stays idle")


func test_foreground_keys_by_grid_equal_the_full_walk() -> void:
	var cfg: CityConfig = CITY_CONFIG
	var prisms := _prisms()
	var checked := 0
	for look: Vector2 in [Vector2(0.0, 1.0), Vector2(1.0, 0.0), Vector2(0.6, 0.8)]:
		for b4: bool in [false, true]:
			for with_hq: bool in [false, true]:
				var cam := CityIsoCamera.make(cfg, Vector3(40.0 * cfg.lot_bu, 0.0, 30.0 * cfg.lot_bu), 60.0, Vector2(1920, 1080))
				cam.fov_deg = 40.0
				var el: Vector2 = CityIsoCamera.world_to_lot(cfg, cam.eye())
				var pose := {"cam": cam, "look": look, "frontage": el + look * 14.0, "b4": b4}
				var want := _foreground_by_every_prism(cfg, pose, prisms, 3.0, with_hq)
				var got: Dictionary = BStreetStage._foreground_keys(cfg, pose, prisms, 3.0, with_hq)
				assert_eq(got.keys(), want.keys(), "look %s b4 %s hq %s" % [str(look), str(b4), str(with_hq)])
				checked += want.size()
	assert_gt(checked, 0, "the strips hold prisms")


## Designer 2026-11-24 (ruling 1): a frozen step draws on its first frame only; other steps keep their cadence.
func test_frozen_step_draws_once() -> void:
	assert_true(RenderStep.draws(RenderStep.FROZEN, 40, 40), "frozen draws on the frame it starts")
	assert_false(RenderStep.draws(RenderStep.FROZEN, 40, 41), "then holds the picture")
	assert_false(RenderStep.draws(RenderStep.FROZEN, 40, 80), "for good")
	assert_true(RenderStep.draws(1, 40, 41), "a step of 1 draws every frame")
	assert_true(RenderStep.draws(2, 40, 42) and not RenderStep.draws(2, 40, 43), "a step of 2 draws every other frame")
