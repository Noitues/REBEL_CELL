class_name CityZoomWallCut
extends RefCounted
## Art lane B (transitions v6): moves the netrun street's room walls (CityZoomMotion's walls) on the cut CityStreetRooms keeps,
## view only, without rebuilding the rooms. CityStreetRooms sends each open room's box to the city's materials as a cut
## (shaders/city/street_room_cut.gdshaderinc: `open` 0..1 dithers it, 0 shows the wall and the ring). A wall coming down from the
## top is the box's cut lowered from its top (`drop`); a wall going up from the bottom is the cut raised from its bottom (`rise`);
## the loss colour goes on the ring. The patched boxes are written into CityStreetRooms.boxes() (so its own periodic re-push keeps
## them) and straight onto the cut materials each frame (the same material set CityStreetRooms scans: CUT_SHADERS).
## `capture` reads the street's own state after every CityStreetRooms.show_street; `apply` lays a wall state on it.

var rooms: CityStreetRooms = null
var view: CityView3D = null
## Box index (into rooms.boxes()) -> {id, box (the room's own box), open, ring} as the street showed it.
var _orig: Array[Dictionary] = []
## Index of the first room box in the materials' cut arrays (the section's boxes come first).
var _offset: int = -1
var _mats: Array[ShaderMaterial] = []
var _scan_in: int = 0
## Set by capture: the materials and the offset are read again on the next apply (a show_street pushed the cut again).
var _dirty: bool = true


func _init(p_rooms: CityStreetRooms, p_view: CityView3D) -> void:
	rooms = p_rooms
	view = p_view


## The street's own state of each room in the cut: id -> open (CityZoomMotion's `natural`).
func natural() -> Dictionary:
	var out: Dictionary = {}
	for o: Dictionary in _orig:
		out[int(o["id"])] = float(o["open"])
	return out


## Reads the rooms the street shows (after a show_street): each cut box's room id and its own box, open and ring. Boxes this
## helper already patched (no show_street since) keep the state read before.
func capture() -> void:
	if rooms == null:
		_orig.clear()
		return
	var bx: Array[Dictionary] = rooms.boxes()
	var same_size: bool = bx.size() == _orig.size()
	var by_box: Array = []
	for id: Variant in rooms.shown.keys():
		by_box.append([int(id), rooms.shown[id]])
	var found: Array[Dictionary] = []
	for i in bx.size():
		var e: Dictionary = bx[i]
		var hit: Dictionary = {}
		for pair: Array in by_box:
			var r: Dictionary = pair[1]
			if is_same(r.get("box"), e["box"]):
				var ring: Color = r["ring"]
				hit = {"id": int(pair[0]), "box": r["box"], "open": float(r["open"]), "ring": ring if ring.a > 0.0 else Color(0, 0, 0, 0)}
				break
		if hit.is_empty():
			# a box this helper reshaped (no show_street since): the state read before
			hit = _orig[i] if same_size else {"id": -1, "box": e["box"], "open": float(e["open"]), "ring": e["ring"]}
		found.append(hit)
	_orig = found
	_dirty = true


## The box, open and ring of a room whose own state is `orig` ({box, open, ring}) under wall state `w` (CityZoomMotion.wall;
## {} = the room's own state), the loss ring in `lost_col`.
static func patched(orig: Dictionary, w: Dictionary, lost_col: Color) -> Dictionary:
	var box: Dictionary = orig["box"]
	if w.is_empty():
		return {"box": box, "open": float(orig["open"]), "ring": orig["ring"]}
	var open: float = float(w.get("open", orig["open"]))
	var drop: float = clampf(float(w.get("drop", 0.0)), 0.0, 1.0)
	var rise: float = clampf(float(w.get("rise", 0.0)), 0.0, 1.0)
	var ring: Color = Color(lost_col, 1.0) if bool(w.get("lost", false)) else orig["ring"]
	var out_box: Dictionary = box
	if open > 0.0 and (drop > 0.0 or rise > 0.0) and drop + rise < 1.0:
		out_box = box.duplicate()
		var c: Vector3 = box["centre"]
		var h: Vector3 = box["half"]
		# the cut keeps the part of the face between the risen bottom and the lowered top
		var y0: float = c.y - h.y + 2.0 * h.y * rise
		var y1: float = c.y + h.y - 2.0 * h.y * drop
		out_box["centre"] = Vector3(c.x, (y0 + y1) * 0.5, c.z)
		out_box["half"] = Vector3(h.x, (y1 - y0) * 0.5, h.z)
	elif drop + rise >= 1.0:
		open = 0.0
	return {"box": out_box, "open": open, "ring": ring}


## Lays wall state `walls` (id -> CityZoomMotion.wall; a room not in it keeps its own state) on the street's cut.
func apply(walls: Dictionary, lost_col: Color) -> void:
	if rooms == null or _orig.is_empty():
		return
	var bx: Array[Dictionary] = rooms.boxes()
	if bx.size() != _orig.size():
		return
	var rows: Array[Dictionary] = []
	for i in _orig.size():
		var o: Dictionary = _orig[i]
		var p: Dictionary = patched(o, walls.get(int(o["id"]), {}), lost_col)
		var e: Dictionary = bx[i]
		e["box"] = p["box"]
		e["open"] = p["open"]
		e["ring"] = p["ring"]
		rows.append(p)
	_scan_in -= 1
	if _scan_in <= 0 or _dirty:
		_scan()
	if _dirty or _offset < 0:
		var off: int = _find_offset()
		if off >= 0:
			_offset = off
		_dirty = false
	if _offset < 0 or _mats.is_empty():
		return
	var m0: ShaderMaterial = _mats[0]
	if not (m0.get_shader_parameter(&"src_a") is PackedVector4Array) or not (m0.get_shader_parameter(&"src_c") is PackedVector4Array):
		return
	var n: int = int(m0.get_shader_parameter(&"src_n"))
	var a: PackedVector4Array = m0.get_shader_parameter(&"src_a")
	var b: PackedVector4Array = m0.get_shader_parameter(&"src_b")
	var c: PackedVector4Array = m0.get_shader_parameter(&"src_c")
	for i in rows.size():
		var k: int = _offset + i
		if k >= n or k >= a.size():
			break
		var box: Dictionary = rows[i]["box"]
		var ctr: Vector3 = box["centre"]
		var h: Vector3 = box["half"]
		var s: Vector2 = box["s"]
		var ring: Color = rows[i]["ring"]
		a[k] = Vector4(ctr.x, ctr.y, ctr.z, s.x)
		b[k] = Vector4(h.x, h.y, h.z, s.y)
		c[k] = Vector4(ring.r, ring.g, ring.b, float(rows[i]["open"]))
	for m in _mats:
		m.set_shader_parameter(&"src_a", a)
		m.set_shader_parameter(&"src_b", b)
		m.set_shader_parameter(&"src_c", c)


## The materials that carry the cut (as CityStreetRooms scans them: the city's building, ground and lane materials and every
## mesh override drawn by one of its CUT_SHADERS).
func _scan() -> void:
	_scan_in = CityStreetRooms.RESCAN_FRAMES
	_mats.clear()
	if view == null:
		return
	for m in [view.building_material(), view.ground_material(), view.lane_material()]:
		if m != null and not _mats.has(m):
			_mats.append(m)
	var todo: Array[Node] = [view]
	while not todo.is_empty():
		var n: Node = todo.pop_back()
		if n == rooms:
			continue
		var gi := n as GeometryInstance3D
		if gi != null:
			var sm := gi.material_override as ShaderMaterial
			if sm != null and sm.shader != null and CityStreetRooms.CUT_SHADERS.has(sm.shader.resource_path) and not _mats.has(sm):
				_mats.append(sm)
		todo.append_array(n.get_children())


## Where the first room box sits in the materials' cut arrays (CityStreetRooms writes the section's boxes first): the index of
## the first box's own centre; -1 when no material carries it.
func _find_offset() -> int:
	if _mats.is_empty() or _orig.is_empty():
		return -1
	var m0: ShaderMaterial = _mats[0]
	var a: Variant = m0.get_shader_parameter(&"src_a")
	if not (a is PackedVector4Array):
		return -1
	var box: Dictionary = _orig[0]["box"]
	var ctr: Vector3 = box["centre"]
	var s: Vector2 = box["s"]
	var want := Vector4(ctr.x, ctr.y, ctr.z, s.x)
	var arr: PackedVector4Array = a
	for k in arr.size():
		if arr[k].is_equal_approx(want):
			return k
	return -1
