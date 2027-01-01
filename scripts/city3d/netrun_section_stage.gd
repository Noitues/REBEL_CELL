class_name NetrunSectionStage
extends NetrunStageBase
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
const GLOW_SHADER := preload("res://shaders/city/street_glow.gdshader")
const INK_SHADER := preload("res://shaders/city/netrun_stage_ink.gdshader")
## The ink pass is drawn first among the see-through things (the glows add over it).
const INK_PRIORITY := -100
## The frontage signs' neons (palette; no red).
const SIGN_COLS: Array[Color] = [Palette.NET_CYAN, Palette.NEON_VIOLET, Palette.CORP_SOLACE, Palette.CRT_AMBER, Palette.CELL_PINK]
## A sign blade (w, h) and band (w, h), m; the strokes of its word.
const BLADE_M := Vector2(1.0, 3.6)
const BAND_M := Vector2(3.8, 1.1)
const SIGN_STROKES := 5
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
## The full-screen ink quad is never culled.
const INK_CULL_MARGIN := 16384.0
## E12 round 6, the buildings' structure: a storey slab's tone (the facade's times it), the slab over the top storey (m),
## the piers at a building's ends (m wide, their tone).
const SLAB_K := 1.45
const SLAB_TOP_M := 0.45
const PIER_M := 0.32
const PIER_K := 0.72
## A stair shaft runs this share of a room's height over the higher floor (the head room).
## A figure's rim light: its width (m) and how far toward white; a screen's light toward white.
const RIM_M := 0.055
const RIM_WHITE_K := 0.6
const SCREEN_WHITE_K := 0.62
## A screen's dark bezel (m).
const PROP_BEZEL_M := 0.06
## The frontage foot line's share of the edge light.
const STREET_LINE_K := 0.8
## A rain streak's width (m) and its slant (across per metre down).
const RAIN_W_M := 0.025
const RAIN_SLANT := 0.12

var cfg: CityConfig = null
var camera: Camera3D = null
var rooms: CityStreetRooms = null
var _env: WorldEnvironment = null
var _static: Node3D = null
var _halo: MeshInstance3D = null
var _dress: Node3D = null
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
	if cfg.zr_e_stage_ink_on:
		# E12 round 6: the illustrated finish (ink lines, grime) as a full-screen pass on the stage camera
		var im := ShaderMaterial.new()
		im.shader = INK_SHADER
		im.render_priority = INK_PRIORITY
		var ik: Vector4 = cfg.zr_e_stage_ink
		im.set_shader_parameter(&"ink_px", ik.x)
		im.set_shader_parameter(&"edge_lo", ik.y)
		im.set_shader_parameter(&"edge_hi", ik.z)
		im.set_shader_parameter(&"ink_alpha", ik.w)
		im.set_shader_parameter(&"ink_color", Vector3(cfg.zr_e_stage_ink_col.r, cfg.zr_e_stage_ink_col.g, cfg.zr_e_stage_ink_col.b))
		im.set_shader_parameter(&"depth_edge", cfg.zr_e_stage_ink_depth)
		im.set_shader_parameter(&"grime", cfg.zr_e_stage_grime.x)
		im.set_shader_parameter(&"grain", cfg.zr_e_stage_grime.y)
		im.set_shader_parameter(&"grime_px", cfg.zr_e_stage_grime.z)
		var qm := QuadMesh.new()
		qm.size = Vector2(2, 2)
		var ink := MeshInstance3D.new()
		ink.name = "StageInk"
		ink.mesh = qm
		ink.material_override = im
		ink.extra_cull_margin = INK_CULL_MARGIN
		ink.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		camera.add_child(ink)
		ink.position = Vector3(0, 0, -1)
	_static = Node3D.new()
	_static.name = "StageStatic"
	add_child(_static)
	rooms = CityStreetRooms.new()
	rooms.name = "StageRooms"
	add_child(rooms)
	rooms.setup_stage(cfg)


## Builds the static stage for layout `lay` (NetrunSectionLayout.lay): the rooms of `open_ids` cut open (the rest plain
## facade / plain section), the section from `plan` (PG8a Underground.to_dict() shape; {} = the clay and bands only), the
## facades seeded by `seed`, a stair shaft for each link of `links` ([[a, b]] node ids) between open rooms of
## neighbouring columns. Rebuilt only when any of them changes.
func build(lay: Dictionary, open_ids: Array, plan: Dictionary, seed: int, links: Array = []) -> void:
	layout = lay
	var key: String = "%d/%s/%s/%d/%s" % [seed, str(lay.get("cells", {})), str(open_ids), hash(str(plan)), str(links)]
	if key == _key:
		return
	_key = key
	for ch in _static.get_children():
		_static.remove_child(ch)
		ch.queue_free()
	var holes_up: Array[Rect2] = []
	var voids: Array[Rect2] = []
	var closed: Array[Rect2] = []
	var boxes: Dictionary = lay.get("boxes", {})
	var up: Dictionary = lay.get("up", {})
	var ids: Array = boxes.keys()
	IdSort.sort_ids(ids)
	for id in ids:
		var b: Dictionary = boxes[id]
		var fr: Rect2 = _face_rect(b)
		if bool(up.get(id, true)):
			if open_ids.has(id):
				holes_up.append(fr)
		elif open_ids.has(id):
			voids.append(fr)
		else:
			closed.append(fr)
	# the stairs: a shaft on the column line between two linked open rooms, from one's floor to the other's
	var st_up: Array = []
	var st_dn: Array = []
	var cells: Dictionary = lay.get("cells", {})
	for ln: Array in links:
		var a: int = int(ln[0])
		var bb: int = int(ln[1])
		if not cells.has(a) or not cells.has(bb) or not open_ids.has(a) or not open_ids.has(bb):
			continue
		var ca: Vector2i = cells[a]
		var cb: Vector2i = cells[bb]
		if absi(ca.x - cb.x) != 1:
			continue
		var x: float = NetrunSectionLayout.col_x(cfg, int(lay.get("cols", 1)), mini(ca.x, cb.x)) + cfg.zr_e_stage_col_m * 0.5
		var ya: float = float((boxes[a] as Dictionary)["base"])
		var yb: float = float((boxes[bb] as Dictionary)["base"])
		var lo: float = minf(ya, yb)
		var hi: float = maxf(ya, yb) + cfg.zr_e_stage_room_m.y * NetrunSectionLayout.SHAFT_HEAD_K
		if hi > 0.0:
			st_up.append({"x": x, "y0": maxf(lo, 0.0), "y1": hi})
		if lo < 0.0:
			st_dn.append({"x": x, "y0": lo, "y1": minf(hi, 0.0)})
	_build_frontage(lay, holes_up, seed, st_up)
	_build_skyline(lay, seed)
	_build_street(lay)
	_build_section(lay, plan, voids, closed, st_dn, seed)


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
	if not p_close:
		fr.size.x *= 1.0 - cfg.zr_e_stage_over_reserve_k  # the whole run left of the docked card (alt_E7)
	var kw: float = fr.size.x / vs.x
	var kh: float = fr.size.y / vs.y
	var basis := Basis.from_euler(Vector3(deg_to_rad(cfg.zr_e_stage_pitch), deg_to_rad(cfg.zr_e_stage_yaw), 0.0))
	var tv: float = tan(deg_to_rad(cfg.zr_e_stage_fov) * 0.5)
	var th: float = tv * vs.x / vs.y
	var x0: float = float(layout.get("x0", -10.0))
	var x1: float = float(layout.get("x1", 10.0))
	var target := Vector3((x0 + x1) * 0.5, 0.0, 0.0)
	var dist: float = (x1 - x0) * 0.5 / maxf(th * kw, 0.001) * cfg.zr_e_stage_over_pull
	if not p_close and cfg.zr_e_stage_over_cols > 0.0 and not focus_ids.is_empty():
		# E12 round 7: st14's scale (the minimap shows the whole run): the current room and its forks in the middle
		var ob: Dictionary = layout.get("boxes", {})
		var sx: float = 0.0
		var nf: int = 0
		for id in focus_ids:
			if ob.has(id):
				sx += ((ob[id] as Dictionary)["centre"] as Vector3).x
				nf += 1
		var half_w: float = cfg.zr_e_stage_over_cols * cfg.zr_e_stage_col_m * 0.5
		if nf > 0:
			var cx: float = sx / float(nf)
			target.x = clampf(cx, minf(x0 + half_w, (x0 + x1) * 0.5), maxf(x1 - half_w, (x0 + x1) * 0.5))
		dist = half_w / maxf(th * kw, 0.001)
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
	m.set_shader_parameter(&"shop_h", cfg.zr_e_stage_ground_m + cfg.zr_e_stage_up_room_h_m)
	m.set_shader_parameter(&"lit_cool", Palette.NIGHT_LIGHT_COOL)
	m.set_shader_parameter(&"lit_violet", Palette.NEON_VIOLET)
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
## height, holed by `holes` (the open rooms above grade) with a bright edge round each; its roof and side returns; the
## stair shafts of `stairs` ([{x, y0, y1}]) over the facade.
func _build_frontage(lay: Dictionary, holes: Array[Rect2], seed: int, stairs: Array = []) -> void:
	var cw: float = cfg.zr_e_stage_col_m
	var cols: int = int(lay.get("cols", 1))
	var face := _new_arr()
	var flat := _new_arr()
	var glow := _new_arr()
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
			if r.end.x > xa and r.position.x < xb:
				mine.append(r)  # a hall's opening runs over two buildings
		for r: Rect2 in CityStreetRooms.sub_rects(Rect2(xa, 0.0, xb - xa, hgt), mine):
			var x0: float = r.position.x
			var x1: float = r.end.x
			var y0: float = r.position.y
			var y1: float = r.end.y
			_quad(face, [Vector3(x0, y0, 0), Vector3(x1, y0, 0), Vector3(x1, y1, 0), Vector3(x0, y1, 0)], tone,
				[Vector2(x0 - xa, y0), Vector2(x1 - xa, y0), Vector2(x1 - xa, y1), Vector2(x0 - xa, y1)], u2)
		# E12 round 6: the building's own structure, through its cut rooms: a slab at every storey line, piers at its ends
		var parts: Array[Rect2] = [Rect2(xa, 0.0, xb - xa, cfg.zr_e_stage_ground_m)]
		var up_rows: int = maxi(cfg.zr_e_grid_up_rows, 1)
		for r in up_rows:
			var sp: Vector2 = NetrunSectionLayout.row_span(cfg, r)
			var nb: float = NetrunSectionLayout.row_span(cfg, r + 1).x if r + 1 < up_rows else sp.y + SLAB_TOP_M
			parts.append(Rect2(xa, sp.y, xb - xa, minf(nb, hgt) - sp.y))
		var slab_c := Color(tone * SLAB_K, 1.0)
		var pier_c := Color(tone * PIER_K, 1.0)
		var zero4: Array = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
		for k in parts.size():
			for q: Rect2 in CityStreetRooms.sub_rects(parts[k], mine):
				if q.size.y <= 0.0:
					continue
				_quad(flat, [Vector3(q.position.x, q.position.y, Z_LINE), Vector3(q.end.x, q.position.y, Z_LINE),
					Vector3(q.end.x, q.end.y, Z_LINE), Vector3(q.position.x, q.end.y, Z_LINE)], slab_c, zero4, Vector2.ZERO)
		for px0: float in [xa, xb - PIER_M]:
			for q2: Rect2 in CityStreetRooms.sub_rects(Rect2(px0, 0.0, PIER_M, hgt), mine):
				_quad(flat, [Vector3(q2.position.x, q2.position.y, Z_LINE * 1.5), Vector3(q2.end.x, q2.position.y, Z_LINE * 1.5),
					Vector3(q2.end.x, q2.end.y, Z_LINE * 1.5), Vector3(q2.position.x, q2.end.y, Z_LINE * 1.5)], pier_c, zero4, Vector2.ZERO)
		# the roof and the side returns
		var rc: Color = tone * ROOF_K
		_quad(flat, [Vector3(xa, hgt, 0), Vector3(xb, hgt, 0), Vector3(xb, hgt, -BLD_DEPTH_M), Vector3(xa, hgt, -BLD_DEPTH_M)],
			Color(rc, 1.0), [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], Vector2.ZERO)
		var sc: Color = tone * SIDE_K
		for x: float in [xa, xb]:
			_quad(flat, [Vector3(x, 0, 0), Vector3(x, 0, -BLD_DEPTH_M), Vector3(x, hgt, -BLD_DEPTH_M), Vector3(x, hgt, 0)],
				Color(sc, 1.0), [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], Vector2.ZERO)
		_roof_clutter(flat, xa, xb, hgt, tone, seed, li)
		if _h(seed, li, 21) < cfg.zr_e_stage_sign_share:
			_sign(flat, glow, xa, xb, hgt, holes, seed, li)
	# the bright poché edge round every open room's opening
	var edge := _edge_col()
	var ew: float = cfg.zr_e_stage_edge_m
	for r: Rect2 in holes:
		_frame_quads(flat, r, ew, Z_EDGE, edge)
	_add("Frontage", face, _facade_mat(1.0, cfg.zr_e_stage_win_lit))
	_add("FrontageFlat", flat, _flat_mat())
	var gm := ShaderMaterial.new()
	gm.shader = GLOW_SHADER
	gm.set_shader_parameter(&"gain", cfg.zr_e_stage_sign_glow)
	gm.set_shader_parameter(&"radial", true)
	_add("FrontageGlow", glow, gm)
	var sm: ArrayMesh = NetrunSectionPaint.paint_stairs(cfg, Z_EDGE * 2.0, stairs, _graded(tones[0] if not tones.is_empty()
		else Palette.NIGHT_BLOCK, cfg.zr_e_stage_front_grade))
	if sm != null:
		var mi := MeshInstance3D.new()
		mi.name = "FrontageStairs"
		mi.mesh = sm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.material_override = _flat_mat()
		_static.add_child(mi)


## Roof clutter on a building xa..xb `hgt` tall: up to zr_e_stage_roof_items boxes / tanks and an antenna, dark against the
## skyline, standing a little behind the facade's top.
func _roof_clutter(arr: Array, xa: float, xb: float, hgt: float, tone: Color, seed: int, li: int) -> void:
	var zero: Array = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
	var c := Color(tone * ROOF_K * ROOF_K, 1.0)
	var z: float = -BLD_DEPTH_M * 0.2
	var n: int = int(_h(seed, li, 31) * float(cfg.zr_e_stage_roof_items + 1))
	for i in n:
		var w: float = lerpf(0.5, 1.5, _h(seed, li, 32 + i))
		var hh: float = lerpf(0.3, 0.95, _h(seed, li, 40 + i))
		var x0: float = lerpf(xa + 0.3, xb - 0.3 - w, _h(seed, li, 48 + i))
		_quad(arr, [Vector3(x0, hgt, z), Vector3(x0 + w, hgt, z), Vector3(x0 + w, hgt + hh, z), Vector3(x0, hgt + hh, z)], c, zero,
			Vector2.ZERO)
	if _h(seed, li, 56) < 0.45:
		var ax: float = lerpf(xa + 0.5, xb - 0.5, _h(seed, li, 57))
		var ah: float = lerpf(1.2, 2.6, _h(seed, li, 58))
		_quad(arr, [Vector3(ax, hgt, z), Vector3(ax + 0.06, hgt, z), Vector3(ax + 0.06, hgt + ah, z), Vector3(ax, hgt + ah, z)], c,
			zero, Vector2.ZERO)


## A sign on building xa..xb: a blade at an end or a band over the shops (clear of the open rooms `holes`), a dark backing,
## a word of neon strokes in one of SIGN_COLS (graded as the frontage), and its soft glow.
func _sign(arr: Array, glow: Array, xa: float, xb: float, hgt: float, holes: Array[Rect2], seed: int, li: int) -> void:
	var zero: Array = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
	var blade: bool = _h(seed, li, 22) < 0.5
	var sz: Vector2 = BLADE_M if blade else BAND_M
	var y0: float = cfg.zr_e_stage_ground_m + cfg.zr_e_stage_up_room_h_m + 0.15
	var over_top: float = NetrunSectionLayout.row_span(cfg, maxi(cfg.zr_e_grid_up_rows, 1) - 1).y + 0.3
	if not blade and hgt - over_top > sz.y + 0.3:
		y0 = over_top  # the band over the top storey, clear of the rooms
	if blade:
		y0 = lerpf(y0, maxf(y0, hgt - sz.y - 0.3), _h(seed, li, 23))
	var x0: float = lerpf(xa + 0.4, xb - 0.4 - sz.x, _h(seed, li, 25))
	if blade:
		x0 = xa + 0.15 if _h(seed, li, 24) < 0.5 else xb - 0.15 - sz.x
	var r := Rect2(x0, y0, sz.x, sz.y)
	for hr: Rect2 in holes:
		if hr.grow(0.2).intersects(r):
			return
	var nc: Color = _graded(SIGN_COLS[int(_h(seed, li, 26) * 97.0) % SIGN_COLS.size()], cfg.zr_e_stage_front_grade)
	var zb: float = Z_EDGE * 3.0
	_quad(arr, [Vector3(r.position.x, r.position.y, zb), Vector3(r.end.x, r.position.y, zb), Vector3(r.end.x, r.end.y, zb),
		Vector3(r.position.x, r.end.y, zb)], Color(Palette.NIGHT_BLOCK * 0.7, 1.0), zero, Vector2.ZERO)
	var zs: float = Z_EDGE * 4.0
	var pad: float = 0.12
	for k in SIGN_STROKES:
		var a: float = float(k) / float(SIGN_STROKES)
		var b: float = (float(k) + lerpf(0.45, 0.8, _h(seed, li, 60 + k))) / float(SIGN_STROKES)
		var q: Rect2
		if blade:
			q = Rect2(r.position.x + pad, r.end.y - pad - (r.size.y - pad * 2.0) * b, r.size.x - pad * 2.0, (r.size.y - pad * 2.0) * (b - a))
		else:
			q = Rect2(r.position.x + pad + (r.size.x - pad * 2.0) * a, r.position.y + pad, (r.size.x - pad * 2.0) * (b - a), r.size.y - pad * 2.0)
		_quad(arr, [Vector3(q.position.x, q.position.y, zs), Vector3(q.end.x, q.position.y, zs), Vector3(q.end.x, q.end.y, zs),
			Vector3(q.position.x, q.end.y, zs)], nc, zero, Vector2.ZERO)
	var g: Rect2 = r.grow(maxf(sz.x, sz.y) * 0.45)
	var zg: float = Z_EDGE * 5.0
	_quad(glow, [Vector3(g.position.x, g.position.y, zg), Vector3(g.end.x, g.position.y, zg), Vector3(g.end.x, g.end.y, zg),
		Vector3(g.position.x, g.end.y, zg)], nc, [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)], Vector2.ZERO)


## The soft halos round the rooms on the route: `items` [{rect: the room's face rect (x, y), z: its face, col: the state's
## colour}], a glow strip zr_e_stage_halo_m wide round each opening, fading outward. Replaces the last.
func set_halos(items: Array) -> void:
	if _halo != null and is_instance_valid(_halo):
		_halo.queue_free()
	_halo = null
	var arr := _new_arr()
	var w: float = cfg.zr_e_stage_halo_m
	for it: Dictionary in items:
		var r: Rect2 = it["rect"]
		var z: float = float(it["z"]) + Z_EDGE * 6.0
		var c: Color = it["col"]
		# four strips: UV.y 0 at the opening, 1 at the strip's outer edge (street_glow fades along UV.y)
		var strips: Array = [
			[Vector2(r.position.x, r.end.y), Vector2(r.end.x, r.end.y), Vector2(r.end.x + w, r.end.y + w), Vector2(r.position.x - w, r.end.y + w)],
			[Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.position.y), Vector2(r.position.x - w, r.position.y - w), Vector2(r.end.x + w, r.position.y - w)],
			[Vector2(r.position.x, r.position.y), Vector2(r.position.x, r.end.y), Vector2(r.position.x - w, r.end.y + w), Vector2(r.position.x - w, r.position.y - w)],
			[Vector2(r.end.x, r.end.y), Vector2(r.end.x, r.position.y), Vector2(r.end.x + w, r.position.y - w), Vector2(r.end.x + w, r.end.y + w)]]
		for sp: Array in strips:
			var p0: Vector2 = sp[0]
			var p1: Vector2 = sp[1]
			var p2: Vector2 = sp[2]
			var p3: Vector2 = sp[3]
			_quad(arr, [Vector3(p0.x, p0.y, z), Vector3(p1.x, p1.y, z), Vector3(p2.x, p2.y, z), Vector3(p3.x, p3.y, z)], c,
				[Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)], Vector2.ZERO)
	if (arr[0] as PackedVector3Array).is_empty():
		return
	var a: Array = []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = arr[0]
	a[Mesh.ARRAY_COLOR] = arr[1]
	a[Mesh.ARRAY_TEX_UV] = arr[2]
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	_halo = MeshInstance3D.new()
	_halo.name = "RouteHalos"
	_halo.mesh = m
	_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var gm := ShaderMaterial.new()
	gm.shader = GLOW_SHADER
	gm.set_shader_parameter(&"gain", cfg.zr_e_stage_halo_gain)
	_halo.material_override = gm
	add_child(_halo)


## The rooms' dress on the stage (alt_E7's dioramas): per room of `items` [{box, col: the kind's light, k: its share, id}]
## a figure's silhouette standing in the room (seeded by the room id), the light pooled on its floor and the cone of its
## ceiling lamp, in the room's light. Replaces the last.
func set_dress(items: Array) -> void:
	if _dress != null and is_instance_valid(_dress):
		_dress.queue_free()
	_dress = Node3D.new()
	_dress.name = "RoomDress"
	add_child(_dress)
	var figs := _new_arr()
	var rims := _new_arr()
	var props := _new_arr()
	var pools := _new_arr()
	var cones := _new_arr()
	var spills := _new_arr()
	var uv: Array = [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	var zero: Array = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
	for it: Dictionary in items:
		var b: Dictionary = it["box"]
		var c: Vector3 = b["centre"]
		var h: Vector3 = b["half"]
		var y0: float = float(b["base"])
		var y1: float = float(b["top"])
		var hh: float = y1 - y0
		var zf: float = c.z + h.z
		var lc: Color = Color((it["col"] as Color) * float(it["k"]), 1.0)
		var id: int = int(it["id"])
		# the floor pool: the room's light on its floor (radial, from the middle)
		var px0: float = c.x - h.x * 0.85
		var px1: float = c.x + h.x * 0.85
		var fy: float = y0 + Z_LINE
		_quad(pools, [Vector3(px0, fy, zf - h.z * 1.9), Vector3(px1, fy, zf - h.z * 1.9), Vector3(px1, fy, zf - h.z * 0.1),
			Vector3(px0, fy, zf - h.z * 0.1)], lc, uv, Vector2.ZERO)
		# the ceiling lamp's cone (fades down from the ceiling)
		var lx: float = c.x + h.x * lerpf(-0.35, 0.35, _h(id, 1, 71))
		var zc: float = zf - h.z * 1.2
		_quad(cones, [Vector3(lx - h.x * 0.18, y1, zc), Vector3(lx + h.x * 0.18, y1, zc), Vector3(lx + h.x * 0.55, y0, zc),
			Vector3(lx - h.x * 0.55, y0, zc)], lc, uv, Vector2.ZERO)
		# a figure: legs, body, head (a silhouette against the lit back wall)
		var fx: float = c.x + h.x * lerpf(-0.45, 0.45, _h(id, 2, 72))
		var fh: float = minf(hh, cfg.zr_e_stage_room_m.y) * cfg.zr_e_stage_figure_k
		var zfig: float = zf - h.z * 0.9
		var fc := Color(Palette.INK, 1.0)
		var parts: Array[Rect2] = [Rect2(fx - fh * 0.1, y0, fh * 0.085, fh * 0.45), Rect2(fx + fh * 0.015, y0, fh * 0.085, fh * 0.45),
			Rect2(fx - fh * 0.15, y0 + fh * 0.42, fh * 0.3, fh * 0.4), Rect2(fx - fh * 0.09, y0 + fh * 0.82, fh * 0.18, fh * 0.18)]
		var rim_c := Color(lc.lerp(Palette.TEXT_HI, RIM_WHITE_K), 1.0)
		for r: Rect2 in parts:
			# the rim light: the silhouette's edge lit by the room, just behind it
			var rr: Rect2 = r.grow(RIM_M)
			_quad(rims, [Vector3(rr.position.x, rr.position.y, zfig - Z_LINE), Vector3(rr.end.x, rr.position.y, zfig - Z_LINE),
				Vector3(rr.end.x, rr.end.y, zfig - Z_LINE), Vector3(rr.position.x, rr.end.y, zfig - Z_LINE)], rim_c, zero, Vector2.ZERO)
			_quad(figs, [Vector3(r.position.x, r.position.y, zfig), Vector3(r.end.x, r.position.y, zfig), Vector3(r.end.x, r.end.y, zfig),
				Vector3(r.position.x, r.end.y, zfig)], fc, zero, Vector2.ZERO)
		_kind_props(props, String(it.get("kind", "")), c, h, y0, y1, zf, lc, id)
		# the room's light spilling onto the wall or the section round it
		var sp: Rect2 = Rect2(c.x - h.x, y0, h.x * 2.0, hh).grow(cfg.zr_e_stage_spill_m)
		var zsp: float = zf + Z_EDGE * 8.0
		_quad(spills, [Vector3(sp.position.x, sp.position.y, zsp), Vector3(sp.end.x, sp.position.y, zsp), Vector3(sp.end.x, sp.end.y, zsp),
			Vector3(sp.position.x, sp.end.y, zsp)], lc, uv, Vector2.ZERO)
	for part: Array in [["Rims", rims, null], ["Figures", figs, null], ["Props", props, null], ["Pools", pools, cfg.zr_e_stage_pool_gain],
			["Cones", cones, cfg.zr_e_stage_cone_gain], ["Spills", spills, cfg.zr_e_stage_spill_gain]]:
		var arr: Array = part[1]
		if (arr[0] as PackedVector3Array).is_empty():
			continue
		var a: Array = []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = arr[0]
		a[Mesh.ARRAY_COLOR] = arr[1]
		a[Mesh.ARRAY_TEX_UV] = arr[2]
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		var mi := MeshInstance3D.new()
		mi.name = String(part[0])
		mi.mesh = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if part[2] == null:
			mi.material_override = _flat_mat()
		else:
			var gm := ShaderMaterial.new()
			gm.shader = GLOW_SHADER
			gm.set_shader_parameter(&"gain", float(part[2]))
			gm.set_shader_parameter(&"radial", String(part[0]) == "Pools" or String(part[0]) == "Spills")
			mi.material_override = gm
		_dress.add_child(mi)


## Per-kind props beyond the kit, as chunky flat cut-outs inside a room (centre `c`, half `h`, floor y0, ceiling y1, open face
## zf, in its light `lc`), sized to one storey however tall the room: the mainframe and the terminal glowing screens on the
## back wall and a desk with a terminal; the server rack tall racks with lit unit rows and a screen; the router (storage)
## stacked crates and a shelf with a small rack; the bio lab two lit tubes.
func _kind_props(arr: Array, kind: String, c: Vector3, h: Vector3, y0: float, y1: float, zf: float, lc: Color, id: int) -> void:
	var zero: Array = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
	var hh: float = minf(y1 - y0, cfg.zr_e_stage_room_m.y)
	var zb: float = zf - h.z * 1.92  # just in front of the back wall
	var zd: float = zf - h.z * 0.75
	var dark := Color(Palette.DESK_DARK, 1.0)
	var scr := Color(lc.lerp(Palette.TEXT_HI, SCREEN_WHITE_K), 1.0)
	var rect := func(x0: float, x1: float, ya: float, yb: float, z: float, col: Color) -> void:
		_quad(arr, [Vector3(x0, ya, z), Vector3(x1, ya, z), Vector3(x1, yb, z), Vector3(x0, yb, z)], col, zero, Vector2.ZERO)
	var screen := func(sx: float, sw: float, ya: float, yb: float, z: float) -> void:
		rect.call(sx - PROP_BEZEL_M, sx + sw + PROP_BEZEL_M, ya - PROP_BEZEL_M, yb + PROP_BEZEL_M, z, dark)
		rect.call(sx, sx + sw, ya, yb, z + Z_LINE, scr)
	var desk := func(dx: float, dw: float) -> void:
		rect.call(dx, dx + dw, y0 + hh * 0.27, y0 + hh * 0.34, zd, dark)  # the desk top
		rect.call(dx + 0.05, dx + 0.2, y0, y0 + hh * 0.27, zd, dark)
		rect.call(dx + dw - 0.2, dx + dw - 0.05, y0, y0 + hh * 0.27, zd, dark)
		rect.call(dx + dw * 0.28, dx + dw * 0.66, y0 + hh * 0.34, y0 + hh * 0.58, zd, dark)  # the terminal
		rect.call(dx + dw * 0.32, dx + dw * 0.62, y0 + hh * 0.37, y0 + hh * 0.55, zd + Z_LINE, scr)
	match kind:
		"mainframe", "terminal":
			for k in 2:
				var sx: float = c.x + h.x * lerpf(-0.8, 0.2, _h(id, k, 81)) + float(k) * h.x * 0.5
				screen.call(sx, h.x * 0.46, y0 + hh * 0.5, y0 + hh * 0.8, zb)
			desk.call(c.x + h.x * lerpf(-0.7, 0.0, _h(id, 3, 82)), h.x * 1.0)
		"server_rack":
			var n: int = 2 + int(_h(id, 4, 86) * 2.0)
			var rw: float = h.x * 0.34
			var rx: float = c.x - h.x * 0.9
			for k in n:
				rect.call(rx, rx + rw, y0, y0 + hh * 0.86, zb, dark)
				var uy: float = y0 + hh * 0.08
				while uy < y0 + hh * 0.8:
					rect.call(rx + rw * 0.12, rx + rw * (0.3 + 0.5 * _h(id, k, int(uy * 10.0))), uy, uy + hh * 0.035, zb + Z_LINE, scr)
					uy += hh * 0.09
				rx += rw + h.x * 0.08
			screen.call(c.x + h.x * 0.35, h.x * 0.45, y0 + hh * 0.45, y0 + hh * 0.72, zb)
		"router":
			var crate := Color(Palette.DESK_METAL * 0.75, 1.0)
			var bx: float = c.x - h.x * 0.88
			for k in 3:
				var cw: float = h.x * lerpf(0.32, 0.46, _h(id, k, 83))
				var ch: float = hh * lerpf(0.2, 0.34, _h(id, k, 84))
				rect.call(bx, bx + cw, y0, y0 + ch, zd, crate)
				rect.call(bx + cw * 0.08, bx + cw * 0.92, y0 + ch * 0.45, y0 + ch * 0.55, zd + Z_LINE, dark)
				if _h(id, k, 85) < 0.5:
					rect.call(bx + cw * 0.1, bx + cw * 0.9, y0 + ch, y0 + ch * 1.8, zd, dark)
				bx += cw + 0.08
			var shx: float = c.x + h.x * 0.2
			for k in 3:
				var sy: float = y0 + hh * (0.18 + 0.26 * float(k))
				rect.call(shx, c.x + h.x * 0.92, sy, sy + 0.08, zb, dark)
				rect.call(shx + 0.1, shx + 0.1 + h.x * 0.3, sy + 0.08, sy + hh * 0.16, zb, crate)
				rect.call(shx + h.x * 0.45, shx + h.x * 0.55, sy + 0.1, sy + hh * 0.1, zb + Z_LINE, scr)
		"bio_lab":
			for k in 2:
				var tx: float = c.x + h.x * (-0.6 + 0.75 * float(k))
				var tw: float = h.x * 0.36
				rect.call(tx - 0.08, tx + tw + 0.08, y0, y0 + hh * 0.12, zd, dark)
				rect.call(tx, tx + tw, y0 + hh * 0.12, y0 + hh * 0.78, zd, scr)
				rect.call(tx - 0.08, tx + tw + 0.08, y0 + hh * 0.78, y0 + hh * 0.86, zd, dark)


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
	_add("Skyline", arr, _facade_mat(cfg.zr_e_stage_sky_grade.x, cfg.zr_e_stage_sky_win_lit))
	# the sky's glow over the skyline, fading up from the horizon
	var sky := _new_arr()
	var zg: float = z - Z_EDGE * 50.0
	var gh: float = cfg.zr_e_stage_sky_glow_h_m
	_quad(sky, [Vector3(float(lay.get("x0", -10.0)) - span, 0, zg), Vector3(x_end, 0, zg), Vector3(x_end, gh, zg),
		Vector3(float(lay.get("x0", -10.0)) - span, gh, zg)], cfg.zr_e_stage_sky_glow_col,
		[Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)], Vector2.ZERO)
	var gm := ShaderMaterial.new()
	gm.shader = GLOW_SHADER
	gm.set_shader_parameter(&"gain", cfg.zr_e_stage_sky_glow_gain)
	gm.set_shader_parameter(&"radial", false)
	_add("SkyGlow", sky, gm)
	# the rain: thin streaks over the street, in front of the frontage (seeded)
	var rain := _new_arr()
	var rx0: float = float(lay.get("x0", -10.0)) - span * 0.5
	var rx1: float = float(lay.get("x1", 10.0)) + span * 0.5
	var top_y: float = cfg.zr_e_stage_sky_h_m.y
	for k in cfg.zr_e_stage_rain_n:
		var rx: float = lerpf(rx0, rx1, _h(seed, k, 91))
		var ry: float = lerpf(0.0, top_y, _h(seed, k, 92))
		var rz: float = lerpf(Z_EDGE * 20.0, cfg.zr_e_stage_street_m * 0.9, _h(seed, k, 93))
		var rl: float = lerpf(cfg.zr_e_stage_rain_len_m.x, cfg.zr_e_stage_rain_len_m.y, _h(seed, k, 94))
		var slant: float = rl * RAIN_SLANT
		_quad(rain, [Vector3(rx, ry, rz), Vector3(rx + RAIN_W_M, ry, rz), Vector3(rx + RAIN_W_M + slant, ry + rl, rz),
			Vector3(rx + slant, ry + rl, rz)], cfg.zr_e_stage_rain_col, [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)],
			Vector2.ZERO)
	var rm := ShaderMaterial.new()
	rm.shader = GLOW_SHADER
	rm.set_shader_parameter(&"gain", cfg.zr_e_stage_rain_gain)
	rm.set_shader_parameter(&"radial", false)
	_add("Rain", rain, rm)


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
		_edge_col(), zero, Vector2.ZERO)
	# the street line: the frontage's foot lit along the sidewalk
	_quad(arr, [Vector3(xa, 0.0, Z_EDGE), Vector3(xb, 0.0, Z_EDGE), Vector3(xb, ew * 1.5, Z_EDGE), Vector3(xa, ew * 1.5, Z_EDGE)],
		_edge_col() * STREET_LINE_K, zero, Vector2.ZERO)
	_add("Street", arr, _flat_mat())


## The section face at the kerb (NetrunSectionPaint: alt_E5-E7's banded ground and infrastructure, no bare ground):
## `plan`'s strata found under each column by its edge's metres stretched over the columns' span and its depth onto
## zr_e_stage_depth_m; the open rooms under grade `voids` cut through with their bright edges, the cut-off ones `closed`
## built walls, the stair shafts `stairs` ([{x, y0, y1}]), the grade line.
func _build_section(lay: Dictionary, plan: Dictionary, voids: Array[Rect2], closed: Array[Rect2], stairs: Array, seed: int) -> void:
	var cols: int = int(lay.get("cols", 1))
	var gx0: float = -float(cols) * cfg.zr_e_stage_col_m * 0.5
	var gx1: float = -gx0
	var span: float = float(lay.get("x1", 10.0)) - float(lay.get("x0", -10.0))
	var xa: float = float(lay.get("x0", -10.0)) - span
	var xb: float = float(lay.get("x1", 10.0)) + span
	var src: Array = plan.get("strata", [])
	var length_m: float = maxf(float(plan.get("lots", 0)) * float(plan.get("lot_m", 0.0)), 0.0)
	var zmax: float = 0.0
	for st: Dictionary in src:
		length_m = maxf(length_m, float(st.get("x1", 0.0)))
		if not bool(st.get("band", false)):
			zmax = maxf(zmax, float(st.get("z1", 0.0)))
	var kx: float = (gx1 - gx0) / maxf(length_m, 0.001)
	var kz: float = cfg.zr_e_stage_depth_m / maxf(zmax, 0.001)
	# the painter's line width and edge gain: the stage's (a copy of the config: the loaded resource is never changed)
	var scfg: CityConfig = cfg.duplicate() as CityConfig
	scfg.zr_e_ug_edge_bu = cfg.zr_e_stage_line_m
	scfg.zr_e_cut_edge_gain = cfg.zr_e_stage_line_gain
	var m: ArrayMesh = NetrunSectionPaint.paint(scfg, lay, cfg.zr_e_stage_street_m + cfg.zr_e_ug_face_bu, voids, closed, plan, gx0,
		kx, kz, stairs, seed, xa, xb)
	if m == null:
		return
	var mi := MeshInstance3D.new()
	mi.name = "Section"
	mi.mesh = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.material_override = _flat_mat()
	_static.add_child(mi)
