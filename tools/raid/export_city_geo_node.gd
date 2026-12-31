extends "res://tools/b_capture/critic_world_capture.gd"
## RV5 bridge (game -> plate, A-211 "apples to apples"): drives the real game headless (CityView3D.headless_build) to the
## parity capture's state (the rs1b compact raid on seed 2: stop 1/3, TARGET C2, SOLACE raid 1), planning on the v5
## board, and writes the game's own city and raid state as JSON for a Blender rebuild: every building (footprint, base,
## height, family, territory, the prism's look fields), the street raster and the PG3 street graph (centrelines, widths,
## junctions), the route stops, legal cells (and the MINE subset), lanes, core, Ursa's post, the legs, and the planning
## camera. Run by tools/raid/export_city_geo.gd (headless).

var out_json: String = "D:/rc_tmp/critic/alts/raid_a207/game_city/seed_story8.json"


## `--out=<json>` (or `--json=<json>`): the capture base takes --out as its folder and makes it; the empty folder it made at
## the JSON's path is removed again.
func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--json="):
			out_json = a.trim_prefix("--json=")
		elif a.begins_with("--out="):
			out_json = a.trim_prefix("--out=")
	var existed: bool = DirAccess.dir_exists_absolute(out_json)
	super._ready()
	if not existed and DirAccess.dir_exists_absolute(out_json):
		DirAccess.remove_absolute(out_json)


func _run() -> void:
	await _frames(3)
	var g: BCampaignSession = _rs1b_session(2)
	game.gs = g
	await _rs1b_show()
	_press("Primary")
	await _rs1b_show()
	var v: BRaidView = _raid_view()
	if v == null or v._city == null or v._city.model == null:
		printerr("EXPORTGEO no raid city (view %s)" % str(v))
		get_tree().quit(1)
		return
	await _frames(10)
	var data: Dictionary = export_view(v)
	DirAccess.make_dir_recursive_absolute(out_json.get_base_dir())
	var f := FileAccess.open(out_json, FileAccess.WRITE)
	f.store_string(JSON.stringify(data))
	f.close()
	print("EXPORTGEO wrote %s: %d buildings, %d street lots, %d graph edges, %d cells" % [out_json, (data["buildings"] as Array).size(),
		(data["street_lots"] as Array).size(), (data["street_graph"]["edges"] as Array).size(), (data["raid"]["legal_cells"] as Array).size()])
	get_tree().quit(0)


static func _v2m(p: Vector2, m: float) -> Array:
	return [snappedf(p.x * m, 0.001), snappedf(p.y * m, 0.001)]


static func _v3m(p: Vector3, m: float) -> Array:
	return [snappedf(p.x * m, 0.001), snappedf(p.y * m, 0.001), snappedf(p.z * m, 0.001)]


## Plain JSON for a prism field (scalars as they are, vectors as lists, anything else as text).
static func _plain(x: Variant) -> Variant:
	match typeof(x):
		TYPE_INT, TYPE_FLOAT, TYPE_BOOL, TYPE_STRING:
			return x
		TYPE_STRING_NAME:
			return String(x)
		TYPE_VECTOR2, TYPE_VECTOR2I:
			return [x.x, x.y]
		TYPE_RECT2I, TYPE_RECT2:
			return [x.position.x, x.position.y, x.size.x, x.size.y]
		TYPE_COLOR:
			return [x.r, x.g, x.b, x.a]
	return str(x)


func export_view(v: BRaidView) -> Dictionary:
	var cfg: CityConfig = CityView3D.CONFIG
	var m: float = cfg.fr_m_per_bu
	var model: CityModel = v._city.model
	var hl: RaidHoloLook = RaidHoloLook.shared()
	# buildings (one per prism; `key` groups a building's massing parts), with their family mesh
	var all := PackedInt32Array()
	for n in model.prisms.size():
		all.append(n)
	var fam_of: Dictionary = {}
	var fams: Dictionary = CityMeshKit.families_of(cfg, model.prisms, all, model.city_seed)
	for fk in fams:
		for n2: int in fams[fk]:
			fam_of[n2] = int(fk)
	var bl: Array = []
	for n3 in model.prisms.size():
		var pr: Dictionary = model.prisms[n3]
		var poly: Array = []
		for q: Vector2 in pr["poly"]:
			poly.append(_v2m(q, m))
		var look: Dictionary = {}
		for k in pr.keys():
			if not ["poly", "y0", "h", "key", "terr", "ink", "centre", "cell", "chunk"].has(String(k)):
				look[String(k)] = _plain(pr[k])
		bl.append({"id": n3, "key": int(pr.get("key", -1)), "footprint_m": poly, "base_m": snappedf(float(pr["y0"]) * m, 0.001),
			"height_m": snappedf(float(pr["h"]) * m, 0.001), "family": int(fam_of.get(n3, -1)), "territory": String(pr.get("terr", "")),
			"ink": _plain(pr.get("ink", Color.BLACK)), "lot_cell": _plain(pr.get("cell", Rect2i())), "fields": look})
	# the street raster (one lot each) and the PG3 graph
	var sl: Array = []
	for st: Dictionary in model.streets:
		var lot: Vector2i = st["lot"]
		var c: Vector3 = CityIsoCamera.lot_to_world(cfg, Vector2(lot) + Vector2(0.5, 0.5))
		sl.append({"lot": [lot.x, lot.y], "centre_m": [snappedf(c.x * m, 0.001), snappedf(c.z * m, 0.001)], "along_i": _plain(st.get("along_i", 0)),
			"along_j": _plain(st.get("along_j", 0)), "traffic": _plain(st.get("traffic", 0.0))})
	var graph: Dictionary = {"nodes_m": [], "edges": [], "junctions_m": []}
	# the PG3 street graph when the city stack is in this build (read by name: a build without the stack has no
	# StreetGraph / CityStreets / CityScaleConfigData; then the graph is empty and the notes say so)
	var sg: Variant = null
	var sg_streets: Variant = null
	var pg: Variant = (load("res://scripts/city3d/city_a2_builder.gd") as GDScript).get("_pg_streets")
	if pg is Dictionary:
		for cs: Variant in (pg as Dictionary).values():
			if cs != null and cs.get("graph") != null:
				sg = cs.get("graph")
				sg_streets = cs
	var plan_m: float = 1.0
	if ResourceLoader.exists("res://scripts/data/city_scale_config_data.gd"):
		var scale_cfg: Resource = load(String((load("res://scripts/data/city_scale_config_data.gd") as GDScript).get("CONFIG_PATH")))
		if scale_cfg != null:
			plan_m = float(scale_cfg.get("plan_m_per_lot"))
	# PG5: the graph is in its own metres per cell (CityStreets.mpc); before PG5 it is plan metres (plan_m_per_lot)
	var graph_m: float = graph_m_per_lot(sg_streets, plan_m)
	if sg != null:
		var deg: PackedInt32Array = PackedInt32Array()
		deg.resize(sg.nodes.size())
		for e in sg.edge_count():
			deg[sg.edge_a[e]] += 1
			deg[sg.edge_b[e]] += 1
		for i in sg.nodes.size():
			# graph metres to lots (graph_m_per_lot), then to the game's world through its lots
			var wl: Vector3 = CityIsoCamera.lot_to_world(cfg, sg.nodes[i] / graph_m)
			var p: Array = [snappedf(wl.x * m, 0.001), snappedf(wl.z * m, 0.001)]
			graph["nodes_m"].append(p)
			if deg[i] >= 3:
				graph["junctions_m"].append({"node": i, "at_m": p, "degree": deg[i]})
		for e2 in sg.edge_count():
			graph["edges"].append({"a": sg.edge_a[e2], "b": sg.edge_b[e2], "class": String(sg.class_of(e2)), "row_m": sg.row_m[e2],
				"carriage_m": sg.carriage_m[e2], "sidewalk_m": sg.sidewalk_m[e2], "median": sg.median[e2], "elevated": sg.elevated[e2],
				"one_way": sg.one_way[e2],
				# the deck's lift (m) for an elevated edge: CityConfig.a2_road_lift by class (a motorway's first value: the
				# A2 roads alternate two lifts road by road, and the graph edge does not say which road it is)
				"deck_lift_m": snappedf(CityA2Features._lift_of(cfg.a2_road_lift, sg.class_of(e2), 0) * m, 0.001) if sg.elevated[e2] else 0.0})
	# the raid state
	var b: BRaidBoard = v.board
	var rg: RaidGrid = b.rs.grid
	var at: Vector2 = v.target_lot()
	var cl_bu: float = BRaidStage.cell_lots(cfg, rg) * cfg.lot_bu
	var mine: String = ""
	for pc in b.model.pieces():
		if String(pc["key"]).to_upper() == "MINE":
			mine = String(pc["id"])
	var mine_legal: Dictionary = {}
	if mine != "":
		for c2 in b.model.slots(mine):
			mine_legal[int(c2)] = true
	var cells: Array = []
	var legal: Array = RaidHoloDraw.legal_cells(b).keys()
	IdSort.sort_ids(legal)
	for ci in legal:
		var cell: RaidGrid.Cell = rg.cells[int(ci)]
		var w: Vector3 = v._city.ground_world(BRaidStage.cell_lot(cfg, rg, cell.x, cell.y, at))
		cells.append({"id": int(ci), "centre_m": _v3m(w, m), "size_m": snappedf(cl_bu * m, 0.001), "mine_legal": mine_legal.has(int(ci)),
			"state": b.cell_state(int(ci))})
	var lanes: Array = []
	var lk: RaidNoirStageLook = RaidNoirStageLook.shared()
	for p2 in rg.paths:
		var lw: PackedVector3Array = v._lane_world(cfg, rg, at, lk, p2)
		if lw.size() < 2:
			continue
		var pts: Array = []
		for q2 in lw:
			pts.append(_v3m(q2, m))
		var dir: Vector3 = (lw[0] - lw[1]).normalized()
		lanes.append({"letter": char(65 + p2.id), "path_m": pts, "mouth_m": _v3m(lw[0] - dir * cl_bu * lk.lane_out_cells, m)})
	# the lane counts as the view reads them (RaidStopMarksLayer lanes: units per lane letter)
	var counts: Dictionary = {}
	var sml: RaidStopMarksLayer = v.look_skin().stop_layer
	if sml != null:
		for ln in sml.lanes:
			var nu: int = 0
			for un in ln.get("units", []):
				nu += int(un.get("n", 0))
			counts[String(ln["letter"])] = nu
	var stops: Array = []
	for s: Dictionary in v.rv5_stops():
		stops.append({"id": s["id"], "role": s["role"], "junction_m": _v3m(s["at"], m)})
	var legs: Array = []
	for lg: Dictionary in v.get("_holo_rt").get("legs", []):
		var lp: Array = []
		for l2: Vector2 in lg["lots"]:
			lp.append(_v3m(CityIsoCamera.lot_to_world(cfg, l2), m))
		legs.append({"kind": String(lg.get("kind", "")), "path_m": lp})
	var core: Variant = null
	if rg.hq >= 0:
		var hc: RaidGrid.Cell = rg.cells[rg.hq]
		core = _v3m(v._city.ground_world(BRaidStage.cell_lot(cfg, rg, hc.x, hc.y, at)), m)
	var posts: Array = []
	for po in b.model.posts():
		var pcl: int = int(po["cell"])
		if pcl >= 0:
			var pc2: RaidGrid.Cell = rg.cells[pcl]
			posts.append({"callsign": String(po.get("cs", "")), "cell": pcl,
				"at_m": _v3m(v._city.ground_world(BRaidStage.cell_lot(cfg, rg, pc2.x, pc2.y, at)), m)})
	var kept: Array = []
	var sl2: Array[Dictionary] = []
	for s2: Dictionary in v.rv5_stops():
		var a2: Vector3 = s2["at"]
		sl2.append({"at": Vector2(a2.x, a2.z), "color": s2["color"]})
	for gr: Dictionary in RaidHoloKeep.groups(model.prisms, sl2, v.rv5_cells_world(), hl.target, cfg.lot_bu, hl):
		kept.append({"color": _plain(gr["color"]), "ids": Array(gr["prisms"] as PackedInt32Array)})
	var cam: CityIsoCamera = v.get("_seated")
	var t: Transform3D = cam.transform()
	return {
		"notes": {
			"units": "metres (game BU x CityConfig.fr_m_per_bu = %s m per BU); one city lot = %s BU = %s m" % [m, cfg.lot_bu, cfg.lot_bu * m],
			"axes": "Godot: Y up; the ground is X/Z; footprints are [x, z] in metres; heights along +Y. Blender (Z up): blender = (x, -z, y).",
			"camera": "CityIsoCamera: orthographic, `ortho_m` = the picture's width; yaw about +Y and pitch down from the horizon; `transform` is the camera's world transform (basis columns x, y, z; origin) in metres, looking down -Z of its basis. `ortho_window_m` = the width across a 1920 px window (RaidHoloLook frame_lots x lot).",
			"source": "the game's procgen city (pg4-parcels stack) for seed %d, the rs1b compact raid (story8 seed-2 state), planning stop 1, the v5 board (RaidHoloLook)" % model.city_seed,
			"street_graph": "PG3 graph nodes converted from graph metres (lot x %s) to world metres; junctions = nodes of degree >= 3" % graph_m,
		},
		"city_seed": model.city_seed,
		"buildings": bl,
		"street_lots": sl,
		"street_graph": graph,
		"raid": {"zone_r_m": snappedf(v.zone_r_bu(cfg, rg, at) * m, 0.001), "stops": stops, "legs": legs, "legal_cells": cells, "mine_piece": mine, "lanes": lanes, "lane_counts": _plain(counts),
			"core_m": core, "posts": posts, "outlined_buildings": kept, "active_stop": "C2"},
		"camera": {"pitch_deg": cam.pitch_deg, "yaw_deg": cam.yaw_deg, "ortho_m": cam.ortho * m, "viewport_px": [cam.viewport.x, cam.viewport.y],
			"target_m": _v3m(cam.target, m), "transform": {"x": _v3m(t.basis.x, 1.0), "y": _v3m(t.basis.y, 1.0), "z": _v3m(t.basis.z, 1.0),
			"origin_m": _v3m(t.origin, m)}, "ortho_window_m": hl.frame_lots * cfg.lot_bu * m},
		"holo_look": {"frame_lots": hl.frame_lots, "fall_lots": hl.fall_lots, "fall_floor": hl.fall_floor, "keep_stop_lots": hl.keep_stop_lots},
	}


## Metres of the street graph per city lot: the graph's own `mpc` (CityStreets, PG5: metres per cell) when `streets`
## carries one above 0, else `plan_m` (CityScaleConfigData.plan_m_per_lot, the PG3 graph's plan metres per lot).
static func graph_m_per_lot(streets: Variant, plan_m: float) -> float:
	if streets is Object and (streets as Object) != null:
		var mpc: Variant = (streets as Object).get("mpc")
		if (mpc is float or mpc is int) and float(mpc) > 0.0:
			return float(mpc)
	return plan_m
