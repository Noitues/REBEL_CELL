class_name WorldRouteData
extends StreetRouteData
## A run's route on the real street of the `World`: which node of the run stands in which bay ("r<step>_<lane>"), the links between them and the camera's
## stands. Same rooms, links and rules as `StreetRouteData`; only the ground is another. A run that does not fit the street leaves `error` set.
## Its points are world points as [x, y, z]; a room's `front` and `back` are the kit's (BU along the street, into the house, up).

const LINK_POINTS := 12
## How often a stand is raised towards its height: the lens shows what is nearer larger, so one step is not quite enough.
const LIFTS := 4

var site := 0
## Which of the streets that share the place.
var stretch := 0
var _street: WorldStreet = null
var _world: World = null
var _aspect := 16.0 / 9.0
## The part of the picture free of windows (shares of its size).
var _free := Rect2(0, 0, 1, 1)


## The route of `graph` (`NetrunArtExport.run_graph_json`) there.
static func of_graph(world: World, p_site: int, graph: Dictionary, corp: String, p_stretch: int = 0) -> WorldRouteData:
	var d := WorldRouteData.new()
	d.run_graph = JSON.parse_string(JSON.stringify(graph))
	d.site = p_site
	d.stretch = p_stretch
	d.corp_id = corp
	d._world = world
	d._street = world.street if world.street != null and world.street.site == p_site and world.street.stretch == p_stretch else null
	if d._street == null:
		d.error = "no street at site %d" % p_site
		return d
	d._place()
	return d


## The picture the stands are for: its shape, and the part of it no window covers.
func set_picture(size: Vector2, usable: Rect2) -> void:
	_aspect = size.x / maxf(1.0, size.y)
	_free = Rect2(usable.position / size, usable.size / size)
	_states.clear()


## The bay of every node of `graph`: its step along the street, its place in the step from below up; alone in its step it is in the middle.
static func bays_of(graph: Dictionary) -> Dictionary:
	var by_layer := {}
	for n: Dictionary in graph["nodes"]:
		if not by_layer.has(int(n["layer"])):
			by_layer[int(n["layer"])] = []
		(by_layer[int(n["layer"])] as Array).append(n)
	var layers: Array = by_layer.keys()
	IdSort.sort_ids(layers)
	var out := {}
	for step in layers.size():
		var row: Array = by_layer[layers[step]]
		row.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["index"]) < int(b["index"]))
		for i in row.size():
			out[String(row[i]["id"])] = "r%d_%d" % [step, 1 if row.size() == 1 else i]
	return out


## What `World.prepare_street` has to know of the run: bay -> {kind, elite, layer, lane, foe}.
static func kinds_of(graph: Dictionary) -> Dictionary:
	var bays := bays_of(graph)
	var out := {}
	for n: Dictionary in graph["nodes"]:
		out[bays[String(n["id"])]] = {"kind": n["type"], "elite": n["elite"], "layer": int(n["layer"]), "lane": int(n["index"]), "foe": String(n.get("foe", ""))}
	return out


func _place() -> void:
	var bays := bays_of(run_graph)
	var rooms := {}
	for n: Dictionary in run_graph["nodes"]:
		var id := String(n["id"])
		node_ids.append(id)
		var q := _street.fronts.bay(bays[id])
		if q.is_empty():
			error = "the street at site %d has no room for %s" % [site, id]
			return
		var corners := PackedVector3Array()
		for p: Array in q["front"]:
			corners.append((q["place"] as Transform3D) * Vector3(p[0], p[2], -float(p[1])))
		rooms[id] = {"bay": bays[id], "bld": q["house"], "front": q["front"], "back": q["back"], "corners": corners, "u": q["u"], "kind": n["type"], "elite": n["elite"], "layer": int(n["layer"]), "lane": int(n["index"]), "foe": String(n.get("foe", ""))}
	var edges: Array = []
	for e: Dictionary in run_graph["edges"]:
		edges.append({"a": e["a"], "b": e["b"], "path": _link(rooms[e["a"]]["corners"], rooms[e["b"]]["corners"])})
	derive = {"rooms": rooms, "edges": edges}


## A link leaves the middle of one window level, and comes to the next one level: one soft bend between them.
static func _link(a: PackedVector3Array, b: PackedVector3Array) -> Array:
	var from := (a[0] + a[2]) * 0.5
	var to := (b[0] + b[2]) * 0.5
	var out: Array = []
	for i in LINK_POINTS + 1:
		var u := float(i) / LINK_POINTS
		var p := from.lerp(to, u)
		p.y = lerpf(from.y, to.y, smoothstep(0.2, 0.8, u))
		out.append([p.x, p.y, p.z])
	return out


## The whole run: {stand: WorldPose, rec}.
func overview_state() -> Dictionary:
	if not _states.has("ov"):
		var part: Array = _look()["overview_free"]
		# as near as the run lets it, and low: its houses fill the picture, not the road before them or the roofs behind
		var all := _stand(rooms().keys(), float(_look()["overview_least"]), Vector2(part[0], part[1]), float(_look()["overview_air"]))
		all.pitch = float(_look()["overview_pitch"])
		all.target.y = float(_look()["overview_up"]) * _world.look.metre
		_states["ov"] = {"stand": all, "rec": {}}
	return _states["ov"]


## Where the run stands and what comes next: {stand, rec, ids}.
func decision_state(current: String, options: Array) -> Dictionary:
	var key := "dec|%s|%s" % [current, ",".join(PackedStringArray(options))]
	if not _states.has(key):
		var ids: Array = ([current] if current != "" else []) + options
		var stand := _stand(ids if not ids.is_empty() else rooms().keys(), float(_look()["decision_least"]))
		_lift(stand, options)
		_states[key] = {"stand": stand, "rec": {}, "ids": ids}
	return _states[key]


## Raises `stand` until the windows of the rooms `ids` are below PAUSE, HQ and CREW (`decision_top`, a share of the picture's height); where they are, it stays low.
func _lift(stand: WorldPose, ids: Array) -> void:
	var cam := CityIsoCamera.new()
	cam.viewport = Vector2(_aspect, 1.0)
	for i in LIFTS:
		stand.put(cam)
		var top := INF
		for id: String in ids:
			for p: Vector3 in rooms()[id]["corners"]:
				top = minf(top, cam.project(p).y)
		var short := float(_look()["decision_top"]) - top
		if not is_finite(top) or i == 0 and short <= 0.0:
			return
		stand.target.y += short * stand.wide / _aspect / cam.up().y


## That, leaning a little to `node`.
func hover_state(dec: Dictionary, node: String) -> Dictionary:
	var to := _stand([node], float(_look()["decision_least"]) * 0.8)
	to.target.y = maxf(to.target.y, (dec["stand"] as WorldPose).target.y)  # or the lean would take it under the signs again
	return {"stand": (dec["stand"] as WorldPose).mix(to, float(_look()["hover_lean"])), "rec": {}}


## No way in from the HQ page's own camera: the World's camera comes down by itself.
func hq_pose() -> NetrunPose:
	return null


static func _look() -> Dictionary:
	return StreetRouteConfigData.shipped().world


## The stand before the street that shows the rooms `ids`, at least `least` metres of street, all of it between the shares `free` of the picture's width, with `air` metres of street round them.
func _stand(ids: Array, least: float, free: Vector2 = Vector2(_free.position.x, _free.end.x), air: float = float(_look()["room_air"])) -> WorldPose:
	var from := INF
	var to := -INF
	for id: String in ids:
		from = minf(from, float(rooms()[id]["u"]))
		to = maxf(to, float(rooms()[id]["u"]))
	var across := maxf(least, (to - from + air) / (free.y - free.x))
	var out := _world.street_pose((from + to) * 0.5 - ((free.x + free.y) * 0.5 - 0.5) * across, across)
	out.target.y = float(_look()["decision_up"]) * _world.look.metre  # low enough for the wet road
	return out
