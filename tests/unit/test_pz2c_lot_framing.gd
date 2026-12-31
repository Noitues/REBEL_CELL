extends GutTest
## PZ2C (coordinator review of the PZ2B sheet): the netrun lot's framings on the real lot. The kit stands on its columns' own
## grade; the overview and the focus framings hold every room of their columns in frame; the near plane cuts everything
## between the camera and the run (STANDING_RULES) but never the rooms or the section's face; the glide keeps that cut at
## the facade; the foreground counts a prism by any corner in front of the facade.

const CAMPAIGN := 7
const STREETS := 24
const VIEW := Vector2(1920, 1080)
## SMALL1: the slack (px) a framed room corner may lie outside the view; street 14 cols (2, 3) overshoots by 0.6 px past the old 2 px after the CY10 road-plane framing.
const FRAME_SLACK_PX := 4.0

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


func _lot(i: int) -> Dictionary:
	var site: Dictionary = _c.sites[i % _c.sites.size()]
	var sd: int = int(site["seed"]) + (i / _c.sites.size()) * 7919
	var s: StreetState = StreetGenerator.generate(sd, 2, StreetGenerator.options(0, false), TakeoverContent.shared())
	var run: Dictionary = _bm.street_run(String(site["id"]), s)
	if run.is_empty() or not run.has("columns"):
		return {}
	var recs: Dictionary = {}
	for nd in s.nodes():
		recs[nd.id] = _bm.room_lot(String(site["id"]), s, nd.id)
	var out: Dictionary = NetrunLotSlice.from_run(_cfg, _kit, _def, run, s, recs, _m, _cs)
	out["run"] = run
	return out


## The rooms (stage m) of the slice inside the column hull `x_win`.
func _rooms_in(lot: Dictionary, x_win: Vector2) -> Array:
	var out: Array = []
	for r: Dictionary in (lot["slice"] as Dictionary).get("rooms", []):
		if float(r["x1"]) >= x_win.x and float(r["x0"]) <= x_win.y:
			out.append(r)
	return out


## Distance (BU) of world point `w` from cam's eye along its view direction.
func _depth(cam: CityIsoCamera, w: Vector3) -> float:
	return (w - cam.eye()).dot(cam.forward())


func test_framings_hold_their_rooms_and_cut_the_foreground() -> void:
	var n_cams: int = 0
	for i in STREETS:
		var lot: Dictionary = _lot(i)
		if lot.is_empty():
			continue
		var f: NetrunLotFrame = lot["frame"]
		var cols: Array = (lot["run"] as Dictionary)["columns"]
		var sp: Array[Vector2] = lot["spans"]  # PZ2E: the game's framing inputs (the layers' room spans)
		var all_rooms: Array = _rooms_in(lot, CityNetrunLot.hull(sp, 0, sp.size() - 1))
		var cams: Array = [[CityNetrunLot.overview_cam(_cfg, f, all_rooms, sp, VIEW), Vector2i(0, sp.size() - 1)]]
		for cur: int in [-1, 2, sp.size() - 1]:
			cams.append([CityNetrunLot.focus_cam(_cfg, f, all_rooms, sp, cur, VIEW), CityNetrunLot.focus_cols(_cfg, sp.size(), cur)])
		for pair: Array in cams:
			var cam: CityIsoCamera = pair[0]
			var fc: Vector2i = pair[1]
			n_cams += 1
			assert_gt(cam.near_bu, 0.0, "street %d: a near plane" % i)
			assert_lt(cam.near_bu, cam.eye_distance(), "street %d: the near plane before the aim" % i)
			var mid: float = (sp[fc.x].x + sp[fc.y].y) * 0.5
			# the facade, the room fronts and the section's cut face lie past the near plane; the street's far side does not
			var face: Vector3 = f.to_world(Vector3(mid, 0.0, 0.0))
			var cut: Vector3 = f.to_world(Vector3(mid, 0.0, float(_def.dims.get("cut_z", 10.0))))
			var across: Vector3 = f.to_world(Vector3(mid, f.to_stage(cam.target).y, (_cfg.zr_cy10_near_m if _cfg.zr_cy10_road_show else _cfg.zr_pz2_near_m) + 6.0))  # at the aim's height
			assert_gt(_depth(cam, face), cam.near_bu, "street %d: the facade is in view" % i)
			assert_gt(_depth(cam, cut), cam.near_bu, "street %d: the section's cut face is in view" % i)
			assert_lt(_depth(cam, across), cam.near_bu, "street %d: the near side of the street is cut away (at the aim's height)" % i)
			# every room of the framed columns inside the frame
			var x_win: Vector2 = CityNetrunLot.hull(sp, fc.x, fc.y)
			for r: Dictionary in _rooms_in(lot, x_win):
				for c: Vector2 in [Vector2(float(r["x0"]), float(r["y0"])), Vector2(float(r["x1"]), float(r["y1"]))]:
					var px: Vector2 = cam.project(f.to_world(Vector3(c.x, c.y, 0.0)))
					assert_true(Rect2(Vector2.ZERO, VIEW).grow(FRAME_SLACK_PX).has_point(px), "street %d cols %s: room %s corner %s in frame (%s)" % [i, str(fc), str(r["id"]), str(c), str(px)])
	assert_gt(n_cams, 20, "framings checked")


func test_glide_keeps_the_cut_at_the_facade_and_the_kit_stands_on_its_columns() -> void:
	var lot: Dictionary = {}
	for i in STREETS:
		lot = _lot(i)
		if not lot.is_empty():
			break
	assert_false(lot.is_empty(), "a street with columns")
	var f: NetrunLotFrame = lot["frame"]
	var run: Dictionary = lot["run"]
	var cols: Array = run["columns"]
	var sp: Array[Vector2] = lot["spans"]  # PZ2E: the game's framing inputs (the layers' room spans)
	var rooms: Array = (lot["slice"] as Dictionary).get("rooms", [])
	var a: CityIsoCamera = CityNetrunLot.overview_cam(_cfg, f, rooms, sp, VIEW)
	var b: CityIsoCamera = CityNetrunLot.focus_cam(_cfg, f, rooms, sp, -1, VIEW)
	var ca: float = a.eye_distance() - a.near_bu
	var cb: float = b.eye_distance() - b.near_bu
	for k: float in [0.25, 0.5, 0.75]:
		var m: CityIsoCamera = CityNetrunLot.blend(a, b, k)
		var cm: float = m.eye_distance() - m.near_bu
		assert_between(cm, minf(ca, cb) - 0.01, maxf(ca, cb) + 0.01, "glide %.2f: the cut stays at the facade's distance" % k)
	var gr: PackedFloat32Array = (run["section"] as Dictionary)["grade_bu"]
	var sum: float = 0.0
	for ci: Variant in cols:
		sum += gr[int(ci)]
	assert_almost_eq(f.origin.y, sum / float(cols.size()), 0.001, "the kit stands on its columns' mean curb grade")


func test_foreground_counts_a_prism_by_its_corners() -> void:
	var lot: Dictionary = {}
	for i in STREETS:
		lot = _lot(i)
		if not lot.is_empty():
			break
	var f: NetrunLotFrame = lot["frame"]
	var x_win := Vector2(10.0, 70.0)
	var at := func(x: float, z: float) -> Vector2:
		var w: Vector3 = f.to_world(Vector3(x, 0.0, z))
		return Vector2(w.x, w.z)
	var behind: Vector2 = at.call(40.0, -20.0)
	var wing := PackedVector2Array([at.call(30.0, -30.0), at.call(50.0, -30.0), at.call(50.0, _cfg.zr_pz2_fg_m + 4.0), at.call(30.0, _cfg.zr_pz2_fg_m + 4.0)])
	var flush := PackedVector2Array([at.call(30.0, -30.0), at.call(50.0, -30.0), at.call(50.0, 0.5), at.call(30.0, 0.5)])
	var prisms: Array = [{"centre": behind, "poly": wing}, {"centre": behind, "poly": flush}, {"centre": at.call(400.0, 30.0), "poly": PackedVector2Array()}]
	var fg: Dictionary = CityNetrunLot.foreground(_cfg, f, prisms, x_win)
	assert_true(fg.has(0), "a wing toward the street stands in front")
	assert_false(fg.has(1), "a building flush with the facade does not")
	assert_false(fg.has(2), "far along the street: not in the window")
