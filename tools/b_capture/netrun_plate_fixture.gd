extends Node
## Art fixture (designer: "our netrun should look like the golden plate", golden_plates/hq_rebel_cell_decision.png): ONE real
## straight street of a seeded city, framed from the plate's pose, the foreground flattened, lit cutaway rooms in the real
## frontage buildings. Everything comes from the city's own data by the same rules the game will use (the BCityMap street
## lots and building cells, the CityModel prisms, BStreetRooms boxes, BStreetStage.plate_cam, foreground_keys): the run is
## picked view-side here (the longest flat straight street run with the most drawn frontage buildings, outside landmark
## districts) until build lays straight netrun streets; the rooms are a hand-listed pattern over that frontage (which
## buildings along the run, which floor, which kit), nothing placed by hand in the world.
##   python tools/run_windowed.py --log <log> --timeout 900 -- --resolution 1920x1080 \
##       res://tools/b_capture/netrun_plate_fixture.tscn -- --out=<dir> [--seed=7] [--pick=0] [--from=x,y,sx,sy] [--run=14]
##       [--pitch=<deg added to the plate pitch>] [--fade=0] [--roofs=0] [--roof_fallback=0]
## Saves plate_view.png (the plate pose) and overview.png (a debug look from above); prints FIXTURE lines.

const CITY_WAIT_CAP := 4000
const SETTLE := 90
const VIEW := Vector2i(1920, 1080)
## The fixture's rooms, along the frontage (share of the run's length), the floor (ground / mid / roof) and the node type
## (its kit): the plate's mix of storefront, mid-level and rooftop cutaways.
## `floor`: the storey (zr_floor_bu each) over the building's base the room's floor stands on; a building too low for it gets the
## room on its roof (the plate's rooftop rooms) -- a FIXTURE-ONLY fallback (`--roof_fallback`, on by default): the game path
## never moves or clamps a room (build guarantees storey < floors, tested), and the fixture prints a ROOF_FALLBACK line whenever
## it fires (the hand-listed pattern here, never rules data; if it ever fired on rules data that would be a rules bug).
const ROOMS: Array[Dictionary] = [
	{"at": 0.08, "floor": 3, "type": "fight"},
	{"at": 0.28, "floor": 0, "type": "event"},
	{"at": 0.45, "floor": 6, "type": "elite"},
	{"at": 0.62, "floor": 1, "type": "shop"},
	{"at": 0.78, "floor": 4, "type": "rack"},
	{"at": 0.95, "floor": 7, "type": "fight"},
]
## Rooms walked / you / next / ahead, by index into ROOMS (the plate's route: lime behind, amber next, white ahead).
const RING_OF: Array[int] = [0, 0, 1, 2, 3, 3]
## How far past each end of the run (lots) the shop band goes on (the frontage fills the frame's width).
const SHOP_EXT := 8
## The placeholder underground room slots (until RC2 rooms are placed there): (share of the section's length, tier 0 upper / 1 lower).
## Their provisional under_kind (build's RC3 street_run), dressed through the art-owned mapping CityConfig.zr_net_under_kits.
const UG_KINDS: Array[String] = ["subway", "basement", "utility", "plaza", "basement"]
const UG_SLOTS: Array[Vector2] = [Vector2(0.36, 0), Vector2(0.47, 0), Vector2(0.58, 0), Vector2(0.44, 1), Vector2(0.52, 1)]
## How deep behind the frontage (lots) the run's score counts the backdrop's buildings.
const BEHIND := 12

var _out := "user://netrun_plate_fixture"
var _seed := 7
var _pick := 0
## Tools: pin the run by its first lot and side ("x,y,sx,sy"; empty = the picker's `_pick`-th), so a capture compares across map changes.
var _from := ""
var _run_len := 14
## The netrun look's blend (CityView3D.set_look_blend: NA-22 / AAA-2, the lights-out street: near-black facades lit by their
## windows and trims, the wet street, the plate's post chain); 0 = the city map's own look.
var _look := 1.0
## Tools: a fixed post exposure (0 = zr_net_exposure, else the street look's).
var _expo := 0.0
## Tools: degrees added to the plate pose's pitch (the art lead's +-3 degree check).
var _dpitch := 0.0
## Tools: the frontage band fade (zr_net_band_fade_*), the frontage roof props, the fixture's rooftop room fallback.
var _fade := true
var _roof_props := true
var _roof_fallback := true
var city: CityView3D = null


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.trim_prefix("--out=")
		elif a.begins_with("--seed="):
			_seed = int(a.trim_prefix("--seed="))
		elif a.begins_with("--from="):
			_from = a.trim_prefix("--from=")
		elif a.begins_with("--pick="):
			_pick = int(a.trim_prefix("--pick="))
		elif a.begins_with("--expo="):
			_expo = float(a.trim_prefix("--expo="))
		elif a.begins_with("--look="):
			_look = float(a.trim_prefix("--look="))
		elif a.begins_with("--pitch="):
			_dpitch = float(a.trim_prefix("--pitch="))
		elif a.begins_with("--fade="):
			_fade = a.trim_prefix("--fade=") != "0"
		elif a.begins_with("--roofs="):
			_roof_props = a.trim_prefix("--roofs=") != "0"
		elif a.begins_with("--roof_fallback="):
			_roof_fallback = a.trim_prefix("--roof_fallback=") != "0"
		elif a.begins_with("--run="):
			_run_len = int(a.trim_prefix("--run="))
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


## The straight street runs of `bm` `n` lots long: {lots: Array[Vector2i], side: Vector2i (lot step toward the faced
## frontage), score: Vector3 (drawn frontage buildings, flat, length)}, best first (ties: first lot, row then column).
func _runs(bm: BCityMap, m: CityModel, n: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var r: Rect2i = bm.rect
	for dir: Vector2i in [Vector2i(1, 0), Vector2i(0, 1)]:
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				var l0 := Vector2i(x, y)
				if not _street(bm, l0) or _street(bm, l0 - dir):
					continue  # a run starts here
				var lots: Array[Vector2i] = []
				var l: Vector2i = l0
				while _street(bm, l):
					lots.append(l)
					l += dir
				if lots.size() < n:
					continue
				# every n-long window of the run, both sides
				for s0 in range(0, lots.size() - n + 1, maxi(1, n / 4)):
					var win: Array[Vector2i] = lots.slice(s0, s0 + n)
					for sd: Vector2i in [Vector2i(-dir.y, dir.x), Vector2i(dir.y, -dir.x)]:
						out.append(_score(bm, m, win, sd))
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a["score"] != b["score"]:
			return a["score"] > b["score"]
		var la: Vector2i = (a["lots"] as Array)[0]
		var lb: Vector2i = (b["lots"] as Array)[0]
		return la.y < lb.y or (la.y == lb.y and la.x < lb.x))
	return out


func _street(bm: BCityMap, l: Vector2i) -> bool:
	return bm.rect.has_point(l) and bm.street[(l.y - bm.rect.position.y) * bm.rect.size.x + (l.x - bm.rect.position.x)] == 1


func _score(bm: BCityMap, m: CityModel, win: Array[Vector2i], sd: Vector2i) -> Dictionary:
	var cells := {}
	var behind := {}
	var tall := 0.0
	var lo := INF
	var hi := -INF
	var bad := 0
	for l in win:
		var g: float = m.ground_at(Vector2(l))
		lo = minf(lo, g)
		hi = maxf(hi, g)
		var w: Vector3 = CityIsoCamera.lot_to_world(city.cfg, Vector2(l) + Vector2(0.5, 0.5))
		if city.is_cleared(Vector2(w.x, w.z)) or bm.home_rect.has_point(l) or bm.corp_rect.has_point(l):
			bad += 1
		if _street(bm, l + sd):
			continue
		var k: int = bm.cell_index_at(l + sd)
		if k >= 0 and bm.drawn_building(k) and not cells.has(k):
			cells[k] = true
			tall += bm.tops[k] if bm.tops.size() == bm.cells.size() else 0.0
		# the city behind the frontage (the plate's dense backdrop): drawn building cells BEHIND lots deep
		for dd in range(2, BEHIND + 2):
			var kb: int = bm.cell_index_at(l + sd * dd)
			if kb >= 0 and bm.drawn_building(kb):
				behind[kb] = true
	var flat: bool = hi - lo <= city.cfg.zr_floor_bu
	var mean_top: float = tall / maxf(float(cells.size()), 1.0)
	var sc: float = -1.0 if bad > 0 or not flat else float(cells.size()) + float(behind.size()) * 0.25 + mean_top * 0.5
	return {"lots": win, "side": sd, "cells": cells.size(), "behind": behind.size(), "mean_top": mean_top, "score": sc}


## The prisms (indices) standing on building cell `c` (not HQ).
func _prisms_on(m: CityModel, c: Rect2i) -> Array[int]:
	var out: Array[int] = []
	for ck in CityModel.chunk_keys(m.cfg, c):
		if not m.chunks.has(ck):
			continue
		for n: int in (m.chunks[ck]["prisms"] as PackedInt32Array):
			var pr: Dictionary = m.prisms[n]
			if not bool(pr.get("hq", false)) and (pr["cell"] as Rect2i).intersects(c) and not out.has(n):
				out.append(n)
	out.sort()
	return out


## The street netrun's own look (RouteRig, the street_r2 plates' Godot rig): the lights-out look in full, its environment and fog,
## the exposure of the near framing, the building / ground uniforms of StreetRouteConfigData.look held every frame, the quiet lanes.
func _street_look() -> void:
	city.set_look_blend(_look)
	NetrunShaderKit.configure_environment(city.environment())
	var lk: Dictionary = StreetRouteConfigData.shipped().look
	var lane := city.lane_material()
	if lane != null:
		lane.shader = load("res://shaders/city/route_lane.gdshader")
		lane.set_shader_parameter(&"street_gain", float(lk["lane"]["gain"]))
		lane.set_shader_parameter(&"lane_sat", float(lk["lane"]["sat"]))
	city.set_aaa_exposure(_expo if _expo > 0.0 else (city.cfg.zr_net_exposure if city.cfg.zr_net_exposure > 0.0 else float((lk["exposure"] as Array)[1])))
	_held.push_front([city.building_material(), _uniforms(lk["building"])])
	_held[0][1]["haze_k"] = float((lk["haze"] as Array)[1])
	_held[0][1]["win_top_fade"] = city.cfg.zr_net_win_top_fade
	_held[0][1]["win_top_keep"] = city.cfg.zr_net_win_top_keep
	for bk: String in city.cfg.zr_net_building:
		_held[0][1][bk] = city.cfg.zr_net_building[bk]
	if not RenderingServer.frame_pre_draw.is_connected(_hold):
		RenderingServer.frame_pre_draw.connect(_hold)
	_hold()


var _held: Array = []


func _hold() -> void:
	for pair: Array in _held:
		var mat: ShaderMaterial = pair[0]
		if mat == null:
			continue
		var d: Dictionary = pair[1]
		for k: String in d:
			if mat.get_shader_parameter(StringName(k)) != d[k]:
				mat.set_shader_parameter(StringName(k), d[k])


static func _uniforms(d: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for k: String in d:
		var v: Variant = d[k]
		if v is Array:
			var a: Array = v
			out[k] = Vector2(float(a[0]), float(a[1])) if a.size() == 2 else (Vector4(float(a[0]), float(a[1]), float(a[2]), float(a[3])) if a.size() == 4 else Vector3(float(a[0]), float(a[1]), float(a[2])))
		else:
			out[k] = v if v is bool else float(v)
	return out


func _exit_tree() -> void:
	if RenderingServer.frame_pre_draw.is_connected(_hold):
		RenderingServer.frame_pre_draw.disconnect(_hold)


func _run() -> void:
	var st: BCampaignState = BCampaignSession.new_campaign(_seed).c
	var city_seed: int = st.city_seed
	city = CityView3D.new()
	city.city_seed = city_seed
	city.art_look = _look <= 0.0  # the street netrun look (as RouteRig): not the city map's art districts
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
	var bm: BCityMap = BCitySource.map_for(st, city_seed, BCampaignSession.TIERS)
	var runs: Array[Dictionary] = _runs(bm, m, _run_len)
	print("FIXTURE seed=%d city_seed=%d runs=%d" % [_seed, city_seed, runs.size()])
	for i in mini(8, runs.size()):
		print("FIXTURE   cand %d from=%s side=%s cells=%d behind=%d mean_top=%.1f score=%.2f" % [i, str(runs[i]["lots"][0]), str(runs[i]["side"]),
			int(runs[i]["cells"]), int(runs[i]["behind"]), float(runs[i]["mean_top"]), float(runs[i]["score"])])
	if runs.is_empty():
		get_tree().quit(1)
		return
	var run: Dictionary = runs[clampi(_pick, 0, runs.size() - 1)]
	for r: Dictionary in runs:
		if _from != "" and "%d,%d,%d,%d" % [(r["lots"][0] as Vector2i).x, (r["lots"][0] as Vector2i).y, (r["side"] as Vector2i).x, (r["side"] as Vector2i).y] == _from:
			run = r
			break
	var lots: Array = run["lots"]
	var sd: Vector2i = run["side"]
	var poly := PackedVector2Array()
	for l: Vector2i in lots:
		poly.append(Vector2(l) + Vector2(0.5, 0.5))
	var look := Vector2(sd)
	var mid: Vector2 = (poly[0] + poly[poly.size() - 1]) * 0.5
	var ground: Callable = m.ground_at
	var cam: CityIsoCamera = BStreetStage.plate_cam(cfg, mid, look, Vector2(VIEW), ground)
	if _dpitch != 0.0:
		cam.pitch_deg = clampf(cam.pitch_deg + _dpitch, cam.pitch_deg - 3.0, cam.pitch_deg + 3.0)
	print("FIXTURE run from=%s to=%s side=%s eye=%s target=%s yaw=%.1f pitch=%.1f fov=%.2f" % [str(lots[0]), str(lots[lots.size() - 1]),
		str(sd), str(cam.eye()), str(cam.target), cam.yaw_deg, cam.pitch_deg, cam.fov_deg])
	# the frontage buildings along the run, in order
	var fronts: Array[Dictionary] = []
	var seen := {}
	for i in lots.size():
		var l: Vector2i = lots[i]
		var k: int = bm.cell_index_at(l + sd)
		if k < 0 or seen.has(k) or not bm.drawn_building(k):
			continue
		seen[k] = true
		fronts.append({"k": k, "cell": bm.cells[k], "lot": l + sd, "street": l, "along": i})
	# the rooms: the hand-listed pattern over the frontage buildings
	var recs: Array[Dictionary] = []
	var host := {}
	for j in ROOMS.size():
		if fronts.is_empty():
			break
		var want: Dictionary = ROOMS[j]
		var fi: int = clampi(int(round(float(want["at"]) * float(fronts.size() - 1))), 0, fronts.size() - 1)
		var f: Dictionary = fronts[fi]
		var ps: Array[int] = _prisms_on(m, f["cell"])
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
		# the prism that holds that floor (on the roof: the top one): its footprint is the wall the room opens in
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
		print("FIXTURE   room %d type=%s floor=%s lot=%s base=%.2f top=%.2f y=%.2f foot=%d" % [j + 1, want["type"], want["floor"],
			str(f["lot"]), base, top, y, foot.size()])
	for f in fronts:
		for n in _prisms_on(m, f["cell"]):
			host[int(m.prisms[n]["key"])] = true
	# flatten everything between the camera and the frontage; the frontage buildings stay
	var pose := {"cam": cam, "look": look, "frontage": mid + look * 0.5}
	var flat: Dictionary = BStreetStage.foreground_keys(cfg, pose, m.prisms, cfg.zr_net_flat_margin_lots)
	if city.zoom_street != null:
		city.zoom_street.set_hosts(host)
		var fw: Vector3 = CityIsoCamera.lot_to_world(cfg, mid + look * 0.5)
		var lw: Vector3 = CityIsoCamera.lot_to_world(cfg, mid + look * 1.5) - fw
		var ln := Vector2(lw.x, lw.z).normalized()
		city.zoom_street.set_flatten(flat, Vector4(fw.x, fw.z, ln.x, ln.y), cfg.lot_bu)
	if city.features != null:
		city.features.visible = false
	print("FIXTURE fronts=%d rooms=%d flattened=%d hosts=%d" % [fronts.size(), recs.size(), flat.size(), host.size()])
	var rooms3d := CityStreetRooms.new()
	rooms3d.name = "StreetRooms"
	city.add_child(rooms3d)
	rooms3d.setup(city)
	var rings: Array[Color] = [Palette.CELL_ACID, Palette.CELL_ACID, Palette.CRT_AMBER, Palette.TEXT_HI]
	var list: Array[Dictionary] = []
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
			"energy": (cfg.zr_room_energy_walked if rg == 0 else cfg.zr_room_energy_lit) * cfg.zr_room_net_gain, "ring": Color(0, 0, 0, 0), "frame_k": 0.0, "open": 1.0, "sign": "", "prop": cfg.zr_room_prop,
			"spill": cfg.zr_room_spill_gain, "light": cfg.zr_room_light_energy,
			"sign_col": Palette.CELL_ACID})
	var links: Array[Dictionary] = []
	for j in range(1, recs.size()):
		var rg: int = RING_OF[mini(j, RING_OF.size() - 1)]
		links.append({"pts": BStreetRooms.walk_path(cfg, recs[j - 1]["box"], recs[j]["box"]), "walk": true,
			"col": rings[rg], "dash": cfg.zr_link_dash_bu if rg == 3 else 0.0})
	rooms3d.show_street(list, links)
	var head: Vector2 = (poly[poly.size() - 1] - poly[0]).normalized()
	# the ground's section in front of the street (the plate's lower third), one placeholder underground room slot
	var ug: Array[Dictionary] = []
	for slot: Vector2 in UG_SLOTS:
		var uk: String = UG_KINDS[ug.size() % UG_KINDS.size()]
		ug.append({"at": slot.x, "tier": int(slot.y), "w": cfg.lot_bu - cfg.zr_room_side_bu * 2.0, "kind": String(cfg.zr_net_under_kits.get(uk, "terminal"))})
	var sec: Dictionary = BStreetStage.section_of(cfg, cam, mid, head, look, ground)
	rooms3d.show_section(sec, ug)
	city.show_outer_ground(false)  # the plane round the city would lid the cut (B2: the street close-up hides it)
	if _look > 0.0 and city.post_material() != null:
		_held.append([city.post_material(), {"aaa_wr_plane_y": float(sec["grade"])}])
	# the shop band along the whole frontage in frame (the run and SHOP_EXT lots past each end)
	var shop_in: Array[Dictionary] = []
	var seen_shop := {}
	var dir := Vector2i(roundi(head.x), roundi(head.y))
	for i in range(-SHOP_EXT, lots.size() + SHOP_EXT):
		var sl: Vector2i = (lots[0] as Vector2i) + dir * i
		var k: int = bm.cell_index_at(sl + sd)
		if k < 0 or seen_shop.has(k):
			continue
		seen_shop[k] = true
		var ps: Array[int] = _prisms_on(m, bm.cells[k])
		var low: int = -1
		for n in ps:
			if low < 0 or float(m.prisms[n]["y0"]) < float(m.prisms[low]["y0"]) - 0.001:
				low = n
		if low < 0:
			continue
		var sw: Vector3 = CityIsoCamera.lot_to_world(cfg, Vector2(sl) + Vector2(0.5, 0.5))
		shop_in.append({"key": int(m.prisms[low]["key"]), "poly": m.prisms[low]["poly"], "base": float(m.prisms[low]["y0"]), "street": Vector2(sw.x, sw.z),
			"cell": bm.cells[k]})
	var room_boxes: Array[Dictionary] = []
	for r: Dictionary in recs:
		room_boxes.append(r["box"])
	var shops: Array[Dictionary] = BStreetRooms.shop_fronts(cfg, shop_in)
	rooms3d.show_shops(shops, room_boxes)
	print("FIXTURE shops=%d of %d buildings" % [shops.size(), shop_in.size()])
	# the roof props on the lower frontage buildings in frame (their top prism)
	var roofs: Array[Dictionary] = []
	if _roof_props:
		for sh: Dictionary in shops:
			var k2: int = int(sh["key"])
			var cell: Rect2i = Rect2i()
			for si: Dictionary in shop_in:
				if int(si["key"]) == k2:
					cell = si["cell"]
			# the roof of the building's base prism (its widest; the setback crowns over it are too small for props)
			var ps2: Array[int] = _prisms_on(m, cell)
			var base2: float = INF
			var hi_n: int = -1
			for n2 in ps2:
				if hi_n < 0 or float(m.prisms[n2]["y0"]) < float(m.prisms[hi_n]["y0"]) - 0.001:
					hi_n = n2
				base2 = minf(base2, float(m.prisms[n2]["y0"]))
			if hi_n < 0:
				continue
			var top2: float = float(m.prisms[hi_n]["y0"]) + float(m.prisms[hi_n]["h"])
			if top2 - base2 > cfg.zr_net_roof_max_floors * cfg.zr_floor_bu:
				continue
			roofs.append({"poly": m.prisms[hi_n]["poly"], "top": top2, "n": sh["n"], "key": k2})
			print("FIXTURE   roof key=%d top=%.1f floors=%.1f at=%s" % [k2, top2, (top2 - base2) / cfg.zr_floor_bu, str((m.prisms[hi_n]["poly"] as PackedVector2Array)[0])])
		rooms3d.show_roofs(roofs)
	print("FIXTURE roofs=%d" % roofs.size())
	city.set_iso(cam)
	if _look > 0.0:
		_street_look()
		# the frontage band read: facades near the frontage line fade toward black above zr_net_band_fade_floors over the grade
		if _fade and cfg.zr_net_band_fade_depth_bu > 0.0:
			var fw2: Vector3 = CityIsoCamera.lot_to_world(cfg, mid + look * 0.5)
			var lw2: Vector3 = CityIsoCamera.lot_to_world(cfg, mid + look * 1.5) - fw2
			var ln2 := Vector2(lw2.x, lw2.z).normalized()
			var g0: float = float(sec["grade"])
			# the depth of the frontage block: lots from the frontage to the next street behind it (the deepest along the run)
			var depth_bu: float = cfg.zr_net_band_fade_depth_bu
			if cfg.zr_net_band_fade_block:
				var deep: int = 1
				for l: Vector2i in lots:
					var k3: int = 1
					while k3 < 40 and not _street(bm, l + sd * k3) and bm.rect.has_point(l + sd * k3):
						k3 += 1
					deep = maxi(deep, k3 - 1)
				depth_bu = float(deep) * cfg.lot_bu
				print("FIXTURE band fade block depth=%d lots (%.1f BU)" % [deep, depth_bu])
			_held[0][1]["band_fade"] = Vector4(g0 + cfg.zr_net_band_fade_floors * cfg.zr_floor_bu, cfg.zr_net_band_fade_len * cfg.zr_floor_bu,
				cfg.zr_net_band_fade_keep, depth_bu)
			_held[0][1]["band_line"] = Vector4(fw2.x, fw2.z, ln2.x, ln2.y)
		if city.post_material() != null and cfg.zr_net_wr_march != Vector4.ZERO:
			var post: Dictionary = {"aaa_wr_march": cfg.zr_net_wr_march, "aaa_wr_shape": cfg.zr_net_wr_shape}
			post.merge(cfg.zr_net_post, true)
			_held.append([city.post_material(), post])
	await _frames(SETTLE)
	await _shot("plate_view.png")
	var e: Vector3 = cam.eye()
	city.set_iso(CityIsoCamera.make(cfg, CityIsoCamera.lot_to_world(cfg, mid, ground.call(mid)), 160.0, Vector2(VIEW)))
	await _frames(SETTLE)
	await _shot("overview.png")
	print("FIXTURE done eye=%s" % str(e))
	get_tree().quit(0)
