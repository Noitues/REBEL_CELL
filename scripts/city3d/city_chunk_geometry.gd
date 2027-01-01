class_name CityChunkGeometry
extends RefCounted
## Jack-in prewarm (art/jackin-prewarm, B-083): the ground, park and lane geometry of each chunk of a city, as plain arrays
## (MeshBlueprint), cached per city and chunk. It is a pure function of the config, the chunk's lots and the terrain, so every
## view of the same city (the HQ's, the route's street view) shares it, and a group of worker threads can build all the chunks
## of a city in parallel once its model is there. Before this, each view built them on the main thread, chunk by chunk: about
## 4.6 s for the HQ's and 8.4 s again for the street view's, the bulk of the frames after a jack in.
##
## View-only and deterministic: no RngService stream, no Node, no game state; same inputs, same arrays. The meshes are made
## from the blueprints on the main thread (CityView3D._build_chunk). The art look's per-view dressing (round 39 park clearings,
## round 43 lawn ground sink) is not in here: CityView3D._build_chunk builds a chunk that carries it on the main thread.

## Chunk geometry by "config|seed|x,y" -> {"ground": MeshBlueprint, "parks": MeshBlueprint or null, "lanes": MeshBlueprint or null}.
static var _cache: Dictionary = {}
static var _mutex: Mutex = Mutex.new()
## PERF3: the cached chunks of each city ("config|seed" -> {Vector2i: true}), so a view finds its next built chunk with one lock and
## no key strings (the scan of every waiting chunk, each through _key and the lock, cost ~1 ms a frame on the map).
static var _ready_keys: Dictionary = {}
## Group-task ids by "config|seed" (main thread only); ENDED once released.
static var _jobs: Dictionary = {}
const ENDED := -1


static func _key(cfg: CityConfig, city_seed: int, chunk: Vector2i) -> String:
	return "%s|%d|%d,%d" % [cfg.resource_path, city_seed, chunk.x, chunk.y]


## Whether `model` is the shared model of its city: only then is its chunk geometry cached by (config, seed), since another
## model of the same seed (a test's) may hold other lots.
static func caches(cfg: CityConfig, model: CityModel) -> bool:
	return cfg.resource_path != "" and model.terrain != null and CityModel.shared_if_built(cfg, model.city_seed) == model


## The geometry of chunk `chunk` of `model`'s city (built here when it is not cached; cached when `cached`, which is `caches`: a
## worker must not read the shared-model table itself). Thread-safe; the
## fixed city (no terrain) has none.
static func chunk_geometry(cfg: CityConfig, model: CityModel, chunk: Vector2i, cached: bool) -> Dictionary:
	var key := _key(cfg, model.city_seed, chunk)
	if cached:
		_mutex.lock()
		var hit: Dictionary = _cache.get(key, {})
		_mutex.unlock()
		if not hit.is_empty():
			return hit
	var ch: Dictionary = model.chunks[chunk]
	var r: Rect2i = ch["rect"]
	var plazas: Array = []
	for n: int in ch["plazas"]:
		plazas.append(model.plazas[n])
	var streets: Array = []
	for n: int in ch["streets"]:
		streets.append(model.streets[n])
	var built := {
		"ground": CityMeshKit.ground_blueprint_on(cfg, r, plazas, streets, model.terrain),
		"parks": CityParkKit.blueprint(cfg, CityParkKit.parks_in(model.city_seed, r), model.terrain, CitySolaceParkKit.lot_set(model.city_seed), false, false),
		"lanes": CityMeshKit.lane_blueprint_of(cfg, streets, model.terrain)}
	if cached:
		var city := "%s|%d" % [cfg.resource_path, model.city_seed]
		_mutex.lock()
		_cache[key] = built
		if not _ready_keys.has(city):
			_ready_keys[city] = {}
		(_ready_keys[city] as Dictionary)[chunk] = true
		_mutex.unlock()
	return built


## PERF3: the index in `pending` of the first chunk of `model`'s city that is cached, or -1.
static func first_ready(cfg: CityConfig, model: CityModel, pending: Array[Vector2i]) -> int:
	var city := "%s|%d" % [cfg.resource_path, model.city_seed]
	_mutex.lock()
	var got: Dictionary = _ready_keys.get(city, {})
	var out := -1
	for i in pending.size():
		if got.has(pending[i]):
			out = i
			break
	_mutex.unlock()
	return out


## True when chunk `chunk` of `model`'s city is cached.
static func ready(cfg: CityConfig, model: CityModel, chunk: Vector2i) -> bool:
	_mutex.lock()
	var has := _cache.has(_key(cfg, model.city_seed, chunk))
	_mutex.unlock()
	return has


## Starts the group of worker tasks that build every chunk of `model`'s city, unless it is cached or running (main thread). The
## park caches the workers would fill are filled here first, so the workers only read shared state.
static func start(cfg: CityConfig, model: CityModel) -> void:
	if not caches(cfg, model):
		return
	var job := "%s|%d" % [cfg.resource_path, model.city_seed]
	if _jobs.has(job):
		return
	CitySolaceParkKit.lot_set(model.city_seed)
	CityParkKit.parks_in(model.city_seed, model.cfg.city_rect)
	var keys: Array[Vector2i] = model.keys()
	_jobs[job] = WorkerThreadPool.add_group_task(func(i: int) -> void: FirstRun.run(&"city chunk", func(k: int) -> void: chunk_geometry(cfg, model, keys[k], true), i), keys.size(), -1, false,
		"CityChunkGeometry")


## True while the city's group job is still building chunks.
static func building(cfg: CityConfig, city_seed: int) -> bool:
	var job := "%s|%d" % [cfg.resource_path, city_seed]
	if not _jobs.has(job):
		return false
	var id := int(_jobs[job])
	if id == ENDED:
		return false
	if not WorkerThreadPool.is_group_task_completed(id):
		return true
	WorkerThreadPool.wait_for_group_task_completion(id)  # already completed: this only releases the task
	_jobs[job] = ENDED
	return false


## Waits for the running group jobs and releases them (the exit: see CityPrewarm.finish_all).
static func finish_all() -> void:
	for job: String in _jobs.keys():
		var id := int(_jobs[job])
		if id != ENDED:
			WorkerThreadPool.wait_for_group_task_completion(id)
			_jobs[job] = ENDED


## Forgets the cached geometry and the finished jobs (tests).
static func forget_all() -> void:
	finish_all()
	_jobs.clear()
	_mutex.lock()
	_cache.clear()
	_ready_keys.clear()
	_mutex.unlock()
