class_name CityA2Features
extends Node3D
## CITY-A2 step 2: the planner city's features over the 3D city's ground, as plain meshes in the ground material (vertex
## colour) and glow lines in the lane material (vertex colour = emission): A2's roads by class (decks lifted by class,
## with side faces when high: the ring, motorways and truck roads read as raised roads; interchange ramps), the rails by
## kind and their stations, the corporate walls (open at the gates) with a checkpoint on each gate, the port's terminal
## and piers, the drowned quarter's water sheet, and the undercity entrances. Tunnel stretches of roads and rails, and
## the undercity tunnels, lie below grade: not drawn. Every vertex stands on the terrain (CityPlan.terrain).
## `build` is pure (plan and config in, meshes out, no randomness); numbers: CityConfig's "A2 features" group.

## A built feature set: name -> {"mesh": ArrayMesh or null, "lane": bool (lane material), "quads": int}; "hidden": road
## and rail segments under ground (tunnels); "gates": wall segments left open.
var parts: Dictionary = {}
var hidden: int = 0
var gates: int = 0
## Art variant (traffic_corp_colour_on): the deck traffic lanes as world polylines for the motion layers' moving cars, [{"points": PackedVector3Array, "side": +1 (tail lights, travels with the polyline) / -1 (head lights, against it), "seed": int}]. Empty with the switch off (the cars are static quads then).
var deck_lanes: Array[Dictionary] = []

const ORDER: Array[String] = ["roads", "road_glow", "wall_light", "ramps", "flyovers", "pillars", "rails", "rail_glow", "stations", "walls",
	"checkpoints", "port", "piers", "entrances", "drowned", "hwy_light"]


## The feature node of `plan` (its A2 raster and terrain) for config `cfg`: `ground_mat` for the solid parts, `lane_mat`
## for the glow lines, `water_mat` for the drowned quarter's sheet.
static func make(cfg: CityConfig, plan: CityPlan, ground_mat: Material, lane_mat: Material, water_mat: Material) -> CityA2Features:
	var f := CityA2Features.new()
	f.name = "A2Features"
	var b := built(cfg, plan)
	f.parts = b["parts"]
	f.hidden = b["hidden"]
	f.gates = b["gates"]
	f.deck_lanes = b["deck_lanes"]
	for k: String in ORDER:
		var p: Dictionary = f.parts[k]
		if p["mesh"] == null:
			continue
		var mi := MeshInstance3D.new()
		mi.name = k.capitalize().replace(" ", "")
		mi.mesh = p["mesh"]
		mi.material_override = water_mat if k == "drowned" else (lane_mat if p["lane"] else ground_mat)
		if k == "hwy_light":
			# Round 19: the highways' lights keep their colour through the grade (the neon class) and glow additively around the deck.
			var hm := ShaderMaterial.new()
			hm.shader = load("res://shaders/city/city_neon.gdshader")
			mi.material_override = hm
			mi.layers = 1 << (CityView3D.WORLD_LAYER - 1)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		f.add_child(mi)
	return f


## PERF2: `build` kept per config and plan (the map and the street views draw the same city: ~1.8 s once instead of per view);
## the meshes are shared read-only. The last BUILT_KEEP plans.
static var _built: Dictionary = {}
const BUILT_KEEP := 2


static func built(cfg: CityConfig, plan: CityPlan) -> Dictionary:
	var key := "%s|%d" % [cfg.resource_path, plan.get_instance_id()]
	if _data_jobs.has(key):
		var job: Dictionary = _data_jobs[key]
		WorkerThreadPool.wait_for_task_completion(int(job["task"]))
		_data_jobs.erase(key)
		if (job["out"] as Array)[0] != null:
			if _built.size() >= BUILT_KEEP:
				_built.erase(_built.keys()[0])
			_built[key] = realize((job["out"] as Array)[0])
	if cfg.resource_path == "" or not _built.has(key):
		var b := build(cfg, plan)
		if cfg.resource_path == "":
			return b
		if _built.size() >= BUILT_KEEP:
			_built.erase(_built.keys()[0])
		_built[key] = b
	return _built[key]


## PERF2: feature arrays building on a worker (key -> {"task", "out": [build_data result]}).
static var _data_jobs: Dictionary = {}


## PERF2: starts `plan`'s feature arrays (build_data: plain arrays, no mesh) on a worker unless they are built or building; `built`
## joins them and makes the meshes. BGame calls it once the campaign's model is in (~1.8 s off the map's first frame).
static func prefetch(cfg: CityConfig, plan: CityPlan) -> void:
	if cfg.resource_path == "" or plan == null:
		return
	var key := "%s|%d" % [cfg.resource_path, plan.get_instance_id()]
	if _built.has(key) or _data_jobs.has(key):
		return
	var out: Array = [null]
	var task := WorkerThreadPool.add_task(func() -> void: out[0] = build_data(cfg, plan), true, "CityA2Features")  # PERF3: high: never behind the chunk tasks
	_data_jobs[key] = {"task": task, "out": out}


## PERF3: true unless `plan`'s feature arrays are still being made on a worker (a staged view waits a frame, never blocks).
static func job_done(cfg: CityConfig, plan: CityPlan) -> bool:
	if plan == null:
		return true
	var key := "%s|%d" % [cfg.resource_path, plan.get_instance_id()]
	return not _data_jobs.has(key) or WorkerThreadPool.is_task_completed(int(_data_jobs[key]["task"]))


## PERF2 / QUIT1: joins every feature job still running (the game's exit).
static func finish_jobs() -> void:
	for key: String in _data_jobs.keys():
		WorkerThreadPool.wait_for_task_completion(int(_data_jobs[key]["task"]))
	_data_jobs.clear()


## The feature meshes of `plan`: {"parts": name -> {"mesh", "lane", "quads"}, "hidden": int, "gates": int}. Empty parts
## (no A2) when the plan has no raster.
static func build(cfg: CityConfig, plan: CityPlan) -> Dictionary:
	return realize(build_data(cfg, plan))


## PERF2: `build_data`'s arrays made into the meshes `build` gives (main thread).
static func realize(d: Dictionary) -> Dictionary:
	var parts: Dictionary = {}
	for k: String in d["parts"]:
		var p: Dictionary = d["parts"][k]
		var mesh: ArrayMesh = null
		if not (p["arrays"] as Array).is_empty():
			mesh = ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, p["arrays"])
		parts[k] = {"mesh": mesh, "lane": p["lane"], "quads": p["quads"]}
	return {"parts": parts, "hidden": d["hidden"], "gates": d["gates"], "deck_lanes": d["deck_lanes"]}


## PERF2: `build` as plain arrays ({"parts": name -> {"arrays", "lane", "quads"}, ...}): no mesh, so a worker thread may run it.
static func build_data(cfg: CityConfig, plan: CityPlan) -> Dictionary:
	var acc := {}
	for k: String in ORDER:
		acc[k] = _Acc.new(k in ["road_glow", "rail_glow", "wall_light", "hwy_light"])
	var out := {"parts": {}, "hidden": 0, "gates": 0, "deck_lanes": [] as Array[Dictionary]}
	if plan.a2 != null and plan.terrain != null:
		var ctx := _Ctx.new(cfg, plan)
		_roads(ctx, acc)
		_flyovers(ctx, acc)
		if cfg.a2_rails_draw:
			_rails(ctx, acc)
		_walls(ctx, acc)
		_port(ctx, acc)
		_undercity(ctx, acc)
		out["hidden"] = ctx.hidden
		out["gates"] = ctx.gates
		out["deck_lanes"] = ctx.deck_lanes
	for k: String in ORDER:
		var a: _Acc = acc[k]
		out["parts"][k] = {"arrays": a.commit_arrays(), "lane": a.lane, "quads": a.quads}
	return out


class _Ctx:
	var cfg: CityConfig
	var ras: CityA2Raster
	var terrain: CityA2Terrain
	var a2: CityPlanA2
	var hidden: int = 0
	var gates: int = 0
	var deck_lanes: Array[Dictionary] = []
	var lane_groups: int = 0
	var _trim: Dictionary = {}

	## Round 27 (designer ruling 1): the polyline of road `r`, a highway's ends trimmed where the end segment crosses another highway within `cfg.a2_overhang_max_bu`: the deck stops where the interchange arcs start instead of overhanging it.
	func pl_of(r: Dictionary) -> PackedVector2Array:
		var cls: StringName = r["class"]
		if not cfg.a2_trim_overhang or not (cls in [&"ring", &"motorway", &"truck"]):
			return r["polyline"]
		if _trim.is_empty():
			var hw: Array = []
			for q: Dictionary in a2.roads:
				if q["class"] in [&"ring", &"motorway", &"truck"]:
					hw.append(q)
			for q: Dictionary in hw:
				var pl: PackedVector2Array = q["polyline"]
				var out := pl.duplicate()
				for end in 2:
					if out.size() < 2:
						break
					var a := out[0] if end == 0 else out[out.size() - 1]
					var b := out[1] if end == 0 else out[out.size() - 2]
					var best := INF
					var hit := Vector2.ZERO
					for o: Dictionary in hw:
						if o["id"] == q["id"]:
							continue
						var op: PackedVector2Array = o["polyline"]
						for k in op.size() - 1:
							var x: Variant = Geometry2D.segment_intersects_segment(a, b, op[k], op[k + 1])
							if x != null:
								var dd: float = a.distance_to(x)
								if dd < best:
									best = dd
									hit = x
					if best < INF and bu(best) <= cfg.a2_overhang_max_bu:
						# The end moves to the crossing, along the end segment's own direction (the deck ends on the other highway's line).
						if end == 0:
							out[0] = hit
						else:
							out[out.size() - 1] = hit
				_trim[q["id"]] = out
		return _trim.get(r["id"], r["polyline"])

	## Round 30 (designer: upper decks hide the traffic below, glow only on the top deck): true when `m` (metres) at deck height `lift` lies under another highway deck that is at least 2 BU higher (within its half width).
	func covered(m: Vector2, lift: float, self_id: int) -> bool:
		if _cover.is_empty():
			for q: Dictionary in a2.roads:
				if q["class"] in [&"ring", &"motorway", &"truck"]:
					var qid: StringName = q["id"]
					var ql: float = float(cfg.a2_road_lift_ids[qid]) if cfg.a2_road_lift_ids.has(qid) else 0.0
					_cover.append({"pl": pl_of(q), "id": String(qid).hash(), "lift": ql, "cls": q["class"], "w": float(cfg.a2_road_width.get(q["class"], 5.0)) * 0.5})
		if _cover_walls_added == 0 and cfg.a2_walls_draw:
			_cover_walls_added = 1
			for wid: StringName in a2.walls:
				if wid != &"solace":
					_cover.append({"pl": a2.walls[wid]["wall"], "id": String(wid).hash() + 17, "lift": cfg.a2_wall_hwy_lift, "cls": &"truck", "w": float(cfg.a2_road_width.get(&"truck", 4.6)) * 0.5})
		for e: Dictionary in _cover:
			if int(e["id"]) == self_id:
				continue
			var el: float = e["lift"]
			if el <= 0.0:
				el = CityA2Features._lift_of(cfg.a2_road_lift, e["cls"], 0)
				if e["cls"] == &"motorway":
					el = maxf((cfg.a2_road_lift[&"motorway"] as Vector2).x, (cfg.a2_road_lift[&"motorway"] as Vector2).y)
			if el < lift + 2.0:
				continue
			var pl: PackedVector2Array = e["pl"]
			for k in pl.size() - 1:
				if Geometry2D.get_closest_point_to_segment(m, pl[k], pl[k + 1]).distance_to(m) <= metres(float(e["w"]) + 1.0):
					return true
		return false

	var _cover: Array = []
	var _cover_walls_added: int = 0

	func _init(p_cfg: CityConfig, plan: CityPlan) -> void:
		cfg = p_cfg
		ras = plan.a2
		terrain = plan.terrain
		a2 = plan.a2.a2

	## The world point of A2 point `m` (metres) `lift` BU over the ground.
	func at(m: Vector2, lift: float) -> Vector3:
		var l := ras.lot_of(m)
		return CityIsoCamera.lot_to_world(cfg, l, terrain.height_at(l.x, l.y) + lift)

	## The world point of A2 point `m` on the ground.
	func ground(m: Vector2) -> Vector3:
		return at(m, 0.0)

	## Metres to BU.
	func bu(metres: float) -> float:
		return metres / ras.metres_per_lot * cfg.lot_bu

	## BU to metres.
	func metres(bu_v: float) -> float:
		return bu_v / cfg.lot_bu * ras.metres_per_lot


class _Acc:
	var st := SurfaceTool.new()
	var lane: bool = false
	var quads: int = 0

	func _init(p_lane: bool) -> void:
		lane = p_lane
		st.begin(Mesh.PRIMITIVE_TRIANGLES)

	func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
		for p: Vector3 in [a, b, c, a, c, d]:
			st.set_color(col)
			st.set_normal(Vector3.UP)
			st.add_vertex(p)
		quads += 1

	func quadc(a: Vector3, b: Vector3, c: Vector3, d: Vector3, ca: Color, cb: Color, cc: Color, cd: Color) -> void:
		var pts: Array[Vector3] = [a, b, c, a, c, d]
		var cols: Array[Color] = [ca, cb, cc, ca, cc, cd]
		for i in 6:
			st.set_color(cols[i])
			st.set_normal(Vector3.UP)
			st.add_vertex(pts[i])
		quads += 1

	func tri(a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
		for p: Vector3 in [a, b, c]:
			st.set_color(col)
			st.set_normal(Vector3.UP)
			st.add_vertex(p)
		quads += 1

	func commit() -> ArrayMesh:
		if quads == 0:
			return null
		if not lane:
			st.generate_normals()
		return st.commit()

	## PERF2: the surface arrays `commit` would make its mesh of ([] when empty); no RenderingServer call.
	func commit_arrays() -> Array:
		if quads == 0:
			return []
		if not lane:
			st.generate_normals()
		return st.commit_to_arrays()


## True when segment a-b (metres) runs inside one of `tunnels` (its midpoint within `tol` metres of a tunnel polyline).
static func _in_tunnel(a: Vector2, b: Vector2, tunnels: Array[PackedVector2Array], tol: float) -> bool:
	var mid := (a + b) * 0.5
	for t in tunnels:
		for k in t.size() - 1:
			if Geometry2D.get_closest_point_to_segment(mid, t[k], t[k + 1]).distance_to(mid) <= tol:
				return true
	return false


## A deck along polyline `pl` (metres): `half` BU each side, `lift` BU over the ground, colour `col`; side faces down to the
## ground from `cfg.a2_deck_skirt_from` BU, pillars into `pillar_acc` (when not null) from `cfg.a2_pillar_from` BU; a glow
## line (`glow_half` BU, colour `glow`) into `glow_acc` (skipped when null). Segments in `tunnels` are not drawn (counted
## in ctx.hidden).
static func _deck(ctx: _Ctx, acc: _Acc, glow_acc: _Acc, pillar_acc: _Acc, pl: PackedVector2Array, half: float, lift: float,
		col: Color, glow: Color, glow_half: float, tunnels: Array[PackedVector2Array]) -> void:
	var cfg := ctx.cfg
	var hm := ctx.metres(half)
	var gm := ctx.metres(glow_half)
	var pillars := pillar_acc != null and lift >= cfg.a2_pillar_from
	var skirt := lift >= cfg.a2_deck_skirt_from and not pillars
	var run := 0.0
	for k in pl.size() - 1:
		var a := pl[k]
		var b := pl[k + 1]
		if a.is_equal_approx(b):
			continue
		if not tunnels.is_empty() and _in_tunnel(a, b, tunnels, cfg.a2_tunnel_tol_m):
			ctx.hidden += 1
			continue
		var d := (b - a).normalized()
		var n := Vector2(-d.y, d.x)
		var ea := a - d * hm * 0.5
		var eb := b + d * hm * 0.5  # overlap the joints a little (no gaps at bends)
		acc.quad(ctx.at(ea + n * hm, lift), ctx.at(eb + n * hm, lift), ctx.at(eb - n * hm, lift), ctx.at(ea - n * hm, lift), col)
		if skirt:
			for s: float in [1.0, -1.0]:
				acc.quad(ctx.at(ea + n * hm * s, lift), ctx.at(eb + n * hm * s, lift), ctx.ground(eb + n * hm * s), ctx.ground(ea + n * hm * s), col)
		if pillars:
			var seg := ctx.bu(a.distance_to(b))
			while run <= seg:
				var m := a + d * ctx.metres(run)
				_box(ctx, pillar_acc, m, d, Vector3(cfg.a2_pillar_bu, cfg.a2_pillar_bu, lift), 0.0, col)
				run += cfg.a2_pillar_every_bu
			run -= seg
		if glow_acc != null:
			var gl := lift + cfg.lane_stroke_bu
			glow_acc.quad(ctx.at(a + n * gm, gl), ctx.at(b + n * gm, gl), ctx.at(b - n * gm, gl), ctx.at(a - n * gm, gl), glow)


## The lift (BU) of road / rail number `k` of class `cls` in `table` (a float, or a Vector2 alternating by `k`).
static func _lift_of(table: Dictionary, cls: StringName, k: int) -> float:
	var v: Variant = table.get(cls, 0.0)
	if v is Vector2:
		return (v as Vector2).x if k % 2 == 0 else (v as Vector2).y
	return float(v)


## A box centred on A2 point `m` (metres) on the ground: `size` (x along `dir`, y across, z high; BU).
static func _box(ctx: _Ctx, acc: _Acc, m: Vector2, dir: Vector2, size: Vector3, lift: float, col: Color) -> void:
	var d := dir.normalized() if dir.length() > 0.0 else Vector2.RIGHT
	var n := Vector2(-d.y, d.x)
	var hx := ctx.metres(size.x * 0.5)
	var hy := ctx.metres(size.y * 0.5)
	var c: Array[Vector2] = [m - d * hx - n * hy, m + d * hx - n * hy, m + d * hx + n * hy, m - d * hx + n * hy]
	var base := INF
	for q in c:
		base = minf(base, ctx.ground(q).y)
	var top := base + lift + size.z
	var tops: Array[Vector3] = []
	var bots: Array[Vector3] = []
	for q in c:
		var w := ctx.ground(q)
		tops.append(Vector3(w.x, top, w.z))
		bots.append(Vector3(w.x, base, w.z))
	acc.quad(tops[0], tops[1], tops[2], tops[3], col)
	for k in 4:
		var k2 := (k + 1) % 4
		acc.quad(tops[k], tops[k2], bots[k2], bots[k], col)


static func _roads(ctx: _Ctx, acc: Dictionary) -> void:
	var cfg := ctx.cfg
	var seen := {}
	for r: Dictionary in ctx.a2.roads:
		var cls: StringName = r["class"]
		var id: StringName = r["id"]
		var k: int = seen.get(cls, 0)
		seen[cls] = k + 1
		var w: float = float(cfg.a2_road_width_ids.get(id, cfg.a2_road_width.get(cls, ctx.bu(float(r["width"])))))
		var half := maxf(w * 0.5, cfg.a2_road_min_half_bu)
		var lift: float = float(cfg.a2_road_lift_ids[id]) if cfg.a2_road_lift_ids.has(id) else _lift_of(cfg.a2_road_lift, cls, k)
		var glow: Color = _road_tint(cfg, cfg.a2_road_glow.get(cls, cfg.street))
		var tun: Array[PackedVector2Array] = r["tunnels"]
		if cfg.a2_highway_tunnels_drawn and cls in [&"ring", &"motorway", &"truck"]:
			tun = [] as Array[PackedVector2Array]  # round 27: a highway's tunnel stretch is drawn too (it read as a random break in the deck)
		_deck(ctx, acc["roads"], acc["road_glow"], acc["pillars"], ctx.pl_of(r), half, lift, cfg.a2_deck_color.get(cls, cfg.street), glow,
			half * cfg.a2_road_glow_share, tun)
		if cfg.traffic_on and cls in [&"ring", &"motorway", &"truck"]:
			var plr: PackedVector2Array = ctx.pl_of(r)
			var lfs := PackedFloat32Array()
			lfs.resize(plr.size())
			lfs.fill(lift)
			_traffic(ctx, acc, plr, lfs, half, String(id).hash(), tun, cls, false)
	var ramp_lift := _lift_of(cfg.a2_road_lift, &"arterial", 0)
	# Round 37 (rule 16): the plan's own interchange ramps are used when both ends land on road lots (never a park, the water or off the road), de-duplicated against the view-invented crossings; the rest of the plan ramps stay hidden.
	var drawn: Array = []
	if cfg.interchange_on:
		for rp: Dictionary in flyover_ramps(ctx):
			drawn.append(rp["points"])
	for ix: Dictionary in ctx.a2.interchanges:
		for pl: PackedVector2Array in ix["ramps"]:
			var use := not (cfg.interchange_on and cfg.hide_plan_ramps)
			if not use and cfg.plan_ramps_on and CityRoadAudit.plan_ramp_ok(ctx.ras, pl, drawn, cfg.plan_ramp_dedup_m):
				use = true
			if use:
				drawn.append(pl)
				_deck(ctx, acc["ramps"], null, null, pl, cfg.a2_road_min_half_bu, ramp_lift, cfg.street, Color.BLACK, 0.0,
					[] as Array[PackedVector2Array])


## The elevated highways (ring, motorway, truck road) as {"id", "pl", "closed", "lift", "tunnels", "cls"} records in plan order, with the lift the deck is drawn at.
static func highway_roads(ctx: _Ctx) -> Array:
	var cfg := ctx.cfg
	var out: Array = []
	var seen := {}
	for r: Dictionary in ctx.a2.roads:
		var cls: StringName = r["class"]
		var id: StringName = r["id"]
		var k: int = seen.get(cls, 0)
		seen[cls] = k + 1
		var lift: float = float(cfg.a2_road_lift_ids[id]) if cfg.a2_road_lift_ids.has(id) else _lift_of(cfg.a2_road_lift, cls, k)
		if cls in [&"ring", &"motorway", &"truck"]:
			out.append({"id": id, "pl": ctx.pl_of(r), "closed": r["closed"], "lift": lift, "tunnels": r["tunnels"], "cls": cls})
	return out


## G1 round 10: the interchange ramps (CityInterchangeKit) as raised decks: each joins one highway deck to the other, with a deck edge, pillars and a thin glow line.
static func flyover_ramps(ctx: _Ctx) -> Array[Dictionary]:
	var cfg := ctx.cfg
	if not cfg.interchange_on:
		return []
	var roads := highway_roads(ctx)
	var all := CityInterchangeKit.all_ramps(roads, cfg.a2_pillar_from, ctx.metres(cfg.interchange_reach_bu), cfg.interchange_min_sin, cfg.interchange_snap_m, cfg.interchange_snap_m)
	if not cfg.ramp_road_only:
		return all
	var keep: Array[Dictionary] = []
	for rp: Dictionary in all:
		# Round 37: a view-invented ramp must land on road lots at both ends (the highway decks' own lots); the others are dropped.
		if CityRoadAudit.audit_ramp_ends(ctx.ras, [rp["points"]]).is_empty():
			keep.append(rp)
	return keep


## The interchange ramp polylines (A2 metres) of `plan`, for callers that need where the ramps lie (the lamp plan keeps streetlights off them).
static func ramp_polylines(cfg: CityConfig, plan: CityPlan) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	if plan.a2 == null or plan.terrain == null:
		return out
	for rp: Dictionary in flyover_ramps(_Ctx.new(cfg, plan)):
		out.append(rp["points"])
	return out


static func _flyovers(ctx: _Ctx, acc: Dictionary) -> void:
	var cfg := ctx.cfg
	var roads := highway_roads(ctx)
	for rp: Dictionary in flyover_ramps(ctx):
		var pts: PackedVector2Array = rp["points"]
		var ra: Dictionary = roads[rp["from"]]
		var rb: Dictionary = roads[rp["to"]]
		var la: float = ra["lift"]
		var lb: float = rb["lift"]
		var hi: Dictionary = ra if la >= lb else rb
		var col: Color = cfg.a2_deck_color.get(hi["cls"], cfg.street)
		var edge := col * cfg.interchange_edge_shade
		edge.a = 1.0
		var glow: Color = _road_tint(cfg, cfg.a2_road_glow.get(hi["cls"], cfg.street))
		var half := ctx.metres(cfg.interchange_half_bu)
		var gm := half * cfg.a2_road_glow_share
		var n_s := pts.size() - 1
		if cfg.traffic_on:
			var lfr := PackedFloat32Array()
			for k in pts.size():
				lfr.append(CityInterchangeKit.lift_at(la, lb, float(k) / float(n_s)))
			_traffic(ctx, acc, pts, lfr, cfg.interchange_half_bu, (String(ra["id"]) + String(rb["id"])).hash() + int(pts[0].x), [], hi["cls"], true)
		var run := 0.0
		for k in n_s:
			var a := pts[k]
			var b := pts[k + 1]
			var d := (b - a).normalized()
			var nrm := Vector2(-d.y, d.x)
			var t0 := float(k) / float(n_s)
			var t1 := float(k + 1) / float(n_s)
			var y0 := CityInterchangeKit.lift_at(la, lb, t0)
			var y1 := CityInterchangeKit.lift_at(la, lb, t1)
			var ea := a - d * ctx.metres(0.1)
			var eb := b + d * ctx.metres(0.1)
			acc["flyovers"].quad(ctx.at(ea + nrm * half, y0), ctx.at(eb + nrm * half, y1), ctx.at(eb - nrm * half, y1), ctx.at(ea - nrm * half, y0), col)
			for sd: float in [1.0, -1.0]:
				acc["flyovers"].quad(ctx.at(ea + nrm * half * sd, y0), ctx.at(eb + nrm * half * sd, y1),
					ctx.at(eb + nrm * half * sd, y1 - cfg.interchange_thick_bu), ctx.at(ea + nrm * half * sd, y0 - cfg.interchange_thick_bu), edge)
			var gl := cfg.lane_stroke_bu
			acc["road_glow"].quad(ctx.at(a + nrm * gm, y0 + gl), ctx.at(b + nrm * gm, y1 + gl), ctx.at(b - nrm * gm, y1 + gl), ctx.at(a - nrm * gm, y0 + gl), glow)
			var seg := ctx.bu(a.distance_to(b))
			while run <= seg:
				var m := a + d * ctx.metres(run)
				var yl := lerpf(y0, y1, run / maxf(seg, 0.0001))
				if yl >= 1.0:
					_box(ctx, acc["pillars"], m, d, Vector3(cfg.a2_pillar_bu, cfg.a2_pillar_bu, yl - cfg.interchange_thick_bu), 0.0, col)
				run += cfg.interchange_pillar_every_bu
			run -= seg


## G1 round 27 (designer ruling 2): traffic on an elevated deck is INDIVIDUAL thin light streaks, like very fast cars: a red tail-light streak down the lanes of one half of the deck, a white headlight streak down the other half,
## each car its own short quad (length `cfg.hwy_car_len` BU range, gap `cfg.hwy_car_gap`, half width `cfg.hwy_stripe_half_share` of the deck half width). The deck itself is plain road colour (no glow line, no edge light).
## Each car is a separate entity of its lane (lane, car number) so a later "living city" pass can move them along the lane. `lifts` is the deck height at each vertex of `pl`; segments in `tunnels` are skipped. Lights go into acc["hwy_light"].
static func _traffic(ctx: _Ctx, acc: Dictionary, pl: PackedVector2Array, lifts: PackedFloat32Array, half: float, seed_id: int, tunnels: Array, cls: StringName, one_way: bool = false) -> void:
	var cfg := ctx.cfg
	var lit: _Acc = acc["hwy_light"]
	var lane := half * cfg.hwy_lane_share
	var sw := ctx.metres(maxf(half * cfg.hwy_stripe_half_share, 0.03))
	var offs: Array[float] = [lane * cfg.hwy_stripe_offsets.x, lane * cfg.hwy_stripe_offsets.y]
	var ya := cfg.lane_stroke_bu * 2.0
	# One run state per lane: 2 lanes on each of the 2 sides; the distance along the polyline the next car starts at, and its number.
	var run := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
	var num := PackedInt32Array([0, 0, 0, 0])
	var length := 0.0
	var moving := CityCorpColor.traffic != null  # art variant: the lanes go to the motion layers as polylines, no static quads
	var runs: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array(), PackedVector3Array(), PackedVector3Array()]
	for k in pl.size() - 1:
		var a := pl[k]
		var b := pl[k + 1]
		if a.is_equal_approx(b):
			continue
		var seg := ctx.bu(a.distance_to(b))
		if not tunnels.is_empty() and _in_tunnel(a, b, tunnels, cfg.a2_tunnel_tol_m) and not cfg.a2_highway_tunnels_drawn:
			length += seg
			_flush_lanes(ctx, runs, seed_id, one_way)
			continue
		var d := (b - a).normalized()
		var nrm := Vector2(-d.y, d.x)
		if not one_way and ctx.covered((a + b) * 0.5, lifts[k], seed_id):
			length += seg
			_flush_lanes(ctx, runs, seed_id, one_way)
			continue  # under an upper deck: no rail, no cars
		if cfg.hwy_rail_gain > 0.0 and not one_way:  # round 42: a ramp stub has no colour rail (the rails merged into flat coloured rectangles)
			# Round 28: a colour rail along both deck edges, one colour per highway (a hash of its seed id).
			var rc: Color = _road_tint(cfg, cfg.hwy_rail_colors[absi(seed_id) % cfg.hwy_rail_colors.size()]) * cfg.hwy_rail_gain
			rc.a = 1.0
			var rh := ctx.metres(cfg.hwy_rail_half_bu)
			var hm := ctx.metres(half)
			for sd: float in [1.0, -1.0]:
				lit.quad(ctx.at(a + nrm * (hm + rh) * sd, lifts[k] + ya), ctx.at(b + nrm * (hm + rh) * sd, lifts[k + 1] + ya), ctx.at(b + nrm * (hm - rh) * sd, lifts[k + 1] + ya), ctx.at(a + nrm * (hm - rh) * sd, lifts[k] + ya), rc)
		for ln in 4:
			var side := 1.0 if ln < 2 else -1.0
			if one_way:
				side = 1.0 if (seed_id & 1) == 0 else -1.0  # a ramp carries one direction only
			var om := ctx.metres(offs[ln % 2])
			if moving:
				var rl := runs[ln]
				var oo2 := om * side
				if rl.is_empty():
					rl.append(ctx.at(a + nrm * oo2, lifts[k] + ya))
				rl.append(ctx.at(b + nrm * oo2, lifts[k + 1] + ya))
				runs[ln] = rl
				continue
			while run[ln] < length + seg:
				var c := num[ln]
				var clen := lerpf(cfg.hwy_car_len.x, cfg.hwy_car_len.y, CityMeshKit.hash01(seed_id, c * 4 + ln, 81))
				var gap := lerpf(cfg.hwy_car_gap.x, cfg.hwy_car_gap.y, CityMeshKit.hash01(seed_id, c * 4 + ln, 82))
				var s0 := maxf(run[ln] - length, 0.0)
				var s1 := minf(run[ln] + clen - length, seg)
				if s1 > s0:
					var y0 := lerpf(lifts[k], lifts[k + 1], s0 / maxf(seg, 0.0001)) + ya
					var y1 := lerpf(lifts[k], lifts[k + 1], s1 / maxf(seg, 0.0001)) + ya
					var p0 := a + d * ctx.metres(s0)
					var p1 := a + d * ctx.metres(s1)
					var br := lerpf(0.8, 1.15, CityMeshKit.hash01(seed_id, c * 4 + ln, 83))
					var col: Color = (cfg.hwy_tail if side > 0.0 else cfg.hwy_head) * br
					col.a = 1.0
					var o := om * side
					lit.quad(ctx.at(p0 + nrm * (o + sw), y0), ctx.at(p1 + nrm * (o + sw), y1), ctx.at(p1 + nrm * (o - sw), y1), ctx.at(p0 + nrm * (o - sw), y0), col)
				if run[ln] + clen > length + seg:
					break
				run[ln] += clen + gap
				num[ln] += 1
		length += seg
	_flush_lanes(ctx, runs, seed_id, one_way)


## Art variant: ends the open lane runs of a deck (a tunnel, an upper deck or the end of the road) into `ctx.deck_lanes`, one record per lane (side from the lane number, one direction on a ramp).
static func _flush_lanes(ctx: _Ctx, runs: Array[PackedVector3Array], seed_id: int, one_way: bool) -> void:
	ctx.lane_groups += 1
	for ln in 4:
		var rl := runs[ln]
		if rl.size() >= 2 and not (one_way and ln >= 2):  # a ramp's lanes 2 and 3 repeat lanes 0 and 1 (one direction)
			var side := 1.0 if ln < 2 else -1.0
			if one_way:
				side = 1.0 if (seed_id & 1) == 0 else -1.0
			ctx.deck_lanes.append({"points": rl, "side": side, "seed": seed_id, "lane": ln, "group": ctx.lane_groups})
		runs[ln] = PackedVector3Array()


## Art variant (traffic_corp_colour_on): a road carries no colour but its cars' lights; a road glow / deck rail colour becomes the neutral grey of the same luminance, scaled by `cfg.traffic_road_neutral_gain`. Unchanged with the switch off.
static func _road_tint(cfg: CityConfig, c: Color) -> Color:
	if not cfg.traffic_corp_colour_on:
		return c
	var lum := c.r * 0.299 + c.g * 0.587 + c.b * 0.114
	return Color(lum, lum, lum, c.a) * cfg.traffic_road_neutral_gain


static func _rails(ctx: _Ctx, acc: Dictionary) -> void:
	var cfg := ctx.cfg
	for r: Dictionary in ctx.a2.rails:
		var kind: StringName = r["kind"]
		var half := maxf(ctx.bu(float(r["gauge"])) * 0.5, cfg.a2_rail_min_half_bu)
		var glow: Color = cfg.a2_rail_glow.get(kind, cfg.a2_rail_color)
		_deck(ctx, acc["rails"], acc["rail_glow"], acc["pillars"], r["polyline"], half, _lift_of(cfg.a2_rail_lift, kind, 0),
			cfg.a2_rail_color, glow, half * cfg.a2_road_glow_share, r["tunnels"])
	for r2: Dictionary in ctx.a2.rails:
		# A thin cyan underglow band along the deck (lit from below), in the lane material.
		var kind2: StringName = r2["kind"]
		var lift2 := _lift_of(cfg.a2_rail_lift, kind2, 0)
		var pl2: PackedVector2Array = r2["polyline"]
		var ug: Color = (cfg.a2_rail_glow.get(kind2, cfg.a2_rail_color) as Color) * cfg.a2_rail_under_gain
		ug.a = 1.0
		var uh := ctx.metres(cfg.a2_rail_under_half_bu)
		for k in pl2.size() - 1:
			var a := pl2[k]
			var b := pl2[k + 1]
			if a.is_equal_approx(b) or (not (r2["tunnels"] as Array).is_empty() and _in_tunnel(a, b, r2["tunnels"], cfg.a2_tunnel_tol_m)):
				continue
			var d := (b - a).normalized()
			var n := Vector2(-d.y, d.x)
			acc["wall_light"].quad(ctx.at(a + n * uh, lift2 - 0.15), ctx.at(b + n * uh, lift2 - 0.15), ctx.at(b - n * uh, lift2 - 0.15), ctx.at(a - n * uh, lift2 - 0.15), ug * 0.6)
	for s: Dictionary in ctx.a2.stations:
		var box: Vector3 = cfg.a2_station_box.get(s["kind"], cfg.a2_station_box[&"rail"])
		var line: StringName = cfg.a2_station_line.get(s["kind"], &"commuter")
		var sl := _lift_of(cfg.a2_rail_lift, line, 0)
		_box(ctx, acc["stations"], s["position"], Vector2.RIGHT, box, sl, cfg.a2_rail_color)
		# A lit platform: an emissive slab on top of the station box.
		var pc: Color = cfg.a2_station_light * 2.2
		pc.a = 1.0
		var pm: Vector2 = s["position"]
		var ph := ctx.metres(box.x * 0.5)
		var pw := ctx.metres(box.y * 0.5)
		var py := sl + box.z + 0.1
		acc["wall_light"].quad(ctx.at(pm + Vector2(-ph, -pw), py), ctx.at(pm + Vector2(ph, -pw), py), ctx.at(pm + Vector2(ph, pw), py), ctx.at(pm + Vector2(-ph, pw), py), pc)


static func _walls(ctx: _Ctx, acc: Dictionary) -> void:
	var cfg := ctx.cfg
	var ids: Array = ctx.a2.walls.keys()
	IdSort.sort_ids(ids)
	for id: StringName in ids:
		var w: Dictionary = ctx.a2.walls[id]
		var pl: PackedVector2Array = w["wall"]
		var gate_pts: PackedVector2Array = w["gates"]
		for k in pl.size():
			var a := pl[k]
			var b := pl[(k + 1) % pl.size()]
			var mid := (a + b) * 0.5
			var open := false
			for g in gate_pts:
				if g.distance_to(mid) <= cfg.a2_gate_gap_m:
					open = true
					break
			if open:
				ctx.gates += 1
				continue
			continue  # round 35: the wall is not drawn as a wall any more (see the highway pass below)
	# Round 35 (designer): a wall route is a highway now (the Solace HQ ring is removed entirely): an elevated truck-class deck with pylons, a colour rail along both edges, two-way head / tail streaks.
	if cfg.a2_walls_draw:
		for id3: StringName in ids:
			if id3 == &"solace":
				continue
			var pw: PackedVector2Array = ctx.a2.walls[id3]["wall"]
			if pw.size() < 2:
				continue
			var half3 := maxf(float(cfg.a2_road_width.get(&"truck", 4.6)) * 0.5, cfg.a2_road_min_half_bu)
			var lift3 := cfg.a2_wall_hwy_lift
			var col3: Color = cfg.a2_deck_color.get(&"truck", cfg.street)
			_deck(ctx, acc["roads"], acc["road_glow"], acc["pillars"], pw, half3, lift3, col3, Color.BLACK, 0.0, [] as Array[PackedVector2Array])
			if cfg.traffic_on:
				var lf3 := PackedFloat32Array()
				lf3.resize(pw.size())
				lf3.fill(lift3)
				_traffic(ctx, acc, pw, lf3, half3, String(id3).hash() + 17, [], &"truck", false)
	for c: Dictionary in ctx.a2.checkpoints:
		var col := cfg.plaza.lerp(Palette.corp_color(c["district"]), cfg.territory_tint)
		_box(ctx, acc["checkpoints"], c["position"], Vector2.RIGHT, cfg.a2_checkpoint_box, 0.0, col)
		if cfg.a2_walls_draw:
			_gate_light(ctx, acc["wall_light"], c["position"])
	if cfg.a2_walls_draw:
		for id2: StringName in ids:
			for g: Vector2 in ctx.a2.walls[id2]["gates"]:
				_gate_light(ctx, acc["wall_light"], g)


## A bright gate light: a small emissive square on a post at the gate or checkpoint point `m` (metres).
## The drawn wall segments in world space (x, z of both ends), for the placement audit and the view's setback: {"a": Vector2, "b": Vector2} per segment that is not inside a gate gap.
static func wall_segments(cfg: CityConfig, plan: CityPlan) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if plan.a2 == null or plan.terrain == null:
		return out
	var ctx := _Ctx.new(cfg, plan)
	var ids: Array = ctx.a2.walls.keys()
	IdSort.sort_ids(ids)
	for id: StringName in ids:
		if id == &"solace":
			continue  # round 35: the Solace HQ ring is removed (nothing drawn, nothing to clear)
		var w: Dictionary = ctx.a2.walls[id]
		var pl: PackedVector2Array = w["wall"]
		for k in pl.size():
			var a := pl[k]
			var b := pl[(k + 1) % pl.size()]
			var mid := (a + b) * 0.5
			var open := false
			for g in w["gates"]:
				if (g as Vector2).distance_to(mid) <= cfg.a2_gate_gap_m:
					open = true
					break
			if open:
				continue
			var wa := ctx.ground(a)
			var wb := ctx.ground(b)
			out.append({"a": Vector2(wa.x, wa.z), "b": Vector2(wb.x, wb.z)})
	return out


## The indices of `prisms` whose footprint the wall route crosses (within the wall's half thickness plus `margin` BU): the buildings the view leaves out so the wall never clips one. Sorted ascending.
## PERF1: the grid cell (BU) wall_clash bins its segments by.
const CLASH_CELL_BU := 16.0


static func wall_clash(cfg: CityConfig, segments: Array[Dictionary], prisms: Array[Dictionary], margin: float = 0.4, half_override: float = -1.0) -> PackedInt32Array:
	var out := PackedInt32Array()
	if segments.is_empty():
		return out
	var half := (cfg.a2_wall_half_bu if half_override < 0.0 else half_override) + margin
	# PERF1: the segments binned by the grid cells their box (grown by `half`) touches; a building tests only its cells' segments
	# (any hit counts, so the answer is the one every segment gave)
	var bins := {}
	for si in segments.size():
		var sa: Vector2 = segments[si]["a"]
		var sb: Vector2 = segments[si]["b"]
		var c0 := Vector2i(((sa.min(sb) - Vector2(half, half)) / CLASH_CELL_BU).floor())
		var c1 := Vector2i(((sa.max(sb) + Vector2(half, half)) / CLASH_CELL_BU).floor())
		for cy in range(c0.y, c1.y + 1):
			for cx in range(c0.x, c1.x + 1):
				var ck := Vector2i(cx, cy)
				if not bins.has(ck):
					bins[ck] = []
				(bins[ck] as Array).append(si)
	for n in prisms.size():
		var poly: PackedVector2Array = prisms[n]["poly"]
		var lo := Vector2(INF, INF)
		var hi := -lo
		for p in poly:
			lo = lo.min(p)
			hi = hi.max(p)
		var hit := false
		var seen := {}
		var b0 := Vector2i((lo / CLASH_CELL_BU).floor())
		var b1 := Vector2i((hi / CLASH_CELL_BU).floor())
		var cand := PackedInt32Array()
		for cy in range(b0.y, b1.y + 1):
			for cx in range(b0.x, b1.x + 1):
				for si: int in bins.get(Vector2i(cx, cy), []):
					if not seen.has(si):
						seen[si] = true
						cand.append(si)
		for si: int in cand:
			var sg: Dictionary = segments[si]
			var a: Vector2 = sg["a"]
			var b: Vector2 = sg["b"]
			if maxf(a.x, b.x) < lo.x - half or minf(a.x, b.x) > hi.x + half or maxf(a.y, b.y) < lo.y - half or minf(a.y, b.y) > hi.y + half:
				continue
			# COV2: the footprint polygon itself, not its box grown by `half` (a thin rotated building beside the wall clashed by its box
			# while its footprint stood clear; the parcels are clipped by the polygon distance, CityParcels.seg_poly_dist)
			if CityParcels.seg_poly_dist(a, b, poly) < half:
				hit = true
				break
		if hit:
			out.append(n)
	return out


## The drawn rail segments (world x, z of both ends; tunnels skipped) plus a zero-length segment at every station, for the pierce audit and the view's setback.
static func rail_segments(cfg: CityConfig, plan: CityPlan) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if plan.a2 == null or plan.terrain == null:
		return out
	var ctx := _Ctx.new(cfg, plan)
	for r: Dictionary in ctx.a2.rails:
		var pl: PackedVector2Array = r["polyline"]
		for k in pl.size() - 1:
			if pl[k].is_equal_approx(pl[k + 1]) or (not (r["tunnels"] as Array).is_empty() and _in_tunnel(pl[k], pl[k + 1], r["tunnels"], cfg.a2_tunnel_tol_m)):
				continue
			var wa := ctx.ground(pl[k])
			var wb := ctx.ground(pl[k + 1])
			out.append({"a": Vector2(wa.x, wa.z), "b": Vector2(wb.x, wb.z)})
	for st: Dictionary in ctx.a2.stations:
		var w := ctx.ground(st["position"])
		out.append({"a": Vector2(w.x, w.z), "b": Vector2(w.x, w.z)})
	return out


static func _gate_light(ctx: _Ctx, acc: _Acc, m: Vector2) -> void:
	var cfg := ctx.cfg
	var h := ctx.metres(cfg.a2_gate_light_bu * 0.5)
	var y := cfg.a2_wall_h_bu + 5.0
	var c: Color = cfg.a2_gate_light * 3.0
	c.a = 1.0
	acc.quad(ctx.at(m + Vector2(-h, -h), y), ctx.at(m + Vector2(h, -h), y), ctx.at(m + Vector2(h, h), y), ctx.at(m + Vector2(-h, h), y), c)
	_box(ctx, acc, m, Vector2.RIGHT, Vector3(0.3, 0.3, y), 0.0, c * 0.3)


static func _port(ctx: _Ctx, acc: Dictionary) -> void:
	var cfg := ctx.cfg
	if not ctx.a2.port.is_empty():
		_fill(ctx, acc["port"], ctx.a2.port["terminal"], cfg.a2_port_lift_bu, cfg.plaza)
		for p: Dictionary in ctx.a2.port["piers"]:
			var br := deg_to_rad(float(p["bearing_deg"]))
			var d := Vector2(sin(br), cos(br))  # compass bearing: clockwise from north
			var base: Vector2 = p["base"]
			var mid := base + d * float(p["length"]) * 0.5
			_box(ctx, acc["piers"], mid, d, Vector3(ctx.bu(float(p["length"])), ctx.bu(float(p["width"])), cfg.a2_pier_lift_bu), 0.0, cfg.plaza)
	if not ctx.a2.drowned.is_empty():
		_fill(ctx, acc["drowned"], ctx.a2.drowned, cfg.a2_drowned_lift_bu, Color.BLACK)


static func _undercity(ctx: _Ctx, acc: Dictionary) -> void:
	for e: Vector2 in ctx.a2.undercity_entrances:
		_box(ctx, acc["entrances"], e, Vector2.RIGHT, ctx.cfg.a2_entrance_box, 0.0, ctx.cfg.a2_rail_color)
	ctx.hidden += ctx.a2.undercity_tunnels.size()


## Polygon `poly` (metres) filled `lift` BU over the ground (triangulated).
static func _fill(ctx: _Ctx, acc: _Acc, poly: PackedVector2Array, lift: float, col: Color) -> void:
	var tri := Geometry2D.triangulate_polygon(poly)
	for k in range(0, tri.size(), 3):
		acc.tri(ctx.at(poly[tri[k]], lift), ctx.at(poly[tri[k + 1]], lift), ctx.at(poly[tri[k + 2]], lift), col)
