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
const GLOW_SHADER := preload("res://shaders/city/street_glow.gdshader")
const FLAT_SHADER := preload("res://shaders/city/street_flat.gdshader")
## The city shaders that carry the cut (street_room_cut.gdshaderinc).
const CUT_SHADERS: Array[String] = ["res://shaders/city/city_building.gdshader", "res://shaders/city/city_ground.gdshader",
	"res://shaders/city/wet_street.gdshader", "res://shaders/city/city_zr_road.gdshader", "res://shaders/city/city_zoom_layer.gdshader",
	"res://shaders/city/city_neon.gdshader", "res://shaders/city/route_lane.gdshader"]
## Up to this many boxes (the shader's SRC_MAX).
const MAX_BOXES := 16
## Frames between two scans of the city for materials that carry the cut (the dress and the road are rebuilt as the camera moves).
const RESCAN_FRAMES := 20

var _view: CityView3D = null
var _cfg: CityConfig = null
var _mats: Array[ShaderMaterial] = []
var _boxes: Array[Dictionary] = []
var _scan_in: int = 0
var _apron: Node3D = null
var _shops: Node3D = null
var _section: Node3D = null
## The section's ground cut (whole-box face cuts, appended to the room boxes in the shader arrays).
var _sec_boxes: Array[Dictionary] = []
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
		var room_cfg: Dictionary = kit_cfg
		if r.has("prop"):
			# art (the plate's lit interiors): the furniture lit, not near-black silhouettes
			room_cfg = kit_cfg.duplicate()
			var pc: Color = r["prop"]
			room_cfg["prop"] = [pc.r, pc.g, pc.b]
		var mesh := StreetRoomKit.build_mesh(BStreetRooms.kit_room(box, kit_h), String(r["kind"]), bool(r.get("elite", false)),
			r["col"], room_cfg, not ug)
		if float(r.get("spill", 0.0)) > 0.0 and not ug:
			_add_spill(box, r["col"], float(r["spill"]))
		if float(r.get("light", 0.0)) > 0.0:
			# the plate's lit rooms: a warm lamp inside that also lights the walls and the gallery round the opening
			var lamp := OmniLight3D.new()
			lamp.name = "Lamp_%d" % int(r["id"])
			lamp.light_color = _cfg.zr_room_spill_col
			lamp.light_energy = float(r["light"])
			lamp.omni_range = _cfg.zr_room_light_range_bu
			lamp.shadow_enabled = false
			add_child(lamp)
			var lc: Vector3 = box["centre"]
			var lt: Vector2 = box["t"]
			lamp.global_position = lc - Vector3(lt.x, 0.0, lt.y) * ((box["half"] as Vector3).z + _cfg.zr_walk_off_bu)
		if mesh != null:
			_add_mesh("Room_%d" % int(r["id"]), mesh, float(r["energy"]), float(r.get("frame_k", 1.0)))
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
		if bool(l.get("walk", false)):
			_walkway(pts, l["col"], float(l.get("dash", 0.0)))
			link_count += 1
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


## The warm light a lit room throws down the facade under its open front (the plate's rooms): a glow quad `zr_room_spill_bu` tall.
func _add_spill(box: Dictionary, col: Color, gain: float) -> void:
	var c: Vector3 = box["centre"]
	var h: Vector3 = box["half"]
	var s: Vector2 = box["s"]
	var t: Vector2 = box["t"]
	var f: Vector2 = Vector2(c.x, c.z) - t * (h.z + _cfg.zr_walk_off_bu * 0.5)
	var y0: float = float(box["base"])
	var arr: Array = [PackedVector3Array(), PackedColorArray(), PackedVector2Array()]
	var hw: Vector2 = s * (h.x + _cfg.zr_room_spill_bu * 0.5)
	_quad(arr, _w(f - hw, y0), _w(f + hw, y0), _w(f + hw, y0 - _cfg.zr_room_spill_bu), _w(f - hw, y0 - _cfg.zr_room_spill_bu), col)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = arr[0]
	arrays[Mesh.ARRAY_COLOR] = arr[1]
	arrays[Mesh.ARRAY_TEX_UV] = arr[2]
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mi := MeshInstance3D.new()
	mi.name = "Spill"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = GLOW_SHADER
	mat.set_shader_parameter(&"gain", gain)
	mi.material_override = mat
	add_child(mi)


## The boxes sent to the cut (tests): [{box, ring, open, reach, ring_on}].
func boxes() -> Array[Dictionary]:
	return _boxes


func _exit_tree() -> void:
	_boxes.clear()
	_push()


func _process(_d: float) -> void:
	if _boxes.is_empty() and _sec_boxes.is_empty():
		return
	_scan_in -= 1
	if _scan_in <= 0:
		_push()
	else:
		_push_eye()


func _free_children() -> void:
	for ch in get_children():
		if ch == _apron or ch == _shops or ch == _section:
			continue
		remove_child(ch)
		ch.queue_free()


## The netrun street's apron (designer ruling: everything between the camera and the street flattened; the plate's dark wet
## paving in front of the street): over section `sec` (BStreetStage.section_of) a paving slab from the near curb toward the camera
## `zr_net_apron_lift_bu` over grade in the city's ground material (the wet street look), a sidewalk `zr_net_walk_bu` wide along the
## curb raised `zr_net_walk_rise_bu`, a curb line and curb lights every `zr_net_section_lamp_bu`. {} removes it.
func show_apron(sec: Dictionary) -> void:
	if _apron != null:
		_apron.queue_free()
		_apron = null
	if sec.is_empty() or _view == null:
		return
	_apron = Node3D.new()
	_apron.name = "Apron"
	add_child(_apron)
	var a: Vector2 = sec["a"]
	var b: Vector2 = sec["b"]
	var lk: Vector2 = sec["look"]
	var g: float = float(sec["grade"])
	var toward: Vector2 = -lk
	var w: float = float(sec["width"])
	var walk: float = _cfg.zr_net_walk_bu
	var slab := func(p0: Vector2, p1: Vector2, d0: float, d1: float, y: float) -> PackedVector3Array:
		var q0: Vector2 = p0 + toward * d0
		var q1: Vector2 = p1 + toward * d0
		var q2: Vector2 = p1 + toward * d1
		var q3: Vector2 = p0 + toward * d1
		return PackedVector3Array([Vector3(q0.x, y, q0.y), Vector3(q1.x, y, q1.y), Vector3(q2.x, y, q2.y),
			Vector3(q0.x, y, q0.y), Vector3(q2.x, y, q2.y), Vector3(q3.x, y, q3.y)])
	var tris := PackedVector3Array()
	tris.append_array(slab.call(a, b, walk, w, g + _cfg.zr_net_apron_lift_bu))
	tris.append_array(slab.call(a, b, 0.0, walk, g + _cfg.zr_net_apron_lift_bu + _cfg.zr_net_walk_rise_bu))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = tris
	var nrm := PackedVector3Array()
	nrm.resize(tris.size())
	nrm.fill(Vector3.UP)
	arrays[Mesh.ARRAY_NORMAL] = nrm
	var uv := PackedVector2Array()
	for v in tris:
		uv.append(Vector2(v.x, v.z))
	arrays[Mesh.ARRAY_TEX_UV] = uv
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mi := MeshInstance3D.new()
	mi.name = "Paving"
	mi.mesh = mesh
	mi.material_override = _view.ground_material()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_apron.add_child(mi)
	# the curb line and the curb lights
	var y_c: float = g + _cfg.zr_net_apron_lift_bu + _cfg.zr_net_walk_rise_bu + _cfg.zr_link_lift_bu
	var ca: Vector2 = a + toward * walk
	var cb: Vector2 = b + toward * walk
	var lines: Array[PackedVector3Array] = [PackedVector3Array([Vector3(ca.x, y_c, ca.y), Vector3(cb.x, y_c, cb.y)])]
	var n_lamps: int = maxi(1, int(a.distance_to(b) / maxf(_cfg.zr_net_section_lamp_bu, 0.1)))
	var lamp := _cfg.zr_net_lamp_bu
	for k in n_lamps + 1:
		var c: Vector2 = a.lerp(b, float(k) / float(n_lamps)) + toward * (walk * 0.5)
		var s_dir: Vector2 = (b - a).normalized() * lamp
		lines.append(PackedVector3Array([Vector3(c.x - s_dir.x, y_c, c.y - s_dir.y), Vector3(c.x + s_dir.x, y_c, c.y + s_dir.y)]))
	# the lamp pools: the light of each curb light on the paving (street_glow, radial)
	var pools: Array = [PackedVector3Array(), PackedColorArray(), PackedVector2Array()]
	var pr: float = _cfg.zr_net_pool_bu * 0.5
	for k in n_lamps + 1:
		var c: Vector2 = a.lerp(b, float(k) / float(n_lamps)) + toward * (walk * 0.5)
		var yp: float = y_c - _cfg.zr_link_lift_bu * 0.5
		_quad(pools, Vector3(c.x - pr, yp, c.y - pr), Vector3(c.x + pr, yp, c.y - pr), Vector3(c.x + pr, yp, c.y + pr), Vector3(c.x - pr, yp, c.y + pr), _cfg.zr_net_section_lamp)
	var parr: Array = []
	parr.resize(Mesh.ARRAY_MAX)
	parr[Mesh.ARRAY_VERTEX] = pools[0]
	parr[Mesh.ARRAY_COLOR] = pools[1]
	parr[Mesh.ARRAY_TEX_UV] = pools[2]
	var pmesh := ArrayMesh.new()
	pmesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, parr)
	var pmi := MeshInstance3D.new()
	pmi.name = "Pools"
	pmi.mesh = pmesh
	pmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pmat := ShaderMaterial.new()
	pmat.shader = GLOW_SHADER
	pmat.set_shader_parameter(&"gain", _cfg.zr_net_pool_gain)
	pmat.set_shader_parameter(&"radial", true)
	pmi.material_override = pmat
	_apron.add_child(pmi)
	for k in lines.size():
		var li := MeshInstance3D.new()
		li.name = "Curb_%d" % k
		li.mesh = _ribbon(lines[k], _cfg.zr_link_w_bu if k == 0 else lamp * 2.0, _cfg.zr_net_curb_col if k == 0 else _cfg.zr_net_section_lamp)
		li.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := ShaderMaterial.new()
		mat.shader = LINK_SHADER
		mat.set_shader_parameter(&"gain", _cfg.zr_link_gain)
		li.material_override = mat
		_apron.add_child(li)


func _add_mesh(nm: String, mesh: Mesh, energy: float, frame_k: float = 1.0) -> void:
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = ROOM_SHADER
	mat.set_shader_parameter(&"energy", energy)
	mat.set_shader_parameter(&"frame_k", frame_k)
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
	var all: Array[Dictionary] = _boxes.duplicate()
	for e: Dictionary in _sec_boxes:
		if all.size() < MAX_BOXES:
			all.append(e)
	for e: Dictionary in all:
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
		m.set_shader_parameter(&"src_n", all.size())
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
## The shop band (BStreetRooms.shop_fronts): per storefront a lit shop window `zr_sb_h_bu` tall from `zr_sb_sill_bu` over its
## base, `zr_sb_out_bu` proud of the wall, in its zr_sb_cols colour; a fascia strip `zr_sb_fascia_bu` tall over it, brighter;
## an awning `zr_sb_awning_bu` deep sloping out under the fascia; and its light pooled on the ground `zr_sb_spill_bu` out
## (street_glow, additive). `skip`: world boxes (room_box) whose storefront the room replaces (a ground-floor room). Replaces the
## band shown before; [] removes it.
func show_shops(shops: Array[Dictionary], skip: Array[Dictionary] = []) -> void:
	if _shops != null:
		_shops.queue_free()
		_shops = null
	if shops.is_empty() or _view == null:
		return
	_shops = Node3D.new()
	_shops.name = "Shops"
	add_child(_shops)
	var lit: Array = [PackedVector3Array(), PackedColorArray(), PackedVector2Array()]
	var glow: Array = [PackedVector3Array(), PackedColorArray(), PackedVector2Array()]
	var dark: Array = [PackedVector3Array(), PackedColorArray(), PackedVector2Array()]
	var tops: Array[Vector3] = []
	for sh: Dictionary in shops:
		var a: Vector2 = sh["a"]
		var b: Vector2 = sh["b"]
		var n: Vector2 = sh["n"]
		var y0: float = float(sh["base"]) + _cfg.zr_sb_sill_bu
		var y1: float = y0 + _cfg.zr_sb_h_bu
		var y2: float = y1 + _cfg.zr_sb_fascia_bu
		var mid := Vector3((a.x + b.x) * 0.5, (y0 + y1) * 0.5, (a.y + b.y) * 0.5)
		var covered := false
		for bx: Dictionary in skip:
			if BStreetRooms.box_has(bx, mid, _cfg.zr_sb_out_bu + _cfg.zr_room_reach_bu):
				covered = true
		if covered:
			continue
		var col: Color = _cfg.zr_sb_cols[int(sh["col"])]
		var o: Vector2 = n * _cfg.zr_sb_out_bu
		var aw: Vector2 = n * _cfg.zr_sb_awning_bu
		var sp: Vector2 = n * _cfg.zr_sb_spill_bu
		var dy: float = _cfg.zr_sb_awning_drop_bu
		_quad(lit, _w(a + o, y0), _w(b + o, y0), _w(b + o, y1), _w(a + o, y1), Color(col * _cfg.zr_sb_window_k, 1.0))
		_quad(lit, _w(a + o, y1), _w(b + o, y1), _w(b + o, y2), _w(a + o, y2), Color(col * _cfg.zr_sb_board_k, 1.0))
		# the fascia's word (the curated sign pool, CityStreetPlan.fit_text; none when no word fits), lit letters on the board
		var cell: float = _cfg.zr_sb_fascia_bu * _cfg.zr_sb_letter_k / 5.0
		var face_w: float = a.distance_to(b)
		var word: String = CityStreetPlan.fit_text(_cfg, int(sh.get("key", 0)), 0, 0, cell, face_w - cell * 2.0)
		if word != "":
			var sd: Vector2 = (b - a) / maxf(face_w, 0.001)
			var u0: float = (face_w - CityStreetPlan.text_width(word, cell)) * 0.5
			var v0: float = y1 + (_cfg.zr_sb_fascia_bu - cell * 5.0) * 0.5
			var o2: Vector2 = n * (_cfg.zr_sb_out_bu + _cfg.zr_link_lift_bu)
			var lc := Color(col.lerp(Color.WHITE, _cfg.zr_sb_fascia_white), 1.0)
			for rc: Vector4 in CityStreetPlan.text_rects(word, cell, u0, v0):
				var p0: Vector2 = a + o2 + sd * rc.x
				var p1: Vector2 = a + o2 + sd * rc.y
				_quad(lit, _w(p0, rc.z), _w(p1, rc.z), _w(p1, rc.w), _w(p0, rc.w), lc)
		_quad(lit, _w(a + o, y1), _w(b + o, y1), _w(b + o + aw, y1 - dy), _w(a + o + aw, y1 - dy), Color(col * _cfg.zr_sb_awning_k, 1.0))
		var yg: float = float(sh["base"]) + _cfg.zr_net_apron_lift_bu + _cfg.zr_net_walk_rise_bu + _cfg.zr_link_lift_bu
		_quad(glow, _w(a + o, yg), _w(b + o, yg), _w(b + o + sp, yg), _w(a + o + sp, yg), col)
		# a blade sign standing out from the wall by the shop's right end, over the fascia, in the next colour along
		var bc: Color = _cfg.zr_sb_cols[(int(sh["col"]) + 2) % _cfg.zr_sb_cols.size()]
		var sdir: Vector2 = (b - a).normalized()
		var bp: Vector2 = b - sdir * _cfg.zr_sb_blade_in_bu
		var by0: float = y2 + _cfg.zr_sb_blade_gap_bu
		_quad(lit, _w(bp + n * _cfg.zr_sb_out_bu, by0), _w(bp + n * _cfg.zr_sb_blade_out_bu, by0), _w(bp + n * _cfg.zr_sb_blade_out_bu, by0 + _cfg.zr_sb_blade_h_bu),
			_w(bp + n * _cfg.zr_sb_out_bu, by0 + _cfg.zr_sb_blade_h_bu), Color(bc, 1.0))
		# a pole at the shop's left end out at the kerb (its wires join the next pole's top)
		var pp: Vector2 = a + n * _cfg.zr_sb_pole_out_bu
		var pw: Vector2 = sdir * _cfg.zr_sb_pole_w_bu * 0.5
		_quad(dark, _w(pp - pw, yg), _w(pp + pw, yg), _w(pp + pw, yg + _cfg.zr_sb_pole_h_bu), _w(pp - pw, yg + _cfg.zr_sb_pole_h_bu), _cfg.zr_sb_pole_col)
		tops.append(_w(pp, yg + _cfg.zr_sb_pole_h_bu))
		# the second sign row: rectangular signs standing out from the wall on floors 1-2, a small neon word each (Solace pool)
		for r: int in _cfg.zr_sb_row_floors.size():
			var fl: int = _cfg.zr_sb_row_floors[r]
			var rw: float = face_w * _cfg.zr_sb_row_w_k
			var ru: float = (face_w - rw) * (0.2 + 0.6 * float((int(sh.get("key", 0)) + r) % 3) * 0.5)
			var ry0: float = float(sh["base"]) + float(fl) * _cfg.zr_floor_bu + _cfg.zr_sb_row_lift_bu
			var ry1: float = ry0 + _cfg.zr_sb_row_h_bu
			var ro: Vector2 = n * _cfg.zr_sb_row_out_bu
			var r0: Vector2 = a + sdir * ru + ro
			var r1: Vector2 = r0 + sdir * rw
			var rcol: Color = _cfg.zr_sb_cols[(int(sh["col"]) + 3 + r) % _cfg.zr_sb_cols.size()]
			_quad(lit, _w(r0, ry0), _w(r1, ry0), _w(r1, ry1), _w(r0, ry1), Color(rcol * _cfg.zr_sb_row_board_k, 1.0))
			var rcell: float = _cfg.zr_sb_row_h_bu * _cfg.zr_sb_letter_k / 5.0
			var rword: String = CityStreetPlan.fit_text(_cfg, int(sh.get("key", 0)), fl, r + 1, rcell, rw - rcell * 2.0)
			if rword != "":
				var ro2: Vector2 = n * (_cfg.zr_sb_row_out_bu + _cfg.zr_link_lift_bu)
				var ru0: float = ru + (rw - CityStreetPlan.text_width(rword, rcell)) * 0.5
				var rv0: float = ry0 + (_cfg.zr_sb_row_h_bu - rcell * 5.0) * 0.5
				var rlc := Color(rcol.lerp(Color.WHITE, _cfg.zr_sb_fascia_white), 1.0)
				for rc: Vector4 in CityStreetPlan.text_rects(rword, rcell, ru0, rv0):
					_quad(lit, _w(a + ro2 + sdir * rc.x, rc.z), _w(a + ro2 + sdir * rc.y, rc.z), _w(a + ro2 + sdir * rc.y, rc.w),
						_w(a + ro2 + sdir * rc.x, rc.w), rlc)
		# a lit kiosk / stall on the sidewalk in front of every `zr_sb_kiosk_every`-th shop (by its key): front, top and its pool
		if _cfg.zr_sb_kiosk_every > 0 and int(sh.get("key", 0)) % _cfg.zr_sb_kiosk_every == 0:
			var kc: Vector2 = (a + b) * 0.5 + n * _cfg.zr_sb_kiosk_out_bu
			var kw: Vector2 = sdir * _cfg.zr_sb_kiosk_w_bu * 0.5
			var kd: Vector2 = n * _cfg.zr_sb_kiosk_d_bu
			var kcol: Color = _cfg.zr_sb_cols[(int(sh["col"]) + 1) % _cfg.zr_sb_cols.size()]
			var kh: float = yg + _cfg.zr_sb_kiosk_h_bu
			_quad(lit, _w(kc - kw + kd, yg), _w(kc + kw + kd, yg), _w(kc + kw + kd, kh), _w(kc - kw + kd, kh), Color(kcol, 1.0))
			_quad(lit, _w(kc - kw, kh), _w(kc + kw, kh), _w(kc + kw + kd, kh), _w(kc - kw + kd, kh), Color(kcol * _cfg.zr_sb_awning_k, 1.0))
			_quad(glow, _w(kc - kw * 2.0 + kd, yg), _w(kc + kw * 2.0 + kd, yg), _w(kc + kw * 2.0 + kd + sp, yg), _w(kc - kw * 2.0 + kd + sp, yg), kcol)
	# the sagging wires between neighbouring poles (two, a little apart in height)
	for k in range(1, tops.size()):
		var p0: Vector3 = tops[k - 1]
		var p1: Vector3 = tops[k]
		if p0.distance_to(p1) > _cfg.zr_sb_wire_max_bu:
			continue
		for j in _cfg.zr_sb_wires:
			var dy := Vector3(0.0, -float(j) * _cfg.zr_sb_wire_gap_bu, 0.0)
			var pts := PackedVector3Array()
			for i in _cfg.zr_sb_wire_seg + 1:
				var u: float = float(i) / float(_cfg.zr_sb_wire_seg)
				pts.append(p0.lerp(p1, u) + dy - Vector3(0.0, _cfg.zr_sb_wire_sag_bu * 4.0 * u * (1.0 - u), 0.0))
			var m: ArrayMesh = _ribbon(pts, _cfg.zr_sb_wire_w_bu, _cfg.zr_sb_pole_col)
			var arr: Array = m.surface_get_arrays(0)
			var v: PackedVector3Array = dark[0]
			var cs: PackedColorArray = dark[1]
			var uv: PackedVector2Array = dark[2]
			v.append_array(arr[Mesh.ARRAY_VERTEX])
			cs.append_array(arr[Mesh.ARRAY_COLOR])
			uv.append_array(arr[Mesh.ARRAY_TEX_UV])
			dark[0] = v
			dark[1] = cs
			dark[2] = uv
	for part: Array in [[lit, LINK_SHADER, _cfg.zr_sb_gain], [glow, GLOW_SHADER, _cfg.zr_sb_spill_gain], [dark, FLAT_SHADER, 1.0]]:
		var arr: Array = part[0]
		if (arr[0] as PackedVector3Array).is_empty():
			continue
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = arr[0]
		arrays[Mesh.ARRAY_COLOR] = arr[1]
		arrays[Mesh.ARRAY_TEX_UV] = arr[2]
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := ShaderMaterial.new()
		mat.shader = part[1]
		mat.set_shader_parameter(&"gain", float(part[2]))
		mi.material_override = mat
		_shops.add_child(mi)


static func _w(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)


## Appends quad p0..p3 (UV 0..1 from p0 to p2) in colour `c` to `arr` ([vertices, colours, uvs]).
static func _quad(arr: Array, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, c: Color) -> void:
	var v: PackedVector3Array = arr[0]
	var cs: PackedColorArray = arr[1]
	var uv: PackedVector2Array = arr[2]
	v.append_array(PackedVector3Array([p0, p1, p2, p0, p2, p3]))
	uv.append_array(PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]))
	for k in 6:
		cs.append(c)
	arr[0] = v
	arr[1] = cs
	arr[2] = uv


## The section of the ground along the street's near curb (golden plate hq_rebel_cell_decision, the lower third; `sec` from
## BStreetStage.section_of): the ground from the curb `width` BU toward the camera and `depth` below grade is cut away (a whole-box
## cut in the city's shaders), and in its place two tiers: the road slab's cut face, the upper tier's back wall with its pipes and
## ceiling lights, its floor with rails and a dashed platform edge, the drop to the lower tier with lit openings, the lower floor.
## `ug`: underground room slots, each {at: float (0..1 along the section), w: float (BU), tier: int (0 upper, 1 lower), kind:
## String (its StreetRoomKit dressing)}: a lit box let into the drop wall
## (RC2 rooms go there at their depth; a placeholder until they do). {} removes it.
func show_section(sec: Dictionary, ug: Array[Dictionary] = []) -> void:
	if _section != null:
		_section.queue_free()
		_section = null
	_sec_boxes.clear()
	if _view != null and _view.water != null:
		_view.water.visible = sec.is_empty()  # the sea plane at y 0 would lid the tiers below it
	if sec.is_empty() or _view == null:
		_push()
		return
	_section = Node3D.new()
	_section.name = "Section"
	add_child(_section)
	var a: Vector2 = sec["a"]
	var b: Vector2 = sec["b"]
	var lk: Vector2 = sec["look"]
	var to: Vector2 = -lk
	var g: float = float(sec["grade"])
	var d: float = float(sec["depth"])
	var w: float = float(sec["width"])
	var s_dir: Vector2 = (b - a).normalized()
	var length: float = a.distance_to(b)
	var wu: float = w * _cfg.zr_net_section_ledge_w_k
	var yu: float = g - d * _cfg.zr_net_section_ledge_k
	var yl: float = g - d
	var ys: float = g - _cfg.zr_net_section_slab_bu
	# the cut: the whole box from the curb toward the camera, from the lower floor to over the ground
	var mid: Vector2 = (a + b) * 0.5 + to * (w * 0.5)
	var top: float = g + _cfg.zr_net_section_over_bu
	var box := {"centre": Vector3(mid.x, (top + yl) * 0.5, mid.y), "half": Vector3(length * 0.5, (top - yl) * 0.5, w * 0.5),
		"s": s_dir, "t": lk, "base": yl, "top": top, "underground": true}
	_sec_boxes.append({"box": box, "ring": Color(0, 0, 0, 0), "open": 1.0, "reach": -_cfg.zr_net_section_eps_bu, "ring_on": false})
	var flat: Array = [PackedVector3Array(), PackedColorArray(), PackedVector2Array()]
	var lit: Array = [PackedVector3Array(), PackedColorArray(), PackedVector2Array()]
	var wall: Color = _cfg.zr_net_section_wall
	var flo: Color = _cfg.zr_net_section_floor
	var lamp: Color = _cfg.zr_net_section_lamp
	var vq := func(arr: Array, p0: Vector2, p1: Vector2, y0: float, y1: float, c: Color) -> void:
		_quad(arr, _w(p0, y0), _w(p1, y0), _w(p1, y1), _w(p0, y1), c)
	var hq := func(arr: Array, p0: Vector2, p1: Vector2, off0: float, off1: float, y: float, c: Color) -> void:
		_quad(arr, _w(p0 + to * off0, y), _w(p1 + to * off0, y), _w(p1 + to * off1, y), _w(p0 + to * off1, y), c)
	# the road slab's cut face and the upper tier's back wall (at the curb)
	vq.call(flat, a, b, ys, g, _cfg.zr_net_section_poche)
	var rh: float = _cfg.zr_room_floors * _cfg.zr_floor_bu
	var holes: Array = [[], []]  # per tier: [t0, t1] along the section (BU from its start)
	for slot: Dictionary in ug:
		var tc: float = length * float(slot["at"])
		(holes[clampi(int(slot.get("tier", 1)), 0, 1)] as Array).append([tc - float(slot["w"]) * 0.5, tc + float(slot["w"]) * 0.5])
	_holed_wall(flat, a, s_dir, length, yu, minf(yu + rh, ys), ys, holes[0], wall)
	# the upper floor, its rails and its dashed platform edge
	hq.call(flat, a, b, 0.0, wu, yu, flo)
	for k: float in _cfg.zr_net_section_rails:
		hq.call(lit, a, b, wu * k - _cfg.zr_walk_rail_w_bu, wu * k + _cfg.zr_walk_rail_w_bu, yu + _cfg.zr_link_lift_bu, Color(wall * _cfg.zr_net_section_rail_k, 1.0))
	var pitch: float = maxf(_cfg.zr_net_section_lamp_bu, 0.1)
	var n: int = maxi(1, int(length / pitch))
	for k in n:
		var p0: Vector2 = a + s_dir * (float(k) * pitch)
		var p1: Vector2 = p0 + s_dir * (pitch * 0.5)
		hq.call(lit, p0, p1, wu - _cfg.zr_net_section_edge_bu * 2.0, wu - _cfg.zr_net_section_edge_bu, yu + _cfg.zr_link_lift_bu, _cfg.zr_net_section_stripe)
		# the ceiling lights along the top of the back wall, the pipes under them
		var c: Vector2 = a + s_dir * ((float(k) + 0.5) * pitch) + to * _cfg.zr_net_section_proud_bu
		var lw: Vector2 = s_dir * _cfg.zr_net_lamp_bu
		vq.call(lit, c - lw, c + lw, ys - _cfg.zr_net_lamp_bu * 1.5, ys - _cfg.zr_net_lamp_bu * 0.5, lamp)
	for py: float in _cfg.zr_net_section_pipes:
		var y: float = yu + (ys - yu) * py
		vq.call(lit, a + to * _cfg.zr_net_section_proud_bu, b + to * _cfg.zr_net_section_proud_bu, y, y + _cfg.zr_net_section_pipe_bu, Color(wall * _cfg.zr_net_section_pipe_k, 1.0))
	# the drop to the lower tier with its lit openings, the lower floor
	var da: Vector2 = a + to * wu
	var db: Vector2 = b + to * wu
	_holed_wall(flat, da, s_dir, length, yl, minf(yl + rh, yu), yu, holes[1], Color(wall * _cfg.zr_net_section_drop_k, 1.0))
	hq.call(flat, a, b, wu, w, yl, Color(flo * _cfg.zr_net_section_drop_k, 1.0))
	var every: int = maxi(1, _cfg.zr_net_section_open_every)
	var oh: float = (yu - yl) * _cfg.zr_net_section_open_h_k
	for k in n:
		if k % every != floori(float(every) * 0.5):
			continue
		var ot: float = (float(k) + 0.5) * pitch
		var ow_bu: float = pitch * _cfg.zr_net_section_open_w_k * 0.5
		var in_slot := false
		for h: Array in holes[1]:
			if ot + ow_bu > float(h[0]) and ot - ow_bu < float(h[1]):
				in_slot = true
		if in_slot:
			continue  # a room slot stands there
		var c: Vector2 = da + s_dir * ot + to * _cfg.zr_net_section_proud_bu
		var ow: Vector2 = s_dir * ow_bu
		vq.call(lit, c - ow, c + ow, yl, yl + oh, Color(lamp * _cfg.zr_net_section_open_k, 1.0))
	# the underground room slots: a lit box let into its tier's wall (0 the upper tier's back wall under the road, 1 the drop
	# wall), open toward the camera through the hole left in the wall
	for slot: Dictionary in ug:
		var up: bool = int(slot.get("tier", 1)) == 0
		var c: Vector2 = (a if up else da) + s_dir * (length * float(slot["at"]))
		var hw: Vector2 = s_dir * (float(slot["w"]) * 0.5)
		var sdepth: float = _cfg.zr_room_depth_bu * _cfg.zr_net_section_slot_depth_k
		var deep: Vector2 = -to * sdepth
		var y0r: float = yu if up else yl
		var y1: float = y0r + rh
		# a kit room (its kind dressing the slot: StreetRoomKit), its open front in the wall plane, lit like the street's rooms
		var ctr: Vector2 = c + deep * 0.5
		var sbox := {"centre": Vector3(ctr.x, (y0r + y1) * 0.5, ctr.y), "half": Vector3(float(slot["w"]) * 0.5, rh * 0.5, sdepth * 0.5),
			"s": s_dir, "t": -to, "base": y0r, "top": y1, "underground": false}
		var kit_cfg: Dictionary = StreetRouteConfigData.shipped().rooms.duplicate()
		kit_cfg["prop"] = [_cfg.zr_room_prop.r, _cfg.zr_room_prop.g, _cfg.zr_room_prop.b]
		var kind: String = String(slot.get("kind", "server_rack"))
		var col: Color = kit_color(kind, false).lerp(_cfg.zr_net_section_slot_warm, _cfg.zr_net_section_slot_warm_k)
		var mesh := StreetRoomKit.build_mesh(BStreetRooms.kit_room(sbox), kind, false, col, kit_cfg, true)
		if mesh != null:
			var mi := MeshInstance3D.new()
			mi.name = "Slot"
			mi.mesh = mesh
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var mat := ShaderMaterial.new()
			mat.shader = ROOM_SHADER
			mat.set_shader_parameter(&"energy", _cfg.zr_room_energy_lit * _cfg.zr_room_net_gain * _cfg.zr_net_section_slot_k)
			mat.set_shader_parameter(&"frame_k", 0.0)
			mi.material_override = mat
			_section.add_child(mi)
	for part: Array in [[flat, _cfg.zr_net_section_gain], [lit, _cfg.zr_net_section_lit_gain]]:
		var arr: Array = part[0]
		if (arr[0] as PackedVector3Array).is_empty():
			continue
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = arr[0]
		arrays[Mesh.ARRAY_COLOR] = arr[1]
		arrays[Mesh.ARRAY_TEX_UV] = arr[2]
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := ShaderMaterial.new()
		mat.shader = FLAT_SHADER
		mat.set_shader_parameter(&"gain", float(part[1]))
		mi.material_override = mat
		_section.add_child(mi)
	_scan_in = 0
	_push()


## A wall from `a` along `s_dir`, `length` long, from `y0` to `y2`, with holes [t0, t1] (BU along it) from `y0` to `y1`.
static func _holed_wall(arr: Array, a: Vector2, s_dir: Vector2, length: float, y0: float, y1: float, y2: float, holes: Array, c: Color) -> void:
	_quad(arr, _w(a, y1), _w(a + s_dir * length, y1), _w(a + s_dir * length, y2), _w(a, y2), c)
	var cuts: Array = holes.duplicate()
	cuts.sort_custom(func(p: Array, q: Array) -> bool: return float(p[0]) < float(q[0]))
	var t: float = 0.0
	for h: Array in cuts:
		var t0: float = clampf(float(h[0]), 0.0, length)
		if t0 > t:
			_quad(arr, _w(a + s_dir * t, y0), _w(a + s_dir * t0, y0), _w(a + s_dir * t0, y1), _w(a + s_dir * t, y1), c)
		t = maxf(t, clampf(float(h[1]), 0.0, length))
	if t < length:
		_quad(arr, _w(a + s_dir * t, y0), _w(a + s_dir * length, y0), _w(a + s_dir * length, y1), _w(a + s_dir * t, y1), c)


## A walkway / stair along `pts` (BStreetRooms.walk_path): a deck `zr_walk_w_bu` wide in `col` times zr_walk_deck_k, a handrail
## each side `zr_walk_rail_bu` over it, treads every `zr_stair_tread_bu` on the sloped parts, all lit (the route's state colour).
func _walkway(pts: PackedVector3Array, col: Color, dash: float) -> void:
	var half: float = _cfg.zr_walk_w_bu * 0.5
	var parts: Array = [[pts, _cfg.zr_walk_w_bu, Color(col * _cfg.zr_walk_deck_k, 1.0)]]
	for sgn: float in [-1.0, 1.0]:
		var rail := PackedVector3Array()
		for k in pts.size():
			var d: Vector3 = pts[mini(k + 1, pts.size() - 1)] - pts[maxi(k - 1, 0)]
			d.y = 0.0
			var side: Vector3 = Vector3(-d.z, 0.0, d.x).normalized() * half * sgn
			rail.append(pts[k] + side + Vector3(0.0, _cfg.zr_walk_rail_bu, 0.0))
		parts.append([rail, _cfg.zr_walk_rail_w_bu, col])
	for k in pts.size() - 1:
		var p0: Vector3 = pts[k]
		var p1: Vector3 = pts[k + 1]
		if absf(p1.y - p0.y) < 0.01:
			continue
		var n: int = maxi(1, int(Vector2(p1.x - p0.x, p1.z - p0.z).length() / _cfg.zr_stair_tread_bu))
		var d: Vector3 = p1 - p0
		var side: Vector3 = Vector3(-d.z, 0.0, d.x).normalized() * half
		for j in n + 1:
			var c: Vector3 = p0.lerp(p1, float(j) / float(n))
			parts.append([PackedVector3Array([c - side, c + side]), _cfg.zr_walk_rail_w_bu, col])
	var mi := MeshInstance3D.new()
	mi.name = "Walk_%d" % link_count
	var mesh := ArrayMesh.new()
	for part: Array in parts:
		var m: ArrayMesh = _ribbon(part[0], float(part[1]), part[2])
		var arr: Array = m.surface_get_arrays(0)
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = LINK_SHADER
	mat.set_shader_parameter(&"gain", _cfg.zr_link_gain)
	mat.set_shader_parameter(&"dash", dash)
	mi.material_override = mat
	add_child(mi)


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
