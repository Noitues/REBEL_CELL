class_name WorldStreetBuilder
extends StreetR2Builder
## Lab (group "world"): the fronts of a run's street (`StreetR2Rules`, the plate's own rules) on the houses of the browser city that stand there. The rules see
## a straight street (`WorldStreetPlan`); every house's pieces then go to its true place. The houses themselves stay: a front is a skin on one.

const KINDS: Array[String] = ["terminal", "router", "server_rack", "rest", "router", "workshop", "terminal", "mainframe"]

var street: WorldStreetPlan
var mats := WorldStreetMaterials.new()
var _holders: Dictionary = {}
var _hold: Node3D
var _bays: Dictionary = {}


## Builds the fronts of `p_street` under `root` with a run of `steps` steps.
func raise(p_street: WorldStreetPlan, art_seed: int, steps: int) -> void:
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
	var recs: Array = []
	for h: Dictionary in street.row + street.near_row:
		recs.append(WorldStreetPlan.record(h))
		if float(h["side"]) > 0.0:
			var hold := Node3D.new()
			hold.name = h["uid"]
			hold.transform = h["place"]
			root.add_child(hold)
			_holders[h["uid"]] = hold
	var rooms := street.rooms(steps, StreetR2OneCity.floor_bu(), 0.12)
	_bays = rooms
	plan = StreetR2Rules.plan_pass(_seed, _derive(rooms), recs, {}, {"spikes": []})
	var mid := [(street.from_u + street.to_u) * 0.5 / WorldStreetPlan.BU, 0.0]
	for r: Dictionary in recs:
		if _holders.has(r["uid"]):
			_hold = _holders[r["uid"]]
			_facade(r, "", mid)
	var fonts := StreetR2SignCanvas.load_fonts()
	_signs(StreetR2SignCanvas.make_measure(fonts), fonts)
	_props()
	_rooms(rooms)
	_mirror()
	summary["tris"] = _tris


func _derive(rooms: Dictionary) -> Dictionary:
	var a := [street.from_u / WorldStreetPlan.BU, 0.0]
	var c := [street.to_u / WorldStreetPlan.BU, 0.0]
	var cols: Array = []
	for q in street.columns:
		cols.append(q["uid"])
	var over := {"yaw": 90.0, "pitch": 6.0, "persp": {"loc": [(float(a[0]) + float(c[0])) * 0.5, -62.0, 12.0], "lens": 35.0, "sx": 0.0, "sy": 0.0}}
	var near := {"yaw": 90.0, "pitch": 6.0, "persp": {"loc": [street.site_u / WorldStreetPlan.BU + 6.0, -26.0, 7.0], "lens": 35.0, "sx": 0.0, "sy": 0.0}}
	return {"a": a, "c": c, "nrm": [0.0, 1.0], "side": 1, "column_uids": cols, "route_uids": cols.duplicate(), "rooms": rooms, "overview": over, "decision": near}


func _home(uid: String) -> Vector2:
	var r := StreetR2Rng.stream(_seed, "home", [uid])
	return Vector2(r.random(), 0.22 + 0.85 * r.random() * r.random() + (0.35 if r.random() > 0.6 else 0.0))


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


func _signs(measure: Callable, fonts: Dictionary) -> void:
	specs = StreetR2Signs.make(plan, measure)
	var frames := {}
	for s: Dictionary in plan["signs"]:
		var key := String(s["key"])
		if not _holders.has(key) or _on_room(s):
			continue
		StreetR2SignBoards.new(_holders[key], _mats, fonts).add(s, specs[s["id"]], 0.0)
		if s["kind"] != "shopfront":
			if not frames.has(key):
				frames[key] = StreetR2Geometry.new_bucket()
			StreetR2Geometry.add(frames[key], "solid", StreetR2SignBoards.frame_faces(s, 0.0))
	for key: String in frames:
		_hold = _holders[key]
		_add_mesh("frames", frames[key], Vector3.ZERO)
	summary["signs"] = (plan["signs"] as Array).size()


func _props() -> void:
	var props := WorldStreetProps.new(_mats)
	for p: Dictionary in plan["props"]:
		if _holders.has(p["key"]):
			props.place = (_holders[p["key"]] as Node3D).transform
			props.add_facade_prop(p, 0.0)
	var s := WorldStreetPlan.BU * 0.1
	var e := street.along
	var here := Basis(Vector3(e.x, 0, e.y) * s, Vector3(0, s, 0), Vector3(-e.y, 0, e.x) * s)
	props.place = Transform3D(here, Vector3(street.at.x, 0, street.at.y) * 0.1)
	var u := ceilf(street.from_u * 1.6 / 35.0) * 35.0
	while u < street.to_u * 1.3:
		var warm := [1.0, 0.78, 0.5] if roundi(u / 35.0) % 3 != 0 else [0.6, 0.9, 1.0]
		props.add_lamp({"pos": [u / WorldStreetPlan.BU, 8.6 / WorldStreetPlan.BU, 0.0], "col": warm}, 0, 0.0, 2.3)
		u += 35.0
	props.flush(root)


## The run's rooms as lit bays before the fronts. (What a room is from inside, and the way in, is the group "rooms"'.)
## The rules leave a plain house its own wall; here the skin has to bring one.
func _concrete_windows(accs: Dictionary, a: Array, c: Array, flen: float, z0: float, h: float, nx: float, ny: float, rk: StreetR2Rng, rh: Variant, fl: float) -> void:
	var tone := 0.3 + 0.2 * rk.random()
	(accs["conc"] as StreetR2Faces).face([[a[0], a[1], z0], [c[0], c[1], z0], [c[0], c[1], z0 + h], [a[0], a[1], z0 + h]], [tone, tone * 0.95, tone * 1.1], 0)
	super(accs, a, c, flen, z0, h, nx, ny, rk, rh, fl)


func _rooms(rooms: Dictionary) -> void:
	var cfg: Dictionary = StreetRouteConfigData.shipped().rooms.duplicate(true)
	cfg["frame_bu"] = 0.07
	cfg["frame_gain"] = 0.75
	var lit := mats.room()
	for id: String in rooms:
		var r: Dictionary = rooms[id]
		var q := {"front": [], "back": []}
		for p: Array in r["front"]:
			(q["front"] as Array).append([p[0], float(p[1]) - 0.3, p[2]])
			(q["back"] as Array).append([p[0], float(p[1]) - 0.02, p[2]])
		var kind := KINDS[int(r["column"]) % KINDS.size()]
		var c: Array = cfg["colors"][kind]
		var node := MeshInstance3D.new()
		node.name = "room_" + id
		node.mesh = StreetRoomKit.build_mesh(q, kind, false, Color(c[0], c[1], c[2]), cfg)
		node.material_override = lit
		(_holders[r["bld_uid"]] as Node3D).add_child(node)


## Everything a second time under the ground, for the wet street.
func _mirror() -> void:
	var list := root.find_children("*", "GeometryInstance3D", true, false)
	for n: GeometryInstance3D in list:
		var house := String(n.get_parent().name)
		n.set_instance_shader_parameter(&"home", _home(house))
		var twin := n.duplicate() as GeometryInstance3D
		twin.name = "Wet_" + n.name
		twin.add_to_group(&"wet")
		twin.custom_aabb = AABB(Vector3(-500, -60, -500), Vector3(1000, 120, 1000))
		n.get_parent().add_child(twin)
		twin.set_instance_shader_parameter(&"home", _home(house))
		twin.set_instance_shader_parameter(&"mirror", 1.0)
