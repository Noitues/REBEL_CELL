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

## The kit's own render layer (one of the 20; the city's world is 1, ground 2, life 3).
const KIT_LAYER_BIT := 6
const LAYERS: Array[String] = ["street", "under", "rooms"]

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
var _hidden: Array[int] = []
var _cap_y: float = 0.0
var _env0: Dictionary = {}
var _sun_mask0: int = -1
var parts: int = 0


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
## the run's first zr_pz2_lots lots, its frontage prisms hidden under the lot's cap. Call once, then add to the city.
func build(p_city: CityView3D, lot: Dictionary, p_def: NetrunKit3dDef) -> void:
	city = p_city
	cfg = p_city.cfg if p_city != null else CityView3D.CONFIG
	frame = lot["frame"]
	def3d = p_def
	name = "NetrunLot"
	win = frame.lots_x(0, maxi(cfg.zr_pz2_lots, 1) - 1)
	var sl: Dictionary = NetrunLotSlice.window(lot["slice"], win.x, win.y)
	def3d.slice = sl
	transform = frame.xform()
	centre = frame.to_world(Vector3((win.x + win.y) * 0.5, 0.0, 0.0))
	for ly: String in LAYERS:
		var dio := NetrunDiorama.new()
		dio.name = "Lot_" + ly
		dio.build(def3d, ly)  # built out of the tree: its environment, camera and key never enter the city's world
		for c: Node in dio.get_children():
			if c is WorldEnvironment or c is Camera3D or c is DirectionalLight3D or (c is MeshInstance3D and c.name == "Ink3D"):
				dio.remove_child(c)
				c.free()
		add_child(dio)
	_layer_all(self)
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
	for n: int in lot["hide"]:
		var c2: Vector2 = city.model.prisms[n]["centre"] if city != null and city.model != null else Vector2.ZERO
		var xs: float = frame.to_stage(Vector3(c2.x, 0.0, c2.y)).x
		if xs >= win.x - cfg.lot_bu * frame.mpb * 0.5 and xs <= win.y + cfg.lot_bu * frame.mpb * 0.5:
			_hidden.append(n)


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
	var w: float = hold if hold >= 0.0 else band_weight(cfg, city.iso.eye().distance_to(centre))
	if absf(w - weight) > 0.0005:
		_apply(w)


## Sets the band weight `w`: the kit shows from the first step, the replaced prisms dissolve out (Bayer) below the cap, the
## city's environment eases toward the diorama's street look.
func _apply(w: float) -> void:
	weight = w
	visible = w > 0.001
	if city != null:
		city.set_lot_band(w, _cap_y)
	look(w)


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
static func parked_cam(c: CityConfig, f: NetrunLotFrame, rooms: Array, x_win: Vector2, viewport: Vector2) -> CityIsoCamera:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for r: Dictionary in rooms:
		# above grade only until S5 cuts the city's ground open in front of the under section (it lids it today)
		if float(r["x1"]) < x_win.x or float(r["x0"]) > x_win.y or not bool(r.get("up", true)):
			continue
		lo = Vector2(minf(lo.x, float(r["x0"])), minf(lo.y, float(r["y0"])))
		hi = Vector2(maxf(hi.x, float(r["x1"])), maxf(hi.y, float(r["y1"])))
	if lo.x == INF:
		lo = Vector2(x_win.x, -6.0)
		hi = Vector2(x_win.y, 20.0)
	var aspect: float = viewport.x / maxf(viewport.y, 1.0)
	var w_m: float = maxf(hi.x - lo.x, (hi.y - lo.y) * aspect) * c.zr_pz2_frame_k
	var cam := CityIsoCamera.new()
	cam.viewport = viewport
	cam.yaw_deg = rad_to_deg(atan2(-f.look.y, f.look.x))
	cam.pitch_deg = c.zr_pz2_pitch_deg
	cam.fov_deg = c.zr_pz2_fov_deg
	cam.shift_y = 0.0
	cam.near_bu = c.zr_near
	cam.ortho = w_m / f.mpb
	cam.target = f.to_world(Vector3((lo.x + hi.x) * 0.5, (lo.y + hi.y) * 0.5, c.zr_pz2_aim_m))
	return cam
