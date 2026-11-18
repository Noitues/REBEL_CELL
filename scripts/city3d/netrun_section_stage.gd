class_name NetrunSectionStage
extends SubViewport
## Art lane A (netrun E12, coordinator 2026-11-18): the netrun street view's own stage, drawn in its own world instead of the
## live city cut into a section (alt_E7; ALTS.md E4-E7). Stage metres (NetrunSectionLayout): the frontage strip of plain
## facades at z 0 with the reachable rooms above grade cut open in it, a dimmed skyline band behind, the wet street, and at
## the kerb the section face under grade down to the frame's bottom: build's PG8a underground strata (or the stub) stretched
## along the grid's columns, the reachable rooms under grade as voids in it, a thin bright poché edge round every void and
## along the grade line. The rooms are StreetRoomKit interiors (CityStreetRooms in stage mode). A fixed long-lens camera
## (zr_e_stage_fov / yaw / pitch): the overview fits the whole grid, the close view the current column and its forks.
## View only: it reads the layout and the plan handed down and never touches game state.

const FACADE_SHADER := preload("res://shaders/city/netrun_stage_facade.gdshader")
const FLAT_SHADER := preload("res://shaders/city/section_flat.gdshader")
## Extra frontage / skyline past the grid on each side (in columns), so a yawed frame never shows past the stage's end.
const PAST_COLS := 3.0
## The stage's frontage buildings run this far back (m): their roofs and side returns read under the camera's pitch.
const BLD_DEPTH_M := 10.0
## The tone of a building's roof and side return against its face.
const ROOF_K := 0.55
const SIDE_K := 0.7
## Small z offsets (m) that keep coplanar layers in order toward the camera.
const Z_EDGE := 0.02
const Z_LINE := 0.01
## Rounds of the camera fit (aim slides, close group pull-back).
const FIT_PASSES := 3

var cfg: CityConfig = null
var camera: Camera3D = null
var rooms: CityStreetRooms = null
var _env: WorldEnvironment = null
var _static: Node3D = null
var _key: String = ""
var _xf: Transform3D = Transform3D.IDENTITY
## The last layout (NetrunSectionLayout.lay) and whether the close view frames it.
var layout: Dictionary = {}
var close: bool = false


## Makes the stage's world (environment, camera, room kit) for config `p_cfg`.
func setup(p_cfg: CityConfig) -> void:
	cfg = p_cfg
	own_world_3d = true
	transparent_bg = false
	msaa_3d = Viewport.MSAA_4X
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_env = WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = cfg.zr_e_stage_sky_col
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	_env.environment = env
	add_child(_env)
	camera = Camera3D.new()
	camera.name = "StageCamera"
	camera.fov = cfg.zr_e_stage_fov
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.near = 0.5
	camera.far = 600.0
	camera.current = true
	add_child(camera)
	_static = Node3D.new()
	_static.name = "StageStatic"
	add_child(_static)
	rooms = CityStreetRooms.new()
	rooms.name = "StageRooms"
	add_child(rooms)
	rooms.setup_stage(cfg)


## Builds the static stage for layout `lay` (NetrunSectionLayout.lay): the rooms of `open_ids` cut open (the rest plain
## facade / plain section), the section from `plan` (PG8a Underground.to_dict() shape; {} = the clay and bands only), the
## facades seeded by `seed`. Rebuilt only when any of them changes.
func build(lay: Dictionary, open_ids: Array, plan: Dictionary, seed: int) -> void:
	layout = lay
	var key: String = "%d/%s/%s/%d" % [seed, str(lay.get("cells", {})), str(open_ids), hash(str(plan))]
	if key == _key:
		return
	_key = key
	for ch in _static.get_children():
		_static.remove_child(ch)
		ch.queue_free()
	var holes_up: Array[Rect2] = []
	var voids: Array[Dictionary] = []
	var boxes: Dictionary = lay.get("boxes", {})
	var up: Dictionary = lay.get("up", {})
	for id in open_ids:
		if not boxes.has(id):
			continue
		var b: Dictionary = boxes[id]
		if bool(up.get(id, true)):
			holes_up.append(_face_rect(b))
		else:
			voids.append(b)
	_build_frontage(lay, holes_up, seed)
	_build_skyline(lay, seed)
	_build_street(lay)
	_build_section(lay, plan, voids)


## Points the camera: the overview (`p_close` false) fits the grid's width, the grade zr_e_stage_grade_y_k down the frame;
## the close view frames the columns of `focus_ids` (the current room and its forks) zr_e_stage_close_cols wide, their
## rooms' middle zr_e_stage_close_y_k down. The same angles both ways. `vis` (stage px) is the part of the picture on screen
## (the view can run past the window); an empty rect: the whole picture.
func frame(p_close: bool, focus_ids: Array = [], vis: Rect2 = Rect2()) -> void:
	close = p_close
	var vs := Vector2(size)
	if vs.x < 2.0 or vs.y < 2.0:
		return
	var fr: Rect2 = vis if vis.has_area() else Rect2(Vector2.ZERO, vs)
	var kw: float = fr.size.x / vs.x
	var kh: float = fr.size.y / vs.y
	var basis := Basis.from_euler(Vector3(deg_to_rad(cfg.zr_e_stage_pitch), deg_to_rad(cfg.zr_e_stage_yaw), 0.0))
	var tv: float = tan(deg_to_rad(cfg.zr_e_stage_fov) * 0.5)
	var th: float = tv * vs.x / vs.y
	var x0: float = float(layout.get("x0", -10.0))
	var x1: float = float(layout.get("x1", 10.0))
	var target := Vector3((x0 + x1) * 0.5, 0.0, 0.0)
	var dist: float = (x1 - x0) * 0.5 / maxf(th * kw, 0.001)
	var want_y: float = fr.position.y + fr.size.y * cfg.zr_e_stage_grade_y_k
	var aim := Vector3(target.x, 0.0, 0.0)
	var pts: Array[Vector3] = []  # close: the group's corners (their picture's middle is the aim)
	if p_close and not focus_ids.is_empty():
		var boxes: Dictionary = layout.get("boxes", {})
		var lo := Vector3.INF
		var hi := -Vector3.INF
		for id in focus_ids:
			if not boxes.has(id):
				continue
			var b: Dictionary = boxes[id]
			pts.append_array(BStreetRooms.corners(b))
			var c: Vector3 = b["centre"]
			var h: Vector3 = b["half"]
			lo = lo.min(c - h)
			hi = hi.max(c + h)
		if lo != Vector3.INF:
			# a room zr_e_stage_close_room_k of the frame, at least zr_e_stage_close_cols columns across, the group in frame
			var vis_h: float = maxf(cfg.zr_e_stage_room_m.y / maxf(cfg.zr_e_stage_close_room_k, 0.01),
				(hi.y - lo.y) * cfg.zr_e_stage_close_pad)
			var vis_w: float = maxf(cfg.zr_e_stage_close_cols * cfg.zr_e_stage_col_m, (hi.x - lo.x) * cfg.zr_e_stage_close_pad)
			dist = maxf(vis_h * 0.5 / maxf(tv * kh, 0.001), vis_w * 0.5 / maxf(th * kw, 0.001))
			aim = Vector3((lo.x + hi.x) * 0.5, (lo.y + hi.y) * 0.5, 0.0)
			target = Vector3(aim.x, aim.y, 0.0)
			want_y = fr.position.y + fr.size.y * cfg.zr_e_stage_close_y_k
	for pass_i in FIT_PASSES:
		_xf = Transform3D(basis, target + basis.z * dist)
		# slide the eye straight up / down (the angle kept) until the aim stands at want_y, then across to mid-frame
		for i in FIT_PASSES:
			var p: Vector2 = _aim_px(aim, pts)
			if p == Vector2.INF:
				break
			_xf.origin.y -= (p.y - want_y) * (2.0 * dist * tv / vs.y)
			p = _aim_px(aim, pts)
			if p == Vector2.INF:
				break
			_xf.origin += basis.x * ((p.x - fr.get_center().x) * (2.0 * dist * th / vs.x))
		if pts.is_empty():
			break
		# the close group's picture (perspective: the section rooms stand nearer) within 1 / zr_e_stage_close_pad of the frame
		var bb: Rect2 = _px_box(pts)
		var need: float = maxf(bb.size.y * cfg.zr_e_stage_close_pad / fr.size.y, bb.size.x * cfg.zr_e_stage_close_pad / fr.size.x)
		if need <= 1.0:
			break
		dist *= need
	camera.fov = cfg.zr_e_stage_fov
	camera.transform = _xf


## The aim's pixel: the picture middle of `pts` (stage points) when any, else `aim`'s; INF when one is behind the eye.
func _aim_px(aim: Vector3, pts: Array[Vector3]) -> Vector2:
	if pts.is_empty():
		return project(aim)
	var bb: Rect2 = _px_box(pts)
	return bb.get_center() if bb.size.x >= 0.0 else Vector2.INF


## The pixel box round stage points `pts` (a negative size when one is behind the eye).
func _px_box(pts: Array[Vector3]) -> Rect2:
	var r := Rect2()
	var first := true
	for w in pts:
		var p: Vector2 = project(w)
		if p == Vector2.INF:
			return Rect2(0, 0, -1, -1)
		if first:
			r = Rect2(p, Vector2.ZERO)
			first = false
		else:
			r = r.expand(p)
	return r


## The stage pixel (of this SubViewport) of stage point `w` under the stage camera; INF behind the eye. Pure maths of the
## camera's transform (Camera3D KEEP_HEIGHT), so it holds before the first frame draws.
func project(w: Vector3) -> Vector2:
	var vs := Vector2(size)
	var l: Vector3 = _xf.affine_inverse() * w
	if l.z > -0.001:
		return Vector2.INF
	var f: float = vs.y * 0.5 / tan(deg_to_rad(cfg.zr_e_stage_fov) * 0.5)
	return Vector2(vs.x * 0.5 + l.x / -l.z * f, vs.y * 0.5 - l.y / -l.z * f)


## The front face rect (x, y) of stage box `b`. Pure.
static func _face_rect(b: Dictionary) -> Rect2:
	var c: Vector3 = b["centre"]
	var h: Vector3 = b["half"]
	return Rect2(c.x - h.x, float(b["base"]), h.x * 2.0, float(b["top"]) - float(b["base"]))


## A seeded 0..1 of (`seed`, `a`, `b`) (pure arithmetic; no global RNG).
static func _h(seed: int, a: int, b: int) -> float:
	var x: int = hash([seed, a, b])
	return float(x & 0xFFFF) / 65535.0


static func _graded(c: Color, k: Vector2) -> Color:
	var g: float = (c.r + c.g + c.b) / 3.0
	var o := Color(g + (c.r - g) * k.y, g + (c.g - g) * k.y, g + (c.b - g) * k.y) * k.x
	o.a = 1.0
	return o


func _facade_mat(gain: float, lit: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = FACADE_SHADER
	m.set_shader_parameter(&"win", cfg.zr_e_stage_win_m)
	m.set_shader_parameter(&"lit_share", lit)
	m.set_shader_parameter(&"lit_col", cfg.zr_e_stage_win_lit_col)
	m.set_shader_parameter(&"dark_col", cfg.zr_e_stage_win_dark_col)
	m.set_shader_parameter(&"gain", gain)
	m.set_shader_parameter(&"shop_h", cfg.zr_e_stage_ground_m + cfg.zr_e_stage_room_m.y)
	return m


## Appends quad p0..p3 (counter-clockwise seen from +z) with colour `c`, uv per corner and uv2 `u2`.
static func _quad(arr: Array, p: Array, c: Color, uv: Array, u2: Vector2) -> void:
	var lc: Color = c.srgb_to_linear()
	# packed arrays are values: append to the arrays held in `arr` and store them back
	var v: PackedVector3Array = arr[0]
	var col: PackedColorArray = arr[1]
	var t: PackedVector2Array = arr[2]
	var t2: PackedVector2Array = arr[3]
	arr[0] = PackedVector3Array()
	arr[1] = PackedColorArray()
	arr[2] = PackedVector2Array()
	arr[3] = PackedVector2Array()
	for i: int in [0, 1, 2, 0, 2, 3]:
		v.append(p[i])
		col.append(lc)
		t.append(uv[i])
		t2.append(u2)
	arr[0] = v
	arr[1] = col
	arr[2] = t
	arr[3] = t2


static func _new_arr() -> Array:
	return [PackedVector3Array(), PackedColorArray(), PackedVector2Array(), PackedVector2Array()]


func _add(nm: String, arr: Array, mat: Material) -> void:
	if (arr[0] as PackedVector3Array).is_empty():
		return
	var a: Array = []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = arr[0]
	a[Mesh.ARRAY_COLOR] = arr[1]
	a[Mesh.ARRAY_TEX_UV] = arr[2]
	a[Mesh.ARRAY_TEX_UV2] = arr[3]
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.material_override = mat
	_static.add_child(mi)


func _flat_mat() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = FLAT_SHADER
	return m


## The frontage strip: a building per column (and PAST_COLS more each side), its face at z 0 from grade to its seeded
## height, holed by `holes` (the open rooms above grade) with a bright edge round each; its roof and side returns.
func _build_frontage(lay: Dictionary, holes: Array[Rect2], seed: int) -> void:
	var cw: float = cfg.zr_e_stage_col_m
	var cols: int = int(lay.get("cols", 1))
	var face := _new_arr()
	var flat := _new_arr()
	var tones: PackedColorArray = cfg.zr_e_stage_facade_cols
	var hr: Vector2 = cfg.zr_e_stage_bld_h_m
	var n_past: int = int(PAST_COLS)
	for li in range(-n_past, cols + n_past):
		var xc: float = NetrunSectionLayout.col_x(cfg, cols, li)
		var xa: float = xc - cw * 0.5
		var xb: float = xc + cw * 0.5
		var hgt: float = lerpf(hr.x, hr.y, _h(seed, li, 1))
		var tone: Color = _graded(tones[int(_h(seed, li, 2) * 997.0) % maxi(tones.size(), 1)] if not tones.is_empty()
			else Palette.NIGHT_BLOCK, cfg.zr_e_stage_front_grade)
		var u2 := Vector2(float(li + 101) * 0.37, xb - xa)
		var mine: Array[Rect2] = []
		for r: Rect2 in holes:
			if r.get_center().x > xa and r.get_center().x < xb:
				mine.append(r)
		for r: Rect2 in CityStreetRooms.sub_rects(Rect2(xa, 0.0, xb - xa, hgt), mine):
			var x0: float = r.position.x
			var x1: float = r.end.x
			var y0: float = r.position.y
			var y1: float = r.end.y
			_quad(face, [Vector3(x0, y0, 0), Vector3(x1, y0, 0), Vector3(x1, y1, 0), Vector3(x0, y1, 0)], tone,
				[Vector2(x0 - xa, y0), Vector2(x1 - xa, y0), Vector2(x1 - xa, y1), Vector2(x0 - xa, y1)], u2)
		# the roof and the side returns
		var rc: Color = tone * ROOF_K
		_quad(flat, [Vector3(xa, hgt, 0), Vector3(xb, hgt, 0), Vector3(xb, hgt, -BLD_DEPTH_M), Vector3(xa, hgt, -BLD_DEPTH_M)],
			Color(rc, 1.0), [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], Vector2.ZERO)
		var sc: Color = tone * SIDE_K
		for x: float in [xa, xb]:
			_quad(flat, [Vector3(x, 0, 0), Vector3(x, 0, -BLD_DEPTH_M), Vector3(x, hgt, -BLD_DEPTH_M), Vector3(x, hgt, 0)],
				Color(sc, 1.0), [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], Vector2.ZERO)
	# the bright poché edge round every open room's opening
	var edge := _edge_col()
	var ew: float = cfg.zr_e_stage_edge_m
	for r: Rect2 in holes:
		_frame_quads(flat, r, ew, Z_EDGE, edge)
	_add("Frontage", face, _facade_mat(1.0, cfg.zr_e_stage_win_lit))
	_add("FrontageFlat", flat, _flat_mat())


func _edge_col() -> Color:
	var e: Color = Palette.TEXT_MID * cfg.zr_e_cut_edge_gain
	e.a = 1.0
	return e


## The four edge bars `w` wide just outside rect `r` (x, y) at depth `z`.
static func _frame_quads(arr: Array, r: Rect2, w: float, z: float, c: Color) -> void:
	var zero: Array = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
	var bars: Array[Rect2] = [Rect2(r.position.x - w, r.position.y - w, r.size.x + w * 2.0, w),
		Rect2(r.position.x - w, r.end.y, r.size.x + w * 2.0, w), Rect2(r.position.x - w, r.position.y, w, r.size.y),
		Rect2(r.end.x, r.position.y, w, r.size.y)]
	for b: Rect2 in bars:
		_quad(arr, [Vector3(b.position.x, b.position.y, z), Vector3(b.end.x, b.position.y, z), Vector3(b.end.x, b.end.y, z),
			Vector3(b.position.x, b.end.y, z)], c, zero, Vector2.ZERO)


## The skyline band: towers zr_e_stage_sky_back_m behind the frontage, seeded widths and heights, graded down.
func _build_skyline(lay: Dictionary, seed: int) -> void:
	var arr := _new_arr()
	var z: float = -cfg.zr_e_stage_sky_back_m
	var span: float = float(lay.get("x1", 10.0)) - float(lay.get("x0", -10.0))
	var x: float = float(lay.get("x0", -10.0)) - span
	var x_end: float = float(lay.get("x1", 10.0)) + span
	var tones: PackedColorArray = cfg.zr_e_stage_facade_cols
	var i: int = 0
	while x < x_end:
		var w: float = lerpf(cfg.zr_e_stage_col_m, cfg.zr_e_stage_col_m * 2.4, _h(seed, i, 11))
		var hgt: float = lerpf(cfg.zr_e_stage_sky_h_m.x, cfg.zr_e_stage_sky_h_m.y, _h(seed, i, 12))
		var tone: Color = _graded(tones[i % maxi(tones.size(), 1)] if not tones.is_empty() else Palette.NIGHT_BLOCK,
			cfg.zr_e_stage_sky_grade)
		_quad(arr, [Vector3(x, 0, z), Vector3(x + w, 0, z), Vector3(x + w, hgt, z), Vector3(x, hgt, z)], tone,
			[Vector2(0, 0), Vector2(w, 0), Vector2(w, hgt), Vector2(0, hgt)], Vector2(float(i) * 0.71 + 3.0, w))
		x += w
		i += 1
	_add("Skyline", arr, _facade_mat(cfg.zr_e_stage_sky_grade.x, cfg.zr_e_stage_win_lit * cfg.zr_e_stage_sky_grade.y))


## The street between the frontage and the kerb: the sidewalk, the road, the kerb's lit line.
func _build_street(lay: Dictionary) -> void:
	var arr := _new_arr()
	var span: float = float(lay.get("x1", 10.0)) - float(lay.get("x0", -10.0))
	var xa: float = float(lay.get("x0", -10.0)) - span
	var xb: float = float(lay.get("x1", 10.0)) + span
	var zs: float = cfg.zr_e_stage_street_m
	var zw: float = zs * cfg.zr_e_stage_walk_k
	var zero: Array = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
	_quad(arr, [Vector3(xa, 0, 0), Vector3(xb, 0, 0), Vector3(xb, 0, zw), Vector3(xa, 0, zw)], cfg.zr_e_stage_walk_col, zero,
		Vector2.ZERO)
	_quad(arr, [Vector3(xa, 0, zw), Vector3(xb, 0, zw), Vector3(xb, 0, zs), Vector3(xa, 0, zs)], cfg.zr_e_stage_road_col, zero,
		Vector2.ZERO)
	var ew: float = cfg.zr_e_stage_edge_m
	var lift: float = Z_LINE
	_quad(arr, [Vector3(xa, lift, zw - ew), Vector3(xb, lift, zw - ew), Vector3(xb, lift, zw + ew), Vector3(xa, lift, zw + ew)],
		_edge_col() * 0.6, zero, Vector2.ZERO)
	_add("Street", arr, _flat_mat())


## The section face at the kerb: the clay ground over the whole face (no blank ground), `plan`'s strata stretched along the
## grid (its edge's metres onto the columns' span; its depth onto zr_e_stage_depth_m), the voids of `voids` (open rooms under
## grade) with their bright edges, the grade line (CityStreetRooms.under_mesh in the stage's frame: n toward the camera).
func _build_section(lay: Dictionary, plan: Dictionary, voids: Array[Dictionary]) -> void:
	var cols: int = int(lay.get("cols", 1))
	var gx0: float = -float(cols) * cfg.zr_e_stage_col_m * 0.5
	var gx1: float = -gx0
	var span: float = float(lay.get("x1", 10.0)) - float(lay.get("x0", -10.0))
	var xa: float = float(lay.get("x0", -10.0)) - span
	var xb: float = float(lay.get("x1", 10.0)) + span
	var depth: float = cfg.zr_e_stage_depth_m
	var strata: Array[Dictionary] = []
	strata.append({"kind": "clay", "a0": -xb, "a1": -xa, "y0": -depth, "y1": 0.0})
	var src: Array = plan.get("strata", [])
	var length_m: float = maxf(float(plan.get("lots", 0)) * float(plan.get("lot_m", 0.0)), 0.0)
	var zmax: float = 0.0
	for st: Dictionary in src:
		length_m = maxf(length_m, float(st.get("x1", 0.0)))
		if not bool(st.get("band", false)):
			zmax = maxf(zmax, float(st.get("z1", 0.0)))
	if zmax <= 0.0:
		for st: Dictionary in src:
			zmax = maxf(zmax, float(st.get("z1", 0.0)))
	var kx: float = (gx1 - gx0) / maxf(length_m, 0.001)
	var kz: float = depth / maxf(zmax, 0.001)
	for st: Dictionary in src:
		var band: bool = bool(st.get("band", false))
		var x0: float = gx0 + float(st["x0"]) * kx
		var x1: float = gx0 + float(st["x1"]) * kx
		if band:
			x0 = xa
			x1 = xb
		var y1: float = -float(st["z0"]) * kz
		var y0: float = maxf(-float(st["z1"]) * kz, -depth)
		if y1 - y0 <= 0.001:
			continue
		strata.append({"kind": NetrunUnderStub.draw_key(cfg, st), "a0": -x1, "a1": -x0, "y0": y0, "y1": y1})
	var pl := {"strata": strata, "n": Vector2(0, 1), "ax": Vector2(-1, 0), "grade": 0.0}
	# the stage's own line width and edge gain (a copy of the config: the loaded resource is never changed)
	var scfg: CityConfig = cfg.duplicate() as CityConfig
	scfg.zr_e_ug_edge_bu = cfg.zr_e_stage_line_m
	scfg.zr_e_cut_edge_gain = cfg.zr_e_stage_line_gain
	var m: ArrayMesh = CityStreetRooms.under_mesh(scfg, pl, voids, 0.0, cfg.zr_e_stage_street_m + cfg.zr_e_ug_face_bu)
	if m == null:
		return
	var mi := MeshInstance3D.new()
	mi.name = "Section"
	mi.mesh = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.material_override = _flat_mat()
	_static.add_child(mi)
