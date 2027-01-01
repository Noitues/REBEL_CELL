class_name CityNetrunPlate
extends Node
## Art (the netrun street's plate look, golden_plates/hq_rebel_cell_decision; netrun plate fixture vs_plate_01..11): dresses a
## CityView3D on build's straight street run (RC3 gs.street_run()) the way the plate reads, from config only:
## the section (the lower third's two tiers, BStreetStage.section_of at build's curb grade) with the underground room slots,
## the shop band along the frontage in frame, the roof props on the lower frontage roofs, and the street look: the lights-out
## netrun look (the old street route rig's), its exposure, the frontage band fade over the frontage block's depth, the post's wet reflection
## and softer knee, held every frame (the city's own motion would otherwise set them back). Shared by the game's netrun
## screen (BStreetView) and the art fixture (tools/b_capture/netrun_plate_fixture). View-side only: never touches state.
## `clear()` takes it all off again.

## The least depth of a frontage shop strip beyond its inset (BU).
const STRIP_MIN_BU := 0.3
## How far past each end of the run (lots) the shop band goes on (the frontage fills the frame's width).
const SHOP_EXT := 8
## Lots behind the frontage the band fade's block depth is counted to at most.
const BLOCK_MAX := 40
## Rounding slack (BU) when entrances are spaced by a minimum gap (entrance_points).
const GAP_EPS_BU := 0.001

var city: CityView3D = null
var rooms3d: CityStreetRooms = null
var shown: bool = false
## What the last show laid (for tests and captures): shops, roofs, slots, the fade's block depth (lots).
var shop_count: int = 0
var roof_count: int = 0
var park_count: int = 0
var block_lots: int = 0
var _held: Array = []
## The corp HQs (stand-in tiers and landmark) this plate hid: corp -> the landmark's visibility before.
var _hid_hq: Dictionary = {}
var _look_on: bool = false
## Pass 5: the G1 2D finish on the host's picture (set_finish) and its own uniforms (tilt, finish_a, finish_b), given back on clear.
var finish: ShaderMaterial = null
var _finish_base: Dictionary = {}


func _init(p_city: CityView3D = null, p_rooms: CityStreetRooms = null) -> void:
	city = p_city
	rooms3d = p_rooms


## S8R (PROCGEN_REDESIGN 5.3: S8 replaces the fixed two-tier gallery of CityStreetRooms.show_section): true when the S8
## section draws the ground below grade on the E street, so the gallery is not laid: the section or kit stage draws the
## street (zr_e_stage_on / zr_e_kit_on), or pose `pose` carries the run's PG8a plan ("under" with strata, zr_e_ug_real).
## False (golden mode, the planner off, the E street off): the gallery stays as the fallback. Pure.
static func s8_section_draws(cfg: CityConfig, pose: Dictionary) -> bool:
	if not cfg.zr_e_on:
		return false
	if cfg.zr_e_stage_on or cfg.zr_e_kit_on:
		return true
	var under: Dictionary = pose.get("under", {})
	return cfg.zr_e_ug_real and not (under.get("strata", []) as Array).is_empty()


## Lays the plate on `run` (gs.street_run()) under pose `pose` (BStreetStage.run_pose): section with `slots` (BStreetStage
## under_slot records plus kind / kit), the shop band (skipping `room_boxes`' storefronts), the roof props, and with `look`
## the street look held every frame. `bm`: the city map (the frontage lots past the run's ends, the block depth).
func show(bm: BCityMap, run: Dictionary, pose: Dictionary, slots: Array[Dictionary], room_boxes: Array[Dictionary], look: bool) -> void:
	_clear_dress()
	if city == null or rooms3d == null or city.model == null or run.is_empty() or pose.is_empty():
		return
	var cfg: CityConfig = city.cfg
	var m: CityModel = city.model
	var sec: Dictionary = pose["section"]
	if s8_section_draws(cfg, pose):
		rooms3d.show_section({})  # S8R: the S8 section (PG8a's plan) draws below grade; the fixed two-tier gallery is only the fallback
	elif cfg.zr_e_on and cfg.zr_e_cut_on and cfg.zr_e_cut_earth_on:
		rooms3d.show_section({})  # netrun E11: the section plane and its ground block (CityStreetRooms earth) replace the B4 section
	elif cfg.zr_e_on and cfg.zr_e_section_live_only and slots.is_empty():
		rooms3d.show_section({})  # art lane A (netrun E4): no live section room, no section between the camera and the frontage
	elif cfg.zr_e_on and not sec.is_empty():
		# art lane A (netrun E, A-186 2): the section's free cells take the rule fill (the run's own stream)
		var fsec: Dictionary = sec.duplicate()
		fsec["fill"] = NetrunUnderFill.plan(cfg, (sec["a"] as Vector2).distance_to(sec["b"]), slots, bm.city_seed if bm != null else 0,
			String(run.get("run_id", "")))
		rooms3d.show_section(fsec, slots)
	else:
		rooms3d.show_section(sec, slots)
	city.show_outer_ground(false)  # the plane round the city would lid the cut (B2: the street close-up hides it)
	city.facade_view = &"street"  # A-186: the street's facade role (CityConfig fr_on_street, the fixed fr_street_hour)
	var shop_in: Array[Dictionary] = shop_inputs(cfg, m, bm, run)
	var shops: Array[Dictionary] = BStreetRooms.shop_fronts(cfg, shop_in)
	rooms3d.show_shops(shops, room_boxes)
	shop_count = shops.size()
	var parks: Array[Dictionary] = park_inputs(cfg, m, bm, run, float(sec["grade"]))
	rooms3d.show_park(parks, entrance_points(sec, slots, cfg.zr_net_park_ent_gap_bu))
	park_count = parks.size()
	var roofs: Array[Dictionary] = roof_inputs(cfg, m, shops, shop_in)
	rooms3d.show_roofs(roofs)
	roof_count = roofs.size()
	block_lots = block_depth(bm, run)
	if look:
		_street_look(pose, sec)
	shown = true


## Pass 5: the host's picture is drawn through `mat` (the G1 2D finish, CityView3D.finish_material; null = none): the netrun
## look holds it crisp (zr_net_finish_k) and gives its own uniforms back on clear.
func set_finish(mat: ShaderMaterial) -> void:
	finish = mat
	_finish_base.clear()
	if mat != null:
		for k: StringName in [&"tilt", &"finish_a", &"finish_b"]:
			_finish_base[k] = mat.get_shader_parameter(k)


## The finish uniforms the netrun look holds (pure): the base `base` (tilt, finish_a, finish_b) with the tilt-shift blur, the edge
## fringe, the grain and the scanlines times zr_net_finish_k's x, y, z, w; the vignette as it is.
static func finish_uniforms(cfg: CityConfig, base: Dictionary) -> Dictionary:
	if not (base.get("tilt") is Vector3 and base.get("finish_a") is Vector4 and base.get("finish_b") is Vector4):
		return {}
	var k: Vector4 = cfg.zr_net_finish_k
	var t: Vector3 = base["tilt"]
	var a: Vector4 = base["finish_a"]
	var b: Vector4 = base["finish_b"]
	return {"tilt": Vector3(t.x, t.y, t.z * k.x), "finish_a": Vector4(a.x, a.y, a.z, a.w * k.y),
		"finish_b": Vector4(b.x, b.y * k.z, b.z * k.w, b.w)}


## Takes the plate off (section, shops, roofs, held uniforms, hidden HQs); the city keeps whatever look it had.
func clear() -> void:
	_clear_dress()
	show_hqs()


func _clear_dress() -> void:
	if rooms3d != null and is_instance_valid(rooms3d):
		rooms3d.show_section({})
		rooms3d.show_shops([])
		rooms3d.show_park([], [])
		rooms3d.show_roofs([])
	if shown and city != null and is_instance_valid(city):
		city.show_outer_ground(true)
		city.facade_view = &""
	_set_haze(1.0, 0.0)
	if finish != null and is_instance_valid(finish):
		for k: StringName in _finish_base:
			finish.set_shader_parameter(k, _finish_base[k])
	_held.clear()
	_look_on = false
	if RenderingServer.frame_pre_draw.is_connected(_hold):
		RenderingServer.frame_pre_draw.disconnect(_hold)
	shown = false
	shop_count = 0
	roof_count = 0
	park_count = 0


func _exit_tree() -> void:
	if RenderingServer.frame_pre_draw.is_connected(_hold):
		RenderingServer.frame_pre_draw.disconnect(_hold)


## Hides the corp HQs standing in the flattened foreground `flat` (prism index -> true; the HQ tiers are prisms with "hq",
## the landmark a node of its own): the stepped stand-in (CityView3D.hide_stand_in) and the landmark go, so build's run
## can face away from an HQ block the camera stands over (the ruling: ALL foreground buildings flattened). show_hqs() /
## clear() bring them back.
func hide_hqs(flat: Dictionary) -> void:
	if city == null or city.model == null:
		return
	for n: int in flat:
		var pr: Dictionary = city.model.prisms[n]
		if not bool(pr.get("hq", false)):
			continue
		var corp := StringName(pr["terr"])
		if _hid_hq.has(corp):
			continue
		var lm: Node3D = city.landmarks.get(corp, null)
		_hid_hq[corp] = lm.visible if lm != null else false
		if lm != null:
			lm.visible = false
		city.hide_stand_in(corp, true)


## Art lane A (B4 round 2): hides every corp landmark (and its stand-in) whose centre stands on the camera's side of the
## frontage line `line` (x, y: a world x/z point on it; z, w: the unit normal toward the frontage): B4's view down the street
## takes in the near band to the side of the camera, where an HQ district's landmark (its neon rim lying over the flattened
## ground) would cover the street (critic netrun_ig1: the red outline under GO). show_hqs() / clear() bring them back.
func hide_landmarks_in_front(line: Vector4) -> void:
	if city == null or line == Vector4.ZERO:
		return
	var keys: Array = city.landmarks.keys()
	IdSort.sort_ids(keys)
	for corp: StringName in keys:
		var lm: Node3D = city.landmarks[corp]
		if lm == null or _hid_hq.has(corp):
			continue
		var p: Vector3 = lm.global_position
		if (Vector2(p.x, p.z) - Vector2(line.x, line.y)).dot(Vector2(line.z, line.w)) >= 0.0:
			continue
		_hid_hq[corp] = lm.visible
		lm.visible = false
		city.hide_stand_in(corp, true)


## Brings back the HQs hide_hqs hid (a landmark keeps the stand-in hidden, as place_landmarks leaves it).
func show_hqs() -> void:
	if city == null or not is_instance_valid(city):
		_hid_hq.clear()
		return
	for corp: StringName in _hid_hq:
		var lm: Node3D = city.landmarks.get(corp, null)
		if lm != null:
			lm.visible = bool(_hid_hq[corp])
		else:
			city.hide_stand_in(corp, false)
	_hid_hq.clear()


## The shop band's inputs (BStreetRooms.shop_fronts): per building cell faced along the run and SHOP_EXT lots past each end,
## its lowest prism (key, poly, base y), the street point in front of it, its cell; per frontage lot with no building (not a
## street) a shop pavilion's (infill true, zr_sb_infill).
static func shop_inputs(cfg: CityConfig, m: CityModel, bm: BCityMap, run: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if bm == null or run.is_empty():
		return out
	var cells: Array = run["cells"]
	var dir: Vector2i = run["dir"]
	var sd: Vector2i = Vector2i(-dir.y, dir.x) * int(run["frontage_side"])
	var seen := {}
	var lows := {}
	for i in range(-SHOP_EXT, cells.size() + SHOP_EXT):
		var sl: Vector2i = (cells[0] as Vector2i) + dir * i
		var fl: Vector2i = sl + sd
		var k: int = bm.cell_index_at(fl)
		var sw: Vector3 = CityIsoCamera.lot_to_world(cfg, Vector2(sl) + Vector2(0.5, 0.5))
		var low: int = -1
		if k >= 0:
			if not lows.has(k):
				lows[k] = -1
				for n in prisms_on(m, bm.cells[k]):
					if int(lows[k]) < 0 or float(m.prisms[n]["y0"]) < float(m.prisms[int(lows[k])]["y0"]) - 0.001:
						lows[k] = n
			low = int(lows[k])
			if low >= 0 and cfg.zr_sb_setback_bu > 0.0:
				# pass 3 (seed 3's patchy frontage): a building standing back from the street more than zr_sb_setback_bu gets a
				# shallow shop strip at the lot's street edge in its forecourt, so the band stays one lit wall
				var sdw: Vector3 = CityIsoCamera.lot_to_world(cfg, Vector2(sl) + Vector2(0.5, 0.5) + Vector2(sd)) - sw
				var back: float = _setback(cfg, m.prisms[low]["poly"], Vector2(sw.x, sw.z), Vector2(sdw.x, sdw.z).normalized())
				if back > cfg.zr_sb_setback_bu:
					var dep: float = minf(back - cfg.zr_sb_setback_gap_bu, cfg.zr_sb_infill_depth_bu)
					out.append({"key": infill_key(fl), "poly": strip_poly(cfg, fl, dir, sd, dep), "base": m.ground_at(Vector2(fl) + Vector2(0.5, 0.5)),
						"street": Vector2(sw.x, sw.z), "cell": Rect2i(), "infill": true})
			if seen.has(k):
				continue
			seen[k] = true
		if low >= 0:
			out.append({"key": int(m.prisms[low]["key"]), "poly": m.prisms[low]["poly"], "base": float(m.prisms[low]["y0"]),
				"street": Vector2(sw.x, sw.z), "cell": bm.cells[k]})
		elif cfg.zr_sb_infill and bm.rect.has_point(fl) and not _street(bm, fl) \
				and not (cfg.zr_net_park_on and bm.open_kind_at(fl) == BCityMap.OPEN_PARK):
			# pass 2 (the plate's storefront band runs unbroken): a frontage lot with no building gets a low shop pavilion
			# (CityStreetRooms.show_shops draws its box): the lot inset zr_sb_infill_inset_bu, on the ground
			out.append({"key": infill_key(fl), "poly": infill_poly(cfg, fl), "base": m.ground_at(Vector2(fl) + Vector2(0.5, 0.5)),
				"street": Vector2(sw.x, sw.z), "cell": Rect2i(fl, Vector2i.ONE), "infill": true})
	return out


## How far (BU) footprint `poly` (world x/z) stands back from the frontage lot's street edge on the line from street lot centre
## `street` across the frontage lot (`toward`, unit); a footprint off that line leaves the whole lot open (lot_bu).
static func _setback(cfg: CityConfig, poly: PackedVector2Array, street: Vector2, toward: Vector2) -> float:
	var far: Vector2 = street + toward * cfg.lot_bu * 1.5
	var d: float = INF
	for j in poly.size():
		var hit: Variant = Geometry2D.segment_intersects_segment(street, far, poly[j], poly[(j + 1) % poly.size()])
		if hit != null:
			d = minf(d, (hit as Vector2).distance_to(street))
	return minf(d - cfg.lot_bu * 0.5, cfg.lot_bu)


## A shop strip on frontage lot `lot` (world x/z): the lot's street edge (the side toward -`sd`) inset zr_sb_infill_inset_bu
## along `dir`, `depth` BU deep from the edge.
static func strip_poly(cfg: CityConfig, lot: Vector2i, dir: Vector2i, sd: Vector2i, depth: float) -> PackedVector2Array:
	var i: float = cfg.zr_sb_infill_inset_bu / cfg.lot_bu
	# PG0: the least strip depth is metric (0.3 BU, the old 0.05 of a 6 BU lot), not a share of the lot.
	var dv: float = clampf(depth / cfg.lot_bu, i + STRIP_MIN_BU / cfg.lot_bu, 1.0)
	var c0: Vector2 = Vector2(lot) + Vector2(0.5, 0.5)
	var out := PackedVector2Array()
	for uv in [Vector2(i, 0.02), Vector2(1.0 - i, 0.02), Vector2(1.0 - i, dv), Vector2(i, dv)]:
		var lp: Vector2 = c0 + Vector2(dir) * (uv.x - 0.5) + Vector2(sd) * (uv.y - 0.5)
		var w: Vector3 = CityIsoCamera.lot_to_world(cfg, lp)
		out.append(Vector2(w.x, w.z))
	return out


## Art (pass 4, a park on the frontage): per park lot faced along the run and SHOP_EXT lots past its ends, its street edge
## {a, b: Vector2 (world x/z), n: Vector2 (unit, toward the street), base: float (its ground), key: int (infill_key)}, in run order.
## Pass 5: `floor_y` (the section's curb grade) is the lowest base a park lot gets: the terrain under a park can read below the
## drawn ground the street stands on (campaign 5's C2: terrain 0, the curb at 2.57), which buried pass 4's park dress.
static func park_inputs(cfg: CityConfig, m: CityModel, bm: BCityMap, run: Dictionary, floor_y: float = -INF) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if bm == null or run.is_empty() or not cfg.zr_net_park_on:
		return out
	var cells: Array = run["cells"]
	var dir: Vector2i = run["dir"]
	var sd: Vector2i = Vector2i(-dir.y, dir.x) * int(run["frontage_side"])
	for i in range(-SHOP_EXT, cells.size() + SHOP_EXT):
		# pass 5: the park lots behind the frontage too, up to zr_net_park_depth_lots deep (each column stops at its first non-park)
		for d in maxi(cfg.zr_net_park_depth_lots, 1):
			var fl: Vector2i = (cells[0] as Vector2i) + dir * i + sd * (1 + d)
			if not bm.rect.has_point(fl) or bm.open_kind_at(fl) != BCityMap.OPEN_PARK:
				break
			var c0: Vector2 = Vector2(fl) + Vector2(0.5, 0.5)
			var a: Vector3 = CityIsoCamera.lot_to_world(cfg, c0 - Vector2(dir) * 0.5 - Vector2(sd) * 0.5)
			var b: Vector3 = CityIsoCamera.lot_to_world(cfg, c0 + Vector2(dir) * 0.5 - Vector2(sd) * 0.5)
			var inn: Vector3 = CityIsoCamera.lot_to_world(cfg, c0) - CityIsoCamera.lot_to_world(cfg, c0 - Vector2(sd) * 0.5)
			out.append({"a": Vector2(a.x, a.z), "b": Vector2(b.x, b.z), "n": -Vector2(inn.x, inn.z).normalized(),
				"base": maxf(m.ground_at(c0), floor_y), "key": infill_key(fl), "depth": d})
	return out


## The world points (x/z, on the section's curb line) of the plaza and subway rooms among section slots `slots`: where a park
## frontage puts its entrances.
## Pass 5: `min_gap` (BU along the curb; 0 = all): an entrance closer than that to the last one kept is left out, taken in
## order along the section (ties by the slot's place in `slots`).
static func entrance_points(sec: Dictionary, slots: Array[Dictionary], min_gap: float = 0.0) -> Array[Vector2]:
	var out: Array[Vector2] = []
	if sec.is_empty():
		return out
	var ats: Array[Vector2] = []
	for i in slots.size():
		var sl: Dictionary = slots[i]
		var uk: String = String(sl.get("under", ""))
		if uk == BStreetRun.UNDER_PLAZA or uk == BStreetRun.UNDER_SUBWAY:
			ats.append(Vector2(float(sl["at"]), float(i)))
	ats.sort_custom(func(p: Vector2, q: Vector2) -> bool: return p.x < q.x or (p.x == q.x and p.y < q.y))  # along, then slot order
	var span: float = (sec["a"] as Vector2).distance_to(sec["b"])
	var last: float = -INF
	for t: Vector2 in ats:
		if min_gap > 0.0 and (t.x - last) * span < min_gap - GAP_EPS_BU:
			continue
		last = t.x
		out.append((sec["a"] as Vector2).lerp(sec["b"], t.x))
	return out


## The shop pavilion's key on frontage lot `lot` (a building key's stand-in: its colour and signs; deterministic, never a
## prism key: negative).
static func infill_key(lot: Vector2i) -> int:
	return -1 - posmod(lot.x * 73856093 + lot.y * 19349663, 1 << 28)


## The shop pavilion's footprint on lot `lot` (world x/z): the lot inset zr_sb_infill_inset_bu on every side.
static func infill_poly(cfg: CityConfig, lot: Vector2i) -> PackedVector2Array:
	var i: float = cfg.zr_sb_infill_inset_bu / cfg.lot_bu
	var out := PackedVector2Array()
	for c in [Vector2(i, i), Vector2(1.0 - i, i), Vector2(1.0 - i, 1.0 - i), Vector2(i, 1.0 - i)]:
		var w: Vector3 = CityIsoCamera.lot_to_world(cfg, Vector2(lot) + c)
		out.append(Vector2(w.x, w.z))
	return out


## The prism keys of every frontage building along the run and SHOP_EXT lots past its ends (key -> true): the plate's subject,
## kept out of the zoom street's occluder melt (CityZoomStreet.set_hosts), so the frontage band never ghosts.
static func frontage_hosts(cfg: CityConfig, m: CityModel, bm: BCityMap, run: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for si: Dictionary in shop_inputs(cfg, m, bm, run):
		for n in prisms_on(m, si["cell"]):
			out[int(m.prisms[n]["key"])] = true
	return out


## The roof props' inputs (CityStreetRooms.show_roofs): per shop's building at most zr_net_roof_max_floors tall, the roof of
## its base prism (the widest; setback crowns are too small for props).
static func roof_inputs(cfg: CityConfig, m: CityModel, shops: Array[Dictionary], shop_in: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var done: Dictionary = {}
	for sh: Dictionary in shops:
		var k2: int = int(sh["key"])
		if done.has(k2):
			continue  # one roof per building (its storefront bays share it)
		done[k2] = true
		var cell := Rect2i()
		for si: Dictionary in shop_in:
			if int(si["key"]) == k2:
				cell = si["cell"]
		var low: int = -1
		for n in prisms_on(m, cell):
			if low < 0 or float(m.prisms[n]["y0"]) < float(m.prisms[low]["y0"]) - 0.001:
				low = n
		if low < 0:
			continue
		var base: float = float(m.prisms[low]["y0"])
		var top: float = base + float(m.prisms[low]["h"])
		if top - base > cfg.zr_net_roof_max_floors * cfg.zr_floor_bu:
			continue
		out.append({"poly": m.prisms[low]["poly"], "top": top, "n": sh["n"], "key": k2})
	return out


## The frontage block's depth (lots): from the frontage to the next street behind it, the deepest along the run (at most
## BLOCK_MAX); 1 without a map.
static func block_depth(bm: BCityMap, run: Dictionary) -> int:
	if bm == null or run.is_empty():
		return 1
	var dir: Vector2i = run["dir"]
	var sd: Vector2i = Vector2i(-dir.y, dir.x) * int(run["frontage_side"])
	var deep: int = 1
	for l: Vector2i in run["cells"]:
		var k: int = 1
		while k < BLOCK_MAX and bm.rect.has_point(l + sd * k) and not _street(bm, l + sd * k):
			k += 1
		deep = maxi(deep, k - 1)
	return deep


static func _street(bm: BCityMap, l: Vector2i) -> bool:
	return bm.rect.has_point(l) and bm.street[(l.y - bm.rect.position.y) * bm.rect.size.x + (l.x - bm.rect.position.x)] == 1


## The prisms (indices) standing on building cell `c` (not HQ), ascending.
static func prisms_on(m: CityModel, c: Rect2i) -> Array[int]:
	var out: Array[int] = []
	if c.size == Vector2i.ZERO:
		return out
	for ck in CityModel.chunk_keys(m.cfg, c):
		if not m.chunks.has(ck):
			continue
		for n: int in (m.chunks[ck]["prisms"] as PackedInt32Array):
			var pr: Dictionary = m.prisms[n]
			if not bool(pr.get("hq", false)) and (pr["cell"] as Rect2i).intersects(c) and not out.has(n):
				out.append(n)
	out.sort()
	return out


## The street netrun's own look (the old street route rig, the street_r2 plates' Godot rig): the lights-out look in full, its environment and
## fog, the exposure zr_net_exposure, the building / ground uniforms of StreetRouteConfigData.look, the band fade over the
## frontage block, the quiet lanes, the post's wet reflection plane at the section's grade and the zr_net_post overrides.
func _street_look(pose: Dictionary, sec: Dictionary) -> void:
	var cfg: CityConfig = city.cfg
	if city.whole_look:
		city.whole_look = false  # the zoom from the city view starts in the whole-city look; the street is the netrun look
	_look_on = true
	_base_look()
	var lk: Dictionary = StreetRouteConfigData.shipped().look
	var lane := city.lane_material()
	if lane != null:
		lane.shader = load("res://shaders/city/route_lane.gdshader")
		lane.set_shader_parameter(&"street_gain", float(lk["lane"]["gain"]))
		lane.set_shader_parameter(&"lane_sat", float(lk["lane"]["sat"]))
	var bu: Dictionary = building_uniforms(cfg, lk, pose, block_lots)
	_held.append([city.building_material(), bu])
	if city.post_material() != null:
		var post: Dictionary = {"aaa_wr_plane_y": float(sec["grade"])}
		if cfg.zr_net_wr_march != Vector4.ZERO:
			post["aaa_wr_march"] = cfg.zr_net_wr_march
			post["aaa_wr_shape"] = cfg.zr_net_wr_shape
		post.merge(cfg.zr_net_post, true)
		if cfg.zr_b4_on:
			post.merge(b4_post(cfg), true)
		_held.append([city.post_material(), post])
	if finish != null:
		var fu: Dictionary = finish_uniforms(cfg, _finish_base)
		if not fu.is_empty():
			_held.append([finish, fu])
	if not RenderingServer.frame_pre_draw.is_connected(_hold):
		RenderingServer.frame_pre_draw.connect(_hold)
	_hold()


## Art lane A (B4 "Down the wet street"): the B4 atmosphere's post uniforms (pure): zr_b4_post with each rain sheet's alpha
## (`aaa_rain*b`.x) times zr_b4_rain_k and the depth haze's clamp (`zr_fog`.z) times zr_b4_haze_k, so both scale down (to 0)
## on low-end machines.
static func b4_post(cfg: CityConfig) -> Dictionary:
	var out: Dictionary = cfg.zr_b4_post.duplicate()
	for k: String in out:
		if k.begins_with("aaa_rain") and k.ends_with("b") and out[k] is Vector3:  # the alpha rows only (not the count / length rows)
			var v: Vector3 = out[k]
			out[k] = Vector3(v.x * cfg.zr_b4_rain_k, v.y, v.z)
	if out.get("zr_fog") is Vector4:
		var f: Vector4 = out["zr_fog"]
		out["zr_fog"] = Vector4(f.x, f.y, f.z * cfg.zr_b4_haze_k, f.w)
	return out


## The building uniforms the netrun look holds (pure): StreetRouteConfigData.look `lk`'s building block, its haze, the upper
## window rows (zr_net_win_top_*), the zr_net_building overrides and the frontage band fade. Designer (pass 2): tall buildings
## run off the top of the frame with no cut and no fade, so with zr_net_band_fade_depth_bu 0 band_fade is held at zero (off)
## rather than left to whatever the material had.
static func building_uniforms(cfg: CityConfig, lk: Dictionary, pose: Dictionary, p_block_lots: int) -> Dictionary:
	var bu: Dictionary = uniforms(lk["building"])
	bu["haze_k"] = float((lk["haze"] as Array)[1])
	bu["win_top_fade"] = cfg.zr_net_win_top_fade
	bu["win_top_keep"] = cfg.zr_net_win_top_keep
	for bk: String in cfg.zr_net_building:
		bu[bk] = cfg.zr_net_building[bk]
	bu["band_fade"] = Vector4.ZERO
	bu["deep_dim"] = Vector4.ZERO
	if pose.has("mid") and cfg.zr_net_deep_dim.w > 0.0:
		# pass 3: the towers deep behind the frontage lose lit windows (the plate's dark upper city), never the frontage
		var fw0: Vector3 = CityIsoCamera.lot_to_world(cfg, (pose["mid"] as Vector2) + (pose["look"] as Vector2) * 0.5)
		var lw0: Vector3 = CityIsoCamera.lot_to_world(cfg, (pose["mid"] as Vector2) + (pose["look"] as Vector2) * 1.5) - fw0
		var ln0 := Vector2(lw0.x, lw0.z).normalized()
		bu["band_line"] = Vector4(fw0.x, fw0.z, ln0.x, ln0.y)
		bu["deep_dim"] = cfg.zr_net_deep_dim
	if cfg.zr_b4_on:
		# art lane A (B4 round 2): the lit skyline kept (the critic's "best-looking city"): more lit windows up the towers and
		# the deep towers barely dimmed
		bu["win_top_keep"] = cfg.zr_b4_win_top_keep
		if (bu["deep_dim"] as Vector4).w > 0.0:
			bu["deep_dim"] = cfg.zr_b4_deep_dim
	if cfg.zr_net_band_fade_depth_bu > 0.0 and pose.has("mid"):
		var mid: Vector2 = pose["mid"]
		var look: Vector2 = pose["look"]
		var sec: Dictionary = pose["section"]
		var fw: Vector3 = CityIsoCamera.lot_to_world(cfg, mid + look * 0.5)
		var lw: Vector3 = CityIsoCamera.lot_to_world(cfg, mid + look * 1.5) - fw
		var ln := Vector2(lw.x, lw.z).normalized()
		var depth_bu: float = float(p_block_lots) * cfg.lot_bu if cfg.zr_net_band_fade_block else cfg.zr_net_band_fade_depth_bu
		bu["band_fade"] = Vector4(float(sec["grade"]) + cfg.zr_net_band_fade_floors * cfg.zr_floor_bu, cfg.zr_net_band_fade_len * cfg.zr_floor_bu,
			cfg.zr_net_band_fade_keep, depth_bu)
		bu["band_line"] = Vector4(fw.x, fw.z, ln.x, ln.y)
	return bu


## The netrun look in full, its environment and exposure (set again by _hold whenever the city's own look code takes it back).
func _base_look() -> void:
	var lk: Dictionary = StreetRouteConfigData.shipped().look
	city.set_look_blend(1.0)
	NetrunShaderKit.configure_environment(city.environment())
	var ex: float = city.cfg.zr_net_exposure if city.cfg.zr_net_exposure > 0.0 else float((lk["exposure"] as Array)[1])
	if city.cfg.zr_b4_on and city.cfg.zr_b4_exposure > 0.0:
		ex = city.cfg.zr_b4_exposure  # art lane A (B4 round 2): brighter, toward golden plate street_overview
	city.set_aaa_exposure(ex)


func _hold() -> void:
	if _look_on and city != null and is_instance_valid(city) and city.look_blend < 1.0:
		_base_look()
	if _look_on:
		_set_haze(city.cfg.zr_net_haze_k, city.cfg.zr_net_haze_green_pull)
	for pair: Array in _held:
		var mat: ShaderMaterial = pair[0]
		if mat == null or not is_instance_valid(mat):
			continue
		var d: Dictionary = pair[1]
		for k: String in d:
			if mat.get_shader_parameter(StringName(k)) != d[k]:
				mat.set_shader_parameter(StringName(k), d[k])


## The neon haze (the additive glow shapes round the neon hotspots, drawn after the post) in the netrun look: `k` of it kept,
## `pull` of its green over red and blue taken back (the city rebuilds it, so it is found again each frame). 1, 0 = the city's own.
func _set_haze(k: float, pull: float) -> void:
	if city == null or not is_instance_valid(city) or city.neon == null or not is_instance_valid(city.neon):
		return
	var hz := city.neon.get_node_or_null(^"NeonHaze") as MeshInstance3D
	var mat: ShaderMaterial = hz.material_override as ShaderMaterial if hz != null else null
	if mat == null:
		return
	if mat.get_shader_parameter(&"net_k") != k:
		mat.set_shader_parameter(&"net_k", k)
	if mat.get_shader_parameter(&"green_pull") != pull:
		mat.set_shader_parameter(&"green_pull", pull)


## Shader uniforms from a config dictionary (arrays of 2 / 3 / 4 numbers to vectors, numbers to floats, bools kept).
static func uniforms(d: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for k: String in d:
		var v: Variant = d[k]
		if v is Array:
			var a: Array = v
			out[k] = Vector2(float(a[0]), float(a[1])) if a.size() == 2 else (Vector4(float(a[0]), float(a[1]), float(a[2]), float(a[3])) if a.size() == 4 else Vector3(float(a[0]), float(a[1]), float(a[2])))
		else:
			out[k] = v if v is bool else float(v)
	return out
