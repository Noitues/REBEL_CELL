class_name CityStreetRooms
extends Node3D
## Art (the integrated netrun street, B-106 / B-107; designer: "buildings cut away as seen from street level ... inside each
## the 3D modelled room ... hide the wall in front of it ... nodes connected by lines"): the netrun street's rooms in the
## real city, view only. For each room the street view hands it (`show_street`): our 3D room kit (StreetRoomKit, kind by
## node type; underground rooms without a ceiling, the shaft above them as the section) in the room's box (BStreetRooms
## .room_box), the box sent to the city's materials as a cut (shaders/city/street_room_cut.gdshaderinc: the street-facing
## wall in front of an open room goes, an underground room's foreground goes transparent, a ring in the room's state colour
## round it), the MAINFRAME sign when the record asks for it; the links as lit lines on the road (street_link.gdshader).
## It reads the view's camera for the cut's eye every frame and never touches game state. `clear` (or leaving the tree)
## gives the city back its walls.

const ROOM_SHADER := preload("res://shaders/city/route_room.gdshader")
const LINK_SHADER := preload("res://shaders/city/street_link.gdshader")
## The city shaders that carry the cut (street_room_cut.gdshaderinc).
const CUT_SHADERS: Array[String] = ["res://shaders/city/city_building.gdshader", "res://shaders/city/city_ground.gdshader",
	"res://shaders/city/wet_street.gdshader", "res://shaders/city/city_zr_road.gdshader", "res://shaders/city/city_zoom_layer.gdshader",
	"res://shaders/city/city_neon.gdshader"]
## Up to this many boxes (the shader's SRC_MAX).
const MAX_BOXES := 16
## Frames between two scans of the city for materials that carry the cut (the dress and the road are rebuilt as the camera moves).
const RESCAN_FRAMES := 20

var _view: CityView3D = null
var _cfg: CityConfig = null
var _mats: Array[ShaderMaterial] = []
var _boxes: Array[Dictionary] = []
var _scan_in: int = 0
## The rooms and links of the last show_street (tests, captures): id -> its room record as shown; the link count.
var shown: Dictionary = {}
var link_count: int = 0
## The MAINFRAME signs placed (id -> the sign's word).
var signs: Dictionary = {}


## Binds the city view (its config, camera and materials).
func setup(view: CityView3D) -> void:
	_view = view
	_cfg = view.cfg


## Shows `rooms` and `links` (replacing what was shown). A room: {id: int, box: Dictionary (BStreetRooms.room_box), kind:
## String (StreetRoomKit kind), elite: bool, col: Color (the kit's colour), energy: float, ring: Color (the ring round the
## box; alpha 0 = none), open: float (1 the wall cut, 0 the wall shown), sign: String ("" = none), sign_col: Color}. A link:
## {pts: PackedVector3Array, col: Color, width: float (BU), dash: float (BU, 0 = solid)}.
func show_street(rooms: Array[Dictionary], links: Array[Dictionary]) -> void:
	_free_children()
	shown.clear()
	signs.clear()
	_boxes.clear()
	var kit_cfg: Dictionary = StreetRouteConfigData.shipped().rooms
	for r: Dictionary in rooms:
		var box: Dictionary = r["box"]
		if box.is_empty():
			continue
		shown[int(r["id"])] = r
		var ug: bool = bool(box["underground"])
		var kit_h: float = _cfg.zr_room_floors * _cfg.zr_floor_bu if ug else 0.0
		var mesh := StreetRoomKit.build_mesh(BStreetRooms.kit_room(box, kit_h), String(r["kind"]), bool(r.get("elite", false)),
			r["col"], kit_cfg, not ug)
		if mesh != null:
			_add_mesh("Room_%d" % int(r["id"]), mesh, float(r["energy"]))
		if ug:
			_add_mesh("Shaft_%d" % int(r["id"]), _shaft(box, kit_h, (r["col"] as Color) * _cfg.zr_room_shaft_k), 1.0)
		if String(r.get("sign", "")) != "":
			_add_mesh("Sign_%d" % int(r["id"]), _sign(box, String(r["sign"]), r["sign_col"]), 1.0)
			signs[int(r["id"])] = String(r["sign"])
		if _boxes.size() < MAX_BOXES:
			var ring: Color = r["ring"]
			_boxes.append({"box": box, "ring": ring if ring.a > 0.0 else Color(0, 0, 0, 0), "open": float(r["open"]),
				"reach": _cfg.zr_room_ug_reach_bu if ug else -_cfg.zr_room_reach_bu, "ring_on": ring.a > 0.0})
	link_count = 0
	for l: Dictionary in links:
		var pts: PackedVector3Array = l["pts"]
		if pts.size() < 2:
			continue
		var mi := MeshInstance3D.new()
		mi.name = "Link_%d" % link_count
		mi.mesh = _ribbon(pts, float(l["width"]), l["col"])
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := ShaderMaterial.new()
		mat.shader = LINK_SHADER
		mat.set_shader_parameter(&"gain", _cfg.zr_link_gain)
		mat.set_shader_parameter(&"dash", float(l.get("dash", 0.0)))
		mi.material_override = mat
		add_child(mi)
		link_count += 1
	_scan_in = 0
	_push()


## The room kit colour of `kind` (content/config/street_route.tres rooms.colors; an elite router its "elite" colour).
static func kit_color(kind: String, elite: bool) -> Color:
	var rc: Dictionary = StreetRouteConfigData.shipped().rooms
	var rgb: Array = rc["elite"] if elite and kind == "router" else (rc["colors"] as Dictionary).get(kind, rc["colors"]["router"])
	return Color(float(rgb[0]), float(rgb[1]), float(rgb[2]))


## Gives the city back its walls and drops the rooms and links.
func clear() -> void:
	_free_children()
	shown.clear()
	signs.clear()
	_boxes.clear()
	link_count = 0
	_push()


## The boxes sent to the cut (tests): [{box, ring, open, reach, ring_on}].
func boxes() -> Array[Dictionary]:
	return _boxes


func _exit_tree() -> void:
	_boxes.clear()
	_push()


func _process(_d: float) -> void:
	if _boxes.is_empty():
		return
	_scan_in -= 1
	if _scan_in <= 0:
		_push()
	else:
		_push_eye()


func _free_children() -> void:
	for ch in get_children():
		remove_child(ch)
		ch.queue_free()


func _add_mesh(nm: String, mesh: Mesh, energy: float) -> void:
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = ROOM_SHADER
	mat.set_shader_parameter(&"energy", energy)
	mi.material_override = mat
	add_child(mi)


## Every material of the city that carries the cut: the buildings', the ground's and the lanes', and any mesh's override drawn
## by one of CUT_SHADERS (the zoom dress, the neon, the wet road).
func _scan() -> void:
	_mats.clear()
	if _view == null:
		return
	for m in [_view.building_material(), _view.ground_material(), _view.lane_material()]:
		if m != null and not _mats.has(m):
			_mats.append(m)
	var todo: Array[Node] = [_view]
	while not todo.is_empty():
		var n: Node = todo.pop_back()
		if n == self:
			continue
		var gi := n as GeometryInstance3D
		if gi != null:
			var sm := gi.material_override as ShaderMaterial
			if sm != null and sm.shader != null and CUT_SHADERS.has(sm.shader.resource_path) and not _mats.has(sm):
				_mats.append(sm)
		todo.append_array(n.get_children())


func _push() -> void:
	_scan()
	_scan_in = RESCAN_FRAMES
	var a := PackedVector4Array()
	var b := PackedVector4Array()
	var c := PackedVector4Array()
	var reach := PackedFloat32Array()
	for e: Dictionary in _boxes:
		var box: Dictionary = e["box"]
		var ctr: Vector3 = box["centre"]
		var h: Vector3 = box["half"]
		var s: Vector2 = box["s"]
		var ring: Color = e["ring"]
		a.append(Vector4(ctr.x, ctr.y, ctr.z, s.x))
		b.append(Vector4(h.x, h.y, h.z, s.y))
		c.append(Vector4(ring.r, ring.g, ring.b, float(e["open"])))
		reach.append(float(e["reach"]))
	while a.size() < MAX_BOXES:
		a.append(Vector4())
		b.append(Vector4())
		c.append(Vector4())
		reach.append(0.0)
	for m in _mats:
		m.set_shader_parameter(&"src_n", _boxes.size())
		m.set_shader_parameter(&"src_a", a)
		m.set_shader_parameter(&"src_b", b)
		m.set_shader_parameter(&"src_c", c)
		m.set_shader_parameter(&"src_reach", reach)
		m.set_shader_parameter(&"src_rim", _cfg.zr_room_rim_bu if _cfg != null else 0.0)
		m.set_shader_parameter(&"src_rim_gain", _cfg.zr_room_rim_gain if _cfg != null else 0.0)
		m.set_shader_parameter(&"src_dither", _cfg.zr_room_dither_px if _cfg != null else 1.0)
		m.set_shader_parameter(&"src_xray", _cfg.zr_room_xray_bu if _cfg != null else Vector2.ZERO)
	_push_eye()


func _push_eye() -> void:
	if _view == null or _view.camera == null or not _view.camera.is_inside_tree():
		return
	var eye: Vector3 = _view.camera.global_position
	for m in _mats:
		m.set_shader_parameter(&"src_eye", eye)


## The section of an underground room's shaft: its back and side walls from the kit's top (`kit_h` over the box's base) up
## to the box's top (just under grade), in colour `col`.
func _shaft(box: Dictionary, kit_h: float, col: Color) -> ArrayMesh:
	var c: Vector3 = box["centre"]
	var h: Vector3 = box["half"]
	var s: Vector2 = box["s"]
	var t: Vector2 = box["t"]
	var y0: float = float(box["base"]) + kit_h
	var y1: float = float(box["top"])
	var cc := Vector2(c.x, c.z)
	var at := func(ss: float, tt: float, y: float) -> Vector3:
		var q: Vector2 = cc + s * (ss * h.x) + t * (tt * h.z)
		return Vector3(q.x, y, q.y)
	var p := PackedVector3Array()
	var cols := PackedColorArray()
	var dark: Color = col.darkened(0.5)
	dark.a = 1.0
	var lit: Color = col
	lit.a = 1.0
	for wall: Array in [[-1.0, 1.0, 1.0, 1.0], [-1.0, -1.0, -1.0, 1.0], [1.0, -1.0, 1.0, 1.0]]:
		var a0: Vector3 = at.call(wall[0], wall[1], y0)
		var a1: Vector3 = at.call(wall[2], wall[3], y0)
		var b1: Vector3 = at.call(wall[2], wall[3], y1)
		var b0: Vector3 = at.call(wall[0], wall[1], y1)
		p.append_array(PackedVector3Array([a0, a1, b1, a0, b1, b0]))
		cols.append_array(PackedColorArray([lit, lit, dark, lit, dark, dark]))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = p
	arrays[Mesh.ARRAY_COLOR] = cols
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## The MAINFRAME sign: a dark board with the word in `col` (CityStreetPlan's pixel font) on the room's building face, centred
## over the opening (an underground room: standing at grade on its street edge), facing the street.
func _sign(box: Dictionary, word: String, col: Color) -> ArrayMesh:
	var s: Vector2 = box["s"]
	var t: Vector2 = box["t"]
	var door: Vector2 = box["door"]
	var ug: bool = bool(box["underground"])
	var cell: float = _cfg.zr_mf_letter_bu / 5.0
	var tw: float = CityStreetPlan.text_width(word, cell)
	var pad: float = _cfg.zr_mf_pad_bu
	var v0: float = (float(box["top"]) + _cfg.zr_room_grade_bu if ug else float(box["top"])) + _cfg.zr_mf_gap_bu
	var bw: float = tw + pad * 2.0
	var bh: float = 5.0 * cell + pad * 2.0
	var o2: Vector2 = door - t * _cfg.zr_mf_off_bu
	var o := Vector3(o2.x, 0.0, o2.y)
	var su := Vector3(s.x, 0.0, s.y)
	var nv := Vector3(-t.x, 0.0, -t.y)
	var p := PackedVector3Array()
	var cols := PackedColorArray()
	var quad := func(u0: float, u1: float, y0: float, y1: float, off: float, c: Color) -> void:
		var q0: Vector3 = o + su * u0 + Vector3.UP * y0 + nv * off
		var q1: Vector3 = o + su * u1 + Vector3.UP * y0 + nv * off
		var q2: Vector3 = o + su * u1 + Vector3.UP * y1 + nv * off
		var q3: Vector3 = o + su * u0 + Vector3.UP * y1 + nv * off
		p.append_array(PackedVector3Array([q0, q1, q2, q0, q2, q3]))
		cols.append_array(PackedColorArray([c, c, c, c, c, c]))
	var board: Color = col.darkened(0.92)
	board.a = 1.0
	var frame: Color = col
	frame.a = 1.0
	quad.call(-bw * 0.5, bw * 0.5, v0, v0 + bh, 0.0, board)
	var fw: float = cell * 0.6
	quad.call(-bw * 0.5, bw * 0.5, v0, v0 + fw, 0.01, frame)
	quad.call(-bw * 0.5, bw * 0.5, v0 + bh - fw, v0 + bh, 0.01, frame)
	quad.call(-bw * 0.5, -bw * 0.5 + fw, v0, v0 + bh, 0.01, frame)
	quad.call(bw * 0.5 - fw, bw * 0.5, v0, v0 + bh, 0.01, frame)
	for r: Vector4 in CityStreetPlan.text_rects(word, cell, -tw * 0.5, v0 + pad):
		quad.call(r.x, r.y, r.z, r.w, 0.02, frame)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = p
	arrays[Mesh.ARRAY_COLOR] = cols
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## A flat ribbon `w` BU wide along `pts` (world), lying on the road, in colour `col`; UV.x the distance along it, UV.y 0..1 across.
static func _ribbon(pts: PackedVector3Array, w: float, col: Color) -> ArrayMesh:
	var p := PackedVector3Array()
	var uv := PackedVector2Array()
	var cols := PackedColorArray()
	var dist: float = 0.0
	var side := func(k: int) -> Vector3:
		var d: Vector3 = pts[mini(k + 1, pts.size() - 1)] - pts[maxi(k - 1, 0)]
		d.y = 0.0
		if d.length() < 0.0001:
			return Vector3.ZERO
		d = d.normalized()
		return Vector3(-d.z, 0.0, d.x) * (w * 0.5)
	var c: Color = col
	c.a = 1.0
	for k in pts.size() - 1:
		var a: Vector3 = pts[k]
		var b: Vector3 = pts[k + 1]
		var sa: Vector3 = side.call(k)
		var sb: Vector3 = side.call(k + 1)
		var seg: float = a.distance_to(b)
		p.append_array(PackedVector3Array([a - sa, b - sb, b + sb, a - sa, b + sb, a + sa]))
		uv.append_array(PackedVector2Array([Vector2(dist, 0.0), Vector2(dist + seg, 0.0), Vector2(dist + seg, 1.0),
			Vector2(dist, 0.0), Vector2(dist + seg, 1.0), Vector2(dist, 1.0)]))
		cols.append_array(PackedColorArray([c, c, c, c, c, c]))
		dist += seg
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = p
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_COLOR] = cols
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
