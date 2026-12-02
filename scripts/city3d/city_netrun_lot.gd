class_name CityNetrunLot
extends Node3D
## PZ2A S2 (designer 2026-11-28: the netrun IS the real 3D city street at netrun polish; option c): the netrun diorama's
## content (NetrunDiorama's street, under and rooms layers of NetrunModuleKit parts, built from NetrunLotSlice's slice of
## the run's real frontage and rooms) put into the street's own city world under NetrunLotFrame (stage metres -> world BU),
## its own render layer lit only by its own lights (the city's sun leaves it; its key light and room lights light only it).
## The frontage prisms it replaces are hidden by a per-instance bit (CityView3D.set_prism_hide: no chunk rebuild) below the
## lot's cap height. It is one more layer of the city's LOD (designer: "only when we reach a certain zoom level"): its band
## weight follows the camera's eye distance to the lot (zr_pz2_band_bu), the replaced prisms dissolving out as it rises,
## the kit showing from the first step, and the city's environment eased toward the diorama's street look by the same
## weight (look()). View only.

## PZ2B: the camera glide's timing and ease (the map camera's ease: no motion entry of its own).
const GLIDE_MOTION := &"map_camera_ease"
## The kit's own render layer (one of the 20; the city's world is 1, ground 2, life 3).
const KIT_LAYER_BIT := 6
## PZ2L (the plate's rooms: their own dim key, as the diorama's rooms layer): the rooms layer's render layer. The street key
## lights the kit's layer only; the rooms key (layers.rooms) lights the rooms only; the rooms' own lamps light both (their
## warm light spills out onto the street).
const ROOMS_LAYER_BIT := 7
## PZ2D: the merged window panes' shader (merge_static).
const PANES_SHADER := preload("res://shaders/netrun3d/n3d_window_merged.gdshader")
## PZ2C: the rooms first (the subject takes its shader instance slots before the facades' window panes).
const LAYERS: Array[String] = ["rooms", "under", "street"]

var cfg: CityConfig = null
var city: CityView3D = null
var frame: NetrunLotFrame = null
var def3d: NetrunKit3dDef = null
## The built stage window (m) and its centre (world BU, the band's distance is measured to it).
var win: Vector2 = Vector2.ZERO
var centre: Vector3 = Vector3.ZERO
## The band weight now (0: the city's own LOD only, 1: the polish layer); -1 before the first frame. `hold` >= 0 pins it.
var weight: float = -1.0
var hold: float = -1.0
## PZ2B: the stage x span (m) of each column (one run lot per layer), first layer first; empty on a PZ2A lot.
var spans: Array[Vector2] = []
## PZ2B: the camera glide (overview -> focus, focus -> focus along the street): from, to, and the share done (-1: none).
var cam_from: CityIsoCamera = null
var cam_to: CityIsoCamera = null
var glide_k: float = -1.0
var _hidden: Array[int] = []
var _cap_y: float = 0.0
var _env0: Dictionary = {}
var _sun_mask0: int = -1
## PZ2C: the city's post quad's own visibility before the lot (1 / 0; -1: not taken).
var _post_vis0: int = -1
## PZ2C: the city's street dress nodes hidden under the lot -> their own visibility.
var _dress: Dictionary = {}
## CY10: the road strip under the jack-in street (null when off).
var _road: Node3D = null
## TR1b: the road plane's lane geometry in the kit's space (x range along the street, z range across it, y of the plane, the cut-out x ranges), for the moving cars.
var _road_x: Vector2 = Vector2.ZERO
var _road_z: Vector2 = Vector2.ZERO
var _road_y: float = 0.0
var _road_holes: Array[Vector2] = []
var _road_cars: bool = false
const ROAD_SHADER := preload("res://shaders/city/city_cy10_road.gdshader")
## CY11: the road shader's hole slots.
const MAX_ROAD_HOLES := 8
## PZ2C: every this many frames the street pieces under the lot are rescanned (chunk rebuilds).
const RESCAN_FRAMES := 20
## PZ2C: when the rooms fill the frame's height, this share of the spare height stays over the top room.
const FRAME_TOP_SHARE := 0.25
var parts: int = 0
## PZ2C: the lot's input (NetrunLotSlice.from_run), the rooms of every column, the built columns and mode, the kit's node.
var data: Dictionary = {}
var rooms_all: Array = []
var built_cols: Vector2i = Vector2i(-9, -9)
var built_mode: String = ""
var built_xr: Vector2 = Vector2.ZERO
var _content: Node3D = null
## PZ2F (S6): the walls' dissolve share now (0: every room's wall plug whole, 1: every one gone), each room's rank along the
## street (id -> 0..1, the street's start to its boss; set_ranks), the plugs of the built window (id -> MeshInstance3D) and
## their one shared material.
var walls_k: float = 1.0
var ranks: Dictionary = {}
var plugs: Dictionary = {}
var _plug_mat: ShaderMaterial = null
const PLUG_SHADER := preload("res://shaders/netrun3d/n3d_wall_plug.gdshader")
## PZ2C: keeps the build timings in `build_log` (the capture and perf tools set it and print the lines).
static var trace: bool = false
var build_log: Array[String] = []


## The 3D look's def for the game's frame (content/netrun/netrun_3d_kit.tres duplicated, dims.game over the spike's module
## sizes, as NetrunN3dStage.setup), the storeys set to the city's floor height so the facades' floors meet the real rooms.
static func game_def() -> NetrunKit3dDef:
	var src: NetrunKit3dDef = load(NetrunKit3dDef.CONTENT_PATH) as NetrunKit3dDef
	var d: NetrunKit3dDef = src.duplicate(true) as NetrunKit3dDef
	d.layers = d.layers.duplicate(true)
	d.dims = d.dims.duplicate(true)
	var gd: Dictionary = d.dims.get("game", {})
	for k: String in gd.keys():
		d.dims[k] = gd[k]
	var c: CityConfig = CityView3D.CONFIG
	d.dims["storey_m"] = c.zr_floor_bu * c.fr_m_per_bu
	d.dims["ground_floor_m"] = c.zr_floor_bu * c.fr_m_per_bu
	d.slice = {}
	# PZ2L (the plate's facades: sparse, calm lit windows; the rooms lead): the lot's facades light fewer windows, dimmer
	var fl: Vector2 = c.zr_pz2_facade_lit
	var ls: Dictionary = (d.window_cols.get("lit_share", {}) as Dictionary).duplicate()
	for k: Variant in ls.keys():
		ls[k] = float(ls[k]) * fl.x
	ls["default"] = float(ls.get("default", 0.5)) * fl.x  # a building type the kit lists no share for (NetrunModuleKit.facade)
	d.window_cols = d.window_cols.duplicate(true)
	d.window_cols["lit_share"] = ls
	d.window_emit *= fl.y
	d.room_light_k *= c.zr_pz2_room_light_k
	return d


## The band weight at eye distance `d` (BU) to the lot: 0 past zr_pz2_band_bu.x, 1 inside .y, smoothstep between. Pure.
static func band_weight(c: CityConfig, d: float) -> float:
	var b: Vector2 = c.zr_pz2_band_bu
	if b.x <= b.y:
		return 1.0 if d <= b.y else 0.0
	return smoothstep(0.0, 1.0, clampf((b.x - d) / (b.x - b.y), 0.0, 1.0))


## Builds the lot of `lot` (NetrunLotSlice.from_run's result, built with `p_def`) on city `p_city`: the stage window of
## the run's columns (PZ2B, `columns`: the run lot of each layer, BCityMap.street_run "columns"; empty: the run's first
## zr_pz2_lots lots, PZ2A), its frontage prisms hidden under the lot's cap. Call once, then add to the city.
func build(p_city: CityView3D, lot: Dictionary, p_def: NetrunKit3dDef, columns: Array = [], mode: String = "") -> void:
	city = p_city
	cfg = p_city.cfg if p_city != null else CityView3D.CONFIG
	frame = lot["frame"]
	def3d = p_def
	data = lot
	name = "NetrunLot"
	# PZ2E: the layers' own spans (their rooms' hull: several layers share a lot), else the column lots'
	var lsp: Array = lot.get("spans", [])
	spans = column_spans(frame, columns)
	if lsp.size() == columns.size() and not lsp.is_empty():
		spans.assign(lsp)
	var all_x: Vector2 = hull(spans, 0, spans.size() - 1) if not spans.is_empty() else frame.lots_x(0, maxi(cfg.zr_pz2_lots, 1) - 1)
	rooms_all = (NetrunLotSlice.window(lot["slice"], all_x.x, all_x.y).get("rooms", []) as Array)
	transform = frame.xform()
	# the kit's own key (the diorama's street key, its angle in stage terms), lighting only the kit
	var key := DirectionalLight3D.new()
	key.name = "LotKey"
	key.light_color = def3d.layers.get("street", {}).get("key_color", def3d.key_color)
	key.light_energy = float(def3d.layers.get("street", {}).get("key_energy", def3d.key_energy))
	var ka: Vector2 = def3d.layers.get("street", {}).get("key_angle", def3d.key_angle)
	key.rotation_degrees = Vector3(ka.x, ka.y, 0.0)
	key.light_cull_mask = 1 << (KIT_LAYER_BIT - 1)
	key.shadow_enabled = true
	key.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	key.directional_shadow_max_distance = 120.0 / frame.mpb
	add_child(key)
	# PZ2L: the rooms' own key (the diorama's rooms layer: a dim fill, the room lamps lead)
	var rl: Dictionary = def3d.layers.get("rooms", {})
	var rkey := DirectionalLight3D.new()
	rkey.name = "LotRoomsKey"
	rkey.light_color = rl.get("key_color", def3d.key_color)
	rkey.light_energy = float(rl.get("key_energy", def3d.key_energy))
	var rka: Vector2 = rl.get("key_angle", def3d.key_angle)
	rkey.rotation_degrees = Vector3(rka.x, rka.y, 0.0)
	rkey.light_cull_mask = 1 << (ROOMS_LAYER_BIT - 1)
	rkey.shadow_enabled = true
	rkey.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	rkey.directional_shadow_max_distance = 120.0 / frame.mpb
	add_child(rkey)
	var gf: float = float(def3d.dims.get("ground_floor_m", 3.8))
	var sm: float = float(def3d.dims.get("storey_m", 3.2))
	var cap_m: float = float(lot.get("cap_m", gf + sm * float(maxi(cfg.zr_pz2_storeys, 2) - 1)))
	_cap_y = frame.origin.y + (cap_m + float(def3d.dims.get("parapet_m", 1.0))) / frame.mpb
	if spans.is_empty():
		set_window(Vector2i(-1, -1), "full")
	else:
		set_window(Vector2i(0, spans.size() - 1) if mode == "over" else focus_cols(cfg, spans.size(), -1), mode if mode != "" else "focus")


## PZ2C (perf: the kit built in full over the focus window only): (re)builds the kit over columns `cols` (x..y; (-1, -1): the
## PZ2A window, the run's first zr_pz2_lots lots). `mode` "over": the overview's cheap version over those columns (no under
## layer, the slice's zr_pz2_over_drop keys dropped); "focus" / "full": every layer in full. The frontage prisms under the
## window hidden (given back as the window moves). No-op when the window and mode are already built.
func set_window(cols: Vector2i, mode: String, xr: Vector2 = Vector2.ZERO) -> void:
	if cols == built_cols and mode == built_mode and xr == built_xr and _content != null:
		return
	var t0: int = Time.get_ticks_usec()
	built_cols = cols
	built_mode = mode
	built_xr = xr
	if cols.x < 0 or spans.is_empty():
		win = frame.lots_x(0, maxi(cfg.zr_pz2_lots, 1) - 1)
	else:
		win = hull(spans, cols.x, cols.y) if mode == "over" else focus_win(cfg, spans, cols)
		if mode != "over" and xr != Vector2.ZERO:  # PZ2L4: the focus frame's own span (it stands left of its columns)
			win = Vector2(minf(win.x, xr.x), maxf(win.y, xr.y))
	if _content != null:
		remove_child(_content)
		_content.free()  # at once: its parts' shader instance slots are given back before the new window takes its own
	_content = Node3D.new()
	_content.name = "Kit"
	var sl: Dictionary = NetrunLotSlice.window(data["slice"], win.x, win.y)
	# PZ2C (perf): a wide real building is cut to the window grown by zr_pz2_clip_pad_m (its prisms past it stay the city's)
	var pad: float = cfg.zr_pz2_clip_pad_m
	for b: Dictionary in sl.get("buildings", []):
		b["x0"] = maxf(float(b["x0"]), win.x - pad)
		b["x1"] = minf(float(b["x1"]), win.y + pad)
	# the street and the section under it run on across the frame (the near plane opens the ground there: no void beside it)
	sl["x0"] = minf(float(sl.get("x0", win.x)), win.x) - cfg.zr_pz2_section_pad_m
	sl["x1"] = maxf(float(sl.get("x1", win.y)), win.y) + cfg.zr_pz2_section_pad_m
	var rain0: int = def3d.rain_n
	var plain0: Variant = def3d.dims.get("facade_plain", false)
	var layers: Array[String] = LAYERS
	if mode == "over" and not cfg.zr_pz2_over_close:  # PZ2L4 (note 3): the netrun's overview keeps the close view's detail
		for k: String in cfg.zr_pz2_over_drop:
			sl.erase(k)
		def3d.rain_n = 0
		def3d.dims["facade_plain"] = true
	for k2: String in cfg.zr_pz2_drop:  # PZ2L4 (note 6): no box car
		sl.erase(k2)
	# PZ2L4 (note 5): bigger blade signs (the kit's blade_sign, scaled) and more street lamps (the kit's lamp)
	var blade_w0: Variant = def3d.dims.get("blade_w", 1.1)
	if cfg.zr_pz2_sign_k > 0.0:
		def3d.dims["blade_w"] = float(blade_w0) * cfg.zr_pz2_sign_k
		for bl: Variant in sl.get("blades", []):
			(bl as Dictionary)["h"] = float((bl as Dictionary)["h"]) * cfg.zr_pz2_sign_k
	sl["lamps"] = lamp_xs(cfg, win, sl.get("shafts", []))
	sl["holos"] = holo_slots(cfg, win, sl.get("rooms", []))  # PZ2L5: FarHolo billboards on the street
	sl["cars"] = car_slots(cfg, win, sl.get("rooms", []))  # PZ2L5: the old flying car, hovering
	sl["ground_seg"] = cfg.zr_pz2_ground_seg_m  # PZ2L5: the ground alternates along the street
	sl["ground_pool"] = cfg.zr_pz2_ground_pool
	var under_span: Vector2 = under_span_of(cfg, sl.get("rooms", []))
	def3d.slice = sl
	centre = frame.to_world(Vector3((win.x + win.y) * 0.5, 0.0, 0.0))
	var n0: int = parts
	parts = 0
	_build_plugs(sl)  # PZ2F: before the layers (their instance uniforms take the buffer's slots first)
	var jobs: Array = []  # [layer, its slice]
	for ly0: String in layers:
		if ly0 != "under":
			jobs.append([ly0, sl])
		else:
			jobs.append_array(under_jobs(cfg, sl, under_span))
	for job: Array in jobs:
		var ly: String = String(job[0])
		var t1: int = Time.get_ticks_usec()
		def3d.slice = job[1]
		var dio := NetrunDiorama.new()
		dio.name = "Lot_" + ly
		dio.build(def3d, ly)  # built out of the tree: its environment, camera and key never enter the city's world
		for c: Node in dio.get_children():
			if c is WorldEnvironment or c is Camera3D or c is DirectionalLight3D or (c is MeshInstance3D and c.name == "Ink3D"):
				dio.remove_child(c)
				c.free()
		if cfg.zr_pz2_merge:
			var tm: int = Time.get_ticks_usec()
			var m0: int = merge_static(dio)
			if trace:
				build_log.append("merge %s %s: %d parts into multimeshes, %d ms" % [mode, ly, m0, (Time.get_ticks_usec() - tm) / 1000])
		_content.add_child(dio)
		var p0: int = parts
		_layer_all(dio, ROOMS_LAYER_BIT if ly == "rooms" else KIT_LAYER_BIT)
		# PZ2L: the facades (built on the rooms layer, as the diorama's) over the window's rows band recede
		var kd: Vector4 = kit_dim(cfg, frame, sl.get("rooms", []))
		var nd: int = _set_kit_dim(dio, kd, face_of(cfg, frame, def3d, ly))
		if trace:
			build_log.append("kit dim %s: %d materials, %s" % [ly, nd, str(kd)])
		if trace:
			build_log.append("layer %s %s cols %s: %d parts, %d ms" % [mode, ly, str(cols), parts - p0, (Time.get_ticks_usec() - t1) / 1000])
	def3d.rain_n = rain0
	def3d.dims["facade_plain"] = plain0
	def3d.dims["blade_w"] = blade_w0
	add_child(_content)
	_make_road()  # CY10
	# the frontage prisms the window replaces
	var was: Array[int] = _hidden.duplicate()
	_hidden.clear()
	for n: int in data["hide"]:
		var c2: Vector2 = city.model.prisms[n]["centre"] if city != null and city.model != null else Vector2.ZERO
		var xs: float = frame.to_stage(Vector3(c2.x, 0.0, c2.y)).x
		if xs >= win.x - cfg.lot_bu * frame.mpb * 0.5 and xs <= win.y + cfg.lot_bu * frame.mpb * 0.5:
			_hidden.append(n)
	if is_inside_tree() and city != null:
		for n: int in was:
			if not _hidden.has(n):
				city.set_prism_hide(n, false)
		for n: int in _hidden:
			if not was.has(n):
				city.set_prism_hide(n, true)
	if trace:
		build_log.append("window %s cols %s: %d parts (was %d), %d ms" % [mode, str(cols), parts, n0, (Time.get_ticks_usec() - t0) / 1000])


## PZ2D (perf): the static parts of every facade under `dio` (built, not in the tree) drawn as one MultiMesh per (material,
## shadow, shape): every box (BoxMesh) as a scaled unit box, every window pane (NetrunModuleKit.WINDOW) as a scaled unit
## quad on n3d_window_merged with its four instance uniforms in the instance's colour and custom data (one shader instance
## slot for all of them), other quads as scaled unit quads. A part qualifies when it has no script and no children, on a
## shader without instance uniforms (the panes aside). The originals are freed. Returns how many parts went into the
## MultiMeshes.
static func merge_static(dio: Node3D) -> int:
	var plan: Dictionary = merge_plan(dio)
	var unit_box := BoxMesh.new()
	unit_box.size = Vector3.ONE
	var unit_quad := QuadMesh.new()
	unit_quad.size = Vector2.ONE
	var pane_mat: ShaderMaterial = null
	for g: Dictionary in plan["groups"]:
		var xfs: Array = g["xf"]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		var pane: bool = String(g["shape"]) == "pane"
		mm.use_colors = pane
		mm.use_custom_data = pane
		mm.mesh = unit_box if String(g["shape"]) == "box" else unit_quad
		mm.instance_count = xfs.size()
		mm.buffer = mm_buffer(xfs, g["col"] if pane else [], g["cust"] if pane else [])  # one upload (per-instance calls cost ~1 s)
		var out := MultiMeshInstance3D.new()
		out.name = "MergedPanes" if pane else "Merged"
		out.multimesh = mm
		var mat: ShaderMaterial = g["mat"]
		if pane:
			if pane_mat == null:
				pane_mat = ShaderMaterial.new()
				pane_mat.shader = PANES_SHADER
				for u: String in ["emit_k", "glass", "refl", "refl_k", "dim_k"]:
					pane_mat.set_shader_parameter(u, mat.get_shader_parameter(u))
			mat = pane_mat
		out.material_override = mat
		out.cast_shadow = g["shadow"]
		dio.add_child(out)
	var gone: Array = plan["gone"]
	for g2: Node in gone:
		g2.get_parent().remove_child(g2)
		g2.free()
	return gone.size()


## PZ2D: what merge_static draws for `dio`: {"groups": [{"mat", "shadow", "shape" ("box" / "quad" / "pane"), "xf" (each
## instance's transform in dio's space: the part's, scaled from the unit shape), "col" / "cust" (a pane's light_col, and
## lit, curtain, vseed)}] in first-seen order, "gone": the parts they replace}. Reads only.
static func merge_plan(dio: Node3D) -> Dictionary:
	var groups: Dictionary = {}  # key -> {"mat", "shadow", "shape" ("box" / "quad" / "pane"), "xf": Array[Transform3D], "col", "cust"}
	var keys: Array[String] = []
	var gone: Array[Node] = []
	var iu: Dictionary = {}  # shader -> true when it has no instance uniforms
	var st: Array = [[dio, Transform3D.IDENTITY, false]]  # node, its transform in dio's space, inside a facade
	while not st.is_empty():
		var e: Array = st.pop_back()
		var n: Node3D = e[0]
		var xf: Transform3D = e[1]
		var in_f: bool = bool(e[2]) or String(n.name).begins_with("Facade_")
		for ch: Node in n.get_children():
			if not (ch is Node3D) or not (ch as Node3D).visible:
				continue
			var cx: Transform3D = xf * (ch as Node3D).transform
			if not (ch is MeshInstance3D):
				st.append([ch, cx, in_f])
				continue
			if not in_f or ch.get_child_count() > 0 or ch.get_script() != null:
				continue
			var mi := ch as MeshInstance3D
			var mat := mi.material_override as ShaderMaterial
			if mat == null or mat.shader == null:
				continue
			var shape: String = ""
			var sc := Vector3.ONE
			if mi.mesh is BoxMesh and (mi.mesh as BoxMesh).subdivide_width == 0 and (mi.mesh as BoxMesh).subdivide_height == 0 \
					and (mi.mesh as BoxMesh).subdivide_depth == 0:
				shape = "box"
				sc = (mi.mesh as BoxMesh).size
			elif mi.mesh is QuadMesh and (mi.mesh as QuadMesh).orientation == PlaneMesh.FACE_Z and (mi.mesh as QuadMesh).center_offset == Vector3.ZERO:
				shape = "pane" if mat.shader == NetrunModuleKit.WINDOW else "quad"
				sc = Vector3((mi.mesh as QuadMesh).size.x, (mi.mesh as QuadMesh).size.y, 1.0)
			if shape == "" or sc.x <= 0.0 or sc.y <= 0.0 or sc.z <= 0.0:
				continue
			if shape != "pane":
				if not iu.has(mat.shader):
					iu[mat.shader] = _instance_uniforms(mat.shader).is_empty()
				if not bool(iu[mat.shader]):
					continue  # a shader with instance uniforms keeps its parts (each takes its own instance slots)
			var key: String = "%d/%d/%s" % [mat.get_instance_id(), int(mi.cast_shadow), shape]
			if not groups.has(key):
				groups[key] = {"mat": mat, "shadow": mi.cast_shadow, "shape": shape, "xf": [], "col": [], "cust": []}
				keys.append(key)
			var g: Dictionary = groups[key]
			(g["xf"] as Array).append(cx * Transform3D(Basis.from_scale(sc), Vector3.ZERO))
			if shape == "pane":
				var lc: Variant = mi.get_instance_shader_parameter(&"light_col")
				var lv: Vector3 = lc if lc is Vector3 else Vector3(1.0, 0.7, 0.4)
				var lit: Variant = mi.get_instance_shader_parameter(&"lit")
				var cur: Variant = mi.get_instance_shader_parameter(&"curtain")
				var vs: Variant = mi.get_instance_shader_parameter(&"vseed")
				(g["col"] as Array).append(Color(lv.x, lv.y, lv.z, 1.0))
				(g["cust"] as Array).append(Color(float(lit) if lit != null else 0.0, float(cur) if cur != null else 0.5,
					float(vs) if vs != null else 0.0, 0.0))
			gone.append(mi)
	var out: Array[Dictionary] = []
	for key: String in keys:
		out.append(groups[key])
	return {"groups": out, "gone": gone}


## PZ2D: a MultiMesh's buffer (TRANSFORM_3D: 12 floats a row-major 3x4 transform, then the colour's 4 and the custom
## data's 4 when given) for transforms `xfs`, colours `cols` and custom data `custs` (empty: not used). Pure.
static func mm_buffer(xfs: Array, cols: Array, custs: Array) -> PackedFloat32Array:
	var stride: int = 12 + (4 if not cols.is_empty() else 0) + (4 if not custs.is_empty() else 0)
	var buf := PackedFloat32Array()
	buf.resize(xfs.size() * stride)
	for j in xfs.size():
		var t: Transform3D = xfs[j]
		var o: int = j * stride
		buf[o] = t.basis.x.x
		buf[o + 1] = t.basis.y.x
		buf[o + 2] = t.basis.z.x
		buf[o + 3] = t.origin.x
		buf[o + 4] = t.basis.x.y
		buf[o + 5] = t.basis.y.y
		buf[o + 6] = t.basis.z.y
		buf[o + 7] = t.origin.y
		buf[o + 8] = t.basis.x.z
		buf[o + 9] = t.basis.y.z
		buf[o + 10] = t.basis.z.z
		buf[o + 11] = t.origin.z
		o += 12
		for extra: Array in [cols, custs]:
			if extra.is_empty():
				continue
			var c: Color = extra[j]
			buf[o] = c.r
			buf[o + 1] = c.g
			buf[o + 2] = c.b
			buf[o + 3] = c.a
			o += 4
	return buf


## PZ2D: the instance uniform names of shader `sh` (from its code). Pure.
static func _instance_uniforms(sh: Shader) -> Array[StringName]:
	var out: Array[StringName] = []
	var re := RegEx.create_from_string("instance\\s+uniform\\s+\\w+\\s+(\\w+)")
	for m: RegExMatch in re.search_all(sh.code):
		out.append(StringName(m.get_string(1)))
	return out


## PZ2F (S6): the opening wall plug `r` (a slice room, stage m) stands in front of, and its face's z: above grade the facade's
## hole (the room's own rect, the facade line z 0), under grade the section's void (the room grown by the kit's wall and slab
## thickness, as NetrunDiorama._build_under cuts it) on the section plane (cut_z). {"rect": Rect2 (x, y up), "z": float,
## "up": bool}. Pure.
static func plug_face(dims: Dictionary, r: Dictionary) -> Dictionary:
	var up: bool = bool(r.get("up", false))
	var rr := Rect2(float(r["x0"]), float(r["y0"]), float(r["x1"]) - float(r["x0"]), float(r["y1"]) - float(r["y0"]))
	if up:
		return {"rect": rr, "z": 0.0, "up": true}
	var wt: float = float(dims.get("wall_m", 0.3))
	var sl: float = float(dims.get("slab_m", 0.3))
	return {"rect": Rect2(rr.position - Vector2(wt, sl), rr.size + Vector2(wt, sl) * 2.0), "z": float(dims.get("cut_z", 10.0)), "up": false}


## PZ2F (S6): the open share of a room's wall at the walls' dissolve share `k`, the room's rank `rank` (0: the street's start,
## 1: its boss) and each room's own share `window` of the dissolve (the stagger: a later rank starts later, the last one ends
## at k 1). Pure.
static func wall_open(k: float, rank: float, window: float) -> float:
	if k >= 1.0 or k <= 0.0:
		return clampf(k, 0.0, 1.0)  # the ends exact (the float share of the last rank lands a hair under 1)
	var w: float = clampf(window, 0.01, 1.0)
	return clampf((k - clampf(rank, 0.0, 1.0) * (1.0 - w)) / w, 0.0, 1.0)


## PZ2F (S6): each room's rank along the street (id -> 0..1: the street's start to its boss), for the walls' stagger.
func set_ranks(r: Dictionary) -> void:
	ranks = r.duplicate()
	set_walls(walls_k)


## PZ2F (S6, PCN1 ARRIVE / DEPART on the lot): the walls between the camera and every room's interior dissolved to share
## `k` (0: sealed, 1: open), staggered start to boss (wall_open by rank); a room with no rank goes by its x along the
## window. The share stays over window rebuilds (the plugs of a new window take it).
func set_walls(k: float) -> void:
	walls_k = clampf(k, 0.0, 1.0)
	var win_k: float = cfg.zr_pz2_wall_stagger if cfg != null else 1.0
	for id: Variant in plugs:
		var mi: MeshInstance3D = plugs[id]
		if not is_instance_valid(mi):
			continue
		var o: float = wall_open(walls_k, float(ranks.get(id, mi.get_meta(&"x_rank", 0.0))), win_k)
		mi.set_instance_shader_parameter(&"open", o)
		mi.visible = o < 1.0
		mi.set_meta(&"open", o)


## PZ2F: the open share of room `id`'s wall now (-1: no plug in the built window).
func wall_of(id: int) -> float:
	var mi: Variant = plugs.get(id, null)
	return float((mi as MeshInstance3D).get_meta(&"open", 0.0)) if mi != null and is_instance_valid(mi) else -1.0


## PZ2F (S6): one wall plug per room of window slice `sl` (a quad over its opening, plug_face, zr_pz2_wall_lift_m in front),
## all on the one shared n3d_wall_plug material, its wall the room's building's wall colour (above grade) or the section's
## fill (under grade), seated at the walls' share now.
func _build_plugs(sl: Dictionary) -> void:
	plugs.clear()
	if _plug_mat == null:
		_plug_mat = ShaderMaterial.new()
		_plug_mat.shader = PLUG_SHADER
		_plug_mat.set_shader_parameter(&"cell_m", cfg.zr_pz2_wall_cell_m)
		_plug_mat.set_shader_parameter(&"edge", cfg.zr_pz2_wall_edge)
		_plug_mat.set_shader_parameter(&"edge_col", Palette.NET_CYAN)
		_plug_mat.set_shader_parameter(&"grid_m", Vector2(float(def3d.dims.get("bay_m", 2.3)), float(def3d.dims.get("storey_m", 3.2))))
		var g: Color = def3d.mat("glass").get("albedo", Color(0.05, 0.07, 0.12))
		_plug_mat.set_shader_parameter(&"glass", g)
	var root := Node3D.new()
	root.name = "WallPlugs"
	_content.add_child(root)
	var bfam: Array = []
	for b: Dictionary in sl.get("buildings", []):
		bfam.append([float(b["x0"]), float(b["x1"]), String(b.get("family", "concrete"))])
	var fill: Color = def3d.mat("stratum_fill").get("albedo", Color(0.2, 0.17, 0.2))
	var rs: Array = sl.get("rooms", [])
	var xs: Array = []
	for r: Dictionary in rs:
		xs.append(float(r["x0"]))
	var lo: float = xs.min() if not xs.is_empty() else 0.0
	var hi: float = xs.max() if not xs.is_empty() else 0.0
	for r: Dictionary in rs:
		var f: Dictionary = plug_face(def3d.dims, r)
		var rr: Rect2 = f["rect"]
		var col: Color = fill
		if bool(f["up"]):
			var cx: float = rr.get_center().x
			for bf: Array in bfam:
				if cx >= float(bf[0]) and cx <= float(bf[1]):
					col = def3d.mat(String(bf[2])).get("albedo", col)
					break
		var q := QuadMesh.new()
		q.size = rr.size
		var mi := MeshInstance3D.new()
		mi.name = "Plug_%d" % int(r["id"])
		mi.mesh = q
		mi.material_override = _plug_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = Vector3(rr.get_center().x, rr.get_center().y, float(f["z"]) + cfg.zr_pz2_wall_lift_m)
		mi.layers = 1 << (KIT_LAYER_BIT - 1)
		mi.set_instance_shader_parameter(&"wall_col", Vector3(col.r, col.g, col.b))
		mi.set_instance_shader_parameter(&"glazed", 1.0 if bool(f["up"]) else 0.0)
		mi.set_meta(&"x_rank", (float(r["x0"]) - lo) / maxf(hi - lo, 0.001))
		root.add_child(mi)
		plugs[int(r["id"])] = mi
	set_walls(walls_k)


## PZ2C: the rooms of every column (stage m; the slice's rooms over the whole run window), for the framings.
func rooms() -> Array:
	return rooms_all


## Every geometry under `n` on render layer `bit` only (the kit's, or PZ2L the rooms'), every light lighting only the kit
## (a rooms light: the rooms and the kit, its spill on the street), light ranges in the world's BU.
func _layer_all(n: Node, bit: int = KIT_LAYER_BIT) -> void:
	for c: Node in n.get_children():
		if c is GeometryInstance3D:
			(c as GeometryInstance3D).layers = 1 << (bit - 1)
			parts += 1
		if c is Light3D:
			(c as Light3D).light_cull_mask = (1 << (KIT_LAYER_BIT - 1)) | (1 << (bit - 1))
			if bit == ROOMS_LAYER_BIT and not (c is DirectionalLight3D):  # PZ2L: the rooms' practicals run warm
				(c as Light3D).light_color = (c as Light3D).light_color.lerp(cfg.zr_pz2_room_warm_col, clampf(cfg.zr_pz2_room_warm, 0.0, 1.0))
			# PZ2L: Godot's falloff is pow(distance, -attenuation) in world units: in BU (1 / mpb of a metre) a kit light
			# shone mpb^attenuation brighter than the diorama's (~1.85x: the washed-out rooms); the energy takes it back
			if c is OmniLight3D:
				(c as OmniLight3D).omni_range /= frame.mpb
				(c as Light3D).light_energy *= pow(frame.mpb, -(c as OmniLight3D).omni_attenuation)
			elif c is SpotLight3D:
				(c as SpotLight3D).spot_range /= frame.mpb
				(c as Light3D).light_energy *= pow(frame.mpb, -(c as SpotLight3D).spot_attenuation)
		_layer_all(c, bit)


func _enter_tree() -> void:
	if city == null:
		return
	for n: int in _hidden:
		city.set_prism_hide(n, true)
	var sun: DirectionalLight3D = city.sun()
	if sun != null:
		_sun_mask0 = sun.light_cull_mask
		sun.light_cull_mask = _sun_mask0 & ~(1 << (KIT_LAYER_BIT - 1)) & ~(1 << (ROOMS_LAYER_BIT - 1))
	var env: Environment = city.environment()
	if env != null:
		for k: String in ["tonemap_mode", "tonemap_exposure", "glow_enabled", "glow_intensity", "glow_bloom", "glow_hdr_threshold",
				"ssao_enabled", "ssao_intensity", "ambient_light_source", "ambient_light_color", "ambient_light_energy",
				"adjustment_enabled", "adjustment_saturation", "adjustment_contrast"]:
			_env0[k] = env.get(k)
	weight = -1.0
	_apply(0.0)


func _exit_tree() -> void:
	if _road_cars and city != null and is_instance_valid(city) and city.zoom_street != null:
		var ml: CityMotionLayers = city.zoom_street.motion_layers()
		if ml != null:
			ml.set_zoom_lanes([])
	_road_cars = false
	if city == null or not is_instance_valid(city):
		return
	for n: int in _hidden:
		city.set_prism_hide(n, false)
	city.set_lot_band(0.0, 0.0)
	var post: Node3D = _post_node()
	if post != null and _post_vis0 >= 0:
		post.visible = _post_vis0 == 1
	_post_vis0 = -1
	_dress_visible(true)
	var sun: DirectionalLight3D = city.sun()
	if sun != null and _sun_mask0 >= 0:
		sun.light_cull_mask = _sun_mask0
	var env: Environment = city.environment()
	if env != null:
		for k: String in _env0:
			env.set(k, _env0[k])


func _process(_dt: float) -> void:
	if city == null or city.iso == null:
		return
	if glide_k >= 0.0:
		var secs: float = Motion.seconds(GLIDE_MOTION)
		glide_k = 1.0 if secs <= 0.0 else minf(glide_k + _dt / secs, 1.0)
		city.set_iso(cam_now())
		if glide_k >= 1.0:
			glide_k = -1.0
	var w: float = hold if hold >= 0.0 else band_weight(cfg, city.iso.eye().distance_to(centre))
	_sync_road_cars()  # TR1b: the motion layers may arrive after the road
	if absf(w - weight) > 0.0005:
		_apply(w)
	elif weight >= 0.5 and Engine.get_process_frames() % RESCAN_FRAMES == 0:
		_dress_visible(false)  # chunks the city rebuilt (a LOD step) come back with their ground over the street


## Sets the band weight `w`: the kit shows from the first step, the replaced prisms dissolve out (Bayer) below the cap, the
## city's environment eases toward the diorama's street look.
func _apply(w: float) -> void:
	weight = w
	visible = w > 0.001
	if city != null:
		var dm: Vector3 = dim_of(cfg, frame)
		city.set_lot_band(w, _cap_y, dm, cfg.zr_pz2_haze if dm.x + dm.y > 0.0 else Color(0, 0, 0, 0),
			cfg.zr_pz2_air)  # PZ2L: the haze with the dim
		_dress_visible(w < 0.5)
		# PZ2C (the diorama's grade, designer: "look and feel like the diorama today"): the city's screen post (its night grade,
		# haze, fog and rain wash the kit saturated blue; the plate has none of it) leaves past the band's half, as the tone mapper
		var post: Node3D = _post_node()
		if post != null:
			if _post_vis0 < 0:
				_post_vis0 = 1 if post.visible else 0
			post.visible = _post_vis0 == 1 and w < 0.5
	if _road != null:
		_road.visible = w >= 0.5
		_sync_road_cars()
	look(w)


## CY10: `n`'s transform in the kit's space (the lot may be out of the tree while it builds).
func _rel_xf(n: Node3D) -> Transform3D:
	var t: Transform3D = Transform3D.IDENTITY
	var cur: Node = n
	while cur != null and cur != _content:
		if cur is Node3D:
			t = (cur as Node3D).transform * t
		cur = cur.get_parent()
	return t


## CY10: the road strip of the jack-in street: a plane at grade over zr_cy10_road_m of the section's front (out from the strata's
## cut face), asphalt / lane marks / sheen (shaders/city/city_cy10_road.gdshader, colours from the config), so the street reads as
## a road from above at the tilted pose. It is short, so the under rooms the cut face shows stay in view. Shown with the street
## (weight past half); a child of the kit (freed with it on a rebuild).
func _make_road() -> void:
	_road = null
	if _content == null or not cfg.zr_cy10_road_show or cfg.zr_cy10_road_m <= 0.0:
		return
	var box := AABB()
	var got: bool = false
	for st: Node in _content.find_children("Strata", "Node3D", true, false):
		for mi: Node in st.find_children("Stratum_*", "MeshInstance3D", true, false):
			var bb: AABB = _rel_xf(mi as Node3D) * (mi as MeshInstance3D).get_aabb()
			box = bb if not got else box.merge(bb)
			got = true
	if not got:
		return
	var m := ShaderMaterial.new()
	m.shader = ROAD_SHADER
	m.set_shader_parameter(&"asphalt", Vector3(cfg.zr_cy10_asphalt.r, cfg.zr_cy10_asphalt.g, cfg.zr_cy10_asphalt.b))
	m.set_shader_parameter(&"paint_white", Vector3(cfg.zr_paint_white.r, cfg.zr_paint_white.g, cfg.zr_paint_white.b))
	m.set_shader_parameter(&"paint_yellow", Vector3(cfg.zr_paint_yellow.r, cfg.zr_paint_yellow.g, cfg.zr_paint_yellow.b))
	m.set_shader_parameter(&"sky_col", Vector3(cfg.zr_cy11_sky.r, cfg.zr_cy11_sky.g, cfg.zr_cy11_sky.b))
	m.set_shader_parameter(&"width_m", cfg.zr_cy10_road_m)
	for k: Array in [[&"grime_k", cfg.zr_cy11_grime_k], [&"crack_k", cfg.zr_cy11_crack_k], [&"gutter_k", cfg.zr_cy11_gutter_k],
			[&"paint_k", cfg.zr_cy11_paint_k], [&"wear_k", cfg.zr_cy11_wear_k], [&"puddle_thr", cfg.zr_cy11_puddle_thr],
			[&"refl_k", cfg.zr_cy11_refl_k], [&"wet_refl_k", cfg.zr_cy11_wet_refl_k], [&"rough_dry", cfg.zr_cy11_rough_dry],
			[&"lift_k", cfg.zr_cy11_lift_k], [&"edge_m", cfg.zr_cy11_edge_m], [&"ssr_steps", cfg.zr_cy11_ssr_steps],
			[&"ssr_step_m", cfg.zr_cy11_ssr_step_m], [&"ssr_grow", cfg.zr_cy11_ssr_grow], [&"debug_mode", cfg.zr_cy12_debug]]:
		m.set_shader_parameter(k[0] as StringName, k[1])
	# the road is one plane over the whole section; the under rooms' columns (grown by zr_cy10_hole_m) are cut out of it in SCREEN space
	# (CY11): the shader removes the road between the screen x of each hole's edges, so the cut is one vertical line on screen
	var holes: Array[Vector2] = []
	for r: Dictionary in rooms_all:
		if float(r["y0"]) < 0.0:
			holes.append(Vector2(float(r["x0"]) - cfg.zr_cy10_hole_m, float(r["x1"]) + cfg.zr_cy10_hole_m))
	var merged: Array[Vector2] = merge_holes(holes, MAX_ROAD_HOLES)
	var cx: float = (box.position.x + box.end.x) * 0.5
	var cz: float = box.end.z + cfg.zr_cy10_road_m * 0.5
	var cy: float = box.end.y - cfg.zr_cy10_road_drop_m
	var hl := PackedVector2Array()
	hl.resize(MAX_ROAD_HOLES)
	for i in merged.size():
		hl[i] = Vector2(merged[i].x - cx, merged[i].y - cx)
	m.set_shader_parameter(&"holes", hl)
	m.set_shader_parameter(&"hole_n", merged.size())
	m.set_shader_parameter(&"org", Vector2(cx, cz))
	m.set_shader_parameter(&"anchor", Vector2(cfg.zr_cy10_road_drop_m, -cfg.zr_cy10_road_m * 0.5))
	var road := Node3D.new()
	road.name = "CY10Road"
	var q := PlaneMesh.new()
	q.size = Vector2(box.end.x - box.position.x, cfg.zr_cy10_road_m)
	var mi2 := MeshInstance3D.new()
	mi2.name = "Road"
	mi2.mesh = q
	mi2.material_override = m
	mi2.position = Vector3(cx, cy, cz)
	mi2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi2.layers = 1 << (KIT_LAYER_BIT - 1)  # lit by the kit's own key and lamps, as the rest of the kit
	road.add_child(mi2)
	_content.add_child(road)
	_road = road
	_road.visible = weight >= 0.5
	_road_x = Vector2(box.position.x, box.end.x)
	_road_z = Vector2(box.end.z, box.end.z + cfg.zr_cy10_road_m)
	_road_y = cy
	_road_holes = merged
	_road_cars = false


## TR1b: the lane polylines of the road plane's fast traffic, in the kit's space: `n` lanes spread across the road's z range `zr`, each running along x over `xr`
## and broken at the cut-out x ranges `holes` (no cars over the under rooms' openings; pieces under `min_len` are dropped), at height `y`. Even lanes run +x, odd -x (the
## caller reverses). Pure, ordered by (lane, piece).
static func road_lanes(n: int, xr: Vector2, zr: Vector2, y: float, holes: Array[Vector2], min_len: float) -> Array[PackedVector3Array]:
	var out: Array[PackedVector3Array] = []
	var pieces: Array[Vector2] = []
	var x := xr.x
	for h: Vector2 in holes:  # sorted by x (merge_holes)
		if h.y <= xr.x or h.x >= xr.y:
			continue
		if h.x - x >= min_len:
			pieces.append(Vector2(x, h.x))
		x = maxf(x, h.y)
	if xr.y - x >= min_len:
		pieces.append(Vector2(x, xr.y))
	for ln in maxi(n, 0):
		var z := lerpf(zr.x, zr.y, (float(ln) + 0.5) / float(n))
		for pc: Vector2 in pieces:
			out.append(PackedVector3Array([Vector3(pc.x, y, z), Vector3(pc.y, y, z)]))
	return out


## TR1b: the road plane's moving cars follow the road's visibility (they run on it, in the kit's frame, in world points through the kit's transform).
func _sync_road_cars() -> void:
	var on: bool = _road != null and _road.visible and city != null and is_instance_valid(city) and city.zoom_street != null and is_inside_tree()
	if on == _road_cars:
		return
	var ml: CityMotionLayers = city.zoom_street.motion_layers() if (city != null and is_instance_valid(city) and city.zoom_street != null) else null
	if ml == null:
		return
	_road_cars = on
	var lanes: Array[PackedVector3Array] = []
	if on:
		var xf: Transform3D = _content.global_transform
		var lift := Vector3(0.0, cfg.zr_moving_lift_bu, 0.0)
		for ln: PackedVector3Array in road_lanes(cfg.zr_moving_lanes, _road_x, _road_z, _road_y, _road_holes, cfg.zr_moving_min_piece_m):
			var pts := PackedVector3Array()
			for p: Vector3 in ln:
				pts.append(xf * p + lift)
			lanes.append(pts)
	ml.set_zoom_lanes(lanes)


## CY11: the x ranges `holes` merged where they overlap, and, past `cap` of them, across the narrowest gaps. Sorted by x. Pure.
static func merge_holes(holes: Array[Vector2], cap: int) -> Array[Vector2]:
	var hs: Array[Vector2] = holes.duplicate()
	hs.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x or (a.x == b.x and a.y < b.y))
	var out: Array[Vector2] = []
	for h: Vector2 in hs:
		if not out.is_empty() and h.x <= out[out.size() - 1].y:
			out[out.size() - 1].y = maxf(out[out.size() - 1].y, h.y)
		else:
			out.append(h)
	while out.size() > maxi(cap, 1):
		var at: int = 0
		var gap: float = INF
		for i in out.size() - 1:
			var g: float = out[i + 1].x - out[i].y
			if g < gap:
				gap = g
				at = i
		out[at].y = out[at + 1].y
		out.remove_at(at + 1)
	return out


## PZ2D (designer 2A: "small rooms are fine as long as each room has a marker that stays readable"): room rect `r` (px) in
## the overview grown to at least zr_pz2_marker_px (x `k`, the view's share of the 1920 reference), on its centre. Pure.
static func marker_rect(c: CityConfig, r: Rect2, k: float) -> Rect2:
	var sz := Vector2(maxf(r.size.x, c.zr_pz2_marker_px.x * k), maxf(r.size.y, c.zr_pz2_marker_px.y * k))
	return Rect2(r.get_center() - sz * 0.5, sz)


## PZ2D (designer 3A, light): the towers' dim under the lot for the building shader (darken, desaturate, ramp BU). Pure.
static func dim_of(c: CityConfig, f: NetrunLotFrame) -> Vector3:
	var mpb: float = f.mpb if f != null and f.mpb > 0.0 else 1.0
	return Vector3(clampf(c.zr_pz2_dim.x, 0.0, 1.0), clampf(c.zr_pz2_dim.y, 0.0, 1.0), maxf(c.zr_pz2_dim_ramp_m, 0.0) / mpb)


## PZ2L (brief PZ2L.4, designer 3A light: the rooms lead): the kit's own facades over the rows band recede with the city's
## towers: the shader's lot_dim (world height of the band's top: the run's highest room, the ease zr_pz2_dim_ramp_m over it,
## darken zr_pz2_dim.x, desaturate .y). Pure.
static func kit_dim(c: CityConfig, f: NetrunLotFrame, rooms: Array) -> Vector4:
	var top: float = -INF
	for r: Dictionary in rooms:
		top = maxf(top, float(r["y1"]))
	if top == -INF or f == null:
		return Vector4(0.0, 1.0, 0.0, 0.0)
	var mpb: float = f.mpb if f.mpb > 0.0 else 1.0
	return Vector4(f.to_world(Vector3(0.0, top, 0.0)).y, maxf(c.zr_pz2_dim_ramp_m, 0.01) / mpb, clampf(c.zr_pz2_dim.x, 0.0, 1.0),
		clampf(c.zr_pz2_dim.y, 0.0, 1.0))


## PZ2L4 (note 5): the stage x (m) of the street lamps over window `w`: one every zr_pz2_lamp_every_m from the window's first
## half interval, none inside a stair shaft's span (`shafts`: {x0, x1}) grown a metre. Pure.
static func lamp_xs(c: CityConfig, w: Vector2, shafts: Array) -> Array[float]:
	var out: Array[float] = []
	if c.zr_pz2_lamp_every_m <= 0.0:
		return out
	var x: float = w.x + c.zr_pz2_lamp_every_m * 0.5
	while x < w.y:
		var ok: bool = true
		for sf: Variant in shafts:
			if x > float((sf as Dictionary)["x0"]) - 1.0 and x < float((sf as Dictionary)["x1"]) + 1.0:
				ok = false
		if ok:
			out.append(x)
		x += c.zr_pz2_lamp_every_m
	return out


## PZ2L5: a deterministic hash of two ints (0..1), for the seeded placements. Pure.
static func hash01(a: int, b: int) -> float:
	var h: int = ((a * 73856093) ^ (b * 19349663) ^ 83492791) & 0x7FFFFFFF
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7FFFFFFF
	h = h ^ (h >> 16)
	return float(h & 0xFFFF) / 65535.0


## PZ2L5: true when no above-grade room of `rooms` (stage m; x0 x1 y0 y1, up) lies behind the screen box x .. x + w, y .. y + h
## (grown `m` metres): a thing hung in front of the facade there would cover a room. Pure.
static func clear_of_rooms(rooms: Array, x: float, w: float, y: float, h: float, m: float = 0.5) -> bool:
	for r: Dictionary in rooms:
		if not bool(r.get("up", false)):
			continue
		if float(r["x1"]) + m > x and float(r["x0"]) - m < x + w and float(r["y1"]) + m > y and float(r["y0"]) - m < y + h:
			return false
	return true


## PZ2L5 (designer "1A"): the street holograms of window `w` over `rooms`: [{x (centre), y (foot), z, w, ci (colour index), i}],
## one slot every zr_pz2_holo_every_m on a fixed grid of the stage, jittered by the slot's hash, dropped where it would cover
## a room. Pure.
static func holo_slots(c: CityConfig, w: Vector2, rooms: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if c.zr_pz2_holo_every_m <= 0.0:
		return out
	var k0: int = int(floor(w.x / c.zr_pz2_holo_every_m))
	var k1: int = int(ceil(w.y / c.zr_pz2_holo_every_m))
	for k in range(k0, k1 + 1):
		var x: float = (float(k) + 0.25 + 0.5 * hash01(k, 1)) * c.zr_pz2_holo_every_m
		if x < w.x or x > w.y:
			continue
		var hw: float = lerpf(c.zr_pz2_holo_w_m.x, c.zr_pz2_holo_w_m.y, hash01(k, 2))
		var y: float = lerpf(c.zr_pz2_holo_y_m.x, c.zr_pz2_holo_y_m.y, hash01(k, 3))
		if clear_of_rooms(rooms, x - hw * 0.5, hw, y, hw * 0.55):
			out.append({"x": x, "y": y, "z": c.zr_pz2_holo_z_m, "w": hw, "ci": int(hash01(k, 4) * 97.0), "i": k})
	return out


## PZ2L5 (designer "3A"): the hovering flying cars of window `w` over `rooms`: [{x (centre), y, z, len, yaw (0: nose to +x, 180)}],
## at most zr_pz2_car_max, one per even share of the window, in the nearest gap (1 m steps within the share) clear of every
## above-grade room (the car's box, its length, a metre either side). Pure.
static func car_slots(c: CityConfig, w: Vector2, rooms: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var n: int = maxi(c.zr_pz2_car_max, 0)
	if n == 0 or w.y <= w.x:
		return out
	var share: float = (w.y - w.x) / float(n)
	var len_m: float = c.zr_pz2_car_len_m
	for j in n:
		var mid: float = w.x + share * (float(j) + 0.25 + 0.5 * hash01(j, 11))
		var found: bool = false
		var step: float = 0.0
		while step <= share * 0.5 and not found:
			for sgn: float in [1.0, -1.0]:
				var x: float = mid + sgn * step
				if x - len_m * 0.5 >= w.x and x + len_m * 0.5 <= w.y \
						and clear_of_rooms(rooms, x - len_m * 0.5, len_m, c.zr_pz2_car_y_m - 1.2, 2.4, 1.0):
					out.append({"x": x, "y": c.zr_pz2_car_y_m, "z": c.zr_pz2_car_z_m, "len": len_m, "yaw": 0.0 if hash01(j, 12) < 0.5 else 180.0})
					found = true
					break
			step += 1.0
	return out


## PZ2L4 (note 8; designer: "if we have no underground and in areas not near an underground, we should not be revealing the
## underground"): the x span (m) the section under the street opens over: the underground rooms (up false) of `rooms` grown
## by zr_pz2_under_near_m each side. Vector2(INF, -INF) (x > y) when there is none. Pure.
static func under_span_of(c: CityConfig, rooms: Array) -> Vector2:
	var lo: float = INF
	var hi: float = -INF
	for r: Dictionary in rooms:
		if not bool(r.get("up", false)):
			lo = minf(lo, float(r["x0"]))
			hi = maxf(hi, float(r["x1"]))
	if lo == INF:
		return Vector2(INF, -INF)
	return Vector2(lo - c.zr_pz2_under_near_m, hi + c.zr_pz2_under_near_m)


## PZ2L4 (note 8): the builds of the under layer for slice `sl` and the open span `span` (under_span_of): the section with its
## rooms, shafts, sewer and galleries over `span` only; to each side of it (or over the whole slice when `span` is empty) the
## closed ground: the strata without a cut or dressing, so the street stands on ground and the section never opens there.
## [[layer, slice]] in x order. Pure.
static func under_jobs(_c: CityConfig, sl: Dictionary, span: Vector2) -> Array:
	var x0: float = float(sl.get("x0", 0.0))
	var x1: float = float(sl.get("x1", 0.0))
	var plain: Dictionary = sl.duplicate()
	plain["rooms"] = []
	for k: String in ["shafts", "shaft", "sewer", "sewers", "gallery", "galleries", "under_dress"]:
		plain.erase(k)
	var out: Array = []
	if span.x > span.y:
		out.append(["under", plain])
		return out
	if span.x > x0:
		var l: Dictionary = plain.duplicate()
		l["x0"] = x0
		l["x1"] = minf(span.x, x1)
		out.append(["under", l])
	var m: Dictionary = sl.duplicate()
	m["x0"] = maxf(span.x, x0)
	m["x1"] = minf(span.y, x1)
	out.append(["under", m])
	if span.y < x1:
		var r: Dictionary = plain.duplicate()
		r["x0"] = maxf(span.y, x0)
		r["x1"] = x1
		out.append(["under", r])
	return out


## PZ2L4 (note 4; designer: "the non-netrun room nodes scenery ... need to be darkened when we reveal the netrun room nodes"):
## the dim's face plane (lot_face: world unit normal xyz out of the facade, offset w, BU) of kit layer `ly`: a surface on the
## street side of it dims (facades, windows, the street and its props, the section's face), a room's interior behind it keeps
## its light. The facade's plane for "rooms" and "street", the section's (cut_z) for "under". Pure.
static func face_of(c: CityConfig, f: NetrunLotFrame, p_def: NetrunKit3dDef, ly: String) -> Vector4:
	if f == null:
		return Vector4(0.0, 0.0, 1.0, 1.0e9)
	var o: Vector3 = f.to_world(Vector3.ZERO)
	var nrm: Vector3 = (f.to_world(Vector3(0.0, 0.0, 1.0)) - o).normalized()
	var z0: float = -c.zr_pz2_face_eps_m
	if ly == "under":
		z0 += float(p_def.dims.get("cut_z", 10.0)) if p_def != null else 0.0
	var pt: Vector3 = f.to_world(Vector3(0.0, 0.0, z0))
	return Vector4(nrm.x, nrm.y, nrm.z, pt.dot(nrm))


## PZ2L: sets `d` (kit_dim) on every material under `n` whose shader has lot_dim (the kit's surfaces and merged panes).
## Returns how many.
static func _set_kit_dim(n: Node, d: Vector4, face: Vector4 = Vector4(0.0, 0.0, 1.0, 1.0e9)) -> int:
	var out: int = 0
	var st: Array[Node] = [n]
	var seen: Dictionary = {}
	while not st.is_empty():
		var c: Node = st.pop_back()
		st.append_array(c.get_children())
		if not (c is GeometryInstance3D):
			continue
		var mats: Array[Material] = [(c as GeometryInstance3D).material_override]
		if c is MeshInstance3D and (c as MeshInstance3D).mesh != null:
			for i in (c as MeshInstance3D).mesh.get_surface_count():
				mats.append((c as MeshInstance3D).get_active_material(i))
		for m: Material in mats:
			if m is ShaderMaterial and not seen.has(m) and (m as ShaderMaterial).shader != null:
				seen[m] = true
				if (m as ShaderMaterial).shader.code.contains("uniform vec4 lot_dim"):
					(m as ShaderMaterial).set_shader_parameter(&"lot_dim", d)
					(m as ShaderMaterial).set_shader_parameter(&"lot_face", face)
					out += 1
	return out


## PZ2C: the city pieces between the lot camera and the run that the near plane does not take, hidden under the lot (`on`
## false) or given back (`on` true, their own visibility): the street dress (CityZoomDress: its storefront band and fascia
## signs on the replaced facades stood in front of the kit), the wet road (CityZoomRoad: deck and reflection), and every
## chunk's ground and lane mesh over the street in front of the window (a sloped street's terrain and a highway ramp stood
## across the focus framing as a slab; the kit draws its own street and section). Chunks rebuilt meanwhile are rescanned.
## PZ2L3: and the sea (CityWater): its night plane drew black through a gap between the towers (seed 7's overview showed a black block
## where the camera looks past the last tower to the sea), and the lot's street is not on the shore; the background shows instead.
func _dress_visible(on: bool) -> void:
	if city == null or not is_instance_valid(city):
		return
	if on:
		for n: Variant in _dress.keys():
			if is_instance_valid(n):
				(n as Node3D).visible = bool(_dress[n])
		_dress.clear()
		return
	if _dress.is_empty():
		var st: Array[Node] = [city]
		while not st.is_empty():
			var n: Node = st.pop_back()
			if n is CityZoomDress or n is CityZoomRoad or n is CityWater:
				_dress[n] = (n as Node3D).visible
			st.append_array(n.get_children())
	var box: AABB = _street_box()
	for g: Node3D in city.id_ground_nodes():
		if _dress.has(g) or not (g is MeshInstance3D):
			continue
		var mi := g as MeshInstance3D
		if mi.mesh != null and (mi.global_transform * mi.get_aabb()).intersects(box):
			_dress[g] = mi.visible
	for n: Variant in _dress.keys():
		if is_instance_valid(n):
			(n as Node3D).visible = false
		else:
			_dress.erase(n)


## PZ2C: the street in front of the window (world BU): the window grown by zr_pz2_fg_pad_m along the street, from the facade
## out to the near plane's clearance (zr_pz2_near_m), any height.
func _street_box() -> AABB:
	var box := AABB(frame.to_world(Vector3(win.x - cfg.zr_pz2_fg_pad_m, -1000.0, 0.0)), Vector3.ZERO)
	for p: Vector3 in [Vector3(win.y + cfg.zr_pz2_fg_pad_m, 1000.0, 0.0), Vector3(win.x - cfg.zr_pz2_fg_pad_m, 0.0, cfg.zr_pz2_near_m),
			Vector3(win.y + cfg.zr_pz2_fg_pad_m, 0.0, cfg.zr_pz2_near_m)]:
		box = box.expand(frame.to_world(p))
	return box


func _post_node() -> Node3D:
	if city == null or not is_instance_valid(city) or city.camera == null:
		return null
	return city.camera.get_node_or_null("Post") as Node3D


## The band-eased environment profile: the city's look at 0, the diorama's street layer's at 1 (exposure, glow, SSAO,
## ambient, saturation, contrast; the tone mapper switches at the half).
func look(w: float) -> void:
	var env: Environment = city.environment() if city != null else null
	if env == null or _env0.is_empty():
		return
	var lv := func(k: String, fb: Variant) -> Variant: return (def3d.layers.get("street", {}) as Dictionary).get(k, fb)
	env.tonemap_mode = (def3d.tonemap if w >= 0.5 else int(_env0["tonemap_mode"])) as Environment.ToneMapper
	env.tonemap_exposure = lerpf(float(_env0["tonemap_exposure"]), float(lv.call("exposure", def3d.exposure)), w)
	env.glow_enabled = w > 0.001 or bool(_env0["glow_enabled"])
	env.glow_intensity = lerpf(0.0 if not bool(_env0["glow_enabled"]) else float(_env0["glow_intensity"]), float(lv.call("glow_intensity", def3d.glow_intensity)), w)
	env.glow_bloom = lerpf(float(_env0["glow_bloom"]), float(lv.call("glow_bloom", def3d.glow_bloom)), w)
	env.glow_hdr_threshold = lerpf(float(_env0["glow_hdr_threshold"]), float(lv.call("glow_threshold", def3d.glow_threshold)), w)
	env.ssao_enabled = w > 0.001 or bool(_env0["ssao_enabled"])
	env.ssao_intensity = lerpf(0.0 if not bool(_env0["ssao_enabled"]) else float(_env0["ssao_intensity"]), float(lv.call("ssao", def3d.ssao_intensity)), w)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR if w > 0.001 else int(_env0["ambient_light_source"]) as Environment.AmbientSource
	env.ambient_light_color = lv.call("ambient_color", def3d.ambient_color)
	env.ambient_light_energy = lerpf(0.0, float(lv.call("ambient_energy", def3d.ambient_energy)), w)
	env.adjustment_enabled = w > 0.001 or bool(_env0["adjustment_enabled"])
	env.adjustment_saturation = lerpf(1.0, float(lv.call("sat", def3d.adjust_sat)), w)
	env.adjustment_contrast = lerpf(1.0, float(lv.call("contrast", def3d.adjust_contrast)), w)


## The parked camera (the diorama's framing): square on to the frontage at the near-elevation pitch zr_pz2_pitch_deg, a long
## lens (zr_pz2_fov_deg), framing the window's rooms above grade (`rooms`: the slice's rooms, stage m) with the plate's margin, aimed
## zr_pz2_aim_m (out from the facade, over grade). `viewport`: px. Pure.
## PZ2B: every room in the window counts across (a column whose rooms all lie under grade still frames), the rooms above
## grade up and down; `frame_k`: the frame's width share (NAN: zr_pz2_frame_k).
## PZ2L: `top_share` >= 0: that share of the frame's height over the top room (the rooms band high in the frame, the street
## and section under it, as the plate), the frame wide enough for the band and its foot pad; NAN / < 0: the PZ2C stack.
## PZ2E: `min_w_m`: the frame's least width (m).
static func parked_cam(c: CityConfig, f: NetrunLotFrame, rooms: Array, x_win: Vector2, viewport: Vector2, frame_k: float = NAN,
		top_share: float = NAN, min_w_m: float = 0.0) -> CityIsoCamera:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	var band_all: bool = not is_nan(top_share) and top_share >= 0.0
	for r: Dictionary in rooms:
		var inside: bool = float(r["x1"]) >= x_win.x and float(r["x0"]) <= x_win.y
		if inside:
			lo.x = minf(lo.x, float(r["x0"]))
			hi.x = maxf(hi.x, float(r["x1"]))
		# PZ2C: every room up and down (the near plane, zr_pz2_near_m, cuts the ground away in front of the under section).
		# PZ2L2: with a top share, the whole street's rows band (the neighbouring layers' rooms are in frame too, and the
		# band holds still as the focus moves along)
		if inside or band_all:
			lo.y = minf(lo.y, float(r["y0"]))
			hi.y = maxf(hi.y, float(r["y1"]))
	if lo.x == INF:
		lo.x = x_win.x
		hi.x = x_win.y
	if lo.y == INF:
		lo.y = 0.0
		hi.y = c.zr_pz2_room_m.y
	var aspect: float = viewport.x / maxf(viewport.y, 1.0)
	var w_m: float = maxf(hi.x - lo.x, (hi.y - lo.y) * aspect) * (c.zr_pz2_frame_k if is_nan(frame_k) else frame_k)
	var top: float = -1.0 if is_nan(top_share) else minf(top_share, 0.9)
	if top >= 0.0:
		w_m = maxf(w_m, (hi.y - lo.y + c.zr_pz2_floor_pad_m) / (1.0 - top) * aspect)
	w_m = maxf(w_m, min_w_m)
	var cam := CityIsoCamera.new()
	cam.viewport = viewport
	cam.yaw_deg = rad_to_deg(atan2(-f.look.y, f.look.x))
	cam.pitch_deg = c.zr_pz2_pitch_deg + c.zr_cy9_tilt_deg  # CY9: the parked pose tipped down (the ZoomRoad plane from above)
	cam.fov_deg = c.zr_pz2_fov_deg
	cam.shift_y = 0.0
	cam.near_bu = c.zr_near
	cam.ortho = w_m / f.mpb
	# PZ2C: the frame stands on the deepest room (its floor zr_pz2_floor_pad_m over the frame's foot: the section under it,
	# the street, the rooms, then the city's towers above, as the plate stacks them), the top room always in frame
	var h_m: float = w_m / maxf(aspect, 0.01)
	var cy: float = maxf(lo.y - c.zr_pz2_floor_pad_m + h_m * 0.5, hi.y - h_m * 0.5 + (h_m - (hi.y - lo.y)) * FRAME_TOP_SHARE)
	if top >= 0.0:  # PZ2L: the top room `top` of the height under the frame's top (the foot pad held by the width above)
		cy = hi.y + h_m * top - h_m * 0.5
		# PZ2L2: the frame's foot never past the section's (zr_pz2_under_pad_m under the deepest room, less the foot pad):
		# no void under the street in a wide overview; the band moves down instead
		cy = maxf(cy, lo.y - (c.zr_pz2_under_pad_m - c.zr_pz2_floor_pad_m) + h_m * 0.5)
	cam.target = f.to_world(Vector3((lo.x + hi.x) * 0.5, cy, c.zr_pz2_aim_m))
	cam.near_bu = near_of(c, f, cam)
	return cam


## PZ2C (STANDING_RULES: hide every obstacle between camera and subject): the near plane (BU) of lot camera `cam`, aimed
## zr_pz2_aim_m out from the facade: zr_pz2_near_m out from the facade at the aim's height (everything nearer the eye is cut:
## the near-side towers, roads, hills and the ground in front of the section's face). At least the city's zr_near. Pure.
static func near_of(c: CityConfig, f: NetrunLotFrame, cam: CityIsoCamera) -> float:
	var d: float = cam.eye_distance() - ((c.zr_cy10_near_m if c.zr_cy10_road_show else c.zr_pz2_near_m) - c.zr_pz2_aim_m) * cos(deg_to_rad(cam.pitch_deg)) / f.mpb
	return maxf(d, c.zr_near)


# ---------------------------------------------------------------- PZ2B: the overview and focus framings


## PZ2B: the stage x span (m) of each column lot (`columns`: run lot indices, first layer first) on frame `f`. Pure.
static func column_spans(f: NetrunLotFrame, columns: Array) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for i: Variant in columns:
		out.append(f.lots_x(int(i), int(i)))
	return out


## PZ2B: the x span (m) covering spans `a` .. `b` (clamped). Pure.
static func hull(sp: Array[Vector2], a: int, b: int) -> Vector2:
	if sp.is_empty():
		return Vector2.ZERO
	var lo: float = INF
	var hi: float = -INF
	for j in range(clampi(mini(a, b), 0, sp.size() - 1), clampi(maxi(a, b), 0, sp.size() - 1) + 1):
		lo = minf(lo, sp[j].x)
		hi = maxf(hi, sp[j].y)
	return Vector2(lo, hi)


## PZ2B (designer 2026-11-28: "an initial full netrun camera look"): the arrival framing, every column of the netrun in
## frame (the parked camera's diorama pose over the hull of the columns: every room in it across, the rooms above grade
## up and down). Pure.
static func overview_cam(c: CityConfig, f: NetrunLotFrame, rooms: Array, sp: Array[Vector2], viewport: Vector2) -> CityIsoCamera:
	return parked_cam(c, f, rooms, hull(sp, 0, sp.size() - 1), viewport, c.zr_pz2_frame_k, c.zr_pz2_top_share.x)


## PZ2B (designer: "then a focus in on the current and next set of nodes as a closer zoom camera framing"): the columns in
## focus for current layer `cur` (-1 before the first step: the first columns): `cur` and the next, zr_pz2_focus_cols
## columns, held inside the street (the last focus ends on the last column). [first, last] column. Pure.
static func focus_cols(c: CityConfig, n: int, cur: int) -> Vector2i:
	var w: int = clampi(c.zr_pz2_focus_cols, 1, maxi(n, 1))
	var a: int = clampi(cur, 0, maxi(n - w, 0))
	return Vector2i(a, mini(a + w - 1, n - 1))


## PZ2B: the focus framing on columns focus_cols(cur): the parked pose over them, closer (zr_pz2_focus_k of the frame). Pure.
static func focus_cam(c: CityConfig, f: NetrunLotFrame, rooms: Array, sp: Array[Vector2], cur: int, viewport: Vector2) -> CityIsoCamera:
	var fc: Vector2i = focus_cols(c, sp.size(), cur)
	var cam: CityIsoCamera = parked_cam(c, f, rooms, hull(sp, fc.x, fc.y), viewport, c.zr_pz2_focus_k, c.zr_pz2_top_share.y, (c.zr_pz2_focus_fit_min_m if c.zr_pz2_focus_left >= 0.0 else c.zr_pz2_focus_min_m))
	if c.zr_pz2_focus_left < 0.0 or sp.is_empty():
		return cam
	# PZ2L4 (note 2; designer: "centering the current isn't the goal, but left side of the screen is the focus ... I don't want
	# a ton of wasted space"): the current layer's column at the frame's left, the next rooms filling the rest (the last steps
	# keep the anchor: the city runs on to the right); the focus columns always stay in frame.
	var w: float = cam.ortho * f.mpb
	var st: Vector3 = f.to_stage(cam.target)
	var cur_c: int = clampi(cur, 0, sp.size() - 1)
	var xc: float = hull(sp, cur_c, cur_c).x + w * (0.5 - c.zr_pz2_focus_left)
	var h: Vector2 = hull(sp, fc.x, fc.y)
	if h.y - h.x <= w:
		xc = clampf(xc, h.y - w * 0.5, h.x + w * 0.5)
	st.x = xc
	cam.target = f.to_world(st)
	return cam


## PZ2L4: the stage x span (m) the focus framing of layer `cur` shows (focus_cam's frame), for the kit window that builds it. Pure.
static func focus_x_range(c: CityConfig, f: NetrunLotFrame, rooms: Array, sp: Array[Vector2], cur: int, viewport: Vector2) -> Vector2:
	var cam: CityIsoCamera = focus_cam(c, f, rooms, sp, cur, viewport)
	var w: float = cam.ortho * f.mpb
	var x: float = f.to_stage(cam.target).x
	return Vector2(x - w * 0.5, x + w * 0.5)


## PZ2E: the kit's focus window (stage m) over columns `fc` (focus_cols) of spans `sp`: their hull, grown about its centre
## to at least zr_pz2_focus_min_m wide (the focus frame's least width: what the camera sees is built). Pure.
static func focus_win(c: CityConfig, sp: Array[Vector2], fc: Vector2i) -> Vector2:
	var h: Vector2 = hull(sp, fc.x, fc.y)
	var grow: float = maxf(c.zr_pz2_focus_min_m - (h.y - h.x), 0.0) * 0.5
	return Vector2(h.x - grow, h.y + grow)


## PZ2B: the camera `k` (0..1, eased by the glide's motion entry) of the way from `a` to `b`: aim, frame width, lens and
## angles blended (the yaw the short way round). Pure.
static func blend(a: CityIsoCamera, b: CityIsoCamera, k: float) -> CityIsoCamera:
	var e: UiMotionEntryData = Motion.entry(GLIDE_MOTION)
	var t: float = clampf(k, 0.0, 1.0)
	if e != null and t > 0.0 and t < 1.0:
		t = float(Tween.interpolate_value(0.0, 1.0, t, 1.0, e.trans as Tween.TransitionType, e.ease as Tween.EaseType))
	var out: CityIsoCamera = b.copy()
	out.target = a.target.lerp(b.target, t)
	out.ortho = lerpf(a.ortho, b.ortho, t)
	out.fov_deg = lerpf(a.fov_deg, b.fov_deg, t)
	out.pitch_deg = lerpf(a.pitch_deg, b.pitch_deg, t)
	out.yaw_deg = a.yaw_deg + wrapf(b.yaw_deg - a.yaw_deg, -180.0, 180.0) * t
	if a.near_bu > 0.0 and b.near_bu > 0.0:  # PZ2C: the cut stays at the facade's distance all through the glide
		var clear: float = lerpf(a.eye_distance() - a.near_bu, b.eye_distance() - b.near_bu, t)
		out.near_bu = maxf(out.eye_distance() - clear, 1.0)
	return out


## PZ2B: eases the city's camera to `to` (MotionSkip lands it); `now` or no motion: `to` at once, seated by the caller.
func glide(to: CityIsoCamera, now: bool = false) -> void:
	if to == null:
		return
	var from: CityIsoCamera = cam_now() if cam_to != null else (city.iso.copy() if city != null and city.iso != null else to)
	cam_from = from
	cam_to = to
	glide_k = -1.0 if now or Motion.seconds(GLIDE_MOTION) <= 0.0 else 0.0
	MotionSkip.register_passive(self)
	if city != null and glide_k >= 0.0:  # `now`: the caller seats the camera (the jack-in dive ends on it)
		city.set_iso(cam_now())


## PZ2B: the camera now (the glide's blend, its end once landed); null before the first glide.
func cam_now() -> CityIsoCamera:
	if cam_to == null:
		return null
	return blend(cam_from, cam_to, glide_k) if glide_k >= 0.0 and cam_from != null else cam_to


## MotionSkip: the glide runs.
func motion_running() -> bool:
	return glide_k >= 0.0


## MotionSkip: the glide lands (the focus framing at once).
func complete_motion() -> void:
	glide_k = -1.0
	if city != null and cam_to != null:
		city.set_iso(cam_to)


## PZ2B (STANDING_RULES: hide every obstacle between camera and subject): the prisms of `prisms` (CityModel.prisms) standing
## between the parked camera and the facade: their centre more than zr_pz2_fg_m in front of the facade (stage z) and within
## the window `x_win` grown by zr_pz2_fg_pad_m along the street. Index -> true. Pure.
static func foreground(c: CityConfig, f: NetrunLotFrame, prisms: Array, x_win: Vector2) -> Dictionary:
	var out: Dictionary = {}
	for n in prisms.size():
		var ce: Vector2 = (prisms[n] as Dictionary).get("centre", Vector2.INF)
		if ce == Vector2.INF:
			continue
		var p: Vector3 = f.to_stage(Vector3(ce.x, f.origin.y, ce.y))
		if p.x < x_win.x - c.zr_pz2_fg_pad_m or p.x > x_win.y + c.zr_pz2_fg_pad_m:
			continue
		# PZ2C: any corner of its footprint that far in front (a tower set back from the facade line with a wing toward the
		# street stood across the focus framing, a slab over the kit)
		var zmax: float = p.z
		for q: Vector2 in (prisms[n] as Dictionary).get("poly", PackedVector2Array()):
			zmax = maxf(zmax, f.to_stage(Vector3(q.x, f.origin.y, q.y)).z)
		if zmax > c.zr_pz2_fg_m:
			out[n] = true
	return out
