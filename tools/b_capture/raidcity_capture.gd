extends Node
## Raid-city capture for the art pass: four stills (planning, execution, action_a, action_b) of ONE real site block of the
## Campaign B city (the shipped night look, no UI, no raid overlays, one campaign seed), each with a `<name>.json` (camera, block,
## road / roof footprints projected to screen space) and a `<name>_mask.png` (roof red, ground footprint blue, road green; NOT
## occluded by other buildings). Tooling only: no game code, no state, no RNG beyond the campaign seed's own streams.
## Windowed only (muted):
##   python tools/run_windowed.py --log <log> -- res://tools/b_capture/raidcity_capture.tscn -- --out=<dir> [--seed=7] [--anchor=<lot x,y of the block>] [--list]

const SIZE := Vector2i(1920, 1080)
const BUILD_WAIT_CAP := 6000
const SETTLE := 90
const QUIT_FRAMES := 5
## Lots of surrounding road (each side) fitted into the planning / execution frames.
const PLAN_MARGIN := 1.6
const EXEC_MARGIN := 2.4
const PLAN_FILL := 0.70
const EXEC_FILL := 0.60
const FOV_H := 40.0
const PERCH_FOV_H := 62.0
const ACTION_FOV_H := 48.0
const ROAD_RING := 3
const MIN_BLOCK := 4
const MAX_BLOCK := 9
const MIN_TOP := 12.0
## A low-rise setting reads from above (roofs and road surfaces visible): the mean and the tallest roof within ENV_LOTS of the block, BU.
const ENV_LOTS := 3
const ENV_AVG_MAX := 42.0
const ENV_MAX := 90.0
## Lots the low angle looks down the road from, and the eye distance of that shot (BU).
const RUN_LOTS := 7
const ACTION_DIST := 150.0
const PERCH_DIST := 220.0
const PERCH_UP := 4.0

var out_dir: String = "user://raidcity"
var campaign_seed: int = 7
var anchor: Vector2i = Vector2i(-9999, -9999)
var list_only: bool = false
var view: CityView3D = null
var cfg: CityConfig = null
var m: BCityMap = null
var cell: Rect2i = Rect2i()  # the block's bounding rect (lots)
var lots: Array[Vector2i] = []  # the block's lots (each one building cell, 1 x 1)
var tops: Dictionary = {}  # lot -> roof top, BU
var top: float = 0.0  # the tallest roof of the block
var info: Dictionary = {}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
		elif a.begins_with("--seed="):
			campaign_seed = int(a.substr(7))
		elif a.begins_with("--anchor="):
			var xy := a.substr(9).split(",")
			anchor = Vector2i(int(xy[0]), int(xy[1]))
		elif a == "--list":
			list_only = true
	DirAccess.make_dir_recursive_absolute(out_dir)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


## The blocks of the city: connected groups (4-neighbour) of building lots with a street on every side, 4 to MAX_BLOCK lots, a
## square or an L (bounding rect holds at most 2 more lots), every lot a drawn building. {"lots", "bbox", "site", "d"}.
func _blocks() -> Array[Dictionary]:
	var seen: Dictionary = {}
	var site_cells: Dictionary = {}
	for k in m.places:
		var pl: Dictionary = m.places[k]
		if String(pl.get("kind", "")) == BCityMap.KIND_SITE:
			site_cells[(pl["cell"] as Rect2i).position] = String(pl.get("id", ""))
	var home := Vector2(m.home_rect.get_center())
	var out: Array[Dictionary] = []
	for y in range(m.rect.position.y, m.rect.end.y):
		for x in range(m.rect.position.x, m.rect.end.x):
			var l := Vector2i(x, y)
			if seen.has(l) or _is_street(l) or not m.rect.has_point(l):
				continue
			var comp: Array[Vector2i] = []
			var stack: Array[Vector2i] = [l]
			seen[l] = true
			var open := false
			while not stack.is_empty():
				var c: Vector2i = stack.pop_back()
				comp.append(c)
				for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var n: Vector2i = c + d
					if not m.rect.has_point(n):
						open = true
					elif not _is_street(n) and not seen.has(n):
						seen[n] = true
						stack.append(n)
				if comp.size() > MAX_BLOCK:
					open = true
					break
			if open or comp.size() < MIN_BLOCK:
				continue
			comp.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x))
			var bb := Rect2i(comp[0], Vector2i.ONE)
			var good := true
			for c in comp:
				bb = bb.expand(c).expand(c + Vector2i.ONE)
				var ci: int = m.cell_index_at(c)
				if ci < 0 or m.tops[ci] < MIN_TOP:
					good = false
			if not good or bb.size.x * bb.size.y - comp.size() > 2 or bb.size.x > 4 or bb.size.y > 4:
				continue
			var site := ""
			for c in comp:
				if site_cells.has(c):
					site = String(site_cells[c])
			var env := _env_tops(bb.grow(ENV_LOTS))
			if env["avg"] > ENV_AVG_MAX or env["max"] > ENV_MAX:
				continue
			out.append({"lots": comp, "bbox": bb, "site": site, "d": (Vector2(bb.get_center()) - home).length(), "env_avg": env["avg"], "env_max": env["max"]})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if (a["site"] != "") != (b["site"] != ""):
			return a["site"] != ""
		if a["d"] != b["d"]:
			return a["d"] < b["d"]
		return (a["bbox"] as Rect2i).position.y < (b["bbox"] as Rect2i).position.y)
	return out


func _env_tops(r: Rect2i) -> Dictionary:
	var sum := 0.0
	var n := 0
	var mx := 0.0
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var ci: int = m.cell_index_at(Vector2i(x, y))
			if ci >= 0:
				sum += m.tops[ci]
				mx = maxf(mx, m.tops[ci])
				n += 1
	return {"avg": sum / maxf(float(n), 1.0), "max": mx}


## True for a lot with no building on it (the open lots between the masses: road, plaza, ground).
func _is_street(l: Vector2i) -> bool:
	if not m.rect.has_point(l):
		return false
	return m.cell_index_at(l) < 0


func _ground_at(l: Vector2i) -> float:
	if not m.rect.has_point(l):
		return 0.0
	return m.ground[(l.y - m.rect.position.y) * m.rect.size.x + (l.x - m.rect.position.x)]


func _w(lot: Vector2, h: float) -> Vector3:
	return CityIsoCamera.lot_to_world(cfg, lot, h)


## A perspective camera: `eye` in world, looking at yaw / pitch, horizontal fov; target one `dist` ahead.
func _cam_eye(eye: Vector3, yaw: float, pitch: float, fov: float, dist: float) -> CityIsoCamera:
	var c := CityIsoCamera.new()
	c.yaw_deg = yaw
	c.pitch_deg = pitch
	c.fov_deg = fov
	c.viewport = Vector2(SIZE)
	c.ortho = 2.0 * dist * tan(deg_to_rad(fov) * 0.5)
	c.target = eye + c.forward() * dist
	return c


## A perspective camera looking at `target`, its width at the target `width` BU.
func _cam_at(target: Vector3, yaw: float, pitch: float, fov: float, width: float) -> CityIsoCamera:
	var c := CityIsoCamera.new()
	c.yaw_deg = yaw
	c.pitch_deg = pitch
	c.fov_deg = fov
	c.viewport = Vector2(SIZE)
	c.ortho = width
	c.target = target
	return c


func _corners(c: Rect2, h: float) -> Array[Vector3]:
	return [_w(c.position, h), _w(Vector2(c.end.x, c.position.y), h), _w(c.end, h), _w(Vector2(c.position.x, c.end.y), h)]


## Fits `width` so the lot rect `r` (ground and roof corners) fills `fill` of the frame (its larger screen share).
func _fit(c: CityIsoCamera, r: Rect2, fill: float) -> void:
	for i in 8:
		var lo := Vector2(INF, INF)
		var hi := Vector2(-INF, -INF)
		for h in [0.0, top]:
			for w in _corners(r, h):
				var p := c.project(w)
				lo = lo.min(p)
				hi = hi.max(p)
		var share := maxf((hi.x - lo.x) / float(SIZE.x), (hi.y - lo.y) / float(SIZE.y))
		c.ortho *= share / fill


func _poly(c: CityIsoCamera, pts: Array[Vector3]) -> PackedVector2Array:
	var out := PackedVector2Array()
	for w in pts:
		out.append(c.project(w))
	return out


func _poly_json(p: PackedVector2Array) -> Array:
	var a: Array = []
	for v in p:
		a.append([snappedf(v.x, 0.1), snappedf(v.y, 0.1)])
	return a


func _fill(img: Image, p: PackedVector2Array, col: Color) -> void:
	for v in p:
		if v == Vector2.INF or not v.is_finite():
			return
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for v in p:
		lo = lo.min(v)
		hi = hi.max(v)
	var x0 := maxi(int(floor(lo.x)), 0)
	var y0 := maxi(int(floor(lo.y)), 0)
	var x1 := mini(int(ceil(hi.x)), SIZE.x - 1)
	var y1 := mini(int(ceil(hi.y)), SIZE.y - 1)
	if x1 < x0 or y1 < y0:
		return
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			if Geometry2D.is_point_in_polygon(Vector2(x + 0.5, y + 0.5), p):
				img.set_pixel(x, y, col)


## Waits, shoots, writes <name>.png / .json / _mask.png.
func _shot(name: String, c: CityIsoCamera) -> void:
	view.set_iso(c)
	await _frames(SETTLE)
	await RenderingServer.frame_post_draw
	var img: Image = view.get_texture().get_image()
	img.save_png(out_dir.path_join(name + ".png"))
	var mask := Image.create(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
	mask.fill(Color(0, 0, 0, 0))
	var roads: Array = []
	for x in range(cell.position.x - ROAD_RING, cell.end.x + ROAD_RING):
		for y in range(cell.position.y - ROAD_RING, cell.end.y + ROAD_RING):
			var l := Vector2i(x, y)
			if lots.has(l) or not _is_street(l):
				continue
			var poly := _poly(c, _corners(Rect2(Vector2(l), Vector2.ONE), _ground_at(l)))
			roads.append({"lot": [x, y], "polygon": _poly_json(poly)})
			_fill(mask, poly, Color(0, 1, 0, 1))
	var foots: Array = []
	var roofs: Array = []
	for l in lots:
		var r1 := Rect2(Vector2(l), Vector2.ONE)
		var fp := _poly(c, _corners(r1, _ground_at(l)))
		foots.append({"lot": [l.x, l.y], "polygon": _poly_json(fp)})
		_fill(mask, fp, Color(0, 0, 1, 1))
	for l in lots:
		var rp := _poly(c, _corners(Rect2(Vector2(l), Vector2.ONE), float(tops[l])))
		roofs.append({"lot": [l.x, l.y], "top_bu": float(tops[l]), "polygon": _poly_json(rp)})
		_fill(mask, rp, Color(1, 0, 0, 1))
	mask.save_png(out_dir.path_join(name + "_block.png"))
	# the real prisms of the block's buildings: ground and top outlines in screen space (not occluded)
	var prisms: Array = []
	for pr: Dictionary in view.model.prisms:
		var pc: Rect2i = pr["cell"]
		if not lots.has(pc.position):
			continue
		var pg: PackedVector2Array = pr["poly"]
		var g3: Array[Vector3] = []
		var t3: Array[Vector3] = []
		for q in pg:
			g3.append(Vector3(q.x, float(pr["y0"]), q.y))
			t3.append(Vector3(q.x, float(pr["h_top"]), q.y))
		prisms.append({"lot": [pc.position.x, pc.position.y], "key": int(pr["key"]), "y0": float(pr["y0"]), "top": float(pr["h_top"]),
			"ground_polygon": _poly_json(_poly(c, g3)), "top_polygon": _poly_json(_poly(c, t3))})
	# the id pass (IdCapture): R = class (0 sky, 2 building, 4 ground and road surfaces, 1 landmark, 6 mover), depth.png 16-bit; occluded as drawn
	var scratch := out_dir.path_join("_id_" + name)
	var idc := IdCapture.new(get_tree(), view)
	var res: Dictionary = await idc.write(scratch, {"kind": "raidcity", "view": name, "time": "night", "layout_seed": info["city_seed"]})
	for pair: Array in [["id.png", "_mask.png"], ["depth.png", "_depth.png"]]:
		DirAccess.copy_absolute(scratch.path_join(pair[0]), out_dir.path_join(name + pair[1]))
		DirAccess.remove_absolute(scratch.path_join(pair[0]))
	for fn in ["beauty.png", "capture.json"]:
		DirAccess.remove_absolute(scratch.path_join(fn))
	DirAccess.remove_absolute(scratch)
	var cam: Camera3D = view.camera
	var t := cam.global_transform
	var js: Dictionary = {
		"name": name, "resolution": [SIZE.x, SIZE.y],
		"camera": {"position": [t.origin.x, t.origin.y, t.origin.z], "rotation_deg": [rad_to_deg(t.basis.get_euler().x), rad_to_deg(t.basis.get_euler().y), rad_to_deg(t.basis.get_euler().z)],
			"yaw_deg": c.yaw_deg, "pitch_deg": c.pitch_deg, "fov_horizontal_deg": c.fov_deg, "fov_camera3d": cam.fov, "keep_aspect": int(cam.keep_aspect),
			"projection": int(cam.projection), "near": cam.near, "far": cam.far, "target": [c.target.x, c.target.y, c.target.z], "ortho_width_at_target_bu": c.ortho,
			"note": "world units BU, Y up; the CityIsoCamera yaw/pitch; screen px of world point = CityIsoCamera.project"},
		"block_prisms": prisms, "id_counts": res.get("counts", {}), "roof_polygons": roofs, "block_ground_polygons": foots, "road_polygons": roads,
		"files": {"_mask.png": "id pass as drawn (IdCapture): R = class (0 sky, 1 landmark, 2 city meshes incl. most road surfaces, 4 ground nodes, 6 mover, 7 outer land); roads are NOT a class of their own, use road_polygons", "_depth.png": "16-bit linear camera depth, BU x 100", "_block.png": "the block only, NOT occluded: red roofs, blue ground footprint, green open (unbuilt) lots within %d lots" % ROAD_RING},
	}
	js.merge(info, true)
	var f := FileAccess.open(out_dir.path_join(name + ".json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(js, "  "))
	f.close()
	print("RAIDCITY shot ", name)


func _run() -> void:
	cfg = CityView3D.CONFIG
	var g: BCampaignSession = BCampaignSession.new_campaign(campaign_seed, null, null, BCitySource.maker())
	m = g.city
	var blocks: Array[Dictionary] = _blocks()
	for i in mini(blocks.size(), 12):
		print("RAIDCITY candidate ", i, " site=", blocks[i]["site"], " bbox=", blocks[i]["bbox"], " n=", (blocks[i]["lots"] as Array).size(), " d=", blocks[i]["d"], " env_avg=", blocks[i]["env_avg"], " env_max=", blocks[i]["env_max"])
	if list_only or blocks.is_empty():
		get_tree().quit(0 if not blocks.is_empty() else 1)
		return
	var p: Dictionary = blocks[0]
	if anchor.x != -9999:
		for b2: Dictionary in blocks:
			if (b2["lots"] as Array).has(anchor):
				p = b2
	lots.assign(p["lots"])
	cell = p["bbox"]
	for l in lots:
		tops[l] = m.tops[m.cell_index_at(l)]
		top = maxf(top, float(tops[l]))
	var city_seed: int = g.c.city_seed
	info = {"campaign_seed": campaign_seed, "city_seed": str(city_seed), "site_id": String(p["site"]), "block_lots": _lots_json(),
		"block_cell_lots": [cell.position.x, cell.position.y, cell.size.x, cell.size.y], "roof_top_bu": top, "lot_bu": cfg.lot_bu, "m_per_bu": cfg.fr_m_per_bu,
		"coords": "lot point (x, y) -> world (x - %.1f) * lot_bu, height, (y - %.1f) * lot_bu" % [cfg.district_centre.x, cfg.district_centre.y]}
	print("RAIDCITY block ", info)
	Settings.resolution = SIZE
	Settings.apply_display()
	view = CityView3D.new()
	view.name = "RaidCity"
	view.city_seed = city_seed
	view.detail_rect = cell.grow(14)
	view.merge_chunks = cfg.map_merge_chunks
	view.neon_async = true
	view.staged_build = true
	view.size = SIZE
	add_child(view)
	var motion := CityViewMotion.make(view)
	view.add_child(motion)
	var ok := false
	for i in BUILD_WAIT_CAP:
		if view.model != null and view.built() and motion.layers != null:
			ok = true
			break
		await get_tree().process_frame
	print("RAIDCITY built ", ok)
	await _frames(60)
	var centre := Vector2(cell.position) + Vector2(cell.size) * 0.5
	var ground := _ground_at(cell.position)
	# 1 planning: near overhead, the block and its roads ~70 % of the frame
	var margin := Rect2(cell).grow(PLAN_MARGIN)
	var c1 := _cam_at(_w(centre, ground), 135.0, 72.0, FOV_H, 600.0)
	_fit(c1, margin, PLAN_FILL)
	await _shot("planning", c1)
	# 2 execution: 3/4 tactics angle, block centred
	var c2 := _cam_at(_w(centre, ground + top * 0.5), 135.0, 45.0, FOV_H, 600.0)
	_fit(c2, Rect2(cell).grow(EXEC_MARGIN), EXEC_FILL)
	await _shot("execution", c2)
	# 3 action_a: low angle down the longest free road toward a block corner
	await _shot("action_a", _action_cam())
	# 4 action_b: a perch just above a roof edge, looking over the road below
	await _shot("action_b", _perch_cam())
	print("RAIDCITY done")
	view.queue_free()
	view = null
	await _frames(QUIT_FRAMES)
	get_tree().quit(0)


## Options: [yaw, corner lot point, road row/col centre, unit step away from the corner along the road].
func _action_cam() -> CityIsoCamera:
	var opts: Array = [
		{"yaw": 0.0, "corner": Vector2(cell.position.x, cell.end.y), "line": cell.end.y, "step": Vector2i(-1, 0), "start": Vector2i(cell.position.x - 1, cell.end.y)},
		{"yaw": 180.0, "corner": Vector2(cell.end.x, cell.position.y), "line": cell.position.y - 1, "step": Vector2i(1, 0), "start": Vector2i(cell.end.x, cell.position.y - 1)},
		{"yaw": 90.0, "corner": Vector2(cell.position.x, cell.end.y), "line": cell.position.x - 1, "step": Vector2i(0, 1), "start": Vector2i(cell.position.x - 1, cell.end.y)},
		{"yaw": 270.0, "corner": Vector2(cell.end.x, cell.position.y), "line": cell.end.x, "step": Vector2i(0, -1), "start": Vector2i(cell.end.x, cell.position.y - 1)},
	]
	var best: Dictionary = opts[0]
	var best_run := -1
	for o: Dictionary in opts:
		var l: Vector2i = o["start"]
		var run := 0
		while _is_street(l) and run < 40:
			run += 1
			l += o["step"] as Vector2i
		o["run"] = run
		if run > best_run:
			best_run = run
			best = o
	info["action_a_run_lots"] = best_run
	var corner: Vector2 = best["corner"]
	var along_x: bool = absf(float((best["step"] as Vector2i).x)) > 0.5
	var lot_pt := Vector2(corner.x, float(best["line"]) + 0.5) if along_x else Vector2(float(best["line"]) + 0.5, corner.y)
	var tgt := _w(lot_pt, _ground_at(Vector2i(int(floor(lot_pt.x)), int(floor(lot_pt.y)))) + 10.0)
	var c := _cam_at(tgt, float(best["yaw"]), 22.0, ACTION_FOV_H, 1.0)
	c.ortho = 2.0 * ACTION_DIST * tan(deg_to_rad(ACTION_FOV_H) * 0.5)
	return c


## The perch: just above the south roof edge of the block's lowest-row lot with a street below it (the road row), looking out over it.
func _perch_cam() -> CityIsoCamera:
	var pl: Vector2i = lots[0]
	for l in lots:
		if _is_street(l + Vector2i(0, 1)) and (l.y > pl.y or not _is_street(pl + Vector2i(0, 1))):
			pl = l
	info["perch_lot"] = [pl.x, pl.y]
	var mid := Vector2(float(pl.x) + 0.5, float(pl.y) + 1.0 - 0.12)
	var eye := _w(mid, float(tops[pl]) + PERCH_UP)
	return _cam_eye(eye, 262.0, 28.0, PERCH_FOV_H, PERCH_DIST)



func _lots_json() -> Array:
	var a: Array = []
	for l in lots:
		a.append([l.x, l.y])
	return a
