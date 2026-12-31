extends Node
## Art fixture (designer: "our netrun should look like the golden plate", golden_plates/hq_rebel_cell_decision.png): ONE real
## straight street of a seeded city, framed from the plate's pose, the foreground flattened, lit cutaway rooms in the real
## frontage buildings, by the same code the game's netrun screen uses (BStreetStage.run_pose / plate_room / near_keys,
## CityNetrunPlate's dress, CityStreetRooms). By default the street is build's (RC3): a seeded campaign launches a netrun on
## site `--site` (default: the first site, in the campaign's order, whose street has a run) the way enter_site does (no
## reach rule) and everything comes from `gs.street_run()` and `gs.room_lot` (rooms at their storey / tier / x_along_bu,
## rings as the screen draws them before the first step). `--from=x,y,sx,sy` (capture override only): the run of `--run`
## lots from lot (x, y), its frontage toward (sx, sy) (BStreetRun.describe on that run), with the fixture's hand-listed room
## pattern and placeholder underground slots; its rooftop fallback (`--roof_fallback`, on) is fixture-only and prints
## ROOF_FALLBACK whenever it fires (never on the game path: build guarantees storey < floors).
##   python tools/run_windowed.py --log <log> --timeout 900 -- --resolution 1920x1080 \
##       res://tools/b_capture/netrun_plate_fixture.tscn -- --out=<dir> [--seed=7] [--site=ID] [--from=x,y,sx,sy] [--run=14]
##       [--pitch=<deg added to the plate pitch, within +-3>] [--expo=<exposure>] [--roof_fallback=0]
## Saves plate_view.png (the plate pose) and overview.png (a debug look from above); prints FIXTURE lines (the run, the rooms,
## build's curb grade against the view's ground, the near-side flatten against the camera-side foreground).

const Driver := preload("res://tests/helpers/b_flow_driver.gd")
const CITY_WAIT_CAP := 4000
## The flow driver's moves at most to reach the city map (the sites are rolled there).
const MAP_MOVES := 400
const SETTLE := 90
const VIEW := Vector2i(1920, 1080)
## --from: the fixture's rooms along the frontage (share of the run's length), the floor and the node type (its kit).
const ROOMS: Array[Dictionary] = [
	{"at": 0.08, "floor": 3, "type": "fight"},
	{"at": 0.28, "floor": 0, "type": "event"},
	{"at": 0.45, "floor": 6, "type": "elite"},
	{"at": 0.62, "floor": 1, "type": "shop"},
	{"at": 0.78, "floor": 4, "type": "rack"},
	{"at": 0.95, "floor": 7, "type": "fight"},
]
## --from: rooms walked / you / next / ahead, by index into ROOMS (the plate's route: lime behind, amber next, white ahead).
const RING_OF: Array[int] = [0, 0, 1, 2, 3, 3]
## --from: placeholder underground slots (share of the section's length, tier) and their under_kind (zr_net_under_kits).
const UG_KINDS: Array[String] = ["subway", "basement", "utility", "plaza", "basement"]
const UG_SLOTS: Array[Vector2] = [Vector2(0.36, 0), Vector2(0.47, 0), Vector2(0.58, 0), Vector2(0.44, 1), Vector2(0.52, 1)]
## The screen's ring colours (BStreetView.RING_COL): you, walked, next, ahead, cut.
const RING_COL: Array[Color] = [Palette.CELL_ACID, Palette.CELL_ACID, Palette.CRT_AMBER, Palette.TEXT_HI, Palette.TEXT_LO]

var _out := "user://netrun_plate_fixture"
var _seed := 7
var _site := ""
var _from := ""
var _run_len := 14
var _look := 1.0
var _expo := 0.0
var _dpitch := 0.0
var _roof_fallback := true
var city: CityView3D = null
var gs: BCampaignSession = null


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.trim_prefix("--out=")
		elif a.begins_with("--seed="):
			_seed = int(a.trim_prefix("--seed="))
		elif a.begins_with("--site="):
			_site = a.trim_prefix("--site=")
		elif a.begins_with("--from="):
			_from = a.trim_prefix("--from=")
		elif a.begins_with("--expo="):
			_expo = float(a.trim_prefix("--expo="))
		elif a.begins_with("--look="):
			_look = float(a.trim_prefix("--look="))
		elif a.begins_with("--run="):
			_run_len = int(a.trim_prefix("--run="))
		elif a.begins_with("--pitch="):
			_dpitch = clampf(float(a.trim_prefix("--pitch=")), -3.0, 3.0)
		elif a.begins_with("--roof_fallback="):
			_roof_fallback = a.trim_prefix("--roof_fallback=") != "0"
	DirAccess.make_dir_recursive_absolute(_out)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


## The city view's own picture at its full size VIEW (the run_windowed window is smaller and shows a crop of it).
func _shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	city.get_texture().get_image().save_png(_out.path_join(file))
	print("FIXTURE shot ", file)


## Launches the first crew member's netrun on site `id` the way BCampaignSession.enter_site does (district record, then
## start_street), skipping the reach rule (capture only); the street's run ({} when it has none).
func _launch(id: String) -> Dictionary:
	var s: Dictionary = gs.c.site(id)
	if s.is_empty() or gs.c.crew.is_empty():
		return {}
	s["tries"] = int(s["tries"]) + 1
	gs.c.district = {"site": s["id"], "st": 1, "name": s["name"], "seed": s["seed"], "streetNo": int(s["tries"]) - 1,
		"boss": String(s["id"]) == BCampaignState.HQ, "reclaim": false}
	gs.c.offer = null
	gs.start_street(gs.c.crew[0])
	return gs.street_run()


func _run() -> void:
	gs = BCampaignSession.new_campaign(_seed, null, null, BCitySource.maker())
	for i in MAP_MOVES:
		if gs.c.screen == BCampaignState.SCREEN_MAP and not gs.c.sites.is_empty():
			break
		var mv: String = Driver.next_move(gs)
		if mv == "" or not bool(gs.move(mv)["ok"]):
			break
	var city_seed: int = gs.c.city_seed
	city = CityView3D.new()
	city.city_seed = city_seed
	city.art_look = _look <= 0.0  # the street netrun look (as the B street view): not the city map's art districts
	city.size = VIEW
	add_child(city)
	var tex := TextureRect.new()
	tex.set_anchors_preset(Control.PRESET_FULL_RECT)
	tex.size = get_viewport().get_visible_rect().size
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.stretch_mode = TextureRect.STRETCH_SCALE
	tex.texture = city.get_texture()
	CityZoomToRun.dress(city, tex)
	add_child(tex)
	for i in CITY_WAIT_CAP:
		if city.model != null and city.built():
			break
		await get_tree().process_frame
	var cfg: CityConfig = city.cfg
	var m: CityModel = city.model
	var ground: Callable = m.ground_at
	var bm: BCityMap = gs.city if gs.city != null else BCitySource.map_for(gs.c, city_seed, BCampaignSession.TIERS)
	var run: Dictionary = {}
	if _from == "":
		var ids: Array[String] = []
		if _site != "":
			ids.append(_site)
		else:
			for s: Dictionary in gs.c.sites:
				ids.append(String(s["id"]))
		for id in ids:
			run = _launch(id)
			if not run.is_empty():
				print("FIXTURE site=%s street=%s layers=%d" % [id, gs.c.street.name, gs.c.street.layers.size()])
				break
	else:
		run = _from_run(bm)
	if run.is_empty():
		print("FIXTURE no run")
		get_tree().quit(1)
		return
	var rp: Dictionary = BStreetStage.run_pose(cfg, run, Vector2(VIEW), ground)
	var cam: CityIsoCamera = rp["cam"]
	if _dpitch != 0.0:
		cam.pitch_deg += _dpitch
		rp["section"] = BStreetStage.section_of(cfg, cam, rp["mid"], rp["head"], rp["look"], ground, float(rp["grade"]))
	print("FIXTURE seed=%d city_seed=%d run_id=%s center=%s cells=%d eye=%s target=%s yaw=%.1f pitch=%.1f fov=%.2f" % [_seed, city_seed,
		String(run["run_id"]), str(run["center_lot"]), (run["cells"] as Array).size(), str(cam.eye()), str(cam.target), cam.yaw_deg,
		cam.pitch_deg, cam.fov_deg])
	_check_contract(cfg, m, run, rp)
	var built: Dictionary = _rooms_from_run(cfg, m, run, rp, ground) if _from == "" else _rooms_from_pattern(cfg, m, bm, run, rp, ground)
	var list: Array[Dictionary] = built["list"]
	# flatten the camera-side foreground and build's near side; the frontage stays
	var flat: Dictionary = BStreetStage.foreground_keys(cfg, rp, m.prisms, cfg.zr_net_flat_margin_lots, true)
	flat.merge(BStreetStage.near_keys(m.prisms, (run.get("near_side", {}) as Dictionary).get("cells", [])))
	if city.zoom_street != null:
		var hosts: Dictionary = built["host"]
		hosts.merge(CityNetrunPlate.frontage_hosts(cfg, m, bm, run))
		city.zoom_street.set_hosts(hosts)
		var mid: Vector2 = rp["mid"]
		var lk: Vector2 = rp["look"]
		var fw: Vector3 = CityIsoCamera.lot_to_world(cfg, mid + lk * 0.5)
		var lw: Vector3 = CityIsoCamera.lot_to_world(cfg, mid + lk * 1.5) - fw
		var ln := Vector2(lw.x, lw.z).normalized()
		city.zoom_street.set_flatten(flat, Vector4(fw.x, fw.z, ln.x, ln.y), cfg.lot_bu)
	if city.features != null:
		city.features.visible = false
	var rooms3d := CityStreetRooms.new()
	rooms3d.name = "StreetRooms"
	city.add_child(rooms3d)
	rooms3d.setup(city)
	rooms3d.show_street(list, built["links"])
	var plate := CityNetrunPlate.new(city, rooms3d)
	plate.name = "NetrunPlate"
	city.add_child(plate)
	plate.show(bm, run, rp, built["slots"], built["boxes"], _look > 0.0)
	plate.hide_hqs(flat)
	if _expo > 0.0:
		city.set_aaa_exposure(_expo)
	print("FIXTURE rooms=%d links=%d slots=%d flattened=%d shops=%d roofs=%d block=%d" % [list.size(), (built["links"] as Array).size(),
		(built["slots"] as Array).size(), flat.size(), plate.shop_count, plate.roof_count, plate.block_lots])
	city.set_iso(cam)
	await _frames(SETTLE)
	await _shot("plate_view.png")
	var e: Vector3 = cam.eye()
	var cl: Vector2 = Vector2(run["center_lot"])
	city.set_iso(CityIsoCamera.make(cfg, CityIsoCamera.lot_to_world(cfg, cl, ground.call(cl)), 160.0, Vector2(VIEW)))
	await _frames(SETTLE)
	await _shot("overview.png")
	print("FIXTURE done eye=%s" % str(e))
	get_tree().quit(0)


## --from: the run of _run_len lots from lot (x, y) with its frontage toward (sx, sy), as build describes a run.
func _from_run(bm: BCityMap) -> Dictionary:
	var p: PackedStringArray = _from.split(",")
	if p.size() != 4:
		return {}
	var l0 := Vector2i(int(p[0]), int(p[1]))
	var sd := Vector2i(int(p[2]), int(p[3]))
	var dir := Vector2i(1, 0) if sd.x == 0 else Vector2i(0, 1)
	var side: int = 1 if Vector2i(-dir.y, dir.x) == sd else -1
	var cells: Array[Vector2i] = []
	for i in _run_len:
		cells.append(l0 + dir * i)
	return BStreetRun.describe(bm, {"cells": cells, "dir": dir, "side": side, "bld": 1}, -1)


## The game path: every node of the street placed by build (gs.room_lot) on the plate pose (BStreetStage.plate_room), in the
## screen's ring grammar before the first step (BStreetStage.ring), the run's links as walkways.
func _rooms_from_run(cfg: CityConfig, m: CityModel, run: Dictionary, rp: Dictionary, ground: Callable) -> Dictionary:
	var s: StreetState = gs.c.street
	var reach: Dictionary = BStreetStage.reach(s)
	var recs: Dictionary = {}
	var list: Array[Dictionary] = []
	var slots: Array[Dictionary] = []
	var boxes: Array[Dictionary] = []
	var host := {}
	for node in s.nodes():
		var rec: Dictionary = BStreetStage.plate_room(cfg, m, run, rp, gs.room_lot(node.id), ground)
		if rec.is_empty() or (rec.get("box", {}) as Dictionary).is_empty():
			continue
		recs[node.id] = rec
		var rg: int = BStreetStage.ring(s, node.id, reach)
		if rg == BStreetStage.Ring.CUT:
			continue
		var kind: String = BStreetRooms.kit_kind(node.type)
		var col: Color = CityStreetRooms.kit_color(kind, node.is_elite())
		if rg <= BStreetStage.Ring.WALKED:
			col = col.lerp(Palette.CELL_ACID, cfg.zr_room_ours_k)
		col = col.lerp(Palette.TEXT_HI, cfg.zr_room_white_k)
		var en: float = cfg.zr_room_energy_walked if rg == BStreetStage.Ring.WALKED else cfg.zr_room_energy_lit
		list.append({"id": node.id, "box": rec["box"], "kind": kind, "elite": node.is_elite(), "col": col, "energy": en * cfg.zr_room_net_gain,
			"ring": Color(0, 0, 0, 0), "frame_k": 0.0, "open": 0.0 if rg == BStreetStage.Ring.AHEAD else 1.0, "sign": "", "prop": cfg.zr_room_prop,
			"spill": cfg.zr_room_spill_gain, "light": cfg.zr_room_light_energy, "sign_col": Palette.CELL_ACID,
			"cut": (rec.get("slot", {}) as Dictionary).is_empty()})
		var slot: Dictionary = rec.get("slot", {})
		if not slot.is_empty():
			var sl: Dictionary = slot.duplicate()
			sl["kit"] = false
			slots.append(sl)
		else:
			boxes.append(rec["box"])
			for n in CityNetrunPlate.prisms_on(m, rec["cell"]):
				host[int(m.prisms[n]["key"])] = true
		print("FIXTURE   room %d type=%s place=%s storey=%s tier=%s under=%s x_along=%.1f ring=%d base=%.2f" % [node.id, node.type,
			String(rec.get("place", "")), str(rec.get("storey", "")), str(rec.get("tier", "")), String(rec.get("under_kind", "")),
			float(rec.get("x_along_bu", 0.0)), rg, float((rec["box"] as Dictionary)["base"])])
	var links: Array[Dictionary] = []
	for pair: Array in run.get("links", []):
		var a: int = int(pair[0])
		var b: int = int(pair[1])
		if not recs.has(a) or not recs.has(b):
			continue
		var rg: int = BStreetStage.ring(s, b, reach)
		links.append({"pts": BStreetRooms.walk_path(cfg, recs[a]["box"], recs[b]["box"]), "walk": true,
			"col": RING_COL[clampi(rg, 0, RING_COL.size() - 1)], "dash": cfg.zr_link_dash_bu if rg == BStreetStage.Ring.AHEAD else 0.0})
	return {"list": list, "links": links, "slots": slots, "boxes": boxes, "host": host}


## --from: the fixture's hand-listed pattern over the run's drawn frontage buildings (ROOMS, RING_OF; the rooftop fallback
## behind --roof_fallback), and the placeholder underground slots (UG_SLOTS, dressed through zr_net_under_kits).
func _rooms_from_pattern(cfg: CityConfig, m: CityModel, bm: BCityMap, run: Dictionary, rp: Dictionary, ground: Callable) -> Dictionary:
	var lots: Array = run["cells"]
	var dir: Vector2i = run["dir"]
	var sd: Vector2i = Vector2i(-dir.y, dir.x) * int(run["frontage_side"])
	var fronts: Array[Dictionary] = []
	var seen := {}
	for i in lots.size():
		var l: Vector2i = lots[i]
		var k: int = bm.cell_index_at(l + sd)
		if k < 0 or seen.has(k) or not bm.drawn_building(k):
			continue
		seen[k] = true
		fronts.append({"k": k, "cell": bm.cells[k], "lot": l + sd, "street": l, "along": i})
	var recs: Array[Dictionary] = []
	var host := {}
	for j in ROOMS.size():
		if fronts.is_empty():
			break
		var want: Dictionary = ROOMS[j]
		var fi: int = clampi(int(round(float(want["at"]) * float(fronts.size() - 1))), 0, fronts.size() - 1)
		var f: Dictionary = fronts[fi]
		var ps: Array[int] = CityNetrunPlate.prisms_on(m, f["cell"])
		if ps.is_empty():
			continue
		var base: float = INF
		var top: float = -INF
		for n in ps:
			base = minf(base, float(m.prisms[n]["y0"]))
			top = maxf(top, float(m.prisms[n]["y0"]) + float(m.prisms[n]["h"]))
			host[int(m.prisms[n]["key"])] = true
		var h: float = cfg.zr_room_floors * cfg.zr_floor_bu
		var y: float = base + float(int(want["floor"])) * cfg.zr_floor_bu
		var on_roof: bool = _roof_fallback and y + h > top - cfg.zr_room_sill_bu * 2.0
		if on_roof:
			y = top  # the plate's rooftop rooms: a lit box standing on the roof (fixture only)
			print("FIXTURE ROOF_FALLBACK room %d floor=%d over a %.1f-floor building (fixture pattern, not rules data)" % [j + 1,
				int(want["floor"]), (top - base) / cfg.zr_floor_bu])
		var foot := PackedVector2Array()
		for n in ps:
			var pr: Dictionary = m.prisms[n]
			var y1: float = float(pr["y0"]) + float(pr["h"])
			if (float(pr["y0"]) <= y + 0.01 and y1 >= y + h) or (on_roof and absf(y1 - top) < 0.01):
				foot = pr["poly"]
		var rec := {"lot": f["lot"], "cell": f["cell"], "street": f["street"], "along": int(f["along"]), "pos": Vector2(f["street"]),
			"underground": false, "depth_bu": 0.0}
		rec = BStreetRooms.with_box(cfg, rec, ground.call(Vector2(f["street"])), foot, y)
		rec["type"] = want["type"]
		rec["id"] = j + 1
		recs.append(rec)
	var list: Array[Dictionary] = []
	var boxes: Array[Dictionary] = []
	for j in recs.size():
		var rec: Dictionary = recs[j]
		var kind: String = BStreetRooms.kit_kind(String(rec["type"]))
		var elite: bool = String(rec["type"]) == StreetNodeState.T_ELITE
		var rg: int = RING_OF[mini(j, RING_OF.size() - 1)]
		var col: Color = CityStreetRooms.kit_color(kind, elite)
		if rg <= 1:
			col = col.lerp(Palette.CELL_ACID, cfg.zr_room_ours_k)
		col = col.lerp(Palette.TEXT_HI, cfg.zr_room_white_k)
		list.append({"id": int(rec["id"]), "box": rec["box"], "kind": kind, "elite": elite, "col": col,
			"energy": (cfg.zr_room_energy_walked if rg == 0 else cfg.zr_room_energy_lit) * cfg.zr_room_net_gain, "ring": Color(0, 0, 0, 0),
			"frame_k": 0.0, "open": 1.0, "sign": "", "prop": cfg.zr_room_prop, "spill": cfg.zr_room_spill_gain,
			"light": cfg.zr_room_light_energy, "sign_col": Palette.CELL_ACID})
		boxes.append(rec["box"])
	var rings: Array[Color] = [Palette.CELL_ACID, Palette.CELL_ACID, Palette.CRT_AMBER, Palette.TEXT_HI]
	var links: Array[Dictionary] = []
	for j in range(1, recs.size()):
		var rg: int = RING_OF[mini(j, RING_OF.size() - 1)]
		links.append({"pts": BStreetRooms.walk_path(cfg, recs[j - 1]["box"], recs[j]["box"]), "walk": true,
			"col": rings[rg], "dash": cfg.zr_link_dash_bu if rg == 3 else 0.0})
	var slots: Array[Dictionary] = []
	for slot: Vector2 in UG_SLOTS:
		var uk: String = UG_KINDS[slots.size() % UG_KINDS.size()]
		slots.append({"at": slot.x, "tier": int(slot.y), "w": cfg.lot_bu - cfg.zr_room_side_bu * 2.0,
			"kind": String(cfg.zr_net_under_kits.get(uk, "terminal"))})
	return {"list": list, "links": links, "slots": slots, "boxes": boxes, "host": host}


## The contract check (build's RC3 guesses against what the view needs): build's curb grade per run lot against the view's
## ground at the curb (CityModel.ground_at on the run lot / near lot edge), and the near-side flatten (near_side_lots deep)
## against the camera-side foreground the plate frame needs flattened (foreground_keys) and against the section's reach.
func _check_contract(cfg: CityConfig, m: CityModel, run: Dictionary, rp: Dictionary) -> void:
	var cells: Array = run["cells"]
	var dir: Vector2i = run["dir"]
	var nd: Vector2 = -Vector2(Vector2i(-dir.y, dir.x) * int(run["frontage_side"]))
	var worst := 0.0
	var mean := 0.0
	for c: Vector2i in cells:
		var g: float = BStreetStage.run_grade(run, c)
		var v: float = m.ground_at(Vector2(c) + Vector2(0.5, 0.5) + nd * 0.5)
		worst = maxf(worst, absf(g - v))
		mean += absf(g - v)
	print("FIXTURE contract grade: build vs view ground at the curb: mean |d| %.3f BU, worst %.3f BU over %d lots" % [mean / maxf(cells.size(), 1),
		worst, cells.size()])
	var fg: Dictionary = BStreetStage.foreground_keys(cfg, rp, m.prisms, cfg.zr_net_flat_margin_lots, true)
	var near: Dictionary = BStreetStage.near_keys(m.prisms, (run.get("near_side", {}) as Dictionary).get("cells", []))
	var fg_only := 0
	for k in fg:
		if not near.has(k):
			fg_only += 1
	var near_only := 0
	for k in near:
		if not fg.has(k):
			near_only += 1
	var cam: CityIsoCamera = rp["cam"]
	var el: Vector2 = CityIsoCamera.world_to_lot(cfg, cam.eye())
	var prof: Array = []
	for k in 9:
		var p: Vector2 = el.lerp(rp["mid"], float(k) / 8.0)
		var hq := false
		for pr: Dictionary in m.prisms:
			if bool(pr.get("hq", false)) and (pr["cell"] as Rect2i).has_point(Vector2i(p.floor())):
				hq = true
		prof.append("%.1f%s" % [m.ground_at(p), "H" if hq else ""])
	print("FIXTURE eye lot=%s ground profile eye->mid: %s" % [str(el), " ".join(prof)])
	var sec: Dictionary = rp["section"]
	print("FIXTURE contract near side: near_side_lots=%d -> %d prisms; camera-side foreground %d prisms (%d not on the near side, %d near-only); section reaches %.1f BU = %.1f lots toward the camera" % [
		int(BCityConfigData.shipped().near_side_lots), near.size(), fg.size(), fg_only, near_only, float(sec["width"]), float(sec["width"]) / cfg.lot_bu])
