class_name CityWater
extends Node3D
## NA-12 r2 (art-pass item 17): a generated city's sea on the 3D city (CityView3D adds it to its ground layer when the
## model's plan has a coast; the fixed city has none). Four meshes, all from the plan and the model (no randomness):
## the sea (every sea lot of the city rect grown by `water_extend_lots`, in runs along the inland axis so the shore
## distance in UV.x is exact; `city_water.gdshader`), the void past the city (the same shader, `void_mode`, darker than
## the sea), the sea wall (a face on every land lot's edge that meets the sea, toon-lit like the ground, with a lit
## coping strip), and a pier where a street runs into the water (a deck and a lamp at its end). Numbers and colours:
## CityConfig's "Water" group. `set_night` / `set_look_blend` / `set_time_scale` follow the view's day look, the
## netrun look and reduce motion.

const SHADER := preload("res://shaders/city/city_water.gdshader")
const SMEAR_SHADER := preload("res://shaders/city/city_water_smear.gdshader")
const PLANE_SHADER := preload("res://shaders/city/city_water_plane.gdshader")
const BED_SHADER := preload("res://shaders/city/city_seabed.gdshader")
## Smear sampling step along its path (BU) and the shortest smear kept (BU).
const SMEAR_STEP_BU := 0.5
const SMEAR_MIN_BU := 2.0
## Coping zoom scale is quantised to this step so the strip is rebuilt only when it visibly changes.
const COPING_STEP := 0.25
## Heights (BU) of the void and the sea above the ground plane (the void under the city's ground, the sea over it).
const VOID_Y := -0.04
const SEA_Y := 0.03
const DIAG := 1.41421356
const ISLAND_SALT := 6127
## LOOK L5: the share of an island's radius taken out of the sea (the hill's rim, at least the radius, covers it).
const ISLAND_CORE := 0.75

var water_mat: ShaderMaterial
var void_mat: ShaderMaterial
## The sea wall's face and the piers' decks (toon-lit; CityView3D's day ramp reaches them) and their lights (emission).
var wall_mat: ShaderMaterial
var light_mat: ShaderMaterial
var smear_mat: ShaderMaterial
var smears: int = 0
## The lot of each smear's light (probe / capture aid), in build order.
var smear_lots: Array[Vector2i] = []
var coping_scale: float = 1.0
var _cfg: CityConfig
var _plan: CityPlan
var _light_mi: MeshInstance3D
var piers: int = 0
## LOOK L5: the bay islands (islands_of: {"c": lot point, "r": lots}).
var islands: Array[Dictionary] = []
## LOOK L5: the whole-city water plane's material (city_water_plane.gdshader; null without terrain).
var plane_mat: ShaderMaterial = null
## LOOK L5: the seabed's material (city_seabed.gdshader: the plate's clear-water fade and caustics; null without terrain).
var bed_mat: ShaderMaterial = null
var wall_edges: int = 0


## The sea of `plan` on `model`'s city (CityConfig `cfg`), the void spanning `outer_bu` BU round the origin.
static func make(cfg: CityConfig, plan: CityPlan, model: CityModel, outer_bu: float) -> CityWater:
	var w := make_shell(cfg, plan)
	w.populate(model, outer_bu)
	return w


## Jack-in prewarm: the sea's node with its materials and no meshes yet (cheap; the materials do not depend on the geometry, so
## the A2 features and the day ramp can take them at once). `populate` adds the meshes when the geometry is built.
static func make_shell(cfg: CityConfig, plan: CityPlan) -> CityWater:
	var w := CityWater.new()
	w.name = "Water"
	w._cfg = cfg
	w._plan = plan
	w.water_mat = _water_material(cfg, false)
	w.water_mat.set_shader_parameter(&"river_class", CityGradeLook.river_class())
	w.void_mat = _water_material(cfg, true)
	w.wall_mat = CityMaterials.ground(cfg, false)
	w.light_mat = CityMaterials.ground(cfg, true)
	w.light_mat.set_shader_parameter(&"lane_gain", cfg.seawall_light_gain)
	w.smear_mat = _smear_material(cfg)
	return w


## True once `populate` has added the meshes.
var populated: bool = false


## Adds the sea's meshes for `model`'s city (the geometry is cached per city; on the main thread: it makes the depth texture).
func populate(model: CityModel, outer_bu: float) -> void:
	var cfg := _cfg
	var plan := _plan
	var w := self
	populated = true
	var g := _geometry(cfg, plan, model, outer_bu)
	w._add(g["void"], w.void_mat, "Void")
	if plan.terrain != null:
		var tr := plan.terrain.coarse_rect
		w.bed_mat = _bed_material(cfg)
		w.bed_mat.set_shader_parameter(&"river_class", CityGradeLook.river_class())
		w.islands = g["islands"]
		w._add(g["sea"], w.water_mat, "Sea")
		# LOOK L5: the land under the sea (islands included) and, for the whole-city pose, one transparent water plane over it.
		w._add(g["seabed"], w.bed_mat, "Seabed")
		w.plane_mat = _plane_material(cfg)
		var o := CityIsoCamera.lot_to_world(cfg, Vector2(tr.position))
		w.plane_mat.set_shader_parameter(&"bed_tex", g["bed_tex"])
		w.plane_mat.set_shader_parameter(&"bed_origin", Vector2(o.x, o.z))
		w.plane_mat.set_shader_parameter(&"bed_size", Vector2(tr.size) * cfg.lot_bu)
		var pl := w._add(g["plane"], w.plane_mat, "WaterPlane")
		pl.visible = false
	else:
		w._add(g["sea"], w.water_mat, "Sea")
	var wall: Dictionary = g["wall"]
	w.wall_edges = int(wall["edges"])
	w._add(wall["face"], w.wall_mat, "SeaWall")
	w._light_mi = w._add(wall["light"], w.light_mat, "SeaWallLight")
	if _light_mi != null and not is_equal_approx(coping_scale, 1.0):
		_light_mi.mesh = MeshBlueprint.realize(_wall_meshes(cfg, plan, coping_scale)["light"]) as Mesh  # the zoom came before the meshes (set_zoom had none to widen)
	var pier: Dictionary = g["pier"]
	w.piers = int(pier["count"])
	w._add(pier["deck"], w.wall_mat, "Piers")
	w._add(pier["lamp"], w.light_mat, "PierLamps")
	var sm: Dictionary = g["smear"]
	w.smears = int(sm["count"])
	w.smear_lots = sm["lots"]
	w._add(sm["mesh"], w.smear_mat, "ShoreReflections")


## V1f (critic r10 dead time): the sea's meshes and depth texture, built once per city (config, seed, void span) and shared by every
## view of it: each page that shows a 3D city (the route, the blurred backdrop on loot, the title's) used to rebuild them (about 4 s).
## Meshes and the texture are read-only resources, so views share them.
static var _geometry_cache: Dictionary = {}
## Jack-in prewarm: the part of that geometry that needs only the city's seed (void, sea, seabed, depth image, plane, wall), by
## the same key. It is built on a worker thread (CityPrewarm) while the HQ shows, or here on first need; `_base_mutex` guards it.
static var _base_cache: Dictionary = {}
static var _base_mutex: Mutex = Mutex.new()


## The cache key of a city's sea geometry (config, seed, void span).
static func geometry_key(cfg: CityConfig, city_seed: int, outer_bu: float) -> String:
	return "%s|%d|%s" % [cfg.resource_path, city_seed, str(outer_bu)]


## True when the seed-only part of `plan`'s sea is built and cached.
static func base_ready(cfg: CityConfig, plan: CityPlan, outer_bu: float) -> bool:
	_base_mutex.lock()
	var has := _base_cache.has(geometry_key(cfg, plan.city_seed, outer_bu))
	_base_mutex.unlock()
	return has


## The seed-only part of the sea (everything but the piers and smears, which read the model's streets): no random stream, no
## Node, so it can run on a worker thread. Cached per city when the config is a saved resource; the depth image stays an Image
## here ("bed_img"): the texture is made on the main thread (`_geometry`).
static func base_geometry(cfg: CityConfig, plan: CityPlan, outer_bu: float) -> Dictionary:
	var key := geometry_key(cfg, plan.city_seed, outer_bu)
	if cfg.resource_path != "":
		_base_mutex.lock()
		var hit: Dictionary = _base_cache.get(key, {})
		_base_mutex.unlock()
		if not hit.is_empty():
			return hit
	var g := {"void": _void_mesh(outer_bu)}
	if plan.terrain != null:
		var tr := plan.terrain.coarse_rect
		var wet := _wet_of(plan.terrain, tr)
		var sp := _sea_terrain(cfg, plan, tr, wet)
		var islands: Array[Dictionary] = sp["islands"]
		g["islands"] = islands
		g["sea"] = sp["mesh"]
		g["seabed"] = CitySeabedKit.mesh(cfg, plan.terrain, tr, wet, sp["field"], islands, plan.a2)
		var flood := PackedVector2Array()
		if plan.a2 != null:
			for p: Vector2 in plan.a2.a2.drowned:
				flood.append(plan.a2.lot_of(p))
		g["bed_img"] = CitySeabedKit.depth_image(cfg, plan.terrain, tr, wet, sp["field"], islands, flood, plan.a2)
		g["plane"] = CitySeabedKit.plane_mesh(outer_bu, SEA_Y)
	else:
		g["sea"] = _sea_mesh(cfg, plan)
	g["wall"] = _wall_meshes(cfg, plan, 1.0)
	if cfg.resource_path != "":
		_base_mutex.lock()
		_base_cache[key] = g
		_base_mutex.unlock()
	return g


## The piers and the shore-light smears of `model`'s city (they read the model's streets, so they wait for the model): the
## geometry only, cached per city like the base (`_base_mutex` guards it) and buildable on a worker thread (CityPrewarm).
static var _pier_cache: Dictionary = {}


## True when the piers and smears of the city are built and cached.
static func pier_ready(cfg: CityConfig, city_seed: int, outer_bu: float) -> bool:
	_base_mutex.lock()
	var has := _pier_cache.has(geometry_key(cfg, city_seed, outer_bu))
	_base_mutex.unlock()
	return has


static func pier_geometry(cfg: CityConfig, plan: CityPlan, model: CityModel, outer_bu: float) -> Dictionary:
	var key := geometry_key(cfg, model.city_seed, outer_bu)
	if cfg.resource_path != "":
		_base_mutex.lock()
		var hit: Dictionary = _pier_cache.get(key, {})
		_base_mutex.unlock()
		if not hit.is_empty():
			return hit
	var pier := _pier_meshes(cfg, plan, model)
	var built := {"pier": pier, "smear": _smear_mesh(cfg, plan, pier["lamp_lots"])}
	if cfg.resource_path != "":
		_base_mutex.lock()
		_pier_cache[key] = built
		_base_mutex.unlock()
	return built


static func _geometry(cfg: CityConfig, plan: CityPlan, model: CityModel, outer_bu: float) -> Dictionary:
	var key := geometry_key(cfg, model.city_seed, outer_bu)
	if cfg.resource_path != "" and _geometry_cache.has(key):
		return _geometry_cache[key]
	var g: Dictionary = MeshBlueprint.realize(base_geometry(cfg, plan, outer_bu))  # the meshes are made here, on the main thread
	if g.has("bed_img"):
		g["bed_tex"] = ImageTexture.create_from_image(g["bed_img"])
		g.erase("bed_img")
	var p := pier_geometry(cfg, plan, model, outer_bu)
	g["pier"] = MeshBlueprint.realize(p["pier"])
	g["smear"] = MeshBlueprint.realize(p["smear"])
	if cfg.resource_path != "":
		_geometry_cache[key] = g
	return g


## The materials CityView3D's day ramp updates with the ground's (the sea wall and pier decks).
func lit_materials() -> Array[ShaderMaterial]:
	return [wall_mat] if bed_mat == null else [wall_mat, bed_mat]


## 1 = night tones .. 0 = day (the sea turns blue, its shore-light reflections go out).
func set_night(n: float) -> void:
	for m in [water_mat, void_mat, smear_mat, plane_mat, bed_mat]:
		if m != null:
			m.set_shader_parameter(&"night", n)


## The netrun look's blend (NA-22): the sea and the void lifted by `water_look_gain` at 1.
func set_look_blend(lb: float) -> void:
	for m in [water_mat, void_mat, smear_mat]:
		m.set_shader_parameter(&"look_blend", lb)


## 0 freezes the ripple (reduce motion), 1 runs it.
func set_time_scale(s: float) -> void:
	water_mat.set_shader_parameter(&"time_scale", s)
	smear_mat.set_shader_parameter(&"time_scale", s)
	for m in [plane_mat, bed_mat]:
		if m != null:
			m.set_shader_parameter(&"time_scale", s)


## The coping's zoom scale at camera size `ortho` (BU): 1 at and nearer than `coping_ref_ortho`, growing in step with the
## zoom-out up to `coping_zoom_max`, quantised to COPING_STEP.
static func coping_scale_at(cfg: CityConfig, ortho: float) -> float:
	var raw := clampf(ortho / maxf(cfg.coping_ref_ortho, 0.001), 1.0, maxf(cfg.coping_zoom_max, 1.0))
	return snappedf(raw, COPING_STEP)


## The coping's top-strip width (BU) at `scale` (coping_scale_at).
static func coping_width_bu(cfg: CityConfig, scale: float) -> float:
	return cfg.seawall_coping_bu * scale


## The coping's emission gain at `scale`: seawall_light_gain at 1, `coping_gain_far` times that at coping_zoom_max.
static func coping_gain(cfg: CityConfig, scale: float) -> float:
	var span := maxf(cfg.coping_zoom_max - 1.0, 0.001)
	var k := clampf((scale - 1.0) / span, 0.0, 1.0)
	return cfg.seawall_light_gain * lerpf(1.0, cfg.coping_gain_far, k)


## The camera size changed: the coping strip is rebuilt wider (and brighter) when the zoom-out scale moved a step.
func set_zoom(ortho: float) -> void:
	var sc := coping_scale_at(_cfg, ortho)
	if is_equal_approx(sc, coping_scale) and _light_mi != null:
		return
	coping_scale = sc
	light_mat.set_shader_parameter(&"lane_gain", coping_gain(_cfg, sc))
	if _light_mi != null:
		_light_mi.mesh = MeshBlueprint.realize(_wall_meshes(_cfg, _plan, sc)["light"]) as Mesh


func _add(mesh: Mesh, mat: Material, node_name: String) -> MeshInstance3D:
	if mesh == null:
		return null
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


static func _water_material(cfg: CityConfig, is_void: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter(&"void_mode", is_void)
	m.set_shader_parameter(&"class_rough", CityGradeLook.water_class())
	var cols := {&"deep_night": cfg.water_deep_night, &"deep_day": cfg.water_deep_day, &"shore_night": cfg.water_shore_night,
		&"shore_day": cfg.water_shore_day, &"void_night": cfg.water_void_night, &"void_day": cfg.water_void_day}
	for k: StringName in cols:
		var c: Color = cols[k]
		m.set_shader_parameter(k, Vector3(c.r, c.g, c.b))
	m.set_shader_parameter(&"ripple_bu", cfg.water_ripple_bu)
	m.set_shader_parameter(&"ripple_speed", cfg.water_ripple_speed)
	m.set_shader_parameter(&"ripple_gain", cfg.water_ripple_gain)
	m.set_shader_parameter(&"shallow_lots", cfg.water_shallow_lots)
	m.set_shader_parameter(&"caustic_bu", cfg.water_caustic_bu)
	m.set_shader_parameter(&"caustic_speed", cfg.water_caustic_speed)
	m.set_shader_parameter(&"caustic_gain", cfg.water_caustic_gain)
	m.set_shader_parameter(&"caustic_night", Vector3(cfg.water_caustic_night.r, cfg.water_caustic_night.g, cfg.water_caustic_night.b))
	m.set_shader_parameter(&"caustic_day", Vector3(cfg.water_caustic_day.r, cfg.water_caustic_day.g, cfg.water_caustic_day.b))
	m.set_shader_parameter(&"foam_lots", cfg.water_foam_lots)
	m.set_shader_parameter(&"foam_gain", cfg.water_foam_gain)
	m.set_shader_parameter(&"look_gain", cfg.water_look_gain)
	return m


## LOOK L5: the seabed's material, its numbers from cfg.seabed_water.
static func _bed_material(cfg: CityConfig) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = BED_SHADER
	m.set_shader_parameter(&"sea_y", SEA_Y)
	for k: String in cfg.seabed_water:
		var v: Variant = cfg.seabed_water[k]
		m.set_shader_parameter(StringName(k), Vector3(v.r, v.g, v.b) if v is Color else v)
	return m


## LOOK L5: the whole-city water plane's material, its numbers from cfg.water_plane; drawn after the city post.
static func _plane_material(cfg: CityConfig) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = PLANE_SHADER
	m.render_priority = cfg.water_plane_priority
	for k: String in cfg.water_plane:
		var v: Variant = cfg.water_plane[k]
		m.set_shader_parameter(StringName(k), Vector3(v.r, v.g, v.b) if v is Color else v)
	return m


static func _smear_material(cfg: CityConfig) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SMEAR_SHADER
	m.set_shader_parameter(&"gain", cfg.water_reflect_gain * CityGradeLook.smear_gain_k())
	m.set_shader_parameter(&"length_bu", cfg.water_reflect_reach_lots * cfg.lot_bu * CityGradeLook.smear_reach_k())
	m.set_shader_parameter(&"ripple_bu", cfg.water_ripple_bu)
	m.set_shader_parameter(&"ripple_speed", cfg.water_ripple_speed)
	m.set_shader_parameter(&"look_gain", cfg.water_look_gain)
	return m


## Screen-down on the ground (the horizontal direction toward the camera, world XZ) for the config's yaw.
static func screen_down(cfg: CityConfig) -> Vector2:
	var yw := deg_to_rad(cfg.yaw_deg)
	return Vector2(-cos(yw), sin(yw))


## A stable 0..1 hash of a shore edge (lot, direction) and a salt, no randomness service needed (pure function of the plan).
static func edge_hash(l: Vector2i, d: Vector2i, salt: int) -> float:
	var h: int = (l.x * 73856093) ^ (l.y * 19349663) ^ (d.x * 83492791) ^ (d.y * 2654435761) ^ (salt * 40503)
	h = (h ^ (h >> 13)) * 1274126177
	h = h ^ (h >> 16)
	return float(h & 0xFFFF) / 65535.0


## The shore lights' reflections: on `water_reflect_share` of the sea-wall edges a light sits at a hashed point along the
## edge, and a smear hangs straight down the screen from its foot, as long as it stays over water, at most
## `water_reflect_reach_lots`. Edges whose sea lies up the screen (the near shore) get none: the wall hides it.
static func _smear_mesh(cfg: CityConfig, plan: CityPlan, lamps: Array[Vector2]) -> Dictionary:
	var a := MeshArrays.new()
	var count := 0
	var lots: Array[Vector2i] = []
	for l in plan.shoreline():
		for d in DIRS:
			if not plan.is_water(l.x + d.x, l.y + d.y) or is_river_lot(plan, l.x + d.x, l.y + d.y):
				continue
			if edge_hash(l, d, 1) >= cfg.water_reflect_share:
				continue
			var e := _edge(l, d)
			var f := 0.15 + 0.7 * edge_hash(l, d, 2)
			var start := CityIsoCamera.lot_to_world(cfg, e[0].lerp(e[1], f), SEA_Y + 0.02)
			start += Vector3(d.x, 0.0, d.y) * 0.15
			if _add_smear(a, cfg, plan, start, edge_hash(l, d, 3), edge_hash(l, d, 4)):
				count += 1
				lots.append(l)
	# Each pier's end lamp stands over the water: its reflection hangs right under it.
	for lc: Vector2 in lamps:
		var start := CityIsoCamera.lot_to_world(cfg, lc, SEA_Y + 0.02)
		var pick := edge_hash(Vector2i(lc.floor()), Vector2i.ZERO, 5)
		if _add_smear(a, cfg, plan, start, pick, edge_hash(Vector2i(lc.floor()), Vector2i.ZERO, 6)):
			count += 1
	return {"mesh": a.blueprint(), "count": count, "lots": lots}


## One smear quad from world point `start` straight down the screen, clipped where the water ends; false when it would
## be shorter than SMEAR_MIN_BU.
static func _add_smear(a: MeshArrays, cfg: CityConfig, plan: CityPlan, start: Vector3, pick: float, seed_: float) -> bool:
	var down := screen_down(cfg)
	var reach := cfg.water_reflect_reach_lots * cfg.lot_bu
	var dir := Vector3(down.x, 0.0, down.y)
	var length := 0.0
	while length < reach:
		var lot := CityIsoCamera.world_to_lot(cfg, start + dir * (length + SMEAR_STEP_BU))
		if not plan.is_water(floori(lot.x), floori(lot.y)):
			break
		length += SMEAR_STEP_BU
	if length < SMEAR_MIN_BU:
		return false
	var palette := cfg.water_reflect_colors
	var col := Color.BLACK
	if not palette.is_empty():
		col = palette[int(pick * 0.999 * palette.size())]
	col.a = seed_
	var side := Vector3(-down.y, 0.0, down.x) * cfg.water_smear_w_bu * 0.5
	var end := start + dir * length
	a.quad([start - side, start + side, end + side, end - side], Vector3.UP, col,
		[Vector2(0, -1), Vector2(0, 1), Vector2(length / reach, 1), Vector2(length / reach, -1)])
	return true


static func _void_mesh(outer_bu: float) -> MeshBlueprint:
	var a := MeshArrays.new()
	var h := outer_bu * 0.5
	var far := Vector2(1000.0, 0.0)  # deep water when the whole-city look draws the void as sea
	a.quad([Vector3(-h, VOID_Y, -h), Vector3(h, VOID_Y, -h), Vector3(h, VOID_Y, h), Vector3(-h, VOID_Y, h)], Vector3.UP, Color.BLACK,
			[far, far, far, far])
	return a.blueprint()


## The sea lots of the city rect grown by `water_extend_lots`, as runs along the inland axis (rows for a west / east sea,
## columns for a north / south one): UV.x the lots from the shore (exact: the shore distance is linear along a run),
## UV.y the lots along the shore. CITY-A2 r2: with terrain, over the terrain's whole land (its coarse rect), wet where the
## terrain says (A2's coastline out to the extent, the land wrapping round it).
static func _sea_mesh(cfg: CityConfig, plan: CityPlan) -> MeshBlueprint:
	var a := MeshArrays.new()
	var t := plan.terrain
	var r := t.coarse_rect if t != null else plan.rect.grow(cfg.water_extend_lots)
	var wet := PackedByteArray()
	wet.resize(r.size.x * r.size.y)
	for j in r.size.y:
		for i in r.size.x:
			var l := r.position + Vector2i(i, j)
			var w := t.is_water_at(l.x + 0.5, l.y + 0.5) if t != null else plan.is_water(l.x, l.y)
			wet[j * r.size.x + i] = 1 if w else 0
	var is_wet := func(l: Vector2i) -> bool: return wet[(l.y - r.position.y) * r.size.x + (l.x - r.position.x)] != 0
	if t != null:
		return _sea_terrain(cfg, plan, r, wet)["mesh"]
	var side := int(plan.coast["side"])
	var rows := side < 2  # runs along i, one per j
	var outer_n := r.size.y if rows else r.size.x
	var inner_n := r.size.x if rows else r.size.y
	for o in outer_n:
		var k := 0
		while k < inner_n:
			var lot := _lot_of(r, rows, o, k)
			if not is_wet.call(lot):
				k += 1
				continue
			var start := k
			while k < inner_n and is_wet.call(_lot_of(r, rows, o, k)):
				k += 1
			var p0 := Vector2(_lot_of(r, rows, o, start))
			var p1 := Vector2(_lot_of(r, rows, o, k - 1)) + Vector2.ONE
			var corners := [Vector2(p0.x, p0.y), Vector2(p1.x, p0.y), Vector2(p1.x, p1.y), Vector2(p0.x, p1.y)]
			var vs: Array[Vector3] = []
			var uvs: Array[Vector2] = []
			for c: Vector2 in corners:
				vs.append(CityIsoCamera.lot_to_world(cfg, c, SEA_Y))
				uvs.append(Vector2(maxf(-plan.land_depth(c.x, c.y), 0.0), c.y if side < 2 else c.x))
			a.quad(vs, Vector3.UP, Color.BLACK, uvs)
	return a.blueprint()


## LOOK L5 (A2 plate): the sea over the terrain's wet lots `wet` (row order over `r`) with UV.x the lots to the nearest
## land (a chamfer distance field, capped at `sea_field_cap_lots`), so the shallows and foam hug every shore (the bay,
## the lagoon, the coast past the raster), not the old straight coast. Lots whose corners all sit at the cap merge into
## runs; the rest are one quad each. UV.y = lot row.
static func _sea_field_mesh(cfg: CityConfig, r: Rect2i, wet: PackedByteArray, river: Callable = Callable(), river_y: Callable = Callable()) -> MeshBlueprint:
	var a := MeshArrays.new()
	var w := r.size.x
	var h := r.size.y
	var cap := cfg.sea_field_cap_lots
	var d := shore_field(cfg, w, h, wet)
	# Corner value: the least of its (up to) four lots, land lots 0, so a corner on the shore is 0.
	var cd := func(ci: int, cj: int) -> float:
		var m := cap
		for o: Vector2i in [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(0, 0)]:
			var ii := ci + o.x
			var jj := cj + o.y
			if ii >= 0 and ii < w and jj >= 0 and jj < h:
				m = minf(m, d[jj * w + ii])
		return m
	return _field_quads(cfg, a, r, wet, cd, cap, river, river_y)


## The terrain's wet lots over `r` (row order, 1 = sea or lake).
static func _wet_of(t: CityA2Terrain, r: Rect2i) -> PackedByteArray:
	var wet := PackedByteArray()
	wet.resize(r.size.x * r.size.y)
	for j in r.size.y:
		for i in r.size.x:
			wet[j * r.size.x + i] = 1 if t.is_water_at(r.position.x + i + 0.5, r.position.y + j + 0.5) else 0
	return wet


## LOOK L5 (A2 plate): the sea of a terrain plan with its bay islands: {"mesh", "islands"}. The islands (islands_of, picked
## on the open field) count as land in the field the sea's shallows and foam read, so each one gets its own shelf and foam.
static func _sea_terrain(cfg: CityConfig, plan: CityPlan, r: Rect2i, wet: PackedByteArray) -> Dictionary:
	var field := shore_field(cfg, r.size.x, r.size.y, wet)
	var isl := islands_of(cfg, plan, r, wet, field)
	var dry := wet.duplicate()
	for it: Dictionary in isl:
		var c: Vector2 = it["c"]
		var rr: float = it["r"]
		var ext := rr * sqrt(float(it["a"])) * (1.0 + cfg.island_wobble)
		for j in range(floori(c.y - ext), ceili(c.y + ext) + 1):
			for i in range(floori(c.x - ext), ceili(c.x + ext) + 1):
				var k := Vector2i(i - r.position.x, j - r.position.y)
				if k.x >= 0 and k.x < r.size.x and k.y >= 0 and k.y < r.size.y and island_rho(cfg, it, Vector2(i + 0.5, j + 0.5)) < ISLAND_CORE:
					dry[k.y * r.size.x + k.x] = 0
	var is_river := func(i: int, j: int) -> bool: return is_river_lot(plan, i, j)
	return {"mesh": _sea_field_mesh(cfg, r, dry, is_river, river_y_of(cfg, plan)), "islands": isl, "field": field}


## COV2 (river bed): the river surface height (BU) at lot point p: the bank's ground `river_wall_h` under it when the terrain runs
## level to the river (CityA2Terrain.river_bed), so the quay wall's top meets the bank; an invalid Callable (sea level) otherwise.
static func river_y_of(cfg: CityConfig, plan: CityPlan) -> Callable:
	if plan.terrain == null or not plan.terrain.river_bed:
		return Callable()
	var t := plan.terrain
	return func(p: Vector2) -> float: return t.height_at(p.x, p.y) - cfg.river_wall_h


## LOOK L5: up to `island_count` islands in the open water inside the A2 ring (the plate's bay islands): the field's deepest
## lots (`d`, lots to land; ties by lot), each at least `island_min_d` from land, radius `island_r_k` of that (at most
## `island_r_max`), none within `island_gap_k` radii of another. [{"c": Vector2 lot point, "r": lots}]. Pure.
static func islands_of(cfg: CityConfig, plan: CityPlan, r: Rect2i, wet: PackedByteArray, d: PackedFloat32Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var t := plan.terrain
	if t == null or cfg.island_count <= 0:
		return out
	var cand: Array[Vector3] = []
	var fr := t.fine_rect
	for j in range(maxi(fr.position.y, r.position.y), mini(fr.end.y, r.end.y)):
		for i in range(maxi(fr.position.x, r.position.x), mini(fr.end.x, r.end.x)):
			var k := (j - r.position.y) * r.size.x + (i - r.position.x)
			if wet[k] != 0 and d[k] >= cfg.island_min_d and t.outside_ring(i + 0.5, j + 0.5) <= 0.0:
				cand.append(Vector3(d[k], i, j))
	cand.sort_custom(func(a: Vector3, b: Vector3) -> bool:
		if a.x != b.x:
			return a.x > b.x
		if a.z != b.z:
			return a.z < b.z
		return a.y < b.y)
	for cv in cand:
		if out.size() >= cfg.island_count:
			break
		var c := Vector2(cv.y + 0.5, cv.z + 0.5)
		var rr := minf(cv.x * cfg.island_r_k, cfg.island_r_max)
		var ok := true
		for o: Dictionary in out:
			if c.distance_to(o["c"]) < (rr + float(o["r"])) * cfg.island_gap_k:
				ok = false
				break
		if ok:
			# Designer 2026-10-20: oblong, natural islands: an aspect in island_aspect, a heading and a rim phase per island.
			var n := out.size()
			var asp := lerpf(cfg.island_aspect.x, cfg.island_aspect.y, CityMeshKit.hash01(ISLAND_SALT, n, 1))
			out.append({"c": c, "r": rr, "a": asp, "rot": CityMeshKit.hash01(ISLAND_SALT, n, 2) * PI,
				"ph": CityMeshKit.hash01(ISLAND_SALT, n, 3) * TAU})
	return out


## LOOK L5: lot point `at`'s distance from island `it` in radii (1 = its rim): an ellipse of aspect "a" (same area as the
## circle) turned by "rot", its rim wobbled by `island_wobble` (two lobes and three, phase "ph").
static func island_rho(cfg: CityConfig, it: Dictionary, at: Vector2) -> float:
	var d: Vector2 = at - (it["c"] as Vector2)
	var r: float = it["r"]
	var asp: float = it.get("a", 1.0)
	var u := d.rotated(-float(it.get("rot", 0.0)))
	var e := Vector2(u.x / sqrt(asp), u.y * sqrt(asp))
	var th := atan2(e.y, e.x) + float(it.get("ph", 0.0))
	var wob := 1.0 + cfg.island_wobble * (0.6 * sin(2.0 * th + 1.3) * 0.5 + 0.4 * sin(3.0 * th) * 0.5 + 0.25 * sin(5.0 * th + 2.0) * 0.5)
	return e.length() / (r * wob)


## The chamfer distance (lots, capped at sea_field_cap_lots) from each lot of a w x h `wet` grid to the nearest dry lot.
static func shore_field(cfg: CityConfig, w: int, h: int, wet: PackedByteArray) -> PackedFloat32Array:
	var cap := cfg.sea_field_cap_lots
	var d := PackedFloat32Array()
	d.resize(w * h)
	for k in w * h:
		d[k] = cap if wet[k] != 0 else 0.0
	for pass_ in 2:
		var j0 := 0 if pass_ == 0 else h - 1
		var j1 := h if pass_ == 0 else -1
		var sj := 1 if pass_ == 0 else -1
		var j := j0
		while j != j1:
			var i := 0 if pass_ == 0 else w - 1
			while i >= 0 and i < w:
				var k := j * w + i
				if d[k] > 0.0:
					var best := d[k]
					for o: Vector3 in [Vector3(-sj, 0, 1.0), Vector3(0, -sj, 1.0), Vector3(-sj, -sj, DIAG), Vector3(sj, -sj, DIAG)]:
						var ii := i + int(o.x)
						var jj := j + int(o.y)
						if ii >= 0 and ii < w and jj >= 0 and jj < h:
							best = minf(best, d[jj * w + ii] + o.z)
					d[k] = best
				i += sj
			j += sj
	return d


## The sea quads over `r` (wet lots of `wet`), UV.x the corner field `cd` (merged runs at `cap`).
static func _field_quads(cfg: CityConfig, a: MeshArrays, r: Rect2i, wet: PackedByteArray, cd: Callable, cap: float, river: Callable = Callable(), river_y: Callable = Callable()) -> MeshBlueprint:
	var w := r.size.x
	var h := r.size.y
	for j in h:
		var i := 0
		while i < w:
			if wet[j * w + i] == 0:
				i += 1
				continue
			var e := [cd.call(i, j), cd.call(i + 1, j), cd.call(i + 1, j + 1), cd.call(i, j + 1)]
			var i1 := i + 1
			# COV2: a river lot in its bed is its own quad (its corners follow the banks)
			var bed := river_y.is_valid() and river.is_valid() and bool(river.call(r.position.x + i, r.position.y + j))
			if not bed and e[0] >= cap and e[1] >= cap and e[2] >= cap and e[3] >= cap:
				while i1 < w and wet[j * w + i1] != 0 and cd.call(i1 + 1, j) >= cap and cd.call(i1 + 1, j + 1) >= cap:
					i1 += 1
			var p0 := Vector2(r.position.x + i, r.position.y + j)
			var p1 := Vector2(r.position.x + i1, r.position.y + j + 1)
			var corners := [p0, Vector2(p1.x, p0.y), p1, Vector2(p0.x, p1.y)]
			var ev := [e[0], cd.call(i1, j), cd.call(i1, j + 1), e[3]]
			var vs: Array[Vector3] = []
			var uvs: Array[Vector2] = []
			for c in 4:
				vs.append(CityIsoCamera.lot_to_world(cfg, corners[c], float(river_y.call(corners[c])) if bed else SEA_Y))
				uvs.append(Vector2(ev[c], corners[c].y))
			# G1 round 9: a river lot carries vertex alpha 0.5 (the water shader tags it as the river class, so the grade paints the river body, not the bay's).
			var is_riv := river.is_valid() and bool(river.call(r.position.x + i, r.position.y + j))
			a.quad(vs, Vector3.UP, Color(0.0, 0.0, 0.0, 0.5 if is_riv else 1.0), uvs)
			i = i1
	return a.blueprint()


static func _lot_of(r: Rect2i, rows: bool, o: int, k: int) -> Vector2i:
	return Vector2i(r.position.x + k, r.position.y + o) if rows else Vector2i(r.position.x + o, r.position.y + k)


const DIRS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]


## The sea wall: on each shoreline lot (CityPlan.shoreline) a face on every edge that meets a sea lot, from
## `seawall_drop` under the water to `seawall_h` over it, and a lit coping strip (`seawall_light_h`) on its sea side.
static func _wall_meshes(cfg: CityConfig, plan: CityPlan, scale: float) -> Dictionary:
	var face := MeshArrays.new()
	var light := MeshArrays.new()
	var edges := 0
	var ry := river_y_of(cfg, plan)
	# The wall edges as directed segments of lot corners (tangent t = (d.y, -d.x), so the sea is always on the same side of the walk). G1 round 9: the river's edges
	# (water lot that is river) are their own chains: a low quay (`river_wall_h`) with a narrower coping; the bay keeps the high sea wall.
	var out_sets: Array[Dictionary] = [{}, {}]
	for l in plan.shoreline():
		for d in DIRS:
			if not plan.is_water(l.x + d.x, l.y + d.y):
				continue
			edges += 1
			var e := _edge(l, d)
			var t := Vector2(d.y, -d.x)
			var a := Vector2i(e[0])
			var b := Vector2i(e[1])
			if (Vector2(b) - Vector2(a)).dot(t) < 0.0:
				var tmp := a
				a = b
				b = tmp
			var out_of: Dictionary = out_sets[1 if is_river_lot(plan, l.x + d.x, l.y + d.y) else 0]
			if not out_of.has(a):
				out_of[a] = []
			(out_of[a] as Array).append(b)
	# Chain the segments (sorted keys, so the result is deterministic), smooth each chain, then extrude the wall along the smooth curve.
	for cls in 2:
		var out_of: Dictionary = out_sets[cls]
		var wall_h := cfg.river_wall_h if cls == 1 else cfg.seawall_h
		var wd := coping_width_bu(cfg, scale) * (cfg.river_coping_k if cls == 1 else 1.0)
		var top := wall_h + 0.02
		var keys: Array = out_of.keys()
		keys.sort_custom(func(p: Vector2i, q: Vector2i) -> bool: return p.y < q.y or (p.y == q.y and p.x < q.x))
		for k: Vector2i in keys:
			while not (out_of[k] as Array).is_empty():
				var chain: Array[Vector2] = [Vector2(k)]
				var cur: Vector2i = k
				while out_of.has(cur) and not (out_of[cur] as Array).is_empty():
					var nxt: Vector2i = (out_of[cur] as Array).pop_front()
					chain.append(Vector2(nxt))
					cur = nxt
					if cur == k:
						break
				var closed := cur == k
				var pts := _smooth_chain(chain, cfg.river_chaikin if cls == 1 else (cfg.shore_chaikin if cfg.shore_smooth_on else 0), closed)
				if cls == 1 and cfg.river_out_bu > 0.0:
					pts = _offset_chain(pts, cfg.river_out_bu / cfg.lot_bu)
				for i in range(pts.size() - 1):
					var a2 := pts[i]
					var b2 := pts[i + 1]
					var tg := (b2 - a2)
					if tg.length() < 0.0001:
						continue
					tg = tg.normalized()
					var n := Vector3(-tg.y, 0.0, tg.x)
					var a := CityIsoCamera.lot_to_world(cfg, a2)
					var b := CityIsoCamera.lot_to_world(cfg, b2)
					if cls == 1 and ry.is_valid():  # COV2: the quay stands on the river's bed level, its top at the bank
						a.y = float(ry.call(a2))
						b.y = float(ry.call(b2))
					face.quad([a + Vector3(0, -cfg.seawall_drop, 0), b + Vector3(0, -cfg.seawall_drop, 0), b + Vector3(0, wall_h, 0),
						a + Vector3(0, wall_h, 0)], n, cfg.seawall_color)
					var o := n * 0.02
					light.quad([a + o + Vector3(0, wall_h - cfg.seawall_light_h, 0), b + o + Vector3(0, wall_h - cfg.seawall_light_h, 0),
						b + o + Vector3(0, wall_h + 0.01, 0), a + o + Vector3(0, wall_h + 0.01, 0)], n, cfg.seawall_light_color)
					light.quad([a + n * -wd * 0.25 + Vector3(0, top, 0), b + n * -wd * 0.25 + Vector3(0, top, 0),
						b + n * wd * 0.75 + Vector3(0, top, 0), a + n * wd * 0.75 + Vector3(0, top, 0)], Vector3.UP, cfg.seawall_light_color)
				if cls == 1:
					_quay_strip(face, cfg, pts, wall_h + 0.01, ry)
	return {"face": face.blueprint(), "light": light.blueprint(), "edges": edges}


## RIV1: the river's quay chains as `_wall_meshes` draws them (lot space, smoothed and pushed out), one array of points per chain.
static func river_chains(cfg: CityConfig, plan: CityPlan) -> Array[Array]:
	var out_of := {}
	for l in plan.shoreline():
		for d in DIRS:
			if not (plan.is_water(l.x + d.x, l.y + d.y) and is_river_lot(plan, l.x + d.x, l.y + d.y)):
				continue
			var e := _edge(l, d)
			var t := Vector2(d.y, -d.x)
			var a := Vector2i(e[0])
			var b := Vector2i(e[1])
			if (Vector2(b) - Vector2(a)).dot(t) < 0.0:
				var tmp := a
				a = b
				b = tmp
			if not out_of.has(a):
				out_of[a] = []
			(out_of[a] as Array).append(b)
	var chains: Array[Array] = []
	var keys: Array = out_of.keys()
	keys.sort_custom(func(p: Vector2i, q: Vector2i) -> bool: return p.y < q.y or (p.y == q.y and p.x < q.x))
	for k: Vector2i in keys:
		while not (out_of[k] as Array).is_empty():
			var chain: Array[Vector2] = [Vector2(k)]
			var cur: Vector2i = k
			while out_of.has(cur) and not (out_of[cur] as Array).is_empty():
				var nxt: Vector2i = (out_of[cur] as Array).pop_front()
				chain.append(Vector2(nxt))
				cur = nxt
				if cur == k:
					break
			var pts := _smooth_chain(chain, cfg.river_chaikin, cur == k)
			if cfg.river_out_bu > 0.0:
				pts = _offset_chain(pts, cfg.river_out_bu / cfg.lot_bu)
			chains.append(pts)
	return chains


## RIV1: true when lot point `p` lies over a quad of the sea mesh `mesh` (the river's water): its X/Z against each triangle.
static func mesh_covers(cfg: CityConfig, mesh: MeshBlueprint, p: Vector2) -> bool:
	var w := CityIsoCamera.lot_to_world(cfg, p)
	var q := Vector2(w.x, w.z)
	var vs: PackedVector3Array = mesh.arrays[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = mesh.arrays[Mesh.ARRAY_INDEX] if mesh.arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	var n := idx.size() if not idx.is_empty() else vs.size()
	for t in range(0, n, 3):
		var ia := idx[t] if not idx.is_empty() else t
		var ib := idx[t + 1] if not idx.is_empty() else t + 1
		var ic := idx[t + 2] if not idx.is_empty() else t + 2
		if Geometry2D.point_is_inside_triangle(q, Vector2(vs[ia].x, vs[ia].z), Vector2(vs[ib].x, vs[ib].z), Vector2(vs[ic].x, vs[ic].z)):
			return true
	return false


## `pts` pushed `d` lots along the wall's normal (toward the water: the face normal of the segment tangent t is (-t.y, t.x)), per-point normals from the mean tangent.
static func _offset_chain(pts: Array[Vector2], d: float) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var n := pts.size()
	for i in n:
		var t0 := pts[i] - pts[maxi(i - 1, 0)]
		var t1 := pts[mini(i + 1, n - 1)] - pts[i]
		var tg := t0.normalized() + t1.normalized()
		if tg.length() < 0.0001:
			tg = t1.normalized() if t1.length() > 0.0001 else t0.normalized()
		tg = tg.normalized()
		out.append(pts[i] + Vector2(-tg.y, tg.x) * d)
	return out


## G1 round 9: the river's quay top: a stone strip of `river_quay_bu` along the smoothed bank chain `pts` (lot space), on the land side (the wall's normal points to the water), at height `y`.
## It hides the lot staircase of the ground and the water's lot-stepped edge under the smooth bank line. Per-point normals (the mean of the two segments) leave no gaps at bends.
## COV2: `base` (lot point -> BU, the river bed level) lifts each point; invalid = sea level.
static func _quay_strip(face: MeshArrays, cfg: CityConfig, pts: Array[Vector2], y: float, base: Callable = Callable()) -> void:
	var n_pts := pts.size()
	if n_pts < 2:
		return
	var nrm: Array[Vector3] = []
	for i in n_pts:
		var t0 := pts[i] - pts[maxi(i - 1, 0)]
		var t1 := pts[mini(i + 1, n_pts - 1)] - pts[i]
		var tg := (t0.normalized() + t1.normalized())
		if tg.length() < 0.0001:
			tg = t1.normalized() if t1.length() > 0.0001 else t0.normalized()
		tg = tg.normalized()
		nrm.append(Vector3(-tg.y, 0.0, tg.x))
	var up := Vector3(0.0, y, 0.0)
	for i in range(n_pts - 1):
		var a := CityIsoCamera.lot_to_world(cfg, pts[i]) + up
		var b := CityIsoCamera.lot_to_world(cfg, pts[i + 1]) + up
		if base.is_valid():
			a.y += float(base.call(pts[i]))
			b.y += float(base.call(pts[i + 1]))
		if a.distance_to(b) < 0.0001:
			continue
		face.quad([a - nrm[i] * cfg.river_quay_bu, b - nrm[i + 1] * cfg.river_quay_bu, b + nrm[i + 1] * 0.12, a + nrm[i] * 0.12], Vector3.UP, cfg.river_quay_color)


## True when lot (x, y) of the plan is river water (not the bay).
static func is_river_lot(plan: CityPlan, x: int, y: int) -> bool:
	return plan.a2 != null and plan.a2.rect.has_point(Vector2i(x, y)) and plan.a2.is_river(x, y)


## A lot-space chain resampled every quarter lot and relaxed `passes` times with a [1 2 1] filter (a Gaussian of about 0.25 x sqrt(passes) lots): the lot staircase of a bank becomes a smooth meander.
## An open chain keeps its end points; a closed chain wraps. 0 passes = the chain as is. Pure and deterministic.
static func _smooth_chain(pts: Array[Vector2], passes: int, closed: bool) -> Array[Vector2]:
	if passes <= 0 or pts.size() < 3:
		return pts
	var cur: Array[Vector2] = []
	var n := pts.size()
	var segs := n if closed else n - 1
	for i in segs:
		var p := pts[i]
		var q := pts[(i + 1) % n]
		var steps := maxi(int(round(p.distance_to(q) * 4.0)), 1)
		for k in steps:
			cur.append(p.lerp(q, float(k) / float(steps)))
	if not closed:
		cur.append(pts[n - 1])
	for _it in passes:
		var nxt := cur.duplicate()
		var m := cur.size()
		for i in m:
			if not closed and (i == 0 or i == m - 1):
				continue
			nxt[i] = (cur[(i - 1 + m) % m] + cur[i] * 2.0 + cur[(i + 1) % m]) * 0.25
		cur = nxt
	if closed:
		cur.append(cur[0])
	return cur


## Chaikin corner cutting of a lot-space polyline, `iters` times (0 = unchanged). An open chain keeps its end points; a closed chain wraps. Pure and deterministic.
static func _chaikin(pts: Array[Vector2], iters: int, closed: bool) -> Array[Vector2]:
	var cur := pts.duplicate()
	for _it in iters:
		var nxt: Array[Vector2] = []
		var n := cur.size()
		var last := n if closed else n - 1
		if not closed:
			nxt.append(cur[0])
		for i in last:
			var p: Vector2 = cur[i]
			var q: Vector2 = cur[(i + 1) % n]
			nxt.append(p.lerp(q, 0.25))
			nxt.append(p.lerp(q, 0.75))
		if not closed:
			nxt.append(cur[n - 1])
		elif nxt.size() > 0:
			nxt.append(nxt[0])
		cur = nxt
	return cur


## The two lot-space corners of lot `l`'s edge facing `d`.
static func _edge(l: Vector2i, d: Vector2i) -> Array[Vector2]:
	var p := Vector2(l)
	if d == Vector2i(1, 0):
		return [p + Vector2(1, 0), p + Vector2(1, 1)]
	if d == Vector2i(-1, 0):
		return [p, p + Vector2(0, 1)]
	if d == Vector2i(0, 1):
		return [p + Vector2(0, 1), p + Vector2(1, 1)]
	return [p, p + Vector2(1, 0)]


## A pier where a street lot's own direction runs into the sea (along_i streets run along j, along_j along i): a deck
## `pier_len_lots` long, `pier_w_lots` wide, `pier_h` high, and a lamp cube at its end. Sorted by lot, so stable.
static func _pier_meshes(cfg: CityConfig, plan: CityPlan, model: CityModel) -> Dictionary:
	var deck := MeshArrays.new()
	var lamp := MeshArrays.new()
	var count := 0
	var lamp_lots: Array[Vector2] = []
	var lots: Array = []
	for s: Dictionary in model.streets:
		var ai := bool(s["along_i"])
		var aj := bool(s["along_j"])
		if ai == aj:
			continue  # a crossing (or no direction)
		var l: Vector2i = s["lot"]
		for d: Vector2i in ([Vector2i(0, 1), Vector2i(0, -1)] if ai else [Vector2i(1, 0), Vector2i(-1, 0)]):
			if plan.is_water(l.x + d.x, l.y + d.y) and not is_river_lot(plan, l.x + d.x, l.y + d.y):
				lots.append([l, d])
	lots.sort_custom(func(x: Array, y: Array) -> bool:
		var a: Vector2i = x[0]
		var b: Vector2i = y[0]
		if a != b:
			return a.y < b.y if a.y != b.y else a.x < b.x
		var da: Vector2i = x[1]
		var db: Vector2i = y[1]
		return da.y < db.y if da.y != db.y else da.x < db.x)
	for e: Array in lots:
		var l: Vector2i = e[0]
		var d: Vector2i = e[1]
		var c := Vector2(l) + Vector2(0.5, 0.5) + Vector2(d) * 0.5
		var side := Vector2(-d.y, d.x) * cfg.pier_w_lots * 0.5
		var tip := c + Vector2(d) * cfg.pier_len_lots
		_box(deck, cfg, [c - side, c + side, tip + side, tip - side], 0.0, cfg.pier_h, cfg.pier_color)
		var lh := cfg.pier_lamp_bu / cfg.lot_bu * 0.5
		var lc := tip - Vector2(d) * lh * 2.0
		_box(lamp, cfg, [lc + Vector2(-lh, -lh), lc + Vector2(lh, -lh), lc + Vector2(lh, lh), lc + Vector2(-lh, lh)], cfg.pier_h,
			cfg.pier_h + cfg.pier_lamp_bu, cfg.pier_lamp_color)
		lamp_lots.append(lc)
		count += 1
	return {"deck": deck.blueprint(), "lamp": lamp.blueprint(), "count": count, "lamp_lots": lamp_lots}


## A prism on lot-space quad `q` (4 corners) from y0 to y1 (BU): its top and four sides.
static func _box(a: MeshArrays, cfg: CityConfig, q: Array, y0: float, y1: float, col: Color) -> void:
	var lo: Array[Vector3] = []
	var hi: Array[Vector3] = []
	for c: Vector2 in q:
		lo.append(CityIsoCamera.lot_to_world(cfg, c, y0))
		hi.append(CityIsoCamera.lot_to_world(cfg, c, y1))
	a.quad([hi[0], hi[1], hi[2], hi[3]], Vector3.UP, col)
	for k in 4:
		var n := (hi[(k + 1) % 4] - hi[k]).cross(Vector3.UP).normalized()
		a.quad([lo[k], lo[(k + 1) % 4], hi[(k + 1) % 4], hi[k]], n, col)


## Growing mesh arrays (two triangles per quad).
class MeshArrays:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()

	func quad(q: Array, nrm: Vector3, col: Color, uvs: Array = []) -> void:
		for k: int in [0, 1, 2, 0, 2, 3]:
			v.append(q[k])
			n.append(nrm)
			c.append(col)
			uv.append(uvs[k] if not uvs.is_empty() else Vector2.ZERO)

	## The arrays as a blueprint (null when empty); safe on a worker thread.
	func blueprint() -> MeshBlueprint:
		if v.is_empty():
			return null
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_COLOR] = c
		arr[Mesh.ARRAY_TEX_UV] = uv
		return MeshBlueprint.of(arr)

	## The ArrayMesh (null when empty); main thread.
	func mesh() -> ArrayMesh:
		var b := blueprint()
		return b.to_mesh() if b != null else null
