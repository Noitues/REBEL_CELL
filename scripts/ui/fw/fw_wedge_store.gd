class_name FwWedgeStore
extends RefCounted
## Paints the wedges of a wheel in the pool: all that a wheel lacks at once, or ahead, when a wheel is known before it is shown (the way into a fight; the
## boards of a SEND IT). One wedge takes a tenth of a second, a ring of six took two seconds of one frame. The pixels are those of `FwWedgePaint.bake`,
## whoever paints them. Main thread only.


## What was painted ahead stays for every wheel that shows it, until the next `ahead`.
static var _made: Dictionary[String, Dictionary] = {}
static var _late: Array[Dictionary] = []  # no longer wanted, but still in the pool
static var _ends := false  # `clear` is called when the program ends


## The wedge `wedge` of a wheel round `centre`, by name: the same name is the same picture.
static func key_of(centre: Vector2, wedge: Dictionary) -> String:
	return "%d|%s|%s|%s" % [int(wedge["index"]), centre, float(wedge["angle_deg"]), String(wedge["type"])]


## Our wedges of wheel model `model`.
static func ours(model: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for w: Dictionary in model.get("wedges", []):
		if String(w["side"]) == "ours":
			out.append(w)
	return out


static func centre_of(model: Dictionary) -> Vector2:
	var g: Dictionary = model.get("geometry", {})
	return Vector2(float(g.get("cx", 960)), float(g.get("cy", 468)))


## Starts to paint what `models` will show, in their order, but for the keys in `has`; what was painted ahead before and is not among it goes.
static func ahead(models: Array, has: Dictionary = {}) -> void:
	var want: Dictionary[String, bool] = {}
	for m: Dictionary in models:
		var centre := centre_of(m)
		for w in ours(m):
			var key := key_of(centre, w)
			if not has.has(key):
				want[key] = true
				start(centre, w)
				_made[key]["ahead"] = true
	for key: String in _made.keys():
		if not want.has(key):
			_drop(key)
	_sweep()


## Starts to paint one wedge, once.
static func start(centre: Vector2, wedge: Dictionary) -> void:
	var key := key_of(centre, wedge)
	if _made.has(key):
		return
	if not _ends:
		_ends = true
		(Engine.get_main_loop() as SceneTree).root.tree_exiting.connect(clear, CONNECT_ONE_SHOT)
	var index := int(wedge["index"])
	var angle := float(wedge["angle_deg"])
	var type := String(wedge["type"])
	var kit := FwWedgePaint.sheets(type, index % 4)
	var job := {"box": [], "off": false, "ahead": false}
	_made[key] = job
	job["task"] = WorkerThreadPool.add_task(func() -> void:
		if not job["off"]:
			(job["box"] as Array).append(FwWedgePaint.paint(centre, angle, type, FwWheelView.SEED_BASE + index * 31, kit)))


## The painted wedge, waited for: `bake` (its "tex" too), `drips`, `under`.
static func take(centre: Vector2, wedge: Dictionary) -> Dictionary:
	start(centre, wedge)
	var key := key_of(centre, wedge)
	var job := _made[key]
	if not job.has("bake"):
		WorkerThreadPool.wait_for_task_completion(job["task"])
		job.erase("task")
		_finish(job, centre, wedge)
	if not job["ahead"]:
		_made.erase(key)
	return {"key": key, "bake": job["bake"], "drips": job["drips"], "under": job["under"]}


static func _finish(job: Dictionary, centre: Vector2, wedge: Dictionary) -> void:
	var index := int(wedge["index"])
	var bake: Dictionary = (job["box"] as Array)[0]
	bake["tex"] = ImageTexture.create_from_image(bake["image"])
	var drips := FwDripPass.for_wedge(bake, FwWheelView.SEED_BASE + index * 77)
	for d in drips:
		d["wedge"] = index
	job["bake"] = bake
	job["drips"] = drips
	job["under"] = FwWedgePaint.under_splats(centre, float(wedge["angle_deg"]), String(wedge["type"]), FwWheelView.SEED_BASE + index * 53)
	job["box"] = []


## Lets all go; waits for what is being painted right now.
static func clear() -> void:
	for key: String in _made.keys():
		_drop(key)
	for job in _late:
		WorkerThreadPool.wait_for_task_completion(job["task"])
	_late.clear()


static func _drop(key: String) -> void:
	var job := _made[key]
	job["off"] = true
	if job.has("task"):
		_late.append(job)
	_made.erase(key)


static func _sweep() -> void:
	for i in range(_late.size() - 1, -1, -1):
		if WorkerThreadPool.is_task_completed(_late[i]["task"]):
			WorkerThreadPool.wait_for_task_completion(_late[i]["task"])
			_late.remove_at(i)
