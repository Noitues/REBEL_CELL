class_name CityPrewarm
extends RefCounted
## Jack-in prewarm (art/jackin-prewarm, B-083): builds a city's sea and outer land geometry on WorkerThreadPool while the HQ
## shows, so a view of that city finds it cached instead of spending about 6 s of its first frames on it.
##
## View-only and deterministic: the jobs read the city's plan (CityPlan.for_seed) and the config and write the same per-city
## caches the synchronous build writes (CityWater.base_geometry, `land_geometry` here); no RngService stream, no Node, no game
## state. The same seed gives the same arrays whichever thread built them (test_city_prewarm.gd). Nodes and the depth texture
## are made on the main thread by CityView3D / CityWater.populate.
##
## Main-thread API: `start`, `sea_ready`, `land_ready`, `finish_all`. The workers build plain arrays (MeshBlueprint) and never call
## the render server; the meshes are made on the main thread. Poll `*_ready` rather than wait, to keep frames running.

## Worker jobs by "kind|key" -> WorkerThreadPool task id (main thread only).
static var _jobs: Dictionary = {}
## The outer land of a city as plain data, by "config|seed" (see `land_raw`).
static var _land_cache: Dictionary = {}
## The same, made into meshes (main thread only).
static var _land_real: Dictionary = {}
static var _land_mutex: Mutex = Mutex.new()


## The land cache key of a city.
static func land_key(cfg: CityConfig, city_seed: int) -> String:
	return "%s|%d" % [cfg.resource_path, city_seed]


## The outer land of a city as plain data (CityMeshKit.land_blueprint and CityVegetationKit.data over its terrain): {"mesh":
## MeshBlueprint or null, "veg": the vegetation data}. No RenderingServer object is made, so a worker thread can build it. Built
## once per city when the config is a saved resource. Thread-safe.
static func land_raw(cfg: CityConfig, terrain: CityA2Terrain, city_seed: int) -> Dictionary:
	var key := land_key(cfg, city_seed)
	if cfg.resource_path != "":
		_land_mutex.lock()
		var hit: Dictionary = _land_cache.get(key, {})
		_land_mutex.unlock()
		if not hit.is_empty():
			return hit
	var built := {"mesh": CityMeshKit.land_blueprint(cfg, terrain, cfg.city_rect),
		"veg": CityVegetationKit.data(cfg, terrain, city_seed, cfg.city_rect)}
	if cfg.resource_path != "":
		_land_mutex.lock()
		_land_cache[key] = built
		_land_mutex.unlock()
	return built


## The meshes of that land (main thread): {"mesh": ArrayMesh or null, "veg": MultiMesh or null}, read-only resources made once
## per city and shared by every view of it (V1f).
static func land_geometry(cfg: CityConfig, terrain: CityA2Terrain, city_seed: int) -> Dictionary:
	var key := land_key(cfg, city_seed)
	if cfg.resource_path != "" and _land_real.has(key):
		return _land_real[key]
	var raw := land_raw(cfg, terrain, city_seed)
	var bp: MeshBlueprint = raw["mesh"]
	var made := {"mesh": bp.to_mesh() if bp != null else null, "veg": CityVegetationKit.to_multimesh(raw["veg"])}
	if cfg.resource_path != "":
		_land_real[key] = made
	return made


## Forgets the cached land and the finished jobs (tests: a rebuild from scratch).
static func forget_all() -> void:
	_land_mutex.lock()
	_land_cache.clear()
	_land_real.clear()
	_land_mutex.unlock()
	for id: Variant in _jobs.values():
		if int(id) != ENDED and WorkerThreadPool.is_task_completed(int(id)):
			WorkerThreadPool.wait_for_task_completion(int(id))
	_jobs.clear()


## Starts the sea and land jobs of city `city_seed` (void span `outer_bu`) unless they are built or running. Safe to call every
## page; a config that is not a saved resource has no cache to fill and starts nothing.
static func start(cfg: CityConfig, city_seed: int, outer_bu: float) -> void:
	if cfg == null or cfg.resource_path == "":
		return
	var sea := "sea|" + CityWater.geometry_key(cfg, city_seed, outer_bu)
	if not _jobs.has(sea):
		_jobs[sea] = WorkerThreadPool.add_task(_sea_task.bind(cfg, city_seed, outer_bu), false, "CityPrewarm sea")
	var land := "land|" + land_key(cfg, city_seed)
	if not _jobs.has(land):
		_jobs[land] = WorkerThreadPool.add_task(_land_task.bind(cfg, city_seed), false, "CityPrewarm land")


## Starts the pier and smear job of `model`'s city (they read its streets, so it waits for the model) unless it is built or running.
static func start_piers(cfg: CityConfig, model: CityModel, outer_bu: float) -> void:
	if cfg == null or cfg.resource_path == "":
		return
	var job := "pier|" + CityWater.geometry_key(cfg, model.city_seed, outer_bu)
	if not _jobs.has(job):
		_jobs[job] = WorkerThreadPool.add_task(_pier_task.bind(cfg, model, outer_bu), false, "CityPrewarm piers")


## True when the piers and smears of the city are built (or their job has ended).
static func piers_ready(cfg: CityConfig, city_seed: int, outer_bu: float) -> bool:
	var ended := _ended("pier|" + CityWater.geometry_key(cfg, city_seed, outer_bu))
	return CityWater.pier_ready(cfg, city_seed, outer_bu) or ended


## True when the seed-only sea geometry of the city is built (or its job has ended, so a synchronous build would not wait on it).
static func sea_ready(cfg: CityConfig, plan: CityPlan, outer_bu: float) -> bool:
	var ended := _ended("sea|" + CityWater.geometry_key(cfg, plan.city_seed, outer_bu))
	return CityWater.base_ready(cfg, plan, outer_bu) or ended


## True when the outer land of the city is built (or its job has ended).
static func land_ready(cfg: CityConfig, city_seed: int) -> bool:
	_land_mutex.lock()
	var has := _land_cache.has(land_key(cfg, city_seed))
	_land_mutex.unlock()
	var ended := _ended("land|" + land_key(cfg, city_seed))
	return has or ended


const ENDED := -1


static func _ended(job: String) -> bool:
	if not _jobs.has(job):
		return false
	var id := int(_jobs[job])
	if id == ENDED:
		return true
	if not WorkerThreadPool.is_task_completed(id):
		return false
	WorkerThreadPool.wait_for_task_completion(id)  # already completed: this only releases the task
	_jobs[job] = ENDED
	return true


static func _sea_task(cfg: CityConfig, city_seed: int, outer_bu: float) -> void:
	var plan := CityPlan.for_seed(city_seed)
	if plan.coast.is_empty():
		return  # the fixed city has no sea
	CityWater.base_geometry(cfg, plan, outer_bu)


static func _land_task(cfg: CityConfig, city_seed: int) -> void:
	var plan := CityPlan.for_seed(city_seed)
	if plan.terrain == null:
		return
	land_raw(cfg, plan.terrain, city_seed)


static func _pier_task(cfg: CityConfig, model: CityModel, outer_bu: float) -> void:
	CityWater.pier_geometry(cfg, CityPlan.for_seed(model.city_seed), model, outer_bu)


static func _static_init() -> void:
	ExitJobs.add(finish_all)


## Waits for every running job and releases its task (the jobs build plain arrays and never call the render server, so waiting is
## safe). Called when the game exits: a finished task that is never released keeps its bound objects alive past shutdown.
static func finish_all() -> void:
	CityChunkGeometry.finish_all()
	for job: String in _jobs.keys():
		var id := int(_jobs[job])
		if id != ENDED:
			WorkerThreadPool.wait_for_task_completion(id)
			_jobs[job] = ENDED
