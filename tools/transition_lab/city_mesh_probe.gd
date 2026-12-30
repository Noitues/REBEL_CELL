extends Node
## Lab: what the browser city's meshes cost: vertices, build time, memory. One case per run, so that no case pays for another.
##   godot --headless --path . res://tools/transition_lab/city_mesh_probe.tscn -- --case=<city|plain|raid|patch|full|thread> [--raid=turn]
## city = what the city view draws today; plain = the same city, houses without roof plant, awnings, stairs, shadows; raid = what RaidBoardStage.show_raid builds; patch = only the raid's detailed box;
## thread = patch, built beside a running game: how long it takes and the longest frame meanwhile; full = every street of the city handled as a street of a raid, detail everywhere.

const DIR := "res://tools/raid_board_lab/fixtures/"
const ALL := Rect2(-6500, -6500, 13000, 13000)
const NEAR := Rect2(-3400, -3500, 7300, 5200)
const KINDS := ["street", "avenue", "alley", "bridge", "overpass", "tunnel"]
const SCREEN := Vector2(1280, 720)

var _verts := 0
var _bytes := 0
var _ms := 0.0


func _ready() -> void:
	var what := "city"
	var raid := "turn"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--case="):
			what = a.trim_prefix("--case=")
		elif a.begins_with("--raid="):
			raid = a.trim_prefix("--raid=")
	var look: RaidBoardLookData = load("res://content/config/raid_board_look.tres")
	var t := Time.get_ticks_usec()
	var city := RaidBoardCity.read(DIR + "city.json")
	print("read city.json %.0f ms" % ((Time.get_ticks_usec() - t) / 1000.0))
	var model := RaidBoardModel.read(DIR + "raid_%s.json" % raid, city)
	var area := ALL
	match what:
		"city":
			model.data = {"blocks": _none(city), "streets": [], "targets": [], "box": [NEAR.position.x, NEAR.position.y, NEAR.end.x, NEAR.end.y]}
		"plain":
			model.data = {"blocks": _none(city), "streets": [], "targets": [], "box": [90000.0, 90000.0, 90001.0, 90001.0]}
		"raid":
			var stage := RaidBoardStage.new(look)
			stage.model = model
			stage._fit(SCREEN)
			area = stage._seen(SCREEN)
			print("POSE %s ortho %.0f m area %s" % [stage.city_point(SCREEN * 0.5), stage.camera.ortho / look.metre, area])
			stage.free()
		"patch":
			var b: Array = model.data["box"]
			area = Rect2(b[0], b[1], b[2] - b[0], b[3] - b[1]).grow(look.detail_far)
		"full":
			_whole(model, city)
	if what == "thread":
		await _beside(model, look)
		return
	var mesher := RaidBoardMesher.new(look)
	if what != "patch":
		_count("ground", func() -> Array: return [mesher.ground(model, area)])
	_count("houses + shadows", func() -> Array: return mesher.buildings(model, area))
	if what != "patch":
		_count("streets", func() -> Array: return [mesher.streets(model, area)])
	if what not in ["city", "plain"]:
		_count("roads", func() -> Array: return [mesher.roads(model)])
	if what in ["raid", "patch"]:
		_count("plan", func() -> Array: return [mesher.plan(model, area)])
	print("TOTAL %s %s: %d vertices, %.0f ms, %.1f MB" % [what, raid if what in ["raid", "patch"] else "", _verts, _ms, _bytes / 1048576.0])
	get_tree().quit()


func _none(city: RaidBoardCity) -> Array:
	var out := []
	out.resize(city.blocks.size())
	out.fill(0)
	return out


func _whole(model: RaidBoardModel, city: RaidBoardCity) -> void:
	var streets := []
	for i in city.courses.size():
		streets.append({"a": city.ends[i].x, "b": city.ends[i].y, "city": i, "kind": KINDS[city.kinds[i]], "zone": 0})
	model.corners = city.corners
	model.data = {"blocks": _none(city), "streets": streets, "targets": [], "box": [ALL.position.x, ALL.position.y, ALL.end.x, ALL.end.y]}


func _count(tag: String, build: Callable) -> void:
	var t := Time.get_ticks_usec()
	var made: Array = build.call()
	var ms := (Time.get_ticks_usec() - t) / 1000.0
	var verts := 0
	var bytes := 0
	for m: ArrayMesh in made:
		for s in m.get_surface_count():
			var a := m.surface_get_arrays(s)
			var n := (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
			var each := 12 + 4 + 4 + 8 + 8  # place, normal, colour, UV, UV2
			each += 4 if a[Mesh.ARRAY_CUSTOM0] != null else 0
			each += 16 if a[Mesh.ARRAY_CUSTOM1] != null else 0
			verts += n
			bytes += n * each + (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() * 4
	print("  %-18s %8d vertices %7.0f ms %6.1f MB" % [tag, verts, ms, bytes / 1048576.0])
	_verts += verts
	_bytes += bytes
	_ms += ms


## The quarter's houses on a worker thread while frames go on.
func _beside(model: RaidBoardModel, look: RaidBoardLookData) -> void:
	var b: Array = model.data["box"]
	var area := Rect2(b[0], b[1], b[2] - b[0], b[3] - b[1]).grow(look.detail_far)
	for i in 10:
		await get_tree().process_frame
	var t := Time.get_ticks_usec()
	var made: Array[ArrayMesh] = []
	var task := WorkerThreadPool.add_task(func() -> void: made.assign(RaidBoardMesher.new(look).buildings(model, area)))
	var longest := 0
	var last := t
	while not WorkerThreadPool.is_task_completed(task):
		await get_tree().process_frame
		longest = maxi(longest, Time.get_ticks_usec() - last)
		last = Time.get_ticks_usec()
	WorkerThreadPool.wait_for_task_completion(task)
	var n := (made[0].surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	print("THREAD %d vertices in %.0f ms, longest frame meanwhile %.1f ms" % [n, (Time.get_ticks_usec() - t) / 1000.0, longest / 1000.0])
	get_tree().quit()
