extends GutTest
## Jack-in prewarm (B-083), full tier: the sea, piers and outer land a worker thread builds (CityPrewarm) are the arrays the
## synchronous build makes, for several seeds, and building twice gives the same arrays (same seed, same geometry). The
## workers build plain arrays (MeshBlueprint) only; the meshes are made on the main thread. The ScenePrewarm queue does
## nothing headless.

const CITY_CONFIG := "res://content/config/city_config.tres"
const SEEDS: Array[int] = [1, 7, 424242]
## The longest a worker build is waited for (seconds of game time, BoundedWait).
const WAIT_S := 180.0
## How many shoreline lots the stand-in model's streets use.
const STREET_LOTS := 40

var _cfg: CityConfig
var _seeded := 0


func before_all() -> void:
	_cfg = load(CITY_CONFIG)


func before_each() -> void:
	CityWater._base_cache.clear()
	CityWater._pier_cache.clear()
	CityPrewarm.forget_all()


func test_threaded_sea_and_land_equal_the_synchronous_build() -> void:
	for s: int in SEEDS:
		var plan := CityPlan.for_seed(s)
		var uncached: CityConfig = _cfg.duplicate()  # no resource path: the build is not cached, so this is a fresh synchronous one
		assert_eq(uncached.resource_path, "", "a duplicate is not cached")
		if not plan.coast.is_empty():
			var sync_sea := CityWater.base_geometry(uncached, plan, CityView3D.OUTER_GROUND_BU)
			var verts := (sync_sea["sea"] as MeshBlueprint).arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array
			assert_gt(verts.size(), 0, "seed %d: the comparison has vertices to compare" % s)
			CityPrewarm.start(_cfg, s, CityView3D.OUTER_GROUND_BU)
			assert_true(await _wait(func() -> bool: return CityPrewarm.sea_ready(_cfg, plan, CityView3D.OUTER_GROUND_BU)), "seed %d: the sea job lands" % s)
			var threaded_sea := CityWater.base_geometry(_cfg, plan, CityView3D.OUTER_GROUND_BU)
			assert_true(CityWater.base_ready(_cfg, plan, CityView3D.OUTER_GROUND_BU), "seed %d: the sea is cached" % s)
			assert_true(_same(sync_sea, threaded_sea), "seed %d: the threaded sea equals the synchronous one" % s)
			_seeded += 1
		if plan.terrain != null:
			var sync_land := CityPrewarm.land_raw(uncached, plan.terrain, s)
			CityPrewarm.start(_cfg, s, CityView3D.OUTER_GROUND_BU)
			assert_true(await _wait(func() -> bool: return CityPrewarm.land_ready(_cfg, s)), "seed %d: the land job lands" % s)
			var threaded_land := CityPrewarm.land_raw(_cfg, plan.terrain, s)
			assert_true(_same(sync_land, threaded_land), "seed %d: the threaded land equals the synchronous one" % s)
			# On the main thread the blueprints become the same meshes the synchronous build makes.
			var made := CityPrewarm.land_geometry(_cfg, plan.terrain, s)
			var direct := CityMeshKit.land_mesh(uncached, plan.terrain, uncached.city_rect)
			assert_eq(made["mesh"] == null, direct == null, "seed %d: land or none, as the direct build" % s)
			if direct != null:
				assert_true(_same(direct, made["mesh"]), "seed %d: the realised land mesh equals the direct one" % s)
	assert_gt(_seeded, 0, "at least one seed has a coast to compare")


func test_threaded_piers_equal_the_synchronous_build() -> void:
	for s: int in SEEDS:
		var plan := CityPlan.for_seed(s)
		if plan.coast.is_empty():
			continue
		var model := CityModel.new()
		model.city_seed = s
		for l: Vector2i in plan.shoreline().slice(0, STREET_LOTS):
			model.streets.append({"lot": l, "along_i": true, "along_j": false})
			model.streets.append({"lot": l, "along_i": false, "along_j": true})
		var uncached: CityConfig = _cfg.duplicate()
		var sync_piers := CityWater.pier_geometry(uncached, plan, model, CityView3D.OUTER_GROUND_BU)
		CityPrewarm.start_piers(_cfg, model, CityView3D.OUTER_GROUND_BU)
		assert_true(await _wait(func() -> bool: return CityPrewarm.piers_ready(_cfg, s, CityView3D.OUTER_GROUND_BU)), "seed %d: the pier job lands" % s)
		var threaded := CityWater.pier_geometry(_cfg, plan, model, CityView3D.OUTER_GROUND_BU)
		assert_true(_same(sync_piers, threaded), "seed %d: the threaded piers and smears equal the synchronous ones" % s)
		return  # one coastal seed is enough: the build is the same code


func test_chunk_geometry_built_on_a_worker_equals_the_main_thread_build() -> void:
	var s: int = SEEDS[0]
	var plan := CityPlan.for_seed(s)
	if plan.terrain == null:
		pending("seed %d has no terrain" % s)
		return
	var corner := _cfg.city_rect.position + _cfg.city_rect.size / 2  # a few chunks in the middle of the city
	var model := CityModel.build(_cfg, s, Rect2i(corner, Vector2i(_cfg.chunk_lots * 2, _cfg.chunk_lots * 2)))
	var keys := model.keys()
	assert_gt(keys.size(), 0, "the stand-in model has chunks")
	var out: Array = []
	out.resize(keys.size())
	# A model that is not the shared one is not cached: each call builds its own, here on the main thread and there on workers.
	var task := WorkerThreadPool.add_group_task(func(i: int) -> void: out[i] = CityChunkGeometry.chunk_geometry(_cfg, model, keys[i], false), keys.size())
	while not WorkerThreadPool.is_group_task_completed(task):
		await get_tree().process_frame
	WorkerThreadPool.wait_for_group_task_completion(task)
	var checked := 0
	for i in keys.size():
		var direct := CityChunkGeometry.chunk_geometry(_cfg, model, keys[i], false)
		assert_true(_same(direct, out[i]), "chunk %s: the worker's ground, parks and lanes equal the main thread's" % str(keys[i]))
		checked += 1
	assert_eq(checked, keys.size())


func test_building_twice_gives_the_same_geometry() -> void:
	var plan := CityPlan.for_seed(SEEDS[0])
	if plan.coast.is_empty():
		pending("seed %d has no coast" % SEEDS[0])
		return
	var uncached: CityConfig = _cfg.duplicate()
	var a := CityWater.base_geometry(uncached, plan, CityView3D.OUTER_GROUND_BU)
	var b := CityWater.base_geometry(uncached, plan, CityView3D.OUTER_GROUND_BU)
	assert_true(_same(a, b), "the same seed builds the same sea twice")


func test_a_config_without_a_resource_path_starts_no_job() -> void:
	var uncached: CityConfig = _cfg.duplicate()
	CityPrewarm.start(uncached, SEEDS[0], CityView3D.OUTER_GROUND_BU)
	assert_false(CityPrewarm.land_ready(uncached, SEEDS[0]), "nothing is cached for it")


func test_scene_prewarm_is_skipped_headless() -> void:
	ScenePrewarm.request(get_tree(), "res://scenes/netrun_map/netrun_scene.tscn")
	assert_false(ScenePrewarm.is_held("res://scenes/netrun_map/netrun_scene.tscn"), "headless: nothing is loaded ahead")


## Waits for `done`, one frame at a time (workers build plain arrays; the frames keep the main loop and the group task polling honest).
func _wait(done: Callable) -> bool:
	return await BoundedWait.until(get_tree(), done, WAIT_S)


## Whether `a` and `b` hold the same geometry: blueprints and meshes by their surfaces' arrays, images by their pixels,
## multimeshes by their instance buffers, containers member by member.
func _same(a: Variant, b: Variant) -> bool:
	if a is MeshBlueprint and b is MeshBlueprint:
		return (a as MeshBlueprint).primitive == (b as MeshBlueprint).primitive and _same((a as MeshBlueprint).arrays, (b as MeshBlueprint).arrays)
	if a is Mesh and b is Mesh:
		var ma := a as Mesh
		var mb := b as Mesh
		if ma.get_surface_count() != mb.get_surface_count():
			return false
		for i in ma.get_surface_count():
			if not _same(ma.surface_get_arrays(i), mb.surface_get_arrays(i)):
				return false
		return ma.get_aabb().is_equal_approx(mb.get_aabb())
	if a is Image and b is Image:
		var ia := a as Image
		var ib := b as Image
		return ia.get_size() == ib.get_size() and ia.get_format() == ib.get_format() and ia.get_data() == ib.get_data()
	if a is Dictionary and b is Dictionary:
		var da := a as Dictionary
		var db := b as Dictionary
		if da.size() != db.size():
			return false
		for k: Variant in da:
			if not db.has(k) or not _same(da[k], db[k]):
				return false
		return true
	if a is Array and b is Array:
		var aa := a as Array
		var ab := b as Array
		if aa.size() != ab.size():
			return false
		for i in aa.size():
			if not _same(aa[i], ab[i]):
				return false
		return true
	if a == null or b == null:
		return a == null and b == null
	return a == b
