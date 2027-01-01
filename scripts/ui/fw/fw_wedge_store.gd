class_name FwWedgeStore
extends RefCounted
## The painted wedges of all fights. Painting one takes a tenth of a second, a ring of six took two seconds of one frame, so the
## paint of a type at a place on the ring is kept (a wheel turns it with its wedge from there on); and it is made in the pool, for a ring that will be shown soon
## (`ahead`: the way into a fight, the boards of a SEND IT) before it is needed. The pixels are those of `FwWedgePaint.bake` without its icon. Main thread only.

## 12 places by 5 types and NULL fit in.
const MOST := 72

## "centre|angle|type" -> what is known of it: `task` and `box` while it is painted; then `centre`, `type`, `angle_deg`, `bake`, `drips`, `under`.
static var _made: Dictionary[String, Dictionary] = {}
static var _ends := false  # `clear` is called when the program ends


static func key_of(centre: Vector2, wedge: Dictionary) -> String:
	return "%s|%s|%s" % [centre, float(wedge["angle_deg"]), String(wedge["type"])]


## The wedge's place on the ring, 0 at the top: its own number when a fight starts.
static func place_of(wedge: Dictionary) -> int:
	return posmod(roundi((float(wedge["angle_deg"]) + 90.0) / 30.0), 12)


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


## Starts to paint what `models` will show, in their order.
static func ahead(models: Array) -> void:
	for m: Dictionary in models:
		for w in ours(m):
			start(centre_of(m), w)


## True when showing `model` waits for nothing.
static func is_ready(model: Dictionary) -> bool:
	for w in ours(model):
		var job: Dictionary = _made.get(key_of(centre_of(model), w), {})
		if not job.has("bake") and not (job.has("task") and WorkerThreadPool.is_task_completed(job["task"])):
			return false
		if not FwWedgePaint.is_mist_ready(String(w["type"])):
			return false
	return true


## Starts to paint one wedge, once.
static func start(centre: Vector2, wedge: Dictionary) -> void:
	var key := key_of(centre, wedge)
	if _made.has(key):
		return
	if not _ends:
		_ends = true
		(Engine.get_main_loop() as SceneTree).root.tree_exiting.connect(clear, CONNECT_ONE_SHOT)
	if _made.size() >= MOST:
		_drop(_made.keys()[0])  # the oldest
	var place := place_of(wedge)
	var angle := float(wedge["angle_deg"])
	var type := String(wedge["type"])
	var kit := FwWedgePaint.sheets(type, place % 4, false)
	FwWedgePaint.mist_ahead(type)
	var box: Array[Dictionary] = []
	_made[key] = {"box": box, "task": WorkerThreadPool.add_task(func() -> void:
		FirstRun.run(&"wedge", func(_i: int) -> void: box.append(FwWedgePaint.paint(centre, angle, type, FwWheelView.SEED_BASE + place * 31, kit)), 0))}


## The painted wedge, waited for: `centre`, `type`, `angle_deg` (as it was painted), `bake` (its "tex" too), `drips`, `under`. It is shared: nobody changes it.
static func take(centre: Vector2, wedge: Dictionary) -> Dictionary:
	start(centre, wedge)
	var key := key_of(centre, wedge)
	var job := _made[key]
	if job.has("task"):
		WorkerThreadPool.wait_for_task_completion(job["task"])
		_made[key] = _finished((job["box"] as Array[Dictionary])[0], centre, wedge)
	return _made[key]


static func _finished(bake: Dictionary, centre: Vector2, wedge: Dictionary) -> Dictionary:
	var place := place_of(wedge)
	bake["tex"] = ImageTexture.create_from_image(bake["image"])
	var drips := FwDripPass.for_wedge(bake, FwWheelView.SEED_BASE + place * 77)
	for heavy: String in ["image", "rgba", "paper", "paint"]:
		bake.erase(heavy)  # only the texture is drawn
	return {"centre": centre, "type": String(wedge["type"]), "angle_deg": float(wedge["angle_deg"]), "bake": bake, "drips": drips,
			"under": FwWedgePaint.under_splats(centre, float(wedge["angle_deg"]), String(wedge["type"]), FwWheelView.SEED_BASE + place * 53)}


## Lets all go; waits for what is being painted.
static func clear() -> void:
	for key: String in _made.keys():
		_drop(key)
	FwWedgePaint.drop_mists()


static func _drop(key: String) -> void:
	if _made[key].has("task"):
		WorkerThreadPool.wait_for_task_completion(_made[key]["task"])
	_made.erase(key)
