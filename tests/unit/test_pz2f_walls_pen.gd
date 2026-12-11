extends GutTest
## PZ2F (PZ2 plan S6-S7, behind zr_pz2_on): on the netrun lot each room's wall plug dissolves (one shared material, an
## instance `open`), staggered from the street's start to its boss, its share kept over window rebuilds; the pen, the room
## outlines and the stickers come from the camera projection the hover / click rects use (the outlines ARE the rects), the
## pen stops at the outlines (NB1W 2.1), and they are laid again for each framing (overview -> focus -> next focus).

const CAMPAIGN := 7
const VIEW := Vector2(1920, 1080)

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
	_bm = BCitySource.map_for(_c, _cs, BCampaignSession.TIERS, null, 1)
	_m = CityModel.shared(_cfg, _cs)
	_kit = load(NetrunKitDef.CONTENT_PATH) as NetrunKitDef
	_def = CityNetrunLot.game_def()


## The first street (from site `i` on) with a final-stretch lot: [lot, run, street].
func _street(i: int) -> Array:
	for k in 12:
		var site: Dictionary = _c.sites[(i + k) % _c.sites.size()]
		var s: StreetState = StreetGenerator.generate(int(site["seed"]), 2, StreetGenerator.options(0, false), TakeoverContent.shared())
		var run: Dictionary = _bm.street_run(String(site["id"]), s)
		if run.is_empty() or not run.has("columns"):
			continue
		var recs: Dictionary = {}
		for nd in s.nodes():
			recs[nd.id] = _bm.room_lot(String(site["id"]), s, nd.id)
		var lot: Dictionary = NetrunLotSlice.from_run(_cfg, _kit, _def, run, s, recs, _m, _cs)
		if not lot.is_empty():
			return [lot, run, s]
	return []


func test_wall_open_staggers_start_to_boss() -> void:
	var w: float = 0.45
	assert_eq(CityNetrunLot.wall_open(0.0, 0.0, w), 0.0, "sealed at the start")
	assert_eq(CityNetrunLot.wall_open(1.0, 1.0, w), 1.0, "the boss open at the end")
	assert_eq(CityNetrunLot.wall_open(1.0 - w, 1.0, w), 0.0, "the boss starts last")
	assert_gt(CityNetrunLot.wall_open(0.3, 0.0, w), CityNetrunLot.wall_open(0.3, 0.5, w), "the street's start first")
	assert_eq(CityNetrunLot.wall_open(0.5, 0.2, 1.0), 0.5, "window 1: all at once")


func test_plug_faces_on_the_facade_and_the_section_plane() -> void:
	var up: Dictionary = CityNetrunLot.plug_face(_def.dims, {"x0": 1.0, "x1": 10.0, "y0": 3.0, "y1": 7.8, "up": true})
	assert_eq(float(up["z"]), 0.0, "above grade: the facade line")
	assert_eq(up["rect"], Rect2(1.0, 3.0, 9.0, 4.8))
	var dn: Dictionary = CityNetrunLot.plug_face(_def.dims, {"x0": 1.0, "x1": 10.0, "y0": -9.0, "y1": -4.2, "up": false})
	assert_eq(float(dn["z"]), float(_def.dims.get("cut_z", 10.0)), "under grade: the section plane")
	assert_true((dn["rect"] as Rect2).encloses(Rect2(1.0, -9.0, 9.0, 4.8)), "the section's void, grown by the wall / slab")


func test_plugs_one_shared_material_seal_open_and_survive_a_rebuild() -> void:
	var st: Array = _street(0)
	assert_false(st.is_empty(), "a final-stretch street")
	if st.is_empty():
		return
	var lot := CityNetrunLot.new()
	lot.build(null, st[0], _def, (st[1] as Dictionary)["columns"], "over")
	var win_rooms: Array = (NetrunLotSlice.window(st[0]["slice"], lot.win.x, lot.win.y).get("rooms", []) as Array)
	assert_eq(lot.plugs.size(), win_rooms.size(), "one plug per room in the window")
	var mats: Dictionary = {}
	for id: Variant in lot.plugs:
		mats[(lot.plugs[id] as MeshInstance3D).material_override] = true
	assert_eq(mats.size(), 1, "one shared material (PLU1)")
	lot.set_ranks(NetrunLotMarks.ranks_of(st[2]))
	lot.set_walls(0.0)
	for id: Variant in lot.plugs:
		assert_eq(lot.wall_of(int(id)), 0.0, "sealed")
		assert_true((lot.plugs[id] as MeshInstance3D).visible)
	lot.set_walls(0.5)
	var by_rank: Dictionary = NetrunLotMarks.ranks_of(st[2])
	for a: Variant in lot.plugs:
		for b: Variant in lot.plugs:
			if float(by_rank.get(a, 0.0)) < float(by_rank.get(b, 0.0)):
				assert_true(lot.wall_of(int(a)) >= lot.wall_of(int(b)), "start before boss (%s, %s)" % [a, b])
	lot.set_walls(1.0)
	for id: Variant in lot.plugs:
		assert_eq(lot.wall_of(int(id)), 1.0, "open")
		assert_false((lot.plugs[id] as MeshInstance3D).visible, "an open plug draws nothing")
	lot.set_walls(0.0)
	lot.set_window(CityNetrunLot.focus_cols(_cfg, lot.spans.size(), 0), "focus")
	assert_false(lot.plugs.is_empty())
	for id: Variant in lot.plugs:
		assert_eq(lot.wall_of(int(id)), 0.0, "the new window's plugs take the walls' share")
	lot.free()


func _rects(lot: Dictionary, s: StreetState, cam: CityIsoCamera) -> Dictionary:
	var ups: Dictionary = {}
	for r0: Dictionary in (lot["slice"] as Dictionary).get("rooms", []):
		ups[int(r0["id"])] = r0
	var out: Dictionary = {}
	var ex: Dictionary = lot["expect"]
	for nd in s.nodes():
		if ex.has(nd.id):
			out[nd.id] = NetrunLotMarks.face_rect(lot["frame"], ex[nd.id], NetrunLotMarks.face_z(_def.dims, ups.get(nd.id, {"up": true})), cam.project)
	return out


func test_pen_and_stickers_ride_the_projection_and_stop_at_the_outlines() -> void:
	var st: Array = _street(3)
	assert_false(st.is_empty())
	if st.is_empty():
		return
	var lot: Dictionary = st[0]
	var s: StreetState = st[2]
	var f: NetrunLotFrame = lot["frame"]
	var sp: Array[Vector2] = []
	sp.assign(lot["spans"])
	var rooms: Array = (lot["slice"] as Dictionary).get("rooms", [])
	var screen := Rect2(Vector2.ZERO, VIEW)
	var gap: float = NetrunDioramaBridge.m(float((_def.dims.get("bridge", {}) as Dictionary).get("gap_px", 120.0)), _kit)
	var prev: Dictionary = {}
	var prev_t := Vector3.INF
	for cam: CityIsoCamera in [CityNetrunLot.overview_cam(_cfg, f, rooms, sp, VIEW), CityNetrunLot.focus_cam(_cfg, f, rooms, sp, 0, VIEW),
			CityNetrunLot.focus_cam(_cfg, f, rooms, sp, sp.size() - 1, VIEW)]:
		var rects: Dictionary = _rects(lot, s, cam)
		var d: Dictionary = NetrunLotMarks.lay_of(s, lot["slice"], _def.dims, gap, f, cam.project, rects, screen)
		# the outlines are the hover / click rects
		for o: Dictionary in d["outlines"]:
			assert_eq(o["rect"], rects[int(o["id"])], "outline %d = its hit rect" % int(o["id"]))
		assert_false((d["outlines"] as Array).is_empty(), "SMALL1 (S1): the rooms are outlined at every landing (overview and both focuses)")
		assert_false((d["routes"] as Array).is_empty(), "the pen's links")
		# NB1W 2.1: the pen (clipped by the overlay at the outlines) never runs inside a room
		var holes: Array[Rect2] = []
		for o2: Dictionary in d["outlines"]:
			holes.append((o2["rect"] as Rect2).grow(GreasePencilMark.stroke_width() * 0.8))
		for rt: Dictionary in d["routes"]:
			for piece: PackedVector2Array in NetrunN3dMarks.clip_out(rt["pts"], holes):
				for p: Vector2 in piece:
					for h: Rect2 in holes:
						assert_false(h.grow(-2.0).has_point(p), "a pen point inside a room")
		# stickers: YOU / the next rooms' picks on their own rects
		for t: Dictionary in d["tags"]:
			assert_true(rects.has(int(t["id"])))
			assert_eq(t["room"], rects[int(t["id"])])
		if not prev.is_empty() and not cam.target.is_equal_approx(prev_t):
			assert_ne(rects, prev, "laid again for the new framing")
		prev = rects
		prev_t = cam.target
	var picks: int = 0
	var ov: CityIsoCamera = CityNetrunLot.overview_cam(_cfg, f, rooms, sp, VIEW)
	var d2: Dictionary = NetrunLotMarks.lay_of(s, lot["slice"], _def.dims, gap, f, ov.project, _rects(lot, s, ov), screen)
	for t2: Dictionary in d2["tags"]:
		if String(t2["kind"]) == "pick":
			picks += 1
	assert_eq(picks, s.next_nodes().size(), "a pick sticker on every next room (overview)")
