class_name CityModel
extends RefCounted
## ART-5 5a: the production city model (bible §4.1 "one model, one camera", §6.1
## `CityModel`): the WHOLE city of the game's own layout (NeonCity's streets, lots,
## territories, buildings and HQ lots, read through CityLayoutRecorder) as world-space
## data, split into square chunks of `chunk_lots` lots so the renderer gives each chunk its
## own MultiMesh per building family (frustum culling) and picking only tests the chunks
## the ray crosses. Pure data after the recording (headless-testable: projection, picking,
## chunking); deterministic (chunks in row order, each chunk's lots in the layout's draw
## order). Successor of 1D's CityDistrict, which stays for the spike.
##
## Prisms: {"poly": PackedVector2Array (world X/Z), "y0", "h", "taper", "ink": Color,
## "terr": StringName, "key": int, "building": int, "cell": Rect2i (lots; HQ: its rect),
## "centre": Vector2 (world X/Z), "chunk": Vector2i, "hq": bool, "ground": float}.
## CITY-A2 step 2: "y0" is in the world (it includes the ground the building stands on, "ground": BU, the lowest corner
## of its cell on the city's terrain, CityPlan.cell_ground); city.json keeps parts relative to their building's ground.

var cfg: CityConfig
var city_seed: int = 0
var prisms: Array[Dictionary] = []
## Street lots: {"lot": Vector2i, "along_i", "along_j", "col": Color, "traffic": float}.
var streets: Array[Dictionary] = []
## Plaza (HQ) lots: {"lot": Vector2i, "terr": StringName}.
var plazas: Array[Dictionary] = []
## HQ rects (lots): corp id -> Rect2i.
var hqs: Dictionary = {}
## chunk (Vector2i) -> {"rect": Rect2i (lots), "prisms": PackedInt32Array,
## "streets": PackedInt32Array, "plazas": PackedInt32Array, "top": float (tallest top, BU)}.
var chunks: Dictionary = {}
var buildings: int = 0
## Prisms the layout rules changed in `finish` (0 when they did not run).
var ruled_parts: int = 0
## CITY-A2 step 2: the city's ground (CityPlan.terrain of this seed), or null (flat at 0).
var terrain: CityA2Terrain = null

## PG4q: the S5 / PG2 fields of every building (`CityBuildingFields`, indexed by a prism's `bid`), or null (the stack off).
var fields: CityBuildingFields = null
## PG4q: the crossings of the street graph (nodes of degree 3 or more; [{"lot": Vector2i, "class": the busiest street class index}]), or
## [] (no graph): the neon kit picks its hotspots from them.
var crossings: Array[Dictionary] = []
var _bid_prisms: Dictionary = {}
var _party_cache: Dictionary = {}

## Built models, by config path and seed (a view cache: the layout is a pure function of
## the seed; the game's city is built once per process).
static var _shared: Dictionary = {}


## The shared-model key: config, seed and the procgen switch state (a model built with the stack off is not the stack-on city).
static func _key(cfg_path: String, p_seed: int) -> String:
	return "%s|%d%s" % [cfg_path, p_seed, CityA2Builder.switches_key(CityPlan.plan_config())]


## The chunk keys covering `rect` (lots), row by row.
static func chunk_keys(p_cfg: CityConfig, rect: Rect2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var n := p_cfg.chunk_lots
	var lo := Vector2i(floori(float(rect.position.x) / n), floori(float(rect.position.y) / n))
	var hi := Vector2i(floori(float(rect.end.x - 1) / n), floori(float(rect.end.y - 1) / n))
	for cy in range(lo.y, hi.y + 1):
		for cx in range(lo.x, hi.x + 1):
			out.append(Vector2i(cx, cy))
	return out


## The lots of chunk `key`, clipped to the city rect.
static func chunk_rect(p_cfg: CityConfig, key: Vector2i) -> Rect2i:
	var n := p_cfg.chunk_lots
	return Rect2i(key * n, Vector2i(n, n)).intersection(p_cfg.city_rect)


## A recorder for one chunk (made on the main thread; `record` may run on a worker).
static func recorder(p_seed: int) -> CityLayoutRecorder:
	var rec := CityLayoutRecorder.new()
	rec.city_seed = p_seed
	return rec


## The whole city (or the chunks of `rect` when given), recorded on this thread.
static func build(p_cfg: CityConfig, p_seed: int, rect: Rect2i = Rect2i()) -> CityModel:
	var m := CityModel.new()
	m.cfg = p_cfg
	m.city_seed = p_seed
	m.terrain = CityPlan.for_seed(p_seed).terrain
	var box := p_cfg.city_rect if rect.size == Vector2i.ZERO else rect.intersection(p_cfg.city_rect)
	for key in chunk_keys(p_cfg, box):
		var r := chunk_rect(p_cfg, key).intersection(box)
		if r.size.x <= 0 or r.size.y <= 0:
			continue
		var rec := recorder(p_seed)
		rec.record(r)
		m.add_recording(key, r, rec)
	m.finish()
	return m


## The game's city for `p_seed`, built once and shared (every scene reads the same one).
static func shared(p_cfg: CityConfig, p_seed: int) -> CityModel:
	var k := _key(p_cfg.resource_path, p_seed)
	if not _shared.has(k):
		_shared[k] = build(p_cfg, p_seed)
	return _shared[k]


## The shared model when it is built already, else null.
static func shared_if_built(p_cfg: CityConfig, p_seed: int) -> CityModel:
	return _shared.get(_key(p_cfg.resource_path, p_seed))


## Keeps `m` as the shared model of its config and seed (an async build landing).
static func keep_shared(m: CityModel) -> void:
	_shared[_key(m.cfg.resource_path, m.city_seed)] = m


## Adds chunk `key` (lots `r`) from a finished recording. Call in chunk order.
func add_recording(key: Vector2i, r: Rect2i, rec: CityLayoutRecorder) -> void:
	if terrain == null:
		terrain = CityPlan.for_seed(city_seed).terrain
	var ch := {"rect": r, "prisms": PackedInt32Array(), "streets": PackedInt32Array(), "plazas": PackedInt32Array(),
		"top": 0.0}
	var ids := {}
	for e in rec.extrusions:
		var cell: Rect2i = e["cell"]
		if not ids.has(cell):
			ids[cell] = buildings + ids.size()
		var pr := prism_of(cfg, e)
		var g := terrain.cell_ground(cell) if terrain != null else 0.0
		pr["ground"] = g
		pr["y0"] = float(pr["y0"]) + g
		pr["building"] = ids[cell]
		pr["chunk"] = key
		ch["prisms"].append(prisms.size())
		ch["top"] = maxf(float(ch["top"]), float(pr["y0"]) + float(pr["h"]))
		prisms.append(pr)
	buildings += ids.size()
	for s in rec.streets:
		ch["streets"].append(streets.size())
		streets.append(s)
	for p in rec.plazas:
		ch["plazas"].append(plazas.size())
		plazas.append(p)
	for cid: StringName in rec.hqs:
		hqs[cid] = rec.hqs[cid]
	chunks[key] = ch


## After the last chunk: the HQ stand-ins (stepped towers until the landmarks land, 5b),
## each in the chunk holding its rect's centre.
## `defer_rules` leaves the layout rules to the caller (`layout_rules_job`, `CityLayoutRuler.run_job` on a worker,
## `CityLayoutRuler.land_job`): the async build keeps the ~5 s of pure rules off the main thread.
func finish(defer_rules: bool = false) -> void:
	var gen := CityPlan.plan_config()
	if fields == null and gen.pg_parcels:
		var pg := CityA2Builder.pg_buildings(CityPlan.for_seed(city_seed))
		fields = pg.get("fields")
	if crossings.is_empty() and gen.pg_streets_graph:
		crossings = _graph_crossings()
	var ids: Array = hqs.keys()
	IdSort.sort_ids(ids)
	for cid: StringName in ids:
		var r: Rect2i = hqs[cid]
		var c := Vector2(r.get_center())
		var key := Vector2i(floori(c.x / cfg.chunk_lots), floori(c.y / cfg.chunk_lots))
		if not chunks.has(key):
			continue
		var ch: Dictionary = chunks[key]
		var wc := CityIsoCamera.lot_to_world(cfg, c)
		var g := terrain.cell_ground(r) if terrain != null else 0.0
		for k in cfg.hq_tiers:
			var ins := cfg.hq_inset + k * cfg.hq_tier_inset
			var lo := Vector2(r.position) + Vector2(ins, ins)
			var hi := Vector2(r.end) - Vector2(ins, ins)
			var poly := PackedVector2Array()
			for q in [lo, Vector2(hi.x, lo.y), hi, Vector2(lo.x, hi.y)]:
				var w := CityIsoCamera.lot_to_world(cfg, q)
				poly.append(Vector2(w.x, w.z))
			ch["prisms"].append(prisms.size())
			ch["top"] = maxf(float(ch["top"]), g + (k + 1) * cfg.hq_tier_bu)
			prisms.append({"poly": poly, "y0": g + k * cfg.hq_tier_bu, "h": cfg.hq_tier_bu, "taper": 1.0,
				"ink": Palette.corp_color(cid), "terr": cid, "key": 7919 + k, "building": buildings, "cell": r,
				"centre": Vector2(wc.x, wc.z), "chunk": key, "hq": true, "ground": g, "bid": -1, "part": 0, "parts_n": 1,
				"h_top": (k + 1) * cfg.hq_tier_bu})
		buildings += 1
	if not defer_rules:
		_apply_layout_rules()


## The crossings of the cached street graph of this seed (see `crossings`).
func _graph_crossings() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var cs := CityA2Builder.pg_streets_if_built(CityPlan.for_seed(city_seed))
	if cs == null or cs.graph == null:
		return out
	var g := cs.graph
	var deg := PackedInt32Array()
	deg.resize(g.nodes.size())
	var best := PackedInt32Array()
	best.resize(g.nodes.size())
	best.fill(99)
	for e in g.edge_count():
		var cls: int = g.edge_class[e]
		if cls < CityStreets.ARTERIAL or cls > CityStreets.LANE:
			continue
		for nd: int in [g.edge_a[e], g.edge_b[e]]:
			deg[nd] += 1
			best[nd] = mini(best[nd], cls)
	for nd in g.nodes.size():
		if deg[nd] >= 3:
			var p := g.nodes[nd] / cs.mpc
			out.append({"lot": Vector2i(floori(p.x), floori(p.y)), "class": best[nd]})
	return out


## NA-11: the layout rules on a whole city (not on a part of it), when the content registry holds the corporations. Sets
## `ruled_parts` to the number of prisms changed. Synchronous (headless, export, tests).
func _apply_layout_rules() -> void:
	var job := layout_rules_job()
	if job.is_empty():
		return
	CityLayoutRuler.run_job(job)
	ruled_parts = CityLayoutRuler.land_job(self, job)


## The inputs of the layout rules (main thread: reads the content registry), or {} when they do not apply: rules off,
## a part of the city, no registry, no Grid links. Pass to `CityLayoutRuler.run_job` (any thread), then `land_job`.
func layout_rules_job() -> Dictionary:
	return layout_rules_job_for(layout_corps())


## PERF3: the corporations with a Grid layout from the content registry (main thread), or null without a registry.
static func layout_corps() -> Variant:
	var loop := Engine.get_main_loop() as SceneTree
	var reg: Node = loop.root.get_node_or_null("ContentRegistry") if loop != null else null
	if reg == null:
		return null
	var corps: Array = []
	for cid: StringName in reg.call("all_ids"):
		var c := reg.call("get_content", cid) as CorporationData
		if c != null and c.city_grid != null:
			corps.append(c)
	return corps


## PERF3: layout_rules_job with the registry's corporations read already (`corps`: layout_corps(); any thread).
func layout_rules_job_for(corps: Variant) -> Dictionary:
	if not cfg.layout_rules_on or chunks.size() != chunk_keys(cfg, cfg.city_rect).size() or corps == null:
		return {}
	var plan := CityPlan.for_seed(city_seed)  # NA-12: this model's city, not the running campaign's
	return CityLayoutRuler.make_job(self, corps, func(c: CorporationData) -> Dictionary: return CityLayout.site_points_in(c, plan))


## NA-12 r2: the optional `city.json` sections of this model's city (`coast`, `terrain`; {} for the fixed city).
func city_sections() -> Dictionary:
	return CityPlan.for_seed(city_seed).city_sections(cfg.lot_bu, cfg.district_centre)


## One recorded extrusion (lots, height px) as a world prism.
static func prism_of(p_cfg: CityConfig, e: Dictionary) -> Dictionary:
	var base: PackedVector2Array = e["base"]
	var c := Vector2.ZERO
	for p in base:
		c += p
	c /= base.size()
	var poly := PackedVector2Array()
	for p in base:
		var w := CityIsoCamera.lot_to_world(p_cfg, p)
		poly.append(Vector2(w.x, w.z))
	var wc := CityIsoCamera.lot_to_world(p_cfg, c)
	var h_bu := float(e["h"]) * p_cfg.height_px_bu
	return {"poly": poly, "y0": float(e["z0"]) * p_cfg.height_px_bu, "h": h_bu,
		"taper": float(e["taper"]), "ink": e["ink"], "terr": e["terr"], "key": int(e["key"]), "cell": e["cell"],
		"centre": Vector2(wc.x, wc.z), "hq": false, "bid": int(e.get("bid", -1)), "part": int(e.get("part", 0)),
		"parts_n": int(e.get("parts_n", 1)), "fld": e.get("fld", {}), "h_top": float(e["h_top"]) * p_cfg.height_px_bu if e.has("h_top") else (float(e["z0"]) * p_cfg.height_px_bu + h_bu)}


## PG5c: the chunk box's float32 safety pad (BU).
const BOX_PAD := 0.01


## The world box of chunk `key`: its lots, grown to every prism it holds (a merged cell or an
## HQ reaches past its front lot's chunk), ground to its tallest top.
func chunk_aabb(key: Vector2i) -> AABB:
	var ch: Dictionary = chunks[key]
	if ch.has("box"):
		return ch["box"]
	var r: Rect2i = ch["rect"]
	var a := CityIsoCamera.lot_to_world(cfg, Vector2(r.position))
	var b := CityIsoCamera.lot_to_world(cfg, Vector2(r.end))
	var lo := Vector3(minf(a.x, b.x), 0.0, minf(a.z, b.z))
	var hi := Vector3(maxf(a.x, b.x), 0.0, maxf(a.z, b.z))
	for n: int in ch["prisms"]:
		var pr := prisms[n]
		for q: Vector2 in pr["poly"]:
			lo = Vector3(minf(lo.x, q.x), 0.0, minf(lo.z, q.y))
			hi = Vector3(maxf(hi.x, q.x), hi.y, maxf(hi.z, q.y))  # CITY-A2 r2: keep the tallest top so far (was reset to 0)
		hi.y = maxf(hi.y, float(pr["y0"]) + float(pr["h"]))
	# float32 rounding of position + size can leave a prism's outermost corner a hair outside (PG5c); pad so culling and the audit never see it out
	var box := AABB(lo - Vector3.ONE * BOX_PAD, hi - lo + Vector3.ONE * (2.0 * BOX_PAD))
	ch["box"] = box
	return box


## PG4q: the prisms (massing parts, bottom to top) of S5 building `bid` (empty for a non-S5 building). Built once, in prism order.
func prisms_of_building(bid: int) -> PackedInt32Array:
	if _bid_prisms.is_empty():
		for n in prisms.size():
			var b: int = prisms[n]["bid"]
			if b < 0:
				continue
			var arr: PackedInt32Array = _bid_prisms.get(b, PackedInt32Array())
			arr.append(n)
			_bid_prisms[b] = arr
		if _bid_prisms.is_empty():
			_bid_prisms[-1] = PackedInt32Array()
	return _bid_prisms.get(bid, PackedInt32Array())


## PG4q: the share (0..1) of prism `n`'s wall that faces world direction `dir` (FacadeRules DIRS: +x, -x, +z, -z) and is hidden by a
## neighbour (a party wall: no windows). Only the bottom part of an S5 building has party walls.
func prism_party_fraction(n: int, dir: int) -> float:
	var f := _party_dirs(n)
	return f[dir] if not f.is_empty() else 0.0


## The party fractions of prism `n` per world direction (empty when it has none).
func _party_dirs(n: int) -> PackedFloat32Array:
	if fields == null:
		return PackedFloat32Array()
	if _party_cache.has(n):
		return _party_cache[n]
	var out := PackedFloat32Array()
	var pr: Dictionary = prisms[n]
	var bid: int = pr["bid"]
	if bid >= 0 and int(pr["part"]) == 0 and (pr["poly"] as PackedVector2Array).size() == 4:
		var poly: PackedVector2Array = pr["poly"]
		var c := (poly[0] + poly[1] + poly[2] + poly[3]) * 0.25
		var own_m := maxf(float(pr["h"]) * cfg.fr_m_per_bu, 0.01)
		for e in 4:
			var ph := fields.party_h[bid * CityBuildingFields.FACES + e]
			if ph <= 0.0:
				continue
			var a := poly[e]
			var b := poly[(e + 1) % 4]
			var nrm := (b - a).orthogonal().normalized()
			if nrm.dot((a + b) * 0.5 - c) < 0.0:
				nrm = -nrm
			if out.is_empty():
				out.resize(4)
			var d := FacadeRules.dir_of(nrm)
			out[d] = maxf(out[d], clampf(ph / own_m, 0.0, 1.0))
	_party_cache[n] = out
	return out


## The chunk keys, sorted (row by row).
func keys() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for k: Vector2i in chunks:
		out.append(k)
	out.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y if a.y != b.y else a.x < b.x)
	return out


# --- Picking API (5c / 5d / the views; pure, by screen pixel) ---------------------------------

## The prism under screen pixel `p` for camera `cam` (nearest along the ray), or -1. Only
## the chunks the ray crosses are tested; ties by prism index.
func pick(cam: CityIsoCamera, p: Vector2) -> int:
	var o := cam.ray_origin(p)
	var f := cam.forward()
	var best := -1
	var best_t := INF
	for key in keys():
		if not _ray_hits(o, f, chunk_aabb(key)):
			continue
		for n: int in chunks[key]["prisms"]:
			var t := CityDistrict.ray_prism(o, f, prisms[n])
			if t < best_t:
				best_t = t
				best = n
	return best


## What is under screen pixel `p`: {"prism": int, "building": int, "cell": Rect2i,
## "lot": Vector2i (the ground lot when no building is hit), "terr": StringName,
## "world": Vector3 (the ground point under the pixel)}.
func pick_info(cam: CityIsoCamera, p: Vector2) -> Dictionary:
	var g := ground_point(cam, p)
	var lot := CityIsoCamera.world_to_lot(cfg, g)
	var out := {"prism": -1, "building": -1, "cell": Rect2i(), "lot": Vector2i(floori(lot.x), floori(lot.y)),
		"terr": &"", "world": g}
	var n := pick(cam, p)
	if n >= 0:
		var pr := prisms[n]
		out["prism"] = n
		out["building"] = pr["building"]
		out["cell"] = pr["cell"]
		out["terr"] = pr["terr"]
		var cell: Rect2i = pr["cell"]
		out["lot"] = cell.end - Vector2i.ONE
	return out


## The building id under screen pixel `p`, or -1.
func pick_building(cam: CityIsoCamera, p: Vector2) -> int:
	var n := pick(cam, p)
	return int(prisms[n]["building"]) if n >= 0 else -1


## The ground lot under screen pixel `p` (buildings ignored).
func lot_at(cam: CityIsoCamera, p: Vector2) -> Vector2i:
	var l := CityIsoCamera.world_to_lot(cfg, ground_point(cam, p))
	return Vector2i(floori(l.x), floori(l.y))


## CITY-A2 step 2: the ground (BU) at lot point `lot` (0 without terrain).
func ground_at(lot: Vector2) -> float:
	return terrain.height_at(lot.x, lot.y) if terrain != null else 0.0


## CITY-A2 step 2: the world point on the ground (the terrain) under screen pixel `p`: the ray's crossing of the ground's
## height found by `cfg.ground_pick_steps` fixed-point steps from sea level (exact on flat ground).
func ground_point(cam: CityIsoCamera, p: Vector2) -> Vector3:
	var g := cam.unproject(p, 0.0)
	if terrain == null:
		return g
	for k in cfg.ground_pick_steps:
		g = cam.unproject(p, ground_at(CityIsoCamera.world_to_lot(cfg, g)))
	return g


## The tallest top (BU) over lot `lot` (0 = no building), for markers floating over roofs.
func top_at(lot: Vector2i) -> float:
	var key := Vector2i(floori(float(lot.x) / cfg.chunk_lots), floori(float(lot.y) / cfg.chunk_lots))
	if not chunks.has(key):
		return 0.0
	var top := 0.0
	for n: int in chunks[key]["prisms"]:
		var pr := prisms[n]
		if (pr["cell"] as Rect2i).has_point(lot):
			top = maxf(top, float(pr["y0"]) + float(pr["h"]))
	return top


## The whole city's world box.
func bounds() -> AABB:
	var out := AABB()
	var first := true
	for key in keys():
		var b := chunk_aabb(key)
		out = b if first else out.merge(b)
		first = false
	return out


## Slab test: does the line o + f t cross box `b`?
static func _ray_hits(o: Vector3, f: Vector3, b: AABB) -> bool:
	var t0 := -INF
	var t1 := INF
	for axis in 3:
		var lo := b.position[axis]
		var hi := b.end[axis]
		if absf(f[axis]) < 1e-9:
			if o[axis] < lo or o[axis] > hi:
				return false
			continue
		var a := (lo - o[axis]) / f[axis]
		var c := (hi - o[axis]) / f[axis]
		t0 = maxf(t0, minf(a, c))
		t1 = minf(t1, maxf(a, c))
	return t0 <= t1
