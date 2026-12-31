extends GutTest
## PZ2A (S0-S2): the netrun diorama built on the real lot. S0 NetrunLotFrame (stage metres <-> world BU at the run's first
## lot: a rotation and the 1 / mpb scale, no mirror); S1 NetrunLotSlice (the bridge's slice from the run's real frontage
## prisms and rooms: every room inside a slice building or under grade, where the city put it, the legs truthful, the PNB1
## order, the PLU1 lanes; 240 streets on campaign 7's city); S2 CityNetrunLot (the band weight, the prism hide bit).

const CAMPAIGN := 7
const STREETS := 240
const TOL_M := 0.1

var _cfg: CityConfig = null
var _c: BCampaignState = null
var _bm: BCityMap = null
var _m: CityModel = null
var _kit: NetrunKitDef = null
var _def: NetrunKit3dDef = null
var _cs: int = 0


func before_all() -> void:
	_cfg = CityView3D.CONFIG
	_cs = RngStreams.city_seed_for(CAMPAIGN)
	_c = BCampaignSession.new_campaign(CAMPAIGN).c
	_bm = BCitySource.map_for(_c, _cs, BCampaignSession.TIERS, null, 1)  # PZ2B: the lot is built on the final-stretch rooms
	_m = CityModel.shared(_cfg, _cs)
	_kit = load(NetrunKitDef.CONTENT_PATH) as NetrunKitDef
	_def = CityNetrunLot.game_def()


## Street `i` of the run: [StreetState, site id].
func _street(i: int) -> Array:
	var site: Dictionary = _c.sites[i % _c.sites.size()]
	var sd: int = int(site["seed"]) + (i / _c.sites.size()) * 7919
	return [StreetGenerator.generate(sd, 2, StreetGenerator.options(0, false), TakeoverContent.shared()), String(site["id"])]


func _lot(i: int) -> Dictionary:
	var sv: Array = _street(i)
	var s: StreetState = sv[0]
	var run: Dictionary = _bm.street_run(String(sv[1]), s)
	if run.is_empty():
		return {}
	var recs: Dictionary = {}
	for nd in s.nodes():
		recs[nd.id] = _bm.room_lot(String(sv[1]), s, nd.id)
	var out: Dictionary = NetrunLotSlice.from_run(_cfg, _kit, _def, run, s, recs, _m, _cs)
	out["run"] = run
	out["street"] = s
	return out


func test_frame_round_trips_without_a_mirror() -> void:
	var n: int = 0
	for i in 16:
		var run: Dictionary = _bm.street_run(String(_street(i)[1]), _street(i)[0])
		if run.is_empty():
			continue
		var f: NetrunLotFrame = NetrunLotFrame.of_run(_cfg, run)
		n += 1
		assert_gt(f.xform().basis.determinant(), 0.0, "no mirror (street %d)" % i)
		for p: Vector3 in [Vector3.ZERO, Vector3(12.5, 3.0, -4.0), Vector3(f.length_m, -9.0, 10.0)]:
			var w: Vector3 = f.to_world(p)
			assert_lt(f.to_stage(w).distance_to(p), 0.001, "round trip (street %d, %s)" % [i, str(p)])
			assert_lt((f.xform() * p).distance_to(w), 0.001, "the node transform is the same map")
		# stage +x is the viewer's right facing the frontage: look x up
		var r3: Vector3 = Vector3(-f.look.x, 0.0, -f.look.y).cross(Vector3.UP)
		assert_gt(Vector2(-r3.x, -r3.z).dot(f.x_axis), 0.99, "x is the right of a viewer facing the frontage")
		# the run's lots run inside [0, length]
		var xs: Array[float] = [f.along_x(0.0), f.along_x(float((run["cells"] as Array).size() - 1) * _cfg.lot_bu)]
		for x: float in xs:
			assert_between(x, 0.0, f.length_m, "run lot centre on the frame")
		assert_almost_eq(absf(xs[1] - xs[0]), float((run["cells"] as Array).size() - 1) * _cfg.lot_bu * f.mpb, 0.01, "1 BU = mpb m")
	assert_gt(n, 8, "streets with a run")


func test_room_centres_sit_on_their_real_rooms() -> void:
	var n: int = 0
	for i in 24:
		var lot: Dictionary = _lot(i)
		if lot.is_empty():
			continue
		var sl: Dictionary = lot["slice"]
		var ex: Dictionary = lot["expect"]
		for r: Dictionary in sl["rooms"]:
			var e: Rect2 = ex[int(r["id"])]
			var c := Vector2((float(r["x0"]) + float(r["x1"])) * 0.5, (float(r["y0"]) + float(r["y1"])) * 0.5)
			assert_lt(c.distance_to(e.get_center()), TOL_M, "room %s of street %d within 0.1 m of its real room" % [str(r["id"]), i])
			n += 1
	assert_gt(n, 100, "rooms checked")


## Every street: each room inside a slice building (its span, under its top) or under grade inside the section; the open
## legs (current -> next: the bridge digs their gaps) truthful (bridge.leg_violations); PNB1: the links between two layers keep their order along the street (no X); PLU1 NR6:
## no gallery or sewer meets a room or a shaft; the prisms it replaces listed.
func test_every_street_holds_on_its_real_lot() -> void:
	var streets: int = 0
	var bad_in: Array = []
	var bad_leg: Array = []
	var bad_x: Array = []
	var bad_lane: Array = []
	var hidden: int = 0
	var off: int = 0
	for i in STREETS:
		var lot: Dictionary = _lot(i)
		if lot.is_empty():
			continue
		streets += 1
		var sl: Dictionary = lot["slice"]
		var s: StreetState = lot["street"]
		hidden += (lot["hide"] as Array).size()
		for oid: int in lot["off"]:
			off += 1
			var rec: Dictionary = _bm.room_lot(String(_street(i)[1]), s, oid)
			assert_true(rec.has("end"), "only the site's own building is off the lot (%d:%d)" % [i, oid])
		var floor_m: float = INF
		for st: Dictionary in sl["strata"]:
			floor_m = minf(floor_m, float(st["y1"]))
		var xr: Dictionary = {}
		for r: Dictionary in sl["rooms"]:
			xr[int(r["id"])] = Vector2((float(r["x0"]) + float(r["x1"])) * 0.5, (float(r["y0"]) + float(r["y1"])) * 0.5)
			if not _inside(sl, r, floor_m):
				bad_in.append("%d:%s" % [i, str(r["id"])])
		var dug: Dictionary = sl.duplicate()
		dug["route"] = (sl["route"] as Array).filter(func(lg: Dictionary) -> bool: return String(lg.get("state", "")) == "next")
		if not NetrunDioramaBridge.leg_violations(dug).is_empty():
			bad_leg.append(i)
		if _crosses(s, xr):
			bad_x.append(i)
		for v: Dictionary in (sl["galleries"] as Array) + _sewer_rects(sl):
			var vr := Rect2(float(v["x0"]), float(v["y0"]), float(v["x1"]) - float(v["x0"]), float(v["y1"]) - float(v["y0"]))
			for r: Dictionary in sl["rooms"]:
				var rr := Rect2(float(r["x0"]), float(r["y0"]), float(r["x1"]) - float(r["x0"]), float(r["y1"]) - float(r["y0"]))
				if vr.intersects(rr):
					bad_lane.append("%d:%s" % [i, str(r["id"])])
	gut.p("PZ2A lot: %d streets, %d rooms outside, %d with leg violations, %d with crossed links, %d lane hits, %d prisms hidden, %d off"
		% [streets, bad_in.size(), bad_leg.size(), bad_x.size(), bad_lane.size(), hidden, off])
	assert_gt(streets, STREETS * 3 / 4, "most streets have a run")
	assert_eq(bad_in, [], "every room inside a building or the under band")
	assert_eq(bad_leg, [], "every leg truthful")
	# PZ2B: the final stretch seats a layer's rows top storey down to the deepest room on its column lot (PZ2A: 237 of 240 crossed)
	assert_eq(bad_x, [], "PNB1: no two links between the same layers cross on the real lot")
	assert_eq(bad_lane, [], "PLU1 NR6: the volumes keep clear of the rooms")
	assert_gt(hidden, streets, "the replaced frontage prisms are listed")


func test_built_lot_rooms_carry_their_life_and_the_slice_is_seeded() -> void:
	var lot: Dictionary = _lot(0)
	assert_false(lot.is_empty(), "street 0 has a run")
	var again: Dictionary = _lot(0)
	assert_eq(var_to_str(lot["slice"]).hash(), var_to_str(again["slice"]).hash(), "same street, same slice")
	var f: NetrunLotFrame = lot["frame"]
	var sp: Array[Vector2] = CityNetrunLot.column_spans(f, (lot["run"] as Dictionary).get("columns", []))
	var wx: Vector2 = CityNetrunLot.hull(sp, 0, 1)  # PZ2B: the first two columns (the first focus framing)
	var win: Dictionary = NetrunLotSlice.window(lot["slice"], wx.x, wx.y)
	var kit := NetrunModuleKit.new(_def, _def.seed)
	var n: int = 0
	for r: Dictionary in win["rooms"]:
		var zc: float = float(_def.dims.get("cut_z", 10.0))
		var room: Node3D = kit.room(r, 0.0 if bool(r["up"]) else zc, 6.0, true)
		add_child_autofree(room)
		assert_not_null(room.get_node_or_null("Life"), "PLU1 NR4: room %s has its life" % str(r["id"]))
		n += 1
	assert_gt(n, 0, "the window holds rooms")


func test_band_weight_and_hide_bit() -> void:
	var b: Vector2 = _cfg.zr_pz2_band_bu
	assert_eq(CityNetrunLot.band_weight(_cfg, b.x + 10.0), 0.0, "far: the city's own LOD")
	assert_eq(CityNetrunLot.band_weight(_cfg, b.y - 10.0), 1.0, "parked: the polish layer")
	var mid: float = CityNetrunLot.band_weight(_cfg, (b.x + b.y) * 0.5)
	assert_between(mid, 0.05, 0.95, "eased between")
	assert_lt(CityNetrunLot.band_weight(_cfg, b.x - 50.0), CityNetrunLot.band_weight(_cfg, b.y + 50.0), "monotone as the camera closes in")
	for z: float in [0.0, 0.37, 0.999]:
		var h: float = CityView3D.hide_seed(z, true)
		assert_lt(h, -0.5, "hidden: the seed's sign bit")
		assert_almost_eq(CityView3D.hide_seed(h, false), z, 0.00001, "the seed comes back unchanged")
		assert_almost_eq(CityView3D.hide_seed(z, false), z, 0.00001, "not hidden: unchanged")


func _inside(sl: Dictionary, r: Dictionary, floor_m: float) -> bool:
	var x0: float = float(r["x0"])
	var x1: float = float(r["x1"])
	if not bool(r["up"]):
		return float(r["y1"]) <= 0.05 and float(r["y0"]) >= floor_m - 0.05 and x0 >= float(sl["x0"]) - 0.05 and x1 <= float(sl["x1"]) + 0.05
	var gf: float = float(_def.dims.get("ground_floor_m", 3.8))
	var sm: float = float(_def.dims.get("storey_m", 3.2))
	var cover: float = 0.0
	for b: Dictionary in sl["buildings"]:
		var top: float = gf + sm * float(int(b["storeys"]) - 1)
		if float(r["y1"]) > top + 0.05:
			continue
		cover += maxf(0.0, minf(x1, float(b["x1"])) - maxf(x0, float(b["x0"])))
	return cover >= (x1 - x0) - 0.05


## PNB1: two links between the same two layers cross when their segments (room centre to room centre, stage m) cross
## (a shared end room is no crossing).
func _crosses(s: StreetState, xr: Dictionary) -> bool:
	var layer_of: Dictionary = {}
	for li in s.layers.size():
		for nd in s.layers[li]:
			layer_of[(nd as StreetNodeState).id] = li
	var by: Dictionary = {}
	for nd in s.nodes():
		for l: Variant in nd.links:
			var b: int = int(l)
			if not xr.has(nd.id) or not xr.has(b) or not layer_of.has(b):
				continue
			var k: int = int(layer_of[nd.id])
			if not by.has(k):
				by[k] = []
			(by[k] as Array).append([nd.id, b])
	for k: Variant in by:
		var ls: Array = by[k]
		for i in ls.size():
			for j in range(i + 1, ls.size()):
				var p: Array = ls[i]
				var q: Array = ls[j]
				if int(p[0]) == int(q[0]) or int(p[1]) == int(q[1]):
					continue
				if Geometry2D.segment_intersects_segment(xr[p[0]], xr[p[1]], xr[q[0]], xr[q[1]]) != null:
					return true
	return false


func _sewer_rects(sl: Dictionary) -> Array:
	var out: Array = []
	for sw: Dictionary in sl.get("sewers", []):
		var hw: float = float(sw["hw"])
		out.append({"x0": float(sw["x"]) - hw, "x1": float(sw["x"]) + hw, "y0": float(sw["y"]) - hw, "y1": float(sw["y"]) + hw})
	return out
