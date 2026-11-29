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
var _content: Node3D = null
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
	spans = column_spans(frame, columns)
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
func set_window(cols: Vector2i, mode: String) -> void:
	if cols == built_cols and mode == built_mode and _content != null:
		return
	var t0: int = Time.get_ticks_usec()
	built_cols = cols
	built_mode = mode
	if cols.x < 0 or spans.is_empty():
		win = frame.lots_x(0, maxi(cfg.zr_pz2_lots, 1) - 1)
	else:
		win = hull(spans, cols.x, cols.y)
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
	if mode == "over":
		for k: String in cfg.zr_pz2_over_drop:
			sl.erase(k)
		def3d.rain_n = 0
		def3d.dims["facade_plain"] = true
	def3d.slice = sl
	centre = frame.to_world(Vector3((win.x + win.y) * 0.5, 0.0, 0.0))
	var n0: int = parts
	parts = 0
	for ly: String in layers:
		var t1: int = Time.get_ticks_usec()
		var dio := NetrunDiorama.new()
		dio.name = "Lot_" + ly
		dio.build(def3d, ly)  # built out of the tree: its environment, camera and key never enter the city's world
		for c: Node in dio.get_children():
			if c is WorldEnvironment or c is Camera3D or c is DirectionalLight3D or (c is MeshInstance3D and c.name == "Ink3D"):
				dio.remove_child(c)
				c.free()
		if cfg.zr_pz2_merge:
			var m0: int = merge_static(dio)
			if trace:
				build_log.append("merge %s %s: %d parts into meshes" % [mode, ly, m0])
		_content.add_child(dio)
		var p0: int = parts
		_layer_all(dio)
		if trace:
			build_log.append("layer %s %s cols %s: %d parts, %d ms" % [mode, ly, str(cols), parts - p0, (Time.get_ticks_usec() - t1) / 1000])
	def3d.rain_n = rain0
	def3d.dims["facade_plain"] = plain0
	add_child(_content)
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


## PZ2D (perf): the static parts of every facade under `dio` (built, not in the tree) merged: one mesh per (material,
## shadow) of the plain parts (box and quad meshes on a shader without instance uniforms, no script, no children), and
## every window pane (NetrunModuleKit.WINDOW) into one mesh on n3d_window_merged with its instance uniforms per vertex.
## The originals are freed. Returns how many parts went into the merged meshes.
static func merge_static(dio: Node3D) -> int:
	var groups: Dictionary = {}  # key -> [SurfaceTool, material, shadow]
	var keys: Array[String] = []
	var panes: SurfaceTool = null
	var pane_src: ShaderMaterial = null
	var pane_n: int = 0
	var gone: Array[Node] = []
	var st: Array = []
	for c: Node in dio.get_children():
		if c is Node3D and String(c.name).begins_with("Facade_"):
			st.append([c, (c as Node3D).transform])
	while not st.is_empty():
		var e: Array = st.pop_back()
		var n: Node3D = e[0]
		var xf: Transform3D = e[1]
		for ch: Node in n.get_children():
			if not (ch is Node3D):
				continue
			var cx: Transform3D = xf * (ch as Node3D).transform
			if not (ch is MeshInstance3D) or ch.get_child_count() > 0 or ch.get_script() != null or not (ch as Node3D).visible:
				if not (ch is MeshInstance3D):
					st.append([ch, cx])
				continue
			var mi := ch as MeshInstance3D
			var mat := mi.material_override as ShaderMaterial
			if mat == null or mat.shader == null or not (mi.mesh is PrimitiveMesh):
				continue
			if mat.shader == NetrunModuleKit.WINDOW:
				if panes == null:
					panes = SurfaceTool.new()
					panes.begin(Mesh.PRIMITIVE_TRIANGLES)
					panes.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)
					pane_src = mat
				var lc: Variant = mi.get_instance_shader_parameter(&"light_col")
				var lv: Vector3 = lc if lc is Vector3 else Vector3(1.0, 0.7, 0.4)
				var lit: Variant = mi.get_instance_shader_parameter(&"lit")
				var cur: Variant = mi.get_instance_shader_parameter(&"curtain")
				var vs: Variant = mi.get_instance_shader_parameter(&"vseed")
				var arr: Array = (mi.mesh as PrimitiveMesh).get_mesh_arrays()
				var vv: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				var nn: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
				var uu: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
				var ii: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
				var base: int = pane_n
				for j in vv.size():
					panes.set_normal((cx.basis * nn[j]).normalized())
					panes.set_uv(uu[j])
					panes.set_uv2(Vector2(float(cur) if cur != null else 0.5, float(vs) if vs != null else 0.0))
					panes.set_custom(0, Color(lv.x, lv.y, lv.z, float(lit) if lit != null else 0.0))
					panes.add_vertex(cx * vv[j])
				for ix: int in ii:
					panes.add_index(base + ix)
				pane_n += vv.size()
				gone.append(mi)
				continue
			if mat.shader.code.contains("instance uniform"):
				continue
			var key: String = "%d/%d" % [mat.get_instance_id(), int(mi.cast_shadow)]
			if not groups.has(key):
				var sft := SurfaceTool.new()
				sft.begin(Mesh.PRIMITIVE_TRIANGLES)
				groups[key] = [sft, mat, mi.cast_shadow]
				keys.append(key)
			(groups[key][0] as SurfaceTool).append_from(mi.mesh, 0, cx)
			gone.append(mi)
	for key: String in keys:
		var g: Array = groups[key]
		var out := MeshInstance3D.new()
		out.name = "Merged"
		out.mesh = (g[0] as SurfaceTool).commit()
		out.material_override = g[1]
		out.cast_shadow = g[2]
		dio.add_child(out)
	if panes != null:
		var pm := ShaderMaterial.new()
		pm.shader = PANES_SHADER
		for u: String in ["emit_k", "glass", "refl", "refl_k", "dim_k"]:
			pm.set_shader_parameter(u, pane_src.get_shader_parameter(u))
		var po := MeshInstance3D.new()
		po.name = "MergedPanes"
		po.mesh = panes.commit()
		po.material_override = pm
		po.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		dio.add_child(po)
	for g2: Node in gone:
		g2.get_parent().remove_child(g2)
		g2.free()
	return gone.size()


## PZ2C: the rooms of every column (stage m; the slice's rooms over the whole run window), for the framings.
func rooms() -> Array:
	return rooms_all


## Every geometry under `n` on the kit's layer only, every light lighting only it, light ranges in the world's BU.
func _layer_all(n: Node) -> void:
	for c: Node in n.get_children():
		if c is GeometryInstance3D:
			(c as GeometryInstance3D).layers = 1 << (KIT_LAYER_BIT - 1)
			parts += 1
		if c is Light3D:
			(c as Light3D).light_cull_mask = 1 << (KIT_LAYER_BIT - 1)
			if c is OmniLight3D:
				(c as OmniLight3D).omni_range /= frame.mpb
			elif c is SpotLight3D:
				(c as SpotLight3D).spot_range /= frame.mpb
		_layer_all(c)


func _enter_tree() -> void:
	if city == null:
		return
	for n: int in _hidden:
		city.set_prism_hide(n, true)
	var sun: DirectionalLight3D = city.sun()
	if sun != null:
		_sun_mask0 = sun.light_cull_mask
		sun.light_cull_mask = _sun_mask0 & ~(1 << (KIT_LAYER_BIT - 1))
	var env: Environment = city.environment()
	if env != null:
		for k: String in ["tonemap_mode", "tonemap_exposure", "glow_enabled", "glow_intensity", "glow_bloom", "glow_hdr_threshold",
				"ssao_enabled", "ssao_intensity", "ambient_light_source", "ambient_light_color", "ambient_light_energy",
				"adjustment_enabled", "adjustment_saturation", "adjustment_contrast"]:
			_env0[k] = env.get(k)
	weight = -1.0
	_apply(0.0)


func _exit_tree() -> void:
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
		city.set_lot_band(w, _cap_y, dim_of(cfg, frame))
		_dress_visible(w < 0.5)
		# PZ2C (the diorama's grade, designer: "look and feel like the diorama today"): the city's screen post (its night grade,
		# haze, fog and rain wash the kit saturated blue; the plate has none of it) leaves past the band's half, as the tone mapper
		var post: Node3D = _post_node()
		if post != null:
			if _post_vis0 < 0:
				_post_vis0 = 1 if post.visible else 0
			post.visible = _post_vis0 == 1 and w < 0.5
	look(w)


## PZ2D (designer 2A: "small rooms are fine as long as each room has a marker that stays readable"): room rect `r` (px) in
## the overview grown to at least zr_pz2_marker_px (x `k`, the view's share of the 1920 reference), on its centre. Pure.
static func marker_rect(c: CityConfig, r: Rect2, k: float) -> Rect2:
	var sz := Vector2(maxf(r.size.x, c.zr_pz2_marker_px.x * k), maxf(r.size.y, c.zr_pz2_marker_px.y * k))
	return Rect2(r.get_center() - sz * 0.5, sz)


## PZ2D (designer 3A, light): the towers' dim under the lot for the building shader (darken, desaturate, ramp BU). Pure.
static func dim_of(c: CityConfig, f: NetrunLotFrame) -> Vector3:
	var mpb: float = f.mpb if f != null and f.mpb > 0.0 else 1.0
	return Vector3(clampf(c.zr_pz2_dim.x, 0.0, 1.0), clampf(c.zr_pz2_dim.y, 0.0, 1.0), maxf(c.zr_pz2_dim_ramp_m, 0.0) / mpb)


## PZ2C: the city pieces between the lot camera and the run that the near plane does not take, hidden under the lot (`on`
## false) or given back (`on` true, their own visibility): the street dress (CityZoomDress: its storefront band and fascia
## signs on the replaced facades stood in front of the kit), the wet road (CityZoomRoad: deck and reflection), and every
## chunk's ground and lane mesh over the street in front of the window (a sloped street's terrain and a highway ramp stood
## across the focus framing as a slab; the kit draws its own street and section). Chunks rebuilt meanwhile are rescanned.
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
			if n is CityZoomDress or n is CityZoomRoad:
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
static func parked_cam(c: CityConfig, f: NetrunLotFrame, rooms: Array, x_win: Vector2, viewport: Vector2, frame_k: float = NAN) -> CityIsoCamera:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for r: Dictionary in rooms:
		if float(r["x1"]) < x_win.x or float(r["x0"]) > x_win.y:
			continue
		lo.x = minf(lo.x, float(r["x0"]))
		hi.x = maxf(hi.x, float(r["x1"]))
		# PZ2C: every room up and down (the near plane, zr_pz2_near_m, cuts the ground away in front of the under section)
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
	var cam := CityIsoCamera.new()
	cam.viewport = viewport
	cam.yaw_deg = rad_to_deg(atan2(-f.look.y, f.look.x))
	cam.pitch_deg = c.zr_pz2_pitch_deg
	cam.fov_deg = c.zr_pz2_fov_deg
	cam.shift_y = 0.0
	cam.near_bu = c.zr_near
	cam.ortho = w_m / f.mpb
	# PZ2C: the frame stands on the deepest room (its floor zr_pz2_floor_pad_m over the frame's foot: the section under it,
	# the street, the rooms, then the city's towers above, as the plate stacks them), the top room always in frame
	var h_m: float = w_m / maxf(aspect, 0.01)
	var cy: float = maxf(lo.y - c.zr_pz2_floor_pad_m + h_m * 0.5, hi.y - h_m * 0.5 + (h_m - (hi.y - lo.y)) * FRAME_TOP_SHARE)
	cam.target = f.to_world(Vector3((lo.x + hi.x) * 0.5, cy, c.zr_pz2_aim_m))
	cam.near_bu = near_of(c, f, cam)
	return cam


## PZ2C (STANDING_RULES: hide every obstacle between camera and subject): the near plane (BU) of lot camera `cam`, aimed
## zr_pz2_aim_m out from the facade: zr_pz2_near_m out from the facade at the aim's height (everything nearer the eye is cut:
## the near-side towers, roads, hills and the ground in front of the section's face). At least the city's zr_near. Pure.
static func near_of(c: CityConfig, f: NetrunLotFrame, cam: CityIsoCamera) -> float:
	var d: float = cam.eye_distance() - (c.zr_pz2_near_m - c.zr_pz2_aim_m) * cos(deg_to_rad(cam.pitch_deg)) / f.mpb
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
	return parked_cam(c, f, rooms, hull(sp, 0, sp.size() - 1), viewport, c.zr_pz2_frame_k)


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
	return parked_cam(c, f, rooms, hull(sp, fc.x, fc.y), viewport, c.zr_pz2_focus_k)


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
