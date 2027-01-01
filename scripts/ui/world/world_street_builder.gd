class_name WorldStreetBuilder
extends StreetR2Builder
## the fronts of a run's street (`StreetR2Rules`, the plate's own rules) on the houses of the browser city that stand there. The rules see
## a straight street (`WorldStreetPlan`); every house's pieces then go to its true place. The houses themselves stay: a front is a skin on one.

const METRE := 0.1
const LAMP_GAP := 35.0
## As `WS_LANES` in world_street.gdshaderinc.
const LANES := 5
const CAR := preload("res://assets/raid/props/car.glb")
const CAR_SHADER := preload("res://shaders/world/world_car.gdshader")
## Lamps and cars: dark steel.
const STREET_THINGS := Vector2(0.7, 0.75)
## So many signs are loud and stand so far apart (metres); the rest are small ones, nearer to each other.
const LOUD := 9
const LOUD_GAP := 46.0
const QUIET_GAP := 22.0
## How far a room's bay stands out of its front (BU): farther than any relief of the rules.
const ROOM_OUT := 0.74
## Where its lit back wall is, as far out: before the panels of any front, which would hide it.
const ROOM_BACK := WorldStreetWindows.OUT
const SIGN_OUT := 0.5
## As `WS_ROOMS` in world_street.gdshaderinc.
const ROOM_LIGHTS := 4
## Kept free of the house's own boards beside a room's window, for the sticker that names it: to its left and right, in widths of the window.
const ROOM_FREE := Vector2(0.95, 0.30)
## A lit tile of the rules is a loose one between these lengths (BU): thinner is a tube, longer a lit storey.
const LOOSE := Vector2(0.14, 2.4)
const WINDOW := preload("res://shaders/world/world_window.gdshader")
const STEAM := preload("res://shaders/world/world_steam.gdshader")
const KINDS: Array[String] = ["terminal", "router", "server_rack", "rest", "router", "workshop", "terminal", "mainframe"]

var street: WorldStreetPlan
var mats := WorldStreetMaterials.new()
var boards: Array[Array] = []  # those that hang over the road: [its node, its corners there]
var _look: WorldLookData
var _kinds := {}  # what stands in each room, from outside
var _loads := PackedStringArray()  # models asked for and not collected yet
var _models: Array[Resource] = []  # held, or each piece would load its model again
var _holders: Dictionary = {}
var _hold: Node3D
var _bays: Dictionary = {}
var _recs: Array = []
var _todo: Array[Callable] = []
var _task := -1  # the thread the rules plan on
## What that thread writes with. Held here until it has been waited for: let go last by the pool, under the pool's lock, a font asks for the lock of all
## text, and whoever holds that may be waiting for the pool. Then the game stands still for good.
var _lent := []
var _fonts: Dictionary = {}
var _frames: Dictionary = {}
var _props_of: WorldStreetProps
var _room_look: Dictionary = {}
var _room_lit: ShaderMaterial
var _window_lit: ShaderMaterial
var _over := 0.0
var _back := 0.0
var _small := {}  # boards that throw a small light: the run's rooms shine more
## The run's rooms: id (r<step>_<lane>) -> its node.
var rooms: Dictionary = {}
## The boards that hang: {id, uid (its house), words, u and up (metres along the street and above it), wide, high, node}.
var signs: Array[Dictionary] = []
## What the lamps, shops and signs throw on the walls.
var light := WorldStreetLight.new()
## That as a picture, once all stands.
var thrown: Texture2D
var _others: Array[ShaderMaterial] = []  # `also`
var _offered: Array[String] = []
var _room_keys: Dictionary[String, Color] = {}
var _thrown_at := PackedVector4Array()
var _mirrors: Array[GeometryInstance3D] = []  # what the wet ground shows of the street
var _mirrors_on := true
var _cars_on := true


## Starts on the fronts of `p_street` with a run of `look.run_steps` steps; `work` builds them piece by piece, `raise` at once.
func begin(p_street: WorldStreetPlan, art_seed: int, look: WorldLookData, kinds: Dictionary = {}) -> void:
	street = p_street
	_kinds = kinds
	_look = look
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
	_bays = street.rooms(look.run_steps, StreetR2OneCity.floor_bu(), 0.12, WorldStreetPlan.needs(_kinds))
	if not _kinds.is_empty():  # where the run has no room the front stays whole
		for id: String in _bays.keys():
			if not _kinds.has(id):
				_bays.erase(id)
	_fonts = StreetR2SignCanvas.load_fonts()
	_props_of = WorldStreetProps.new(_mats)
	var derive := _derive(_bays)
	StreetR2ConfigData.shipped()  # read here, not by the thread
	# Fonts of the thread's own: a Font keeps the lines it has measured, and the screen measures with the shared ones at the same moment.
	var own := {}
	for f: String in _fonts:
		own[f] = ResourceLoader.load((_fonts[f] as Font).resource_path, "", ResourceLoader.CACHE_MODE_IGNORE)  # a duplicate would share their glyphs' picture
	var measure := StreetR2SignCanvas.make_measure(own)
	_lent = [own, measure]
	var uids := _holders.keys()
	var keep := {}  # what of each front the rooms take
	for r: Dictionary in _bays.values():
		var q: Array = r["front"]
		if not keep.has(r["bld_uid"]):
			keep[r["bld_uid"]] = []
		(keep[r["bld_uid"]] as Array).append(Rect2(q[0][0], q[0][2], float(q[1][0]) - float(q[0][0]), float(q[2][2]) - float(q[0][2])).abs().grow(0.25))
	var plans := func(_i: int) -> void:
		plan = StreetR2Rules.plan_pass(_seed, derive, _recs, {}, {"spikes": []})
		WorldStreetSigns.add_missing(plan, _recs, uids, _seed, keep)
		WorldStreetSigns.add_hanging(plan, _recs, uids, _seed, keep)
		specs = StreetR2Signs.make(plan, measure)
	_task = WorkerThreadPool.add_task(func() -> void: FirstRun.run(&"street plan", plans, 0))
	for file in _kit_files():
		var path := StreetR2Props.KIT_DIR + file + ".glb"
		if not CityMeshes.on_threads():
			_models.append(load(path))
		elif ResourceLoader.load_threaded_request(path) == OK:
			_loads.append(path)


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
	if _task >= 0 and not WorkerThreadPool.is_task_completed(_task):
		return true
	return Array(_loads).any(_loading)


static func _loading(path: String) -> bool:
	return ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS


## The models of the street's furniture.
static func _kit_files() -> PackedStringArray:
	var props := StreetR2RenderConfigData.shipped().props
	var out := PackedStringArray([String(props["lamp"])])
	for file: String in (props["kits"] as Dictionary).values():
		if not file in out:
			out.append(file)
	return out


## Builds all that is left now.
func raise() -> void:
	while waits():  # asked for before it is there, a model stops the main thread, which its own load may need
		OS.delay_msec(1)
	while not work():
		pass


## Waits for the rules when this is thrown away before they are done.
func stop() -> void:
	_end_plan()
	_collect()
	_models.clear()
	_todo.clear()


## Takes over the models that were loaded on the side; one that nobody collects is never let go. Never waits for one: what still loads (this was thrown
## away early) is collected by a later street, or when the game quits.
func _collect() -> void:
	_loads.append_array(_late)
	_late.clear()
	for path in _loads:
		if _loading(path):
			_late.append(path)
		else:
			_models.append(ResourceLoader.load_threaded_get(path))
	_loads.clear()
	if _late.is_empty():
		return
	var root_window := (Engine.get_main_loop() as SceneTree).root
	if root_window == null or not root_window.is_inside_tree():  # thrown away by the quit itself
		take_late()
	elif not root_window.tree_exiting.is_connected(take_late):
		root_window.tree_exiting.connect(take_late, CONNECT_ONE_SHOT)


## The game quits: takes what no later street has taken, or it leaks. Asked in turns, never taken before it is there.
static func take_late() -> void:
	for path in _late:
		while _loading(path):
			OS.delay_msec(1)
		ResourceLoader.load_threaded_get(path)
	_late.clear()


## Models that still loaded when their street was thrown away.
static var _late := PackedStringArray()


func _end_plan() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	_lent.clear()


## The rules are done: what has to be built, one piece to a call.
func _planned() -> void:
	_end_plan()
	_collect()
	var mid := [(street.from_u + street.to_u) * 0.5 / WorldStreetPlan.BU, 0.0]
	for r: Dictionary in _recs:
		if _holders.has(r["uid"]):
			_todo.append(func() -> void:
				_hold = _holders[r["uid"]]
				_facade(r, "", mid))
	for file in _kit_files():
		_todo.append(_props_of.mesh_of.bind(file))
	var flat := _chosen()
	for s: Dictionary in flat:
		_todo.append(_sign.bind(s))
	for s: Dictionary in WorldStreetSigns.hanging_free(plan, flat + _kept_free(), _look.hang_gap / WorldStreetPlan.BU, Vector2(1.0, 4.0) * StreetR2OneCity.floor_bu()):
		_todo.append(_hang.bind(s))
	_todo.append(_frames_up)
	for r: Dictionary in _recs:
		if _holders.has(r["uid"]):
			_todo.append(_windows.bind(r))
	_todo.append(_street_props)
	_todo.append(_steam)
	_todo.append(_cars)
	for id: String in _bays:
		_todo.append(_room.bind(id))
	for uid: String in _holders:
		_todo.append(func() -> void: _mirror(_holders[uid]))
	_todo.append(func() -> void: _mirror(root))
	_todo.append(func() -> void:
		_lamps_and_shops()
		thrown = light.texture()
		mats.give(&"wall_light", thrown)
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
	if node_name.begins_with("bld_"):
		for mat: String in ["neon", "win"]:
			bucket[mat] = (bucket[mat] as Array).filter(func(f: Dictionary) -> bool: return not _loose_pane(f["pts"]))
	var was := root
	root = _hold
	super(node_name, bucket, centre, plain)
	root = was


## One of the lit tiles the rules strew over a front; this street has its windows in rows (`WorldStreetWindows`).
static func _loose_pane(pts: Array) -> bool:
	var a := StreetR2Geometry.world(pts[0])
	var sides := Vector2(a.distance_to(StreetR2Geometry.world(pts[1])), a.distance_to(StreetR2Geometry.world(pts[-1])))
	return minf(sides.x, sides.y) > LOOSE.x and maxf(sides.x, sides.y) < LOOSE.y


## The places beside the rooms' windows where no board of a house hangs, as signs for `WorldStreetSigns.hanging_free`.
func _kept_free() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for r: Dictionary in _bays.values():
		var q: Array = r["front"]
		var wide := float(q[1][0]) - float(q[0][0])
		out.append({"kind": "room", "u0": float(q[0][0]) - wide * ROOM_FREE.x, "u1": float(q[1][0]) + wide * ROOM_FREE.y, "z0": q[0][2], "z1": q[2][2]})
	return out


## A sign that would hang before a room (the rules only keep those off that they know from the game's own derivation).
func _on_room(s: Dictionary) -> bool:
	for r: Dictionary in _bays.values():
		var q: Array = r["front"]
		if float(s["u0"]) < float(q[1][0]) and float(s["u1"]) > float(q[0][0]) and float(s["z0"]) < float(q[2][2]) and float(s["z1"]) > float(q[0][2]):
			return true
	return false


## A sign where the sticker of a room lies: the house gives it up.
func _beside_room(s: Dictionary) -> bool:
	return s["kind"] != "shopfront" and _kept_free().any(func(r: Dictionary) -> bool: return WorldStreetSigns.touch(r, s))


## The signs that hang: every shop's, and of the others only the loudest, far enough from each other that each one counts.
func _chosen() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var loud: Array[Dictionary] = []
	var gave := {}  # houses that gave one up for a room
	for s: Dictionary in plan["signs"]:
		if s["kind"] == WorldStreetSigns.HANGS or not _holders.has(String(s["key"])) or _on_room(s) or _cut(s):
			continue
		if _beside_room(s):
			gave[s["key"]] = true
			continue
		if s["kind"] == "shopfront":
			out.append(s)
		else:
			loud.append(s)
	var worth := func(s: Dictionary) -> float: return _size(s) + (1000.0 if _in_run(s) else 0.0)  # the loud ones hang where the run goes
	loud.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return worth.call(a) > worth.call(b) if worth.call(a) != worth.call(b) else String(a["id"]) < String(b["id"]))
	var has := {}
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
			has[s["key"]] = true
	for s in loud:  # a house nobody has given one gets the greatest that fits
		if not has.has(s["key"]):
			has[s["key"]] = true
			_small[s["id"]] = true
			out.append(s)
	summary["bare"] = _holders.keys().filter(func(uid: String) -> bool: return not has.has(uid) and not gave.has(uid)).size()
	summary["signs"] = out.size()
	return out


func _in_run(s: Dictionary) -> bool:
	var u := (float(s["u0"]) + float(s["u1"])) * 0.5 * WorldStreetPlan.BU
	return u > street.from_u and u < street.to_u


static func half_of(s: Dictionary) -> float:
	return (float(s["u1"]) - float(s["u0"])) * 0.5 * WorldStreetPlan.BU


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
	var hold: Node3D = _holders[key]
	var shop: bool = s["kind"] == "shopfront"
	if not shop:
		if not _frames.has(key):
			_frames[key] = StreetR2Geometry.new_bucket()
		StreetR2Geometry.add(_frames[key], "solid", StreetR2SignBoards.frame_faces(s, SIGN_OUT))
	var bu := WorldStreetPlan.BU
	var at := Vector2(float(s["u0"]) + float(s["u1"]), float(s["z0"]) + float(s["z1"])) * 0.5 * bu
	var half := Vector2(float(s["u1"]) - float(s["u0"]), float(s["z1"]) - float(s["z0"])) * 0.5 * bu
	var tex: Dictionary = s["tex"]
	signs.append({"id": String(s["id"]), "uid": key, "words": " ".join([tex.get("word", ""), tex.get("sub", ""), tex.get("ad", "")]).to_upper(), "u": at.x, "up": at.y,
		"wide": half.x * 2.0, "high": half.y * 2.0, "shop": shop, "node": hold.get_node("sign_" + String(s["id"]))})
	var tint := _color_of(s)
	var told := _toned(tint, s, signs[-1]["words"])
	((signs[-1]["node"] as MeshInstance3D).mesh.surface_get_material(0) as ShaderMaterial).set_shader_parameter(&"tone", Color(told, 0.0 if told == tint else 1.0))
	tint = told
	var small := _small.has(s["id"])
	light.pool(at, half + (Vector2(9, 8) if shop or small else Vector2(24, 26)), tint, 0.4 if shop else (0.6 if small else 1.0))


## A board on two arms over the pavement, turned a little to those who come along the street. It keeps its own colour.
func _hang(s: Dictionary) -> void:
	var hold: Node3D = _holders[s["key"]]
	StreetR2SignBoards.new(hold, _mats, _fonts).add(s, specs[s["id"]], 0.0)
	var board := hold.get_node("sign_" + String(s["id"])) as MeshInstance3D
	(board.mesh.surface_get_material(0) as ShaderMaterial).set_shader_parameter(&"tone", Color(_color_of(s), 0.0))
	var bu := WorldStreetPlan.BU
	var luck := StreetR2Rng.stream(_seed, "hang", [s["id"]])
	var turn := deg_to_rad(luck.uniform(_look.hang_turn.x, _look.hang_turn.y)) * (-1.0 if float(s["u0"]) > street.site_u / bu + _look.street_across / bu else 1.0)
	var mid := Vector2(float(s["u0"]) + float(s["u1"]), float(s["z0"]) + float(s["z1"])) * 0.5
	var half := Vector2(float(s["u1"]) - float(s["u0"]), float(s["z1"]) - float(s["z0"])) * 0.5
	var y := float(s["d"])
	var body := StreetR2Geometry.new_bucket()
	StreetR2Geometry.add(body, "solid", StreetR2Geometry.prim_faces(["box", mid.x - half.x, y + 0.02, mid.y - half.y, mid.x + half.x, y + 0.3, mid.y + half.y, WorldStreetWindows.BOX], 4))
	StreetR2Geometry.add(body, "solid", StreetR2SignBoards.frame_faces(s, 0.0))
	_hold = hold
	_add_mesh("hang_" + String(s["id"]), body, Vector3.ZERO)
	var out := _look.hang_out / bu
	var pivot := StreetR2Geometry.world([mid.x, y, mid.y])
	var there := Transform3D(Basis(Vector3.UP, turn), pivot + Vector3(0, 0, out)) * Transform3D(Basis.IDENTITY, -pivot)
	board.transform = there
	(hold.get_child(-1) as Node3D).transform = there
	var arms := StreetR2Geometry.new_bucket()
	for up: float in [mid.y - half.y * 0.6, mid.y + half.y * 0.6]:
		StreetR2Geometry.add(arms, "solid", StreetR2Geometry.beam_faces([mid.x, y + 0.6, up], [mid.x, y - out + 0.15, up], 0.1, WorldStreetWindows.IRON))
	_add_mesh("arms_" + String(s["id"]), arms, Vector3.ZERO)
	var corners := PackedVector3Array()
	for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		corners.append(StreetR2Geometry.world([mid.x + half.x * c.x, y, mid.y + half.y * c.y]))
	boards.append([board, corners])
	summary["hanging"] = int(summary.get("hanging", 0)) + 1
	light.pool(mid * bu, half * bu + Vector2(20, 18), _color_of(s), _look.hang_throw)


## The corners of every board that hangs out over the road, in the world.
func boards_at() -> Array[PackedVector3Array]:
	var out: Array[PackedVector3Array] = []
	for b: Array in boards:
		out.append((b[0] as Node3D).global_transform * (b[1] as PackedVector3Array))
	return out


## The corners of every lit sign on a wall, in the world (the shops' own fronts are none).
func signs_at() -> Array[PackedVector3Array]:
	var out: Array[PackedVector3Array] = []
	for s in signs:
		var node := s["node"] as MeshInstance3D
		if node == null or not node.is_inside_tree() or bool(s["shop"]):
			continue
		var box := node.get_aabb()
		var z := box.get_center().z
		out.append(node.global_transform * PackedVector3Array([Vector3(box.position.x, box.position.y, z), Vector3(box.end.x, box.position.y, z), Vector3(box.end.x, box.end.y, z), Vector3(box.position.x, box.end.y, z)]))
	return out


## The colour a sign throws: the strongest of those it is drawn in.
func _color_of(s: Dictionary) -> Color:
	var best := _look.plain_sign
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


## The colour a sign gets in this street: the corporation's boards are its own green; pink and violet stay on few houses, or all walls are violet.
func _toned(own: Color, s: Dictionary, words: String) -> Color:
	if _look.corp_word in words:
		return _look.corp_sign
	if own.h < 0.68 or own.h > 0.97 or own.s < 0.25:
		return own
	var luck := StreetR2Rng.stream(_seed, "tone", [s["key"]]).random()
	return own if luck < _look.pink_share else (_look.plain_sign if luck < 0.5 + _look.pink_share * 0.5 else _look.corp_sign)


## The ordinary windows stand back (`share` 0 to 1) behind the run's rooms.
func windows_back(share: float) -> void:
	_back = share
	_dim()


## The whole run is in the picture by `share`: every window and shop of the street that is none of its rooms loses more of its light.
func stand_over(share: float) -> void:
	_over = share
	_dim()


## How far it is.
func over() -> float:
	return _over


func _dim() -> void:
	var told: Dictionary = StreetRouteConfigData.shipped().world
	if _window_lit != null:
		_window_lit.set_shader_parameter(&"stand_back", (_look.window_back * _back).lerp(Vector2(told["overview_back"][0], told["overview_back"][1]), _over))
	mats.give(&"shops_back", float(told["overview_shops"]) * _over)
	var aside := lerpf(float(told["aside"][0]) * _back, float(told["aside"][1]), _over)
	mats.give(&"street_aside", aside)
	for m in _others:
		m.set_shader_parameter(&"street_aside", aside)
	_throw()


## How far they stand back.
func back() -> float:
	return _back


## What is no part of the fronts and stands in their light too: the wet ground, the shutters.
func also(m: ShaderMaterial) -> void:
	_others.append(m)
	_thrown_at.clear()
	_dim()


## The rooms (their bays) one can go to now: they throw their light on their houses and on the ground.
func offer(ids: Array[String]) -> void:
	_offered = ids.duplicate()
	IdSort.sort_ids(_offered)
	_throw()


func offered() -> Array[String]:
	return _offered


func _throw() -> void:
	var told: Array = StreetRouteConfigData.shipped().world["room_light"]  # how strong on the street; how much of it is left while the whole run is seen
	var ids := _offered.filter(func(id: String) -> bool: return _room_keys.has(id))
	var at := PackedVector4Array()
	var colours := PackedVector4Array()
	for i in ROOM_LIGHTS:
		if i >= ids.size():
			at.append(Vector4.ZERO)
			colours.append(Vector4.ZERO)
			continue
		var q: Array = _bays[ids[i]]["front"]
		var bu := WorldStreetPlan.BU
		var wide := absf(float(q[1][0]) - float(q[0][0])) * bu
		var c: Color = _room_keys[ids[i]]
		at.append(Vector4((float(q[0][0]) + float(q[1][0])) * 0.5 * bu, (float(q[0][2]) + float(q[2][2])) * 0.5 * bu, wide * 0.5, lerpf(told[0], float(told[1]), _over)))
		colours.append(Vector4(c.r, c.g, c.b, 1.0))
	if at == _thrown_at:
		return
	_thrown_at = at
	mats.give(&"room_light", at)
	mats.give(&"room_color", colours)
	for m in _others:
		m.set_shader_parameter(&"room_light", at)
		m.set_shader_parameter(&"room_color", colours)


## The windows of house `r` in their rows, their light on the wall round them, and the stairs outside.
func _windows(r: Dictionary) -> void:
	var keep: Array[Rect2] = []
	for id: String in _bays:
		if _bays[id]["bld_uid"] == r["uid"]:
			var q: Array = _bays[id]["front"]
			keep.append(Rect2(float(q[0][0]), float(q[0][2]), float(q[1][0]) - float(q[0][0]), float(q[2][2]) - float(q[0][2])).grow(0.12))
	var bu := WorldStreetPlan.BU
	for s in signs:
		if s["uid"] == r["uid"]:
			var half := Vector2(s["wide"], s["high"]) * 0.5
			keep.append(Rect2((Vector2(s["u"], s["up"]) - half) / bu, half * 2.0 / bu).grow(0.15))
	var floor_bu := StreetR2OneCity.floor_bu()
	var windows := WorldStreetWindows.of(r, _seed, floor_bu, _look, keep)
	var mesh := windows.mesh()
	if mesh == null:
		return
	if _window_lit == null:
		_window_lit = mats.other(WINDOW)
		_dim()
	var node := MeshInstance3D.new()
	node.name = "windows"
	node.mesh = mesh
	node.material_override = _window_lit
	_hold = _holders[r["uid"]]
	_hold.add_child(node)
	for w in windows.list:
		var c: Color = w["light"]
		if c.a > 0.0:
			light.pool((w["rect"] as Rect2).get_center() * bu, Vector2.ONE * _look.window_reach, c, _look.window_throw)
	var iron := StreetR2Geometry.new_bucket()
	StreetR2Geometry.add(iron, "solid", windows.iron(floor_bu))
	_add_mesh("iron", iron, Vector3.ZERO)


func _frames_up() -> void:
	for key: String in _frames:
		_hold = _holders[key]
		_add_mesh("frames", _frames[key], Vector3.ZERO)


func _street_props() -> void:
	for p: Dictionary in plan["props"]:
		if _holders.has(p["key"]) and p["kind"] != "lit_room":  # its windows are in rows
			_props_of.place = (_holders[p["key"]] as Node3D).transform
			_props_of.add_facade_prop(p, 0.0)
	var bu := WorldStreetPlan.BU
	var s := bu * METRE
	var e := street.along
	_props_of.place = Transform3D(Basis(Vector3(e.x, 0, e.y) * s, Vector3(0, s, 0), Vector3(-e.y, 0, e.x) * s), Vector3(street.at.x, 0, street.at.y) * METRE)
	for u in _lamp_places():
		_props_of.add_lamp({"pos": [u / bu, 8.6 / bu, 0.0], "col": _lamp_color(u)}, 0, 0.0, 2.3)
	_props_of.flush(root)


## Many of one thing on the ground: `list` of [place (metres of the city), turn (Basis in world units), luck].
func _many(node_name: String, mesh: Mesh, shader: Shader, list: Array[Array]) -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = mesh
	GlLight.fill(many, list.size())
	for i in list.size():
		var p: Vector2 = list[i][0]
		many.set_instance_transform(i, Transform3D(list[i][1], Vector3(p.x, 0.0, p.y) * METRE))
		many.set_instance_custom_data(i, list[i][2] if list[i][2] is Color else Color(list[i][2], 0, 0, 0))
	var node := MultiMeshInstance3D.new()
	node.name = node_name
	node.multimesh = many
	node.material_override = mats.other(shader)
	root.add_child(node)


## Cars: a few stand along the kerb and out in the foreground, the others drive.
func _cars() -> void:
	var model := CAR.instantiate()
	var body: Mesh = (model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	model.free()
	var e := Vector3(street.along.x, 0, street.along.y)
	var list: Array[Array] = []
	var u := street.from_u - 60.0
	while u < street.to_u + 60.0:
		var i := list.size()
		var luck := WorldStreetPlan.luck(i)
		var long := _look.car_long * METRE
		var turn := Basis(Vector3.UP.cross(e), Vector3.UP, e) if luck < 0.5 else Basis(-Vector3.UP.cross(e), Vector3.UP, -e)
		list.append([street.point(u, [7.4, -26.0, 7.4][i % 3]), turn * Basis.from_scale(Vector3.ONE * long), WorldStreetPlan.luck(i + 5)])
		u += _look.car_gap * (0.7 + 0.6 * luck)
	for lane in LANES:  # those that drive: all at u = 0, the shader knows the way (`ws_lane`)
		var ahead := e if lane < 2 else -e
		for i in _look.lane_cars:
			list.append([street.point(0.0, _lane_at(lane)), Basis(Vector3.UP.cross(ahead), Vector3.UP, ahead) * Basis.from_scale(Vector3.ONE * _look.car_long * METRE),
				Color(WorldStreetPlan.luck(i + lane * 3), lane + 1.0, i, _look.lane_cars)])
	_many("Cars", body, CAR_SHADER, list)
	mats.all[-1].set_shader_parameter(&"car_long", _look.car_long)
	(root.get_node(^"Cars") as GeometryInstance3D).custom_aabb = AABB(Vector3(-500, -60, -500), Vector3(1000, 120, 1000))  # they drive out of what it knows of


## Lane `i`, metres from the middle of the road (`ws_lane`).
static func _lane_at(i: int) -> float:
	return 2.6 - i * 4.4 - (1.4 if i > 1 else 0.0)


## Steam from the ground before the fronts and out in the foreground.
func _steam() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	quad.center_offset = Vector3(0, 0.5, 0)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = quad
	GlLight.fill(many, _look.steam_columns)
	var e := Vector3(street.along.x, 0, street.along.y)
	var side := Vector3(-e.z, 0, e.x)
	for i in many.instance_count:
		var luck := WorldStreetPlan.luck(i + 40)
		var u := lerpf(street.from_u - 40.0, street.to_u + 40.0, (i + luck) / many.instance_count)
		var p := street.point(u, 9.0 if i % 3 > 0 else -34.0)
		var high := lerpf(_look.steam_high.x, _look.steam_high.y, WorldStreetPlan.luck(i + 7)) * METRE
		many.set_instance_transform(i, Transform3D(Basis(e * high * 0.62, Vector3(0, high, 0), side), Vector3(p.x, 0.0, p.y) * METRE))
		many.set_instance_custom_data(i, Color(luck, 0.55 + 0.45 * WorldStreetPlan.luck(i + 3), 0, 0))
	var node := MultiMeshInstance3D.new()
	node.name = "Steam"
	node.multimesh = many
	var m := mats.other(STEAM)
	m.render_priority = 2  # over the wet road, which reads back what is drawn before it
	node.material_override = m
	root.add_child(node)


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
		(q["back"] as Array).append([p[0], float(p[1]) - ROOM_BACK, p[2]])
	var told: Dictionary = _kinds.get(id, {})
	var kind := String(told.get("kind", KINDS[int(r["column"]) % KINDS.size()]))
	var what := RoomWhat.of_room(told.merged({"kind": kind}, true))
	var c: Color = RoomMaterial.rgb(_room_look["colors"][kind]) if what == null else what.key
	var node := MeshInstance3D.new()
	node.name = "room_" + id
	node.mesh = StreetRoomKit.build_mesh(q, kind, bool(told.get("elite", false)), c, _room_look, true, what != null or RoomWhat.form_of(kind) != &"")
	if what != null:
		RoomWindow.add(node.mesh, q, what, RoomMaterial.rgb(_room_look["prop"]))
	elif RoomWhat.form_of(kind) != &"":
		RoomWindow.add_thing(node.mesh, q, RoomWhat.form_of(kind), c)
	node.material_override = _room_lit
	(_holders[r["bld_uid"]] as Node3D).add_child(node)
	rooms[id] = node
	_room_keys[id] = c


## Bay `id` before anything of it is built: {front, back (the rules' corners, the bay standing out of its front), place, house, u: metres past the site};
## empty when the street has no such bay.
func bay(id: String) -> Dictionary:
	if not _bays.has(id):
		return {}
	var r: Dictionary = _bays[id]
	var front: Array = (r["front"] as Array).map(func(p: Array) -> Array: return [p[0], float(p[1]) - ROOM_OUT, p[2]])
	return {"front": front, "back": (r["front"] as Array).map(func(p: Array) -> Array: return [p[0], float(p[1]) - ROOM_BACK, p[2]]),
		"place": (_holders[r["bld_uid"]] as Node3D).transform, "house": r["bld_uid"], "u": (float(front[0][0]) + float(front[1][0])) * 0.5 * WorldStreetPlan.BU}


## Room `id` is ours by `share`: it stands in our lime.
func make_ours(id: String, share: float) -> void:
	if rooms.has(id):
		(rooms[id] as MeshInstance3D).set_instance_shader_parameter(&"walked", share)


## How strongly room `id` shines: 0 as one of many, 1 chosen.
func choose(id: String, share: float) -> void:
	if rooms.has(id):
		(rooms[id] as MeshInstance3D).set_instance_shader_parameter(&"chosen", share)


## Sets instance number `key` on all that hangs on house `uid` (and its picture in the wet ground), but not on the signs in `but`.
func on_house(uid: String, key: StringName, value: Variant, but: Array[Node]) -> void:
	for n: Node in (_holders[uid] as Node3D).get_children():
		if n is GeometryInstance3D and not n in but:
			(n as GeometryInstance3D).set_instance_shader_parameter(key, value)


## Whether what the wet ground mirrors is drawn, and whether the cars are. A dry street hides the one, and from far off the light of the traffic stands for the other.
func show_seen(mirrors: bool, cars: bool) -> void:
	if mirrors == _mirrors_on and cars == _cars_on:
		return
	_mirrors_on = mirrors
	_cars_on = cars
	for n in _mirrors:
		n.visible = mirrors and (cars or n.name != &"Wet_Cars")
	(root.get_node(^"Cars") as Node3D).visible = cars


## What stands on `hold` a second time under the ground, for the wet street.
func _mirror(hold: Node3D) -> void:
	for n: Node in hold.get_children():
		if not n is GeometryInstance3D or n.name == &"Steam":
			continue
		var twin := n.duplicate() as GeometryInstance3D
		twin.name = "Wet_" + n.name
		_mirrors.append(twin)
		twin.custom_aabb = AABB(Vector3(-500, -60, -500), Vector3(1000, 120, 1000))
		hold.add_child(twin)
		twin.set_instance_shader_parameter(&"mirror", 1.0)
		var home := _home(hold.name) if hold != root else STREET_THINGS
		for g: GeometryInstance3D in [n, twin]:
			g.set_instance_shader_parameter(&"home", home)
			if hold == root:
				g.set_instance_shader_parameter(&"loose", 1.0)
