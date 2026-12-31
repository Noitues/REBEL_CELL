class_name CityMeshes
extends RefCounted
## The one holder of the browser city's meshes for a whole session (docs/storyboards/city_mesh.md): title, city view, dive and raid borrow from it and build
## nothing themselves. FAR is the whole city as masses, NEAR the quarter of one raid, SPOT the houses round one place for a dive, HOME those round our own HQ, which stay. All are built on
## worker threads; who borrows what is not ready yet waits for it. What is borrowed is never changed.

signal far_ready
## The quarter of the raid with that id can be borrowed at once.
signal near_ready(id: String)
signal spot_ready(at: Vector2)
signal home_ready(at: Vector2)

## Metres round a place whose blocks a dive sees from close.
const REACH := 350.0
## The game's own city: only that one is kept on the disk for the next start.
const CITY := "res://content/city/city.json"

static var _session: CityMeshes

var look: RaidBoardLookData
## How often each kind was built, for tests: "far", "near", "spot", "home".
var built := {"far": 0, "near": 0, "spot": 0, "home": 0}
var _path := ""
var _jobs := {}  # kind -> [task, box the thread puts its result in]
var _have := {}  # kind -> CityFar or CityNear
var _key := {}  # kind -> what was asked for last: the raid's id, the place
var _want := {}  # kind -> how it is built: a Callable that takes the CityFar
var _writes: Array[int] = []  # files that are being written for the next start


## The session's own.
static func of_session() -> CityMeshes:
	if _session == null:
		_session = CityMeshes.new()
	return _session


## Starts to build FAR from the city in JSON file `path`; once, however often it is called.
func open(path: String, p_look: RaidBoardLookData) -> void:
	if _path != "":
		return
	_path = path
	look = p_look
	var layer: WorldCityLayerData = load(WorldCityLayerData.CONFIG_PATH)
	_start("far", func() -> RefCounted:
		var city := RaidBoardCity.read(path)
		if city != null:
			layer.lay_on(city)
		return CityFar.build(city, p_look) if city != null else null, "far")


## `open` was called, and `close` not since.
func is_open() -> bool:
	return _path != ""


func is_far_ready() -> bool:
	return _have.has("far")


## FAR, waited for if need be (null: `open` was not called, or there is no such city).
func borrow_far() -> CityFar:
	_wait("far")
	return _have.get("far") as CityFar


## Starts to build the quarter of raid `model`, known as `id`; the one before is let go. The same id again builds nothing.
func prepare_near(id: String, model: RaidBoardModel) -> void:
	var p_look := look
	_prepare("near", id, func(far: CityFar) -> RefCounted: return CityNear.of_raid(model, p_look, far))


func is_near_ready(id: String) -> bool:
	return _have.has("near") and _key["near"] == id


## The quarter of raid `id`, waited for if need be (null: it was never prepared, or another one since).
func borrow_near(id: String) -> CityNear:
	return _borrow("near", id)


## Lets the quarter of raid `id` go: after F6. Who still shows it keeps it alive.
func drop_near(id: String) -> void:
	_drop("near", id)


## Starts to build the houses within `reach` metres of `at` (metres), for a dive there; the ones before are let go.
func prepare_spot(at: Vector2, reach: float = REACH) -> void:
	var p_look := look
	_prepare("spot", at, func(far: CityFar) -> RefCounted: return CityNear.of_spot(at, reach, p_look, far))


## The same for the houses round our own HQ: they stay when a dive's come and go.
func prepare_home(at: Vector2, reach: float = REACH) -> void:
	var p_look := look
	_prepare("home", at, func(far: CityFar) -> RefCounted: return CityNear.of_spot(at, reach, p_look, far), "home_%d_%d_%d" % [roundi(at.x), roundi(at.y), roundi(reach)])


func is_home_ready(at: Vector2) -> bool:
	return _have.has("home") and _key["home"] == at


func borrow_home(at: Vector2) -> CityNear:
	return _borrow("home", at)


func is_spot_ready(at: Vector2) -> bool:
	return _have.has("spot") and _key["spot"] == at


func borrow_spot(at: Vector2) -> CityNear:
	return _borrow("spot", at)


func drop_spot(at: Vector2) -> void:
	_drop("spot", at)


## Waits for what is being built and lets everything go.
func close() -> void:
	_written()
	for kind: String in _jobs.keys():
		_end(_jobs[kind][0])
	_jobs.clear()
	_have.clear()
	_key.clear()
	_want.clear()
	_path = ""


## Waits until nothing is being built: the program ends, and a job must not outlive what it reads.
func rest() -> void:
	while not _jobs.is_empty():
		_want.clear()  # nothing new after these
		_wait(_jobs.keys()[0])
	_written()


func _written() -> void:
	for task in _writes:
		WorkerThreadPool.wait_for_task_completion(task)
	_writes.clear()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for task in _writes:  # not `_written`: whoever goes cannot call himself any more
			WorkerThreadPool.wait_for_task_completion(task)
		for kind: String in _jobs:
			_end(_jobs[kind][0])


func _prepare(kind: String, key: Variant, build: Callable, shelf: String = "") -> void:
	if _path == "":
		push_error("CityMeshes: open() comes first")
		return
	if _key.has(kind) and _key[kind] == key:
		return
	_have.erase(kind)
	_key[kind] = key
	_want[kind] = build
	_shelf[kind] = shelf
	_go_on(kind)


## Starts what is wanted, once the masses stand and no older job of its kind runs.
func _go_on(kind: String) -> void:
	if not _want.has(kind) or _jobs.has(kind) or not _have.has("far"):
		return
	var build: Callable = _want[kind]
	var far: CityFar = _have["far"]
	_want.erase(kind)
	_start(kind, build.bind(far), _shelf[kind])


func _borrow(kind: String, key: Variant) -> CityNear:
	if not _key.has(kind) or _key[kind] != key:
		return null
	_wait("far")
	while _jobs.has(kind):  # an older one may have to end first
		_wait(kind)
	return _have.get(kind) as CityNear


func _drop(kind: String, key: Variant) -> void:
	if _key.has(kind) and _key[kind] == key:
		_have.erase(kind)
		_key.erase(kind)
		_want.erase(kind)


## Whether a thread may make meshes. The renderer of a headless run gives out its ids without a lock: made on two threads at once, one mesh is lost and
## another is none. The real renderers are safe.
static func on_threads() -> bool:
	return DisplayServer.get_name() != "headless"


var _asked := 0  # jobs so far
var _shelf := {}  # kind -> the name it is kept as on the disk; "": it is not


## `shelf`: it is read from there when it lies there, and put there once it is built (CityShelf).
func _start(kind: String, build: Callable, shelf: String = "") -> void:
	if shelf != "" and _path != CITY:  # other cities are for labs and tests
		shelf = ""
	var packed: Array = []
	if shelf != "":
		var from_new := build
		build = func() -> RefCounted:
			var there := CityShelf.fetch(shelf)
			if there != null:
				return there
			var two := CityShelf.made(from_new)
			if two[1] != null:
				packed.append(two[1])
			return two[0]
	var box: Array[RefCounted] = []
	var id := get_instance_id()
	var key: Variant = _key.get(kind)
	_asked += 1
	var nr := _asked
	var task := -1
	if on_threads():
		var what := &"city far" if kind == "far" else &"city near"  # near, home and spot are built by the same lines
		task = WorkerThreadPool.add_task(func() -> void:
			FirstRun.run(what, func(_i: int) -> void: box.append(build.call()), 0)
			_tell.call_deferred(id, kind, nr))
	else:
		box.append(build.call())
		_tell.call_deferred(id, kind, nr)
	_jobs[kind] = [task, box, key, nr, shelf, packed]


## Back on the main thread: job `nr` of holder `id` is done. Its thread may still be at its last step, which `_wait` waits for: asked
## whether it has ended, it could say no, and nobody would ask again.
static func _tell(id: int, kind: String, nr: int) -> void:
	var holder := instance_from_id(id) as CityMeshes
	if holder != null and holder._jobs.has(kind) and holder._jobs[kind][3] == nr:
		holder._wait(kind)


static func _end(task: int) -> void:
	if task >= 0:
		WorkerThreadPool.wait_for_task_completion(task)


## Takes the result of `kind`'s job, waiting for it; then says so and starts what waited for it.
func _wait(kind: String) -> void:
	if not _jobs.has(kind):
		return
	var job: Array = _jobs[kind]
	_end(job[0])
	_jobs.erase(kind)
	built[kind] += 1
	var made: RefCounted = (job[1] as Array)[0]
	if not (job[5] as Array).is_empty():
		_writes.append(WorkerThreadPool.add_task(CityShelf.write.bind(job[4], (job[5] as Array).pop_back()), false, "CityShelf"))
	if kind == "far":
		if made == null:
			push_error("CityMeshes: no city in %s" % _path)
			return
		_have["far"] = made
		far_ready.emit()
		for next: String in ["near", "home", "spot"]:
			_go_on(next)
		return
	if not _want.has(kind) and _key.has(kind) and _key[kind] == job[2]:
		_have[kind] = made
		if kind == "near":
			near_ready.emit(job[2])
		elif kind == "home":
			home_ready.emit(job[2])
		else:
			spot_ready.emit(job[2])
	_go_on(kind)
