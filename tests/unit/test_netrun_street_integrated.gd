extends GutTest
## Art, the integrated netrun street (B-106 / B-107; designer: "highlighting specific buildings, specific roads, following
## those roads and paths, a look-into the real city"; "cutaways of the buildings as seen from street level ... our 3d modeled
## room ... hide the wall in front of it"): each room's box sits on its own drawn building's storefront facing its street
## (below grade under its cell for an underground room), the street cut takes only that room's front wall, the links follow
## the netrun street's own lots, the signage pool is the curated config (none of the withdrawn generic words, no corp but
## Solace), and the MAINFRAME sign hangs only inside Rebel Cell territory. Pure maths on campaigns 7 and 11's own cities.

const SEEDS: Array[int] = [7, 11]
## Site indices whose streets are checked (the A sites lie in the old city, the later ones reach open land: underground rooms).
const SITES: Array[int] = [0, 3, 9]
## Corporations' names a sign may never carry (B-107: no corp names other than Solace on the street).
const OTHER_CORPS: Array[String] = ["HALCYON", "MERIDIAN", "ORBITAL", "AURELIAN", "TETHYS", "REBEL"]

var _cfg: CityConfig = null
var _models: Dictionary = {}
var _maps: Dictionary = {}
var _states: Dictionary = {}
var _cache: Array[Dictionary] = []


func before_all() -> void:
	_cfg = CityView3D.CONFIG
	for s: int in SEEDS:
		var cs: int = CampaignRules.city_seed_for(s)
		_states[s] = BCampaignSession.new_campaign(s).c
		_maps[s] = BCitySource.map_for(_states[s], cs, BCampaignSession.TIERS)
		_models[s] = CityModel.shared(_cfg, cs)


func _street(s: int, k: int) -> StreetState:
	var site: Dictionary = (_states[s] as BCampaignState).sites[k]
	return StreetGenerator.generate(int(site["seed"]), 2, StreetGenerator.options(0, false), TakeoverContent.shared())


func _site(s: int, k: int) -> String:
	return String((_states[s] as BCampaignState).sites[k]["id"])


## The lowest drawn prism on `cell` (as BStreetView._boxed picks it): [poly, y0], or [] when none.
func _host(m: CityModel, cell: Rect2i) -> Array:
	var best: int = -1
	for n in m.prisms.size():
		var pr: Dictionary = m.prisms[n]
		if bool(pr.get("hq", false)) or not (pr["cell"] as Rect2i).intersects(cell):
			continue
		if best < 0 or float(pr["y0"]) < float(m.prisms[best]["y0"]) - 0.001:
			best = n
	return [] if best < 0 else [m.prisms[best]["poly"], float(m.prisms[best]["y0"])]


## Every room of the SITES' streets of each campaign with its box on its drawn building: {seed, rec, ground}
## (computed once; `fresh` computes it again).
func _boxed_rooms(fresh: bool = false) -> Array[Dictionary]:
	if not _cache.is_empty() and not fresh:
		return _cache
	var out: Array[Dictionary] = []
	for s: int in SEEDS:
		var m: CityModel = _models[s]
		var bm: BCityMap = _maps[s]
		for k in SITES:
			var st := _street(s, k)
			for n in st.nodes():
				var rec: Dictionary = bm.room_lot(_site(s, k), st, n.id)
				if rec.is_empty():
					continue
				var g: float = m.ground_at(rec["pos"])
				var host: Array = [] if bool(rec["underground"]) else _host(m, rec["cell"])
				var boxed: Dictionary = BStreetRooms.with_box(_cfg, rec, g, host[0] if not host.is_empty() else PackedVector2Array(),
					float(host[1]) if not host.is_empty() else INF)
				out.append({"seed": s, "rec": boxed, "ground": g, "host": host, "node": n, "street": st, "site": _site(s, k)})
	if _cache.is_empty():
		_cache = out
	return out


func test_a_street_room_stands_on_its_own_building_storefront_facing_its_street() -> void:
	var n_street := 0
	for e: Dictionary in _boxed_rooms():
		var rec: Dictionary = e["rec"]
		if bool(rec["underground"]):
			continue
		n_street += 1
		var box: Dictionary = rec["box"]
		var c: Vector3 = box["centre"]
		var lot: Vector2 = CityIsoCamera.world_to_lot(_cfg, c)
		assert_true(Rect2(rec["cell"]).grow(0.01).has_point(lot), "seed %d room %d: the box is inside its own building's cell %s (%s)" % [e["seed"], (e["node"] as StreetNodeState).id, rec["cell"], lot])
		var base: float = float((e["host"] as Array)[1]) if not (e["host"] as Array).is_empty() else float(e["ground"])
		assert_almost_eq(float(box["base"]), base + _cfg.zr_room_sill_bu, 0.001, "on the building's base: the ground-floor storefront")
		assert_almost_eq(float(box["top"]) - float(box["base"]), _cfg.zr_room_floors * _cfg.zr_floor_bu, 0.001, "zr_room_floors floors tall")
		# the open front faces the room's street lot: the door is nearer the street than the room's middle
		var sw: Vector3 = CityIsoCamera.lot_to_world(_cfg, Vector2(rec["street"]) + Vector2(0.5, 0.5))
		var door: Vector2 = box["door"]
		assert_lt(door.distance_to(Vector2(sw.x, sw.z)), Vector2(c.x, c.z).distance_to(Vector2(sw.x, sw.z)), "the front faces the street")
		if not (e["host"] as Array).is_empty():
			# the front lies on the drawn building's wall (inside its footprint)
			var poly: PackedVector2Array = (e["host"] as Array)[0]
			var inner: Vector2 = door + (box["t"] as Vector2) * (_cfg.zr_room_inset_bu + 0.01)
			assert_true(Geometry2D.is_point_in_polygon(inner, poly), "seed %d room %d: the open front is just inside its building's wall" % [e["seed"], (e["node"] as StreetNodeState).id])
	assert_gt(n_street, 20, "street rooms checked")


func test_an_underground_room_is_below_grade_under_its_cell() -> void:
	var n_ug := 0
	for e: Dictionary in _boxed_rooms():
		var rec: Dictionary = e["rec"]
		if not bool(rec["underground"]):
			continue
		n_ug += 1
		var box: Dictionary = rec["box"]
		var g: float = e["ground"]
		assert_lt(float(box["top"]), g, "under grade")
		assert_almost_eq(float(box["base"]), g - maxf(float(rec["depth_bu"]), _cfg.zr_floor_bu), 0.001, "down to its depth_bu")
		for w: Vector3 in BStreetRooms.corners(box):
			assert_true(Rect2(rec["cell"]).grow(0.01).has_point(CityIsoCamera.world_to_lot(_cfg, w)), "inside its cell %s" % rec["cell"])
		# the anchor (the framing and the hit rect) is the box's middle, below grade
		assert_lt(BStreetStage._marker_world(_cfg, rec, g).y, g, "the anchor is below grade")
	assert_gt(n_ug, 3, "underground rooms checked (RC2: about 40 % of rooms)")


func test_the_cut_takes_only_the_rooms_own_front_wall() -> void:
	var reach: float = _cfg.zr_room_reach_bu
	var n := 0
	for e: Dictionary in _boxed_rooms():
		var rec: Dictionary = e["rec"]
		if bool(rec["underground"]) or (e["host"] as Array).is_empty():
			continue
		n += 1
		var box: Dictionary = rec["box"]
		var t: Vector2 = box["t"]
		var s: Vector2 = box["s"]
		var door: Vector2 = box["door"]
		var mid_y: float = (float(box["base"]) + float(box["top"])) * 0.5
		var wall := func(along: float, y: float, out: float) -> Vector3:
			var q: Vector2 = door + s * along - t * out
			return Vector3(q.x, y, q.y)
		# the storefront wall in front of the room (and its shopfront dress a little off it) is cut
		assert_true(BStreetRooms.face_cut(box, wall.call(0.0, mid_y, 0.0), reach), "the wall in front of the room opens")
		assert_true(BStreetRooms.face_cut(box, wall.call(0.0, mid_y, 0.1), reach), "the shopfront on that wall goes with it")
		# the floor above the room, the wall beside the opening and anything a lot out in the street stay
		assert_false(BStreetRooms.face_cut(box, wall.call(0.0, float(box["top"]) + _cfg.zr_floor_bu * 0.5, 0.0), reach), "the floor above stays")
		var hx: float = (box["half"] as Vector3).x
		assert_false(BStreetRooms.face_cut(box, wall.call(hx + 0.3, mid_y, 0.0), reach), "the wall beside the opening stays")
		assert_false(BStreetRooms.face_cut(box, wall.call(0.0, mid_y, _cfg.lot_bu), reach), "a building across the street stays")
	assert_gt(n, 20, "street rooms checked")


func test_links_follow_the_netrun_streets_own_lots() -> void:
	for s: int in SEEDS:
		var m: CityModel = _models[s]
		var bm: BCityMap = _maps[s]
		var st := _street(s, 0)
		var poly: PackedVector2Array = bm.street_polyline(_site(s, 0), st.layers.size())
		var lots: Dictionary = {}
		for l in bm.netrun_street(_site(s, 0), st.layers.size()):
			lots[l] = true
		var recs: Dictionary = {}
		for n in st.nodes():
			recs[n.id] = BStreetRooms.with_box(_cfg, bm.room_lot(_site(s, 0), st, n.id), m.ground_at(bm.room_lot(_site(s, 0), st, n.id)["pos"]))
		var checked := 0
		for n in st.nodes():
			for l in n.links:
				var lane: float = _cfg.zr_link_lane_bu
				var pts: PackedVector3Array = BStreetRooms.link_path(_cfg, poly, recs[n.id], recs[l], m.ground_at, _cfg.zr_link_lift_bu, lane)
				assert_gt(pts.size(), 2, "a link runs door, street, door")
				# every point between the two doors is on the netrun street: a lot of it (moved lane BU across the road)
				for k in range(1, pts.size() - 1):
					var lp: Vector2 = CityIsoCamera.world_to_lot(_cfg, pts[k])
					var near := INF
					for q in poly:
						near = minf(near, q.distance_to(lp))
					assert_lt(near, lane / _cfg.lot_bu + 0.01, "seed %d link %d-%d point %d lies on a netrun street lot" % [s, n.id, l, k])
					assert_almost_eq(pts[k].y, m.ground_at(lp) + _cfg.zr_link_lift_bu, 0.6, "on the road")
				# the ends are the rooms' doors
				var da: Vector2 = BStreetRooms.door_of(_cfg, recs[n.id])
				var db: Vector2 = BStreetRooms.door_of(_cfg, recs[l])
				assert_almost_eq(Vector2(pts[0].x, pts[0].z).distance_to(da), 0.0, 0.01, "starts at the room's door")
				assert_almost_eq(Vector2(pts[pts.size() - 1].x, pts[pts.size() - 1].z).distance_to(db), 0.0, 0.01, "ends at the next room's door")
				checked += 1
		assert_gt(checked, 10, "seed %d: links checked" % s)
		assert_false(lots.is_empty(), "the netrun street has lots")


func test_the_sign_pool_is_curated_config_with_no_generic_legacy_word() -> void:
	var cfg: CityConfig = CityView3D.CONFIG
	var words: PackedStringArray = cfg.zr_sign_words
	assert_gt(words.size(), 30, "a varied pool (content/config/city_config.tres)")
	var seen: Dictionary = {}
	for w in words:
		assert_false(seen.has(w), "%s once" % w)
		seen[w] = true
		assert_false(CityStreetPlan.LEGACY_WORDS.has(w), "%s is not one of the withdrawn generic words" % w)
		assert_ne(w, "MAINFRAME", "MAINFRAME is never a generic sign (B-107: the real shop, Rebel Cell territory only)")
		for corp in OTHER_CORPS:
			assert_false(w.contains(corp), "%s names no corp but Solace" % w)
		for ch in w:
			assert_true(CityStreetPlan.GLYPHS.has(ch), "%s draws in the sign font" % w)
	var drawn: Dictionary = {}
	for k in 400:
		for e in 4:
			var t: String = CityStreetPlan.fascia_text(k * 37 + 11, e, k % 5, cfg)
			assert_false(CityStreetPlan.LEGACY_WORDS.has(t), "fascia text %s is not a withdrawn word" % t)
			assert_true(words.has(t), "fascia text comes from the pool")
			drawn[t] = true
			var fit: String = CityStreetPlan.fit_text(cfg, k, e, 0, 0.1, 2.0)
			assert_true(fit == "" or (words.has(fit) and CityStreetPlan.text_width(fit, 0.1) <= 2.0), "a fitted word is whole, never cut short")
	assert_gt(drawn.size(), 25, "the street shows the pool's variety")
	for w in cfg.zr_sign_small:
		assert_false(CityStreetPlan.LEGACY_WORDS.has(w))


func test_the_mainframe_sign_hangs_only_in_rebel_cell_territory() -> void:
	var home: StringName = BCityConfigData.shipped().home_territory
	assert_eq(home, &"rebel_cell")
	assert_true(BStreetRooms.mainframe_sign(StreetNodeState.T_SHOP, home, home), "a MAINFRAME room in Rebel Cell territory: the sign")
	assert_false(BStreetRooms.mainframe_sign(StreetNodeState.T_SHOP, &"solace", home), "in Solace territory: the 3D room, no sign")
	assert_false(BStreetRooms.mainframe_sign(StreetNodeState.T_SHOP, &"", home), "no territory: no sign")
	assert_false(BStreetRooms.mainframe_sign(StreetNodeState.T_FIGHT, home, home), "only the MAINFRAME shop carries it")
	assert_eq(BStreetRooms.kit_kind(StreetNodeState.T_SHOP), "mainframe", "the shop keeps its 3D MAINFRAME room either way")


func test_room_kits_by_type_and_the_open_top_for_underground() -> void:
	assert_eq(BStreetRooms.kit_kind(StreetNodeState.T_FIGHT), "router")
	assert_eq(BStreetRooms.kit_kind(StreetNodeState.T_ELITE), "router")
	assert_eq(BStreetRooms.kit_kind(StreetNodeState.T_EVENT), "terminal")
	assert_eq(BStreetRooms.kit_kind(StreetNodeState.T_RACK), "server_rack")
	for e: Dictionary in _boxed_rooms().slice(0, 12):
		var box: Dictionary = (e["rec"] as Dictionary)["box"]
		var room: Dictionary = BStreetRooms.kit_room(box)
		var fr: Dictionary = StreetRoomKit.frame_of(room)
		assert_false(fr.is_empty(), "the box is a room kit frame")
		assert_almost_eq(float(fr["width"]), (box["half"] as Vector3).x * 2.0, 0.01, "as wide as the box")
		assert_almost_eq(float(fr["depth"]), (box["half"] as Vector3).z * 2.0, 0.01, "as deep as the box")
		var col := Color(0.5, 0.5, 0.5)
		var shut: ArrayMesh = StreetRoomKit.build_mesh(room, "router", false, col, StreetRouteConfigData.shipped().rooms)
		var open: ArrayMesh = StreetRoomKit.build_mesh(room, "router", false, col, StreetRouteConfigData.shipped().rooms, false)
		var nv := func(mm: ArrayMesh) -> int: return (mm.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		assert_eq(nv.call(shut) - nv.call(open), 6, "no ceiling: one quad less (seen from above grade)")


func test_the_box_is_deterministic() -> void:
	var a := _boxed_rooms()
	var b := _boxed_rooms(true)
	assert_eq(a.size(), b.size())
	for i in a.size():
		assert_eq(((a[i]["rec"] as Dictionary)["box"] as Dictionary)["centre"], ((b[i]["rec"] as Dictionary)["box"] as Dictionary)["centre"])


func test_the_walkway_runs_from_door_to_door_and_its_stair_holds_the_pitch() -> void:
	var rooms: Array[Dictionary] = []
	for r: Dictionary in _boxed_rooms():
		if not bool((r["rec"] as Dictionary)["underground"]):
			rooms.append(r)
	assert_gt(rooms.size(), 1)
	var checked := 0
	for i in range(1, rooms.size()):
		var a: Dictionary = (rooms[i - 1]["rec"] as Dictionary)["box"]
		var b: Dictionary = (rooms[i]["rec"] as Dictionary)["box"]
		if a.is_empty() or b.is_empty():
			continue
		var p: PackedVector3Array = BStreetRooms.walk_path(_cfg, a, b)
		assert_eq(p.size(), 3)
		assert_almost_eq(p[0].y, float(a["base"]), 0.001, "starts at A's floor")
		assert_almost_eq(p[2].y, float(b["base"]), 0.001, "ends at B's floor")
		assert_almost_eq(p[1].y, p[0].y, 0.001, "the gallery is level")
		var run: float = absf(Vector2(p[2].x - p[1].x, p[2].z - p[1].z).dot(a["s"]))  # along the frontage (a step across it is the landing)
		var rise: float = absf(p[2].y - p[1].y)
		if run > 0.001 and rise > 0.001:
			assert_true(rad_to_deg(atan2(rise, run)) >= _cfg.zr_stair_deg - 0.01, "the stair is no shallower than zr_stair_deg")
		assert_eq(p, BStreetRooms.walk_path(_cfg, a, b), "pure")
		checked += 1
	assert_gt(checked, 0)
	assert_eq(BStreetRooms.walk_path(_cfg, {}, {}).size(), 0)


func test_the_shop_band_faces_the_street_inside_its_wall_with_a_palette_colour() -> void:
	var fronts: Array[Dictionary] = []
	for r: Dictionary in _boxed_rooms():
		var host: Array = r["host"]
		if host.is_empty():
			continue
		var rec: Dictionary = r["rec"]
		var sw: Vector3 = CityIsoCamera.lot_to_world(_cfg, Vector2(rec.get("street", rec["lot"])) + Vector2(0.5, 0.5))
		fronts.append({"key": fronts.size(), "poly": host[0], "base": float(r["ground"]), "street": Vector2(sw.x, sw.z)})
	var shops: Array[Dictionary] = BStreetRooms.shop_fronts(_cfg, fronts)
	assert_gt(shops.size(), 0)
	for sh: Dictionary in shops:
		var a: Vector2 = sh["a"]
		var b: Vector2 = sh["b"]
		assert_true(a.distance_to(b) >= _cfg.zr_sb_min_bu - 0.001, "no storefront under zr_sb_min_bu")
		assert_almost_eq((sh["n"] as Vector2).length(), 1.0, 0.001)
		assert_almost_eq((b - a).dot(sh["n"]), 0.0, 0.01, "the normal is across the wall")
		assert_between(int(sh["col"]), 0, _cfg.zr_sb_cols.size() - 1)
	assert_eq(shops, BStreetRooms.shop_fronts(_cfg, fronts), "pure")


func test_the_plate_camera_and_the_section_follow_config() -> void:
	var look := Vector2(0, -1)
	var mid := Vector2(7, -36)
	var cam: CityIsoCamera = BStreetStage.plate_cam(_cfg, mid, look, Vector2(1920, 1080))
	assert_almost_eq(cam.pitch_deg, _cfg.zr_net_pitch_deg, 0.0001)
	assert_almost_eq(cam.fov_deg, _cfg.zr_net_fov_h_deg, 0.0001)
	assert_almost_eq(cam.shift_y, 0.0, 0.0001)
	var sec: Dictionary = BStreetStage.section_of(_cfg, cam, mid, Vector2(1, 0), look, Callable())
	assert_almost_eq(float(sec["depth"]), _cfg.zr_net_section_depth_bu, 0.0001)
	assert_almost_eq((sec["a"] as Vector2).distance_to(sec["b"]), _cfg.zr_net_frame_w_bu * _cfg.zr_net_section_len_k, 0.01)
	assert_true(float(sec["width"]) >= _cfg.lot_bu, "reaches at least a lot toward the camera")
	assert_almost_eq(((sec["b"] as Vector2) - (sec["a"] as Vector2)).dot(sec["look"]), 0.0, 0.01, "the cut runs along the street")


func test_under_kind_maps_to_a_room_kit_kind() -> void:
	# art owns build's under_kind -> room kit mapping (RC3 street_run underground rooms): every kind build names has a kit
	for uk: String in ["basement", "subway", "utility", "plaza"]:
		assert_true(_cfg.zr_net_under_kits.has(uk), "under_kind %s mapped" % uk)
		assert_true(StreetRoomKit.KINDS.has(String(_cfg.zr_net_under_kits.get(uk, ""))), "under_kind %s -> a StreetRoomKit kind" % uk)
