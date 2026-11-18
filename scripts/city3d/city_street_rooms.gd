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
const FLOOR_SHADER := preload("res://shaders/city/street_floor.gdshader")
## The city shaders that carry the cut (street_room_cut.gdshaderinc).
const CUT_SHADERS: Array[String] = ["res://shaders/city/city_building.gdshader", "res://shaders/city/city_ground.gdshader",
	"res://shaders/city/wet_street.gdshader", "res://shaders/city/city_zr_road.gdshader", "res://shaders/city/city_zoom_layer.gdshader",
	"res://shaders/city/city_neon.gdshader", "res://shaders/city/route_lane.gdshader"]
## Up to this many boxes (the shader's SRC_MAX).
const MAX_BOXES := 16
const EARTH_SHADER := preload("res://shaders/city/section_earth.gdshader")
const SECTION_SHADER := preload("res://shaders/city/section_flat.gdshader")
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
var _roofs: Node3D = null
## Art (pass 4): the park frontage dress (show_park).
var _park: Node3D = null
## The section's ground cut (whole-box face cuts, appended to the room boxes in the shader arrays).
var _sec_boxes: Array[Dictionary] = []
## Netrun E10: the section plane (BStreetStage.e_cut_plane; {} = none).
var _plane: Dictionary = {}
## Netrun E11: the ground block the cut lays open (_show_earth).
var _earth: MeshInstance3D = null
## Netrun E11b: the underground plan's strata and the voids' outlines (show_under).
var _under: MeshInstance3D = null
## The rooms and links of the last show_street (tests, captures): id -> its room record as shown; the link count.
var shown: Dictionary = {}
var link_count: int = 0
## The MAINFRAME signs placed (id -> the sign's word).
var signs: Dictionary = {}


## Binds the city view (its config, camera and materials).
func setup(view: CityView3D) -> void:
	_view = view
	_cfg = view.cfg


## Art lane A (netrun E12): binds config `cfg` only, for the section stage's own world (NetrunSectionStage): no city view,
## so no city materials carry a cut; the rooms, links and section draw as ever.
func setup_stage(cfg: CityConfig) -> void:
	_view = null
	_cfg = cfg


## Shows `rooms` and `links` (replacing what was shown). A room: {id: int, box: Dictionary (BStreetRooms.room_box), kind:
## String (StreetRoomKit kind), elite: bool, col: Color (the kit's colour), energy: float, ring: Color (the ring round the
## box; alpha 0 = none), open: float (1 the wall cut, 0 the wall shown), sign: String ("" = none), sign_col: Color} and
## optionally prop (Color), spill, light (floats), frame_k (the kit frame's share, default 1), cut (false: no face cut of its
## own), glow (false: no screen / lamp glows), pool (the floor glow pool's gain, 0 = none), lamp_col (the lamp's colour;
## default zr_room_spill_col), shutter (true: art lane A, netrun E: the cut-off room's roll shutter, shutter_mesh), in_tint_k,
## in_back_k, in_prop_k (netrun E8: the lit interior's base tint toward the kind colour, its back wall light's scale, the
## furniture as the kind colour times in_prop_k), in_e (E9: the dark E interior, CityConfig zr_e_in_*), sheen (false: no
## glare sheen). A link: {pts: PackedVector3Array, col: Color, width: float (BU), dash: float
## (BU, 0 = solid), walk: bool (a walkway with rails and stairs)}.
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
		if r.has("prop") and _cfg.zr_room_in_on:
			# pass 4: the plate's lit interior (the kit's interior look), not a flat fill
			room_cfg = kit_cfg.duplicate()
			var inn: Dictionary = interior_cfg(_cfg)
			if r.has("in_tint_k"):
				# netrun E8: the interior in the kind's colour (base tint, furniture the kind colour dimmed); E9: dark
				# walls (CityConfig zr_e_in_*), LED rows on the tall props and a ceiling light strip (StreetRoomKit)
				inn["tint_k"] = float(r["in_tint_k"])
				var pc: Color = (r["col"] as Color) * float(r.get("in_prop_k", 0.0))
				inn["prop"] = [pc.r, pc.g, pc.b]
				if bool(r.get("in_e", false)):
					inn["back"] = _cfg.zr_e_in_back
					inn["floor"] = _cfg.zr_e_in_floor
					inn["side"] = _cfg.zr_e_in_side
					inn["ceil"] = _cfg.zr_e_in_ceil
					inn["led_k"] = _cfg.zr_e_in_led_k
					inn["led_step"] = _cfg.zr_e_in_led_step
					inn["strip_k"] = _cfg.zr_e_in_strip_k
				if r.has("in_over"):
					inn.merge(r["in_over"], true)  # netrun E12: the section stage's lit dioramas
			room_cfg["interior"] = inn
		elif r.has("prop"):
			# art (the plate's lit interiors): the furniture lit, not near-black silhouettes
			room_cfg = kit_cfg.duplicate()
			var pc: Color = r["prop"]
			room_cfg["prop"] = [pc.r, pc.g, pc.b]
		var mesh := StreetRoomKit.build_mesh(BStreetRooms.kit_room(box, kit_h), String(r["kind"]), bool(r.get("elite", false)),
			r["col"], room_cfg, not ug)
		if float(r.get("spill", 0.0)) > 0.0 and not ug:
			_add_spill(box, r["col"], float(r["spill"]))
		if float(r.get("pool", 0.0)) > 0.0:
			_add_pool(box, r["col"], float(r["pool"]))
		if float(r.get("light", 0.0)) > 0.0:
			# the plate's lit rooms: a warm lamp inside that also lights the walls and the gallery round the opening
			var lamp := OmniLight3D.new()
			lamp.name = "Lamp_%d" % int(r["id"])
			lamp.light_color = r.get("lamp_col", _cfg.zr_room_spill_col)
			lamp.light_energy = float(r["light"])
			lamp.omni_range = _cfg.zr_room_light_range_bu
			lamp.shadow_enabled = false
			add_child(lamp)
			var lc: Vector3 = box["centre"]
			var lt: Vector2 = box["t"]
			lamp.global_position = lc - Vector3(lt.x, 0.0, lt.y) * ((box["half"] as Vector3).z + _cfg.zr_walk_off_bu)
		if mesh != null:
			_add_mesh("Room_%d" % int(r["id"]), mesh, float(r["energy"]), float(r.get("frame_k", 1.0)))
		if r.has("prop") and float(r["open"]) > 0.0 and _cfg.zr_room_sheen_gain > 0.0 and bool(r.get("sheen", true)):
			_add_sheen(box)
		if r.has("prop") and bool(r.get("glow", not ug)):
			_room_glows(box)
		if bool(r.get("shutter", false)) and not ug:
			var shm := MeshInstance3D.new()
			shm.name = "Shutter_%d" % int(r["id"])
			shm.mesh = shutter_mesh(_cfg, box)
			shm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var smat := ShaderMaterial.new()
			smat.shader = FLAT_SHADER
			smat.set_shader_parameter(&"gain", _cfg.zr_e_shutter_gain)
			shm.material_override = smat
			add_child(shm)
		if ug:
			_add_mesh("Shaft_%d" % int(r["id"]), _shaft(box, kit_h, (r["col"] as Color) * _cfg.zr_room_shaft_k), 1.0)
		if String(r.get("sign", "")) != "":
			_add_mesh("Sign_%d" % int(r["id"]), _sign(box, String(r["sign"]), r["sign_col"]), 1.0)
			signs[int(r["id"])] = String(r["sign"])
		if _boxes.size() < MAX_BOXES and bool(r.get("cut", true)):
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


## Art (the plate's furnished rooms): a screen's glow on the back wall of `box` (a lit screen and its halo) and a desk lamp's
## warm spot on the floor, so the room reads as furnished at frame size.
func _room_glows(box: Dictionary) -> void:
	var c: Vector3 = box["centre"]
	var h: Vector3 = box["half"]
	var s: Vector2 = box["s"]
	var t: Vector2 = box["t"]
	var y0: float = float(box["base"])
	var cc := Vector2(c.x, c.z)
	var lit: Array = [PackedVector3Array(), PackedColorArray(), PackedVector2Array()]
	var glow: Array = [PackedVector3Array(), PackedColorArray(), PackedVector2Array()]
	var bw: Vector2 = cc + t * (h.z - _cfg.zr_link_lift_bu) + s * (h.x * _cfg.zr_room_screen_at)
	var sw: Vector2 = s * (_cfg.zr_room_screen_w_bu * 0.5)
	var sy0: float = y0 + _cfg.zr_room_screen_y_bu
	var sy1: float = sy0 + _cfg.zr_room_screen_h_bu
	_quad(lit, _w(bw - sw, sy0), _w(bw + sw, sy0), _w(bw + sw, sy1), _w(bw - sw, sy1), _cfg.zr_room_screen)
	var hw: Vector2 = sw * 2.2
	var hy: float = (sy1 - sy0) * 1.6
	var bg: Vector2 = bw - t * _cfg.zr_link_lift_bu
	_quad(glow, _w(bg - hw, sy0 - hy), _w(bg + hw, sy0 - hy), _w(bg + hw, sy1 + hy), _w(bg - hw, sy1 + hy), _cfg.zr_room_screen)
	var dr: float = _cfg.zr_room_desk_r_bu
	var dp: Vector2 = cc - s * (h.x * _cfg.zr_room_screen_at) + t * (h.z * 0.3)
	var yd: float = y0 + _cfg.zr_link_lift_bu
	_quad(glow, _w(dp - s * dr - t * dr, yd), _w(dp + s * dr - t * dr, yd), _w(dp + s * dr + t * dr, yd), _w(dp - s * dr + t * dr, yd), _cfg.zr_room_desk_lamp)
	for part: Array in [[lit, LINK_SHADER, _cfg.zr_room_screen_gain], [glow, GLOW_SHADER, _cfg.zr_room_glow_gain]]:
		var arr: Array = part[0]
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = arr[0]
		arrays[Mesh.ARRAY_COLOR] = arr[1]
		arrays[Mesh.ARRAY_TEX_UV] = arr[2]
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var mi := MeshInstance3D.new()
		mi.name = "RoomGlow"
		mi.mesh = mesh
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := ShaderMaterial.new()
		mat.shader = part[1]
		mat.set_shader_parameter(&"gain", float(part[2]))
		if part[1] == GLOW_SHADER:
			mat.set_shader_parameter(&"radial", true)
		mi.material_override = mat
		add_child(mi)


## The room kit colour of `kind` (content/config/street_route.tres rooms.colors; an elite router its "elite" colour).
static func kit_color(kind: String, elite: bool) -> Color:
	var rc: Dictionary = StreetRouteConfigData.shipped().rooms
	var key: String = "server_rack" if kind == "bio_lab" and not (rc["colors"] as Dictionary).has(kind) else kind  # the bio lab: the rack's light
	var rgb: Array = rc["elite"] if elite and kind == "router" else (rc["colors"] as Dictionary).get(key, rc["colors"]["router"])
	return Color(float(rgb[0]), float(rgb[1]), float(rgb[2]))


## Gives the city back its walls and drops the rooms and links.
func clear() -> void:
	_free_children()
	shown.clear()
	signs.clear()
	_boxes.clear()
	_plane = {}
	_show_earth()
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


## Art (pass 3, rooms the hero): the room's light pooled on the floor in front of `box`: the street at a street room's door
## (the ground there), the gallery floor under an underground slot (its own floor). Additive, fading out from the opening.
func _add_pool(box: Dictionary, col: Color, gain: float) -> void:
	var c: Vector3 = box["centre"]
	var h: Vector3 = box["half"]
	var s: Vector2 = box["s"]
	var t: Vector2 = box["t"]
	var f: Vector2 = Vector2(c.x, c.z) - t * h.z
	var y: float = float(box["base"])
	if not bool(box["underground"]) and _view != null and _view.model != null:
		y = _view.model.ground_at(CityIsoCamera.world_to_lot(_cfg, _w(f, y)))
	y += _cfg.zr_room_pool_lift_bu
	var hw: Vector2 = s * (h.x + _cfg.zr_room_pool_bu * 0.5)
	var out: Vector2 = -t * _cfg.zr_room_pool_bu
	var arr: Array = [PackedVector3Array(), PackedColorArray(), PackedVector2Array()]
	_quad(arr, _w(f - hw - out, y), _w(f + hw - out, y), _w(f + hw + out, y), _w(f - hw + out, y), col)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = arr[0]
	arrays[Mesh.ARRAY_COLOR] = arr[1]
	arrays[Mesh.ARRAY_TEX_UV] = arr[2]
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mi := MeshInstance3D.new()
	mi.name = "Pool"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = GLOW_SHADER
	mat.set_shader_parameter(&"gain", gain)
	mat.set_shader_parameter(&"radial", true)
	mat.set_shader_parameter(&"fall", _cfg.zr_room_pool_fall)
	mi.material_override = mat
	add_child(mi)


## Art (pass 4, the plate's glass): a faint diagonal sheen stripe across the open front of `box`, additive.
func _add_sheen(box: Dictionary) -> void:
	var c: Vector3 = box["centre"]
	var h: Vector3 = box["half"]
	var s: Vector2 = box["s"]
	var t: Vector2 = box["t"]
	var f: Vector2 = Vector2(c.x, c.z) - t * (h.z + _cfg.zr_link_lift_bu)
	var y0: float = float(box["base"])
	var y1: float = float(box["top"])
	var sw: float = h.x * 2.0 * _cfg.zr_room_sheen_w_k
	var lean: float = (y1 - y0) * 0.5
	var p0: Vector2 = f - s * (h.x * 0.4)
	var arr: Array = [PackedVector3Array(), PackedColorArray(), PackedVector2Array()]
	_quad(arr, _w(p0, y0), _w(p0 + s * sw, y0), _w(p0 + s * (sw + lean), y1), _w(p0 + s * lean, y1), Color.WHITE)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = arr[0]
	arrays[Mesh.ARRAY_COLOR] = arr[1]
	arrays[Mesh.ARRAY_TEX_UV] = arr[2]
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mi := MeshInstance3D.new()
	mi.name = "Sheen"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = GLOW_SHADER
	mat.set_shader_parameter(&"gain", _cfg.zr_room_sheen_gain)
	mat.set_shader_parameter(&"fall", 0.0)
	mi.material_override = mat
	add_child(mi)


## Art (pass 4, a gallery bay as a lit interior with depth): a box `zr_net_gal_depth_bu` out from the wall at `c` (toward `to`),
## `hw` BU half wide along `s_dir`, `oh` tall from `y0`: a gradient back wall (zr_room_in_base toward `hue`, times `wk`), a lit
## floor, darker side walls, a roof slab and dark frame bars round the open front.
func _bay_box(lit: Array, dark: Array, c: Vector2, s_dir: Vector2, to: Vector2, hw: float, y0: float, oh: float, hue: Color, wk: float) -> void:
	var gd: Vector2 = to * _cfg.zr_net_gal_depth_bu
	var ow: Vector2 = s_dir * hw
	var base: Color = _cfg.zr_room_in_base.lerp(hue, _cfg.zr_net_gal_tint_k)
	var foot := Color(base * _cfg.zr_net_gal_back.x * wk, 1.0)
	var top := Color(base * _cfg.zr_net_gal_back.y * wk, 1.0)
	var y1: float = y0 + oh
	var yf: float = y0 + _cfg.zr_link_lift_bu
	_quad_g(lit, _w(c - ow, y0), _w(c + ow, y0), _w(c + ow, y1), _w(c - ow, y1), foot, foot, top, top)
	var fl := Color(foot * _cfg.zr_net_gal_floor_k, 1.0)
	_quad_g(lit, _w(c - ow, yf), _w(c + ow, yf), _w(c + ow + gd, yf), _w(c - ow + gd, yf), foot, foot, fl, fl)
	var sd := Color(foot * _cfg.zr_net_gal_side_k, 1.0)
	var st := Color(top * _cfg.zr_net_gal_side_k, 1.0)
	for e: Vector2 in [c - ow, c + ow]:
		_quad_g(lit, _w(e, y0), _w(e + gd, y0), _w(e + gd, y1), _w(e, y1), sd, Color(sd * 0.6, 1.0), Color(st * 0.6, 1.0), st)
	_quad(dark, _w(c - ow, y1), _w(c + ow, y1), _w(c + ow + gd, y1), _w(c - ow + gd, y1), _cfg.zr_net_gal_roof)
	var fb: float = _cfg.zr_net_gal_frame_bu
	var ff: Vector2 = c + gd + to * _cfg.zr_link_lift_bu
	var fw: Vector2 = s_dir * fb
	var dk: Color = _cfg.zr_net_gal_dark
	_quad(dark, _w(ff - ow, y1 - fb), _w(ff + ow, y1 - fb), _w(ff + ow, y1), _w(ff - ow, y1), dk)
	_quad(dark, _w(ff - ow, y0), _w(ff - ow + fw, y0), _w(ff - ow + fw, y1), _w(ff - ow, y1), dk)
	_quad(dark, _w(ff + ow - fw, y0), _w(ff + ow, y0), _w(ff + ow, y1), _w(ff + ow - fw, y1), dk)


## Appends quad p0..p3 to `arr` with a colour per corner (UV as _quad).
static func _quad_g(arr: Array, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, c0: Color, c1: Color, c2: Color, c3: Color) -> void:
	var v: PackedVector3Array = arr[0]
	var cs: PackedColorArray = arr[1]
	var uv: PackedVector2Array = arr[2]
	v.append_array(PackedVector3Array([p0, p1, p2, p0, p2, p3]))
	uv.append_array(PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]))
	cs.append_array(PackedColorArray([c0, c1, c2, c0, c2, c3]))
	arr[0] = v
	arr[1] = cs
	arr[2] = uv


## Art (pass 4): the kit's lit-interior look from config (StreetRoomKit.interior_cfg).
static func interior_cfg(c: CityConfig) -> Dictionary:
	return StreetRoomKit.interior_cfg(c.zr_room_in_base, c.zr_room_in_tint_k, c.zr_room_in_back, c.zr_room_in_wash, c.zr_room_in_side,
		c.zr_room_in_ceil, c.zr_room_in_floor, c.zr_room_in_prop, c.zr_room_in_lit_k, c.zr_room_in_frame, c.zr_room_in_frame_bu)


## Art (pass 3, the lower gallery's bays): a hash in [0, 1) of bay `k` of a section salted by `salt` (its length), channel `ch`
## (each of a bay's choices draws its own channel). Pure and deterministic.
static func gal_hash(k: int, salt: int, ch: int) -> float:
	var h: int = (k * 73856093) ^ (salt * 19349663) ^ (ch * 83492791)
	h = (h ^ (h >> 13)) * 1274126177
	h = h ^ (h >> 16)
	return float(posmod(h, 10007)) / 10007.0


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
		if ch == _apron or ch == _shops or ch == _section or ch == _roofs or ch == _park or ch == _earth or ch == _under:  # pass 5: the park dress too (pass 4 lost it on every room rebuild)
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
	# the section's whole-box cut first (it opens the lower third), then the rooms' (the counted rooms lead their list)
	var all: Array[Dictionary] = _sec_boxes.duplicate()
	for e: Dictionary in _boxes:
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
	_push_plane()
	_push_eye()


## Netrun E10: sets the section plane `pl` (BStreetStage.e_cut_plane's; {} = none) on every cut material.
func set_plane(pl: Dictionary) -> void:
	_plane = pl
	_show_earth()
	_push()


## Netrun E11: the ground block under grade the section cut lays open (the plane's earth: CityConfig zr_e_cut_earth_*), drawn
## from inside (EARTH_SHADER: poche strata, a bright lip at grade and along the cut). None without a plane or with
## zr_e_cut_earth_on off.
func _show_earth() -> void:
	_show_earth_mesh()
	if _view != null and _view.water != null:
		_view.water.visible = _section == null and not _earth_on()  # the sea plane at y 0 would lid the earth


## Netrun E11b: the underground plan `plan` (BStreetStage.e_layout_under's: strata in world terms, the frame n / ax / front /
## grade) drawn on the section: each stratum a flat block in its kind's colour (zr_e_ug_cols) just in front of the ground
## block's back, a thin bright outline round each, and round every void of `voids` (the reachable section rooms' boxes) and
## along the grade at the cut. {} removes it.
func show_under(plan: Dictionary, voids: Array[Dictionary]) -> void:
	if _under != null and is_instance_valid(_under):
		_under.queue_free()
	_under = null
	if plan.is_empty() or _cfg == null or _plane.is_empty():
		return
	var m: ArrayMesh = under_mesh(_cfg, plan, voids, float((_plane.get("earth", Vector4.ZERO) as Vector4).z), float(_plane["off"]))
	if m == null:
		return
	_under = MeshInstance3D.new()
	_under.name = "SectionUnder"
	_under.mesh = m
	_under.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = SECTION_SHADER
	_under.material_override = mat
	add_child(_under)


## Netrun E11b (pure): the section's strata and outlines as one vertex-coloured mesh: each stratum of `plan` a quad facing
## the camera at the ground block's back `back` (n . w.xz) nudged toward the camera, its outline and every void's front outline
## (`voids`: boxes) and the grade line at the cut `off`, zr_e_ug_edge_bu wide. null with nothing to draw.
static func under_mesh(cfg: CityConfig, plan: Dictionary, voids: Array[Dictionary], back: float, off: float) -> ArrayMesh:
	var n: Vector2 = plan.get("n", Vector2.ZERO)
	var ax: Vector2 = plan.get("ax", Vector2.ZERO)
	if n == Vector2.ZERO:
		return null
	var v := PackedVector3Array()
	var c := PackedColorArray()
	var edge: Color = Palette.TEXT_MID * cfg.zr_e_cut_edge_gain
	edge.a = 1.0
	var ew: float = cfg.zr_e_ug_edge_bu
	# E11d: the section face stands at the cut (`off`), not at the ground block's back: from an eye over grade the street
	# behind the cut would lid anything further back. The room voids are holes in it (the rooms stand just behind).
	var bp: float = (off - cfg.zr_e_ug_face_bu) if cfg.zr_e_ug_at_cut else back + 0.04
	var holes: Array[Rect2] = []
	var vr: Array[Rect2] = []
	for box: Dictionary in voids:
		var lo: float = INF
		var hi: float = -INF
		for w: Vector3 in BStreetRooms.corners(box):
			lo = minf(lo, ax.dot(Vector2(w.x, w.z)))
			hi = maxf(hi, ax.dot(Vector2(w.x, w.z)))
		var r := Rect2(lo, float(box["base"]), hi - lo, float(box["top"]) - float(box["base"]))
		vr.append(r)
		if cfg.zr_e_ug_at_cut:
			holes.append(r)
	var quad := func(a0: float, a1: float, y0: float, y1: float, np: float, col: Color) -> void:
		var p00 := ax * a0 + n * np
		var p10 := ax * a1 + n * np
		var q := [Vector3(p00.x, y0, p00.y), Vector3(p10.x, y0, p10.y), Vector3(p10.x, y1, p10.y), Vector3(p00.x, y1, p00.y)]
		var lc: Color = col.srgb_to_linear()  # FLAT_SHADER writes the vertex colour as linear albedo
		for i: int in [0, 1, 2, 0, 2, 3]:
			v.append(q[i])
			c.append(lc)
	var face := func(a0: float, a1: float, y0: float, y1: float, np: float, col: Color) -> void:
		for r: Rect2 in sub_rects(Rect2(a0, y0, a1 - a0, y1 - y0), holes):
			quad.call(r.position.x, r.end.x, r.position.y, r.end.y, np, col)
	var frame := func(a0: float, a1: float, y0: float, y1: float, np: float) -> void:
		face.call(a0, a1, y0, y0 + ew, np, edge)
		face.call(a0, a1, y1 - ew, y1, np, edge)
		face.call(a0, a0 + ew, y0, y1, np, edge)
		face.call(a1 - ew, a1, y0, y1, np, edge)
	for st: Dictionary in plan.get("strata", []):
		var col: Color = cfg.zr_e_ug_cols.get(String(st["kind"]), Color(0.15, 0.15, 0.18))
		face.call(float(st["a0"]), float(st["a1"]), float(st["y0"]), float(st["y1"]), bp, col)
		frame.call(float(st["a0"]), float(st["a1"]), float(st["y0"]), float(st["y1"]), bp + 0.02)
		if cfg.zr_e_ug_kit_on:
			for p: Dictionary in under_kit(cfg, st):
				face.call(float(p["a0"]), float(p["a1"]), float(p["y0"]), float(p["y1"]), bp + 0.01, p["col"])
	for vi in voids.size():
		var f: float = -INF
		for w: Vector3 in BStreetRooms.corners(voids[vi]):
			f = maxf(f, n.dot(Vector2(w.x, w.z)))
		var r2: Rect2 = vr[vi]
		var np2: float = bp + 0.03 if cfg.zr_e_ug_at_cut else f + 0.03
		# the void's bright edge, just outside its hole
		quad.call(r2.position.x - ew, r2.end.x + ew, r2.position.y - ew, r2.position.y, np2, edge)
		quad.call(r2.position.x - ew, r2.end.x + ew, r2.end.y, r2.end.y + ew, np2, edge)
		quad.call(r2.position.x - ew, r2.position.x, r2.position.y, r2.end.y, np2, edge)
		quad.call(r2.end.x, r2.end.x + ew, r2.position.y, r2.end.y, np2, edge)
	var g: float = float(plan.get("grade", 0.0))
	var all_a0: float = INF
	var all_a1: float = -INF
	for st: Dictionary in plan.get("strata", []):
		all_a0 = minf(all_a0, float(st["a0"]))
		all_a1 = maxf(all_a1, float(st["a1"]))
	if all_a0 < all_a1:
		quad.call(all_a0, all_a1, g - ew, g + ew * 0.5, off - 0.02, edge)
	if v.is_empty():
		return null
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_COLOR] = c
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


## Netrun E11d (pure): the infrastructure kit of stratum `st` ({kind, a0, a1, y0, y1}, world BU) as flat parts
## [{a0, a1, y0, y1, col}] on the section, by kind (a first pass, no per-element polish): utility pipe runs, a duct bank's
## conduit grid, a basement's parking bays and columns, the sewer main's pipe, the metro's train at half light, the
## station's platform and riders' bench, the tunnel's lining ribs, the footing's hatching. Sizes zr_e_ug_kit_*.
static func under_kit(cfg: CityConfig, st: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var a0: float = float(st["a0"])
	var a1: float = float(st["a1"])
	var y0: float = float(st["y0"])
	var y1: float = float(st["y1"])
	var h: float = y1 - y0
	var k: Vector4 = cfg.zr_e_ug_kit  # x: a pipe's height, y: the bay / rib pitch, z: a column's width, w: an inset
	var add := func(p0: float, p1: float, q0: float, q1: float, col: Color) -> void:
		if p1 - p0 > 0.001 and q1 - q0 > 0.001:
			out.append({"a0": p0, "a1": p1, "y0": q0, "y1": q1, "col": col})
	var lit: Color = cfg.zr_e_ug_kit_lit
	match String(st["kind"]):
		"utility":
			for i in 3:
				var y: float = y0 + h * (0.25 + 0.25 * float(i))
				add.call(a0, a1, y - k.x * 0.5, y + k.x * 0.5, [Color(0.36, 0.3, 0.2), Color(0.22, 0.32, 0.36), Color(0.34, 0.22, 0.2)][i])
		"duct_bank":
			var a: float = a0 + k.w
			while a + k.x < a1 - k.w:
				for j in 2:
					var y2: float = y0 + h * (0.3 + 0.4 * float(j))
					add.call(a, a + k.x, y2 - k.x * 0.5, y2 + k.x * 0.5, Color(0.08, 0.08, 0.1))
				a += k.x * 2.0
		"basement":
			add.call(a0, a1, y0, y0 + k.w * 0.5, Color(0.2, 0.2, 0.22))  # the slab
			var b: float = a0 + k.y
			while b < a1 - k.z:
				add.call(b - k.z * 0.5, b + k.z * 0.5, y0, y1, Color(0.19, 0.19, 0.22))  # columns
				add.call(b - k.y * 0.5 + k.w, b - k.w, y0 + k.w * 0.5, y0 + k.w * 0.5 + k.x * 0.2, Color(0.55, 0.5, 0.3))  # bay line
				b += k.y
			add.call(a0 + k.w, a1 - k.w, y1 - k.x * 0.3, y1 - k.x * 0.15, lit * 0.6)  # the ceiling light strip
		"sewer":
			var m: float = (y0 + y1) * 0.5
			add.call(a0, a1, m - h * 0.32, m + h * 0.32, Color(0.1, 0.09, 0.09))  # the pipe's bore
			add.call(a0, a1, m - h * 0.32, m - h * 0.18, Color(0.16, 0.24, 0.24))  # the water
			add.call(a0, a1, m + h * 0.32, m + h * 0.38, Color(0.32, 0.2, 0.15))  # the brick crown
		"metro":
			add.call(a0, a1, y0 + k.w, y0 + k.w * 1.5, Color(0.25, 0.25, 0.28))  # the track bed
			var c: float = a0 + k.w
			while c + k.y * 1.6 < a1 - k.w:
				add.call(c, c + k.y * 1.5, y0 + k.w * 1.5, y0 + h * 0.62, Color(0.2, 0.22, 0.26))  # a car
				add.call(c + k.w, c + k.y * 1.5 - k.w, y0 + h * 0.42, y0 + h * 0.54, lit * cfg.zr_e_ug_train_k)  # windows
				c += k.y * 1.6
		"station":
			add.call(a0, a1, y0, y0 + h * 0.18, Color(0.3, 0.3, 0.33))  # the platform
			add.call(a0, a1, y0 + h * 0.18, y0 + h * 0.2, Color(0.8, 0.7, 0.2))  # its edge line
			add.call(a0 + k.w, a1 - k.w, y1 - k.x * 0.3, y1 - k.x * 0.15, lit * 0.7)  # the light strip
		"tunnel":
			var r: float = a0 + k.y * 0.5
			while r < a1:
				add.call(r - k.z * 0.25, r + k.z * 0.25, y0 + k.w, y1 - k.w, Color(0.22, 0.21, 0.24))  # lining ribs
				r += k.y * 0.5
		"footing":
			add.call(a0, a1, y0, y1, Color(0.3, 0.3, 0.33))
	return out


## Rect `r` less every rect of `holes` (axis-aligned, in the section's along / height terms): the pieces left, in order. Pure.
static func sub_rects(r: Rect2, holes: Array[Rect2]) -> Array[Rect2]:
	var parts: Array[Rect2] = [r]
	for h: Rect2 in holes:
		var next: Array[Rect2] = []
		for p: Rect2 in parts:
			var i: Rect2 = p.intersection(h)
			if not p.intersects(h) or i.size.x <= 0.0001 or i.size.y <= 0.0001:
				next.append(p)
				continue
			if i.position.y > p.position.y:
				next.append(Rect2(p.position.x, p.position.y, p.size.x, i.position.y - p.position.y))
			if i.end.y < p.end.y:
				next.append(Rect2(p.position.x, i.end.y, p.size.x, p.end.y - i.end.y))
			if i.position.x > p.position.x:
				next.append(Rect2(p.position.x, i.position.y, i.position.x - p.position.x, i.size.y))
			if i.end.x < p.end.x:
				next.append(Rect2(i.end.x, i.position.y, p.end.x - i.end.x, i.size.y))
		parts = next
	return parts


func _earth_on() -> bool:
	return _earth != null and is_instance_valid(_earth) and not _earth.is_queued_for_deletion()


func _show_earth_mesh() -> void:
	if _earth != null and is_instance_valid(_earth) and str(_earth.get_meta(&"plane", "")) == str(_plane):
		return  # the same plane: the same block
	if _earth != null and is_instance_valid(_earth):
		_earth.queue_free()
	_earth = null
	if _plane.is_empty() or _cfg == null or not _cfg.zr_e_cut_earth_on or not _plane.has("earth"):
		return
	var n: Vector2 = _plane["n"]
	var span: Vector4 = _plane["span"]
	var e: Vector4 = _plane["earth"]
	var off: float = float(_plane["off"])
	var ax := Vector2(-n.y, n.x)
	var size := Vector3(span.y - span.x, e.x - e.y, off - e.z)
	if size.x <= 0.0 or size.y <= 0.0 or size.z <= 0.0:
		return
	var ca: float = (span.x + span.y) * 0.5
	var cn: float = (off + e.z) * 0.5
	var c2: Vector2 = ax * ca + n * cn
	var bx := Vector3(ax.x, 0.0, ax.y)
	var bz := Vector3(n.x, 0.0, n.y)
	if bx.cross(Vector3.UP).dot(bz) < 0.0:
		bx = -bx  # a proper rotation: cull_front stays the inside
	var bm := BoxMesh.new()
	bm.size = size
	_earth = MeshInstance3D.new()
	_earth.name = "SectionEarth"
	_earth.mesh = bm
	_earth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_earth.transform = Transform3D(Basis(bx, Vector3.UP, bz), Vector3(c2.x, (e.x + e.y) * 0.5, c2.y))
	var edge: Color = Palette.TEXT_MID * _cfg.zr_e_cut_edge_gain
	var mat := ShaderMaterial.new()
	mat.shader = EARTH_SHADER
	mat.set_shader_parameter(&"poche", _cfg.zr_e_cut_poche_col)
	mat.set_shader_parameter(&"strata_k", _cfg.zr_e_cut_strata_k)
	mat.set_shader_parameter(&"strata_tones", _cfg.zr_e_cut_strata_tones)
	var sc: PackedColorArray = _cfg.zr_e_cut_strata_cols
	if sc.size() >= 4:
		mat.set_shader_parameter(&"s_paving", sc[0])
		mat.set_shader_parameter(&"s_fill", sc[1])
		mat.set_shader_parameter(&"s_clay", sc[2])
		mat.set_shader_parameter(&"s_rock", sc[3])
	mat.set_shader_parameter(&"s_depth", _cfg.zr_e_cut_strata_depth)
	mat.set_shader_parameter(&"edge", Color(edge.r, edge.g, edge.b))
	mat.set_shader_parameter(&"grade_y", e.x)
	mat.set_shader_parameter(&"strata_bu", _cfg.zr_e_cut_strata_bu)
	mat.set_shader_parameter(&"edge_bu", _cfg.zr_e_cut_edge_bu)
	mat.set_shader_parameter(&"plane", Vector3(n.x, n.y, off))
	mat.set_shader_parameter(&"extent", Vector4(span.x, span.y, e.y, e.z))
	_earth.material_override = mat
	_earth.set_meta(&"plane", str(_plane))
	add_child(_earth)


func _push_plane() -> void:
	var on: bool = not _plane.is_empty()
	var n: Vector2 = _plane.get("n", Vector2.ZERO)
	var edge: Color = Palette.TEXT_MID * (_cfg.zr_e_cut_edge_gain if _cfg != null else 1.0)
	for m in _mats:
		m.set_shader_parameter(&"src_pl_on", 1 if on else 0)
		m.set_shader_parameter(&"src_pl", Vector4(n.x, n.y, float(_plane.get("off", 0.0)), 0.0))
		m.set_shader_parameter(&"src_pl_span", _plane.get("span", Vector4.ZERO))
		m.set_shader_parameter(&"src_pl_poche", Palette.NIGHT_STREET)
		m.set_shader_parameter(&"src_pl_edge", Color(edge.r, edge.g, edge.b))
		m.set_shader_parameter(&"src_pl_edge_bu", _cfg.zr_e_cut_edge_bu if _cfg != null else 0.0)
	# E11: the street's own dress (the section tiers, the shop band, the pools, the links) is cut by the same plane
	var todo: Array[Node] = [self]
	while not todo.is_empty():
		var nd: Node = todo.pop_back()
		todo.append_array(nd.get_children())
		var gi := nd as GeometryInstance3D
		if gi == null or not (gi.material_override is ShaderMaterial):
			continue
		var sm := gi.material_override as ShaderMaterial
		if sm.shader != FLAT_SHADER and sm.shader != GLOW_SHADER and sm.shader != LINK_SHADER:
			continue
		sm.set_shader_parameter(&"ep_on", 1 if on else 0)
		sm.set_shader_parameter(&"ep", Vector3(n.x, n.y, float(_plane.get("off", 0.0))))
		sm.set_shader_parameter(&"ep_span", _plane.get("span", Vector4.ZERO))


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
	var pool: Array = [PackedVector3Array(), PackedColorArray(), PackedVector2Array()]
	var dark: Array = [PackedVector3Array(), PackedColorArray(), PackedVector2Array()]
	var refl: Array = [PackedVector3Array(), PackedColorArray(), PackedVector2Array()]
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
		if bool(sh.get("infill", false)):
			# a shop pavilion on an empty frontage lot: a low dark box behind its storefront (front over the fascia, sides, roof)
			var dp: Vector2 = -n * _cfg.zr_sb_infill_depth_bu
			var yt: float = float(sh["base"]) + _cfg.zr_sb_infill_h_bu
			var pc: Color = _cfg.zr_sb_infill_col
			_quad(dark, _w(a, y2), _w(b, y2), _w(b, yt), _w(a, yt), pc)
			_quad(dark, _w(a + dp, float(sh["base"])), _w(a, float(sh["base"])), _w(a, yt), _w(a + dp, yt), Color(pc * 0.7, 1.0))
			_quad(dark, _w(b, float(sh["base"])), _w(b + dp, float(sh["base"])), _w(b + dp, yt), _w(b, yt), Color(pc * 0.7, 1.0))
			_quad(dark, _w(a, yt), _w(b, yt), _w(b + dp, yt), _w(a + dp, yt), Color(pc * 1.3, 1.0))
		var o: Vector2 = n * _cfg.zr_sb_out_bu
		var aw: Vector2 = n * _cfg.zr_sb_awning_bu
		var sp: Vector2 = n * _cfg.zr_sb_spill_bu
		var dy: float = _cfg.zr_sb_awning_drop_bu
		var sk: int = int(sh.get("sign_key", sh.get("key", 0)))
		var bay: int = int(sh.get("bay", 0))
		# pass 4 (the plate's shopfront: a bright interior behind glass in a dark frame): the window a gradient from a white-lit
		# foot to its colour at the top, dark mullions at its ends and under the fascia, a dark counter, a sheen stripe
		var wf := Color((col * _cfg.zr_sb_window_k).lerp(_cfg.zr_room_in_base, _cfg.zr_sb_in_white), 1.0)
		var wt := Color(wf.lerp(col * _cfg.zr_sb_window_k, 0.5) * _cfg.zr_sb_in_top, 1.0)
		_quad_g(lit, _w(a + o, y0), _w(b + o, y0), _w(b + o, y1), _w(a + o, y1), wf, wf, wt, wt)
		var o3: Vector2 = n * (_cfg.zr_sb_out_bu + _cfg.zr_link_lift_bu)
		var ud3: Vector2 = (b - a).normalized()
		var fw3: float = a.distance_to(b)
		var mb: Vector2 = ud3 * _cfg.zr_sb_mullion_bu
		var mc: Color = _cfg.zr_net_gal_dark
		_quad(dark, _w(a + o3, y0), _w(a + o3 + mb, y0), _w(a + o3 + mb, y1), _w(a + o3, y1), mc)
		_quad(dark, _w(b + o3 - mb, y0), _w(b + o3, y0), _w(b + o3, y1), _w(b + o3 - mb, y1), mc)
		_quad(dark, _w(a + o3, y1 - _cfg.zr_sb_mullion_bu), _w(b + o3, y1 - _cfg.zr_sb_mullion_bu), _w(b + o3, y1), _w(a + o3, y1), mc)
		var ch: float = y0 + (y1 - y0) * _cfg.zr_sb_counter_k
		_quad(dark, _w(a + o3 + mb, y0), _w(b + o3 - mb, y0), _w(b + o3 - mb, ch), _w(a + o3 + mb, ch), mc)
		var shw: float = fw3 * _cfg.zr_sb_sheen_w_k
		var sx0: Vector2 = a + o3 + ud3 * (fw3 * 0.3)
		var shc := Color(wf.lerp(Color.WHITE, _cfg.zr_sb_sheen_k), 1.0)
		_quad(lit, _w(sx0, ch), _w(sx0 + ud3 * shw, ch), _w(sx0 + ud3 * (shw + (y1 - ch) * 0.6), y1 - _cfg.zr_sb_mullion_bu),
			_w(sx0 + ud3 * ((y1 - ch) * 0.6), y1 - _cfg.zr_sb_mullion_bu), shc)
		_quad(lit, _w(a + o, y1), _w(b + o, y1), _w(b + o, y2), _w(a + o, y2), Color(col * _cfg.zr_sb_board_k, 1.0))
		# the fascia's word (the curated sign pool, CityStreetPlan.fit_text; none when no word fits), lit letters on the board
		var cell: float = _cfg.zr_sb_fascia_bu * _cfg.zr_sb_letter_k / 5.0
		var face_w: float = a.distance_to(b)
		var word: String = CityStreetPlan.fit_text(_cfg, sk, 0, 0, cell, face_w - cell * 2.0)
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
		var jn: Vector2 = (b - a).normalized() * _cfg.zr_sb_spill_join_bu
		# pass 5: a soft warm-white pool, the storefront's colour only a tint in it (zr_sb_pool_*)
		_quad(pool, _w(a - jn + o, yg), _w(b + jn + o, yg), _w(b + jn + o + sp, yg), _w(a - jn + o + sp, yg),
			_cfg.zr_sb_pool_col.lerp(col, _cfg.zr_sb_pool_tint))
		# the wet road's reflections of the band: broken streaks out across the road under the storefront, the fascia and the blade
		var face: float = a.distance_to(b)
		var ud: Vector2 = (b - a) / maxf(face, 0.001)
		var segs: int = maxi(1, _cfg.zr_sb_refl_segs)
		var seg_l: float = _cfg.zr_sb_refl_bu / float(segs)
		var yr: float = yg - _cfg.zr_net_walk_rise_bu
		for st: Vector2 in [Vector2(0.3, 0.0), Vector2(0.7, 1.0), Vector2(0.9, 2.0)]:
			var sc: Color = col if st.y < 1.5 else _cfg.zr_sb_cols[(int(sh["col"]) + 2) % _cfg.zr_sb_cols.size()]
			var sx: Vector2 = a + ud * (face * st.x)
			var hw: Vector2 = ud * (face * _cfg.zr_sb_refl_w_k * (0.5 if st.y < 0.5 else 0.25))
			for j in segs:
				var d0: float = _cfg.zr_sb_refl_from_bu + seg_l * float(j)
				var d1: float = d0 + seg_l * _cfg.zr_sb_refl_fill
				var fk: float = 1.0 - float(j) / float(segs)
				_quad(refl, _w(sx - hw + n * d0, yr), _w(sx + hw + n * d0, yr), _w(sx + hw + n * d1, yr), _w(sx - hw + n * d1, yr), Color(sc * fk, 1.0))
		# a blade sign standing out from the wall by the shop's right end, over the fascia, in the next colour along
		var bc: Color = _cfg.zr_sb_cols[(int(sh["col"]) + 2) % _cfg.zr_sb_cols.size()]
		var sdir: Vector2 = (b - a).normalized()
		var bp: Vector2 = b - sdir * _cfg.zr_sb_blade_in_bu
		var by0: float = y2 + _cfg.zr_sb_blade_gap_bu
		if bay % 2 == 1 or int(sh.get("bays", 1)) == 1:
			_quad(lit, _w(bp + n * _cfg.zr_sb_out_bu, by0), _w(bp + n * _cfg.zr_sb_blade_out_bu, by0), _w(bp + n * _cfg.zr_sb_blade_out_bu, by0 + _cfg.zr_sb_blade_h_bu),
				_w(bp + n * _cfg.zr_sb_out_bu, by0 + _cfg.zr_sb_blade_h_bu), Color(bc, 1.0))
		# a pole at the shop's left end out at the kerb (its wires join the next pole's top)
		var pp: Vector2 = a + n * _cfg.zr_sb_pole_out_bu
		var pw: Vector2 = sdir * _cfg.zr_sb_pole_w_bu * 0.5
		if bay % maxi(_cfg.zr_sb_pole_every, 1) == 0:
			_quad(dark, _w(pp - pw, yg), _w(pp + pw, yg), _w(pp + pw, yg + _cfg.zr_sb_pole_h_bu), _w(pp - pw, yg + _cfg.zr_sb_pole_h_bu), _cfg.zr_sb_pole_col)
			tops.append(_w(pp, yg + _cfg.zr_sb_pole_h_bu))
		# the second sign row: rectangular signs standing out from the wall on floors 1-2, a small neon word each (Solace pool)
		for r: int in _cfg.zr_sb_row_floors.size():
			if posmod(sk + r, maxi(_cfg.zr_sb_row_every, 1)) != 0:
				continue
			var fl: int = _cfg.zr_sb_row_floors[r]
			var rw: float = face_w * _cfg.zr_sb_row_w_k
			var ru: float = (face_w - rw) * (0.2 + 0.6 * float((sk + r) % 3) * 0.5)
			var ry0: float = float(sh["base"]) + float(fl) * _cfg.zr_floor_bu + _cfg.zr_sb_row_lift_bu
			var ry1: float = ry0 + _cfg.zr_sb_row_h_bu
			var ro: Vector2 = n * _cfg.zr_sb_row_out_bu
			var r0: Vector2 = a + sdir * ru + ro
			var r1: Vector2 = r0 + sdir * rw
			var rcol: Color = _cfg.zr_sb_cols[(int(sh["col"]) + 3 + r) % _cfg.zr_sb_cols.size()]
			_quad(lit, _w(r0, ry0), _w(r1, ry0), _w(r1, ry1), _w(r0, ry1), Color(rcol * _cfg.zr_sb_row_board_k, 1.0))
			var rcell: float = _cfg.zr_sb_row_h_bu * _cfg.zr_sb_letter_k / 5.0
			var rword: String = CityStreetPlan.fit_text(_cfg, sk, fl, r + 1, rcell, rw - rcell * 2.0)
			if rword != "":
				var ro2: Vector2 = n * (_cfg.zr_sb_row_out_bu + _cfg.zr_link_lift_bu)
				var ru0: float = ru + (rw - CityStreetPlan.text_width(rword, rcell)) * 0.5
				var rv0: float = ry0 + (_cfg.zr_sb_row_h_bu - rcell * 5.0) * 0.5
				var rlc := Color(rcol.lerp(Color.WHITE, _cfg.zr_sb_fascia_white), 1.0)
				for rc: Vector4 in CityStreetPlan.text_rects(rword, rcell, ru0, rv0):
					_quad(lit, _w(a + ro2 + sdir * rc.x, rc.z), _w(a + ro2 + sdir * rc.y, rc.z), _w(a + ro2 + sdir * rc.y, rc.w),
						_w(a + ro2 + sdir * rc.x, rc.w), rlc)
		# a lit kiosk / stall on the sidewalk in front of every `zr_sb_kiosk_every`-th shop (by its key): front, top and its pool
		if _cfg.zr_sb_kiosk_every > 0 and posmod(sk, _cfg.zr_sb_kiosk_every) == 0:
			var kc: Vector2 = (a + b) * 0.5 + n * _cfg.zr_sb_kiosk_out_bu
			var kw: Vector2 = sdir * _cfg.zr_sb_kiosk_w_bu * 0.5
			var kd: Vector2 = n * _cfg.zr_sb_kiosk_d_bu
			var kcol: Color = _cfg.zr_sb_cols[(int(sh["col"]) + 1) % _cfg.zr_sb_cols.size()]
			var kh: float = yg + _cfg.zr_sb_kiosk_h_bu
			_quad(lit, _w(kc - kw + kd, yg), _w(kc + kw + kd, yg), _w(kc + kw + kd, kh), _w(kc - kw + kd, kh), Color(kcol, 1.0))
			_quad(lit, _w(kc - kw, kh), _w(kc + kw, kh), _w(kc + kw + kd, kh), _w(kc - kw + kd, kh), Color(kcol * _cfg.zr_sb_awning_k, 1.0))
			_quad(pool, _w(kc - kw * 2.0 + kd, yg), _w(kc + kw * 2.0 + kd, yg), _w(kc + kw * 2.0 + kd + sp, yg), _w(kc - kw * 2.0 + kd + sp, yg),
				_cfg.zr_sb_pool_col.lerp(kcol, _cfg.zr_sb_pool_tint))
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
	for part: Array in [[lit, LINK_SHADER, _cfg.zr_sb_gain], [glow, GLOW_SHADER, _cfg.zr_sb_spill_gain], [dark, FLAT_SHADER, 1.0],
			[refl, GLOW_SHADER, _cfg.zr_sb_refl_gain], [pool, GLOW_SHADER, _cfg.zr_sb_spill_gain, true]]:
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
		if part.size() > 3:
			mat.set_shader_parameter(&"edge_soft", _cfg.zr_sb_pool_soft)
			mat.set_shader_parameter(&"fall", _cfg.zr_sb_pool_fall)
		mi.material_override = mat
		_shops.add_child(mi)


## Art (pass 4, a park on the frontage, CityNetrunPlate.park_inputs): per park lot a hedge and a railing along its street edge
## (a gap where a lit path runs in), a path lamp with its pool, now and then a kiosk; at each of `entrances` (world x/z) within a
## park lot's edge, a plaza / subway entrance (a dark box with a lit sign and a lit stairwell). [] removes it.
func show_park(parks: Array[Dictionary], entrances: Array[Vector2]) -> void:
	if _park != null:
		_park.queue_free()
		_park = null
	if parks.is_empty() or _view == null:
		return
	_park = Node3D.new()
	_park.name = "Park"
	add_child(_park)
	var lit: Array = [PackedVector3Array(), PackedColorArray(), PackedVector2Array()]
	var dark: Array = [PackedVector3Array(), PackedColorArray(), PackedVector2Array()]
	var path: Array = [PackedVector3Array(), PackedColorArray(), PackedVector2Array()]
	var pools: Array = [PackedVector3Array(), PackedColorArray(), PackedVector2Array()]
	var hc: Color = _cfg.zr_net_park_hedge
	var dk: Color = _cfg.zr_net_gal_dark
	for pk: Dictionary in parks:
		var a: Vector2 = pk["a"]
		var b: Vector2 = pk["b"]
		var n: Vector2 = pk["n"]
		var y: float = float(pk["base"]) + _cfg.zr_net_apron_lift_bu + _cfg.zr_net_walk_rise_bu
		var key: int = int(pk["key"])
		var ud: Vector2 = (b - a).normalized()
		var lw: float = a.distance_to(b)
		var mid: Vector2 = (a + b) * 0.5
		var inner: bool = int(pk.get("depth", 0)) > 0
		var ent := false
		for e: Vector2 in entrances:
			var u: float = (e - a).dot(ud)
			if u >= 0.0 and u < lw and not inner:
				ent = true
		_park_inner(pk, lit, dark, path, pools)
		if inner:
			continue  # pass 5: a park lot behind the frontage: its lamps, cross path and pavilion only
		var has_path: bool = not ent and posmod(key, maxi(_cfg.zr_net_park_path_every, 1)) == 0
		var gap: float = _cfg.zr_net_park_path_w_bu * 0.5 if has_path else 0.0
		gap = maxf(gap, _cfg.zr_net_park_ent_w_bu * 0.5 if ent else 0.0)
		var hi: Vector2 = -n * _cfg.zr_net_park_hedge_in_bu
		var hd: Vector2 = -n * _cfg.zr_net_park_hedge_d_bu
		var yh: float = y + _cfg.zr_net_park_hedge_h_bu
		for seg: Vector2 in [Vector2(0.0, lw * 0.5 - gap), Vector2(lw * 0.5 + gap, lw)]:
			if seg.y - seg.x < 0.2:
				continue
			var p0: Vector2 = a + ud * seg.x + hi
			var p1: Vector2 = a + ud * seg.y + hi
			_quad(dark, _w(p0, y), _w(p1, y), _w(p1, yh), _w(p0, yh), hc)
			_quad(dark, _w(p0, yh), _w(p1, yh), _w(p1 + hd, yh), _w(p0 + hd, yh), Color(hc * 1.4, 1.0))
			# the railing in front of the hedge: a top rail and posts
			var r0: Vector2 = p0 + n * (_cfg.zr_net_park_hedge_in_bu * 0.5)
			var r1: Vector2 = p1 + n * (_cfg.zr_net_park_hedge_in_bu * 0.5)
			var yr: float = y + _cfg.zr_net_park_rail_bu
			_quad(dark, _w(r0, yr - _cfg.zr_walk_rail_w_bu * 2.0), _w(r1, yr - _cfg.zr_walk_rail_w_bu * 2.0), _w(r1, yr), _w(r0, yr), dk)
			var np: int = maxi(1, int((seg.y - seg.x) / maxf(_cfg.zr_net_park_post_bu, 0.3)))
			for j in np + 1:
				var pp: Vector2 = r0.lerp(r1, float(j) / float(np))
				_quad(dark, _w(pp - ud * _cfg.zr_walk_rail_w_bu, y), _w(pp + ud * _cfg.zr_walk_rail_w_bu, y), _w(pp + ud * _cfg.zr_walk_rail_w_bu, yr),
					_w(pp - ud * _cfg.zr_walk_rail_w_bu, yr), dk)
		if has_path:
			var pw: Vector2 = ud * (_cfg.zr_net_park_path_w_bu * 0.5)
			var pl: Vector2 = -n * _cfg.zr_net_park_path_bu
			var yp: float = y + _cfg.zr_link_lift_bu
			_quad(path, _w(mid - pw, yp), _w(mid + pw, yp), _w(mid + pw + pl, yp), _w(mid - pw + pl, yp), _cfg.zr_net_park_path)
		# a path lamp by the lot's edge, a third along, and its pool
		var lp: Vector2 = a + ud * (lw * 0.25) + hi * 0.5
		var lh: float = y + _cfg.zr_net_park_lamp_h_bu
		var pwd: Vector2 = ud * _cfg.zr_walk_rail_w_bu * 1.2
		_quad(dark, _w(lp - pwd, y), _w(lp + pwd, y), _w(lp + pwd, lh), _w(lp - pwd, lh), dk)
		var lz: float = _cfg.zr_net_park_head_bu
		_quad(lit, _w(lp - ud * lz, lh), _w(lp + ud * lz, lh), _w(lp + ud * lz, lh + lz * 1.4), _w(lp - ud * lz, lh + lz * 1.4), _cfg.zr_net_park_lamp)
		var pr: float = _cfg.zr_net_park_pool_bu * 0.5
		var yq: float = y + _cfg.zr_link_lift_bu * 2.0
		_quad(pools, _w(lp - ud * pr - n * pr, yq), _w(lp + ud * pr - n * pr, yq), _w(lp + ud * pr + n * pr, yq), _w(lp - ud * pr + n * pr, yq),
			_cfg.zr_net_park_lamp)
		# now and then a kiosk on the walk in front (the shop band's kiosk)
		if _cfg.zr_net_park_kiosk_every > 0 and posmod(key, _cfg.zr_net_park_kiosk_every) == 1 and not ent:
			var kc: Vector2 = a + ud * (lw * 0.75) + n * _cfg.zr_sb_kiosk_out_bu
			var kw: Vector2 = ud * _cfg.zr_sb_kiosk_w_bu * 0.5
			var kd: Vector2 = n * _cfg.zr_sb_kiosk_d_bu
			var kcol: Color = _cfg.zr_sb_cols[posmod(key, _cfg.zr_sb_cols.size())]
			var kh: float = y + _cfg.zr_sb_kiosk_h_bu
			_quad_g(lit, _w(kc - kw + kd, y), _w(kc + kw + kd, y), _w(kc + kw + kd, kh), _w(kc - kw + kd, kh),
				Color(kcol.lerp(_cfg.zr_room_in_base, _cfg.zr_sb_in_white) * 0.5, 1.0), Color(kcol.lerp(_cfg.zr_room_in_base, _cfg.zr_sb_in_white) * 0.5, 1.0),
				Color(kcol * 0.3, 1.0), Color(kcol * 0.3, 1.0))
			_quad(dark, _w(kc - kw, kh), _w(kc + kw, kh), _w(kc + kw + kd, kh), _w(kc - kw + kd, kh), Color(kcol * _cfg.zr_sb_awning_k * 0.3, 1.0))
		# an entrance to the plaza / subway room under the park
		if ent:
			var ew: Vector2 = ud * (_cfg.zr_net_park_ent_w_bu * 0.5)
			var ed: Vector2 = -n * _cfg.zr_net_park_ent_d_bu
			var eh: float = y + _cfg.zr_net_park_ent_h_bu
			var ef: Vector2 = mid + n * 0.2
			_quad(dark, _w(ef - ew, eh), _w(ef + ew, eh), _w(ef + ew + ed, eh), _w(ef - ew + ed, eh), Color(dk * 2.0, 1.0))
			for sx: float in [-1.0, 1.0]:
				var e0: Vector2 = ef + ew * sx
				_quad(dark, _w(e0, y), _w(e0 + ed, y), _w(e0 + ed, eh), _w(e0, eh), dk)
			var sy: float = eh - _cfg.zr_net_gal_sign_h_bu * 1.4
			_quad(lit, _w(ef - ew, sy), _w(ef + ew, sy), _w(ef + ew, eh), _w(ef - ew, eh), _cfg.zr_net_park_ent_sign)
			# the lit stairwell going down inside (its back wall a gradient to dark at the foot)
			var sb: Color = Color(_cfg.zr_room_in_base * _cfg.zr_net_gal_back.x, 1.0)
			_quad_g(lit, _w(ef - ew * 0.85 + ed, y - _cfg.zr_floor_bu), _w(ef + ew * 0.85 + ed, y - _cfg.zr_floor_bu), _w(ef + ew * 0.85 + ed, sy),
				_w(ef - ew * 0.85 + ed, sy), Color(sb * 0.2, 1.0), Color(sb * 0.2, 1.0), sb, sb)
	for part: Array in [[lit, FLAT_SHADER, _cfg.zr_net_section_lit_gain, false], [dark, FLAT_SHADER, 1.0, false],
			[path, GLOW_SHADER, _cfg.zr_net_park_path_gain, false], [pools, GLOW_SHADER, _cfg.zr_net_park_pool_gain, true]]:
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
		if bool(part[3]):
			mat.set_shader_parameter(&"radial", true)
		mi.material_override = mat
		_park.add_child(mi)


## Art (pass 5, the park lit as a park): park lot `pk`'s path lamps (zr_net_park_in_lamps) with their pools, its cross path
## (zr_net_park_cross_at) and on every zr_net_park_pav_every-th lot a pavilion (dark posts and roof, a lit fascia, its pool).
func _park_inner(pk: Dictionary, lit: Array, dark: Array, path: Array, pools: Array) -> void:
	var a: Vector2 = pk["a"]
	var b: Vector2 = pk["b"]
	var n: Vector2 = pk["n"]
	var key: int = int(pk["key"])
	var y: float = float(pk["base"]) + _cfg.zr_net_apron_lift_bu + _cfg.zr_net_walk_rise_bu
	var ud: Vector2 = (b - a).normalized()
	var lw: float = a.distance_to(b)
	var dk: Color = _cfg.zr_net_gal_dark
	var lz: float = _cfg.zr_net_park_head_bu
	var yq: float = y + _cfg.zr_link_lift_bu * 2.0
	var at := func(u: float, v: float) -> Vector2: return a + ud * (lw * u) - n * (_cfg.lot_bu * v)
	if _cfg.zr_net_park_cross_at > 0.0:
		var c0: Vector2 = at.call(0.0, _cfg.zr_net_park_cross_at)
		var c1: Vector2 = at.call(1.0, _cfg.zr_net_park_cross_at)
		var cw: Vector2 = n * (_cfg.zr_net_park_path_w_bu * 0.5)
		var yp: float = y + _cfg.zr_link_lift_bu
		_quad(path, _w(c0 - cw, yp), _w(c1 - cw, yp), _w(c1 + cw, yp), _w(c0 + cw, yp), _cfg.zr_net_park_path)
	var pwd: Vector2 = ud * _cfg.zr_walk_rail_w_bu * 1.2
	var lh: float = y + _cfg.zr_net_park_lamp_h_bu
	var pr: float = _cfg.zr_net_park_pool_bu * 0.5
	for q: Vector2 in _cfg.zr_net_park_in_lamps:
		var lp: Vector2 = at.call(q.x, q.y)
		_quad(dark, _w(lp - pwd, y), _w(lp + pwd, y), _w(lp + pwd, lh), _w(lp - pwd, lh), dk)
		_quad(lit, _w(lp - ud * lz, lh), _w(lp + ud * lz, lh), _w(lp + ud * lz, lh + lz * 1.4), _w(lp - ud * lz, lh + lz * 1.4), _cfg.zr_net_park_lamp)
		_quad(pools, _w(lp - ud * pr - n * pr, yq), _w(lp + ud * pr - n * pr, yq), _w(lp + ud * pr + n * pr, yq), _w(lp - ud * pr + n * pr, yq),
			_cfg.zr_net_park_lamp)
	if _cfg.zr_net_park_pav_every <= 0 or posmod(key, _cfg.zr_net_park_pav_every) != 0:
		return
	var pc: Vector2 = at.call(0.5, 0.5)
	var hw: Vector2 = ud * (_cfg.zr_net_park_pav.x * 0.5)
	var hd: Vector2 = n * (_cfg.zr_net_park_pav.y * 0.5)
	var top: float = y + _cfg.zr_net_park_pav.z
	var fz: float = _cfg.zr_net_gal_sign_h_bu
	var corners: Array[Vector2] = [pc - hw + hd, pc + hw + hd, pc + hw - hd, pc - hw - hd]
	for c: Vector2 in corners:
		_quad(dark, _w(c - pwd, y), _w(c + pwd, y), _w(c + pwd, top), _w(c - pwd, top), dk)
	_quad(dark, _w(corners[0], top), _w(corners[1], top), _w(corners[2], top), _w(corners[3], top), _cfg.zr_net_gal_roof)
	for k in 4:
		var c0: Vector2 = corners[k]
		var c1: Vector2 = corners[(k + 1) % 4]
		_quad(lit, _w(c0, top - fz), _w(c1, top - fz), _w(c1, top), _w(c0, top), _cfg.zr_net_park_pav_col)
	var pp: float = _cfg.lot_bu * _cfg.zr_net_park_pav_pool_k * 0.5
	_quad(pools, _w(pc - ud * pp - n * pp, yq), _w(pc + ud * pp - n * pp, yq), _w(pc + ud * pp + n * pp, yq), _w(pc - ud * pp + n * pp, yq),
		_cfg.zr_net_park_pav_col)


## Art (netrun plate pass 10, the frontage band shows its roofs): roof props on the lower frontage buildings. `roofs`: per
## building {poly: PackedVector2Array (world x/z, its top prism), top: float (roof y), n: Vector2 (unit, toward the street),
## key: int}: a water tank on legs toward the back (zr_net_tank_*, a warm lit rim), a rooftop room toward the front (zr_net_hut)
## with a lit window facing the street and its pool on the roof. [] removes them.
func show_roofs(roofs: Array[Dictionary]) -> void:
	if _roofs != null:
		_roofs.queue_free()
		_roofs = null
	if roofs.is_empty() or _view == null:
		return
	_roofs = Node3D.new()
	_roofs.name = "Roofs"
	add_child(_roofs)
	var dark: Array = [PackedVector3Array(), PackedColorArray(), PackedVector2Array()]
	var lit: Array = [PackedVector3Array(), PackedColorArray(), PackedVector2Array()]
	var glow: Array = [PackedVector3Array(), PackedColorArray(), PackedVector2Array()]
	for rf: Dictionary in roofs:
		var poly: PackedVector2Array = rf["poly"]
		if poly.size() < 3:
			continue
		var n: Vector2 = rf["n"]
		var sd := Vector2(-n.y, n.x)
		var top: float = float(rf["top"])
		var key: int = int(rf["key"])
		var c := Vector2.ZERO
		for p in poly:
			c += p
		c /= float(poly.size())
		# the footprint's half extents along the street (sd) and across it (n)
		var ex := 0.0
		var ey := 0.0
		for p in poly:
			ex = maxf(ex, absf((p - c).dot(sd)))
			ey = maxf(ey, absf((p - c).dot(n)))
		var side: float = 1.0 if posmod(key * 31 + 7, 2) == 0 else -1.0
		# the water tank, toward the back and to one side
		var tr: float = _cfg.zr_net_tank_r_bu
		if ex > tr * 2.0 and ey > tr * 2.0:
			var tc: Vector2 = c + sd * side * (ex - tr * 1.3) - n * (ey - tr * 1.3)
			var y0: float = top + _cfg.zr_net_tank_leg_bu
			var y1: float = y0 + _cfg.zr_net_tank_h_bu
			for i in 8:
				var a0: float = TAU * float(i) / 8.0
				var a1: float = TAU * float(i + 1) / 8.0
				var p0: Vector2 = tc + Vector2(cos(a0), sin(a0)) * tr
				var p1: Vector2 = tc + Vector2(cos(a1), sin(a1)) * tr
				# lighter on the street side (lit from the band below)
				var fk: float = 0.7 + 0.5 * maxf(((p0 + p1) * 0.5 - tc).normalized().dot(n), 0.0)
				_quad(dark, _w(p0, y0), _w(p1, y0), _w(p1, y1), _w(p0, y1), Color(_cfg.zr_net_tank_col * fk, 1.0))
				_quad(dark, _w(p0, y1), _w(p1, y1), _w(tc, y1 + tr * 0.6), _w(tc, y1 + tr * 0.6), Color(_cfg.zr_net_tank_col * fk * 0.8, 1.0))
				_quad(lit, _w(p0, y0), _w(p1, y0), _w(p1, y0 + 0.12), _w(p0, y0 + 0.12), _cfg.zr_net_tank_rim)
			for lg: Vector2 in [Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, -1)]:
				var lp: Vector2 = tc + (sd * lg.x + n * lg.y) * tr * 0.7
				var lw: Vector2 = sd * 0.08
				_quad(dark, _w(lp - lw, top), _w(lp + lw, top), _w(lp + lw, y0), _w(lp - lw, y0), _cfg.zr_net_post_col)
		# the rooftop room, toward the front on the other side
		var hut: Vector3 = _cfg.zr_net_hut
		if ex > hut.x * 0.9 and ey > hut.z * 0.9:
			var hc: Vector2 = c - sd * side * (ex - hut.x * 0.6) + n * (ey - hut.z * 0.6)
			var hx: Vector2 = sd * hut.x * 0.5
			var hz: Vector2 = n * hut.z * 0.5
			var yh: float = top + hut.y
			var col: Color = _cfg.zr_net_hut_col
			_quad(dark, _w(hc - hx + hz, top), _w(hc + hx + hz, top), _w(hc + hx + hz, yh), _w(hc - hx + hz, yh), col)
			_quad(dark, _w(hc - hx - hz, top), _w(hc - hx + hz, top), _w(hc - hx + hz, yh), _w(hc - hx - hz, yh), Color(col * 0.7, 1.0))
			_quad(dark, _w(hc + hx - hz, top), _w(hc + hx + hz, top), _w(hc + hx + hz, yh), _w(hc + hx - hz, yh), Color(col * 0.7, 1.0))
			_quad(dark, _w(hc - hx - hz, yh), _w(hc + hx - hz, yh), _w(hc + hx + hz, yh), _w(hc - hx + hz, yh), Color(col * 1.3, 1.0))
			var wo: Vector2 = hz + n * _cfg.zr_link_lift_bu
			var ww: Vector2 = hx * 0.55
			_quad(lit, _w(hc - ww + wo, top + hut.y * 0.3), _w(hc + ww + wo, top + hut.y * 0.3), _w(hc + ww + wo, top + hut.y * 0.75),
				_w(hc - ww + wo, top + hut.y * 0.75), _cfg.zr_net_hut_win)
			var pr: float = hut.x * 0.9
			var pc: Vector2 = hc + hz + n * pr * 0.5
			var yp: float = top + _cfg.zr_link_lift_bu
			_quad(glow, _w(pc - sd * pr - n * pr, yp), _w(pc + sd * pr - n * pr, yp), _w(pc + sd * pr + n * pr, yp), _w(pc - sd * pr + n * pr, yp), _cfg.zr_net_hut_win)
	for part: Array in [[dark, FLAT_SHADER, 1.0], [lit, LINK_SHADER, _cfg.zr_net_hut_gain], [glow, GLOW_SHADER, _cfg.zr_net_section_pool_gain]]:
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
		if part[1] == GLOW_SHADER:
			mat.set_shader_parameter(&"radial", true)
		mi.material_override = mat
		_roofs.add_child(mi)


static func _w(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)


## Art lane A (netrun E, A-186 2): one fill cell on a section wall from `p0` to `p1` (world x/z, already proud of the wall),
## `y0` .. `y1`, of kind `kind` (NetrunUnderFill.KINDS): unlit parts into `flat`, lamps into `lit`. `salt` varies the cable
## colours and the strata order between cells (deterministic).
func _fill_cell(flat: Array, lit: Array, p0: Vector2, p1: Vector2, y0: float, y1: float, kind: String, salt: int) -> void:
	var h: float = y1 - y0
	var band := func(arr: Array, f0: float, f1: float, c: Color) -> void:
		_quad(arr, _w(p0, y0 + h * f0), _w(p1, y0 + h * f0), _w(p1, y0 + h * f1), _w(p0, y0 + h * f1), c)
	var mid := func(arr: Array, u0: float, u1: float, f0: float, f1: float, c: Color) -> void:
		var q0: Vector2 = p0.lerp(p1, u0)
		var q1: Vector2 = p0.lerp(p1, u1)
		_quad(arr, _w(q0, y0 + h * f0), _w(q1, y0 + h * f0), _w(q1, y0 + h * f1), _w(q0, y0 + h * f1), c)
	match kind:
		"strata":
			var sc: Array[Color] = _cfg.zr_e_fill_strata
			var sn: int = maxi(_cfg.zr_e_fill_strata_n, 1)
			for k in sn:
				band.call(flat, float(k) / float(sn), float(k + 1) / float(sn), sc[(k + salt) % sc.size()])
		"pipes":
			band.call(flat, 0.0, 1.0, Color(_cfg.zr_e_fill_corridor, 1.0))
			var ph: Vector2 = _cfg.zr_e_fill_pipe_h
			for f: float in _cfg.zr_e_fill_pipe_at:
				band.call(flat, f, f + ph.x, _cfg.zr_e_fill_pipe)
				band.call(flat, f + ph.x - ph.y, f + ph.x, _cfg.zr_e_fill_pipe_hi)
		"cables":
			band.call(flat, 0.0, 1.0, Color(_cfg.zr_e_fill_corridor, 1.0))
			var cc: Array[Color] = _cfg.zr_e_fill_cable_cols
			var ca: Vector3 = _cfg.zr_e_fill_cable_at
			for k in maxi(_cfg.zr_e_fill_cable_n, 0):
				var f: float = ca.x + ca.y * float(k)
				band.call(flat, f, f + ca.z, cc[(k + salt) % cc.size()])
		"corridor":
			band.call(flat, 0.0, 1.0, _cfg.zr_e_fill_corridor)
			band.call(lit, _cfg.zr_e_fill_corridor_lamp_y.x, _cfg.zr_e_fill_corridor_lamp_y.y, _cfg.zr_e_fill_corridor_lamp)
			var dr: Vector3 = _cfg.zr_e_fill_door
			mid.call(flat, dr.x, dr.y, 0.0, dr.z, Color(_cfg.zr_e_fill_tunnel, 1.0))
		"tunnel":
			band.call(flat, 0.0, 1.0, Color(_cfg.zr_e_fill_strata[salt % _cfg.zr_e_fill_strata.size()], 1.0))
			var bo: Vector3 = _cfg.zr_e_fill_tunnel_bore
			mid.call(flat, bo.x, bo.y, 0.0, bo.z, _cfg.zr_e_fill_tunnel)
			var lb: Vector3 = _cfg.zr_e_fill_tunnel_lamp_box
			for u: float in _cfg.zr_e_fill_tunnel_lamp_at:
				mid.call(lit, u - lb.x, u + lb.x, lb.y, lb.z, _cfg.zr_e_fill_tunnel_lamp)


## Art lane A (netrun E, alt_E3: cut-off rooms are shut): the pulled-down roll shutter over room `box`'s opening (its street
## face, zr_e_shutter_off_bu toward the street): horizontal slats about zr_e_shutter_slat_bu tall alternating
## zr_e_shutter_col / col2, crossed by a cold diagonal hatch (stripes zr_e_shutter_hatch_bu apart along the face,
## zr_e_shutter_hatch_w_bu wide, zr_e_shutter_hatch_col) a hair further out. Opaque, unlit (FLAT_SHADER). Pure: the same box
## gives the same mesh; an empty box gives null.
static func shutter_mesh(cfg: CityConfig, box: Dictionary) -> ArrayMesh:
	if box.is_empty():
		return null
	var c: Vector3 = box["centre"]
	var h: Vector3 = box["half"]
	var s: Vector2 = box["s"]
	var t: Vector2 = box["t"]
	var y0: float = c.y - h.y
	var y1: float = c.y + h.y
	var face: Vector2 = Vector2(c.x, c.z) - t * (h.z + cfg.zr_e_shutter_off_bu)
	var arr: Array = [PackedVector3Array(), PackedColorArray(), PackedVector2Array()]
	var n: int = maxi(1, ceili((y1 - y0) / maxf(cfg.zr_e_shutter_slat_bu, 0.01)))
	var sh: float = (y1 - y0) / float(n)
	for i in n:
		var col: Color = cfg.zr_e_shutter_col if i % 2 == 0 else cfg.zr_e_shutter_col2
		_quad(arr, _w(face - s * h.x, y0 + sh * i), _w(face + s * h.x, y0 + sh * i), _w(face + s * h.x, y0 + sh * (i + 1)),
			_w(face - s * h.x, y0 + sh * (i + 1)), col)
	# the hatch: lines u = v + k (u across the face from its left edge, v up from its foot), clipped to the face
	var hf: Vector2 = face - t * cfg.zr_e_shutter_off_bu
	var gap: float = maxf(cfg.zr_e_shutter_hatch_bu, 0.05)
	var hw: float = cfg.zr_e_shutter_hatch_w_bu * 0.5
	var k: float = -(y1 - y0)
	while k < h.x * 2.0:
		var v0: float = maxf(0.0, -k)
		var v1: float = minf(y1 - y0, h.x * 2.0 - k)
		if v1 > v0:
			var u0: float = v0 + k - h.x
			var u1: float = v1 + k - h.x
			_quad(arr, _w(hf + s * (u0 - hw), y0 + v0), _w(hf + s * (u0 + hw), y0 + v0), _w(hf + s * (u1 + hw), y0 + v1),
				_w(hf + s * (u1 - hw), y0 + v1), cfg.zr_e_shutter_hatch_col)
		k += gap
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = arr[0]
	arrays[Mesh.ARRAY_COLOR] = arr[1]
	arrays[Mesh.ARRAY_TEX_UV] = arr[2]
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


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
## String (its StreetRoomKit dressing), kit: bool (false: a game room's kit stands there, only the hole is cut)}: a lit box let
## into its tier's wall (BStreetStage.slot_box)
## (RC2 rooms go there at their depth; a placeholder until they do). {} removes it.
func show_section(sec: Dictionary, ug: Array[Dictionary] = []) -> void:
	if _section != null:
		_section.queue_free()
		_section = null
	_sec_boxes.clear()
	if _view != null and _view.water != null:
		_view.water.visible = sec.is_empty() and not _earth_on()  # the sea plane at y 0 would lid the tiers below it (E11: the earth)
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
	var top: float = float(sec.get("top", g + _cfg.zr_net_section_over_bu))
	var box := {"centre": Vector3(mid.x, (top + yl) * 0.5, mid.y), "half": Vector3(length * 0.5, (top - yl) * 0.5, w * 0.5),
		"s": s_dir, "t": lk, "base": yl, "top": top, "underground": true}
	_sec_boxes.append({"box": box, "ring": Color(0, 0, 0, 0), "open": 1.0, "reach": -_cfg.zr_net_section_eps_bu, "ring_on": false})
	var sloped: bool = top > g + _cfg.zr_net_section_over_bu + _cfg.zr_net_slope_cut_bu
	var sw_bu: float = _cfg.lot_bu * _cfg.zr_net_slope_street_k
	if sloped:
		# pass 4: the run's own street rises off the flat plate: cut it from the curb toward the frontage too
		var smid: Vector2 = (a + b) * 0.5 + lk * (sw_bu * 0.5)
		var sbox := {"centre": Vector3(smid.x, (top + yl) * 0.5, smid.y), "half": Vector3(length * 0.5, (top - yl) * 0.5, sw_bu * 0.5),
			"s": s_dir, "t": lk, "base": yl, "top": top, "underground": true}
		_sec_boxes.append({"box": sbox, "ring": Color(0, 0, 0, 0), "open": 1.0, "reach": -_cfg.zr_net_section_eps_bu, "ring_on": false})
	var flat: Array = [PackedVector3Array(), PackedColorArray(), PackedVector2Array()]
	var lit: Array = [PackedVector3Array(), PackedColorArray(), PackedVector2Array()]
	var pools: Array = [PackedVector3Array(), PackedColorArray(), PackedVector2Array()]
	var dark: Array = [PackedVector3Array(), PackedColorArray(), PackedVector2Array()]
	# the tier floors (street_floor: tiles, puddles, the reflections of the tier's lights) and their light sources
	var floor_u: Array = [PackedVector3Array(), PackedColorArray(), PackedVector2Array()]
	var floor_l: Array = [PackedVector3Array(), PackedColorArray(), PackedVector2Array()]
	var src_u: Array[Vector4] = []
	var src_l: Array[Vector4] = []
	var wall: Color = _cfg.zr_net_section_wall
	var flo: Color = _cfg.zr_net_section_floor
	var lamp: Color = _cfg.zr_net_section_lamp
	var vq := func(arr: Array, p0: Vector2, p1: Vector2, y0: float, y1: float, c: Color) -> void:
		_quad(arr, _w(p0, y0), _w(p1, y0), _w(p1, y1), _w(p0, y1), c)
	var hq := func(arr: Array, p0: Vector2, p1: Vector2, off0: float, off1: float, y: float, c: Color) -> void:
		_quad(arr, _w(p0 + to * off0, y), _w(p1 + to * off0, y), _w(p1 + to * off1, y), _w(p0 + to * off1, y), c)
	if sloped:
		# the flat street deck at the curb grade where the cut took the sloped street
		hq.call(flat, a, b, -sw_bu, 0.0, g + _cfg.zr_link_lift_bu, _cfg.zr_net_slope_deck)
	# the road slab's cut face (at the curb) and the upper (tunnel) tier's back wall, recessed `recess` BU under the road: the
	# slab's lip hides its top, the floor runs back under it (the plate's tunnel reads deep)
	vq.call(flat, a, b, ys, g, _cfg.zr_net_section_poche)
	var rh: float = _cfg.zr_room_floors * _cfg.zr_floor_bu
	var rc: float = _cfg.zr_net_section_recess_bu
	var ar: Vector2 = a - to * rc
	var br: Vector2 = b - to * rc
	var holes: Array = [[], []]  # per tier: [t0, t1] along the section (BU from its start)
	for slot: Dictionary in ug:
		var tc: float = length * float(slot["at"])
		(holes[clampi(int(slot.get("tier", 1)), 0, 1)] as Array).append([tc - float(slot["w"]) * 0.5, tc + float(slot["w"]) * 0.5])
	_holed_wall(flat, ar, s_dir, length, yu, minf(yu + rh, ys), ys, holes[0], wall)
	# the slab's underside over the recess (the tunnel ceiling), dark
	hq.call(flat, a, b, -rc, 0.0, ys, Color(wall * _cfg.zr_net_section_ceil_k, 1.0))
	# the upper floor (back under the slab to the recessed wall), its rails and its dashed platform edge
	hq.call(floor_u, a, b, -rc, wu, yu, flo)
	# the ceiling strip hung under the slab's lip, its lamp sprites at an even pitch, each lamp's pool on the platform floor
	var sp_y: float = ys - _cfg.zr_net_section_strip_bu
	vq.call(lit, a + to * _cfg.zr_net_section_proud_bu, b + to * _cfg.zr_net_section_proud_bu, sp_y, ys, _cfg.zr_net_section_strip)
	var lpitch: float = maxf(_cfg.zr_net_section_lamp_pitch_bu, 0.5)
	var ln: int = maxi(1, int(length / lpitch))
	var lz: float = _cfg.zr_net_section_lamp_sz_bu
	var pr: float = _cfg.zr_net_section_tpool_bu * 0.5
	for k in ln:
		var lc: Vector2 = a + s_dir * ((float(k) + 0.5) * lpitch) + to * (_cfg.zr_net_section_proud_bu * 2.0)
		vq.call(lit, lc - s_dir * lz, lc + s_dir * lz, sp_y - lz * 0.6, sp_y + lz * 0.2, lamp)
		src_u.append(Vector4(lc.x, lc.y, lz * 2.0, 1.0))
		var hl: float = lz * _cfg.zr_net_section_halo_k
		vq.call(pools, lc - s_dir * hl + to * 0.05, lc + s_dir * hl + to * 0.05, sp_y - hl * 0.7, sp_y + hl * 0.5, lamp)
		var pc: Vector2 = a + s_dir * ((float(k) + 0.5) * lpitch) + to * ((wu - rc) * 0.5)
		var yp: float = yu + _cfg.zr_link_lift_bu
		_quad(pools, _w(pc - s_dir * pr - to * pr, yp), _w(pc + s_dir * pr - to * pr, yp), _w(pc + s_dir * pr + to * pr, yp),
			_w(pc - s_dir * pr + to * pr, yp), _cfg.zr_net_section_tpool)
	var rails_on: bool = not _cfg.zr_e_on or _cfg.zr_e_section_rails  # art lane A (netrun E4): no rails across the view
	for k: float in (_cfg.zr_net_section_rails if rails_on else PackedFloat32Array()):
		hq.call(lit, a, b, wu * k - _cfg.zr_walk_rail_w_bu, wu * k + _cfg.zr_walk_rail_w_bu, yu + _cfg.zr_link_lift_bu, Color(wall * _cfg.zr_net_section_rail_k, 1.0))
	var pitch: float = maxf(_cfg.zr_net_section_lamp_bu, 0.1)
	var n: int = maxi(1, int(length / pitch))
	for k in n:
		var p0: Vector2 = a + s_dir * (float(k) * pitch)
		var p1: Vector2 = p0 + s_dir * (pitch * 0.5)
		hq.call(lit, p0, p1, wu - _cfg.zr_net_section_edge_bu * 2.0, wu - _cfg.zr_net_section_edge_bu, yu + _cfg.zr_link_lift_bu, _cfg.zr_net_section_stripe)
	# the pipes along the recessed back wall
	for py: float in _cfg.zr_net_section_pipes:
		var y: float = yu + (ys - yu) * py
		vq.call(lit, ar + to * _cfg.zr_net_section_proud_bu, br + to * _cfg.zr_net_section_proud_bu, y, y + _cfg.zr_net_section_pipe_bu, Color(wall * _cfg.zr_net_section_pipe_k, 1.0))
	# the drop to the lower tier with its lit openings, the lower floor
	var da: Vector2 = a + to * wu
	var db: Vector2 = b + to * wu
	var lowk: float = _cfg.zr_net_section_drop_k * _cfg.zr_net_section_low_k
	_holed_wall(flat, da, s_dir, length, yl, minf(yl + rh, yu), yu, holes[1], Color(wall * lowk, 1.0))
	hq.call(floor_l, a, b, wu, w, yl, _cfg.zr_net_section_floor_low)
	# pass 2 (the plate's lower tier is a lit gallery): a lit walkway strip along the foot of the drop wall, a lit ceiling strip
	# along the top of the drop (the upper platform's edge seen from below) with lamps at an even pitch, each lamp a light the
	# lower floor reflects and a pool on the walkway
	var lw_bu: float = _cfg.zr_net_section_low_walk_bu
	if lw_bu > 0.0:
		hq.call(lit, a, b, wu + _cfg.zr_net_section_proud_bu, wu + lw_bu, yl + _cfg.zr_link_lift_bu, _cfg.zr_net_section_low_walk)
	var ls_bu: float = _cfg.zr_net_section_low_strip_bu
	if ls_bu > 0.0:
		var sy: float = yu - ls_bu
		vq.call(lit, da + to * _cfg.zr_net_section_proud_bu, db + to * _cfg.zr_net_section_proud_bu, sy, yu, _cfg.zr_net_section_low_strip)
		var lpl: float = maxf(_cfg.zr_net_section_low_lamp_pitch_bu, 0.5)
		var lnl: int = maxi(1, int(length / lpl))
		for k in lnl:
			var lc: Vector2 = da + s_dir * ((float(k) + 0.5) * lpl) + to * (_cfg.zr_net_section_proud_bu * 2.0)
			vq.call(lit, lc - s_dir * lz, lc + s_dir * lz, sy - lz * 0.6, sy + lz * 0.2, lamp)
			var hl2: float = lz * _cfg.zr_net_section_halo_k
			vq.call(pools, lc - s_dir * hl2 + to * 0.05, lc + s_dir * hl2 + to * 0.05, sy - hl2 * 0.7, sy + hl2 * 0.5, lamp)
			src_l.append(Vector4(lc.x, lc.y, lz * 2.0, 1.0))
			var wp: Vector2 = lc + to * (lw_bu * 0.5)
			_quad(pools, _w(wp - s_dir * pr - to * pr, yl + _cfg.zr_link_lift_bu * 2.0), _w(wp + s_dir * pr - to * pr, yl + _cfg.zr_link_lift_bu * 2.0),
				_w(wp + s_dir * pr + to * pr, yl + _cfg.zr_link_lift_bu * 2.0), _w(wp - s_dir * pr + to * pr, yl + _cfg.zr_link_lift_bu * 2.0), _cfg.zr_net_section_tpool)
	# the stairs down from the platform edge to the lower tier at one point (the plate's), lit rails, a lamp pool at their foot
	var st_t: float = length * _cfg.zr_net_section_stair_at
	if not _cfg.zr_e_on or _cfg.zr_e_section_stairs:  # art lane A (netrun E, A-186): the section at grade, no stairs
		var rise: float = yu - yl
		var nst: int = maxi(2, int(rise / maxf(_cfg.zr_net_section_stair_rise_bu, 0.05)))
		var run_bu: float = rise * _cfg.zr_net_section_stair_run_k
		var sw: Vector2 = s_dir * (_cfg.zr_net_section_stair_w_bu * 0.5)
		var sc: Vector2 = da + s_dir * st_t
		for i in nst:
			var y_t: float = yu - rise * float(i + 1) / float(nst)
			var o0: float = run_bu * float(i) / float(nst)
			var o1: float = run_bu * float(i + 1) / float(nst)
			vq.call(flat, sc - sw + to * o0, sc + sw + to * o0, y_t, y_t + rise / float(nst), Color(_cfg.zr_net_section_stair_col * _cfg.zr_net_section_stair_riser_k, 1.0))
			hq.call(flat, sc - sw + to * 0.0, sc + sw, o0 + 0.0, o1, y_t, _cfg.zr_net_section_stair_col)
		for sg: float in [-1.0, 1.0]:
			var r0: Vector2 = sc + sw * sg * 1.05
			var rail_h: float = _cfg.zr_walk_rail_bu
			var rw: float = _cfg.zr_walk_rail_w_bu
			_quad(lit, _w(r0, yu + rail_h), _w(r0, yu + rail_h - rw * 2.0), _w(r0 + to * run_bu, yl + rail_h - rw * 2.0), _w(r0 + to * run_bu, yl + rail_h),
				_cfg.zr_net_section_stair_rail)
		var fpc: Vector2 = sc + to * (run_bu + pr * 0.6)
		src_l.append(Vector4(sc.x + to.x * run_bu, sc.y + to.y * run_bu, _cfg.zr_net_section_stair_w_bu * 0.5, 0.6))
		_quad(pools, _w(fpc - s_dir * pr - to * pr, yl + _cfg.zr_link_lift_bu), _w(fpc + s_dir * pr - to * pr, yl + _cfg.zr_link_lift_bu),
			_w(fpc + s_dir * pr + to * pr, yl + _cfg.zr_link_lift_bu), _w(fpc - s_dir * pr + to * pr, yl + _cfg.zr_link_lift_bu), Color(_cfg.zr_net_section_warm_open, 1.0))
	var every: int = maxi(1, _cfg.zr_net_section_open_every)
	var oh0: float = (yu - yl) * _cfg.zr_net_section_open_h_k
	var salt: int = roundi(length * 10.0)
	var dk: Color = _cfg.zr_net_gal_dark
	var blocked := func(t0: float, t1: float) -> bool:
		for h: Array in holes[1]:
			if t1 > float(h[0]) and t0 < float(h[1]):
				return true
		return absf((t0 + t1) * 0.5 - st_t) < (t1 - t0) * 0.5 + _cfg.zr_net_section_stair_w_bu
	# pass 3: one bright glass block per run near the middle (the plate's lit glass front), on the first free span out from it
	var gw: float = _cfg.zr_net_gal_glass_w_bu * 0.5
	var g_t: float = -1.0
	if gw > 0.0:
		for j in n:
			var cand: float = length * 0.5 + pitch * float((j + 1) / 2) * (1.0 if j % 2 == 0 else -1.0)
			if cand - gw > 0.0 and cand + gw < length and not blocked.call(cand - gw, cand + gw):
				g_t = cand
				break
	if g_t >= 0.0:
		var gc: Vector2 = da + s_dir * g_t + to * _cfg.zr_net_section_proud_bu
		var gh: float = (yu - yl) * _cfg.zr_net_gal_h_k.y
		# pass 4: the glass block a lit interior too (a deep cool hall behind its mullions), not a flat panel
		_bay_box(lit, dark, gc, s_dir, to, gw, yl, gh, _cfg.zr_net_gal_glass, 1.0)
		src_l.append(Vector4(gc.x, gc.y, gw, 1.0))
		var mn: int = maxi(1, int(gw * 2.0 / maxf(_cfg.zr_net_gal_mullion_bu, 0.2)))
		for m in mn + 1:
			var mc: Vector2 = gc - s_dir * gw + s_dir * (gw * 2.0 * float(m) / float(mn)) + to * (_cfg.zr_net_gal_depth_bu + _cfg.zr_link_lift_bu * 2.0)
			vq.call(dark, mc - s_dir * _cfg.zr_walk_rail_w_bu, mc + s_dir * _cfg.zr_walk_rail_w_bu, yl, yl + gh, dk)
		vq.call(pools, gc - s_dir * gw * 1.4 + to * 0.05, gc + s_dir * gw * 1.4 + to * 0.05, yl, yl + gh * 1.3, Color(_cfg.zr_net_gal_glass * _cfg.zr_net_section_open_pool_k, 1.0))
	for k in n:
		if k % every != floori(float(every) * 0.5):
			continue
		var ot: float = (float(k) + 0.5) * pitch
		# the dark piers between bays (the gallery's columns)
		var pc0: Vector2 = da + s_dir * (float(k) * pitch) + to * (_cfg.zr_net_section_proud_bu + _cfg.zr_link_lift_bu)
		var pwd: Vector2 = s_dir * (_cfg.zr_net_gal_pier_w_bu * 0.5)
		if not blocked.call(float(k) * pitch - _cfg.zr_net_gal_pier_w_bu, float(k) * pitch + _cfg.zr_net_gal_pier_w_bu) and (g_t < 0.0 or absf(float(k) * pitch - g_t) > gw):
			vq.call(dark, pc0 - pwd, pc0 + pwd, yl, yu, dk)
		if gal_hash(k, salt, 0) < _cfg.zr_net_gal_gap_share:
			continue  # a dark bay
		var ow_bu: float = pitch * _cfg.zr_net_section_open_w_k * 0.5 * lerpf(_cfg.zr_net_gal_w_k.x, _cfg.zr_net_gal_w_k.y, gal_hash(k, salt, 1))
		ow_bu = minf(ow_bu, pitch * 0.5 - _cfg.zr_net_gal_pier_w_bu)
		if blocked.call(ot - ow_bu, ot + ow_bu) or (g_t >= 0.0 and absf(ot - g_t) < gw + ow_bu):
			continue  # a room slot, the stairs or the glass block stand there
		var oh: float = oh0 * lerpf(_cfg.zr_net_gal_h_k.x, _cfg.zr_net_gal_h_k.y, gal_hash(k, salt, 2))
		var oc: Color = _cfg.zr_net_gal_cool if gal_hash(k, salt, 3) < _cfg.zr_net_gal_cool_share else _cfg.zr_net_section_warm_open
		oc = Color(oc * _cfg.zr_net_section_open_k * lerpf(_cfg.zr_net_gal_warm_k.x, _cfg.zr_net_gal_warm_k.y, gal_hash(k, salt, 4)), 1.0)
		var c: Vector2 = da + s_dir * ot + to * _cfg.zr_net_section_proud_bu
		var ow: Vector2 = s_dir * ow_bu
		var cf: Vector2 = c + to * _cfg.zr_link_lift_bu
		# a lit bay (pass 4: a shallow lit interior out from the wall, as the plate's gallery rooms), its counter at the front, maybe
		# a shutter half down and a sign over it, its pool on the lower floor
		var hue: Color = _cfg.zr_net_gal_cool if gal_hash(k, salt, 3) < _cfg.zr_net_gal_cool_share else _cfg.zr_net_section_warm_open
		var wk: float = lerpf(_cfg.zr_net_gal_warm_k.x, _cfg.zr_net_gal_warm_k.y, gal_hash(k, salt, 4))
		_bay_box(lit, dark, c, s_dir, to, ow_bu, yl, oh, hue, wk)
		src_l.append(Vector4(c.x, c.y, ow_bu * 1.3, 1.0))
		cf = c + to * (_cfg.zr_net_gal_depth_bu + _cfg.zr_link_lift_bu)
		vq.call(dark, cf - ow, cf + ow, yl, yl + oh * _cfg.zr_net_gal_counter_k, dk)
		if gal_hash(k, salt, 5) < _cfg.zr_net_gal_shutter_share:
			var sh_k: float = lerpf(_cfg.zr_net_gal_shutter_k.x, _cfg.zr_net_gal_shutter_k.y, gal_hash(k, salt, 6))
			vq.call(dark, cf - ow, cf + ow, yl + oh * (1.0 - sh_k), yl + oh, _cfg.zr_net_gal_shutter)
		if gal_hash(k, salt, 7) < _cfg.zr_net_gal_sign_share and _cfg.zr_sb_cols.size() > 0:
			var scol: Color = _cfg.zr_sb_cols[int(gal_hash(k, salt, 8) * float(_cfg.zr_sb_cols.size())) % _cfg.zr_sb_cols.size()]
			var sy0: float = yl + oh + _cfg.zr_net_gal_sign_h_bu * 0.5
			vq.call(lit, cf - ow * 0.7, cf + ow * 0.7, sy0, sy0 + _cfg.zr_net_gal_sign_h_bu, Color(scol * _cfg.zr_net_gal_sign_k, 1.0))
		vq.call(pools, c - ow * 2.2 + to * 0.05, c + ow * 2.2 + to * 0.05, yl, yl + oh * 1.5, Color(oc * _cfg.zr_net_section_open_pool_k / maxf(_cfg.zr_net_section_open_k, 0.001), 1.0))
		var op: Vector2 = c + to * pr * 0.7
		var opr: float = pr * 0.7
		_quad(pools, _w(op - s_dir * opr - to * opr, yl + _cfg.zr_link_lift_bu), _w(op + s_dir * opr - to * opr, yl + _cfg.zr_link_lift_bu),
			_w(op + s_dir * opr + to * opr, yl + _cfg.zr_link_lift_bu), _w(op - s_dir * opr + to * opr, yl + _cfg.zr_link_lift_bu),
			Color(oc * _cfg.zr_net_section_open_pool_k / maxf(_cfg.zr_net_section_open_k, 0.001), 1.0))
	# the gallery's dark rail along the walkway's outer edge
	if _cfg.zr_net_gal_rail_bu > 0.0 and lw_bu > 0.0 and rails_on:
		var ra: Vector2 = da + to * lw_bu
		var rb: Vector2 = db + to * lw_bu
		var ry: float = yl + _cfg.zr_net_gal_rail_bu
		vq.call(dark, ra, rb, ry - _cfg.zr_walk_rail_w_bu * 2.0, ry, dk)
		var rpn: int = maxi(1, int(length / maxf(pitch * 0.5, 0.5)))
		for k in rpn + 1:
			var rp: Vector2 = ra + s_dir * (length * float(k) / float(rpn))
			vq.call(dark, rp - s_dir * _cfg.zr_walk_rail_w_bu, rp + s_dir * _cfg.zr_walk_rail_w_bu, yl, ry, dk)
	# art lane A (netrun E, A-186 2): the rule fill on each free cell of the two tier walls (NetrunUnderFill.plan)
	for fc: Dictionary in sec.get("fill", []):
		var t1f: bool = int(fc["tier"]) >= 1
		var base: Vector2 = (da if t1f else ar) + to * _cfg.zr_e_fill_proud_bu
		var fy0: float = yl if t1f else yu
		var fy1: float = minf(yl + rh, yu) if t1f else minf(yu + rh, ys)
		_fill_cell(flat, lit, base + s_dir * (length * float(fc["at0"])), base + s_dir * (length * float(fc["at1"])), fy0, fy1,
			String(fc["kind"]), int(fc["i"]) + int(fc["tier"]) * 97)
	# pass 3: each slot's surround dressed by its under_kind (subway tiles, utility hazard stripes, a basement bulb, a plaza canopy)
	for slot: Dictionary in ug:
		var uk: String = String(slot.get("under", ""))
		if not _cfg.zr_net_under_trim.has(uk):
			continue
		var t1r: bool = int(slot.get("tier", 1)) >= 1
		var wa: Vector2 = (da if t1r else ar) + to * (_cfg.zr_net_section_proud_bu + _cfg.zr_link_lift_bu)
		var hy: float = minf(yl + rh, yu) if t1r else minf(yu + rh, ys)
		var hc: float = length * float(slot["at"])
		var hw2: float = float(slot["w"]) * 0.5
		var tc: Color = Color((_cfg.zr_net_under_trim[uk] as Color) * _cfg.zr_net_under_trim_k, 1.0)
		var lb: float = _cfg.zr_net_under_lintel_bu
		var l0: Vector2 = wa + s_dir * (hc - hw2)
		var l1: Vector2 = wa + s_dir * (hc + hw2)
		match uk:
			"utility":
				var sn: int = maxi(1, int(hw2 * 2.0 / maxf(_cfg.zr_net_under_stripe_bu, 0.1)))
				for j in sn:
					var q0: Vector2 = l0 + s_dir * (hw2 * 2.0 * float(j) / float(sn))
					var q1: Vector2 = l0 + s_dir * (hw2 * 2.0 * float(j + 1) / float(sn))
					vq.call(lit if j % 2 == 0 else dark, q0, q1, hy - lb, hy, tc if j % 2 == 0 else _cfg.zr_net_gal_dark)
			"subway":
				vq.call(lit, l0, l1, hy - lb, hy, tc)
				var jb: Vector2 = s_dir * _cfg.zr_net_under_jamb_bu
				var yb: float = hy - rh
				vq.call(lit, l0 - jb, l0, yb, hy, Color(tc * 0.6, 1.0))
				vq.call(lit, l1, l1 + jb, yb, hy, Color(tc * 0.6, 1.0))
			"basement":
				vq.call(flat, l0, l1, hy - lb, hy, tc)
				var bz: float = _cfg.zr_net_under_bulb_bu * 0.5
				var bc: Vector2 = wa + s_dir * hc
				vq.call(lit, bc - s_dir * bz, bc + s_dir * bz, hy + bz * 0.5, hy + bz * 2.5, _cfg.zr_net_section_warm_open)
				vq.call(pools, bc - s_dir * bz * 6.0, bc + s_dir * bz * 6.0, hy - bz * 4.0, hy + bz * 6.0, Color(_cfg.zr_net_section_warm_open * _cfg.zr_net_section_open_pool_k, 1.0))
			"plaza":
				var cy: float = hy - lb * 0.5
				_quad(dark, _w(l0, cy), _w(l1, cy), _w(l1 + to * _cfg.zr_net_under_canopy_bu, cy), _w(l0 + to * _cfg.zr_net_under_canopy_bu, cy), _cfg.zr_net_gal_roof)
				vq.call(lit, l0 + to * _cfg.zr_net_under_canopy_bu, l1 + to * _cfg.zr_net_under_canopy_bu, cy - lb * 0.5, cy, Color(tc * 1.4, 1.0))
	# the underground room slots: a lit box let into its tier's wall (0 the upper tier's back wall under the road, 1 the drop
	# wall), open toward the camera through the hole left in the wall
	for slot: Dictionary in ug:
		if not bool(slot.get("kit", true)):
			continue  # a game room stands in it (show_street draws its kit in BStreetStage.slot_box): only the hole here
		# a kit room (its kind dressing the slot: StreetRoomKit), its open front in the wall plane, lit like the street's rooms
		var sbox: Dictionary = BStreetStage.slot_box(_cfg, sec, slot)
		var kit_cfg: Dictionary = StreetRouteConfigData.shipped().rooms.duplicate()
		kit_cfg["prop"] = [_cfg.zr_room_prop.r, _cfg.zr_room_prop.g, _cfg.zr_room_prop.b]
		if _cfg.zr_room_in_on:
			kit_cfg["interior"] = interior_cfg(_cfg)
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
	# the road's lamp posts at an even pitch along the near curb: a dark pole, an arm out over the road, a lit head, its pool
	var ppitch: float = maxf(_cfg.zr_net_post_pitch_bu, 1.0)
	var pn: int = maxi(1, int(length / ppitch))
	var pw: Vector2 = s_dir * (_cfg.zr_net_post_w_bu * 0.5)
	var rpr: float = _cfg.zr_net_post_pool_bu * 0.5
	for k in pn:
		var p: Vector2 = a + s_dir * ((float(k) + 0.5) * ppitch) - to * _cfg.zr_net_post_in_bu
		var yt: float = g + _cfg.zr_net_post_h_bu
		vq.call(dark, p - pw, p + pw, g, yt, _cfg.zr_net_post_col)
		var hp: Vector2 = p - to * _cfg.zr_net_post_arm_bu
		_quad(dark, _w(p, yt), _w(hp, yt), _w(hp, yt - _cfg.zr_net_post_w_bu), _w(p, yt - _cfg.zr_net_post_w_bu), _cfg.zr_net_post_col)
		var hz: float = _cfg.zr_net_post_head_bu
		vq.call(lit, hp - s_dir * hz, hp + s_dir * hz, yt - _cfg.zr_net_post_w_bu - hz * 0.4, yt - _cfg.zr_net_post_w_bu, _cfg.zr_net_post_lamp)
		var hh: float = hz * _cfg.zr_net_section_halo_k
		vq.call(pools, hp - s_dir * hh - to * 0.05, hp + s_dir * hh - to * 0.05, yt - hh, yt + hh * 0.6, _cfg.zr_net_post_lamp)
		var yr: float = g + _cfg.zr_link_lift_bu
		_quad(pools, _w(hp - s_dir * rpr - to * rpr, yr), _w(hp + s_dir * rpr - to * rpr, yr), _w(hp + s_dir * rpr + to * rpr, yr),
			_w(hp - s_dir * rpr + to * rpr, yr), Color(_cfg.zr_net_post_lamp * _cfg.zr_net_post_pool_k, 1.0))
	for part: Array in [[flat, _cfg.zr_net_section_gain, FLAT_SHADER], [lit, _cfg.zr_net_section_lit_gain, FLAT_SHADER], [dark, 1.0, FLAT_SHADER],
			[pools, _cfg.zr_net_section_pool_gain, GLOW_SHADER], [floor_u, _cfg.zr_net_section_gain, FLOOR_SHADER, src_u, lamp, _cfg.zr_net_floor_refl_u],
			[floor_l, 1.0, FLOOR_SHADER, src_l, _cfg.zr_net_section_warm_open, _cfg.zr_net_floor_refl_l]]:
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
		mat.shader = part[2]
		mat.set_shader_parameter(&"gain", float(part[1]))
		if part[2] == GLOW_SHADER:
			mat.set_shader_parameter(&"radial", true)
		if part[2] == FLOOR_SHADER:
			var srcs: Array[Vector4] = part[3]
			var packed: Array[Vector4] = srcs.slice(0, mini(srcs.size(), 24))
			packed.resize(24)
			mat.set_shader_parameter(&"axis_s", s_dir)
			mat.set_shader_parameter(&"axis_t", to)
			mat.set_shader_parameter(&"n_src", mini(srcs.size(), 24))
			mat.set_shader_parameter(&"src", PackedVector4Array(packed))
			mat.set_shader_parameter(&"refl_col", Vector3((part[4] as Color).r, (part[4] as Color).g, (part[4] as Color).b))
			var fl: Vector4 = part[5]
			mat.set_shader_parameter(&"refl_gain", fl.x)
			mat.set_shader_parameter(&"refl_len", fl.y)
			mat.set_shader_parameter(&"puddle_cov", fl.z)
			mat.set_shader_parameter(&"tile", fl.w)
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
