class_name CityView3D
extends SubViewport
## ART-5 5a: the one 3D city (bible §4.1 "one model, one camera", §6.1): the whole CityModel
## rendered by one orthographic Camera3D (CityIsoCamera), hosting the City Grid, raid,
## netrun and HQ-run views by zoom band (CityLod.band) with no scene change. A SubViewport
## (its own World3D) whose texture the 2D host draws (NeonCity in city-3D mode on the Grid).
##
## Built from 1D's spike scene: a WorldEnvironment with no ambient and no glow, one key
## light (`to_light`), the building families as MultiMeshes PER CHUNK (frustum culling) with
## LOD0/1/2 meshes swapped by camera ortho with hysteresis (CityLod.building_lod), ground and
## lane glow per chunk on render layers 1 and 2, the post quad (ink, see-through composite,
## spill, bloom, fog, haze, rain, grade), and a half-resolution ground-only pass (layer 2)
## that the post shows under see-through buildings (1D's band lod 1.50-1.595 from config).
## The network ground decal (CityNetworkData) draws on layer 2 with an x-ray pass.
##
## SEAMS for the other city agents (DECISIONS "Art direction — ART-5 5a city model"):
## - Scene layers: `layer(name)` returns the Node3D of a named layer (LAYERS: ground,
##   network, buildings, landmarks, props, traffic, sky, heat, fx); `add_to_layer(name,
##   node, ground_pass)` parents a node there (ground_pass: also drawn in the ground-only
##   pass, so it shows under see-through buildings). `camera_changed(iso)` /
##   `band_changed(band)` / `building_lod_changed(lod)` tell layers the zoom;
##   `ambient_scale` (0 paused or frozen, 1 live) with `ambient_changed` drives every
##   ambient layer (map covered, window unfocused, reduce effects / reduce motion).
##   `landmark_slot(corp)` / `hide_stand_in(corp)` place a landmark on its HQ lot.
## - Picking (pure, by this viewport's pixels): `pick(p)` -> {"prism", "building", "cell",
##   "lot", "terr", "world"}, `lot_at(p)`, `project(world)`, `unproject(p, height)`,
##   `top_at(lot)`, `lot_world(lot, height)`.
## A view: it never changes game state.

signal camera_changed(cam: CityIsoCamera)
signal band_changed(band: int)
signal building_lod_changed(lod: int)
signal ambient_changed(scale: float)
## ART-5 5e: the host's pause (host_paused: the map covered or the window unfocused)
## changed. Reduce effects / reduce motion are not a pause (the ambient layers keep their
## own rules), so a layer that follows the host's pause listens to this, not ambient_changed.
signal host_pause_changed(paused: bool)
## The model is built and its chunks are placed (layers can read `model`).
signal model_ready

const GLOW_LINE := preload("res://shaders/city/city_glow_line.gdshader")
const CONFIG := preload("res://content/config/city_config.tres")
const SOLACE_PARK_SHADER := preload("res://shaders/city/city_solace_park.gdshader")
## Render layers (bit numbers): 1 the world, 2 the ground-only pass under see-through.
const WORLD_LAYER := 1
const GROUND_LAYER := 2
## The scene layers, bottom to top (bible §4.2 order where it applies).
const LAYERS: Array[StringName] = [&"ground", &"network", &"buildings", &"landmarks", &"props", &"traffic", &"sky",
	&"heat", &"fx"]
## Chunks given nodes per frame while the city fills in (nearest the camera first).
const CHUNKS_PER_FRAME := 6
## The ground beyond the city rect (BU, a plane under it all).
const OUTER_GROUND_BU := 8000.0
## Margin (BU) the network decal's quad keeps round the network.
const NET_MARGIN_BU := 60.0

var cfg: CityConfig = CONFIG
## The city seed (NeonCity.city_seed; NA-12: the running campaign's city, CityPlan.current_seed).
var city_seed: int = CityPlan.current_seed()
var model: CityModel = null
## Round 23 / 27: the raid city's corporation colours (CityCorpColor: bodies, window hues, neon outlines) are on; the street netrun's view turns them off.
var art_look: bool = true
var iso: CityIsoCamera = null
var camera: Camera3D
var quality: Dictionary = {}
var building_lod: int = -1
## PZ1c: when >= 0, the building LOD level held whatever the camera (the jack's dive draws the landed street's level all the way).
var building_lod_lock: int = -1
var band: int = -1
## 0 paused / frozen .. 1 live (every ambient layer follows it).
var ambient_scale: float = 1.0
## The host covers the map (a full panel over it): ambient layers pause, nothing renders.
var covered: bool = false:
	set(v):
		if v != covered:
			covered = v
			_sync_ambient()
			_sync_update()
var _render_step: int = 1
## LIFE1: the motion overlay's viewport and camera, and the layers its nodes had before it took them ({node: layers}).
var _life_vp: SubViewport = null
var _life_cam: Camera3D = null
var _life_saved: Dictionary = {}
var _life_matte: CityLifeMatte = null
## The frame the render step started on (RenderStep.FROZEN draws on it only).
var _render_start: int = 0
var network: CityNetworkData = null
## The view band the host holds whatever the zoom (-1: by zoom, CityLod.band). The City
## Grid holds Band.GRID: solid buildings and the city's full life at any player zoom (the
## raid and netrun views take theirs by zoom when they move onto the city).
var band_lock: int = -1:
	set(v):
		if v != band_lock:
			band_lock = v
			_sync_map_mode()
			_apply_facade()
			if iso != null and camera != null:
				set_iso(iso)
## S-MAPVIEW (designer ruling 2026-10-05): the city drawn as a map, greyed and its opacity
## lowered under the network and the map's marks; on while the host holds the raid or the
## netrun band (`map_band`), off everywhere else (the Grid, the title, the backdrops, combat).
var map_mode: bool = false
## ART-R1 4a (D5): the network decal draws the map's thin node ring and the map's link halo (no
## lime glow pools under claimed nodes) without the rest of map mode (the HQ's City Grid look).
var ring_halos: bool = false:
	set(v):
		if v != ring_halos:
			ring_halos = v
			_sync_map_mode()
var _veil_mi: MeshInstance3D = null

var _layers: Dictionary = {}
var _chunks: Dictionary = {}  # Vector2i -> {"families": {int: MultiMeshInstance3D}, "ground": MeshInstance3D}
var _pending: Array[Vector2i] = []
var _hidden_hq: Dictionary = {}
## World X/Z rects whose procedural buildings give way to a landmark's own (the art pass's
## glTF stands there instead: never two cities on one lot).
var _cleared: Array[Rect2] = []
## B2 (integration review D1): a street-level close-up's view cut: (centre: Vector2 world X/Z,
## top: float BU) -> true for a procedural building that would stand between a low perspective
## camera and its subject (BackdropCatalog.occludes); it is not built. Empty = no cut.
var _view_cut: Callable = Callable()
var _view_cut_key: String = ""
## ART-8 8w: the rect each landmark (corp) or staged compound ("compound_<corp>") cleared,
## so staging a compound can give a landmark's lot back.
var _cleared_by: Dictionary = {}
## The HQ compounds staged (corp -> Node3D; null where it only cleared its ground headless).
var compounds: Dictionary = {}
var _stand_in_was_hidden: Dictionary = {}
## Landmarks (not the staged corp's own) hidden because a staged compound covers them.
var _hidden_for_compound: Dictionary = {}
## The landmarks placed (corp -> Node3D), 5b's glTFs.
var landmarks: Dictionary = {}
var _inks: Array[Color] = []
var _building_mat: ShaderMaterial
var _ground_mat: ShaderMaterial
var _lane_mat: ShaderMaterial
var _outer_mat: ShaderMaterial
var _post: ShaderMaterial
var _ground_vp: SubViewport
var _ground_cam: Camera3D
var _sun: DirectionalLight3D
var _net_mi: MeshInstance3D
var _net_xray_mi: MeshInstance3D
var _net_mat: ShaderMaterial
var _net_xray_mat: ShaderMaterial
var _focused: bool = true
var _host_paused: bool = false

## Async model builds in flight, by config path and seed: {"task", "recs", "keys", "rects"}.
static var _jobs: Dictionary = {}

## PERF2: the lots this view dresses in full (a host sets it before the model lands: BView.detail_rect_of); outside it the
## buildings, ground, roads and lamps are drawn but no neon, kit signs or park / bare-lot / open-lot dressing. Empty: the city.
var detail_rect: Rect2i = Rect2i()


## PERF2: true when building cell `cell` lies in detail rect `r` (an empty rect: everywhere).
static func in_detail(r: Rect2i, cell: Rect2i) -> bool:
	return r.size == Vector2i.ZERO or r.intersects(cell)


## PERF2: the lots the dressing plans run over: the city rect, cut to detail rect `r` when it has one.
static func dress_rect(city: Rect2i, r: Rect2i) -> Rect2i:
	return city if r.size == Vector2i.ZERO else city.intersection(r)


## PERF2: `streets` (the model's street lots) inside detail rect `r` (all of them with an empty rect).
static func streets_in(streets: Array[Dictionary], r: Rect2i) -> Array[Dictionary]:
	if r.size == Vector2i.ZERO:
		return streets
	var out: Array[Dictionary] = []
	for st: Dictionary in streets:
		if r.has_point(st["lot"]):
			out.append(st)
	return out


static func _static_init() -> void:
	ExitJobs.add(finish_jobs)


## QUIT1: joins and releases every async model build still in `_jobs` (the group task of the layout recordings, the
## layout-rules task). Called when the game exits (RunManager._exit_tree, beside CityPrewarm.finish_all): a quit
## with a build running or a finished task never released crashed the engine at exit (exit 139 / 0xC0000005).
## The workers build plain arrays and never call the render server, so waiting is safe.
static func finish_jobs() -> void:
	for nt: int in _neon_tasks.keys():
		WorkerThreadPool.wait_for_task_completion(nt)  # PERF4: the neon plans and builds still on workers (exit crash 139)
	_neon_tasks.clear()
	CityA2Features.finish_jobs()
	for fk: String in _facade_jobs.keys():
		_join_facade(fk)
	for pk: String in _product_jobs.keys():
		_join_product(pk)
	for dt: int in _dress_live.keys():
		WorkerThreadPool.wait_for_task_completion(dt)
	_dress_live.clear()
	CityZoomDress.finish_orphans()
	for k: String in _jobs.keys():
		var job: Dictionary = _jobs[k]
		if job.has("assemble_task"):
			WorkerThreadPool.wait_for_task_completion(int(job["assemble_task"]))
		elif job.has("task"):
			WorkerThreadPool.wait_for_group_task_completion(int(job["task"]))
	_jobs.clear()


## True where a 3D city can be drawn (not the headless test runner).
static func can_render() -> bool:
	return headless_build or DisplayServer.get_name() != "headless"


## Tools only (tools/raid/export_city_geo.gd): build the views' cities headless (the dummy renderer draws nothing; the
## models, cameras and seams are the game's), so a headless tool reads the same city and raid state a capture shows.
static var headless_build: bool = false


func _init() -> void:
	own_world_3d = true
	transparent_bg = false
	handle_input_locally = false
	gui_disable_input = true
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	msaa_3d = Viewport.MSAA_DISABLED
	for n in LAYERS:
		var l := Node3D.new()
		l.name = String(n).capitalize().replace(" ", "")
		_layers[n] = l
		add_child(l)


func _ready() -> void:
	quality = CityLod.quality(cfg, Settings.city_quality)
	_build_scene()
	MotionSkip.register_passive(self)  # FIX-REDS M14: the Cell's reveal lands with any press that ends a motion
	Settings.changed.connect(_sync_ambient)
	_sync_ambient()
	if iso == null:
		set_iso(CityIsoCamera.make(cfg, Vector3.ZERO, cfg.grid_ortho, Vector2(size)))
	if model != null:
		_on_model(model)
	else:
		# NA-12: deferred, so a host that hands its model right after add_child (the B street view) starts no build of the
		# running campaign's city it never uses (an orphan worker job at exit).
		_start_model_unless_given.call_deferred()


func _start_model_unless_given() -> void:
	if model == null and is_inside_tree():
		_start_model()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_FOCUS_OUT:
			_focused = false
			_sync_ambient()
		NOTIFICATION_APPLICATION_FOCUS_IN:
			_focused = true
			_sync_ambient()


# --- Scene layer API --------------------------------------------------------------------------

## The Node3D of scene layer `layer_name` (one of LAYERS).
func layer(layer_name: StringName) -> Node3D:
	return _layers.get(layer_name)


## Critic r5 raid (quiet facades in the raid's plan step): sets city_building.gdshader's `quiet` on the buildings'
## shared material (1.0 = untouched; RaidLook.plan_quiet gives the value). A dedicated uniform: the day / night sync
## (set_night_share) re-sets window_gain / window_share / neon_gain each update, never `quiet`. A view call, no rule
## reads it.
func set_building_quiet(q: float) -> void:
	apply_quiet(_building_mat, q)
	# the signs, storefront bays, lamps and roof boards (city_neon / city_zoom_layer quads) are the pinpoint glitter too
	for n: Node in find_children("*", "GeometryInstance3D", true, false):
		var m := (n as GeometryInstance3D).material_override as ShaderMaterial
		if m != null and m.shader != null and QUIET_SHADERS.has(m.shader.resource_path):
			apply_quiet(m, q)


## A-186 facade rules (procgen slice 1; FacadeRules, shaders/city/facade_rules.gdshaderinc): -1 = CityConfig's switch for
## this view's role (`facade_role`), 0 = off, 1 = on (captures' before / after). A view switch, no rule reads it.
var facade_rules: int = -1:
	set(v):
		facade_rules = v
		_apply_facade()
## The host's facade role: &"street" (CityNetrunPlate sets it while the netrun street is shown), else by the band.
var facade_view: StringName = &"":
	set(v):
		facade_view = v
		_apply_facade()
var _facade_tex: ImageTexture = null
## PG4q: the per-prism building fields (`CityBFieldImage`) the building shader reads for party walls.
var _bf_tex: ImageTexture = null
## Packed facade specs per city (city seed and prism count): one CPU pass shared by every view of that city.
static var _facade_cache: Dictionary = {}


## The view's facade role: &"street", &"raid" or &"map".
func facade_role() -> StringName:
	if facade_view != &"":
		return facade_view
	return &"raid" if band_lock == CityLod.Band.RAID else &"map"


## Whether the rules path draws this view's facades (CityConfig fr_on and the role's switch, or `facade_rules`).
func facade_on() -> bool:
	if facade_rules >= 0:
		return facade_rules == 1
	if not cfg.fr_on:
		return false
	match facade_role():
		&"street":
			return cfg.fr_on_street
		&"raid":
			return cfg.fr_on_raid
	return cfg.fr_on_city_map


## The facade hour of this view (CityConfig.facade_hour of its role; designer 11-18: a fixed night hour, no cycle).
func facade_hour() -> float:
	return cfg.facade_hour(facade_role())


## The packed facade specs of the model's city (FacadeRules.specs + pack), built once per city and shared.
static func facade_image(p_cfg: CityConfig, m: CityModel) -> Image:
	var key: String = "%d|%d" % [m.city_seed, m.prisms.size()]
	if _facade_jobs.has(key):
		_join_facade(key)
	if not _facade_cache.has(key):
		_facade_cache[key] = FacadeRules.pack(FacadeRules.specs(p_cfg, m))
	return _facade_cache[key]


## PERF2: facade spec images building on a worker (key -> {"task", "out": [Image]}).
static var _facade_jobs: Dictionary = {}


# --- PERF3: products of a model alone, made once per city and shared by its views ----------------------------------------
## The map and the street each made these on the main thread when their city came in (and the street again on every jack-in):
## the lot terrain and roof height images (the post's), the per-prism building fields image and the Solace park's mesh arrays.
## prefetch_products starts them on workers when a campaign's model lands; product() joins one still running, else makes it.
const PRODUCTS: Array[StringName] = [&"terrain", &"bfield", &"solace_park"]
## Models whose products are kept (the newest; older ones dropped).
const PRODUCTS_KEEP := 2
## "<model key>|<name>" -> value; the model keys in arrival order; key -> {"task", "out": [value]}.
static var _products: Dictionary = {}
static var _product_models: Array[String] = []
static var _product_jobs: Dictionary = {}


static func _model_key(p_cfg: CityConfig, m: CityModel) -> String:
	return "%s|%d|%d" % [p_cfg.resource_path, m.city_seed, m.prisms.size()]


## Product `name` (PRODUCTS) of model `m`: terrain = [lot ground Image, lot roof height Image]; bfield = CityBFieldImage.of;
## solace_park = the park's mesh arrays ([] without a park).
static func product(p_cfg: CityConfig, m: CityModel, name: StringName) -> Variant:
	var key := _model_key(p_cfg, m) + "|" + String(name)
	if _product_jobs.has(key):
		_join_product(key)
	if not _products.has(key):
		_keep_product(p_cfg, m, key, _make_product(p_cfg, m, name, _product_input(m, name)))
	return _products[key]


## PERF3: starts every product of `m` not made yet on a worker (high priority: three short tasks; low priority queued them
## behind the ~1,700 chunk-geometry tasks and a jack-in waited ~4 s for them).
static func prefetch_products(p_cfg: CityConfig, m: CityModel) -> void:
	if m == null or not can_render():
		return
	for name in PRODUCTS:
		var key := _model_key(p_cfg, m) + "|" + String(name)
		if _products.has(key) or _product_jobs.has(key):
			continue
		var inp: Variant = _product_input(m, name)  # main-thread caches read here, never on the worker
		var out: Array = [null]
		var task := WorkerThreadPool.add_task(func() -> void: out[0] = _make_product(p_cfg, m, name, inp), true, "CityProduct")
		_product_jobs[key] = {"task": task, "out": out, "cfg": p_cfg, "model": m}


static func _join_product(key: String) -> void:
	var job: Dictionary = _product_jobs[key]
	WorkerThreadPool.wait_for_task_completion(int(job["task"]))
	_product_jobs.erase(key)
	_keep_product(job["cfg"], job["model"], key, (job["out"] as Array)[0])


static func _keep_product(p_cfg: CityConfig, m: CityModel, key: String, value: Variant) -> void:
	var mk := _model_key(p_cfg, m)
	_product_models.erase(mk)
	_product_models.append(mk)
	while _product_models.size() > PRODUCTS_KEEP:
		var old: String = _product_models.pop_front()
		for k: String in _products.keys():
			if k.begins_with(old + "|"):
				_products.erase(k)
	_products[key] = value


## What product `name` reads from a cache that is not thread-safe (read on the main thread before a worker starts).
static func _product_input(m: CityModel, name: StringName) -> Variant:
	if name == &"solace_park":
		return CitySolaceParkKit.data(m.city_seed)
	return null


## Makes product `name` of `m` (pure; a worker or the main thread).
static func _make_product(p_cfg: CityConfig, m: CityModel, name: StringName, inp: Variant) -> Variant:
	match name:
		&"terrain":
			return terrain_images(p_cfg, m)
		&"bfield":
			return CityBFieldImage.of(m) if m.fields != null else null
		&"solace_park":
			return CitySolaceParkKit.arrays(p_cfg, inp, m.terrain)
	return null


## The lot ground height image and the lot roof height image (the tallest prism over a lot, else its ground) of `m` over the
## city rect: the post's terrain and sky-visibility height fields.
static func terrain_images(p_cfg: CityConfig, m: CityModel) -> Array[Image]:
	var r: Rect2i = p_cfg.city_rect
	var img := Image.create(r.size.x, r.size.y, false, Image.FORMAT_RF)
	for y in r.size.y:
		for x in r.size.x:
			img.set_pixel(x, y, Color(m.ground_at(Vector2(float(r.position.x + x) + 0.5, float(r.position.y + y) + 0.5)), 0.0, 0.0))
	var himg := Image.create(r.size.x, r.size.y, false, Image.FORMAT_RF)
	for y in r.size.y:
		for x in r.size.x:
			himg.set_pixel(x, y, Color(img.get_pixel(x, y).r, 0.0, 0.0))
	for pr: Dictionary in m.prisms:
		var cell: Rect2i = pr["cell"]
		var top := CityShapeKit.field_height(p_cfg, pr)
		for yy in range(maxi(cell.position.y, r.position.y), mini(cell.end.y, r.end.y)):
			for xx in range(maxi(cell.position.x, r.position.x), mini(cell.end.x, r.end.x)):
				var c := himg.get_pixel(xx - r.position.x, yy - r.position.y)
				if top > c.r:
					himg.set_pixel(xx - r.position.x, yy - r.position.y, Color(top, 0.0, 0.0))
	return [img, himg]


## PERF2: starts model `m`'s facade spec image (FacadeRules: pure reads of the model) on a worker unless it is cached or building;
## facade_image joins it. BGame calls it once the campaign's model is in (~1.4 s off the map's first frame).
static func prefetch_facade(p_cfg: CityConfig, m: CityModel) -> void:
	if m == null or not p_cfg.fr_on:
		return
	var key: String = "%d|%d" % [m.city_seed, m.prisms.size()]
	if _facade_cache.has(key) or _facade_jobs.has(key):
		return
	var out: Array = [null]
	var task := WorkerThreadPool.add_task(func() -> void: out[0] = FacadeRules.pack(FacadeRules.specs(p_cfg, m)), true, "FacadeRules")  # PERF3: high: never behind the chunk tasks
	_facade_jobs[key] = {"task": task, "out": out}


static func _join_facade(key: String) -> void:
	var job: Dictionary = _facade_jobs[key]
	WorkerThreadPool.wait_for_task_completion(int(job["task"]))
	_facade_jobs.erase(key)
	if (job["out"] as Array)[0] != null:
		_facade_cache[key] = (job["out"] as Array)[0]


## Builds the spec texture for the model (rendering views only) and applies the switch.
func _build_facade() -> void:
	_facade_tex = null
	if model != null and can_render() and (cfg.fr_on or facade_rules == 1):
		_facade_tex = ImageTexture.create_from_image(facade_image(cfg, model))
	_apply_facade()


## PG4q: uploads the per-prism building fields (S5 / PG2 data) and switches the shader's party-wall rule on (only with a stack-on model).
func _build_bfields() -> void:
	_bf_tex = null
	if model != null and can_render() and model.fields != null:
		_bf_tex = ImageTexture.create_from_image(product(cfg, model, &"bfield"))  # PERF3: once per city
	if _building_mat != null:
		_building_mat.set_shader_parameter(&"bf_on", 1.0 if _bf_tex != null else 0.0)
		if _bf_tex != null:
			_building_mat.set_shader_parameter(&"bf_tex", _bf_tex)


## PG4q: the instances of S5 building `bid` (one per massing part, bottom to top): [{"chunk": Vector2i, "mm": MultiMesh, "index": int,
## "prism": int}]. The planning overlay (art's RV5 per-building stop outlines on a separate per-chunk MultiMesh) builds from this; none of
## the building MultiMesh's INSTANCE_CUSTOM channels is free for it.
func building_instances(bid: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if model == null:
		return out
	for n: int in model.prisms_of_building(bid):
		var at: Array = _inst_of.get(n, [])
		if at.is_empty() or not is_instance_valid(at[0]):
			continue
		out.append({"chunk": model.prisms[n]["chunk"], "mm": at[0], "index": at[1], "prism": n})
	return out


## Sets the building material's rules-path uniforms (on only with a spec texture for this model).
func _apply_facade() -> void:
	if _building_mat == null:
		return
	var on: bool = _facade_tex != null and facade_on()
	_building_mat.set_shader_parameter(&"fr_on", 1.0 if on else 0.0)
	if not on:
		return
	var m: ShaderMaterial = _building_mat
	m.set_shader_parameter(&"fr_tex", _facade_tex)
	m.set_shader_parameter(&"fr_bu_per_m", 1.0 / cfg.fr_m_per_bu)
	for k: String in ["storey", "ground", "crown", "pier", "bay", "sill", "mullion"]:
		m.set_shader_parameter(StringName("fr_" + k), cfg.get("fr_%s_m" % k))
	m.set_shader_parameter(&"fr_win", cfg.fr_win_m)
	m.set_shader_parameter(&"fr_ground_retail", cfg.fr_ground_retail_m)
	m.set_shader_parameter(&"fr_col", cfg.fr_col_m)
	m.set_shader_parameter(&"fr_mullion_w", cfg.fr_mullion_w_m)
	m.set_shader_parameter(&"fr_one_win_k", cfg.fr_one_win_k)
	m.set_shader_parameter(&"fr_two_win_k", cfg.fr_two_win_k)
	m.set_shader_parameter(&"fr_two_win_min_bay", cfg.fr_two_win_min_bay_m)
	m.set_shader_parameter(&"fr_rear_win_k", cfg.fr_rear_win_k)
	m.set_shader_parameter(&"fr_shop_post", cfg.fr_shop_post_m)
	m.set_shader_parameter(&"fr_lobby_k", cfg.fr_lobby_k)
	m.set_shader_parameter(&"fr_door", cfg.fr_door_m)
	m.set_shader_parameter(&"fr_roller_h", cfg.fr_roller_h_m)
	m.set_shader_parameter(&"fr_slab", cfg.fr_slab_m)
	m.set_shader_parameter(&"fr_slab_dark", cfg.fr_slab_dark)
	m.set_shader_parameter(&"fr_res_slab", 1.0 if cfg.fr_res_slab_lines else 0.0)
	m.set_shader_parameter(&"fr_occ", cfg.fr_occ)
	var hs: PackedFloat32Array = cfg.fr_occ_hours
	m.set_shader_parameter(&"fr_occ_hours", Vector4(hs[0], hs[1], hs[2], hs[3]))
	m.set_shader_parameter(&"fr_hour", facade_hour())
	m.set_shader_parameter(&"fr_unit_col", cfg.fr_unit_cols)
	m.set_shader_parameter(&"fr_retail_col", cfg.fr_retail_col)
	m.set_shader_parameter(&"fr_tv_col", cfg.fr_tv_col)
	m.set_shader_parameter(&"fr_tv_share", cfg.fr_tv_share)
	m.set_shader_parameter(&"fr_dim_min", cfg.fr_dim_min)
	m.set_shader_parameter(&"fr_curtain_k", cfg.fr_curtain_k)
	m.set_shader_parameter(&"fr_stair_k", cfg.fr_stair_k)
	m.set_shader_parameter(&"fr_pier_k", cfg.fr_pier_k)
	m.set_shader_parameter(&"fr_spandrel_k", cfg.fr_spandrel_k)
	m.set_shader_parameter(&"fr_shop", cfg.fr_shop_m)


## Critic r5 raid: the emissive quad shaders that take `quiet` too (signs, storefronts, lamps, roof boards).
const QUIET_SHADERS: Array[String] = ["res://shaders/city/city_neon.gdshader", "res://shaders/city/city_zoom_layer.gdshader"]


## Critic r5 raid: `quiet` `q` on building material `m` (none: nothing). Static, so it is testable on any material.
static func apply_quiet(m: ShaderMaterial, q: float) -> void:
	if m != null:
		m.set_shader_parameter(&"quiet", q)


## Critic r5 raid: the buildings' `quiet` now (1.0 when unset or without the material).
func building_quiet() -> float:
	return quiet_of(_building_mat)


## A-196 raid noir side version: city_building.gdshader's noir_* on the buildings' shared material. `p` holds the
## uniform values by name without the `noir_` prefix (k, value, sat, slate, slate_k, emit, win_keep, win_emit, warm,
## warm_k, wall_col, wall_k, wall_r, wall_h); `keep` the kept buildings' world xz rects (x min, z min, x max, z max);
## `segs` the route's world xz segments (a.x, a.z, b.x, b.z). k 0 (an empty `p`) = off. A view call, no rule reads it.
func set_noir(p: Dictionary, keep: Array[Vector4], segs: Array[Vector4]) -> void:
	if _building_mat == null:
		return
	apply_noir(_building_mat, p, keep, segs)


## A-196: the noir uniforms on material `m` (see set_noir). Static, so it is testable on any material.
static func apply_noir(m: ShaderMaterial, p: Dictionary, keep: Array[Vector4], segs: Array[Vector4]) -> void:
	m.set_shader_parameter(&"noir_k", float(p.get("k", 0.0)))
	for key: String in p:
		if key != "k":
			m.set_shader_parameter(StringName("noir_" + key), p[key])
	var kb: Array[Vector4] = keep.slice(0, NOIR_KEEP)
	var n_keep: int = kb.size()
	kb.resize(NOIR_KEEP)
	m.set_shader_parameter(&"noir_keep", kb)
	m.set_shader_parameter(&"noir_keep_n", n_keep)
	var sg: Array[Vector4] = segs.slice(0, NOIR_SEGS)
	var n_seg: int = sg.size()
	sg.resize(NOIR_SEGS)
	m.set_shader_parameter(&"noir_seg", sg)
	m.set_shader_parameter(&"noir_seg_n", n_seg)


## A-196: city_building.gdshader's noir array sizes (kept boxes, route segments).
const NOIR_KEEP := 16
const NOIR_SEGS := 64


## Critic r5 raid: `quiet` on material `m` (1.0 when unset or none).
static func quiet_of(m: ShaderMaterial) -> float:
	var v: Variant = m.get_shader_parameter(&"quiet") if m != null else null
	return float(v) if v != null else 1.0


## Critic r5 raid (judge raid_ig4: "a yellow eye spotlight beam ... cuts across the target"): shows or hides every
## landmark light beam (a mesh on the landmarks layer named with a word of cfg.landmark_footprint_skip, e.g. Halcyon
## HQ's eye beam); the landmarks themselves stay. A view call, no rule reads it.
func set_landmark_beams(on: bool) -> void:
	var lm: Node3D = layer(&"landmarks")
	if lm == null:
		return
	for n: Node in lm.find_children("*", "GeometryInstance3D", true, false):
		var nm: String = String(n.name).to_lower()
		for w: String in cfg.landmark_footprint_skip:
			if nm.contains(w):
				(n as GeometryInstance3D).visible = on
				break


## Critic r6 raid (the plan step's bright off-target masses): hides every drawn node whose name holds one of `words`
## (case-insensitive) and whose bounds' centre lies farther than `keep_r` BU (ground plane) from all of `keep` (world
## points), and shows again the ones it hid before (`words` empty: only shows them again). A view call, no rule reads it.
func set_plan_damp(words: PackedStringArray, keep: Array[Vector3], keep_r: float) -> void:
	for n: GeometryInstance3D in _plan_damped:
		if is_instance_valid(n):
			n.visible = true
	_plan_damped.clear()
	if words.is_empty():
		return
	for node: Node in find_children("*", "GeometryInstance3D", true, false):
		var g := node as GeometryInstance3D
		if not g.visible:
			continue
		var nm: String = String(g.name).to_lower()
		var hit: bool = false
		for w: String in words:
			if nm.contains(w.to_lower()):
				hit = true
				break
		if not hit:
			continue
		var c: Vector3 = g.global_transform * g.get_aabb().get_center()
		var near: bool = false
		for k: Vector3 in keep:
			if Vector2(c.x - k.x, c.z - k.z).length() <= keep_r:
				near = true
				break
		if not near:
			g.visible = false
			_plan_damped.append(g)


## Critic r6 raid (the plan step's white shore lines): scales city_water.gdshader's `foam_gain` on every water surface
## by `k` (1 = as set; the set value is kept on the material's meta, so any k is relative to it). A view call.
func set_water_foam(k: float) -> void:
	for node: Node in find_children("*", "GeometryInstance3D", true, false):
		var m := (node as GeometryInstance3D).material_override as ShaderMaterial
		if m == null or m.shader == null or m.shader.resource_path != WATER_SHADER_PATH:
			continue
		if not m.has_meta(&"foam_base"):
			var v: Variant = m.get_shader_parameter(&"foam_gain")
			m.set_meta(&"foam_base", float(v) if v != null else 0.3)
		m.set_shader_parameter(&"foam_gain", float(m.get_meta(&"foam_base")) * k)


const WATER_SHADER_PATH := "res://shaders/city/city_water.gdshader"


## Critic r6 raid: the nodes set_plan_damp hid (shown again on the next call).
var _plan_damped: Array[GeometryInstance3D] = []


## Parents `node` under layer `layer_name`; `ground_pass`: its visual instances also draw
## in the ground-only pass (seen under see-through buildings).
func add_to_layer(layer_name: StringName, node: Node3D, ground_pass: bool = false) -> void:
	layer(layer_name).add_child(node)
	if ground_pass:
		set_ground_pass(node, true)


## Puts every VisualInstance3D in `node`'s branch in (or out of) the ground-only pass.
static func set_ground_pass(node: Node, on: bool) -> void:
	if node is VisualInstance3D:
		var vi := node as VisualInstance3D
		vi.set_layer_mask_value(GROUND_LAYER, on)
	for c in node.get_children():
		set_ground_pass(c, on)


## Where corporation `corp`'s landmark stands: its HQ lot's centre on the ground, facing
## the camera's yaw (Transform3D() when the city has no such HQ).
## LOOK L5: the world height of the top of `corp`'s landmark (its meshes' boxes), `fallback` when it has none.
func _landmark_top(corp: StringName, fallback: float) -> float:
	var node: Node3D = landmarks.get(corp)
	if node == null:
		return fallback
	var top := -INF
	for mi in node.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null or not m.visible:
			continue
		var xf := m.global_transform if m.is_inside_tree() else node.transform * m.transform
		# Light cones (lm_beam surfaces) are no roof.
		for s in m.mesh.get_surface_count():
			var mat := m.get_surface_override_material(s)
			if mat == null:
				mat = m.mesh.surface_get_material(s)
			if mat != null and (mat.resource_name == "lm_beam" or (mat is ShaderMaterial and (mat as ShaderMaterial).shader == LandmarkMaterials.BEAM_SHADER)):
				continue
			var verts: PackedVector3Array = m.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
			for v in verts:
				top = maxf(top, (xf * v).y)
	return top if top > -INF else fallback


func landmark_slot(corp: StringName) -> Transform3D:
	if model == null or not model.hqs.has(corp):
		return Transform3D()
	var r: Rect2i = model.hqs[corp]
	return Transform3D(Basis.from_scale(Vector3.ONE * HqCompoundStage.hq_scale(cfg, corp)), ground_world(Vector2(r.get_center())))


## Hides (or shows again) the stepped stand-in tower on `corp`'s HQ lot (a landmark took
## its place).
func hide_stand_in(corp: StringName, hidden: bool = true) -> void:
	if hidden == _hidden_hq.has(corp):
		return
	if hidden:
		_hidden_hq[corp] = true
	else:
		_hidden_hq.erase(corp)
	if model == null or not model.hqs.has(corp):
		return
	var r: Rect2i = model.hqs[corp]
	var c := Vector2(r.get_center())
	var key := Vector2i(floori(c.x / cfg.chunk_lots), floori(c.y / cfg.chunk_lots))
	if _chunks.has(key):
		_free_chunk(key)
		_build_chunk(key)


## Sets light spill sources (LightSpill.uniforms_3d input) on the buildings and streets.
func set_spill(sources: Array) -> void:
	CityMaterials.set_spill([_building_mat, _ground_mat], sources)


## ART-5 5e: true while the host pauses the city's ambience (the map covered or the window
## unfocused). Reduce effects / reduce motion are not a pause: the layers apply their own
## rules (end state; street traffic at 40 % without streaks, bible 5.4).
func host_paused() -> bool:
	return covered or not _focused


## ART-5 5e: the day-look call (5c's open question to 5a). Lerps the city's night look (the
## config's ramp, sky, window and neon gains, haze and grade) toward `day` by night share
## `n` (1 night .. 0 day), on the buildings, streets, post and sky, and switches the
## landmarks' materials to their day or night look. `day` keys: "ramp" (3 Colors: shadow,
## mid, lit), "sky", "window_gain", "neon_gain", "haze", "grade", and optionally "bloom" and
## "glow_threshold" (ART-5 5e: the post's bloom by day; CityViewMotion.day_look builds it
## from the motion config), and optionally "night" (bool: rain, fog and the landmarks' night
## look whatever `n`; the combat backdrop's lit night) and "landmarks_night" (bool: the
## landmarks' own look, else as "night"). By day there is no rain, and no fog
## below the Grid.
func set_night_share(n: float, day: Dictionary) -> void:
	if not _aaa_staging:  # only the staged HQ page sees the aaa2 state: any other caller (the combat backdrop) takes the view back
		_aaa_page_off()
	night_share = clampf(n, 0.0, 1.0)
	if _facade_tex != null and _building_mat != null and facade_on():
		_building_mat.set_shader_parameter(&"fr_hour", facade_hour())
	_solace_park_look()
	if water != null:
		water.set_night(night_share)
	if _building_mat == null or day.is_empty():
		return
	_last_day = day
	if _sun != null:
		_sun.look_at_from_position(Vector3.ZERO, -sun_dir(), Vector3.UP)
	# LOOK L5: the whole-city pose starts the buildings' depth haze near its target (at ~1130 BU it saturated every block).
	_building_mat.set_shader_parameter(&"haze_d0", cfg.whole_pose_dist_bu * cfg.whole_haze_start if whole_look else 0.0)
	if whole_look:
		day = _whole_day(day)
		set_look_blend(night_share * cfg.whole_night_look)
	_sync_hq_beams()
	_ramp_water(_whole_water(day) if whole_look else day)
	_whole_building()
	var names: Array[StringName] = [&"ramp_shadow", &"ramp_mid", &"ramp_lit"]
	var day_ramp: Array = day["ramp"]
	for k in 3:
		var col := (day_ramp[k] as Color).lerp(_night_ramp(k), night_share)
		# LOOK L5: the outer land, plane and A2 decks (_outer_mat) take the day ramp too (they stayed on the night ramp).
		for m in [_building_mat, _ground_mat, _lane_mat, _outer_mat]:
			if m != null:
				(m as ShaderMaterial).set_shader_parameter(names[k], Vector3(col.r, col.g, col.b))
	if art_look and cfg.corp_color_on and cfg.r6_look:
		for gm6: ShaderMaterial in [_ground_mat, _lane_mat, _outer_mat]:
			if gm6 != null:
				for k8 in 3:
					gm6.set_shader_parameter(names[k8], Vector3(cfg.r6_ground_ramp[k8].r, cfg.r6_ground_ramp[k8].g, cfg.r6_ground_ramp[k8].b))  # round 32: a neutral ramp for the ground (the violet building ramp tinted it)
	if art_look and cfg.corp_color_on and cfg.r6_look:
		for k6 in 3:
			_building_mat.set_shader_parameter(names[k6], Vector3(cfg.r6_ramp[k6].r, cfg.r6_ramp[k6].g, cfg.r6_ramp[k6].b))  # round 28: three hard bands, light enough to read as muted concrete
	if _compound_aaa.is_empty():
		_building_mat.set_shader_parameter(&"kit_dark", 1.0)
		_building_mat.set_shader_parameter(&"kit_band_k", 1.0)
		_building_mat.set_shader_parameter(&"hq_pool", Vector4())
	if not _compound_aaa.is_empty() and cfg.hq_page_ramp.size() == 3:  # LOOK Solace HQ: charcoal facades (no mauve ramp)
		for k in 3:
			var hc: Color = cfg.hq_page_ramp[k]
			_building_mat.set_shader_parameter(names[k], Vector3(hc.r, hc.g, hc.b))
	# LOOK L5: the whole-city land shades smoothly (the plate's Cycles slopes), not in the Grid's hard toon bands.
	if _ground_mat != null:
		_ground_mat.set_shader_parameter(&"band_soft", cfg.whole_ground_band_soft if whole_look else 0.0)
		_ground_mat.set_shader_parameter(&"cloud_k", cfg.whole_cloud_k * (1.0 - night_share) if whole_look else 0.0)
		_ground_mat.set_shader_parameter(&"cloud_scale", cfg.whole_cloud_scale)
		_ground_mat.set_shader_parameter(&"cloud_off", cfg.whole_cloud_off)
		_ground_mat.set_shader_parameter(&"cloud_edge", cfg.whole_cloud_edge)
	_building_mat.set_shader_parameter(&"window_gain", lerpf(float(day["window_gain"]), cfg.window_gain, night_share))
	_building_mat.set_shader_parameter(&"neon_gain", lerpf(float(day["neon_gain"]), cfg.neon_gain, night_share))
	if CityGradeLook.active(int(quality.get("tier", 0))):
		# G1: the plates towers carry bright, dense window grids.
		var gc := CityGradeLook.config()
		_building_mat.set_shader_parameter(&"window_gain", lerpf(float(day["window_gain"]), cfg.window_gain * gc.window_gain_k, night_share))
		_building_mat.set_shader_parameter(&"window_share", cfg.window_share * gc.window_share_k)
		_building_mat.set_shader_parameter(&"window_pitch", cfg.window_pitch * gc.window_pitch_k)
		_building_mat.set_shader_parameter(&"window_size", cfg.window_size * gc.window_size_k)
		_building_mat.set_shader_parameter(&"window_all", 1.0 if gc.window_all else 0.0)
		if gc.window_dim_min >= 0.0:
			_building_mat.set_shader_parameter(&"window_dim_min", gc.window_dim_min)
	if art_look and cfg.corp_color_on and cfg.r6_look:
		# Round 28 (designer: the city returns to the round-6 look): sparse small square windows, hard toon bands with a wide tone jitter per facet.
		_building_mat.set_shader_parameter(&"window_pitch", cfg.r6_window_pitch)
		_building_mat.set_shader_parameter(&"window_size", cfg.r6_window_size)
		_building_mat.set_shader_parameter(&"window_share", cfg.r6_window_share)
		_building_mat.set_shader_parameter(&"window_all", 1.0)
		_building_mat.set_shader_parameter(&"window_gain", cfg.r6_window_gain)
		_building_mat.set_shader_parameter(&"window_dim_min", 0.75)
		_building_mat.set_shader_parameter(&"tone_min", cfg.r6_tone.x)
		_building_mat.set_shader_parameter(&"tone_max", cfg.r6_tone.y)
	CitySolaceKit.apply_material(_building_mat, cfg, night_share)
	# LOOK L5: the whole-city night keeps the plate's neutral charcoal air, not the map's violet haze and grade.
	var n_haze: Color = cfg.whole_night_haze if whole_look else cfg.haze
	var n_haze_k: float = cfg.whole_night_haze_k if whole_look else cfg.haze_k
	var n_grade: Color = cfg.whole_night_grade if whole_look else cfg.grade
	var hz := (day["haze"] as Color).lerp(n_haze, night_share)
	_post.set_shader_parameter(&"haze_color", Vector3(hz.r, hz.g, hz.b))
	# B2 (review D1): a look may set its own haze strength (the combat close-up's 15-20 %).
	_post.set_shader_parameter(&"haze_k", lerpf(float(day.get("haze_k", cfg.haze_k)), n_haze_k, night_share))
	# B2 (art director): a look may set its rain's strength and keep its blacks (the combat close-up).
	_post.set_shader_parameter(&"rain_alpha", float(day.get("rain_alpha", cfg.rain_alpha)))
	_post.set_shader_parameter(&"rain_keep_blacks", float(day.get("rain_keep_blacks", 0.0)))
	var gr := (day["grade"] as Color).lerp(n_grade, night_share)
	_post.set_shader_parameter(&"grade", Vector3(gr.r, gr.g, gr.b))
	if water != null and water.plane_mat != null:
		water.plane_mat.set_shader_parameter(&"grade", Vector3(gr.r, gr.g, gr.b))
	_post.set_shader_parameter(&"bloom", lerpf(float(day.get("bloom", cfg.bloom)), cfg.bloom, night_share))
	_post.set_shader_parameter(&"glow_threshold", lerpf(float(day.get("glow_threshold", cfg.glow_threshold)), cfg.glow_threshold, night_share))
	var night := bool(day.get("night", night_share >= 0.5))  # S-ARENA: a lit night look keeps the night
	_post.set_shader_parameter(&"rain_on", bool(quality.get("rain", true)) and night and not whole_look)
	_post.set_shader_parameter(&"fog_on", bool(quality.get("fog", true)) and (night or band == CityLod.Band.GRID))
	_env.background_color = (day["sky"] as Color).lerp(cfg.whole_fog_night if whole_look else cfg.sky, night_share)
	_lot_air_rebase()
	var lm_night := bool(day.get("landmarks_night", night))
	if lm_night != _landmarks_night:
		_landmarks_night = lm_night
		_restyle_landmarks()
	_whole_fog()


## LOOK L5: the A2 road glow lines at the whole-city night: their own unshaded line material (the lane material turns into
## the wet street there), at cfg.whole_road_glow_gain x the night share, shown from cfg.whole_road_glow_from; by day hidden.
var _glow_line_mat: ShaderMaterial = null


func _whole_road_glow() -> void:
	if features == null:
		return
	var rg := features.get_node_or_null(^"RoadGlow") as GeometryInstance3D
	if rg == null:
		return
	if not whole_look:
		rg.material_override = _lane_mat
		rg.visible = true
		return
	if _glow_line_mat == null:
		_glow_line_mat = ShaderMaterial.new()
		_glow_line_mat.shader = GLOW_LINE
	_glow_line_mat.set_shader_parameter(&"gain", cfg.whole_road_glow_gain * night_share * (cfg.hq_page_road_glow_k if not _compound_aaa.is_empty() else 1.0))
	_glow_line_mat.set_shader_parameter(&"tint", Vector3(cfg.whole_road_glow_tint.r, cfg.whole_road_glow_tint.g, cfg.whole_road_glow_tint.b))
	rg.material_override = _glow_line_mat
	rg.visible = night_share >= cfg.whole_road_glow_from


## LOOK L5: the whole-city pose's low sun casts the plate's long shadows: the far-LOD blocks cast too (cfg.whole_far_shadows)
## and the sun's shadow reaches cfg.whole_shadow_dist_bu.
func _whole_shadows() -> void:
	if _sun == null or quality.is_empty():
		return
	var on: bool = whole_look and cfg.whole_far_shadows and bool(quality["shadows"])
	# The plate's sun (designer 2026-10-20: ours stood on the other side of the sky).
	_sun.look_at_from_position(Vector3.ZERO, -sun_dir(), Vector3.UP)
	_sun.directional_shadow_max_distance = cfg.whole_shadow_dist_bu if whole_look else cfg.camera_far * 0.5
	if land != null:
		land.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for n: Node in find_children("Far_*", "MultiMeshInstance3D", true, false):
		var far_on: bool = on or (bool(quality["shadows"]) and cfg.far_lod_shadows)
		(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if far_on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## The direction toward the sun (world): the plate's under the whole-city pose, cfg.to_light otherwise.
func sun_dir() -> Vector3:
	# By night the moon keeps the old key: the plate's low sun skimmed the relief into white glints.
	return cfg.whole_to_light.normalized() if whole_look and night_share < 0.5 else cfg.to_light


## LOOK L5: the whole-city pose's atmosphere: depth fog from near the target out past the land, in a haze colour (day to
## night) the sky takes too, so the land, sea and horizon fade into air instead of ending on a hard edge.
var _whole_fog_on: bool = false


func _whole_fog() -> void:
	if _env == null:
		return
	if not whole_look:
		if _whole_fog_on:
			_whole_fog_on = false
			_env.fog_enabled = false
			_env.adjustment_enabled = false
			if _we != null:
				_we.camera_attributes = null
		return
	_whole_fog_on = true
	# The plate's saturated colour (Cycles' Filmic look) over the toon city's greyed grade.
	_env.adjustment_enabled = true
	_env.adjustment_saturation = lerpf(cfg.whole_saturation.x, cfg.whole_saturation.y, night_share)
	var c := cfg.whole_fog_day.lerp(cfg.whole_fog_night, night_share)
	_env.fog_enabled = true
	_env.fog_mode = Environment.FOG_MODE_DEPTH
	_env.fog_light_color = c
	_env.fog_light_energy = 1.0
	_env.fog_sun_scatter = cfg.whole_fog_sun_scatter * (1.0 - night_share)
	_env.fog_density = lerpf(cfg.whole_fog_density.x, cfg.whole_fog_density.y, night_share)
	_env.fog_sky_affect = 1.0
	_env.fog_depth_begin = cfg.whole_pose_dist_bu * cfg.whole_fog_depth.x
	_env.fog_depth_end = cfg.whole_pose_dist_bu * cfg.whole_fog_depth.y
	_env.fog_depth_curve = cfg.whole_fog_curve
	_env.background_color = c
	if _we != null and cfg.whole_dof_far.z > 0.0:
		var ca := _we.camera_attributes as CameraAttributesPractical
		if ca == null:
			ca = CameraAttributesPractical.new()
			_we.camera_attributes = ca
		ca.dof_blur_far_enabled = true
		ca.dof_blur_far_distance = cfg.whole_pose_dist_bu * cfg.whole_dof_far.x
		ca.dof_blur_far_transition = cfg.whole_pose_dist_bu * cfg.whole_dof_far.y
		ca.dof_blur_amount = cfg.whole_dof_far.z



## The look blend (NA-22, PIPELINE_SPEC 4.3): 0 = the mainline page (exactly as before), 1 = the netrun (AAA-2) look.
var look_blend: float = 0.0
var _netrun_setup: bool = false


## Sets the look blend on the buildings (toon ramp -> smooth ramp, the per-instance cut / ghost / dissolve start above 0),
## the ground (city_ground <-> wet_street, so 0 is the old shader itself), the ink (faded by `look.ink_fade`) and the
## mainline post fog patches (faded out; the FogVolume of `NetrunShaderKit` carries the netrun's fog).
func set_look_blend(lb: float) -> void:
	look_blend = 1.0 if not _compound_aaa.is_empty() else clampf(lb, 0.0, 1.0)  # an AAA-2 compound's page is held at 1
	_solace_park_look()
	if water != null:
		water.set_look_blend(look_blend)
	if _building_mat == null:
		return
	if not _netrun_setup:
		_netrun_setup = true
		NetrunShaderKit.setup_building(_building_mat)
	_building_mat.set_shader_parameter(&"look_blend", look_blend)
	var wet: bool = look_blend > 0.0
	for m: ShaderMaterial in [_ground_mat, _lane_mat, _outer_mat]:
		if m == null:
			continue
		var want: Shader = CityMaterials.WET_STREET if wet else CityMaterials.GROUND
		if m.shader != want:
			m.shader = want
			if wet:
				NetrunShaderKit.setup_wet(m)
				if whole_look:
					_whole_wet(m)
		if wet:
			m.set_shader_parameter(&"look_blend", look_blend)
	var look: Dictionary = CityShaderConfigData.shipped().look
	_post.set_shader_parameter(&"ink_fade", 1.0 if not _compound_aaa.is_empty() else minf(look_blend * float(look["ink_fade"]), 1.0 - float(look["ink_floor"])))
	_post.set_shader_parameter(&"fog_amount", cfg.fog_amount * (1.0 - look_blend))
	# AAA-2 (A-022): above 0 the post runs the plate's chain and holds the exposure (solved per framing by the street rig); the
	# Environment tonemap stays linear at 1. The world is the flat colour, the key light the moon.
	if look_blend > 0.0 and _aaa_exposure <= 0.0:
		_aaa_exposure = NetrunShaderKitAaa.exposure_at(1.0)
	_env.tonemap_exposure = 1.0
	NetrunShaderKitAaa.setup_post(_post, look_blend > 0.0, _aaa_exposure)
	NetrunShaderKitAaa.apply_world(_env, _sun, look_blend, cfg.sky)
	_lot_air_rebase()
	NetrunShaderKit.dim_landmarks(landmark_mats, look_blend)
	_whole_landmarks()
	if not _compound_aaa.is_empty():  # the AAA-2 HQ page: a clean frame (no film grain over the fog and the skin)
		_post.set_shader_parameter(&"aaa_grain", Vector2.ZERO)
	if not _bloom.is_empty():  # the ground's shader may have swapped: the Bloom's uniforms go on again
		_bloom_apply_mats()


var _aaa_exposure: float = 0.0


## LOOK L5 (designer 2026-10-20): the A2 HQs that are no game corporation's (CityA2Hqs: Aurelian's colosseum, Tethys's
## pier city), shown under the whole-city pose only: style -> {"node", "mats", "rect", "mask", "top"}. The procedural
## buildings under them give way while they show.
var _a2_hqs: Dictionary = {}


func _sync_a2_hqs() -> void:
	if model == null:
		return
	if whole_look and _a2_hqs.is_empty():
		var plan := CityPlan.for_seed(city_seed)
		if plan.a2 == null:
			return
		var look := load(LandmarkMaterials.LOOK_PATH) as LandmarkLook
		for lm: Dictionary in plan.a2.a2.landmarks:
			var st := String(lm.get("style", ""))
			if lm["kind"] != &"hq" or not cfg.a2_hq_look.has(st):
				continue
			var hl: Dictionary = cfg.a2_hq_look[st]
			var r_bu := float(lm.get("radius", 0.0)) / plan.a2.metres_per_lot * cfg.lot_bu * float(hl.get("radius_k", 1.0))
			var node := CityA2Hqs.make(cfg, st, r_bu)
			if node == null:
				continue
			var lot := plan.a2.lot_of(lm["pos"])
			var at := lot_world(lot, float(hl.get("y", 0.0))) if hl.get("on_water", false) else ground_world(lot)
			node.position = at
			node.rotation.y = float(hl.get("yaw_deg", 0.0)) * PI / 180.0
			node.name = "A2Hq_%s" % st
			add_to_layer(&"landmarks", node)
			var key := StringName(String(lm.get("district", st)))
			var mats := LandmarkMaterials.apply(node, look, key, not _landmarks_night)
			var mask := {}
			var rl := r_bu / cfg.lot_bu * float(hl.get("clear_k", 1.05))
			var e := float(hl.get("aspect", 1.0))
			for j in range(floori(lot.y - rl), ceili(lot.y + rl) + 1):
				for i in range(floori(lot.x - rl), ceili(lot.x + rl) + 1):
					var d := Vector2(i + 0.5, j + 0.5) - lot
					if Vector2(d.x, d.y / e).length() <= rl:
						mask[Vector2i(i, j)] = true
			var c0 := lot_world(lot - Vector2(rl, rl))
			var c1 := lot_world(lot + Vector2(rl, rl))
			var rect := Rect2(Vector2(minf(c0.x, c1.x), minf(c0.z, c1.z)), Vector2(absf(c1.x - c0.x), absf(c1.z - c0.z)))
			var top := 0.0
			for mi in node.find_children("*", "MeshInstance3D", true, false):
				top = maxf(top, (mi as MeshInstance3D).mesh.get_aabb().end.y)
			_a2_hqs[st] = {"node": node, "mats": mats, "rect": rect, "mask": mask, "top": top, "key": key, "on": false}
		# LOOK L5: the port, ships, island buildings, helicopters and police lights (CityA2Dress); no sky beam.
		var dd := CityA2Dress.make(cfg, plan, water.islands if water != null else ([] as Array[Dictionary]))
		if not dd.is_empty():
			var node: Node3D = dd["node"]
			add_to_layer(&"landmarks", node)
			var dm: Dictionary = dd["mask"]
			var rect := Rect2()
			var first := true
			for l: Vector2i in dm:
				var c0 := lot_world(Vector2(l))
				var c1 := lot_world(Vector2(l) + Vector2.ONE)
				var lr := Rect2(Vector2(minf(c0.x, c1.x), minf(c0.z, c1.z)), Vector2(absf(c1.x - c0.x), absf(c1.z - c0.z)))
				rect = lr if first else rect.merge(lr)
				first = false
			_a2_hqs["~dress"] = {"node": node, "mats": LandmarkMaterials.apply(node, look, &"dress", not _landmarks_night),
				"rect": rect, "mask": dm, "top": 0.0, "key": &"dress", "on": false, "beam": false, "fx": dd["fx"]}
		_whole_landmarks()
	for st: String in _a2_hqs:
		var hq: Dictionary = _a2_hqs[st]
		(hq["node"] as Node3D).visible = whole_look
		if whole_look != bool(hq["on"]):
			hq["on"] = whole_look
			var r: Rect2 = hq["rect"]
			if (hq["mask"] as Dictionary).is_empty():
				continue
			if whole_look:
				_cleared.append(r)
				_clear_masks[r] = hq["mask"]
			else:
				_cleared.erase(r)
				_clear_masks.erase(r)
			_rebuild_under(r)


## LOOK L5 (designer 2026-10-20): under the whole-city pose the landmarks' light cones stay (by night too), soft and
## see-through (cfg.whole_lm_beam), and the HQs in cfg.whole_landmark_gain glow that much less; off the pose as shipped.
func _whole_landmarks() -> void:
	var all := landmark_mats.duplicate()
	for st: String in _a2_hqs:
		all[_a2_hqs[st]["key"]] = _a2_hqs[st]["mats"]
	for key: Variant in all:
		var group: Variant = all[key]
		if not group is Dictionary:
			continue
		var g: float = float(cfg.whole_landmark_gain.get(StringName(String(key)), 1.0)) if whole_look else 1.0
		var tone: Vector3 = cfg.whole_landmark_tone.get(StringName(String(key)), Vector3.ONE) if whole_look else Vector3.ONE
		var tv := lerpf(tone.y, tone.z, night_share)
		if String(key) == "dress":
			_dress_fx()
		for m: Variant in (group as Dictionary).values():
			var sm := m as ShaderMaterial
			if sm == null or sm.shader == null:
				continue
			if sm.shader == LandmarkMaterials.BEAM_SHADER:
				if whole_look:
					for k: String in cfg.whole_lm_beam:
						sm.set_shader_parameter(StringName(k), float(cfg.whole_lm_beam[k]))
				else:
					sm.set_shader_parameter(&"beam_soft", 0.0)
				continue
			if sm.shader != LandmarkMaterials.TOON_SHADER:
				continue
			for k: StringName in [&"lit_emission", &"neon_gain", &"window_gain"]:
				var mk := StringName("lm_base_%s" % k)
				if not sm.has_meta(mk):
					var v: Variant = sm.get_shader_parameter(k)
					if v == null:
						continue
					sm.set_meta(mk, v)
				sm.set_shader_parameter(k, float(sm.get_meta(mk)) * g)
			for k: StringName in [&"ramp_shadow", &"ramp_mid", &"ramp_lit"]:
				_tone_ramp(sm, k, tone.x, tv)
			var alb: Vector2 = cfg.whole_landmark_albedo.get(StringName(String(key)), Vector2.ONE) if whole_look else Vector2.ONE
			sm.set_shader_parameter(&"albedo_sat", alb.x)
			sm.set_shader_parameter(&"albedo_k", alb.y)


## LOOK L5: the dressing's lights by the night: the searchlights at night only, the police bars dimmer by day.
func _dress_fx() -> void:
	var dd: Dictionary = _a2_hqs.get("~dress", {})
	for m: ShaderMaterial in dd.get("fx", []):
		if m.shader == CityA2Dress.SPOT_SHADER or m.shader == CityA2Dress.POOL_SHADER:
			m.set_shader_parameter(&"on", night_share)
		else:
			m.set_shader_parameter(&"on", lerpf(float(cfg.a2_dress.get("police_day_on", 0.5)), 1.0, night_share))


## LOOK L5: ramp uniform `k` of `sm` desaturated to `sat` and scaled by `val` from its restyled base (kept in metadata; a
## value other than the last one written here is a new base from a restyle).
func _tone_ramp(sm: ShaderMaterial, k: StringName, sat: float, val: float) -> void:
	var cur: Variant = sm.get_shader_parameter(k)
	if not cur is Vector3:
		return
	var bk := StringName("lm_tone_base_%s" % k)
	var wk := StringName("lm_tone_out_%s" % k)
	if not sm.has_meta(bk) or not sm.has_meta(wk) or (sm.get_meta(wk) as Vector3) != (cur as Vector3):
		sm.set_meta(bk, cur)
	var base: Vector3 = sm.get_meta(bk)
	var lum := base.dot(Vector3(0.2126, 0.7152, 0.0722))
	var out := (Vector3(lum, lum, lum).lerp(base, sat)) * val
	sm.set_shader_parameter(k, out)
	sm.set_meta(wk, out)


## AAA-2: the exposure the post chain multiplies the linear picture by (the solved value of the framing, `look.exposure` of the
## street config). Above look_blend 0 only; the mainline page has no exposure.
func set_aaa_exposure(e: float) -> void:
	_aaa_exposure = e
	if look_blend > 0.0 and _post != null:
		_post.set_shader_parameter(&"aaa_exposure", e)


## The post exposure now (0 until the AAA chain has been switched on).
func aaa_exposure() -> float:
	return _aaa_exposure


## The buildings' material (the netrun views drive its section and clock uniforms through `NetrunShaderKit`).
func building_material() -> ShaderMaterial:
	return _building_mat


## NA-25b: the wet ground's `puddles_sharp` weight (0 .. 1; spec 5.2 band by camera distance, `RevealTiers.band(d, "puddles_sharp")`).
## Far from the street the puddles go to their blurry mean, so the ground never shows flat mirror patches (the dive).
func set_puddles_sharp(k: float) -> void:
	for m: ShaderMaterial in [_ground_mat, _outer_mat]:
		if m != null:
			m.set_shader_parameter(&"puddles_sharp", clampf(k, 0.0, 1.0))


## The lane lines' material (the street netrun swaps its shader for the quiet `route_lane`).
func lane_material() -> ShaderMaterial:
	return _lane_mat


## The scene's Environment (the netrun views set its volumetric fog through `NetrunShaderKit.configure_environment`).
func environment() -> Environment:
	return _env


const ID_ENV_PROPS: Array[StringName] = [&"background_mode", &"background_color", &"tonemap_mode", &"tonemap_exposure", &"glow_enabled",
	&"volumetric_fog_enabled", &"fog_enabled", &"ambient_light_source", &"adjustment_enabled", &"ssao_enabled", &"ssil_enabled"]
var _id_saved: Dictionary = {}
var _id_hidden: Array[Node] = []


## NA-ID-b: the nodes that make up the ground: the `ground` layer (the outer asphalt plane) and every chunk's ground and lane mesh. The id
## pass hides them; IdCapture shows them again and paints them class 4.
func id_ground_nodes() -> Array[Node3D]:
	var out: Array[Node3D] = []
	var g := layer(&"ground")
	if g != null:
		out.append(g)
	for key: Vector2i in _chunks:
		for c: Node in (_chunks[key]["node"] as Node).get_children():
			if c is MeshInstance3D and ((c as MeshInstance3D).material_override == _ground_mat or (c as MeshInstance3D).material_override == _lane_mat):
				out.append(c as Node3D)
	return out


## NA-23: the id pass of PIPELINE_SPEC 12.0 (PNG capture only): flat unlit class colours (the building material's `id_mode`, the
## rooms'), black sky, no fog, glow, tonemap, ink post, veil or ground. `on` false puts everything back. Callers capture between.
func set_id_pass(on: bool, keep_landmarks: bool = false) -> void:
	if on == not _id_saved.is_empty():
		return
	if on:
		for p in ID_ENV_PROPS:
			_id_saved[p] = _env.get(p)
		_env.background_mode = Environment.BG_COLOR
		_env.background_color = Color.BLACK
		_env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
		_env.tonemap_exposure = 1.0
		_env.glow_enabled = false
		_env.volumetric_fog_enabled = false
		_env.fog_enabled = false
		_env.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
		_env.adjustment_enabled = false
		_env.ssao_enabled = false
		_env.ssil_enabled = false
		_building_mat.set_shader_parameter(&"id_mode", true)
		_building_mat.set_shader_parameter(&"id_class", 2.0)
		var hide: Array[Node] = []
		# NA-ID: `keep_landmarks` leaves the landmarks layer in (IdCapture paints it class 1 / 6).
		for n in [camera.get_node_or_null("Post"), camera.get_node_or_null("MapVeil"), layer(&"network"), layer(&"traffic"), layer(&"sky")] + ([] if keep_landmarks else [layer(&"landmarks")]):
			if n != null:
				hide.append(n)
		hide.append_array(id_ground_nodes())
		for n in hide:
			if (n as Node3D).visible:
				(n as Node3D).visible = false
				_id_hidden.append(n)
	else:
		for p: StringName in _id_saved:
			_env.set(p, _id_saved[p])
		_id_saved.clear()
		_building_mat.set_shader_parameter(&"id_mode", false)
		for n in _id_hidden:
			if is_instance_valid(n):
				(n as Node3D).visible = true
		_id_hidden.clear()

## The share of the night look the city shows (1 night .. 0 day; set_night_share).
var night_share: float = 1.0
## NA-12 r2: the last day look set_night_share was given (the sea wall built later takes its ramp).
var _last_day: Dictionary = {}
var _landmarks_night: bool = true
## LOOK L5 (designer 2026-10-19): the whole-city pose's look (on while NeonCity.whole_pose_centre is set): the AAA-2
## night look by the night share (cfg.whole_night_look) and the day look's ramp and grade toward the A2 day plate.
var whole_look: bool = false:
	set(v):
		if v == whole_look:
			return
		whole_look = v
		if not v:
			set_look_blend(0.0)
		_whole_shadows()
		_whole_cell_district()
		if not _last_day.is_empty():
			set_night_share(night_share, _last_day)


## The day look under the whole-city pose: the ramp scaled by cfg.whole_day_ramp_gain, and the grade, sky and haze
## from cfg.whole_day_*.
func _whole_day(day: Dictionary) -> Dictionary:
	var d := day.duplicate()
	var ramp: Array = []
	var dr: Array = day["ramp"]
	for k in dr.size():
		var c: Color = dr[k]
		var tn: Color = cfg.whole_day_ramp_tint[mini(k, cfg.whole_day_ramp_tint.size() - 1)]
		var g := cfg.whole_day_ramp_gain
		ramp.append(Color(c.r * g * tn.r, c.g * g * tn.g, c.b * g * tn.b))
	d["ramp"] = ramp
	d["grade"] = cfg.whole_day_grade
	d["sky"] = cfg.whole_day_sky
	d["haze"] = cfg.whole_day_haze
	d["haze_k"] = cfg.whole_day_haze_k
	d["rain_alpha"] = 0.0  # the plate has no rain
	return d


## The whole-city day ramp for the water (cfg.whole_day_water_gain of the day ramp).
func _whole_water(day: Dictionary) -> Dictionary:
	var d := day.duplicate()
	var ramp: Array = []
	for c: Color in day["ramp"]:
		ramp.append(Color(c.r * cfg.whole_day_water_gain, c.g * cfg.whole_day_water_gain, c.b * cfg.whole_day_water_gain))
	d["ramp"] = ramp
	return d


## Sets cfg.whole_building's building uniforms under the whole-city pose, the shipped city_shaders values otherwise.
## LOOK L5: the whole-city wet-street overrides on `m` (only when it runs the wet shader).
func _whole_wet(m: ShaderMaterial) -> void:
	if m == null or m.shader != CityMaterials.WET_STREET:
		return
	for k: String in cfg.whole_wet:
		m.set_shader_parameter(StringName(k), float(cfg.whole_wet[k]))


func _whole_building() -> void:
	var b: Dictionary = CityShaderConfigData.shipped().building
	for k: String in cfg.whole_building:
		_building_mat.set_shader_parameter(StringName(k), float(cfg.whole_building[k] if whole_look else b.get(k, cfg.whole_building_base.get(k, 0.0))))
	for k: String in cfg.whole_building_colors:
		var c: Color = cfg.whole_building_colors[k]
		var sv: Array = b.get(k, [c.r, c.g, c.b])
		_building_mat.set_shader_parameter(StringName(k), Vector3(c.r, c.g, c.b) if whole_look else Vector3(float(sv[0]), float(sv[1]), float(sv[2])))
	var tc: Array[Vector3] = []
	for corp: StringName in CityMeshKit.TERR_CORPS:
		var pc := Palette.corp_color(corp)
		tc.append(Vector3(pc.r, pc.g, pc.b))
	_building_mat.set_shader_parameter(&"terr_colors", tc)
	_building_mat.set_shader_parameter(&"art_on", 1.0 if cfg.corp_color_on and art_look else 0.0)
	var at_: Array[Vector4] = [Vector4(0, 0, 0, 0)]
	var ag_: Array[float] = [1.0]
	for ak in cfg.corp_order.size():
		var ac := CityCorpColor.color_of(cfg, ak + 1)
		at_.append(Vector4(ac.r, ac.g, ac.b, 0.95))
		ag_.append(cfg.corp_window_gain)
	while at_.size() < 8:
		at_.append(Vector4(0, 0, 0, 0))
		ag_.append(1.0)
	_building_mat.set_shader_parameter(&"art_tint", at_)
	_building_mat.set_shader_parameter(&"art_gain", PackedFloat32Array(ag_))
	_building_mat.set_shader_parameter(&"art_lit", cfg.corp_window_lit)
	_building_mat.set_shader_parameter(&"art_neon", Vector4(cfg.corp_neon_share, cfg.corp_neon_roof_share, cfg.corp_neon_bu, cfg.corp_neon_emit * night_share))
	if art_look and cfg.r6_look and _post != null:
		_post.set_shader_parameter(&"bloom", cfg.r6_bloom)
		_post.set_shader_parameter(&"map_saturation", cfg.r6_saturation)
		_post.set_shader_parameter(&"map_contrast", cfg.r6_contrast)
		_post.set_shader_parameter(&"haze_k", cfg.r6_haze_k)
		_post.set_shader_parameter(&"fog_amount", cfg.r6_fog)
		_post.set_shader_parameter(&"ink_alpha", cfg.r6_ink_alpha)
		_post.set_shader_parameter(&"ink_depth_edge", cfg.r6_ink_depth)
		_post.set_shader_parameter(&"ink_wobble_px", cfg.r6_ink_wobble)
		for gm: ShaderMaterial in [_ground_mat, _outer_mat]:
			if gm != null:
				for k7 in 3:
					gm.set_shader_parameter([&"ramp_shadow", &"ramp_mid", &"ramp_lit"][k7], Vector3(cfg.r6_ground_ramp[k7].r, cfg.r6_ground_ramp[k7].g, cfg.r6_ground_ramp[k7].b))  # round 32: a neutral ramp (the violet building ramp tinted the ground)
		if _ground_mat != null:
			_ground_mat.set_shader_parameter(&"ground_mul", Vector3(cfg.r6_ground_mul.r, cfg.r6_ground_mul.g, cfg.r6_ground_mul.b))
		if _outer_mat != null:
			_outer_mat.set_shader_parameter(&"ground_mul", Vector3(cfg.r6_sea_mul.r, cfg.r6_sea_mul.g, cfg.r6_sea_mul.b))
		for m6: ShaderMaterial in [_ground_mat, _building_mat]:
			m6.set_shader_parameter(&"spill_gain", 0.0)  # round 28: no pink street spill; the sign and neon haze fans carry the light spill
	_whole_road_glow()
	for m: ShaderMaterial in [_ground_mat, _outer_mat]:
		if whole_look:
			_whole_wet(m)
		elif m != null and m.shader == CityMaterials.WET_STREET:
			NetrunShaderKit.setup_wet(m)
			m.set_shader_parameter(&"slope_spec", 0.0)
	var wc: Array[Vector3] = []
	for c: Color in (cfg.whole_window_colors if whole_look else cfg.window_colors):
		wc.append(Vector3(c.r, c.g, c.b))
	_building_mat.set_shader_parameter(&"window_colors", wc)
	if not _compound_aaa.is_empty():  # LOOK Solace HQ: the aaa2 page's city (see CityConfig.hq_page_building)
		for k: String in cfg.hq_page_building:
			_building_mat.set_shader_parameter(StringName(k), float(cfg.hq_page_building[k]))
		for k: String in cfg.hq_page_building_colors:
			var hc: Color = cfg.hq_page_building_colors[k]
			_building_mat.set_shader_parameter(StringName(k), Vector3(hc.r, hc.g, hc.b))
		var hw: Array[Vector3] = []
		for c: Color in cfg.hq_page_window_colors:
			hw.append(Vector3(c.r, c.g, c.b))
		_building_mat.set_shader_parameter(&"window_colors", hw)
		_building_mat.set_shader_parameter(&"kit_dark", cfg.hq_page_kit_dark)
		_building_mat.set_shader_parameter(&"kit_band_k", cfg.hq_page_kit_band_k)
		var fp := cfg.hq_page_pool_facade
		var fc := cfg.hq_page_pool_color
		_building_mat.set_shader_parameter(&"hq_pool", Vector4(_hq_pool_at.x, _hq_pool_at.y + fp.y, _hq_pool_at.z, fp.z))
		_building_mat.set_shader_parameter(&"hq_pool_col", Vector3(fc.r, fc.g, fc.b) * fp.x)
		var cf: Array[Vector3] = []
		for c: Color in cfg.hq_page_concrete:
			cf.append(Vector3(c.r, c.g, c.b))
		if cf.size() == 6:
			_building_mat.set_shader_parameter(&"concrete_fam", cf)
	var sc: Array[Vector3] = []
	for c: Color in cfg.whole_sign_colors:
		sc.append(Vector3(c.r, c.g, c.b))
	_building_mat.set_shader_parameter(&"sign_colors", sc)
	# The plate's districts pool their windows into a soft glow: a lower AAA bloom threshold, more bloom, more exposure.
	NetrunShaderKitAaa.setup_post(_post, look_blend > 0.0, _aaa_exposure * (cfg.whole_exposure_k if whole_look else 1.0))
	if whole_look and look_blend > 0.0:
		_post.set_shader_parameter(&"aaa_bloom_thr", cfg.whole_bloom_thr)
		_post.set_shader_parameter(&"aaa_bloom_w", cfg.whole_bloom_w)
		# No colour fringe (it rings every window pink at this zoom) and no rain; a grey moon, not a blue one.
		for k: String in cfg.whole_aaa_post:
			_post.set_shader_parameter(StringName(k), cfg.whole_aaa_post[k])
		if _sun != null:
			_sun.light_color = cfg.whole_moon_color
			_sun.light_energy = cfg.whole_moon_energy


## LOOK L5: the corp HQ sky beams (whole-city pose, night only): one beam_shaft per HQ lot in its corporation's colour.
var _hq_beams: Array[MeshInstance3D] = []


func _sync_hq_beams() -> void:
	_sync_a2_hqs()
	var show := whole_look and night_share >= cfg.whole_beam_night_from and model != null
	if show and _hq_beams.is_empty():
		var corps: Array = model.hqs.keys()
		IdSort.sort_ids(corps)
		var front_h: float = cfg.whole_beam_len_bu / float(CityShaderConfigData.shipped().beam["length_front"])
		for i in corps.size():
			var corp: StringName = corps[i]
			if cfg.whole_beam_skip.has(corp):
				continue
			var s: float = 1.0 if i % 2 == 0 else -1.0
			var o := landmark_slot(corp).origin
			o.y = _landmark_top(corp, o.y) + cfg.whole_beam_base_bu
			var beam := {"pos": [o.x, -o.z, o.y], "lean": [cfg.whole_beam_lean_deg.x * s, cfg.whole_beam_lean_deg.y]}
			var node := NetrunShaderKit.beam_node(beam, Palette.corp_color(corp), front_h)
			var m := node.material_override as ShaderMaterial
			m.set_shader_parameter(&"start_radius", cfg.whole_beam_start_r_bu)
			m.set_shader_parameter(&"end_radius", cfg.whole_beam_len_bu * tan(deg_to_rad(cfg.whole_beam_half_deg)))
			m.set_shader_parameter(&"emit", cfg.whole_beam_emit)
			node.name = "hq_beam_%s" % corp
			add_to_layer(&"sky", node)
			_hq_beams.append(node)
		# LOOK L5: the A2 HQs that are no corporation's beam too (the plate's seven).
		var styles: Array = _a2_hqs.keys()
		IdSort.sort_ids(styles)
		for i in styles.size():
			var st: String = styles[i]
			var hq: Dictionary = _a2_hqs[st]
			if not bool(hq.get("beam", true)):
				continue
			var s: float = 1.0 if (corps.size() + i) % 2 == 0 else -1.0
			var o: Vector3 = (hq["node"] as Node3D).position + Vector3(0.0, float(hq["top"]) + cfg.whole_beam_base_bu, 0.0)
			var beam := {"pos": [o.x, -o.z, o.y], "lean": [cfg.whole_beam_lean_deg.x * s, cfg.whole_beam_lean_deg.y]}
			var node := NetrunShaderKit.beam_node(beam, cfg.a2_hq_look[st].get("beam", Color.WHITE), front_h)
			var m := node.material_override as ShaderMaterial
			m.set_shader_parameter(&"start_radius", cfg.whole_beam_start_r_bu)
			m.set_shader_parameter(&"end_radius", cfg.whole_beam_len_bu * tan(deg_to_rad(cfg.whole_beam_half_deg)))
			m.set_shader_parameter(&"emit", cfg.whole_beam_emit)
			node.name = "hq_beam_a2_%s" % st
			add_to_layer(&"sky", node)
			_hq_beams.append(node)
	for n in _hq_beams:
		n.visible = show
	# The netrun network decal (site rings, route lines) is a play overlay; the plate shows the city alone.
	var nl := layer(&"network")
	if nl != null:
		nl.visible = not whole_look
	if land != null:
		var vg := land.get_node_or_null(^"Vegetation") as Node3D
		if vg != null:
			vg.visible = whole_look
	if features != null:
		for nm: String in cfg.whole_hide_features:
			var fp := features.get_node_or_null(NodePath(nm)) as Node3D
			if fp != null:
				fp.visible = not whole_look
	var bl := layer(&"buildings")
	if bl != null:
		for ch in bl.get_children():
			var ln := ch.get_node_or_null(^"Lanes") as Node3D
			if ln != null:
				ln.visible = not whole_look
	# The street-lot piers, their lamp cubes and smears read as a comb of pins round the coast at the whole-city zoom.
	if water != null:
		for nm: String in cfg.whole_hide_water:
			var w := water.get_node_or_null(NodePath(nm)) as Node3D
			if w != null:
				w.visible = not whole_look
		# The tiled caustic net reads as a pool at the whole-city zoom.
		water.water_mat.set_shader_parameter(&"caustic_gain", cfg.water_caustic_gain * (cfg.whole_caustic_k if whole_look else 1.0))
		# ... and its day colours toward the plate's deep blue.
		var dd: Color = cfg.whole_water_deep_day if whole_look else cfg.water_deep_day
		var sd: Color = cfg.whole_water_shore_day if whole_look else cfg.water_shore_day
		water.water_mat.set_shader_parameter(&"deep_day", Vector3(dd.r, dd.g, dd.b))
		water.water_mat.set_shader_parameter(&"shore_day", Vector3(sd.r, sd.g, sd.b))
		# The void past the terrain reads as a square slab of sea; the plate's sea runs on to the horizon.
		water.water_mat.set_shader_parameter(&"vein_foam", cfg.whole_vein_foam if whole_look else 0.25)
		for k: String in cfg.whole_bed:
			water.water_mat.set_shader_parameter(StringName(k), cfg.whole_bed[k] if whole_look else (0.0 if k == "bed_k" else cfg.whole_bed[k]))
		var vd := water.get_node_or_null(^"Void") as MeshInstance3D
		if vd != null:
			vd.material_override = water.water_mat if whole_look else water.void_mat
		# The designer's water ruling: at the whole-city pose the sea is the seabed under one transparent plane.
		var pl := water.get_node_or_null(^"WaterPlane") as Node3D
		if pl != null:
			pl.visible = whole_look
			for nm: NodePath in [^"Sea", ^"Void"]:
				var sn := water.get_node_or_null(nm) as Node3D
				if sn != null:
					sn.visible = not whole_look
			water.plane_mat.set_shader_parameter(&"sun_dir", sun_dir())
			# The drowned quarter is water like the sea: the plane's bake covers it, so its own sheet goes.
			var dq := features.get_node_or_null(^"Drowned") as Node3D if features != null else null
			if dq != null:
				dq.visible = not whole_look


var _env: Environment
var _we: WorldEnvironment


# --- Picking API ------------------------------------------------------------------------------

## What is under pixel `p` of this viewport ({} until the model is built).
func pick(p: Vector2) -> Dictionary:
	if model == null or iso == null:
		return {}
	return model.pick_info(iso, p)


## The ground lot under pixel `p` (CITY-A2 step 2: on the model's terrain once it is built).
func lot_at(p: Vector2) -> Vector2i:
	var l := CityIsoCamera.world_to_lot(cfg, model.ground_point(iso, p) if model != null else iso.unproject(p, 0.0))
	return Vector2i(floori(l.x), floori(l.y))


## The pixel of world point `w`.
func project(w: Vector3) -> Vector2:
	return iso.project(w)


## The world point at `height` under pixel `p`.
func unproject(p: Vector2, height: float = 0.0) -> Vector3:
	return iso.unproject(p, height)


## The world point of lot point `lot` (lots, not lot centres) at `height` BU.
func lot_world(lot: Vector2, height: float = 0.0) -> Vector3:
	return CityIsoCamera.lot_to_world(cfg, lot, height)


## CITY-A2 step 2: the world point of lot point `lot` on the ground (the model's terrain; sea level before the model).
func ground_world(lot: Vector2) -> Vector3:
	return lot_world(lot, model.ground_at(lot) if model != null else 0.0)


## The tallest roof (BU) over lot `lot` (0 before the model is built).
func top_at(lot: Vector2i) -> float:
	return model.top_at(lot) if model != null else 0.0


## B-108 seam (art lane B; the city provides, the host draws): this city's stop positions for a host that draws its
## picture at `picture` (host px): the camera it is shown with now and its ground (sea level before the model).
func stop_seam(picture: Rect2) -> CityStopSeam:
	return CityStopSeam.make(cfg, iso, model.ground_at if model != null else Callable(), picture)


# --- Camera -----------------------------------------------------------------------------------

## Points the camera (`cam`'s target and ortho; its viewport is this viewport's size) and
## applies the zoom's LOD, see-through band, lane glow and network look.
func set_iso(cam: CityIsoCamera) -> void:
	iso = cam.copy()
	iso.viewport = Vector2(size)
	if camera == null:
		return
	camera.global_transform = iso.transform()
	camera.size = iso.ortho
	if _post != null and art_look and cfg.corp_color_on and cfg.r6_look:
		_post.set_shader_parameter(&"ink_width", cfg.r6_ink_width * (0.6 + 160.0 / maxf(iso.ortho, 20.0)))  # round 28: the ink keeps its weight as the camera zooms
	if zoom_rules_on and _post != null and art_look and cfg.corp_color_on and cfg.r6_look:
		# ART zoom rules: a pixel stays a pixel (docs 5.4); the r43 formula below the District zone, so the City band is unchanged.
		var zppb := CityZoomLayers.focus_ppb(iso)
		_post.set_shader_parameter(&"ink_width", lerpf(cfg.r6_ink_width * (0.6 + 160.0 / maxf(iso.ortho, 20.0)), CityZoomRules.ink_width(cfg, zppb), CityZoomRules.above(cfg, 0, zppb)))
	_ground_cam.global_transform = camera.global_transform
	_ground_cam.size = iso.ortho
	if water != null:
		water.set_zoom(iso.ortho)  # NA-12 r3: the sea wall's coping widens with the zoom-out
	# Parity S-HQRUN: the DISPATCH canyon's HQ-run page looks down the street in perspective.
	for c: Camera3D in [camera, _ground_cam]:
		c.projection = Camera3D.PROJECTION_PERSPECTIVE if iso.perspective() else Camera3D.PROJECTION_ORTHOGONAL
		c.fov = iso.fov_deg if iso.perspective() else c.fov
		# PZ1: a narrow lens on a map-wide frame stands its eye far back (the jack's dive from the map's camera): the far plane
		# reaches past the city as the orthographic camera's does
		c.far = maxf(cfg.camera_far, iso.eye_distance() + cfg.camera_far - cfg.camera_distance) if iso.perspective() else cfg.camera_far
		if zoom_rules_on:
			# ART zoom rules: the street camera's near plane (0.25 BU) and vertical lens shift (frustum projection, size = width at the near plane).
			c.near = iso.near_bu if iso.near_bu > 0.0 else 1.0
			if iso.perspective() and iso.shift_y != 0.0:
				# Round 3 fix: the camera keeps its WIDTH (KEEP_WIDTH), so the frustum size is the frame WIDTH at the near plane (rounds 1-2 passed the height: the render was 1.8x zoomed, 22 degrees vertical,
				# and the frontage sat below the frame); the lens shift is a share of the frame HEIGHT.
				var fsz_w := 2.0 * c.near * tan(deg_to_rad(iso.fov_deg) * 0.5)
				c.projection = Camera3D.PROJECTION_FRUSTUM
				c.size = fsz_w
				c.frustum_offset = Vector2(0.0, iso.shift_y * fsz_w * float(size.y) / float(size.x))
	_post.set_shader_parameter("cam_distance", iso.eye_distance())
	if _sun != null and not whole_look:
		# PZ1: the sun's shadows reach as far past a far-back perspective eye as past the orthographic camera's
		_sun.directional_shadow_max_distance = cfg.camera_far * 0.5 + maxf(0.0, iso.eye_distance() - cfg.camera_distance) if iso.perspective() \
			else cfg.camera_far * 0.5
	var lod := view_lod(cfg, iso.ortho, band_lock)
	var op := CityLod.opacity(cfg, lod)
	# G1: under the grade the buildings are opaque (the plates are): no ground pass shows the roads through them.
	if CityGradeLook.opaque_buildings(int(quality.get("tier", 0))):
		op = 1.0
	var city := CityLod.city_share(cfg, lod)
	_post.set_shader_parameter("opacity", op)
	_post.set_shader_parameter("has_ground", op < 0.999)
	_ground_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if op < 0.999 and not covered else SubViewport.UPDATE_DISABLED
	_post.set_shader_parameter("ortho", iso.ortho)
	_post.set_shader_parameter("ink_alpha", cfg.ink_alpha_near if iso.ortho < cfg.car_far_above else cfg.ink_alpha_far)
	_post.set_shader_parameter("fog_city", city)
	_lane_mat.set_shader_parameter("lane_gain", lerpf(cfg.lane_glow_management, 1.0, city) * (cfg.hq_page_lane_k if not _compound_aaa.is_empty() else 1.0))  # the aaa2 page: the highways barely read (plate)
	_building_mat.set_shader_parameter("detail", CityLod.detail(cfg, iso.ortho))
	for m in [_net_mat, _net_xray_mat]:
		(m as ShaderMaterial).set_shader_parameter("bu_per_px", iso.bu_per_px())
		(m as ShaderMaterial).set_shader_parameter("city_share", city)
	_net_xray_mat.set_shader_parameter("strength", lerpf(1.0, cfg.net_xray, city))
	var props_on := iso.ortho <= cfg.roof_props_below
	if props_on != _props_on:
		_props_on = props_on
		for key: Vector2i in _chunks:
			for mi: MultiMeshInstance3D in _chunks[key].get("props", []):
				mi.visible = _props_on and not _prop_hidden(mi)
	var lod_now := building_lod_lock if building_lod_lock >= 0 else CityLod.building_lod(cfg, iso.ortho, building_lod)
	if lod_now != building_lod:
		building_lod = lod_now
		_apply_building_lod()
		building_lod_changed.emit(building_lod)
	var band_now := band_lock if band_lock >= 0 else CityLod.band(cfg, iso.ortho, band)
	if band_now != band:
		band = band_now
		band_changed.emit(band)
	if zoom_layers_on and not zoom_rules_on and iso.perspective() and _post != null and art_look and cfg.corp_color_on and cfg.r6_look:
		_post.set_shader_parameter(&"ink_width", cfg.r6_ink_width * cfg.zl_ink_persp)  # art/netrun-zoom: a low perspective camera keeps a fine ink line
	if zoom_layers != null:
		zoom_layers.sync(iso)
	if zoom_street != null:
		zoom_street.sync(iso)
	camera_changed.emit(iso)


## The zoom level the look follows at `ortho` for a host holding band `lock` (-1: none):
## the Grid is solid at any zoom; ART-7 7w: a page holding the netrun (or raid) band is
## see-through at any player zoom (bible 4.1 translucency rule).
static func view_lod(c: CityConfig, ortho: float, lock: int) -> float:
	var lod := CityIsoCamera.lod_of(c, ortho)
	if lock == CityLod.Band.GRID:
		return maxf(lod, c.see_through_lod_to)
	if lock == CityLod.Band.NETRUN or lock == CityLod.Band.RAID:
		return minf(lod, c.see_through_lod_from)
	return lod


## Resizes the viewport (and the ground pass) to `px` and keeps the camera's frame.
func set_view_size(px: Vector2i) -> void:
	px = px.max(Vector2i(2, 2))
	if px == size:
		return
	size = px
	if _ground_vp != null:
		_ground_vp.size = (Vector2(px) * cfg.ground_pass_scale).max(Vector2(2, 2))
	if iso != null:
		set_iso(iso)


# --- Network decal ----------------------------------------------------------------------------

## Shows network `d` on the ground (null: none). Read-only data (CityNetworkData).
func set_network(d: CityNetworkData) -> void:
	network = d
	if _net_mi == null:
		return
	var on := d != null and (not d.nodes.is_empty() or not d.segments.is_empty())
	_net_mi.visible = on
	_net_xray_mi.visible = on
	if not on:
		return
	var nodes_tex := ImageTexture.create_from_image(d.node_image(cfg.net_nodes_max))
	var segs_tex := ImageTexture.create_from_image(d.segment_image(cfg.net_points_max))
	for m in [_net_mat, _net_xray_mat]:
		var sm := m as ShaderMaterial
		sm.set_shader_parameter("nodes_tex", nodes_tex)
		sm.set_shader_parameter("segs_tex", segs_tex)
		sm.set_shader_parameter("node_count", mini(d.nodes.size(), cfg.net_nodes_max))
		sm.set_shader_parameter("seg_count", mini(d.segments.size(), cfg.net_points_max))
	var b := d.bounds().grow(NET_MARGIN_BU)
	var pm: Mesh = null
	var at := Vector3(b.get_center().x, cfg.lane_stroke_bu, b.get_center().y)
	if model != null and model.terrain != null:
		# CITY-A2 step 2: the decal follows the hills (its shader reads world X/Z).
		pm = CityMeshKit.terrain_plane(cfg, b, model.terrain, cfg.lane_stroke_bu + cfg.net_terrain_lift_bu, cfg.lot_bu)
		at = Vector3.ZERO
	else:
		var plane := PlaneMesh.new()
		plane.size = b.size
		pm = plane
	_net_mi.mesh = pm
	_net_xray_mi.mesh = pm
	_net_mi.position = at
	_net_xray_mi.position = at


# --- Ambient (pause, reduce effects / motion) -----------------------------------------------

func _sync_ambient() -> void:
	var live := not covered and _focused and not Settings.reduce_effects and not Settings.reduce_motion and not zr_freeze
	var s := 1.0 if live else 0.0
	if _post != null:
		_post.set_shader_parameter("time_scale", s)
		_net_mat.set_shader_parameter("time_scale", s)
		_net_xray_mat.set_shader_parameter("time_scale", s)
	if water != null:
		water.set_time_scale(s)
	if not is_equal_approx(s, ambient_scale):
		ambient_scale = s
		ambient_changed.emit(s)
	var hp := host_paused()
	if hp != _host_paused:
		_host_paused = hp
		host_pause_changed.emit(hp)


## PERF5g: a city a room's board covers (the fight, the reward) draws one frame in `n` (1: every frame). The picture between
## stays the last render, as when `covered`. Restores the always-on mode at 1. RenderStep.FROZEN draws once, then holds.
func set_render_step(n: int) -> void:
	n = maxi(n, RenderStep.FROZEN)
	if n == _render_step:
		return
	_render_step = n
	_render_start = Engine.get_frames_drawn()
	var hooked := RenderingServer.frame_pre_draw.is_connected(_step_render)
	if n != 1 and not hooked:
		RenderingServer.frame_pre_draw.connect(_step_render)
	elif n == 1 and hooked:
		RenderingServer.frame_pre_draw.disconnect(_step_render)
		_sync_update()


## LIFE1: true while the motion overlay (the live moving lights over the held picture) is on.
func life_overlay_on() -> bool:
	return _life_vp != null


## LIFE1: the overlay's picture (additive over the held one), null while it is off.
func life_texture() -> ViewportTexture:
	return _life_vp.get_texture() if _life_vp != null else null


## LIFE1: the geometry under the motion groups (the nodes that carry the life bit while the overlay is on).
func life_nodes() -> Array[GeometryInstance3D]:
	var out: Array[GeometryInstance3D] = []
	for g: String in cfg.life_groups:
		var holder: Node = _layers.get(StringName(g))
		if holder == null:
			continue
		# the motion layers' group nodes inside the scene layer (the layer also holds the city's own static dressing)
		for c: Node in holder.get_children():
			if c.has_meta(CityMotionLayers.LIFE_META):
				_collect_geo(c, out)
	return out


static func _collect_geo(n: Node, out: Array[GeometryInstance3D]) -> void:
	if n is GeometryInstance3D:
		out.append(n as GeometryInstance3D)
	for c: Node in n.get_children():
		_collect_geo(c, out)


## LIFE1: the motion groups draw into a second viewport (same world, same camera, black ground, only render layer
## `life_layer_bit`) instead of the city's own picture, which holds without them. Off puts the nodes back on their layers.
func set_life_overlay(on: bool) -> void:
	if on == (_life_vp != null):
		return
	if not on:
		if RenderingServer.frame_pre_draw.is_connected(_life_sync):
			RenderingServer.frame_pre_draw.disconnect(_life_sync)
		for k: Variant in _life_saved:
			if is_instance_valid(k):
				(k as GeometryInstance3D).layers = int(_life_saved[k])
		_life_saved.clear()
		_life_vp.queue_free()
		_life_vp = null
		_life_cam = null
		if _life_matte != null:
			_life_matte.clear()
			_life_matte = null
		_life_street(false)
		return
	var bit: int = cfg.life_layer_bit
	for n: GeometryInstance3D in life_nodes():
		_life_saved[n] = n.layers
		n.layers = 1 << (bit - 1)
	_life_vp = SubViewport.new()
	_life_vp.name = "LifeOverlay"
	_life_vp.own_world_3d = false  # an own world would be a copy; assigning a world to a viewport that is not a child is ignored
	_life_vp.msaa_3d = Viewport.MSAA_DISABLED
	_life_vp.handle_input_locally = false
	_life_vp.gui_disable_input = true
	_life_vp.size = (Vector2(size) * cfg.life_scale).max(Vector2(2, 2))
	_life_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	_life_cam = Camera3D.new()
	_life_cam.environment = env
	_life_cam.cull_mask = 1 << (bit - 1)
	_life_vp.add_child(_life_cam)
	add_child(_life_vp)  # a child viewport with no world of its own draws its parent's world (the same motion nodes)
	_life_cam.current = true
	_life_sync()
	RenderingServer.frame_pre_draw.connect(_life_sync)
	_life_street(true)
	if cfg.life_matte_on:
		_life_matte = CityLifeMatte.new()
		_life_matte.build(self, _life_cam, bit)


## LIFE2: the street's own traffic and sky-lane rules give way under a board (their cars draw in the overlay), and the city's own
## camera leaves the life bit out (the held picture never carries the matte or the cars). Back on the street: the rules again.
func _life_street(on: bool) -> void:
	if camera != null:
		camera.cull_mask = (camera.cull_mask & ~(1 << (cfg.life_layer_bit - 1))) if on else (camera.cull_mask | (1 << (cfg.life_layer_bit - 1)))
	var cm: Node = find_child("CityMotion", false, false)
	if cm != null and cm.get("layers") != null:
		(cm.get("layers") as CityMotionLayers).set_under_board(on)
	if zoom_street != null:
		zoom_street.resync_cars()


func _life_sync() -> void:
	if _life_cam == null or camera == null or not camera.is_inside_tree() or not _life_cam.is_inside_tree():
		return
	var mask: int = 1 << (cfg.life_layer_bit - 1)
	for n: GeometryInstance3D in life_nodes():  # nodes the layers built since the overlay went on join it
		if not _life_saved.has(n):
			_life_saved[n] = n.layers
			n.layers = mask
	_life_cam.projection = camera.projection
	_life_cam.keep_aspect = camera.keep_aspect
	_life_cam.size = camera.size
	_life_cam.fov = camera.fov
	_life_cam.near = camera.near
	_life_cam.far = camera.far
	_life_cam.h_offset = camera.h_offset
	_life_cam.v_offset = camera.v_offset
	_life_cam.frustum_offset = camera.frustum_offset
	_life_cam.global_transform = life_pose(camera.global_transform)
	if _life_matte != null and _life_matte.built_at != _life_cam.global_transform:  # the camera moved (the dock move): the matte follows its frustum
		_life_matte.build(self, _life_cam, cfg.life_layer_bit)


## LIFE2: the overlay camera's pose for the city camera's `t`: the docked pose stands against a building wall with no street in
## frame, so the overlay looks at the same focus from `life_cam_lift_bu` higher (the street and the lanes between the buildings
## come into frame; the held picture behind the board's blur is abstract). 0: the city camera's own pose.
func life_pose(t: Transform3D) -> Transform3D:
	if cfg.life_cam_lift_bu <= 0.0:
		return t
	var focus: Vector3 = t.origin - t.basis.z * cfg.life_cam_focus_bu
	var o: Vector3 = t.origin + Vector3.UP * cfg.life_cam_lift_bu
	return Transform3D(Basis.looking_at(focus - o, Vector3.UP), o)


func _step_render() -> void:
	if covered:
		return
	render_target_update_mode = SubViewport.UPDATE_ONCE if RenderStep.draws(_render_step, _render_start, Engine.get_frames_drawn()) else SubViewport.UPDATE_DISABLED


func _sync_update() -> void:
	render_target_update_mode = SubViewport.UPDATE_DISABLED if covered else SubViewport.UPDATE_ALWAYS
	if iso != null and camera != null:
		set_iso(iso)


# --- Building ---------------------------------------------------------------------------------

func _build_scene() -> void:
	var env := Environment.new()
	_env = env
	env.background_mode = Environment.BG_COLOR
	env.background_color = cfg.sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.glow_enabled = false
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	_we = we
	_sun = DirectionalLight3D.new()
	add_child(_sun)
	_sun.look_at_from_position(Vector3.ZERO, -cfg.to_light, Vector3.UP)
	_sun.shadow_enabled = quality["shadows"]
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_sun.directional_shadow_max_distance = cfg.camera_far * 0.5
	if can_render():
		RenderingServer.directional_shadow_atlas_set_size(int(quality["shadow_size"]), true)
	scaling_3d_scale = float(quality["render_scale"])
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.near = 1.0
	camera.far = cfg.camera_far
	add_child(camera)
	camera.current = true
	_ground_vp = SubViewport.new()
	_ground_vp.name = "GroundPass"
	_ground_vp.size = (Vector2(size) * cfg.ground_pass_scale).max(Vector2(2, 2))
	_ground_vp.scaling_3d_scale = float(quality["render_scale"])
	add_child(_ground_vp)
	_ground_cam = Camera3D.new()
	_ground_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_ground_cam.keep_aspect = Camera3D.KEEP_WIDTH
	_ground_cam.near = 1.0
	_ground_cam.far = cfg.camera_far
	_ground_cam.cull_mask = 1 << (GROUND_LAYER - 1)
	var genv := Environment.new()
	genv.background_mode = Environment.BG_COLOR
	genv.background_color = cfg.sky
	genv.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	genv.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	_ground_cam.environment = genv
	_ground_vp.add_child(_ground_cam)
	_ground_cam.current = true
	_building_mat = CityMaterials.building(cfg, _inks)
	_ground_mat = CityMaterials.ground(cfg, false)
	_lane_mat = CityMaterials.ground(cfg, true)
	var outer := MeshInstance3D.new()
	outer.name = "OuterGround"
	# The ground shader takes its colour from the vertices (asphalt).
	var h := OUTER_GROUND_BU * 0.5
	outer.mesh = CityMeshKit.ground_mesh_of(cfg, Rect2(-h, -h, OUTER_GROUND_BU, OUTER_GROUND_BU), [], [])
	outer.position = Vector3(0, -0.05, 0)
	var om := CityMaterials.ground(cfg, false)
	om.set_shader_parameter(&"band_soft", cfg.outer_land_band_soft)
	outer.set_instance_shader_parameter(&"class_rough", CityGradeLook.outer_class())
	_outer_mat = om
	outer.material_override = om
	outer.layers = (1 << (WORLD_LAYER - 1)) | (1 << (GROUND_LAYER - 1))
	outer.visible = _outer_ground_on  # B2: a street-level close-up hides it (show_outer_ground)
	layer(&"ground").add_child(outer)
	_post = CityMaterials.post(cfg, quality, _ground_vp.get_texture())
	if art_look and cfg.corp_color_on and cfg.r6_look:
		_post.set_shader_parameter(&"g1_level", cfg.r6_grade_level)  # round 28: the cel + ink post, no realism grade
	_post.set_shader_parameter(&"g1_finish_2d", finish_2d)
	var qm := QuadMesh.new()
	qm.size = Vector2(2, 2)
	var post_mi := MeshInstance3D.new()
	post_mi.name = "Post"
	post_mi.mesh = qm
	post_mi.material_override = _post
	post_mi.extra_cull_margin = 16384.0
	post_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	post_mi.layers = 1 << (WORLD_LAYER - 1)
	camera.add_child(post_mi)
	post_mi.position = Vector3(0, 0, -10)
	_net_mat = CityMaterials.network(cfg, false)
	_net_xray_mat = CityMaterials.network(cfg, true)
	_net_mi = MeshInstance3D.new()
	_net_mi.name = "NetworkDecal"
	_net_mi.material_override = _net_mat
	_net_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_net_mi.layers = (1 << (WORLD_LAYER - 1)) | (1 << (GROUND_LAYER - 1))
	_net_mi.visible = false
	layer(&"network").add_child(_net_mi)
	_net_xray_mi = MeshInstance3D.new()
	_net_xray_mi.name = "NetworkXray"
	_net_xray_mi.material_override = _net_xray_mat
	_net_xray_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_net_xray_mi.layers = 1 << (WORLD_LAYER - 1)
	_net_xray_mi.visible = false
	layer(&"network").add_child(_net_xray_mi)
	_veil_mi = MeshInstance3D.new()
	_veil_mi.name = "MapVeil"
	var vq := QuadMesh.new()
	vq.size = Vector2(2, 2)
	_veil_mi.mesh = vq
	_veil_mi.material_override = CityMaterials.map_veil(cfg)
	_veil_mi.extra_cull_margin = 16384.0
	_veil_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_veil_mi.layers = 1 << (WORLD_LAYER - 1)
	camera.add_child(_veil_mi)
	_veil_mi.position = Vector3(0, 0, -10)
	_sync_map_mode()
	if network != null:
		set_network(network)


# --- Map mode (S-MAPVIEW) --------------------------------------------------------------------

## True when a host holding view band `lock` (CityLod.Band; -1 none) shows the city as a map:
## the raid's pages (and the HQ, which is the raid view) hold RAID, the netrun route NETRUN.
static func map_band(c: CityConfig, lock: int) -> bool:
	return c.map_mode_on and (lock == CityLod.Band.RAID or lock == CityLod.Band.NETRUN)


func _sync_map_mode() -> void:
	map_mode = map_band(cfg, band_lock)
	if _post == null:
		return
	_post.set_shader_parameter(&"map_on", map_mode)
	# B3 (review D14): the netrun route keeps the city's hue (its own saturation and contrast, no
	# veil); the raid view keeps round 40's grade.
	var g := map_grade(cfg, band_lock)
	_post.set_shader_parameter(&"map_saturation", g["saturation"])
	_post.set_shader_parameter(&"map_contrast", g["contrast"])
	# G1: the graded raid city replaces the map greying and its veil.
	var graded: bool = CityGradeLook.active(int(quality.get("tier", 0)))
	_veil_mi.visible = map_mode and bool(g["veil"]) and not graded
	for m in [_net_mat, _net_xray_mat]:
		(m as ShaderMaterial).set_shader_parameter(&"halo", cfg.net_halo * (cfg.map_net_halo if map_mode or ring_halos else 1.0))
		# B3 (D5): no glow discs under the map's nodes, a thin halo ring round each instead.
		(m as ShaderMaterial).set_shader_parameter(&"node_discs", not (map_mode or ring_halos))
		(m as ShaderMaterial).set_shader_parameter(&"node_halo_px", cfg.map_node_halo_px)
		(m as ShaderMaterial).set_shader_parameter(&"node_halo_alpha", cfg.map_node_halo_alpha)


## B3 (review D14): the map mode's grade for a host holding band `lock`: {"saturation",
## "contrast", "veil": bool}. The netrun route keeps the hue (`netrun_map_*`); the raid view
## (and any other map band) has round 40's (`map_*`, with the veil).
static func map_grade(c: CityConfig, lock: int) -> Dictionary:
	if lock == CityLod.Band.NETRUN:
		return {"saturation": c.netrun_map_saturation, "contrast": c.netrun_map_contrast, "veil": c.netrun_map_veil}
	return {"saturation": c.map_saturation, "contrast": c.map_contrast, "veil": true}


## The map mode's look as the post and the veil hold it (tests: "map_on", "veil", "halo",
## "saturation", "contrast").
func map_look() -> Dictionary:
	if _post == null:
		return {}
	return {"map_on": bool(_post.get_shader_parameter(&"map_on")), "veil": _veil_mi.visible,
		"halo": float(_net_mat.get_shader_parameter(&"halo")), "saturation": float(_post.get_shader_parameter(&"map_saturation")),
		"contrast": float(_post.get_shader_parameter(&"map_contrast")), "node_discs": bool(_net_mat.get_shader_parameter(&"node_discs"))}


## The colour a city pixel shows in map mode (CPU mirror of city_post's map step and the veil,
## for the contrast checks): `display` is the post's graded display (sRGB) value; the result is
## the display value on screen once the veil (when the band has one) is blended over it (in
## linear, as the renderer blends). `lock`: the band the host holds (B3: the netrun's grade).
static func map_graded(c: CityConfig, display: Color, lock: int = CityLod.Band.RAID) -> Color:
	var g := map_grade(c, lock)
	var v := Vector3(display.r, display.g, display.b)
	var grey := v.dot(Vector3(0.2126, 0.7152, 0.0722))
	v = Vector3(grey, grey, grey).lerp(v, float(g["saturation"]))
	var mid := Vector3(c.map_mid, c.map_mid, c.map_mid)
	v = (mid + (v - mid) * float(g["contrast"])).clamp(Vector3.ZERO, Vector3.ONE)
	var lin := Color(v.x, v.y, v.z).srgb_to_linear()
	if not bool(g["veil"]):
		return lin.linear_to_srgb()
	var veil := c.map_veil.srgb_to_linear()
	return lin.lerp(veil, c.map_veil_alpha).linear_to_srgb()


## Uses model `m` (tests and tools: a part of the city; before or after entering the tree).
func use_model(m: CityModel) -> void:
	model = m
	if camera != null:
		_on_model(m)


func _start_model() -> void:
	var m := CityModel.shared_if_built(cfg, city_seed)
	if m != null:
		_on_model(m)
		return
	prefetch_model(cfg, city_seed)
	set_process(true)


## PERF2: starts the shared model of `p_cfg` and `p_seed` on worker threads (the layout recordings as a group task, then the
## layout rules; advance_model_job lands it) unless it is built or building. A view, or the title for the next campaign's city.
## `urgent` false (the title's prefetch): the recordings take all the worker threads but PREFETCH_FREE_THREADS, so the engine's own
## worker tasks are not queued behind them (a ~3 s title stall with every thread taken).
static func prefetch_model(p_cfg: CityConfig, p_seed: int, urgent: bool = true) -> void:
	if CityModel.shared_if_built(p_cfg, p_seed) != null:
		return
	var k := "%s|%d" % [p_cfg.resource_path, p_seed]
	if _jobs.has(k):
		return
	var keys := CityModel.chunk_keys(p_cfg, p_cfg.city_rect)
	var recs: Array[CityLayoutRecorder] = []
	var rects: Array[Rect2i] = []
	for key in keys:
		recs.append(CityModel.recorder(p_seed))
		rects.append(CityModel.chunk_rect(p_cfg, key))
	var threads := -1 if urgent else maxi(1, OS.get_processor_count() - PREFETCH_FREE_THREADS)
	var task := WorkerThreadPool.add_group_task(func(i: int) -> void: FirstRun.run(&"city record", func(k: int) -> void: recs[k].record(rects[k]), i), keys.size(), threads, true,
		"CityModel")
	_jobs[k] = {"task": task, "recs": recs, "keys": keys, "rects": rects, "urgent": urgent}


## PERF2: the worker threads a prefetch leaves to the engine.
const PREFETCH_FREE_THREADS := 2


## PERF2: true while a worker build of this model runs (prefetch_model).
static func model_job_running(p_cfg: CityConfig, p_seed: int) -> bool:
	return _jobs.has("%s|%d" % [p_cfg.resource_path, p_seed])


## PERF2: moves the worker build of this model on by the steps that have finished (main thread): the recordings become a model
## and its rules task starts; the rules land and the model is kept shared. Returns the shared model once built, else null.
## `block`: waits for each step instead (join_model).
static func advance_model_job(p_cfg: CityConfig, p_seed: int, block: bool = false) -> CityModel:
	var m := CityModel.shared_if_built(p_cfg, p_seed)
	if m != null:
		return m
	var k := "%s|%d" % [p_cfg.resource_path, p_seed]
	var job: Dictionary = _jobs.get(k, {})
	if job.is_empty():
		return null
	if job.has("assemble_task"):
		# Stage 2 (PERF3: on a worker, was the main thread's ~0.5 s): the chunks' recordings joined into the model, then the layout
		# rules; the city appears when they land.
		if not block and not WorkerThreadPool.is_task_completed(int(job["assemble_task"])):
			return null
		WorkerThreadPool.wait_for_task_completion(int(job["assemble_task"]))
		_jobs.erase(k)
		var out: Dictionary = job["out"]
		m = out["model"]
		var rules: Dictionary = out["rules"]
		if not rules.is_empty():
			m.ruled_parts = CityLayoutRuler.land_job(m, rules)
		CityModel.keep_shared(m)
		return m
	if not block and not WorkerThreadPool.is_group_task_completed(int(job["task"])):
		return null
	WorkerThreadPool.wait_for_group_task_completion(int(job["task"]))
	var recs: Array[CityLayoutRecorder] = job["recs"]
	var keys: Array[Vector2i] = job["keys"]
	var rects: Array[Rect2i] = job["rects"]
	var res := {}
	var corps: Variant = CityModel.layout_corps()  # the content registry is read here, never on the worker
	_jobs[k] = {"out": res, "assemble_task": WorkerThreadPool.add_task(
		func() -> void: _assemble_model(p_cfg, p_seed, recs, keys, rects, corps, res), true, "CityModelAssemble")}
	return advance_model_job(p_cfg, p_seed, block) if block else null


## PERF3 (a worker): the recorded chunks joined into seed `p_seed`'s model and its layout rules run; `out` gets {model, rules}
## (rules {} when the model has none to run). The main thread lands the rules (advance_model_job).
static func _assemble_model(p_cfg: CityConfig, p_seed: int, recs: Array[CityLayoutRecorder], keys: Array[Vector2i],
		rects: Array[Rect2i], corps: Variant, out: Dictionary) -> void:
	var m := CityModel.new()
	m.cfg = p_cfg
	m.city_seed = p_seed
	for i in keys.size():
		m.add_recording(keys[i], rects[i], recs[i])
	m.finish(true)
	var rules := m.layout_rules_job_for(corps)
	if not rules.is_empty():
		CityLayoutRuler.run_job(rules)
	out["rules"] = rules
	out["model"] = m


## PERF2: the worker build of this model finished on this thread (waits for its steps); null when none runs and none is built.
static func join_model(p_cfg: CityConfig, p_seed: int) -> CityModel:
	return advance_model_job(p_cfg, p_seed, true)


func _process(_delta: float) -> void:
	if model == null:
		_poll_model()
		return
	if not _stage_steps.is_empty():
		_run_stage()  # PERF3: the model's arrival, a few steps a frame
		return
	_poll_prewarm()
	if not _neon_job.is_empty():
		_join_neon_job(true, false)  # PERF2: the map's neon plan landed: its meshes now
	if not _neon_build.is_empty():
		_join_neon_build(false)  # PERF4: the neon meshes' arrays landed
	var n := 0
	while not _pending.is_empty() and n < CHUNKS_PER_FRAME and not hold_chunks:
		var next := _next_chunk_index()
		if next < 0:
			break  # the workers have not built any waiting chunk's geometry yet: a frame without a hitch
		_build_chunk(_pending.pop_at(next))
		n += 1
	# RV5: outlines asked for before their chunks were built are made as the chunks arrive
	if n > 0 and _holo_outline_short:
		_rebuild_holo_outlines()
	if _pending.is_empty() and not _merge_dirty.is_empty():
		_merge_some()  # PERF2: the block merge, once every chunk is built
		if not _merge_dirty.is_empty():
			return
	elif not _merge_dirty.is_empty():
		_merge_some(true)  # PERF4: blocks whose chunks are all in merge while the rest still arrive (the map back from a quick netrun)
	if _merge_only and _neon_job.is_empty() and _neon_build.is_empty():
		_merge_only = false
		set_process(false)
		return
	if _pending.is_empty() and _sea_wait == null and _land_wait == null and _neon_job.is_empty() and _neon_build.is_empty():
		set_process(false)
		model_ready.emit()


## Jack-in prewarm: the index in `_pending` of the next chunk to build: the first whose geometry the worker threads have built,
## or the first when no worker job is running for this city (the chunk then builds its own); -1 when the workers have none ready.
func _next_chunk_index() -> int:
	if model == null or not CityChunkGeometry.caches(cfg, model) or not CityChunkGeometry.building(cfg, model.city_seed):
		return 0
	return CityChunkGeometry.first_ready(cfg, model, _pending)  # PERF3: one lock, no key strings


func _poll_model() -> void:
	var m := advance_model_job(cfg, city_seed)
	if m != null:
		_on_model(m)


## Takes model `m` and queues its chunks, nearest the camera first.
func _on_model(m: CityModel) -> void:
	model = m
	if zoom_layers != null:
		zoom_layers.queue_free()
		zoom_layers = null
	if zoom_street != null:
		zoom_street.queue_free()
		zoom_street = null
	if cfg.zoom_rules_on:
		zoom_rules_on = true
	if cfg.zoom_layers_on:
		zoom_layers_on = true
	for key: Vector2i in _chunks.keys():
		_free_chunk(key)
	var steps: Array[Callable] = [_build_pockets.bind(m), _build_wall_skip.bind(m), _prep_model_look.bind(m)]
	if can_render():
		steps.append(place_landmarks)
	steps.append_array([_build_water.bind(m), _build_land.bind(m), _build_features.bind(m), _build_facades, _build_terrain_tex.bind(m),
		_build_lamps.bind(m), _build_neon.bind(m), (_build_park_dress_step if staged_build and can_render() else _build_park_dress).bind(m),
		_finish_model.bind(m)])
	if staged_build and can_render():
		steps.push_front(_products_landed.bind(m))  # PERF3: a staged view waits a frame at a time, never blocks
	_stage_steps.clear()
	if staged_build and can_render():
		_stage_steps = steps  # PERF3: run from _process, under a time budget a frame
		set_process(true)
		return
	for st: Callable in steps:
		st.call()


## PERF3 (designer 2026-11-23: "a seamless looking and feeling game"): with staged_build on (the map and the netrun street), the
## steps a model's arrival takes (pockets, wall skips, landmarks, water, land, road features, facades, terrain, lamps, neon, park
## dress, then the chunk queue) run from _process, as many a frame as fit in CityConfig.stage_budget_ms (one at least), instead of
## all in the frame the model lands (the first map open froze ~4 s). Off: all in the call, as before.
var staged_build: bool = false
## PERF6: true while the city is about to be hidden (the map under the jack-in): its waiting chunks are not built (the street
## and the zoom behind it need the frames); they go on when it is shown again.
var hold_chunks: bool = false
var _stage_steps: Array[Callable] = []


## Runs the waiting arrival steps that fit in this frame's budget (at least one).
func _run_stage() -> void:
	var t0 := Time.get_ticks_usec()
	while not _stage_steps.is_empty():
		var st: Callable = _stage_steps[0]
		var r: Variant = st.call()
		if r is bool and not r:
			break  # the step waits on a worker: again next frame
		_stage_steps.pop_front()
		if float(Time.get_ticks_usec() - t0) >= cfg.stage_budget_ms * 1000.0:
			break


## PERF3 (a staged step): true once no product of `m`, nor its facade specs or road features, is still being made on a worker
## (the finished products are joined; the facade and features are joined by their own steps, done by then).
func _products_landed(m: CityModel) -> bool:
	var pre := _model_key(cfg, m) + "|"
	var waiting := false
	var fk: String = "%d|%d" % [m.city_seed, m.prisms.size()]
	if _facade_jobs.has(fk) and not WorkerThreadPool.is_task_completed(int(_facade_jobs[fk]["task"])):
		waiting = true
	if not CityA2Features.job_done(cfg, CityPlan.for_seed(m.city_seed)):
		waiting = true
	for k: String in _product_jobs.keys():
		if k.begins_with(pre):
			if WorkerThreadPool.is_task_completed(int(_product_jobs[k]["task"])):
				_join_product(k)
			else:
				waiting = true
	return not waiting


## True while the model's arrival steps still run (staged_build).
func staging() -> bool:
	return not _stage_steps.is_empty()


func _prep_model_look(m: CityModel) -> void:
	if art_look:
		CityCorpColor.prepare(cfg, m.hqs, m.prisms, m.city_seed)
		CityCorpColor.traffic = CityTrafficCorp.make(cfg, m.hqs, m.city_seed) if cfg.traffic_corp_colour_on else null
	else:
		CityCorpColor.kinds.clear()
		CityCorpColor.traffic = null
	_inks = CityMeshKit.ink_palette(m.prisms)
	CityMaterials.set_inks(_building_mat, _inks)
	if iso != null:
		set_iso(iso)


## The last arrival step: the chunk queue (nearest the camera first), the zoom layers and rules, the network decal, the facade
## and field textures; headless, model_ready at once.
func _finish_model(m: CityModel) -> void:
	if can_render():
		CityChunkGeometry.start(cfg, m)  # jack-in prewarm: every chunk's ground, parks and lanes on worker threads
	_apply_zoom_layers()
	_apply_zoom_rules()
	if network != null and m.terrain != null:
		set_network(network)  # CITY-A2 step 2: the decal now follows the model's terrain
	_pending = m.keys()
	_merge_only = false
	var at := chunk_focus if chunk_focus != Vector2.INF else (Vector2(iso.target.x, iso.target.z) if iso != null else Vector2.ZERO)
	var dist := {}  # PERF1/2: each chunk's distance once (the sort asked twice per compare)
	for ck: Vector2i in _pending:
		dist[ck] = _chunk_centre(ck).distance_squared_to(at)
	_pending.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var da: float = dist[a]
		var db: float = dist[b]
		if not is_equal_approx(da, db):
			return da < db
		return a.y < b.y if a.y != b.y else a.x < b.x)
	_build_facade()
	_build_bfields()
	if not can_render():
		# Headless: the model answers picking; nothing is drawn.
		_pending.clear()
		model_ready.emit()
		return
	set_process(true)


## PZ1c: the point the chunk queue is ordered from when set (Vector2.INF: the camera's target).
var chunk_focus: Vector2 = Vector2.INF


## PZ1c: the waiting chunks re-queued nearest world X/Z point `at` first (the jack's dive: the street's surroundings are built
## before the far city, so the picture under the map's dissolve is the dense city round the lot, not a scatter).
func prioritize_chunks(at: Vector2) -> void:
	chunk_focus = at
	var dist := {}
	for ck: Vector2i in _pending:
		dist[ck] = _chunk_centre(ck).distance_squared_to(at)
	_pending.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var da: float = dist[a]
		var db: float = dist[b]
		if not is_equal_approx(da, db):
			return da < db
		return a.y < b.y if a.y != b.y else a.x < b.x)


## ART per-zoom layers (art/netrun-zoom): the view switch (starts at CityConfig.zoom_layers_on, default off), the dressing node and the shader switch of the building material.
## View only: no game state is read or written. With the switch off the building shader's zl_on stays 0 and no node exists, so every existing view is unchanged.
var zoom_layers_on: bool = false
## PERF3: the zoom dress (CityZoomDress) plans its street frontage on a worker (the netrun street sets it); off: in the call.
var zoom_async: bool = false
var zoom_layers: CityZoomLayers = null


## Switches the per-zoom detail layers on or off at runtime (a capture or a settings toggle).
func set_zoom_layers(on: bool) -> void:
	zoom_layers_on = on
	_apply_zoom_layers()
	if iso != null:
		set_iso(iso)


func _apply_zoom_layers() -> void:
	if _building_mat != null:
		_building_mat.set_shader_parameter(&"zl_on", 1.0 if zoom_layers_on else 0.0)
		_building_mat.set_shader_parameter(&"zl_win_ppb", cfg.zl_win_ppb)
		_building_mat.set_shader_parameter(&"zl_win_grow", cfg.zl_win_grow)
		_building_mat.set_shader_parameter(&"zl_win_calm", cfg.zl_win_calm)
		_building_mat.set_shader_parameter(&"zl_pane_mullion", cfg.zl_pane_mullion)
		_building_mat.set_shader_parameter(&"zl_win_lit", cfg.zl_win_lit)
		_building_mat.set_shader_parameter(&"zl_win_low", cfg.zl_win_low)
	if zoom_layers_on and zoom_layers == null and model != null and can_render():
		zoom_layers = CityZoomLayers.new()
		add_child(zoom_layers)
		zoom_layers.setup(self)
	elif not zoom_layers_on and zoom_layers != null:
		zoom_layers.queue_free()
		zoom_layers = null



## ART zoom rules (art/netrun-zoom round 1, docs ZOOM_RULES.md): the view switch (starts at CityConfig.zoom_rules_on, default off). View only. Off: no node, every zr uniform 0, the
## camera as before (r43 pixels). The prisms the rules hide (building, roof props and neon dropped) or flatten (props and neon dropped; the building is cut by its packed state).
var zoom_rules_on: bool = false
var zoom_street: CityZoomStreet = null
## A host's street light for the zoom rules' post look (CityZoomStreet.light; the Campaign B street, CityZoomToRun.dress); empty: the config's.
var zoom_light: Dictionary = {}
var zr_hidden: Dictionary = {}
var zr_flat: Dictionary = {}


## ART zoom rules round 2: deterministic capture. On: the post and water clocks, the motion layers (street cars included), the neon screens' rc_time (the global reduce_effects shader switch) and the
## ambient sky sway stand still, so two renders of one pose are bit-identical. Off (default) restores them. View only; nothing of the game state changes.
var zr_freeze: bool = false


## ART round 7: the neon sign flicker clock (CityZoomFlicker), made on first use; the City neon material and the street dressing register their shader materials with it.
var flicker: CityZoomFlicker = null


func flicker_clock() -> CityZoomFlicker:
	if flicker == null:
		flicker = CityZoomFlicker.new()
		add_child(flicker)
		flicker.setup(self)
	return flicker


func set_zoom_freeze(on: bool) -> void:
	zr_freeze = on
	CityMotionClock.frozen = on
	RenderingServer.global_shader_parameter_set(&"reduce_effects", 1.0 if (on or Settings.reduce_effects) else 0.0)
	_sync_ambient()


## Switches the street-level zoom rules on or off at runtime (a capture or a settings toggle).
func set_zoom_rules(on: bool) -> void:
	zoom_rules_on = on
	_apply_zoom_rules()
	if iso != null:
		set_iso(iso)


func _apply_zoom_rules() -> void:
	if cfg.zr_freeze and not zr_freeze:
		set_zoom_freeze(true)
	if _building_mat != null and not zoom_rules_on:
		CityZoomStreet.apply_building_uniforms(_building_mat, cfg, false)
	if zoom_rules_on and zoom_street == null and model != null and can_render():
		zoom_street = CityZoomStreet.new()
		add_child(zoom_street)
		zoom_street.setup(self)
	elif not zoom_rules_on and zoom_street != null:
		zoom_street.release()
		camera.near = 1.0
		_ground_cam.near = 1.0
		zoom_street.queue_free()
		zoom_street = null
		zr_set_skip({}, {})
		if _post != null:
			_post.set_shader_parameter(&"zr_on", 0.0)
			_post.set_shader_parameter(&"zr_k", Vector2.ZERO)


## Sets the prisms the zoom rules drop from the chunks (hidden: building, props, neon; flat: props and neon) and rebuilds the chunks and the neon mesh that hold a changed one.
func zr_set_skip(hidden: Dictionary, flat: Dictionary) -> void:
	if model == null:
		return
	var touched := {}
	for d: Dictionary in [hidden, flat, zr_hidden, zr_flat]:
		for n: int in d:
			var was := zr_hidden.has(n) or zr_flat.has(n)
			var now := hidden.has(n) or flat.has(n)
			if was != now or (zr_hidden.has(n) != hidden.has(n)):
				touched[model.prisms[n].get("chunk", Vector2i(-99999, -99999))] = true
	zr_hidden = hidden
	zr_flat = flat
	for key: Vector2i in touched:
		if _chunks.has(key):
			_free_chunk(key)
			_build_chunk(key)
	if not touched.is_empty():
		if neon_hold:
			_neon_held = true  # PZ1c: the dive's corridor drops the signs in the shader; one plan once it lands
		else:
			_neon_stale()


## PZ1c: true while the jack's dive plays: the hidden set changing step by step plans no neon (the corridor's cut drops the hidden
## buildings' signs, set_neon_cut); set false, a change held meanwhile plans it once.
var neon_hold: bool = false:
	set(v):
		neon_hold = v
		if not v and _neon_held:
			_neon_held = false
			if model != null:
				_neon_stale()
var _neon_held: bool = false


## PERF1: seconds the street camera's hidden set must hold before the neon is planned again for it. The set changes pose by pose
## while the camera moves (the jack-in's dive: seven whole-city plans of ~3 s each); the buildings hide at once, the neon follows
## once the set holds. 0 plans at every change.
const NEON_SETTLE_S := 0.35
var _neon_gen: int = 0


func _neon_stale() -> void:
	_neon_gen += 1
	if NEON_SETTLE_S <= 0.0 or not is_inside_tree() or not can_render():
		_build_neon(model)
		return
	get_tree().create_timer(NEON_SETTLE_S).timeout.connect(_neon_settled.bind(_neon_gen))


func _neon_settled(gen: int) -> void:
	if gen == _neon_gen and model != null:
		_build_neon(model)

## NA-12 r2: the sea of a generated city (CityWater: sea, void, sea wall, piers) for model `m`; none for the fixed city
## (no coast) or headless.
var water: CityWater = null


func _build_water(m: CityModel) -> void:
	if water != null:
		water.queue_free()
		water = null
	_sea_wait = null
	var plan := CityPlan.for_seed(m.city_seed)
	if plan.coast.is_empty() or not can_render():
		return
	# Jack-in prewarm: the sea's node and materials are made at once (the A2 features, the day ramp and the look take them); its
	# meshes are added when the worker job that builds them (started by the HQ ahead, or here) has landed.
	water = CityWater.make_shell(cfg, plan)
	CityPrewarm.start_piers(cfg, m, OUTER_GROUND_BU)
	var now := cfg.resource_path == "" or _sea_landed(plan)
	if now:
		water.populate(m, OUTER_GROUND_BU)
	add_to_layer(&"ground", water, true)
	water.set_night(night_share)
	water.set_look_blend(look_blend)
	water.set_time_scale(ambient_scale)
	if iso != null:
		water.set_zoom(iso.ortho)
	if not _last_day.is_empty():
		_ramp_water(_last_day)
	if not now:
		CityPrewarm.start(cfg, m.city_seed, OUTER_GROUND_BU)
		_sea_wait = m
		set_process(true)


## True when the worker jobs of the city's sea (base geometry, piers and smears) have landed.
func _sea_landed(plan: CityPlan) -> bool:
	return CityPrewarm.sea_ready(cfg, plan, OUTER_GROUND_BU) and CityPrewarm.piers_ready(cfg, plan.city_seed, OUTER_GROUND_BU)


## The model whose sea / land is waiting for its worker job (null: none).
var _sea_wait: CityModel = null
var _land_wait: CityModel = null


## Jack-in prewarm: adds the sea and land whose worker jobs have landed, and says the city is ready once they are in.
func _poll_prewarm() -> void:
	var late := false
	if _sea_wait != null:
		var plan := CityPlan.for_seed(_sea_wait.city_seed)
		if _sea_landed(plan):
			var m := _sea_wait
			_sea_wait = null
			if water != null and not water.populated:
				water.populate(m, OUTER_GROUND_BU)
				late = true
	if _land_wait != null and CityPrewarm.land_ready(cfg, _land_wait.city_seed):
		var m := _land_wait
		_land_wait = null
		_attach_land(m)
		late = true
	if late and not _last_day.is_empty():
		set_night_share(night_share, _last_day)  # the whole-city look, shadows and ramp reach the meshes that arrived late


## CITY-A2 step 2: the land past the city (CityMeshKit.land_mesh over the terrain's coarse grid), in the chunks' ground material;
## none without terrain or headless. It shows and hides with the outer ground plane (`show_outer_ground`).
var land: MeshInstance3D = null


func _build_land(m: CityModel) -> void:
	if land != null:
		land.queue_free()
		land = null
		var o := layer(&"ground").get_node_or_null(^"OuterGround") as Node3D
		if o != null:
			o.visible = _outer_ground_on
	_land_wait = null
	if m.terrain == null or not can_render():
		return
	if cfg.resource_path != "" and not CityPrewarm.land_ready(cfg, m.city_seed):
		# Jack-in prewarm: the land is built on a worker (started by the HQ ahead, or here); `_poll_prewarm` adds it when it lands.
		CityPrewarm.start(cfg, m.city_seed, OUTER_GROUND_BU)
		_land_wait = m
		set_process(true)
		return
	_attach_land(m)


## Adds the outer land (and its vegetation) of `m`'s city from the per-city cache (V1f: built once per city, shared by every view).
func _attach_land(m: CityModel) -> void:
	var cached := CityPrewarm.land_geometry(cfg, m.terrain, m.city_seed)
	var mesh: ArrayMesh = cached["mesh"]
	if mesh == null:
		return
	land = MeshInstance3D.new()
	land.name = "OuterLand"
	land.mesh = mesh
	if art_look and cfg.corp_color_on and cfg.r6_look and cfg.r6_bay_on:
		# Round 34 (designer: the land past the city is the bay): the OuterLand expanse draws as opaque deep water in the river's blue family.
		var bm := CityMaterials.ground(cfg, false)
		bm.set_shader_parameter(&"bay", Vector4(cfg.r6_bay.r, cfg.r6_bay.g, cfg.r6_bay.b, 1.0))
		bm.set_shader_parameter(&"bay_var", cfg.r6_bay_var)
		land.material_override = bm
	else:
		land.material_override = _ground_mat  # CITY-A2 r2: the city's own ground material (day ramp, spill): one surface, one tone
	land.layers = (1 << (WORLD_LAYER - 1)) | (1 << (GROUND_LAYER - 1))
	land.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	land.visible = _outer_ground_on
	land.set_instance_shader_parameter(&"class_rough", CityGradeLook.outer_class())
	layer(&"ground").add_child(land)
	_whole_shadows()
	var outer := layer(&"ground").get_node_or_null(^"OuterGround") as Node3D
	if outer != null:
		outer.visible = false  # CITY-A2 r2: the land replaces the flat plane (no second slab under it)
	# LOOK L5: light vegetation on the green land, shown at the whole-city pose.
	var vm: MultiMesh = cached["veg"]
	if vm != null:
		var vg := MultiMeshInstance3D.new()
		vg.name = "Vegetation"
		vg.multimesh = vm
		vg.material_override = _ground_mat
		vg.set_instance_shader_parameter(&"class_rough", CityGradeLook.park_class())
		vg.layers = 1 << (WORLD_LAYER - 1)
		vg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		vg.visible = whole_look
		land.add_child(vg)


## G1: the terrain height over the city rect as a texture (one texel per lot, R = height BU) for the grade post: height above ground tells the street from a bridge deck.
func _build_terrain_tex(m: CityModel) -> void:
	if _post == null or not can_render():
		return
	var r: Rect2i = cfg.city_rect
	# The roof height of every lot (the tallest prism over it, else the ground): the height field the sky visibility reads, built from the layout at load, any seed.
	var imgs: Array = product(cfg, m, &"terrain")  # PERF3: made once per city (on a worker when prefetched)
	var img: Image = imgs[0]
	var himg: Image = imgs[1]
	_post.set_shader_parameter(&"g1_height_tex", ImageTexture.create_from_image(himg))
	var o := lot_world(Vector2(r.position))
	_post.set_shader_parameter(&"g1_terrain_tex", ImageTexture.create_from_image(img))
	_post.set_shader_parameter(&"g1_terrain_rect", Vector4(o.x, o.z, float(r.size.x) * cfg.lot_bu, float(r.size.y) * cfg.lot_bu))


## G1 round 9: the street lamps from the road network (CityLampPlan) as the post's lamp grid: kerb lamps along the streets, the intersection corners, plaza edges, bridge rails and
## the river quay. None when the grade is off or headless.
var lamp_lots: PackedVector2Array = PackedVector2Array()
## The A2 road classes that run on elevated decks.
const HIGHWAY_CLASSES: Array[StringName] = [&"ring", &"motorway", &"truck"]


func _build_lamps(m: CityModel) -> void:
	if _post == null or not can_render():
		return
	var lk := "%d|%s|%d" % [m.get_instance_id(), cfg.resource_path, hash(pocket_lamp_lots)]
	if not _lamp_memo.has(lk):
		_lamp_memo[lk] = _lamp_plan(m)  # PERF4: once per city (the map's); the street's view of it reuses it (~0.35 s)
		while _lamp_memo.size() > LAMP_KEEP:
			_lamp_memo.erase(_lamp_memo.keys()[0])
	var lp: Dictionary = _lamp_memo[lk]
	lamp_lots = lp["lots"]
	_post.set_shader_parameter(&"g1_lamp_tex", lp["tex"])
	_post.set_shader_parameter(&"g1_lamp_grid", lp["grid"])


## PERF4: the lamp plans of the last LAMP_KEEP cities (model, config and pocket lamps -> {lots, tex, grid}).
static var _lamp_memo: Dictionary = {}
const LAMP_KEEP := 2


## The lamp lots and the lamp texture of model `m` (with this view's pocket lamps): {lots, tex, grid}.
func _lamp_plan(m: CityModel) -> Dictionary:
	var plan := CityPlan.for_seed(m.city_seed)
	var ras: CityA2Raster = plan.a2
	var rect: Rect2i = cfg.city_rect
	var gcfg := CityGradeLook.config()
	var is_river := func(i: int, j: int) -> bool: return ras != null and rect.has_point(Vector2i(i, j)) and ras.is_river(i, j)
	var is_water := func(i: int, j: int) -> bool: return ras != null and rect.has_point(Vector2i(i, j)) and ras.is_water(i, j)
	var road := {}
	for st: Dictionary in m.streets:
		road[st["lot"]] = true
	var plaza_lots: Array = []
	for pz: Dictionary in m.plazas:
		plaza_lots.append(pz["lot"])
		road[pz["lot"]] = true
	# The lots a building stands on: a street with none beside it runs through open ground and stays dark.
	var built := {}
	for pr: Dictionary in m.prisms:
		var bc: Rect2i = pr["cell"]
		for yy in range(bc.position.y, bc.end.y):
			for xx in range(bc.position.x, bc.end.x):
				built[Vector2i(xx, yy)] = true
	lamp_lots = CityLampPlan.lamps(m.streets, plaza_lots, is_river, is_water, gcfg.lamp_per_lot, built, m.city_seed, gcfg.lamp_plaza_spacing_lots)
	# No streetlight on or beside an elevated highway (ring, motorway, truck road) or its ramps.
	var hw: Array = []
	if ras != null and ras.a2 != null:
		for rd: Dictionary in ras.a2.roads:
			if rd["class"] in HIGHWAY_CLASSES and ras.road_lots.has(rd["id"]):
				hw.append_array(ras.road_lots[rd["id"]])
		for ix: Dictionary in ras.a2.interchanges:
			for pl: PackedVector2Array in ix["ramps"]:
				for q in pl:
					var ll := ras.lot_of(q)
					hw.append(Vector2i(floori(ll.x), floori(ll.y)))
	if ras != null:
		for rpl: PackedVector2Array in CityA2Features.ramp_polylines(cfg, plan):
			for q in rpl:
				var rl := ras.lot_of(q)
				hw.append(Vector2i(floori(rl.x), floori(rl.y)))
	lamp_lots = CityLampPlan.without(lamp_lots, CityLampPlan.highway_zone(hw, gcfg.lamp_highway_reach_lots))
	lamp_lots = CityLampPlan.merge(lamp_lots, pocket_lamp_lots)
	# Avenues carry more light than side streets: the street's traffic scales its lamps (the busiest = 1).
	var max_tr := 0.001
	for st2: Dictionary in m.streets:
		max_tr = maxf(max_tr, float(st2["traffic"]))
	var mean_h := _local_mean_height(m, rect, gcfg.lamp_area_radius_lots)
	var street_scale := {}
	for st2: Dictionary in m.streets:
		var sl: Vector2i = st2["lot"]
		var mh := float(mean_h.get(sl, 0.0))
		# The surrounding buildings' mean height blends smoothly from the low-rise scale to 1 (never a hard edge).
		var area := lerpf(gcfg.lamp_low_scale, gcfg.lamp_high_scale, smoothstep(gcfg.lamp_area_h.x, gcfg.lamp_area_h.y, mh))
		street_scale[sl] = lerpf(gcfg.lamp_side_street_scale, 1.0, clampf(float(st2["traffic"]) / max_tr, 0.0, 1.0)) * area * gcfg.lamp_global_gain
		if ras != null and ras.is_river(sl.x, sl.y):
			# A bridge's lamp string is always the full warm amber, whatever the buildings round it.
			street_scale[sl] = gcfg.lamp_global_gain
	var img := CityLampPlan.image(lamp_lots, rect, cfg.lot_bu, cfg.district_centre, gcfg.lamp_cell_bu, m.city_seed, gcfg.lamp_intensity_min, street_scale)
	var o := lot_world(Vector2(rect.position))
	return {"lots": lamp_lots, "tex": ImageTexture.create_from_image(img), "grid": Vector4(o.x, o.z, float(img.get_width()), float(img.get_height()))}


## G1 round 10: pocket parks in the Solace sector (CitySolacePockets), visual only: the lots, the building left out there, the lamps at the street edge.
var pocket_lots: Dictionary = {}
## Prism indices the district wall route crosses: left out of the draw (view only) so the wall never clips a building.
var wall_skip: Dictionary = {}
var pocket_lamp_lots: PackedVector2Array = PackedVector2Array()
var pocket_node: Node3D = null


## PERF1: the wall skip of each shared city model (instance id -> Dictionary): the title, map and street views of one city
## build the same; the last WALL_SKIP_KEEP models are kept.
static var _wall_skips: Dictionary = {}
const WALL_SKIP_KEEP := 4


func _build_wall_skip(m: CityModel) -> void:
	wall_skip.clear()
	if not cfg.a2_walls_draw and not cfg.a2_rails_draw:
		return
	var wk := "%d|%s" % [m.get_instance_id(), cfg.resource_path]
	if _wall_skips.has(wk):
		wall_skip = (_wall_skips[wk] as Dictionary).duplicate()
		return
	_build_wall_skip_now(m)
	if _wall_skips.size() >= WALL_SKIP_KEEP:
		_wall_skips.erase(_wall_skips.keys()[0])
	_wall_skips[wk] = wall_skip.duplicate()


func _build_wall_skip_now(m: CityModel) -> void:
	var plan := CityPlan.for_seed(m.city_seed)
	for n in CityA2Features.wall_clash(cfg, CityA2Features.wall_segments(cfg, plan), m.prisms):
		wall_skip[int(n)] = true
	if cfg.a2_rails_draw:
		for n in CityA2Features.wall_clash(cfg, CityA2Features.rail_segments(cfg, plan), m.prisms, 1.0, cfg.a2_rail_under_half_bu + 2.5):
			wall_skip[int(n)] = true


func _build_pockets(m: CityModel) -> void:
	if pocket_node != null:
		pocket_node.queue_free()
		pocket_node = null
	pocket_lots.clear()
	pocket_lamp_lots = PackedVector2Array()
	if cfg.pocket_park_count <= 0 or m.terrain == null or not can_render():
		return
	var picks := CitySolacePockets.select(cfg, m)
	if picks.is_empty():
		return
	var lots: Array[Vector2i] = []
	var sol := {}
	var lamps := PackedVector2Array()
	for pk in picks:
		pocket_lots[pk["lot"]] = true
		lots.append(pk["lot"])
		sol[pk["lot"]] = true
		lamps.append_array(CitySolacePockets.lamps(pk, m.city_seed))
	pocket_lamp_lots = lamps
	var lawn := CityParkKit.mesh(cfg, lots, m.terrain, sol, true)
	pocket_node = Node3D.new()
	pocket_node.name = "PocketParks"
	if lawn != null:
		var mi := MeshInstance3D.new()
		mi.mesh = lawn
		mi.material_override = _ground_mat
		mi.layers = 1 << (WORLD_LAYER - 1)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pocket_node.add_child(mi)
	var st2 := SurfaceTool.new()
	st2.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pcol := cfg.pocket_path_color
	for pk in picks:
		var q := CitySolacePockets.path_quad(pk, cfg.pocket_path_bu, cfg.lot_bu, func(p: Vector2, lift: float) -> Vector3: return lot_world(p, m.ground_at(p) + lift), cfg.park_lawn_lift * 3.0)
		for tri: Array in [[0, 1, 2], [0, 2, 3]]:
			for e: int in tri:
				st2.set_color(Color(pcol.r, pcol.g, pcol.b, CityParkKit.TREE_TAG_ALPHA))
				st2.add_vertex(q[e])
	st2.generate_normals()
	var pm := MeshInstance3D.new()
	pm.mesh = st2.commit()
	pm.material_override = _ground_mat
	pm.layers = 1 << (WORLD_LAYER - 1)
	pm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pocket_node.add_child(pm)
	add_to_layer(&"props", pocket_node)


## The mean height (BU) of the buildings within `radius` lots of each street lot (lot -> float), a box blur of the per-lot tallest roof: the local building height the lamp scale reads.
func _local_mean_height(m: CityModel, rect: Rect2i, radius: int) -> Dictionary:
	var w := rect.size.x
	var hh := rect.size.y
	var sum := PackedFloat32Array()
	var cnt := PackedFloat32Array()
	sum.resize(w * hh)
	cnt.resize(w * hh)
	for pr: Dictionary in m.prisms:
		var cell: Rect2i = pr["cell"]
		var top := float(pr["y0"]) + float(pr["h"])
		for yy in range(maxi(cell.position.y, rect.position.y), mini(cell.end.y, rect.end.y)):
			for xx in range(maxi(cell.position.x, rect.position.x), mini(cell.end.x, rect.end.x)):
				var i := (yy - rect.position.y) * w + (xx - rect.position.x)
				sum[i] = maxf(sum[i], top)
				cnt[i] = 1.0
	# Separable box blur of sum and count.
	for pass_i in 2:
		var ns := PackedFloat32Array()
		var nc := PackedFloat32Array()
		ns.resize(w * hh)
		nc.resize(w * hh)
		for y in hh:
			for x in w:
				var a := 0.0
				var b := 0.0
				for d in range(-radius, radius + 1):
					var xx2 := x + d if pass_i == 0 else x
					var yy2 := y if pass_i == 0 else y + d
					if xx2 < 0 or yy2 < 0 or xx2 >= w or yy2 >= hh:
						continue
					a += sum[yy2 * w + xx2]
					b += cnt[yy2 * w + xx2]
				ns[y * w + x] = a
				nc[y * w + x] = b
		sum = ns
		cnt = nc
	var out := {}
	for st: Dictionary in m.streets:
		var l: Vector2i = st["lot"]
		if not rect.has_point(l):
			continue
		var i2 := (l.y - rect.position.y) * w + (l.x - rect.position.x)
		out[l] = sum[i2] / cnt[i2] if cnt[i2] > 0.5 else 0.0
	return out


## G1 round 10: the city's neon (CityNeonKit): hotspot screens, storefront glow, wet streaks, LED crowns, as one emissive mesh that keeps its colour through the grade (the neon class tag).
var neon: MeshInstance3D = null
var neon_quads: int = 0


## Round 26: what the warm street strips need to stay off open ground, highways and the river: {"built": lot -> true (a building stands there), "is_river": Callable(i, j), "zone": lots in or beside an elevated highway or ramp}.
func warm_strip_context(m: CityModel) -> Dictionary:
	return strip_context(cfg, m)


## PERF2: warm_strip_context as a pure function of the config and the model (the worker neon plan calls it).
static func strip_context(cfg: CityConfig, m: CityModel) -> Dictionary:
	var plan := CityPlan.for_seed(m.city_seed)
	var ras: CityA2Raster = plan.a2
	var rect: Rect2i = cfg.city_rect
	var built := {}
	for pr: Dictionary in m.prisms:
		var bc: Rect2i = pr["cell"]
		for yy in range(bc.position.y, bc.end.y):
			for xx in range(bc.position.x, bc.end.x):
				built[Vector2i(xx, yy)] = true
	var hw: Array = []
	if ras != null and ras.a2 != null:
		for rd: Dictionary in ras.a2.roads:
			if rd["class"] in HIGHWAY_CLASSES and ras.road_lots.has(rd["id"]):
				hw.append_array(ras.road_lots[rd["id"]])
		for ix: Dictionary in ras.a2.interchanges:
			for pl: PackedVector2Array in ix["ramps"]:
				for q in pl:
					var ll := ras.lot_of(q)
					hw.append(Vector2i(floori(ll.x), floori(ll.y)))
		for rpl: PackedVector2Array in CityA2Features.ramp_polylines(cfg, plan):
			for q in rpl:
				var rl := ras.lot_of(q)
				hw.append(Vector2i(floori(rl.x), floori(rl.y)))
	return {"built": built, "zone": CityLampPlan.highway_zone(hw, CityGradeLook.config().lamp_highway_reach_lots),
		"is_river": func(i: int, j: int) -> bool: return ras != null and rect.has_point(Vector2i(i, j)) and ras.is_river(i, j)}


var park_dress_nodes: Array[Node3D] = []
## Round 43: the bare lots the view dresses as lawn (BareDressLawn), so their chunk ground can sink under the lawn like a park lot's.
var _dress_lawn_lots: Dictionary = {}


## Round 39: the big parks' clearings, paths and ponds (CityParkDress), built before the chunks so the tree skip is known.
## Round 39: the big parks' clearings, paths and ponds (CityParkDress), built before the chunks so the tree skip is known.
## PERF3: the plan and its meshes are a pure function of _park_dress_begin's snapshot (park_dress_data, any thread), kept per
## snapshot (the map's and the street's are mostly the same: the jack-in made it again, ~1.5 s); a staged view makes it on a
## worker (_build_park_dress_step) while the frames go on.
func _build_park_dress(m: CityModel) -> void:
	var inp := _park_dress_begin(m)
	if inp.is_empty():
		return
	var sig := _dress_sig(inp)
	if not _dress_cache.has(sig):
		_keep_dress(sig, park_dress_data(inp))
	_land_park_dress(_dress_cache[sig])


## PERF3: the park dress kept per snapshot signature (the newest DRESS_KEEP), the running worker task ids (finish_jobs waits).
static var _dress_cache: Dictionary = {}
static var _dress_live: Dictionary = {}
const DRESS_KEEP := 2
## This view's running park dress job: {"sig", "out", "task"} or {}.
var _dress_job: Dictionary = {}


## PERF3: the staged step: starts the worker plan, then lands it; true once done.
func _build_park_dress_step(m: CityModel) -> bool:
	if _dress_job.is_empty():
		var inp := _park_dress_begin(m)
		if inp.is_empty():
			return true
		var sig := _dress_sig(inp)
		if _dress_cache.has(sig):
			_land_park_dress(_dress_cache[sig])
			return true
		var out := {}
		var task := WorkerThreadPool.add_task(func() -> void: out.merge(park_dress_data(inp)), true, "CityParkDress")
		_dress_live[task] = true
		_dress_job = {"sig": sig, "out": out, "task": task}
		return false
	var t := int(_dress_job["task"])
	if not WorkerThreadPool.is_task_completed(t):
		return false
	WorkerThreadPool.wait_for_task_completion(t)
	_dress_live.erase(t)
	var sig2: String = _dress_job["sig"]
	_keep_dress(sig2, _dress_job["out"])
	_dress_job = {}
	_land_park_dress(_dress_cache[sig2])
	return true


static func _keep_dress(sig: String, res: Dictionary) -> void:
	_dress_cache.erase(sig)
	_dress_cache[sig] = res
	while _dress_cache.size() > DRESS_KEEP:
		_dress_cache.erase(_dress_cache.keys()[0])


static func _dress_sig(inp: Dictionary) -> String:
	var skip: Dictionary = inp["skip"]
	return "%s|%d|%s|%s|%d|%d|%s" % [(inp["cfg"] as CityConfig).resource_path, int(inp["seed"]), str(inp["drect"]), str(inp["detail"]),
		skip.size(), hash(skip.keys()), str(inp["apron"])]


## Clears this view's park dress and snapshots what the plan reads ({} when the view draws none): the main-thread caches and the
## view's own state (the buildings it does not draw: the wall skips, the cleared lots, the pocket parks' lots).
func _park_dress_begin(m: CityModel) -> Dictionary:
	for nd in park_dress_nodes:
		if is_instance_valid(nd):
			nd.queue_free()
	park_dress_nodes.clear()
	_dress_lawn_lots.clear()
	_dress_lawn_index.clear()
	CityParkDress.no_tree.clear()
	if not art_look or not cfg.park_dress_on or m.terrain == null or not can_render():
		return {}
	var drect := dress_rect(cfg.city_rect, detail_rect)
	var skip := {}
	if cfg.apron_dress_on:
		for n10 in m.prisms.size():
			var pr9: Dictionary = m.prisms[n10]
			if wall_skip.has(n10) or _in_cleared(pr9["centre"]) or (pocket_lots.has((pr9["cell"] as Rect2i).position) and (pr9["cell"] as Rect2i).size == Vector2i.ONE):
				skip[n10] = true  # round 42: a building the view does not draw leaves a bare lot
	return {"cfg": cfg, "m": m, "seed": m.city_seed, "zone": warm_strip_context(m)["zone"], "drect": drect, "detail": detail_rect,
		"parks": CityParkKit.parks_in(m.city_seed, drect), "solace": CitySolaceParkKit.lot_set(m.city_seed),
		"open": CityOpenLotKit.of(m.city_seed), "plan": CityPlan.for_seed(m.city_seed), "skip": skip, "apron": cfg.apron_dress_on}


## PERF3: the park dress of snapshot `inp` (_park_dress_begin): {"no_tree": lot -> true, "lawn_lots": Array[Vector2i],
## "meshes": [[name, ArrayMesh, "ground" / "lane"]]} in the order the view adds them. Pure (any thread).
static func park_dress_data(inp: Dictionary) -> Dictionary:
	var cfg: CityConfig = inp["cfg"]
	var m: CityModel = inp["m"]
	var zone: Dictionary = inp["zone"]
	var drect: Rect2i = inp["drect"]
	var park_list: Array[Vector2i] = inp["parks"]
	var no_tree := {}
	var meshes: Array = []
	var lawn_lots: Array[Vector2i] = []
	var dress := CityParkDress.plan(cfg, m.city_seed, park_list, zone, inp["solace"], no_tree)
	if bool(inp["apron"]):
		# Round 41: the bare lots of the city rect (the bay apron, plazas, empty slabs) are dressed view-side: quay + tree line + warehouses on the apron, lawn with trees elsewhere.
		var street_set := {}
		for st9: Dictionary in m.streets:
			street_set[st9["lot"]] = true
		var park_set := {}
		for pl9 in park_list:
			park_set[pl9] = true
		for ol9: Vector2i in inp["open"]:
			park_set[ol9] = true  # PG6: a dressed open lot (parking, plaza, monument) takes no lawn
		var plan9: CityPlan = inp["plan"]
		var is_w := func(i: int, j: int) -> bool: return plan9.a2 != null and cfg.city_rect.has_point(Vector2i(i, j)) and plan9.a2.is_water(i, j)
		var skip: Dictionary = inp["skip"]
		var tall_built := {}
		for n10 in m.prisms.size():
			if skip.has(n10):
				continue
			var pr9: Dictionary = m.prisms[n10]
			if float(pr9["h"]) >= 2.5:
				var bc9: Rect2i = pr9["cell"]
				for yy9 in range(bc9.position.y, bc9.end.y):
					for xx9 in range(bc9.position.x, bc9.end.x):
						tall_built[Vector2i(xx9, yy9)] = true
		# Round 42: an isolated street lot (no street neighbour) in open land is a stub of the layout, drawn as a grey diamond: it is dressed like the bare lots around it.
		# Round 43: a street lot under a raised deck draws no street quad (the deck is the road), so its ground stayed bare grey; it counts as bare and is dressed with the lots around it.
		var live_streets := CityApronDress.live_streets(street_set, func(l: Vector2i) -> bool: return cfg.deck_street_dress_on and cfg.ground_deck_classes.has(m.terrain.road_class(l.x, l.y)))
		var bare := CityApronDress.bare_lots(drect, tall_built, live_streets, park_set, {}, is_w)  # round 42: a lot with only a stub (under 2.5 BU) counts as bare  # round 42: the highway zone's bare lots are dressed too (lawn under the viaduct)
		for bl: Vector2i in bare:
			if zone.has(bl):
				no_tree[bl] = true  # lawn, no trees, under and beside the decks
		var ap := CityApronDress.plan(cfg, m.city_seed, drect, bare, zone)
		lawn_lots.append_array(ap["lawn_lots"])
		lawn_lots.append_array(ap["tree_lots"])
		if not lawn_lots.is_empty():
			var lawn_mesh := CityParkKit.mesh(cfg, lawn_lots, m.terrain, {}, true, true, no_tree)
			if lawn_mesh != null:
				meshes.append(["BareDressLawn", lawn_mesh, "ground"])
		var am := CityApronDress.meshes(cfg, ap, m.terrain)
		if am["ground"] != null:
			meshes.append(["ApronDress", am["ground"], "ground"])
		if am["glow"] != null:
			meshes.append(["ApronDressGlow", am["glow"], "lane"])
	# PG6: the few open lots' placeholder props (parking, plaza with a fountain, monument); park lots are K_PARK (the park kit).
	var open_lots: Dictionary = inp["open"]
	var detail: Rect2i = inp["detail"]
	if detail.size != Vector2i.ZERO:
		var kept_ol: Dictionary = {}
		for ol: Vector2i in open_lots:
			if detail.has_point(ol):
				kept_ol[ol] = open_lots[ol]
		open_lots = kept_ol
	var olm := CityOpenLotKit.mesh(cfg, open_lots, m.terrain)
	if olm != null:
		meshes.append(["OpenLots", olm, "ground"])
	var ms := CityParkDress.meshes(cfg, dress, m.terrain)
	if ms["ground"] != null:
		meshes.append(["ParkDress", ms["ground"], "ground"])
	if ms["glow"] != null:
		meshes.append(["ParkDressGlow", ms["glow"], "lane"])
	return {"no_tree": no_tree, "lawn_lots": lawn_lots, "meshes": meshes}


## Puts park dress `res` (park_dress_data) on this view: the tree skip the chunks read, the lawn lots, the nodes.
func _land_park_dress(res: Dictionary) -> void:
	CityParkDress.no_tree.clear()
	CityParkDress.no_tree.merge(res["no_tree"])
	for dl: Vector2i in res["lawn_lots"]:
		_dress_lawn_lots[dl] = true
	_dress_lawn_index.clear()
	for e: Array in res["meshes"]:
		var mi := MeshInstance3D.new()
		mi.name = String(e[0])
		mi.mesh = e[1]
		mi.material_override = _ground_mat if String(e[2]) == "ground" else _lane_mat
		mi.layers = 1 << (WORLD_LAYER - 1)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_to_layer(&"props", mi)
		park_dress_nodes.append(mi)


func _build_neon(m: CityModel) -> void:
	_neon_build_gen += 1  # a build still running on a worker is stale now
	_neon_build = {}
	if not can_render() or not cfg.neon_on or _post == null:
		_drop_neon()
		return
	var kit_cfg := CityKitConfigData.shipped()
	var shown_now := _neon_shown(m)  # PERF5f: the shown set walked once for the check, the job and the base
	if neon_async and not _neon_planned(m, shown_now):
		_start_neon_job(m, kit_cfg, shown_now)  # PERF2: the plan lands in _process, which builds the neon then
		return
	var base := _neon_base_for(m, kit_cfg, shown_now)
	var inp := _neon_input(m, kit_cfg, base)
	if neon_async:
		_start_neon_build(m, inp)  # PERF4: the meshes' arrays on a worker; the neon shown stays until they land
		return
	_land_neon(m, base, neon_data(inp))


## PERF4: the neon meshes' arrays being made on a worker: {"task", "gen", "model", "base", "out": [data]} (empty: none).
var _neon_build: Dictionary = {}
var _neon_build_gen: int = 0


func _drop_neon() -> void:
	if neon != null:
		neon.queue_free()
		neon = null
	neon_quads = 0


## The inputs of neon_data for model `m` and base plan `base` (the hidden sets and the zoom filter's camera copied).
func _neon_input(m: CityModel, kc: CityKitConfigData, base: Dictionary) -> Dictionary:
	return {"cfg": cfg, "kc": kc, "model": m, "base": base, "hidden": zr_hidden.duplicate(), "flat": zr_flat.duplicate(),
		"zoom": zoom_street.filter_snapshot() if zoom_street != null else {}, "art": art_look}


## PERF4: the neon and kit surface arrays for `inp` (_neon_input): the base plan less the hidden buildings' quads, the beacons
## recoloured, the zoom street's filter; {"n", "main", "haze", "zoom", "kit"}. Pure (under _neon_lock on a worker).
static func neon_data(inp: Dictionary) -> Dictionary:
	var base: Dictionary = inp["base"]
	var p_cfg: CityConfig = inp["cfg"]
	var kc: CityKitConfigData = inp["kc"]
	var quads: Array[Dictionary] = _drop_hidden(base["quads"], base["idx"], "own", PackedInt32Array(), inp["hidden"], inp["flat"])
	quads.append_array(base["extra"])
	if kc.kit_on and kc.beacon_on:
		# art city kit 1: mast tips amber / white (A-208 RECIPE 6); S9e.1: only the kept share of the tall masts (mast_keep)
		quads = CityKit208.recolour_beacons(kc, quads, CityKit208.mast_keep(p_cfg, kc, (inp["model"] as CityModel).prisms))
	var zs: Dictionary = {}
	if not (inp["zoom"] as Dictionary).is_empty():
		zs = CityZoomStreet.filter_neon_with(inp["zoom"], quads)  # ART zoom rules: one hero screen at most, under its area cap
		quads = zs["quads"]
	var out := {"n": quads.size(), "main": CityNeonKit.arrays(quads, false, p_cfg.neon_dither), "haze": CityNeonKit.arrays(quads, true),
		"zoom": zs, "kit": {}}
	if NEON_PLAN_ONCE:
		var kq := _drop_hidden(base["kit"], base["idx"], "", base["kit_own"], inp["hidden"], inp["flat"])
		out["kit"] = CityKitLayer.kit_data(p_cfg, kc, inp["model"], kq, bool(inp["art"]), false)
	return out


func _start_neon_build(m: CityModel, inp: Dictionary) -> void:
	var out: Array = [null]
	var gen := _neon_build_gen
	var task := WorkerThreadPool.add_task(func() -> void:
		_neon_lock.lock()
		out[0] = neon_data(inp)
		_neon_lock.unlock(), true, "CityNeonBuild")
	_neon_tasks[task] = true
	_neon_build = {"task": task, "gen": gen, "model": m, "base": inp["base"], "out": out}
	set_process(true)


## Lands the neon build when its worker is done (`block`: waits for it) and it is still this view's latest.
func _join_neon_build(block: bool) -> void:
	if _neon_build.is_empty():
		return
	if not block and not WorkerThreadPool.is_task_completed(int(_neon_build["task"])):
		return
	_wait_neon_task(int(_neon_build["task"]))
	var job := _neon_build
	_neon_build = {}
	if int(job["gen"]) == _neon_build_gen and job["model"] == model and model != null:
		_land_neon(model, job["base"], (job["out"] as Array)[0])


## The neon and kit nodes from neon_data `d` (the neon shown until now goes).
func _land_neon(m: CityModel, base: Dictionary, d: Dictionary) -> void:
	_drop_neon()
	if zoom_street != null and not (d["zoom"] as Dictionary).is_empty():
		zoom_street.neon_screens = int(d["zoom"]["screens"])
		zoom_street.neon_dropped = int(d["zoom"]["dropped"])
	neon_quads = int(d["n"])
	var msh := CityMeshKit.mesh_of_arrays(d["main"])
	if msh == null:
		return
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/city/city_neon.gdshader")
	mat.set_shader_parameter(&"legacy", 1.0 if cfg.neon_r12 else 0.0)
	flicker_clock().register(mat, false)
	_post.set_shader_parameter(&"g1_neon_hue", 0.0 if cfg.neon_r12 else 1.0)
	neon = MeshInstance3D.new()
	neon.name = "Neon"
	neon.mesh = msh
	neon.material_override = mat
	neon.layers = 1 << (WORLD_LAYER - 1)
	var hz := CityMeshKit.mesh_of_arrays(d["haze"])
	if hz != null:
		var hm := ShaderMaterial.new()
		hm.shader = load("res://shaders/city/city_neon_haze.gdshader")
		_neon_haze_mat = hm
		hm.set_shader_parameter(&"raid_k", lerpf(1.0, _raid_haze, _raid_k))
		var hi := MeshInstance3D.new()
		hi.name = "NeonHaze"
		hi.mesh = hz
		hi.material_override = hm
		hi.layers = 1 << (WORLD_LAYER - 1)
		hi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		neon.add_child(hi)
	neon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_to_layer(&"props", neon)
	# art city kit 1 (A-208 RECIPE 6, 7, 9, 10): signs, holo ads, storefronts, clutter, beacons, steam
	if NEON_PLAN_ONCE:
		CityKitLayer.attach_data(self, d["kit"])
	else:
		CityKitLayer.attach(self, m, base["shown"], null, false)
	_apply_neon_cut()


## PZ1c: the jack's dive corridor (CityZoomStreet) on the neon and the kit signs: segment `seg` (eye X/Z, focus X/Z), `cut`
## (half width BU, kept length before the focus BU, melt 0..1, -), `keep` (the street's lots, min X/Z, max X/Z); cut.z 0: off.
## Kept across neon rebuilds (pz_neon_cut.gdshaderinc).
func set_neon_cut(seg: Vector4, cut: Vector4, keep: Vector4) -> void:
	if seg == _pz_cut_seg and cut == _pz_cut and keep == _pz_keep:
		return
	_pz_cut_seg = seg
	_pz_cut = cut
	_pz_keep = keep
	_apply_neon_cut()


var _pz_cut_seg := Vector4.ZERO
var _pz_cut := Vector4.ZERO
var _pz_keep := Vector4.ZERO


func _apply_neon_cut() -> void:
	var mats: Array[ShaderMaterial] = []
	if neon != null and is_instance_valid(neon) and neon.material_override is ShaderMaterial:
		mats.append(neon.material_override as ShaderMaterial)
	if _neon_haze_mat != null:
		mats.append(_neon_haze_mat)
	var props := layer(&"props")
	var kit := props.get_node_or_null(CityKitLayer.NODE_NAME) if props != null else null
	if kit != null:
		for c: Node in kit.get_children():
			if c is GeometryInstance3D and (c as GeometryInstance3D).material_override is ShaderMaterial:
				mats.append((c as GeometryInstance3D).material_override as ShaderMaterial)
	for mt: ShaderMaterial in mats:
		mt.set_shader_parameter(&"pz_cut_seg", _pz_cut_seg)
		mt.set_shader_parameter(&"pz_cut", _pz_cut)
		mt.set_shader_parameter(&"pz_keep", _pz_keep)


## PERF1: true plans the neon and kit signs once for the buildings the view draws (wall / pocket skips and cleared rects out) and
## drops the street camera's hidden / flattened buildings' own quads; false plans both again for every hidden set (the
## pre-PERF1 look, ~3 s a room move in the street).
const NEON_PLAN_ONCE := true
## The last base plan: {key, shown, idx (shown -> model prism), quads, extra, kit, kit_own}.
var _neon_base: Dictionary = {}


## PERF2: true plans this view's neon on a worker (a host sets it before the model lands: the campaign map); the city draws
## while it plans and the signs appear when it lands. False: planned in place.
var neon_async: bool = false
## The plan running on a worker: {"task", "model", "key", "out": [base]} (empty: none).
var _neon_job: Dictionary = {}
## One neon / kit plan at a time (CityNeonKit.plan and CityKit208.plan keep statics of their last plan).
static var _neon_lock := Mutex.new()
## PERF4: every neon plan / build task not yet waited for (task id -> true): finish_jobs waits them at the game's exit.
static var _neon_tasks: Dictionary = {}


## Waits for neon task `t` unless finish_jobs already has (a task is waited once).
static func _wait_neon_task(t: int) -> void:
	if _neon_tasks.has(t):
		_neon_tasks.erase(t)
		WorkerThreadPool.wait_for_task_completion(t)


## The buildings this view's neon is planned for (wall / pocket skips, cleared rects and the detail rect out) and their key.
func _neon_shown(m: CityModel) -> Dictionary:
	var shown: Array[Dictionary] = []
	var idx := PackedInt32Array()
	for n9 in m.prisms.size():
		var p9: Dictionary = m.prisms[n9]
		if (not NEON_PLAN_ONCE and (zr_hidden.has(n9) or zr_flat.has(n9))) or wall_skip.has(n9) or _in_cleared(p9["centre"]) \
				or (not pocket_lots.is_empty() and pocket_lots.has((p9["cell"] as Rect2i).position) and (p9["cell"] as Rect2i).size == Vector2i.ONE) \
				or not in_detail(detail_rect, p9["cell"]):
			continue
		shown.append(p9)
		idx.append(n9)
	return {"shown": shown, "idx": idx, "key": [m.get_instance_id(), hash(idx), art_look, detail_rect]}


func _neon_planned(m: CityModel, p_sh: Dictionary = {}) -> bool:
	return not _neon_base.is_empty() and _neon_base["key"] == (p_sh if not p_sh.is_empty() else _neon_shown(m))["key"]


func _start_neon_job(m: CityModel, kc: CityKitConfigData, p_sh: Dictionary = {}) -> void:
	var sh: Dictionary = p_sh if not p_sh.is_empty() else _neon_shown(m)
	if not _neon_job.is_empty() and _neon_job["key"] == sh["key"]:
		return
	_join_neon_job(false)
	var out: Array = [null]
	var lamps := lamp_lots.duplicate()
	var p_art := art_look
	var p_detail := detail_rect
	var p_cfg := cfg
	var task := WorkerThreadPool.add_task(func() -> void:
		_neon_lock.lock()
		out[0] = _neon_plan(p_cfg, m, kc, sh, lamps, p_art, p_detail)
		_neon_lock.unlock(), true, "CityNeonPlan")  # PERF3: high: the signs never wait behind the chunk tasks
	_neon_tasks[task] = true
	_neon_job = {"task": task, "model": m, "key": sh["key"], "out": out}
	set_process(true)


## Lands the neon plan job when it is done (`block`: waits for it); builds the neon if it is this view's model's plan.
func _join_neon_job(build: bool, block: bool = true) -> void:
	if _neon_job.is_empty():
		return
	if not block and not WorkerThreadPool.is_task_completed(int(_neon_job["task"])):
		return
	_wait_neon_task(int(_neon_job["task"]))
	var job := _neon_job
	_neon_job = {}
	if (job["out"] as Array)[0] != null:
		_neon_base = (job["out"] as Array)[0]
	if build and model != null and job["model"] == model:
		_build_neon(model)


## The neon and kit plans of the buildings this view draws apart from the street camera's hidden set (NEON_PLAN_ONCE), or with
## that set taken out (the old path); planned again only when that set of buildings changes.
func _neon_base_for(m: CityModel, kc: CityKitConfigData, p_sh: Dictionary = {}) -> Dictionary:
	if not _neon_job.is_empty():
		_join_neon_job(false)
	var sh: Dictionary = p_sh if not p_sh.is_empty() else _neon_shown(m)
	if not _neon_base.is_empty() and _neon_base["key"] == sh["key"]:
		return _neon_base
	_neon_lock.lock()
	_neon_base = _neon_plan(cfg, m, kc, sh, lamp_lots, art_look, detail_rect)
	_neon_lock.unlock()
	return _neon_base


## The neon and kit plans for the buildings `sh` (_neon_shown) of model `m` (a pure function of its arguments and the corp colours
## CityCorpColor.prepare set: a worker may run it under _neon_lock).
static func _neon_plan(p_cfg: CityConfig, m: CityModel, kc: CityKitConfigData, sh: Dictionary, p_lamps: PackedVector2Array, p_art: bool, p_detail: Rect2i) -> Dictionary:
	var shown: Array[Dictionary] = sh["shown"]
	var idx: PackedInt32Array = sh["idx"]
	var key: Array = sh["key"]
	var plaza_lots: Array = []
	for pz: Dictionary in m.plazas:
		if in_detail(p_detail, Rect2i(pz["lot"], Vector2i.ONE)):
			plaza_lots.append(pz["lot"])
	var streets := streets_in(m.streets, p_detail)
	var crossings: Array[Dictionary] = []
	for cr: Dictionary in m.crossings:
		if in_detail(p_detail, Rect2i(cr["lot"], Vector2i.ONE)):
			crossings.append(cr)
	var quads := CityNeonKit.plan(p_cfg, shown, streets, func(l: Vector2) -> float: return m.ground_at(l), m.city_seed, plaza_lots, crossings, m.fields)
	var extra: Array[Dictionary] = []
	if p_art and p_cfg.corp_color_on and p_cfg.r6_look:
		var sc := strip_context(p_cfg, m)
		if not p_cfg.traffic_corp_colour_on:
			extra.append_array(CityNeonKit.avenue_strips(p_cfg, streets, func(l: Vector2) -> float: return m.ground_at(l), m.city_seed, sc["built"], sc["is_river"], sc["zone"]))
		var mast_prisms: Array[Dictionary] = m.prisms
		if p_detail.size != Vector2i.ZERO:
			mast_prisms = []
			for pm: Dictionary in m.prisms:
				if in_detail(p_detail, pm["cell"]):
					mast_prisms.append(pm)
		extra.append_array(CityNeonKit.masts(p_cfg, mast_prisms))
		extra.append_array(CityNeonKit.bay_bank(p_cfg, m.terrain, dress_rect(p_cfg.city_rect, p_detail)))
	var kit: Array[Dictionary] = []
	var kit_own := PackedInt32Array()
	if NEON_PLAN_ONCE and kc.kit_on and m.fields != null:
		kit = CityKit208.plan(p_cfg, kc, shown, m.fields, streets, func(l: Vector2) -> float: return m.ground_at(l), m.city_seed, p_lamps)
		kit_own = CityKit208.last_owner
	return {"key": key, "shown": shown, "idx": idx, "quads": quads, "extra": extra, "kit": kit, "kit_own": kit_own}


## `quads` without those of a building the street camera hides or flattens: a quad's building is its `own_key` entry (an index in
## the planned prisms, mapped to the model's by `idx`) or `owners[i]`; -1 / none = the street's own, kept.
func _neon_drop_hidden(quads: Array[Dictionary], idx: PackedInt32Array, own_key: String, owners: PackedInt32Array) -> Array[Dictionary]:
	return _drop_hidden(quads, idx, own_key, owners, zr_hidden, zr_flat)


## _neon_drop_hidden for hidden / flattened sets `hidden` and `flat` (pure).
static func _drop_hidden(quads: Array[Dictionary], idx: PackedInt32Array, own_key: String, owners: PackedInt32Array, hidden: Dictionary,
		flat: Dictionary) -> Array[Dictionary]:
	if not NEON_PLAN_ONCE or (hidden.is_empty() and flat.is_empty()):
		return quads.duplicate()
	var out: Array[Dictionary] = []
	for i in quads.size():
		var q: Dictionary = quads[i]
		var o: int = int(q.get(own_key, -1)) if own_key != "" else (owners[i] if i < owners.size() else -1)
		if o >= 0 and o < idx.size() and (hidden.has(idx[o]) or flat.has(idx[o])):
			continue
		out.append(q)
	return out


## G1: the plates lit hero facades and signs (CityFacadeLook) for the picked city seed; none when the grade is off or headless.
var facades: Node3D = null


func _build_facades() -> void:
	if facades != null:
		facades.queue_free()
		facades = null
	if not can_render():
		return
	if art_look and cfg.corp_color_on:
		return  # round 27: the plates' pale hero facades and signs are off (no fully white buildings; signs are the corporation-coloured neon quads)
	facades = CityFacadeLook.build(city_seed, int(quality.get("tier", 0)))
	if _post != null:
		_post.set_shader_parameter(&"g1_plate_lights", 1.0 if facades != null else 0.0)
	if facades != null:
		add_to_layer(&"props", facades)


## CITY-A2 step 2: A2's roads by class, rails and stations, walls and checkpoints, the port, the drowned quarter and the
## undercity entrances (CityA2Features), on the ground layer; none without terrain or headless.
var features: CityA2Features = null


func _build_features(m: CityModel) -> void:
	if features != null:
		features.queue_free()
		features = null
	var plan := CityPlan.for_seed(m.city_seed)
	if plan.a2 == null or plan.terrain == null or not can_render():
		return
	var wm: Material = water.water_mat if water != null else _ground_mat
	features = CityA2Features.make(cfg, plan, _ground_mat, _lane_mat, wm)  # CITY-A2 r2: the day ramp reaches the decks
	add_to_layer(&"ground", features)


## The day ramp on the sea wall and pier decks (as on the ground).
## LOOK L5: the night ramp's band `k`; the whole-city pose takes the plate's neutral blue-grey night (cfg.whole_night_ramp).
func _night_ramp(k: int) -> Color:
	return cfg.whole_night_ramp[k] if whole_look else cfg.ramp[k]


func _ramp_water(day: Dictionary) -> void:
	if water == null:
		return
	var names: Array[StringName] = [&"ramp_shadow", &"ramp_mid", &"ramp_lit"]
	var day_ramp: Array = day["ramp"]
	for k in 3:
		var col := (day_ramp[k] as Color).lerp(_night_ramp(k), night_share)
		for mat in water.lit_materials():
			mat.set_shader_parameter(names[k], Vector3(col.r, col.g, col.b))


func _chunk_centre(key: Vector2i) -> Vector2:
	var r: Rect2i = model.chunks[key]["rect"]
	var w := lot_world(Vector2(r.get_center()))
	return Vector2(w.x, w.z)


## Round 43: lot -> BU the chunk ground of each lawn lot in `r` (the park lots `parks` and the dressed bare lots) sinks under its lawn (CityParkKit.ground_sink).
## PERF1: the dressed lawn lots by grid cell (LAWN_CELL lots; cell -> [[order, lot], ...]), built from `_dress_lawn_lots` when
## first asked after it changed (`_dress_lawn_index` cleared).
const LAWN_CELL := 16
var _dress_lawn_index: Dictionary = {}


## The dressed lawn lots inside `r`, in `_dress_lawn_lots`' order (what a scan of every lot gave).
func _dress_lawn_in(r: Rect2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if _dress_lawn_lots.is_empty():
		return out
	if _dress_lawn_index.is_empty():
		var k := 0
		for dl: Vector2i in _dress_lawn_lots:
			var c := Vector2i(floori(float(dl.x) / LAWN_CELL), floori(float(dl.y) / LAWN_CELL))
			if not _dress_lawn_index.has(c):
				_dress_lawn_index[c] = []
			(_dress_lawn_index[c] as Array).append([k, dl])
			k += 1
	var hits: Array = []
	var c0 := Vector2i(floori(float(r.position.x) / LAWN_CELL), floori(float(r.position.y) / LAWN_CELL))
	var c1 := Vector2i(floori(float(r.end.x - 1) / LAWN_CELL), floori(float(r.end.y - 1) / LAWN_CELL))
	for cy in range(c0.y, c1.y + 1):
		for cx in range(c0.x, c1.x + 1):
			for e: Array in _dress_lawn_index.get(Vector2i(cx, cy), []):
				if r.has_point(e[1]):
					hits.append(e)
	hits.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) < int(b[0]))
	for e: Array in hits:
		out.append(e[1])
	return out


func lawn_sink(r: Rect2i, parks: Array[Vector2i]) -> Dictionary:
	var out := {}
	if model == null or model.terrain == null or not cfg.park_ground_sink_on:
		return out
	var lots: Array[Vector2i] = []
	lots.append_array(parks)
	lots.append_array(_dress_lawn_in(r))
	for l: Vector2i in lots:
		var d := CityParkKit.ground_sink(cfg, model.terrain, l)
		if d > 0.0:
			out[l] = d
	return out


func _build_chunk(key: Vector2i) -> void:
	var ch: Dictionary = model.chunks[key]
	var idx := _chunk_prisms(key)
	# M14 perf slice: the prisms outside the view's keep rect draw at the far LOD.
	var split := CityLod.split_far(cfg, model.prisms, idx, far_keep, far_lean)
	var node := Node3D.new()
	node.name = "Chunk_%d_%d" % [key.x, key.y]
	var entry := {"node": node, "families": {}, "far_families": {}, "far_sig": far_signature(split["far"]), "grit": []}
	var near_ids: PackedInt32Array = split["near"]
	if grit_filter.is_valid() and not near_ids.is_empty():
		# AAA-2 facet grit: the prisms the filter names get their own fgrid mesh (a building each); the rest the family meshes.
		var rest := PackedInt32Array()
		for n: int in near_ids:
			if bool(grit_filter.call(model.prisms[n], n)):
				_add_grit(node, n, entry["grit"])
			else:
				rest.append(n)
		near_ids = rest
	_add_families(key, node, near_ids, entry["families"], false)
	_add_families(key, node, split["far"], entry["far_families"], true)
	layer(&"buildings").add_child(node)
	entry["props"] = _add_roof_props(node, split["near"])
	var r: Rect2i = ch["rect"]
	var a := lot_world(Vector2(r.position))
	var b := lot_world(Vector2(r.end))
	var area := Rect2(Vector2(minf(a.x, b.x), minf(a.z, b.z)), Vector2(absf(b.x - a.x), absf(b.z - a.z)))
	# Jack-in prewarm: with terrain the chunk's ground, park and lane arrays come from CityChunkGeometry (shared by every view of the
	# city; built by worker threads once the model is there, or here when they are not); the fixed city builds its own.
	var geo: Dictionary = {}
	var plazas: Array = []
	var streets: Array = []
	if model.terrain != null:
		geo = CityChunkGeometry.chunk_geometry(cfg, model, key, CityChunkGeometry.caches(cfg, model))
	else:
		for n: int in ch["plazas"]:
			plazas.append(model.plazas[n])
		for n: int in ch["streets"]:
			streets.append(model.streets[n])
	var g := MeshInstance3D.new()
	# Round 43 (lawn ground sink) and round 39 (park clearings) on the port's prewarm: CityChunkGeometry's shared arrays are the
	# plain chunk (no view state); a chunk that carries this view's dressing builds that part here, on the main thread.
	var chunk_parks := CityParkKit.parks_in(model.city_seed, r)
	var sink := lawn_sink(r, chunk_parks)
	var dressed := false
	for pl: Vector2i in chunk_parks:
		if CityParkDress.no_tree.has(pl):
			dressed = true
			break
	if not geo.is_empty() and not sink.is_empty():
		for n: int in ch["plazas"]:
			plazas.append(model.plazas[n])
		for n: int in ch["streets"]:
			streets.append(model.streets[n])
		g.mesh = CityMeshKit.ground_mesh_on(cfg, r, plazas, streets, model.terrain, sink)
	else:
		g.mesh = (geo["ground"] as MeshBlueprint).to_mesh() if not geo.is_empty() else CityMeshKit.ground_mesh_of(cfg, area, plazas, streets)
		if merge_chunks > 0 and not geo.is_empty():
			entry["ground_arrays"] = (geo["ground"] as MeshBlueprint).arrays  # PERF2: the block merge's copy
	entry["ground"] = g
	g.material_override = _ground_mat
	g.layers = (1 << (WORLD_LAYER - 1)) | (1 << (GROUND_LAYER - 1))
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(g)
	# LOOK L5: the chunk's park lots as lawn and tree clumps (CityParkKit, the Blender plate's parks).
	var pm: ArrayMesh = (MeshBlueprint.realize(geo["parks"]) as ArrayMesh) if not geo.is_empty() and not dressed else CityParkKit.mesh(cfg, chunk_parks, model.terrain, CitySolaceParkKit.lot_set(model.city_seed))
	if pm != null:
		var pk := MeshInstance3D.new()
		pk.name = "Parks"
		pk.mesh = pm
		pk.material_override = _ground_mat
		pk.layers = 1 << (WORLD_LAYER - 1)
		pk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(pk)
		entry["parks"] = pk
		if merge_chunks > 0 and not geo.is_empty() and not dressed and geo["parks"] is MeshBlueprint:
			entry["parks_arrays"] = (geo["parks"] as MeshBlueprint).arrays  # PERF2: the block merge's copy
	var lm: ArrayMesh = (MeshBlueprint.realize(geo["lanes"]) as ArrayMesh) if not geo.is_empty() else CityMeshKit.lane_mesh_of(cfg, streets, model.terrain)
	if lm != null:
		var l := MeshInstance3D.new()
		l.name = "Lanes"
		l.visible = not whole_look  # LOOK L5: the street lane strips read as coloured dashes at the whole-city zoom
		l.mesh = lm
		l.material_override = _lane_mat
		l.layers = (1 << (WORLD_LAYER - 1)) | (1 << (GROUND_LAYER - 1))
		l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(l)
		entry["lanes"] = l
		if merge_chunks > 0 and not geo.is_empty() and geo["lanes"] is MeshBlueprint:
			entry["lanes_arrays"] = (geo["lanes"] as MeshBlueprint).arrays  # PERF2: the block merge's copy
	_chunks[key] = entry
	_merge_mark(key)


## NA-23: prism index -> [MultiMesh, instance index] of its building instance, and the packed INSTANCE_CUSTOM.w the street
## netrun view wrote for it (`NetrunInstancePack`), kept across chunk rebuilds.
var _inst_of: Dictionary = {}
var _w_over: Dictionary = {}


## NA-23: writes the packed per-instance state `w` (`NetrunInstancePack.pack`) of prism `prism` (an index into `model.prisms`).
## View state only; 0 restores the building as the page draws it. Survives a chunk rebuild.
func set_prism_w(prism: int, w: float) -> void:
	if w == 0.0:
		_w_over.erase(prism)
	else:
		_w_over[prism] = w
	_write_prism_w(prism, w)


## The packed `w` last written for prism `prism` (0 when none).
func prism_w(prism: int) -> float:
	return float(_w_over.get(prism, 0.0))


func _write_prism_w(prism: int, w: float) -> void:
	var hid: bool = _hide_over.has(prism)
	var mt: Array = _merged_of.get(prism, [])
	if not mt.is_empty() and is_instance_valid(mt[0]) and int(mt[1]) < (mt[0] as MultiMesh).instance_count:
		var mc: Color = (mt[0] as MultiMesh).get_instance_custom_data(int(mt[1]))
		mc.a = w
		mc.b = hide_seed(hide_seed(mc.b, false), hid)
		(mt[0] as MultiMesh).set_instance_custom_data(int(mt[1]), mc)
	var at: Array = _inst_of.get(prism, [])
	if at.is_empty() or not is_instance_valid(at[0]):
		return
	var mm: MultiMesh = at[0]
	var i: int = at[1]
	if i >= mm.instance_count:
		return
	var c: Color = mm.get_instance_custom_data(i)
	c.a = w
	c.b = hide_seed(hide_seed(c.b, false), hid)
	mm.set_instance_custom_data(i, c)


## PZ2A: the prisms the netrun lot (CityNetrunLot) replaces (prism -> true), kept across chunk rebuilds like `_w_over`.
var _hide_over: Dictionary = {}


## PZ2A: marks prism `prism` replaced by the netrun lot (`on`) or gives it back: the per-instance bit is the sign of its
## INSTANCE_CUSTOM.z seed (hide_seed); the building shader drops it under the lot's cap as the lot's band weight rises
## (set_lot_band). No chunk rebuild. View state only.
func set_prism_hide(prism: int, on: bool) -> void:
	if on:
		_hide_over[prism] = true
	else:
		_hide_over.erase(prism)
	_write_prism_w(prism, float(_w_over.get(prism, 0.0)) if _w_over.has(prism) else _prism_w_now(prism))


## The packed `w` an instance of prism `prism` carries now (0 when it is not built).
func _prism_w_now(prism: int) -> float:
	var at: Array = _inst_of.get(prism, [])
	if at.is_empty() or not is_instance_valid(at[0]) or int(at[1]) >= (at[0] as MultiMesh).instance_count:
		return 0.0
	return (at[0] as MultiMesh).get_instance_custom_data(int(at[1])).a


## PZ2A: a building seed `z` (INSTANCE_CUSTOM.z, 0..1) with the lot's hide bit `on` (-(z + 1): always under -0.5), or a
## stored value given back as its plain seed (`on` false). Pure; the shader decodes it the same way.
static func hide_seed(z: float, on: bool) -> float:
	var plain: float = -z - 1.0 if z < -0.5 else z
	return -plain - 1.0 if on else plain


## PZ2A: the netrun lot's band weight `k` (0..1: the replaced prisms dissolve out, Bayer) and its cap height `cap_y` (world
## BU: a replaced tower stands on above it) on the building material. PZ2D: `dim` (darken share, desaturate share, ramp BU
## under the cap) steps the towers over the band back by the band weight (zero: off). PZ2L: `haze` (colour, share) the
## depth haze they take with it.
func set_lot_band(k: float, cap_y: float, dim: Vector3 = Vector3.ZERO, haze: Color = Color(0, 0, 0, 0),
		air: Color = Color(0, 0, 0, 0)) -> void:
	_lot_air(k, air)
	if _building_mat != null:
		_building_mat.set_shader_parameter(&"pz2_lot", Vector2(k, cap_y))
		_building_mat.set_shader_parameter(&"pz2_dim", dim)
		_building_mat.set_shader_parameter(&"pz2_haze", Vector4(haze.r, haze.g, haze.b, haze.a))


## PZ2L3: the air a gap between the towers shows (a cross street's canyon, the edge of the built city: the camera sees past the last
## tower to the background colour, which the tone mapper takes to black) eases from the city's background colour to `air` (alpha 0:
## off) by the band weight `k`, as the towers recede into the haze. The city's own colour is kept and given back when the band closes.
var _air_bg0: Color = Color(0, 0, 0, 0)
var _air_on: bool = false
var _air_k: float = 0.0
var _air: Color = Color(0, 0, 0, 0)


func _lot_air(k: float, air: Color) -> void:
	_air_k = k
	_air = air
	if _env == null or whole_look:
		return
	var on: bool = k > 0.0 and air.a > 0.0
	if on and not _air_on:
		_air_bg0 = _env.background_color
	if on:
		_env.background_color = _air_bg0.lerp(Color(air.r, air.g, air.b), clampf(k, 0.0, 1.0))
	elif _air_on:
		_env.background_color = _air_bg0
	_air_on = on


## The look (night share, look blend) wrote the city's background colour again under an open lot band: the air over it again.
func _lot_air_rebase() -> void:
	if not _air_on or _env == null:
		return
	_air_bg0 = _env.background_color
	_lot_air(_air_k, _air)


## The city's sun (the netrun lot keeps its own layer out of it).
func sun() -> DirectionalLight3D:
	return _sun



# --- RV5 holo planning board (A-211) ------------------------------------------------------------------------------------

const HOLO_OUTLINE_SHADER := preload("res://shaders/raid_noir/raid_holo_outline.gdshader")
## Over the city's post (render_priority -100) and its transparent layers.
const HOLO_OUTLINE_PRIORITY := 60
## The board's share now (0 = the city as it is, 1 = the planning board): city_post.gdshader's `holo_k`.
var holo_k: float = 0.0
var _holo_hidden: Array[Node3D] = []
var _holo_outline_mat: ShaderMaterial = null
var _holo_outline_node: Node3D = null
var _holo_outline_req: Array[Dictionary] = []
var _holo_outline_key: String = ""
var _holo_outline_short: bool = false


## RV5: the raid planning board's look on the city (Call Down from the raid view): `k` the board's share (the one uniform
## the transition tweens), `p` its numbers (BRaidView.holo_params: RaidHoloLook in BU, the active stop's world point, the
## ping now). Above half the board, the city's transparent dressing (traffic, props, network decals, sky, heat, fx, the map
## veil, the facade windows, signs, water, beams and park dress) hides: the board is the buildings' wire over the
## table. View state only.
func set_holo(k: float, p: Dictionary) -> void:
	holo_k = clampf(k, 0.0, 1.0)
	if _post != null:
		_post.set_shader_parameter(&"holo_k", holo_k)
		for key: String in p:
			_post.set_shader_parameter(StringName("holo_" + key), p[key])
	if _holo_outline_mat != null:
		_holo_outline_mat.set_shader_parameter(&"holo_k", holo_k)
		if iso != null:
			_holo_outline_mat.set_shader_parameter(&"ortho", iso.ortho)
	if _holo_outline_node != null:
		_holo_outline_node.visible = holo_k > 0.0
	var hide: bool = holo_k >= 0.5
	if hide and _holo_hidden.is_empty():
		var nodes: Array[Node3D] = []
		for ln: StringName in [&"network", &"props", &"traffic", &"sky", &"heat", &"fx"]:
			if layer(ln) != null:
				nodes.append(layer(ln))
		if _veil_mi != null:
			nodes.append(_veil_mi)
		# the lit dressing drawn over the post (facade windows, signs, beams, water, park dress, pockets, zoom layers)
		for nd0: Node3D in [facades, neon, water, pocket_node, zoom_layers, _uplinks]:
			if nd0 != null and is_instance_valid(nd0):
				nodes.append(nd0)
		for nd1: Node3D in park_dress_nodes:
			if nd1 != null and is_instance_valid(nd1):
				nodes.append(nd1)
		for nd2b: MeshInstance3D in _hq_beams:
			if nd2b != null and is_instance_valid(nd2b):
				nodes.append(nd2b)
		for nd: Node3D in nodes:
			if nd.visible:
				nd.visible = false
				_holo_hidden.append(nd)
	elif not hide and not _holo_hidden.is_empty():
		for nd2: Node3D in _holo_hidden:
			if is_instance_valid(nd2):
				nd2.visible = true
		_holo_hidden.clear()


## RV5: the outline overlay's look (RaidHoloLook stop outlines; px at 1080p).
func set_holo_outline_look(width_px: float, glow_px: float, glow_k: float, gain: float, normal_edge: float, depth_edge: float) -> void:
	_holo_outline_material()
	_holo_outline_mat.set_shader_parameter(&"width_px", width_px)
	_holo_outline_mat.set_shader_parameter(&"glow_px", glow_px)
	_holo_outline_mat.set_shader_parameter(&"glow_k", glow_k)
	_holo_outline_mat.set_shader_parameter(&"gain", gain)
	_holo_outline_mat.set_shader_parameter(&"normal_edge", normal_edge)
	_holo_outline_mat.set_shader_parameter(&"depth_edge", depth_edge)


## RV5: the stop and cell buildings outlined in their stop's colour: `groups` = [{prisms: PackedInt32Array (indices into
## model.prisms), color: Color}] (RaidHoloKeep.groups). Drawn by a SEPARATE per-chunk outline MultiMesh per source family
## MultiMesh (a copy of each kept instance: transform and INSTANCE_CUSTOM as the city wrote them, so the copy lies on its
## building; the stop colour as the outline instance's `stop_col` instance uniform). The city's MultiMeshes and their INSTANCE_CUSTOM (PG4q's
## look fields) are never written. Rebuilt when the set changes or a chunk the set needs arrives.
func set_holo_outlines(groups: Array[Dictionary]) -> void:
	var key: String = str(groups)
	if key == _holo_outline_key and not _holo_outline_short:
		return
	_holo_outline_key = key
	_holo_outline_req = groups
	_rebuild_holo_outlines()


## RV5 adapter (one function, so it can switch to PG4q's building id -> (chunk, index) lookup when that lands): the
## [MultiMesh, instance index] drawing prism `prism` now, or [] when its chunk is not built.
func holo_instance_of(prism: int) -> Array:
	var at: Array = _inst_of.get(prism, [])
	if at.is_empty() or not is_instance_valid(at[0]) or int(at[1]) >= (at[0] as MultiMesh).instance_count:
		return []
	return at


## RV5: how many outline instances are drawn now (tests and the parity tool read it).
func holo_outline_count() -> int:
	var n: int = 0
	if _holo_outline_node != null:
		for mi: MultiMeshInstance3D in _holo_outline_node.get_children():
			n += mi.multimesh.instance_count
	return n


func _holo_outline_material() -> ShaderMaterial:
	if _holo_outline_mat == null:
		_holo_outline_mat = ShaderMaterial.new()
		_holo_outline_mat.shader = HOLO_OUTLINE_SHADER
		_holo_outline_mat.render_priority = HOLO_OUTLINE_PRIORITY
		_holo_outline_mat.set_shader_parameter(&"holo_k", holo_k)
	return _holo_outline_mat


func _rebuild_holo_outlines() -> void:
	if _holo_outline_node != null and is_instance_valid(_holo_outline_node):
		_holo_outline_node.queue_free()
	_holo_outline_node = null
	_holo_outline_short = false
	if _holo_outline_req.is_empty() or model == null:
		return
	_holo_outline_material()
	# per source MultiMesh (one per chunk and family), the kept instances in the request's order
	var by_src: Dictionary = {}
	var order: Array[MultiMesh] = []
	var keys: Array[String] = []
	for gr: Dictionary in _holo_outline_req:
		for n: int in gr["prisms"]:
			var at: Array = holo_instance_of(n)
			if at.is_empty():
				_holo_outline_short = true
				continue
			var src: MultiMesh = at[0]
			var gk: String = "%d|%s" % [order.find(src) if order.has(src) else order.size(), (gr["color"] as Color).to_html()]
			if not order.has(src):
				order.append(src)
			if not by_src.has(gk):
				by_src[gk] = [src, gr["color"], []]
				keys.append(gk)
			(by_src[gk][2] as Array).append(int(at[1]))
	var root := Node3D.new()
	root.name = "HoloOutlines"
	root.visible = holo_k > 0.0
	for gk2: String in keys:
		var src2: MultiMesh = by_src[gk2][0]
		var rows: Array = by_src[gk2][2]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = false
		mm.use_custom_data = true
		mm.mesh = src2.mesh
		mm.instance_count = rows.size()
		mm.custom_aabb = src2.custom_aabb
		for i in rows.size():
			var si: int = rows[i]
			mm.set_instance_transform(i, src2.get_instance_transform(si))
			mm.set_instance_custom_data(i, src2.get_instance_custom_data(si))
		var mi := MultiMeshInstance3D.new()
		mi.name = "Outline_%d" % root.get_child_count()
		mi.multimesh = mm
		mi.material_override = _holo_outline_mat
		mi.set_instance_shader_parameter(&"stop_col", by_src[gk2][1])
		mi.layers = 1 << (WORLD_LAYER - 1)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
	layer(&"buildings").add_child(root)
	_holo_outline_node = root

func _free_chunk(key: Vector2i) -> void:
	var e: Dictionary = _chunks.get(key, {})
	if e.is_empty():
		return
	(e["node"] as Node).queue_free()
	_chunks.erase(key)
	_merge_mark(key)


# --- PERF2: block merge (the map's draw calls) ----------------------------------------------------------------------------

## PERF2 (designer 2026-11-23: keep everything smooth): with merge_chunks > 0 (a host sets it before the model lands: the campaign
## map), once every chunk is built the building families (near and far), ground, parks and lanes of each block of merge_chunks x
## merge_chunks chunks draw as one node each, the chunks' own nodes hidden (~14k building draws -> ~1k on the map). A chunk built
## again or freed takes its block apart (its chunks draw their own nodes) until the block is merged again. 0: no merge.
var merge_chunks: int = 0
## Blocks to merge (block key -> true), the merged nodes (block key -> Node3D), and prism -> [MultiMesh, index] in a merged node.
var _merge_dirty: Dictionary = {}
var _merged: Dictionary = {}
var _merged_of: Dictionary = {}
var _merged_prisms: Dictionary = {}
## True while the view processes only to merge blocks (the chunks are built: model_ready is not emitted again).
var _merge_only: bool = false
## Blocks merged a frame.
const MERGE_PER_FRAME := 3
## PERF3 (designer 2026-11-23: "8x8 closer 16x16 further, 32x32 even further"): block level L spans merge_chunks * 2^L chunks a
## side; a chunk joins the biggest block (up to CityConfig.map_merge_far_chunks.size() - 1) whose distance in chunks from the
## detail rect (the site network) is at least map_merge_far_chunks[L]. A block key is Vector3i(level, x, y) on its level's grid.
## The nested grids keep it a partition: every chunk of a block picks that same block. No detail rect: level 0 everywhere.
func _block_of(key: Vector2i) -> Vector3i:
	return block_of(key, merge_chunks, cfg.map_merge_far_chunks, _detail_chunks())


## Block level `L`'s key of chunk `key` (merge_chunks `m`, the far thresholds `far`, the focus in chunks `focus`). Pure.
static func block_of(key: Vector2i, m: int, far: PackedInt32Array, focus: Rect2i) -> Vector3i:
	if focus.has_area():
		for lv in range(far.size() - 1, 0, -1):
			var s := m << lv
			var b := Vector2i(floori(float(key.x) / s), floori(float(key.y) / s))
			if _rect_gap(Rect2i(b * s, Vector2i(s, s)), focus) >= far[lv]:
				return Vector3i(lv, b.x, b.y)
	return Vector3i(0, floori(float(key.x) / m), floori(float(key.y) / m))


## The gap (chunks, Chebyshev) between rects `a` and `b`; 0 when they touch or overlap.
static func _rect_gap(a: Rect2i, b: Rect2i) -> int:
	var dx := maxi(0, maxi(b.position.x - a.end.x, a.position.x - b.end.x))
	var dy := maxi(0, maxi(b.position.y - a.end.y, a.position.y - b.end.y))
	return maxi(dx, dy)


## The detail rect in chunks (empty without one).
func _detail_chunks() -> Rect2i:
	if detail_rect.size == Vector2i.ZERO:
		return Rect2i()
	var c := cfg.chunk_lots
	var p := Vector2i(floori(float(detail_rect.position.x) / c), floori(float(detail_rect.position.y) / c))
	var e := Vector2i(ceili(float(detail_rect.end.x) / c), ceili(float(detail_rect.end.y) / c))
	return Rect2i(p, e - p)


## The side of block `b` in chunks.
func _block_side(b: Vector3i) -> int:
	return merge_chunks << b.x


## The built chunks of block `b`, in row order.
func _block_keys(b: Vector3i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var s := _block_side(b)
	var o := Vector2i(b.y, b.z) * s
	for dy in s:
		for dx in s:
			var k := o + Vector2i(dx, dy)
			if _chunks.has(k):
				out.append(k)
	return out


## True when one of block `b`'s chunks is still in `waiting` (chunk key -> true): the block is not whole yet.
func _block_waiting(b: Vector3i, waiting: Dictionary) -> bool:
	var s := _block_side(b)
	var o := Vector2i(b.y, b.z) * s
	for dy in s:
		for dx in s:
			if waiting.has(o + Vector2i(dx, dy)):
				return true
	return false


## Chunk `key` changed: its block draws from the chunks again and waits for a merge.
func _merge_mark(key: Vector2i) -> void:
	if merge_chunks <= 0:
		return
	var b := _block_of(key)
	_unmerge(b)
	_merge_dirty[b] = true
	if not is_processing() and model != null and can_render():
		_merge_only = true
		set_process(true)


func _unmerge(b: Vector3i) -> void:
	var n: Node = _merged.get(b)
	if n == null:
		return
	_merged.erase(b)
	n.queue_free()
	for p: int in _merged_prisms.get(b, PackedInt32Array()):
		_merged_of.erase(p)
	_merged_prisms.erase(b)
	for key in _block_keys(b):
		var e: Dictionary = _chunks[key]
		for d: String in ["families", "far_families"]:
			for mi: MultiMeshInstance3D in (e.get(d, {}) as Dictionary).values():
				mi.visible = true
		for part: String in ["ground", "parks"]:
			if e.has(part) and is_instance_valid(e[part]):
				(e[part] as Node3D).visible = true
		if e.has("lanes") and is_instance_valid(e["lanes"]):
			(e["lanes"] as Node3D).visible = not whole_look


## Merges waiting blocks (level, then row order) up to MERGE_PER_FRAME level-0 blocks' worth of chunks a frame (one block at least).
## `complete_only`: only blocks none of whose chunks is still pending (PERF4).
func _merge_some(complete_only: bool = false) -> void:
	var waiting := {}
	if complete_only:
		for ck: Vector2i in _pending:
			waiting[ck] = true
	var keys: Array = _merge_dirty.keys()
	keys.sort_custom(func(a: Vector3i, b: Vector3i) -> bool:
		if a.x != b.x:
			return a.x < b.x
		return a.z < b.z if a.z != b.z else a.y < b.y)
	var room := MERGE_PER_FRAME * merge_chunks * merge_chunks
	for k: Vector3i in keys:
		var s := _block_side(k)
		if room <= 0:
			break
		if complete_only and _block_waiting(k, waiting):
			continue
		room -= s * s
		_merge_dirty.erase(k)
		_merge_block(k)


func _merge_block(b: Vector3i) -> void:
	_unmerge(b)
	var keys := _block_keys(b)
	if keys.is_empty():
		return
	var root := Node3D.new()
	root.name = "Merged_%d_%d_%d" % [b.x, b.y, b.z]
	var prisms := PackedInt32Array()
	# Building families: one MultiMesh per (near / far, family) from the chunks' instance copies.
	var groups := {}
	for key in keys:
		var e: Dictionary = _chunks[key]
		for d: String in ["families", "far_families"]:
			var fams: Dictionary = e.get(d, {})
			for fk: int in fams:
				var mi: MultiMeshInstance3D = fams[fk]
				if not mi.has_meta(&"merge_buf"):
					continue
				var gk := "%s|%d" % [d, fk]
				if not groups.has(gk):
					groups[gk] = []
				(groups[gk] as Array).append(mi)
	var gkeys: Array = groups.keys()
	gkeys.sort_custom(func(a: String, b: String) -> bool: return a < b)
	for gk: String in gkeys:
		var mis: Array = groups[gk]
		var first: MultiMeshInstance3D = mis[0]
		var buf := PackedFloat32Array()
		var count := 0
		var box := AABB()
		var m2 := MultiMesh.new()
		m2.transform_format = MultiMesh.TRANSFORM_3D
		m2.use_colors = true
		m2.use_custom_data = true
		m2.mesh = first.multimesh.mesh
		for mi: MultiMeshInstance3D in mis:
			var ids: PackedInt32Array = mi.get_meta(&"merge_ids")
			for i in ids.size():
				_merged_of[ids[i]] = [m2, count + i]
			prisms.append_array(ids)
			buf.append_array(mi.get_meta(&"merge_buf"))
			box = mi.multimesh.custom_aabb if count == 0 else box.merge(mi.multimesh.custom_aabb)
			count += ids.size()
		m2.instance_count = count
		m2.buffer = buf
		m2.custom_aabb = box
		var mi2 := MultiMeshInstance3D.new()
		mi2.name = gk.replace("|", "_")
		mi2.multimesh = m2
		mi2.material_override = first.material_override
		mi2.layers = first.layers
		mi2.cast_shadow = first.cast_shadow
		mi2.set_meta(&"merge_fam", [gk.begins_with("far"), int(gk.get_slice("|", 1))])
		root.add_child(mi2)
		for mi: MultiMeshInstance3D in mis:
			mi.visible = false
	# Ground, parks and lanes: one mesh each from the chunks' worker-built arrays (chunks without them keep their own node).
	for part: String in ["ground", "parks", "lanes"]:
		var arrs: Array = []
		var nodes: Array[Node3D] = []
		for key in keys:
			var e: Dictionary = _chunks[key]
			if e.has(part + "_arrays") and e.has(part) and is_instance_valid(e[part]):
				arrs.append(e[part + "_arrays"])
				nodes.append(e[part])
		if nodes.size() < 2:
			continue
		var cat := CityMeshKit.concat_arrays(arrs)
		if cat.is_empty():
			continue
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, cat)
		var src := nodes[0] as GeometryInstance3D
		var gm := MeshInstance3D.new()
		gm.name = "Merged_" + part
		gm.mesh = am
		gm.material_override = src.material_override
		gm.layers = (src as VisualInstance3D).layers
		gm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gm.visible = part != "lanes" or not whole_look
		root.add_child(gm)
		for nd in nodes:
			nd.visible = false
	_merged[b] = root
	_merged_prisms[b] = prisms
	layer(&"buildings").add_child(root)
	for p: int in prisms:
		if _w_over.has(p) or _hide_over.has(p):
			_write_prism_w(p, float(_w_over[p]) if _w_over.has(p) else _prism_w_now(p))


## AAA-2 (MATERIAL_SPEC 3): selects the prisms that draw with their own fgrid facet geometry (`NetrunFgrid`: flat triangles of
## `aaa.grit.cell` BU, jittered along the wall and its normal from the building's seed). A Callable(prism: Dictionary, index: int) -> bool; an
## invalid one (the default) draws every building from the family meshes as the page does. Set before the model is given.
var grit_filter: Callable = Callable()
## prism key + height -> its fgrid mesh (kept across chunk rebuilds).
var _grit_meshes: Dictionary = {}


## One building (prism `n`) as its own one-instance MultiMesh with the fgrid mesh of its footprint and seed; appended to `out`.
func _add_grit(node: Node3D, n: int, out: Array) -> void:
	var pr: Dictionary = model.prisms[n]
	var mk := "%d|%.3f|%.3f" % [int(pr["key"]), float(pr["y0"]), float(pr["h"])]
	if not _grit_meshes.has(mk):
		_grit_meshes[mk] = NetrunFgrid.mesh_of(pr["poly"], float(pr["y0"]), float(pr["h"]), int(pr["key"]))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = _grit_meshes[mk]
	mm.instance_count = 1
	mm.buffer = CityMeshKit.instance_buffer(cfg, model.prisms, PackedInt32Array([n]), _inks, model.city_seed, art_look, true)
	mm.custom_aabb = model.chunk_aabb(pr["chunk"])
	_inst_of[n] = [mm, 0]
	if _w_over.has(n) or _hide_over.has(n):
		_write_prism_w(n, float(_w_over[n]) if _w_over.has(n) else _prism_w_now(n))
	var mi := MultiMeshInstance3D.new()
	mi.name = "Grit_%d" % n
	mi.multimesh = mm
	mi.material_override = _building_mat
	mi.layers = 1 << (WORLD_LAYER - 1)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(mi)
	out.append(mi)


## One MultiMesh per building family of prisms `ids` under `node` into `out` (family key ->
## MultiMeshInstance3D); `far`: at the far LOD (M14 perf slice), shadows per `far_lod_shadows`.
func _add_families(key: Vector2i, node: Node3D, ids_all: PackedInt32Array, out: Dictionary, far: bool) -> void:
	if ids_all.is_empty():
		return
	var fams := CityMeshKit.families_of(cfg, model.prisms, ids_all, model.city_seed)
	var keys: Array = fams.keys()
	IdSort.sort_ids(keys)
	var lod := CityLod.far_level(cfg, building_lod) if far else maxi(0, building_lod)
	var shadows: bool = quality["shadows"] and (not far or cfg.far_lod_shadows or (whole_look and cfg.whole_far_shadows))
	for fk: int in keys:
		var ids: PackedInt32Array = fams[fk]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = CityMeshKit.family_mesh(cfg, fk, lod)
		mm.instance_count = ids.size()
		var buf := CityMeshKit.instance_buffer(cfg, model.prisms, ids, _inks, model.city_seed, art_look, true)
		mm.buffer = buf
		# A buffer written whole does not refresh the MultiMesh's bounds: the chunk's box
		# (its prisms) is the cull box.
		mm.custom_aabb = model.chunk_aabb(key)
		for i in ids.size():
			_inst_of[ids[i]] = [mm, i]
			if _w_over.has(ids[i]) or _hide_over.has(ids[i]):
				_write_prism_w(ids[i], float(_w_over[ids[i]]) if _w_over.has(ids[i]) else _prism_w_now(ids[i]))
		var mi := MultiMeshInstance3D.new()
		mi.name = ("Far_%d" if far else "Fam_%d") % fk
		mi.multimesh = mm
		mi.material_override = _building_mat
		mi.layers = 1 << (WORLD_LAYER - 1)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if merge_chunks > 0:
			mi.set_meta(&"merge_buf", buf)  # PERF2: the block merge reads the instances from here (a MultiMesh buffer read is a GPU readback)
			mi.set_meta(&"merge_ids", ids)
		node.add_child(mi)
		out[fk] = mi


func _apply_building_lod() -> void:
	for key: Vector2i in _chunks:
		var fams: Dictionary = _chunks[key]["families"]
		for fk: int in fams:
			(fams[fk] as MultiMeshInstance3D).multimesh.mesh = CityMeshKit.family_mesh(cfg, fk, building_lod)
		var far: Dictionary = _chunks[key].get("far_families", {})
		for fk: int in far:
			(far[fk] as MultiMeshInstance3D).multimesh.mesh = CityMeshKit.family_mesh(cfg, fk, CityLod.far_level(cfg, building_lod))
	for b: Vector3i in _merged:
		for c: Node in (_merged[b] as Node).get_children():
			if c.has_meta(&"merge_fam"):
				var mf: Array = c.get_meta(&"merge_fam")
				(c as MultiMeshInstance3D).multimesh.mesh = CityMeshKit.family_mesh(cfg, int(mf[1]), CityLod.far_level(cfg, building_lod) if bool(mf[0]) else building_lod)
	if not _holo_outline_req.is_empty():
		_rebuild_holo_outlines()  # RV5: the outline copies take the new level's meshes


# --- Far LOD (M14 perf slice) ------------------------------------------------------------------

## The keep rect (world X/Z, snapped by CityLod.snap_keep; no area = far LOD off) and the lean
## (BU of ground per BU of height) the far LOD tests buildings against (CityLod.prism_far).
var far_keep: Rect2 = Rect2()
var far_lean: float = 0.0


## M14 perf slice (art director's approach): buildings outside world rect `keep` (X/Z; no area:
## none) draw at the far LOD (CityLod.prism_far with lean `lean`). The rect is held with
## hysteresis and snapped outward (CityLod.keep_next), and only the built chunks whose far set
## changes are rebuilt, so the same rect set again (a still camera, or a pan or drift that
## unprojects nearly the same world rect) changes nothing.
func set_far_lod(keep: Rect2, lean: float) -> void:
	var k := CityLod.keep_next(cfg, far_keep, keep)
	if k == far_keep and is_equal_approx(lean, far_lean):
		return
	far_keep = k
	far_lean = lean
	if model == null:
		return
	for key: Vector2i in _chunks.keys():
		var idx := _chunk_prisms(key)
		var split := CityLod.split_far(cfg, model.prisms, idx, far_keep, far_lean)
		if far_signature(split["far"]) != int(_chunks[key].get("far_sig", 0)):
			_free_chunk(key)
			_build_chunk(key)


## The ink box (this view's px; no area: the ink runs everywhere): set_ink_keep.
var ink_keep: Rect2 = Rect2()


## M14 perf slice (HQ idle): the post pass draws its ink edges only inside `px_rect` (this
## view's px), fading out over `far_ink_feather_share` of the view's height past it; a rect with
## no area (or `far_lod_skip_ink` off) turns the cut off (ink everywhere).
func set_ink_keep(px_rect: Rect2) -> void:
	ink_keep = px_rect if px_rect.has_area() and cfg.far_lod_on and cfg.far_lod_skip_ink else Rect2()
	if _post == null:
		return
	_post.set_shader_parameter(&"ink_keep_on", ink_keep.has_area())
	if ink_keep.has_area():
		_post.set_shader_parameter(&"ink_keep", Vector4(ink_keep.position.x, ink_keep.position.y, ink_keep.end.x, ink_keep.end.y))
		_post.set_shader_parameter(&"ink_keep_feather", cfg.far_ink_feather_share * float(size.y))


## G1: true while the host runs the 2D finish (set_finish_2d).
var finish_2d: bool = false


## G1: the 2D finish material for this view's quality tier (null when the grade is off or lite).
func finish_material() -> ShaderMaterial:
	return CityGradeLook.finish_material(int(quality.get("tier", 0)))


## G1: tells the post whether the host runs the 2D finish (vignette, scanlines and grain then leave the 3D post).
func set_finish_2d(on: bool) -> void:
	finish_2d = on
	if _post != null:
		_post.set_shader_parameter(&"g1_finish_2d", on)


## LOOK-TOOLBOX: this view's post material (city_post), for a caller that owns a preset of its own (the combat
## backdrop's ink and grime: CityConfig.backdrop_post); null before the scene is built.
## LOOK-TOOLBOX: the whole-city dressing's node (CityA2Dress: port, cranes, ships, helicopters), or null.
func dress_node() -> Node3D:
	return (_a2_hqs["~dress"] as Dictionary).get("node") as Node3D if _a2_hqs.has("~dress") else null


## The ground material (the zoom rules clear the street camera forecourt of trees through it).
func ground_material() -> ShaderMaterial:
	return _ground_mat


func post_material() -> ShaderMaterial:
	return _post


## Round 43: the raid-mode grade. While a raid is forecast, revealed and played the city steps back so the raid marks lead (a view-only dim: it changes no game state). `on` blends the grade in (or out)
## over `look.raid_grade_secs`; `immediate` jumps (tests, captures). The numbers are TideLookData `raid_grade_*`. What draws after the post pass (the tide ribbon, the raid FX, the UI) stays ungraded.
func set_raid_grade(on: bool, look: TideLookData, immediate: bool = false) -> void:
	_raid_look = look
	_raid_target = 1.0 if on else 0.0
	if _raid_tween != null and _raid_tween.is_valid():
		_raid_tween.kill()
	_raid_tween = null
	if look == null or immediate or look.raid_grade_secs <= 0.0 or not is_inside_tree() or not can_render():
		_apply_raid_k(_raid_target)
		return
	_raid_tween = create_tween()
	_raid_tween.tween_method(_apply_raid_k, _raid_k, _raid_target, look.raid_grade_secs * absf(_raid_target - _raid_k))


## The raid grade's blend now (0 = off, 1 = full) and where it is heading.
func raid_grade_k() -> float:
	return _raid_k


func raid_grade_target() -> float:
	return _raid_target


var _raid_k: float = 0.0
var _raid_target: float = 0.0
var _raid_haze: float = 1.0
var _raid_look: TideLookData = null
var _raid_tween: Tween = null
var _neon_haze_mat: ShaderMaterial = null


func _apply_raid_k(k: float) -> void:
	_raid_k = clampf(k, 0.0, 1.0)
	if _raid_look != null:
		_raid_haze = _raid_look.raid_grade_haze
	if _post != null and _raid_look != null:
		_post.set_shader_parameter(&"raid_mix", _raid_k)
		_post.set_shader_parameter(&"raid_building", _raid_look.raid_grade_building)
		_post.set_shader_parameter(&"raid_neon", _raid_look.raid_grade_neon)
		_post.set_shader_parameter(&"raid_ground", _raid_look.raid_grade_ground)
		_post.set_shader_parameter(&"raid_water", _raid_look.raid_grade_water)
	if _neon_haze_mat != null:
		_neon_haze_mat.set_shader_parameter(&"raid_k", lerpf(1.0, _raid_haze, _raid_k))


## The ink weight (0..1) the post pass gives view pixel `p` (CPU mirror of city_post's ink box).
func ink_weight(p: Vector2) -> float:
	if not ink_keep.has_area():
		return 1.0
	var d := (ink_keep.position - p).max(p - ink_keep.end).max(Vector2.ZERO)
	return 1.0 - smoothstep(0.0, maxf(cfg.far_ink_feather_share * float(size.y), 0.001), d.length())


## A far set's signature (its prism indices; an empty set is 0).
static func far_signature(far: PackedInt32Array) -> int:
	return 0 if far.is_empty() else hash(far)


## The chunk's prisms the view draws (the hidden HQs, the cleared and cut ones left out).
func _chunk_prisms(key: Vector2i) -> PackedInt32Array:
	var idx := PackedInt32Array()
	for n: int in model.chunks[key]["prisms"]:
		var pr := model.prisms[n]
		if pr.get("hq", false) and _hidden_hq.has(pr["terr"]):
			continue
		if zr_hidden.has(n) or wall_skip.has(n) or (not pocket_lots.is_empty() and pocket_lots.has((pr["cell"] as Rect2i).position) and (pr["cell"] as Rect2i).size == Vector2i.ONE) or _in_cleared(pr["centre"]) or in_view_cut(pr["centre"], float(pr["y0"]) + float(pr["h"])):
			continue
		idx.append(n)
	return idx


## The built chunks' buildings by LOD: {"near": prisms at the view's LOD, "far": at the far LOD}
## (tests, the perf probe).
func far_lod_counts() -> Dictionary:
	var near := 0
	var far := 0
	for key: Vector2i in _chunks:
		for mi: MultiMeshInstance3D in (_chunks[key]["families"] as Dictionary).values():
			near += mi.multimesh.instance_count
		near += (_chunks[key]["grit"] as Array).size()
		for mi: MultiMeshInstance3D in (_chunks[key].get("far_families", {}) as Dictionary).values():
			far += mi.multimesh.instance_count
	return {"near": near, "far": far}


## The LOD prism `n` draws at now (-1: not drawn in a built chunk): tests.
func prism_lod(n: int) -> int:
	if model == null or n < 0 or n >= model.prisms.size():
		return -1
	var key: Vector2i = model.prisms[n].get("chunk", Vector2i(-99999, -99999))
	if not _chunks.has(key) or not _chunk_prisms(key).has(n):
		return -1
	return CityLod.far_level(cfg, building_lod) if CityLod.prism_far(cfg, model.prisms[n], far_keep, far_lean) else maxi(0, building_lod)


## Chunks placed so far (tests, the perf probe).
func chunks_built() -> int:
	return _chunks.size()


## M14 12Q-RAID: the model is built and every chunk is placed (the view draws the whole city;
## `model_ready` has fired).
func built() -> bool:
	return model != null and _pending.is_empty() and _stage_steps.is_empty()


# --- Landmarks: the art pass's own models (5b), never re-modelled -----------------------------

## Where 5b's landmark glTFs live (assets/city/landmarks/<corp>/<file>, with a manifest).
const LANDMARKS_DIR := "res://assets/city/landmarks"
## The Cell's district (5b): its own street grid of buildings whose windows draw the fist.
const CELL := &"rebel_cell"
const CELL_DISTRICT_FILE := "rebel_cell_district.glb"
## Share of a landmark's ground box its procedural neighbours give way inside (its edges
## keep the street's own buildings).
const CLEAR_SHARE := 0.92


## Places every corporation's HQ landmark glTF on its HQ lot (the stand-in tower goes) and
## the Cell's district glTF on the Cell's district (the procedural buildings under it go),
## with 5b's LandmarkMaterials (night). A landmark whose file is missing keeps the stand-in.
func place_landmarks() -> void:
	var look := load(LandmarkMaterials.LOOK_PATH) as LandmarkLook
	var corps: Array = model.hqs.keys()
	IdSort.sort_ids(corps)
	for corp: StringName in corps:
		var path := "%s/%s/%s_hq.glb" % [LANDMARKS_DIR, corp, corp]
		if _place_landmark(corp, path, landmark_slot(corp), look):
			hide_stand_in(corp)
	var centre := CityPlan.for_seed(city_seed).hq_of(CELL) + Vector2(NeonCity.HQ_LOTS, NeonCity.HQ_LOTS) * 0.5
	_place_landmark(CELL, "%s/%s/%s" % [LANDMARKS_DIR, CELL, CELL_DISTRICT_FILE], cell_district_slot(centre), look)
	_place_site_landmark()
	_whole_cell_district()
	_place_solace_park()


## LOOK Solace park: the district's park drawn from the layout (CitySolaceParkKit) over the park lots, with its 3-tier plinth. The landmark
## glb's own plinth node is switched off when this one stands (one plinth only).
var solace_park_node: MeshInstance3D = null
var _solace_park_mat: ShaderMaterial = null


func _place_solace_park() -> void:
	if solace_park_node != null or not cfg.solace_park_draw or model == null or not can_render():
		return
	var m := CityMeshKit.mesh_of_arrays(product(cfg, model, &"solace_park"))  # PERF3: once per city, shared by the map and street
	if m == null:
		return
	_solace_park_mat = ShaderMaterial.new()
	_solace_park_mat.shader = SOLACE_PARK_SHADER
	solace_park_node = MeshInstance3D.new()
	solace_park_node.name = "SolacePark"
	solace_park_node.mesh = m
	solace_park_node.material_override = _solace_park_mat
	solace_park_node.layers = 1 << (WORLD_LAYER - 1)
	solace_park_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_to_layer(&"props", solace_park_node)
	_solace_park_look()
	if landmarks.has(&"solace"):
		var plinth := (landmarks[&"solace"] as Node3D).find_child("solace_hq__plinth", true, false) as Node3D
		if plinth != null:
			plinth.scale = Vector3.ZERO


func _solace_park_look() -> void:
	if _solace_park_mat == null:
		return
	_solace_park_mat.set_shader_parameter(&"look_blend", look_blend)
	_solace_park_mat.set_shader_parameter(&"night", night_share)
	var aaa := not _compound_aaa.is_empty()
	_solace_park_mat.set_shader_parameter(&"lit_k", cfg.hq_page_park_lit_k if aaa else 1.0)
	_solace_park_mat.set_shader_parameter(&"lawn_k", cfg.hq_page_lawn_k if aaa else 1.0)
	var on := not _compound_aaa.is_empty() and _hq_pool_at != Vector3.INF
	var pr := 35.0
	var pk := CitySolaceParkKit.data(city_seed)
	if not pk.is_empty():
		pr = float((pk["plinth"] as Dictionary).get("radius_bu", pr))
	_solace_park_mat.set_shader_parameter(&"pool", Vector4(_hq_pool_at.x, _hq_pool_at.y + cfg.solace_plinth_top, _hq_pool_at.z, pr * cfg.hq_page_pool_plinth.y) if on else Vector4())
	var pc := cfg.hq_page_pool_color
	_solace_park_mat.set_shader_parameter(&"pool_col", Vector3(pc.r, pc.g, pc.b) * cfg.hq_page_pool_plinth.x if on else Vector3.ZERO)


## PG5 (designer ruling 2026-11-19, 2: "Rescale [the Rebel Cell district] to match the city scale. It shouldn't be treated special"):
## the Cell's district glTF was built at the legacy lot (manifest: 1 lot = 6 BU), so it stands scaled by the lot ratio
## (`CityScaleConfigData.retune_k`, 36.36 / 6) and covers the same lots as every other district; centred on the district's lots.
func cell_district_slot(centre: Vector2) -> Transform3D:
	return Transform3D(cell_district_basis(cfg), ground_world(centre))


## PG5: the Cell's district glTF basis under config `c`: uniform scale by the lot ratio (1 without a scale).
static func cell_district_basis(c: CityConfig) -> Basis:
	var k := c.scale.retune_k() if c.scale != null else 1.0
	return Basis().scaled(Vector3.ONE * k)


## LOOK L5 (the designer): under the whole-city pose the Cell's blocks are the city's ordinary mix: the Cell's district
## glTF hides and the procedural buildings under it come back; off the pose the district returns.
var _cell_clear_held: Rect2 = Rect2()


func _whole_cell_district() -> void:
	if not landmarks.has(CELL):
		return
	var node := landmarks[CELL] as Node3D
	if whole_look and _cleared_by.has(CELL) and not _cell_clear_held.has_area():
		_cell_clear_held = _cleared_by[CELL]
		_cleared.erase(_cell_clear_held)
		node.visible = false
		_rebuild_under(_cell_clear_held)
	elif not whole_look and _cell_clear_held.has_area():
		_cleared.append(_cell_clear_held)
		var r := _cell_clear_held
		_cell_clear_held = Rect2()
		node.visible = true
		_rebuild_under(r)


func _place_landmark(corp: StringName, path: String, at: Transform3D, look: LandmarkLook) -> bool:
	if landmarks.has(corp) or compounds.has(corp) or not ResourceLoader.exists(path):
		return false  # ART-8 8w: a staged compound stands there instead
	var scene := load(path) as PackedScene
	if scene == null:
		return false
	var node := scene.instantiate() as Node3D
	node.name = "Landmark_%s" % corp
	landmark_mats[corp] = LandmarkMaterials.apply(node, look, _landmark_corp(corp), not _landmarks_night)
	var plinth := node.find_child("solace_hq__plinth", true, false) as Node3D
	if plinth != null:  # LOOK Solace S2: exported switched off (scale 0); cfg.solace_plinth turns it on
		plinth.scale = Vector3.ONE if cfg.solace_plinth and (not cfg.solace_park_draw or CitySolaceParkKit.data(city_seed).is_empty()) else Vector3.ZERO  # the park kit draws the layout's plinth
	if look_blend > 0.0:
		NetrunShaderKit.dim_landmarks(landmark_mats, look_blend)
	node.transform = at
	add_to_layer(&"landmarks", node)
	landmarks[corp] = node
	var holo_spec: Dictionary = (look.crown_holo_by_corp.get(corp, {}) as Dictionary).duplicate()
	var hs := HqCompoundStage.hq_scale(cfg, corp)
	if hs != 1.0:  # S9c: the crown hologram grows with its building
		for k in ["r", "h", "lift"]:
			if holo_spec.has(k):
				holo_spec[k] = float(holo_spec[k]) * hs
	# PERF4: the landmark's roof height and footprint (every triangle read back from its meshes, ~0.1 s each) once per scene,
	# placement and plinth: the map's and the street's views of one city place the same landmarks
	var lm_key := "%s|%s|%s|%s|%s" % [path, str(at), str(plinth.scale if plinth != null else Vector3.ZERO), str(_landmarks_night), cfg.resource_path]
	if not _landmark_geo.has(lm_key):
		_landmark_geo[lm_key] = {"top": _landmark_top(corp, at.origin.y)}
		while _landmark_geo.size() > LANDMARK_GEO_KEEP:
			_landmark_geo.erase(_landmark_geo.keys()[0])
	var geo: Dictionary = _landmark_geo[lm_key]
	var holo := CityCrownHolo.build(holo_spec, Vector3(at.origin.x, float(geo["top"]), at.origin.z))  # S9.2: crown hologram at the slot
	if holo != null:
		node.get_parent().add_child(holo)
		holo.name = "CrownHolo_%s" % corp
	var box := _ground_box(node)
	if box.has_area():
		var r := Rect2(box.get_center() - box.size * CLEAR_SHARE * 0.5, box.size * CLEAR_SHARE)
		_cleared.append(r)
		_cleared_by[corp] = r
		# Parity S-ARENA round 2: inside its box only the lots the landmark stands on give way
		# (not the ground under its light beams, nor its yard's open corners: blank lots).
		if corp != CELL:  # the Cell's district brings its own street grid: its whole box gives way
			if not geo.has("foot"):
				geo["foot"] = footprint_lots(node, cfg)
			_clear_masks[r] = geo["foot"]
	if corp == CELL:
		LandmarkMaterials.set_reveal(landmark_mats[corp], cell_reveal)
		LandmarkMaterials.show_dispatch(node, cell_dispatch)
	return true


## PERF4: each placed landmark's roof height and footprint lots (scene, placement, plinth, night, config -> {top, foot}), the
## newest LANDMARK_GEO_KEEP.
static var _landmark_geo: Dictionary = {}
const LANDMARK_GEO_KEEP := 32


## ART-5 5e: the materials of each placed landmark (key -> LandmarkMaterials.apply's
## result), for the reveal and the day / night look.
var landmark_mats: Dictionary = {}
## ART-5 5e: the Cell's blackout reveal (0 the sector fully lit .. 1 the fist revealed) and
## which fist its windows draw (DISPATCH's when true, else home's).
## Motion.run tweens it (`cell_fist_reveal`); setting it restyles the Cell's windows.
var cell_reveal: float = 1.0:
	set(q):
		cell_reveal = clampf(q, 0.0, 1.0)
		if landmark_mats.has(CELL):
			LandmarkMaterials.set_reveal(landmark_mats[CELL], cell_reveal)
var cell_dispatch: bool = false
## ART-5 5e: the Site landmark placed (5b's `<corp>_site.glb`): {"corp", "lot"} or {}.
var site_landmark: Dictionary = {}
## Key of the Site landmark in `landmarks` / `landmark_mats`.
const SITE_KEY := &"site"


## The corporation whose tint a landmark key takes (the Site landmark's is its corp's).
func _landmark_corp(key: StringName) -> StringName:
	return StringName(site_landmark.get("corp", key)) if key == SITE_KEY else key


## ART-5 5e: the Cell's blackout reveal (bible 4.4, round 34 `map_fist_reveal`): 0 the
## sector fully lit and washed out, 1 the ring and the hand's lines dark and the fist shown.
func set_cell_reveal(q: float) -> void:
	cell_reveal = q


## ART-5 5e: the motion entry of the Cell's blackout reveal.
const CELL_REVEAL_MOTION := &"cell_fist_reveal"


## ART-5 5e: plays the Cell's blackout reveal (`cell_fist_reveal`: the sector lit, then its
## lights go dark until the fist shows). Under reduce effects, reduce motion, headless or
## with the entry off it shows the fist at once (returns null). MotionSkip: Motion.settle on
## `cell_reveal` ends it.
func play_cell_reveal() -> Tween:
	if Settings.reduce_motion or not Motion.live(CELL_REVEAL_MOTION):
		Motion.settle(self, ^"cell_reveal")
		cell_reveal = 1.0
		return null
	cell_reveal = 0.0
	_reveal = Motion.run(CELL_REVEAL_MOTION, self, ^"cell_reveal", 1.0)
	return _reveal


var _reveal: Tween = null


## MotionSkip (FIX-REDS M14, a short motion: `register_passive`): true while the Cell's
## blackout reveal plays.
func motion_running() -> bool:
	return _reveal != null and _reveal.is_valid() and _reveal.is_running()


## MotionSkip: the reveal's end state (the fist shown).
func complete_motion() -> void:
	Motion.settle(self, ^"cell_reveal")
	cell_reveal = 1.0
	_reveal = null


## ART-5 5e: the Cell's district shows DISPATCH's fist (the REBEL_CELL campaign) or home's.
func show_cell_dispatch(on: bool) -> void:
	cell_dispatch = on
	if landmarks.has(CELL):
		LandmarkMaterials.show_dispatch(landmarks[CELL], on)


## ART-5 5e: places corporation `corp`'s Site landmark (5b's `<corp>_site.glb`) centred on
## lot point `lot` (lots; its 6 x 6 block's centre), facing lot +y as the locked renders;
## the procedural buildings under it give way (their chunks are rebuilt). An empty `corp`
## or a corp without a Site landmark removes it. Returns true when one stands.
func set_site_landmark(corp: StringName, lot: Vector2) -> bool:
	var want := {"corp": corp, "lot": lot} if corp != &"" else {}
	if want == site_landmark:
		return landmarks.has(SITE_KEY)
	_remove_site_landmark()
	site_landmark = want
	return _place_site_landmark()


## Places the Site landmark `site_landmark` asks for once the model is built (where the 3D
## city draws); its chunks are rebuilt when they already stand.
func _place_site_landmark() -> bool:
	if site_landmark.is_empty() or model == null or landmarks.has(SITE_KEY) or not can_render():
		return landmarks.has(SITE_KEY)
	var path := CityLandmarks.site_path(StringName(site_landmark["corp"]))
	if path == "":
		return false
	var look := load(LandmarkMaterials.LOOK_PATH) as LandmarkLook
	var before := _cleared.size()
	if not _place_landmark(SITE_KEY, path, Transform3D(Basis(), ground_world(site_landmark["lot"])), look):
		return false
	_rebuild_under(_cleared[before] if _cleared.size() > before else Rect2())
	if _under_compound(_ground_box(landmarks[SITE_KEY])):
		_hide_for_compound(SITE_KEY)  # ART-8 8w: a staged compound's lot wins
	return true


func _remove_site_landmark() -> void:
	if not landmarks.has(SITE_KEY):
		return
	var node: Node3D = landmarks[SITE_KEY]
	var box := _ground_box(node)
	var r := Rect2(box.get_center() - box.size * CLEAR_SHARE * 0.5, box.size * CLEAR_SHARE)
	for k in range(_cleared.size() - 1, -1, -1):
		if _cleared[k].is_equal_approx(r):
			_cleared.remove_at(k)
	node.queue_free()
	landmarks.erase(SITE_KEY)
	landmark_mats.erase(SITE_KEY)
	_cleared_by.erase(SITE_KEY)
	_hidden_for_compound.erase(SITE_KEY)
	_rebuild_under(r)


## Rebuilds the built chunks whose ground meets world X/Z rect `r`.
func _rebuild_under(r: Rect2) -> void:
	if not r.has_area() or model == null:
		return
	for key: Vector2i in _chunks.keys():
		var b := model.chunk_aabb(key)
		if Rect2(Vector2(b.position.x, b.position.z), Vector2(b.size.x, b.size.z)).intersects(r):
			_free_chunk(key)
			_build_chunk(key)


## Every placed landmark's materials again in the day or night look (set_night_share).
func _restyle_landmarks() -> void:
	var look := load(LandmarkMaterials.LOOK_PATH) as LandmarkLook
	for key: StringName in landmarks:
		landmark_mats[key] = LandmarkMaterials.apply(landmarks[key], look, _landmark_corp(key), not _landmarks_night)
	for st: String in _a2_hqs:
		var hq: Dictionary = _a2_hqs[st]
		hq["mats"] = LandmarkMaterials.apply(hq["node"], look, hq["key"], not _landmarks_night)
	_prop_mats.clear()
	for nm: StringName in _prop_meshes:
		_style_prop_mesh(nm)
	if look_blend > 0.0:
		NetrunShaderKit.dim_landmarks(landmark_mats, look_blend)
	_whole_landmarks()
	# ART-3 6w: the uplink pads take the new look too.
	_uplink_meshes.clear()
	if not uplink_pads.is_empty():
		set_uplink_pads(uplink_pads)
	cell_reveal = cell_reveal


## The X/Z box of every mesh under `node` (world).
static func _ground_box(node: Node3D) -> Rect2:
	var out := Rect2()
	var first := true
	for mi in node.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		var b := m.global_transform * m.mesh.get_aabb() if m.is_inside_tree() else (node.transform * m.transform) * m.mesh.get_aabb()
		var r := Rect2(Vector2(b.position.x, b.position.z), Vector2(b.size.x, b.size.z))
		out = r if first else out.merge(r)
		first = false
	return out


func _in_cleared(c: Vector2) -> bool:
	for r in _cleared:
		if r.has_point(c):
			var mask: Variant = _clear_masks.get(r)
			if mask == null or (mask as Dictionary).has(_lot_of(cfg, c)):
				return true
	return false


## Parity S-ARENA round 2: footprint masks of the landmarks' cleared rects (Rect2 -> {lot: true}).
var _clear_masks: Dictionary = {}


static func _lot_of(c: CityConfig, w: Vector2) -> Vector2i:
	var l := CityIsoCamera.world_to_lot(c, Vector3(w.x, 0.0, w.y))
	return Vector2i(floori(l.x), floori(l.y))


## B-103 (view only): the lots a landmark or staged compound took from the procedural city (lot -> true): the solid lots the zoom staging never melts (CityZoomRun).
func cleared_lots() -> Dictionary:
	var out := {}
	for r in _cleared:
		var a := CityIsoCamera.world_to_lot(cfg, Vector3(r.position.x, 0.0, r.position.y))
		var b := CityIsoCamera.world_to_lot(cfg, Vector3(r.end.x, 0.0, r.end.y))
		for y in range(floori(minf(a.y, b.y)), ceili(maxf(a.y, b.y))):
			for x in range(floori(minf(a.x, b.x)), ceili(maxf(a.x, b.x))):
				var l := Vector2i(x, y)
				var w := CityIsoCamera.lot_to_world(cfg, Vector2(l) + Vector2(0.5, 0.5))
				var c := Vector2(w.x, w.z)
				if r.has_point(c) and _in_cleared(c):
					out[l] = true
	return out


## The lots (world lot grid, Vector2i -> true) a landmark `node` stands on: under every
## triangle of its meshes (beams left out: CityConfig.landmark_footprint_skip) that reaches
## the ground (below landmark_footprint_ground BU) and rises (above landmark_footprint_rise
## BU), grown by landmark_footprint_grow lots so its neighbours keep clear of its walls.
static func footprint_lots(node: Node3D, c: CityConfig) -> Dictionary:
	var out := {}
	for mi in node.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null or _named_any(String(m.name), c.landmark_footprint_skip):
			continue
		var xf := m.global_transform if m.is_inside_tree() else node.transform * m.transform
		for s in m.mesh.get_surface_count():
			var arr := m.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
			var n := idx.size() if not idx.is_empty() else v.size()
			for t in range(0, n - 2, 3):
				var a := xf * v[idx[t] if not idx.is_empty() else t]
				var b := xf * v[idx[t + 1] if not idx.is_empty() else t + 1]
				var d := xf * v[idx[t + 2] if not idx.is_empty() else t + 2]
				if minf(a.y, minf(b.y, d.y)) > c.landmark_footprint_ground or maxf(a.y, maxf(b.y, d.y)) < c.landmark_footprint_rise:
					continue
				var lo := _lot_of(c, Vector2(minf(a.x, minf(b.x, d.x)), minf(a.z, minf(b.z, d.z))))
				var hi := _lot_of(c, Vector2(maxf(a.x, maxf(b.x, d.x)), maxf(a.z, maxf(b.z, d.z))))
				for y in range(lo.y - c.landmark_footprint_grow, hi.y + c.landmark_footprint_grow + 1):
					for x in range(lo.x - c.landmark_footprint_grow, hi.x + c.landmark_footprint_grow + 1):
						out[Vector2i(x, y)] = true
	return out


static func _named_any(s: String, words: PackedStringArray) -> bool:
	for w in words:
		if s.contains(w):
			return true
	return false


# --- HQ compounds: 8p's models staged for an HQ run (ART-8 8w) --------------------------------

## Compounds staged with the AAA-2 look (LOOK Solace HQ): the page's look blend returns to 0 when they go.
var _compound_aaa: Dictionary = {}
## The Bloom look on the view (set_bloom) and the nodes it added (the ribbons, the haze).
var _bloom: Dictionary = {}
var _bloom_nodes: Array[Node] = []
var _compound_fog: Dictionary = {}
## The view before the aaa2 page took it ({"look_blend", "whole_look", "exposure"}), and the page's own look-on running.
var _aaa_prev: Dictionary = {}
var _aaa_staging: bool = false
## The aaa2 compound's origin (world; INF without one): the centre of the helix' green pool.
var _hq_pool_at: Vector3 = Vector3.INF


## The compound key of `corp` in the cleared rects.
static func compound_key(corp: StringName) -> StringName:
	return StringName("compound_%s" % corp)


## Stages `corp`'s HQ compound (8p's glTF, HqCompoundStage's place) for its HQ run: the
## corp's landmark (for the Cell its district: the canyon runs through it) and the stand-in
## tower go, the landmark's cleared lot comes back, the compound's own footprint is cleared
## and the chunks under either rebuild. Returns the compound's node (null headless or when
## it has no model). Staging twice is a no-op.
func stage_compound(corp: StringName) -> Node3D:
	if compounds.has(corp):
		return compounds[corp]
	var m := HqCompoundStage.manifest(corp)
	if m.is_empty():
		return null
	var hq_rect: Rect2i = model.hqs.get(corp, Rect2i()) if model != null else Rect2i()
	var at := HqCompoundStage.place(cfg, corp, m, hq_rect)
	var dirty: Array[Rect2] = []
	if landmarks.has(corp):
		(landmarks[corp] as Node3D).visible = false
	if _cleared_by.has(corp):
		var old: Rect2 = _cleared_by[corp]
		_cleared.erase(old)
		dirty.append(old)
	var fp := HqCompoundStage.footprint_rect(m, at)
	_cleared.append(fp)
	_cleared_by[compound_key(corp)] = fp
	dirty.append(fp)
	var fr := float((m.get("footprint", {}) as Dictionary).get("radius", 0.0))
	if fr > 0.0:  # LOOK Solace HQ: a round footprint (plinth + park ring): only the lots under the circle give way
		_clear_masks[fp] = _circle_lots(at, fr * HqCompoundStage.hq_scale(cfg, corp))
	# ART-5 5e's Site landmark (and its cleared block) gives way inside the compound too; the
	# roof props follow the cleared prisms (they ride the rebuilt chunks).
	if landmarks.has(SITE_KEY) and fp.intersects(_ground_box(landmarks[SITE_KEY])):
		_hide_for_compound(SITE_KEY)
	var node: Node3D = null
	var path := HqCompoundStage.model_path(corp, m)
	if can_render() and path != "" and ResourceLoader.exists(path):
		var scene := load(path) as PackedScene
		if scene != null:
			node = scene.instantiate() as Node3D
			node.name = "Compound_%s" % corp
			if HqSolaceMaterials.wants(m):  # LOOK Solace HQ: the plates' AAA-2 look (PBR roles, interior-mapped windows); the page goes AAA-2
				HqSolaceMaterials.apply(node, corp, m)
				_enter_aaa_page(corp, node, at)
			else:
				_aaa_page_off()  # a plain compound is not the aaa2 page: the view goes back first
				HqCompoundMaterials.apply(node, load(LandmarkMaterials.LOOK_PATH) as LandmarkLook, corp, false)
			node.transform = at
			add_to_layer(&"landmarks", node)
	compounds[corp] = node
	_stand_in_was_hidden[corp] = _hidden_hq.has(corp)
	_hidden_hq[corp] = true
	_rebuild_chunks_under(dirty)
	if not _bloom.is_empty() and node != null:  # a Bloom look set before the page staged
		_bloom_apply()
	return node


## The lots (world lot grid, Vector2i -> true) whose centre lies within `radius` BU of the placed compound's origin.
func _circle_lots(at: Transform3D, radius: float) -> Dictionary:
	var out := {}
	var o := Vector2(at.origin.x, at.origin.z)
	var span := Rect2(o - Vector2.ONE * radius, Vector2.ONE * radius * 2.0)
	var lo := _lot_of(cfg, span.position)
	var hi := _lot_of(cfg, span.end)
	for y in range(mini(lo.y, hi.y) - 1, maxi(lo.y, hi.y) + 2):
		for x in range(mini(lo.x, hi.x) - 1, maxi(lo.x, hi.x) + 2):
			var w := CityIsoCamera.lot_to_world(cfg, Vector2(x + 0.5, y + 0.5))
			if Vector2(w.x, w.z).distance_to(o) <= radius:
				out[Vector2i(x, y)] = true
	return out


## The aaa2 HQ page takes the view for `corp`'s compound `node` at `at`: the view's own state is kept for _aaa_page_off, the
## page's look goes on (at once, or when the scene is built).
func _enter_aaa_page(corp: StringName, node: Node3D, at: Transform3D) -> void:
	if _compound_aaa.is_empty():
		_aaa_prev = {"look_blend": look_blend, "whole_look": whole_look, "exposure": _aaa_exposure}
	_compound_aaa[corp] = true
	if _env == null:  # staged before the scene is built (the HQ page stages before it mounts the view)
		ready.connect(_compound_look_on.bind(corp, node, at), CONNECT_ONE_SHOT)
	else:
		_compound_look_on(corp, node, at)


## The AAA-2 look of a staged compound: the page's look blend to 1 and the compound's volumetric haze.
func _compound_look_on(corp: StringName, node: Node3D, at: Transform3D) -> void:
	if not _compound_aaa.has(corp):
		return
	_aaa_staging = true
	_compound_look_on_body(corp, node, at)
	_aaa_staging = false


func _compound_look_on_body(corp: StringName, node: Node3D, at: Transform3D) -> void:
	_aaa_exposure = NetrunShaderKitAaa.exposure_at(1.0) * HqSolaceMaterials.PAGE_EXPOSURE_K
	_hq_pool_at = at.origin
	whole_look = true  # the plates' city: the whole-city AAA-2 look (lit windows, haze, grade), no toon bands
	_whole_building()  # (after the page's own overrides are in: `_compound_aaa` holds this corp)
	set_look_blend(1.0)
	_whole_building()  # again: the first look blend runs the netrun building setup (its concrete families, windows) over the page's
	_compound_fog[corp] = HqSolaceMaterials.add_fog(node, _env, at, HqSolaceMaterials.unit_k(HqCompoundStage.manifest(corp)))


## Gives the view back from the aaa2 HQ page: the compound's AAA-2 state goes (the page's look blend, whole-city look, exposure,
## ink / grain, haze and gains, building overrides) and the view returns to what it was before the page staged. Runs from
## unstage_compound and from any other caller taking the view (set_night_share: the combat backdrop). No-op without the state.
func _aaa_page_off() -> void:
	if _compound_aaa.is_empty():
		return
	_compound_aaa.clear()
	_hq_pool_at = Vector3.INF
	for f in _compound_fog.values():
		if is_instance_valid(f):
			(f as Node).queue_free()
	_compound_fog.clear()
	if _env != null:
		_env.volumetric_fog_enabled = false
	var prev := _aaa_prev
	_aaa_prev = {}
	_aaa_exposure = float(prev.get("exposure", 0.0))
	whole_look = bool(prev.get("whole_look", false))
	set_look_blend(float(prev.get("look_blend", 0.0)))
	if _building_mat != null:
		if _netrun_setup:
			NetrunShaderKit.setup_building(_building_mat)  # the netrun's concrete families and PBR gains over the page's
		_whole_building()
		var b: Dictionary = CityShaderConfigData.shipped().building
		for k: String in cfg.hq_page_building:
			if not cfg.whole_building.has(k) and not (k == "pbr_spec_k" and _netrun_setup):
				_building_mat.set_shader_parameter(StringName(k), float(b.get(k, cfg.whole_building_base.get(k, 0.0))))
		_building_mat.set_shader_parameter(&"kit_dark", 1.0)
		_building_mat.set_shader_parameter(&"kit_band_k", 1.0)
		_building_mat.set_shader_parameter(&"hq_pool", Vector4())
		_building_mat.set_shader_parameter(&"hq_pool_col", Vector3())
		var wc: Array[Vector3] = []
		for c: Color in (cfg.whole_window_colors if whole_look else cfg.window_colors):
			wc.append(Vector3(c.r, c.g, c.b))
		_building_mat.set_shader_parameter(&"window_colors", wc)
	_solace_park_look()
	_whole_road_glow()
	if not _last_day.is_empty():
		set_night_share(night_share, _last_day)  # the day look again (ramp, haze, grade, gains) without the page's


## Undoes stage_compound: the compound goes, the landmark and its cleared lot come back.
func unstage_compound(corp: StringName) -> void:
	if not compounds.has(corp):
		return
	if _compound_aaa.has(corp):
		_aaa_page_off()
	var node: Node3D = compounds[corp]
	if node != null and is_instance_valid(node):
		node.queue_free()
	compounds.erase(corp)
	var dirty: Array[Rect2] = []
	var key := compound_key(corp)
	if _cleared_by.has(key):
		var fp: Rect2 = _cleared_by[key]
		_cleared.erase(fp)
		_clear_masks.erase(fp)
		_cleared_by.erase(key)
		dirty.append(fp)
	if landmarks.has(corp):
		(landmarks[corp] as Node3D).visible = true
		if _cleared_by.has(corp):
			_cleared.append(_cleared_by[corp])
			dirty.append(_cleared_by[corp])
	if not bool(_stand_in_was_hidden.get(corp, false)):
		_hidden_hq.erase(corp)
	_stand_in_was_hidden.erase(corp)
	for k: StringName in _hidden_for_compound.keys():
		if landmarks.has(k) and not _under_compound(_ground_box(landmarks[k])):
			(landmarks[k] as Node3D).visible = true
			_hidden_for_compound.erase(k)
	if not landmarks.has(corp) and model != null and can_render():
		place_landmarks()  # a landmark skipped while the compound stood comes in now
	_rebuild_chunks_under(dirty)


## True when world ground rect `r` (X/Z) meets a staged compound's footprint.
func _under_compound(r: Rect2) -> bool:
	for corp: StringName in compounds:
		var fp: Rect2 = _cleared_by.get(compound_key(corp), Rect2())
		if fp.has_area() and fp.intersects(r):
			return true
	return false


func _hide_for_compound(key: StringName) -> void:
	(landmarks[key] as Node3D).visible = false
	_hidden_for_compound[key] = true


## True when world ground point `c` (X/Z) lies in a cleared rect (tests: the compound's
## footprint has no procedural buildings).
func is_cleared(c: Vector2) -> bool:
	return _in_cleared(c)


## B2 (review D1): shows or hides the asphalt plane round the city (`OuterGround`). A street-level
## close-up hides it: its grazing view reaches past the city's edge at the horizon, where the
## plane read as a bare band under the skyline; the night sky shows there instead.
func show_outer_ground(on: bool) -> void:
	_outer_ground_on = on
	var g := layer(&"ground")
	var outer := g.get_node_or_null(^"OuterGround") as Node3D if g != null else null
	if outer != null:
		outer.visible = on and land == null  # CITY-A2 r2: the land replaces the flat plane (no second slab under it)
	if land != null:
		land.visible = on


## Whether the asphalt plane round the city shows (tests).
func outer_ground_shown() -> bool:
	return _outer_ground_on


var _outer_ground_on: bool = true


## B2 (review D1): sets the close-up's view cut (see `_view_cut`; an empty Callable: none);
## `key` names it, so the same cut set again rebuilds nothing; the built chunks rebuild.
func set_view_cut(cut: Callable, key: String = "") -> void:
	if key == _view_cut_key and cut.is_valid() == _view_cut.is_valid():
		return
	_view_cut = cut
	_view_cut_key = key
	if model == null:
		return
	var keys: Array = _chunks.keys()
	keys.sort()
	for k: Vector2i in keys:
		_free_chunk(k)
		_build_chunk(k)


## True when a building at world ground point `c` (X/Z) with its roof at `top` (BU) is in the view
## cut (tests: it is not built).
func in_view_cut(c: Vector2, top: float) -> bool:
	return _view_cut.is_valid() and bool(_view_cut.call(c, top))


## Rebuilds the built chunks whose ground touches any of `rects` (world X/Z).
func _rebuild_chunks_under(rects: Array[Rect2]) -> void:
	if model == null or rects.is_empty():
		return
	var keys: Array = _chunks.keys()
	keys.sort()
	for key: Vector2i in keys:
		var r: Rect2i = model.chunks[key]["rect"]
		var a := lot_world(Vector2(r.position))
		var b := lot_world(Vector2(r.end))
		var area := Rect2(Vector2(minf(a.x, b.x), minf(a.z, b.z)), Vector2(absf(b.x - a.x), absf(b.z - a.z)))
		for rr in rects:
			if area.intersects(rr):
				_free_chunk(key)
				_build_chunk(key)
				break


# --- Roof props: the concept's own models (ART-5 5e, CityRoofProps) ---------------------------

## The roof props show at and below CityConfig.roof_props_below (bible 4.1: from raid zoom).
var _props_on: bool = false
## Prop name -> this view's copy of its mesh (its surfaces in the landmark materials).
var _prop_meshes: Dictionary = {}
var _prop_mats: Dictionary = {}


## One MultiMesh per prop on the chunk's prisms `idx` under `node` (shadows off); returns them.
func _add_roof_props(node: Node3D, idx: PackedInt32Array) -> Array:
	var out: Array = []
	if not zr_flat.is_empty():
		var keep := PackedInt32Array()
		for n: int in idx:
			if not zr_flat.has(n):
				keep.append(n)
		idx = keep
	var placed := CityRoofProps.place(cfg, model.prisms, idx)
	for nm in CityRoofProps.names():
		var xfs: Array = placed[nm]
		if xfs.is_empty():
			continue
		var mesh := _prop_mesh(nm)
		if mesh == null:
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = xfs.size()
		for k in xfs.size():
			mm.set_instance_transform(k, xfs[k])
		var mi := MultiMeshInstance3D.new()
		mi.name = "Props_%s" % nm
		mi.multimesh = mm
		mi.layers = 1 << (WORLD_LAYER - 1)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = _props_on and not _prop_hidden(mi)
		node.add_child(mi)
		out.append(mi)
	return out


## Roof props left off (CityRoofProps names; the combat backdrop's per-corp choice), and the setter that applies it to the built chunks.
var _hidden_props: PackedStringArray = PackedStringArray()


func set_hidden_props(names: PackedStringArray) -> void:
	if names == _hidden_props:
		return
	_hidden_props = names
	for key: Vector2i in _chunks:
		for mi: MultiMeshInstance3D in _chunks[key].get("props", []):
			mi.visible = _props_on and not _prop_hidden(mi)


func _prop_hidden(mi: MultiMeshInstance3D) -> bool:
	return _hidden_props.has(String(mi.name).trim_prefix("Props_"))


## This view's copy of prop `nm`'s mesh (null when the export is missing).
func _prop_mesh(nm: StringName) -> Mesh:
	if not _prop_meshes.has(nm):
		var src := CityRoofProps.mesh_of(nm)
		if src == null:
			return null
		_prop_meshes[nm] = src.duplicate()
		_style_prop_mesh(nm)
	return _prop_meshes[nm]


## Puts the landmark materials (day or night, no corporation tint) on prop `nm`'s mesh copy.
func _style_prop_mesh(nm: StringName) -> void:
	var src := CityRoofProps.mesh_of(nm)
	var m: Mesh = _prop_meshes[nm]
	if src == null or m == null:
		return
	var look := load(LandmarkMaterials.LOOK_PATH) as LandmarkLook
	for k in m.get_surface_count():
		var sm := src.surface_get_material(k)
		var mat_name := sm.resource_name if sm != null else ""
		if not _prop_mats.has(mat_name):
			_prop_mats[mat_name] = LandmarkMaterials.make(mat_name, look, &"", not _landmarks_night)
		m.surface_set_material(k, _prop_mats[mat_name])


## The roof props placed so far (tests, the perf probe): prop name -> instances.
func roof_prop_counts() -> Dictionary:
	var out := {}
	for key: Vector2i in _chunks:
		for mi: MultiMeshInstance3D in _chunks[key].get("props", []):
			var nm := String(mi.name).trim_prefix("Props_")
			out[nm] = int(out.get(nm, 0)) + mi.multimesh.instance_count
	return out


# --- Raid uplink pads: the concept's own pads and risers (ART-3 6w, RaidUplinkPads) ------------

## The raid's uplink pads shown (RaidUplinkPads.of records; empty: none) and their node.
var uplink_pads: Array[Dictionary] = []
var _uplinks: Node3D = null
## Piece -> this view's copy of its mesh (its surfaces in the landmark materials).
var _uplink_meshes: Dictionary = {}


## Shows the raid's building nodes as uplink pads: `pads` (RaidUplinkPads.of on this view's
## model) each get the concept's pad on the roof and its riser up the corner facing the
## node's street (shadows off; empty: none). A view: it reads the records it is given.
func set_uplink_pads(pads: Array[Dictionary]) -> void:
	uplink_pads = pads
	if _uplinks != null and is_instance_valid(_uplinks):
		_uplinks.queue_free()
	_uplinks = null
	if pads.is_empty() or not can_render():
		return
	_uplinks = Node3D.new()
	_uplinks.name = "UplinkPads"
	for p in pads:
		var xf := RaidUplinkPads.transforms(p)
		for piece: StringName in [RaidUplinkPads.PAD, RaidUplinkPads.RISER]:
			var mesh := _uplink_mesh(piece)
			if mesh == null:
				continue
			var mi := MeshInstance3D.new()
			mi.name = "%s_%s" % [piece, p["id"]]
			mi.mesh = mesh
			mi.transform = xf[piece]
			mi.layers = 1 << (WORLD_LAYER - 1)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_uplinks.add_child(mi)
	add_to_layer(&"props", _uplinks)


## The uplink pads placed now (tests, captures).
func uplink_count() -> int:
	return _uplinks.get_child_count() if _uplinks != null and is_instance_valid(_uplinks) else 0


## This view's copy of uplink piece `piece`'s mesh in the landmark materials (null when the
## export is missing).
func _uplink_mesh(piece: StringName) -> Mesh:
	if not _uplink_meshes.has(piece):
		var src := RaidUplinkPads.mesh_of(piece)
		if src == null:
			return null
		var m := src.duplicate() as Mesh
		var look := load(LandmarkMaterials.LOOK_PATH) as LandmarkLook
		for k in m.get_surface_count():
			var sm := src.surface_get_material(k)
			var mat_name := sm.resource_name if sm != null else ""
			if not _prop_mats.has(mat_name):
				_prop_mats[mat_name] = LandmarkMaterials.make(mat_name, look, &"", not _landmarks_night)
			m.surface_set_material(k, _prop_mats[mat_name])
		_uplink_meshes[piece] = m
	return _uplink_meshes[piece]


# --- THE BLOOM (A Necrosis): the look API ---------------------------------------------------------------------------------

## The Bloom look on the view (LOOK Solace, designer 2026-10-22): `look` is a `BloomLook` dictionary (`from_state` / `at_front`). Look only:
## the front, the keep-outs and the strength come in, the view draws the skin (the street's buildings, ground, frontage and signs, the
## vein ribbons on the road; the helix strands, the dying window light and the spore haze of the staged HQ page) and keeps no state of
## the game. A look of strength 0 (or {}) draws the view exactly as without it.
func set_bloom(look: Dictionary) -> void:
	_bloom = look
	if _env == null:  # before the scene is built: it goes on when it is
		if not ready.is_connected(_bloom_apply):
			ready.connect(_bloom_apply, CONNECT_ONE_SHOT)
		return
	_bloom_apply()


## The Bloom look now on the view ({} when none).
func bloom_look() -> Dictionary:
	return _bloom


## The Bloom look on every material of the view: the ones on built nodes, and the shared ones (the buildings' hangs on chunk nodes that
## build later).
func _bloom_apply_mats() -> void:
	BloomLook.apply(self, _bloom)
	for m: ShaderMaterial in [_building_mat, _ground_mat, _outer_mat]:
		if m != null:
			BloomLook.apply_to_material(m, _bloom)


func _bloom_apply() -> void:
	for n: Node in _bloom_nodes:
		if is_instance_valid(n):
			n.get_parent().remove_child(n)
			n.free()
	_bloom_nodes.clear()
	if _bloom.is_empty():
		return
	_bloom_apply_mats()
	if float(_bloom.get("strength", 0.0)) <= 0.0:
		return
	if StringName(_bloom.get("kind", &"")) == BloomLook.KIND_STREET:
		var mesh := BloomRibbons.build(_bloom["ribbons"], BloomLook.frame_to_world(_bloom))
		if mesh != null and layer(&"props") != null:
			var mi := MeshInstance3D.new()
			mi.name = BloomRibbons.MESH_NAME
			mi.mesh = mesh
			mi.material_override = BloomRibbons.make_material(_bloom["uniforms"][&"bl_pink"], float(_bloom["ribbons"]["strength"]))
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_to_layer(&"props", mi)
			_bloom_nodes.append(mi)
	else:
		for corp: StringName in compounds:
			var node: Node3D = compounds[corp]
			if node != null and is_instance_valid(node) and _compound_aaa.has(corp):
				var fv := BloomLook.haze_volume(_bloom)
				if fv != null:
					node.add_child(fv)
					_bloom_nodes.append(fv)
