class_name WorldStreetBuilder
extends StreetR2Builder
## the fronts of a run's street (`StreetR2Rules`, the plate's own rules) on the houses of the browser city that stand there. The rules see
## a straight street (`WorldStreetPlan`); every house's pieces then go to its true place. The houses themselves stay: a front is a skin on one.

const METRE := 0.1
const LAMP_GAP := 35.0
const CAR := "ground_car"
const CARS := 34
## Lamps and cars: dark steel.
const STREET_THINGS := Vector2(0.7, 0.75)
## So many signs are loud and stand so far apart (metres); the rest are small ones, nearer to each other.
const LOUD := 6
const LOUD_GAP := 62.0
const QUIET_GAP := 38.0
## How far a room's bay stands out of its front (BU): farther than any relief of the rules.
const ROOM_OUT := 0.62
const SIGN_OUT := 0.5
const KINDS: Array[String] = ["terminal", "router", "server_rack", "rest", "router", "workshop", "terminal", "mainframe"]

var street: WorldStreetPlan
var mats := WorldStreetMaterials.new()
var _holders: Dictionary = {}
var _hold: Node3D
var _bays: Dictionary = {}
var _recs: Array = []
var _todo: Array[Callable] = []
var _task := -1  # the thread the rules plan on
var _fonts: Dictionary = {}
var _frames: Dictionary = {}
var _props_of: WorldStreetProps
var _room_look: Dictionary = {}
var _room_lit: ShaderMaterial
## The run's rooms: id (r<step>_<lane>) -> its node.
var rooms: Dictionary = {}
## What the lamps, shops and signs throw on the walls.
var light := WorldStreetLight.new()


## Starts on the fronts of `p_street` with a run of `steps` steps; `work` builds them piece by piece, `raise` at once.
func begin(p_street: WorldStreetPlan, art_seed: int, steps: int) -> void:
	street = p_street
	_mats = mats
	_seed = art_seed
	_cfg = StreetR2RenderConfigData.shipped().duplicate(true)  # the shipped one is read-only
	_cfg.facade["seen_dot"] = -0.2  # a camera that goes past sees the sides too
	_cfg.facade["push"] = 0.0
	_cfg.facade["rim_w"] = 0.1
	_cfg.facade["trim_corner_w"] = 0.08
	root = Node3D.new()
	root.name = "Fronts"
	for m: String in StreetR2Geometry.MATS:
		_tris[m] = 0
		_faces[m] = 0
	for h: Dictionary in street.row + street.near_row:
		_recs.append(WorldStreetPlan.record(h))
		if float(h["side"]) > 0.0:
			var hold := Node3D.new()
			hold.name = h["uid"]
			hold.transform = h["place"]
			root.add_child(hold)
			_holders[h["uid"]] = hold
	_bays = street.rooms(steps, StreetR2OneCity.floor_bu(), 0.12)
	_fonts = StreetR2SignCanvas.load_fonts()
	_props_of = WorldStreetProps.new(_mats)
	var derive := _derive(_bays)
	StreetR2ConfigData.shipped()  # read here, not by the thread
	var measure := StreetR2SignCanvas.make_measure(_fonts)
	_task = WorkerThreadPool.add_task(func() -> void:
		plan = StreetR2Rules.plan_pass(_seed, derive, _recs, {}, {"spikes": []})
		specs = StreetR2Signs.make(plan, measure))
	for file in _kit_files():
		ResourceLoader.load_threaded_request(StreetR2Props.KIT_DIR + file + ".glb")


## Builds the next piece; true when there is none left. Ask `waits` first.
func work() -> bool:
	if _task >= 0:
		_planned()
	if _todo.is_empty():
		return true
	(_todo.pop_front() as Callable).call()
	return _todo.is_empty()


## Whether there is nothing to do yet: the rules still plan, or the street's furniture still loads.
func waits() -> bool:
	if _task >= 0:
		return not WorkerThreadPool.is_task_completed(_task)
	for file in _kit_files():
		if ResourceLoader.load_threaded_get_status(StreetR2Props.KIT_DIR + file + ".glb") == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return true
	return false


## The models of the street's furniture.
static func _kit_files() -> PackedStringArray:
	var props := StreetR2RenderConfigData.shipped().props
	var out := PackedStringArray([CAR, String(props["lamp"])])
	for file: String in (props["kits"] as Dictionary).values():
		if not file in out:
			out.append(file)
	return out


## Builds all that is left now.
func raise() -> void:
	while not work():
		pass


## Waits for the rules when this is thrown away before they are done.
func stop() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
	_todo.clear()


## The rules are done: what has to be built, one piece to a call.
func _planned() -> void:
	WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	var mid := [(street.from_u + street.to_u) * 0.5 / WorldStreetPlan.BU, 0.0]
	for r: Dictionary in _recs:
		if _holders.has(r["uid"]):
			_todo.append(func() -> void:
				_hold = _holders[r["uid"]]
				_facade(r, "", mid))
	for file in _kit_files():
		_todo.append(_props_of.mesh_of.bind(file))
	for s: Dictionary in _chosen():
		_todo.append(_sign.bind(s))
	_todo.append(_frames_up)
	_todo.append(_street_props)
	for id: String in _bays:
		_todo.append(_room.bind(id))
	for uid: String in _holders:
		_todo.append(func() -> void: _mirror(_holders[uid]))
	_todo.append(func() -> void: _mirror(root))
	_todo.append(func() -> void:
		_lamps_and_shops()
		mats.give(&"wall_light", light.texture())
		summary["tris"] = _tris)


func _derive(rooms: Dictionary) -> Dictionary:
	var a := [street.from_u / WorldStreetPlan.BU, 0.0]
	var c := [street.to_u / WorldStreetPlan.BU, 0.0]
	var cols: Array = []
	for q in street.columns:
		if not q["uid"] in cols:
			cols.append(q["uid"])
	var over := {"yaw": 90.0, "pitch": 6.0, "persp": {"loc": [(float(a[0]) + float(c[0])) * 0.5, -62.0, 12.0], "lens": 35.0, "sx": 0.0, "sy": 0.0}}
	var near := {"yaw": 90.0, "pitch": 6.0, "persp": {"loc": [street.site_u / WorldStreetPlan.BU + 6.0, -26.0, 7.0], "lens": 35.0, "sx": 0.0, "sy": 0.0}}
	return {"a": a, "c": c, "nrm": [0.0, 1.0], "side": 1, "column_uids": cols, "route_uids": cols.duplicate(), "rooms": rooms, "overview": over, "decision": near}


## What a house is built of (0 to 1: brick, concrete, dark steel, Solace's teal) and how light it is.
func _home(uid: String) -> Vector2:
	var r := StreetR2Rng.stream(_seed, "home", [uid])
	return Vector2(r.random(), 0.7 + 0.6 * r.random())


func _add_mesh(node_name: String, bucket: Dictionary, centre: Vector3, plain: bool = false) -> void:
	var was := root
	root = _hold
	super(node_name, bucket, centre, plain)
	root = was


## A sign that would hang before a room (the rules only keep those off that they know from the game's own derivation).
func _on_room(s: Dictionary) -> bool:
	for r: Dictionary in _bays.values():
		var q: Array = r["front"]
		if float(s["u0"]) < float(q[1][0]) and float(s["u1"]) > float(q[0][0]) and float(s["z0"]) < float(q[2][2]) and float(s["z1"]) > float(q[0][2]):
			return true
	return false


## The signs that hang: every shop's, and of the others only the loudest, far enough from each other that each one counts.
func _chosen() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var loud: Array[Dictionary] = []
	for s: Dictionary in plan["signs"]:
		if not _holders.has(String(s["key"])) or _on_room(s) or _cut(s):
			continue
		if s["kind"] == "shopfront":
			out.append(s)
		else:
			loud.append(s)
	var worth := func(s: Dictionary) -> float: return _size(s) + (1000.0 if _in_run(s) else 0.0)  # the loud ones hang where the run goes
	loud.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return worth.call(a) > worth.call(b) if worth.call(a) != worth.call(b) else String(a["id"]) < String(b["id"]))
	var at := PackedVector2Array()  # where one hangs, and how much room it takes
	for s in loud:
		var big := at.size() < LOUD
		var gap := (LOUD_GAP if big else QUIET_GAP) / WorldStreetPlan.BU
		var p := Vector2(float(s["u0"]) + float(s["u1"]), float(s["z0"]) + float(s["z1"])) * 0.5
		var free := true
		for q in at:
			free = free and absf(q.x - p.x) >= gap
		if free:
			at.append(p)
			out.append(s)
	summary["signs"] = out.size()
	return out


func _in_run(s: Dictionary) -> bool:
	var u := (float(s["u0"]) + float(s["u1"])) * 0.5 * WorldStreetPlan.BU
	return u > street.from_u and u < street.to_u


static func _size(s: Dictionary) -> float:
	return (float(s["u1"]) - float(s["u0"])) * (float(s["z1"]) - float(s["z0"]))


## A sign that reaches past its own house: the house next door would cut it.
func _cut(s: Dictionary) -> bool:
	for r: Dictionary in _recs:
		if r["uid"] == s["key"]:
			return float(s["u0"]) < float(r["x0"]) - 0.05 or float(s["u1"]) > float(r["x1"]) + 0.05
	return true


func _sign(s: Dictionary) -> void:
	var key := String(s["key"])
	StreetR2SignBoards.new(_holders[key], _mats, _fonts).add(s, specs[s["id"]], SIGN_OUT)
	var shop: bool = s["kind"] == "shopfront"
	if not shop:
		if not _frames.has(key):
			_frames[key] = StreetR2Geometry.new_bucket()
		StreetR2Geometry.add(_frames[key], "solid", StreetR2SignBoards.frame_faces(s, SIGN_OUT))
	var bu := WorldStreetPlan.BU
	var at := Vector2(float(s["u0"]) + float(s["u1"]), float(s["z0"]) + float(s["z1"])) * 0.5 * bu
	var half := Vector2(float(s["u1"]) - float(s["u0"]), float(s["z1"]) - float(s["z0"])) * 0.5 * bu
	var tint := _color_of(s)
	light.pool(at, half + (Vector2(9, 8) if shop else Vector2(24, 26)), tint, 0.4 if shop else 1.0)


## The colour a sign throws: the strongest of those it is drawn in.
func _color_of(s: Dictionary) -> Color:
	var best := Color(1.0, 0.72, 0.42)
	var most := -1.0
	for op: Dictionary in specs[s["id"]].get("ops", []):
		for key: String in ["fill", "outline", "top"]:
			var v: Variant = op.get(key)
			if v is Array and (v as Array).size() >= 3:
				var c := Color(float(v[0]), float(v[1]), float(v[2])) / 255.0
				if c.s * c.v > most:
					most = c.s * c.v
					best = c
	return best


func _frames_up() -> void:
	for key: String in _frames:
		_hold = _holders[key]
		_add_mesh("frames", _frames[key], Vector3.ZERO)


func _street_props() -> void:
	for p: Dictionary in plan["props"]:
		if _holders.has(p["key"]):
			_props_of.place = (_holders[p["key"]] as Node3D).transform
			_props_of.add_facade_prop(p, 0.0)
	var bu := WorldStreetPlan.BU
	var s := bu * METRE
	var e := street.along
	_props_of.place = Transform3D(Basis(Vector3(e.x, 0, e.y) * s, Vector3(0, s, 0), Vector3(-e.y, 0, e.x) * s), Vector3(street.at.x, 0, street.at.y) * METRE)
	for u in _lamp_places():
		_props_of.add_lamp({"pos": [u / bu, 8.6 / bu, 0.0], "col": _lamp_color(u)}, 0, 0.0, 2.3)
	for i in CARS:  # parked along both kerbs and out in the foreground, where the near houses stood
		var luck := WorldStreetPlan.luck(i)
		var u := lerpf(street.from_u - 60.0, street.to_u + 60.0, (i + 0.8 * luck) / CARS)
		var v: float = [5.6, -12.0, -31.0, -58.0][i % 4] + (0.0 if i % 4 < 1 else 7.0 * WorldStreetPlan.luck(i + 90))
		var turned := Basis(Vector3.UP, PI * 0.5 if luck < 0.5 else -PI * 0.5)
		_props_of.add(CAR, Transform3D(turned, Vector3(u / bu, 0.0, -v / bu)), Color(1, 1, 1, 0))
	_props_of.flush(root)


func _lamp_places() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var u := ceilf(street.from_u * 1.6 / LAMP_GAP) * LAMP_GAP
	while u < street.to_u * 1.3:
		out.append(u)
		u += LAMP_GAP
	return out


static func _lamp_color(u: float) -> Array:
	return [1.0, 0.78, 0.5] if roundi(u / LAMP_GAP) % 3 != 0 else [0.6, 0.9, 1.0]


## The lamps' pools at the foot of the walls.
func _lamps_and_shops() -> void:
	for u in _lamp_places():
		var c := _lamp_color(u)
		light.pool(Vector2(u, 7.0), Vector2(15, 17), Color(c[0], c[1], c[2]), 0.42)


## The run's rooms as lit bays before the fronts. (What a room is from inside, and the way in, is the group "rooms"'.)
## The rules leave a plain house its own wall; here the skin has to bring one.
func _concrete_windows(accs: Dictionary, a: Array, c: Array, flen: float, z0: float, h: float, nx: float, ny: float, rk: StreetR2Rng, rh: Variant, fl: float) -> void:
	var tone := 0.3 + 0.2 * rk.random()
	(accs["conc"] as StreetR2Faces).face([[a[0], a[1], z0], [c[0], c[1], z0], [c[0], c[1], z0 + h], [a[0], a[1], z0 + h]], [tone, tone * 0.95, tone * 1.1], 0)
	super(accs, a, c, flen, z0, h, nx, ny, rk, rh, fl)


func _room(id: String) -> void:
	if _room_look.is_empty():
		_room_look = StreetRouteConfigData.shipped().rooms.duplicate(true)
		_room_look["frame_bu"] = 0.07
		_room_look["frame_gain"] = 0.75
		_room_lit = mats.room()
	var r: Dictionary = _bays[id]
	var q := {"front": [], "back": []}
	for p: Array in r["front"]:
		(q["front"] as Array).append([p[0], float(p[1]) - ROOM_OUT, p[2]])
		(q["back"] as Array).append([p[0], float(p[1]) - 0.02, p[2]])
	var kind := KINDS[int(r["column"]) % KINDS.size()]
	var c: Array = _room_look["colors"][kind]
	var node := MeshInstance3D.new()
	node.name = "room_" + id
	node.mesh = StreetRoomKit.build_mesh(q, kind, false, Color(c[0], c[1], c[2]), _room_look)
	node.material_override = _room_lit
	(_holders[r["bld_uid"]] as Node3D).add_child(node)
	rooms[id] = node


## Bay `id` before anything of it is built: {front, back (the rules' corners, the bay standing out of its front), place, house, u: metres past the site};
## empty when the street has no such bay.
func bay(id: String) -> Dictionary:
	if not _bays.has(id):
		return {}
	var r: Dictionary = _bays[id]
	var front: Array = (r["front"] as Array).map(func(p: Array) -> Array: return [p[0], float(p[1]) - ROOM_OUT, p[2]])
	return {"front": front, "back": (r["front"] as Array).map(func(p: Array) -> Array: return [p[0], float(p[1]) - 0.02, p[2]]),
		"place": (_holders[r["bld_uid"]] as Node3D).transform, "house": r["bld_uid"], "u": (float(front[0][0]) + float(front[1][0])) * 0.5 * WorldStreetPlan.BU}


## Room `id` is ours by `share`: it stands in our lime.
func make_ours(id: String, share: float) -> void:
	if rooms.has(id):
		(rooms[id] as MeshInstance3D).set_instance_shader_parameter(&"ours", share)


## How strongly room `id` shines: 0 as one of many, 1 chosen.
func choose(id: String, share: float) -> void:
	if rooms.has(id):
		(rooms[id] as MeshInstance3D).set_instance_shader_parameter(&"chosen", share)


## What stands on `hold` a second time under the ground, for the wet street.
func _mirror(hold: Node3D) -> void:
	for n: Node in hold.get_children():
		if not n is GeometryInstance3D:
			continue
		var twin := n.duplicate() as GeometryInstance3D
		twin.name = "Wet_" + n.name
		twin.custom_aabb = AABB(Vector3(-500, -60, -500), Vector3(1000, 120, 1000))
		hold.add_child(twin)
		twin.set_instance_shader_parameter(&"mirror", 1.0)
		var home := _home(hold.name) if hold != root else STREET_THINGS
		for g: GeometryInstance3D in [n, twin]:
			g.set_instance_shader_parameter(&"home", home)
