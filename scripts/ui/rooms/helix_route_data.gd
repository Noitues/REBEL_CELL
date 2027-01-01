class_name HelixRouteData
extends WorldRouteData
## The run at their HQ (`SolaceHqGraph`) on THE GENOME CORE (docs/storyboards/transitions/H1b_the_climb.md): which node of the run stands behind which window
## of the two strands, the ways between them, and the camera's stands round the helix. The first room is behind the gate in the plinth, the last is the crown.
## Same rooms, links and rules as every route; a run with more rungs than the Core has room for leaves `error` set.

## Points of a way for each floor it climbs.
const STEPS := 6
## Floors from one bridge of the model to the next.
const STEP_FLOORS := 3

var core: GenomeCore
var rungs := 0
## The run is a street's (`paired`): no room behind the gate, up to four rooms a step. A step then has two floors of the Core, the lower and the upper window
## of each strand, and one of the model's bridges lies between every two steps.
var paired := false
var _last := 0  # the crown's step
var _row: Dictionary = {}  # node id -> how many rooms its step has


var _kinds: Dictionary = {}
var _turn := 0.0  # the floor whose front the last choice was seen from


## The climb of `graph` (`NetrunArtExport.run_graph_json`) in the city `world` shows. `kinds`: node id -> what a room looks like where the map alone does not
## say it (`HqLadderWords.kind_overrides`: a Ward rest).
static func of_ladder(world: World, graph: Dictionary, corp: String, kinds: Dictionary = {}) -> HelixRouteData:
	var d := HelixRouteData.new()
	d._kinds = kinds
	d.run_graph = JSON.parse_string(JSON.stringify(graph))
	d.site = CityViewModel.THEIRS
	d.corp_id = corp
	d._world = world
	d.core = world.core
	d._last = int(d.run_graph["layers"])
	d._count_rows()
	d.rungs = d._last - (1 if d.paired else 2)
	if d.rungs < 1 or d.rungs > int(helix()["steps"]) if d.paired else d.rungs < 1 or d.rungs * 2 + 1 > GenomeCore.MOST_ROOMS:
		d.error = "the Core has no room for %d rungs" % d.rungs
		return d
	d._place()
	return d


func _count_rows() -> void:
	var of_layer := {}
	for n: Dictionary in run_graph["nodes"]:
		of_layer[int(n["layer"])] = int(of_layer.get(int(n["layer"]), 0)) + 1
	for n: Dictionary in run_graph["nodes"]:
		_row[String(n["id"])] = of_layer[int(n["layer"])]
	paired = int(of_layer.get(1, 0)) > 1 or of_layer.values().max() > 2


## Where room `index` of a step with `count` rooms is: x the strand (0, 1), y 0 the lower or 1 the upper window. The first half is in the strand that stands
## left in the picture, from the foot up, the rest in the right one.
static func place_in_step(index: int, count: int) -> Vector2i:
	var first := ceili(count * 0.5)
	return Vector2i(1, index) if index < first else Vector2i(0, index - first)


## The floors that have a bridge of the run's.
func bridges() -> Array[int]:
	var out: Array[int] = []
	if not paired:
		for r in range(2, rungs + 1):
			out.append(floor_of(r))
		return out
	for i in range(1, int(helix()["steps"])):
		out.append(i * STEP_FLOORS)
	return out


## The floor of rung `r` (from 1): the first is just over the plinth, the others go evenly from the lowest bridge to the highest; with as many rungs as the
## model has steps from bridge to bridge, one bridge for every step.
func floor_of(r: int) -> int:
	var on: Dictionary = helix()
	if paired:
		return roundi(lerpf(0.0, int(on["steps"]) - 1, 0.0 if rungs <= 1 else float(r - 1) / (rungs - 1))) * STEP_FLOORS + 1
	if r <= 1:
		return int(on["first"])
	return roundi(lerpf(on["bridges"][0], on["bridges"][1], 0.0 if rungs <= 2 else float(r - 2) / (rungs - 2)))


## How high (metres above the ground) the run's step `layers` is, 1 = the gate; a fraction: between two.
func height_of(layers: float) -> float:
	var low := clampi(floori(layers), 0, _last)
	return lerpf(_high(low), _high(mini(low + 1, _last)), clampf(layers - low, 0.0, 1.0))


func _high(layer: int) -> float:
	if layer <= 0:
		return -float(helix()["bloom"]["full"])
	if layer == 1 and not paired:
		return 0.0
	return core.strand(GenomeCore.FLOORS if layer >= _last else floor_of(layer if paired else layer - 1), 0, GenomeCore.WINDOW_UP).y


static func helix() -> Dictionary:
	return _look()["helix"]


func _place() -> void:
	var rooms := {}
	for n: Dictionary in run_graph["nodes"]:
		var id := String(n["id"])
		node_ids.append(id)
		var layer := int(n["layer"])
		var kind := String(_kinds.get(id, n["type"]))
		var room := {"kind": kind if StreetRoomKit.is_kind(kind) else n["type"], "elite": n["elite"], "u": 0.0, "bay": "", "bld": "", "layer": layer, "lane": int(n["index"]), "foe": String(n.get("foe", "")), "tube": -1, "oval": false}
		if layer == 1 and not paired:
			room.merge(_gate())
		elif layer == _last:
			room.merge(_crown())
		elif paired:
			var at := place_in_step(int(n["index"]), _row[id])
			room["tube"] = at.x
			room["floor"] = floor_of(layer) + at.y
			room["oval"] = true
			room["window"] = core.window(room["floor"], room["tube"])
			room["half"] = GenomeCore.WINDOW * core.unit()
		else:
			room["tube"] = int(n["index"])
			room["floor"] = floor_of(layer - 1)
			room["oval"] = true
			room["window"] = core.window(room["floor"], room["tube"])
			room["half"] = GenomeCore.WINDOW * core.unit()
		var w: Transform3D = room["window"]
		var h: Vector2 = room["half"]
		room["corners"] = PackedVector3Array([_at(w * Vector3(-h.x, -h.y, 0)), _at(w * Vector3(h.x, -h.y, 0)), _at(w * Vector3(h.x, h.y, 0)), _at(w * Vector3(-h.x, h.y, 0))])
		# The hall as every route tells it (plan x, plan y, height; BU), at its floor's height: how deep it is, and which room is higher.
		var hall: Dictionary = StreetRouteConfigData.shipped().passages["common"]["hall"]
		var foot := float(room["floor"])
		var top := foot + float(hall["high"])
		var broad := float(hall["wide"])
		var deep := float(hall["deep"])
		room["front"] = [[0.0, 0.0, foot], [broad, 0.0, foot], [broad, 0.0, top], [0.0, 0.0, top]]
		room["back"] = [[0.0, deep, foot], [broad, deep, foot], [broad, deep, top], [0.0, deep, top]]
		rooms[id] = room
	var edges: Array = []
	for e: Dictionary in run_graph["edges"]:
		edges.append({"a": e["a"], "b": e["b"], "path": _way(rooms[e["a"]], rooms[e["b"]])})
	derive = {"rooms": rooms, "edges": edges}
	_tell_eyes()


## Every room of the strands knows from where it is chosen (`eye`, the World's; the first of the choices that lead to it), and which wall is seen through its
## window then (`left`): what it is known by stands there.
func _tell_eyes() -> void:
	for id: String in node_ids:
		var r: Dictionary = rooms()[id]
		if int(r["tube"]) < 0:
			continue
		var before: Array = derive["edges"].filter(func(e: Dictionary) -> bool: return e["b"] == id).map(func(e: Dictionary) -> String: return e["a"])
		IdSort.sort_ids(before)
		var ids: Array = node_ids.filter(func(o: String) -> bool: return rooms()[o]["layer"] == r["layer"])
		if not before.is_empty():
			ids = [before[0]] + derive["edges"].filter(func(e: Dictionary) -> bool: return e["a"] == before[0]).map(func(e: Dictionary) -> String: return e["b"])
		r["eye"] = EyePose.seeing(_stand(ids, 0.0)).eye
		var w: Transform3D = r["window"]
		r["left"] = w.basis.x.dot(r["eye"] - _at(w.origin)) > 0.0


func _gate() -> Dictionary:
	var g: Array = helix()["gate"]  # half as wide, as high as it is; metres
	var out := core.look.wide * core.look.plinth.x * 0.5
	return {"window": Transform3D(Basis.IDENTITY, Vector3(GenomeCore.SITE.x, float(g[1]) * 0.5, GenomeCore.SITE.y + out)), "half": Vector2(g[0], float(g[1]) * 0.5), "floor": 0}


func _crown() -> Dictionary:
	var c: Array = helix()["crown"]  # half as wide, half as high, how far before the axis; metres
	var out := core.front(GenomeCore.FLOORS)
	return {"window": Transform3D(Basis(Vector3.UP.cross(out), Vector3.UP, out), core.strand(GenomeCore.FLOORS, 0).lerp(core.strand(GenomeCore.FLOORS, 1), 0.5) + (Vector3.UP * float(c[1]) + out * float(c[2])) * GenomeCore.grown()),
		"half": Vector2(c[0], c[1]) * GenomeCore.grown(), "floor": GenomeCore.FLOORS}


## Whether `id` is the first room, behind the gate in the plinth.
func is_gate(id: String) -> bool:
	return not paired and int(rooms().get(id, {}).get("layer", 0)) == 1


## Whether `id` is the boss's room.
func is_crown(id: String) -> bool:
	return int(rooms().get(id, {}).get("layer", 0)) == _last


func _at(metres: Vector3) -> Vector3:
	return metres * _world.look.metre


## The way from room `a` to room `b`: over the bridge of `a`'s floor when `b` is in the other strand, then up that strand from window to window.
func _way(a: Dictionary, b: Dictionary) -> Array:
	var out: Array = [_point((a["window"] as Transform3D).origin)]
	if int(a["tube"]) >= 0 and int(b["tube"]) >= 0:
		var low := float(a["floor"])
		var high := float(b["floor"])
		if int(a["tube"]) != int(b["tube"]):
			if paired: # up its own strand to the bridge between the two steps
				var bridge := float(floor_of(int(b["layer"])) - 1)
				for i in range(1, roundi((bridge - low) * STEPS) + 1):
					out.append(_point(core.window(minf(low + float(i) / STEPS, bridge), int(a["tube"])).origin))
				low = bridge
			out.append(_point(core.window(low, int(b["tube"])).origin))
		var n := maxi(2, roundi((high - low) * STEPS))
		for i in range(1, n):
			out.append(_point(core.window(lerpf(low, high, float(i) / n), int(b["tube"])).origin))
	out.append(_point((b["window"] as Transform3D).origin))
	return out


func _point(metres: Vector3) -> Array:
	var p := _at(metres)
	return [p.x, p.y, p.z]


## The choice from `current`; the overview then stands on the same side of the Core, so that the camera goes straight back to it.
func decision_state(current: String, options: Array) -> Dictionary:
	var on := _floors([current] + options)
	var turn := lerpf(on.x, on.y, float(helix()["decision"]["round"]))
	if turn != _turn:
		_turn = turn
		_states.erase("ov")
	return super(current, options)


## The lowest and the highest floor of the rooms `ids`.
func _floors(ids: Array) -> Vector2:
	var out := Vector2(INF, -INF)
	for id: String in ids:
		if rooms().has(id):
			var f := float(rooms()[id]["floor"])
			out = Vector2(minf(out.x, f), maxf(out.y, f))
	return out if is_finite(out.x) else Vector2.ZERO


## The whole Core.
func overview_state() -> Dictionary:
	if not _states.has("ov"):
		var o: Dictionary = helix()["overview"]
		_states["ov"] = {"stand": _before(float(o["floor"]), float(o["wide"]), float(o["lens"]), float(o["up"]), _turn), "rec": {}}
	return _states["ov"]


## The stand before the rooms `ids`: before the gate where H1 (`HqApproach`) comes to rest, so that the run begins in its last picture; else the eye is before the front of the highest one's floor, so that both strands stand left and right.
func _stand(ids: Array, _least: float, _between: Vector2 = Vector2.ZERO, _air: float = 0.0) -> WorldPose:
	if ids.all(is_gate):
		return EyePose.seeing(HqPose.gate().world_pose(_world.look.metre))
	var on := _floors(ids)
	var low := on.x
	var high := on.y
	var d: Dictionary = helix()["decision"]
	return _before(lerpf(low, high, float(d["at"])) + GenomeCore.WINDOW_UP / GenomeCore.FLOOR, float(d["wide"]), float(d["lens"]), float(d["up"]), lerpf(low, high, float(d["round"])))


## Before `floor`, `wide` metres of the free part of the picture at the axis; `up`: the eye that share of its distance higher. `turn`: the floor whose front it
## stands before (none: the same).
func _before(floor: float, wide: float, lens: float, up: float, turn := -1.0) -> WorldPose:
	wide *= GenomeCore.grown()
	var out := core.front(turn if turn >= 0.0 else floor)
	var mid := core.strand(floor, 0).lerp(core.strand(floor, 1), 0.5)
	var across := wide / _free.size.x
	var far := across * 0.5 / tan(deg_to_rad(lens) * 0.5)
	var eye := mid + (out + Vector3.UP * up).normalized() * far
	var aim := mid + Vector3.UP.cross(out) * -(_free.get_center().x - 0.5) * across + Vector3.UP * (_free.get_center().y - 0.5) * across / _aspect
	return EyePose.at(_at(eye), aim - eye, lens, _reach(eye.y) * _world.look.metre)


## How far off what the eye looks at is said to be: the World builds the houses of the street for a near look, the lights of the city for a far one.
func _reach(high: float) -> float:
	var low: Array = helix()["low"]  # up to this height (m), so near
	return float(low[1]) if high <= float(low[0]) else float(helix()["reach"])


## That, leaning a little to `node`.
func hover_state(dec: Dictionary, node: String) -> Dictionary:
	var from := EyePose.seeing(dec["stand"])
	var to := (_at((rooms()[node]["window"] as Transform3D).origin) - from.eye).normalized()
	return {"stand": EyePose.at(from.eye, from.way.slerp(to, float(helix()["hover_lean"])), from.lens, from.reach), "rec": {}}
