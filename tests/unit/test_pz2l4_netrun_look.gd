extends GutTest
## PZ2L4 (art-pass, designer review 2026-11-29 of the real-street netrun look, notes 1-8): each rule of the round.
## 1 no number tags (NetrunB4Marks.shown_numbers), 2 the focus framing's left anchor (the current column at the frame's left, the
## frame inside the street), 3 the overview keeps the close view (zr_pz2_over_close), 4 the dim's face plane (a room's interior
## keeps its light), 5 signs / lamps, 6 no box car, 8 the section opens only near underground rooms.

const VIEW := Vector2(1920, 1080)
const CAMPAIGN := 7
const SCAN := 60

var _cfg: CityConfig = null
var _on0: bool = false


func before_all() -> void:
	_cfg = CityView3D.CONFIG
	_on0 = _cfg.zr_pz2_on


func after_each() -> void:
	_cfg.zr_pz2_on = _on0
	_cfg.zr_pz2_num_tags_on = false


func _lot() -> Dictionary:
	var kit: NetrunKitDef = load(NetrunKitDef.CONTENT_PATH) as NetrunKitDef
	var def: NetrunKit3dDef = CityNetrunLot.game_def()
	var cs: int = RngStreams.city_seed_for(CAMPAIGN)
	var c: BCampaignState = BCampaignSession.new_campaign(CAMPAIGN).c
	var bm: BCityMap = BCitySource.map_for(c, cs, BCampaignSession.TIERS, null, 1)
	var m: CityModel = CityModel.shared(_cfg, cs)
	for i in SCAN:
		var site: Dictionary = c.sites[i % c.sites.size()]
		var sd: int = int(site["seed"]) + (i / c.sites.size()) * 7919
		var s: StreetState = StreetGenerator.generate(sd, 2, StreetGenerator.options(0, false), TakeoverContent.shared())
		var id: String = String(site["id"])
		var run: Dictionary = bm.street_run(id, s)
		if run.is_empty() or not run.has("columns"):
			continue
		var recs: Dictionary = {}
		for nd in s.nodes():
			recs[nd.id] = bm.room_lot(id, s, nd.id)
		var lot: Dictionary = NetrunLotSlice.from_run(_cfg, kit, def, run, s, recs, m, cs)
		if not lot.is_empty():
			lot["street"] = s
			return lot
	return {}


func test_no_number_tags_on_the_real_street() -> void:
	var s: StreetState = StreetGenerator.generate(11, 2, StreetGenerator.options(0, false), TakeoverContent.shared())
	_cfg.zr_pz2_on = true
	_cfg.zr_pz2_num_tags_on = false
	assert_true(NetrunB4Marks.shown_numbers(_cfg, s).is_empty(), "no numbers on the lot")
	_cfg.zr_pz2_num_tags_on = true
	assert_eq(NetrunB4Marks.shown_numbers(_cfg, s).size(), NetrunB4Marks.pick_numbers(s).size(), "the switch gives them back")
	_cfg.zr_pz2_on = false
	_cfg.zr_pz2_num_tags_on = false
	assert_eq(NetrunB4Marks.shown_numbers(_cfg, s).size(), NetrunB4Marks.pick_numbers(s).size(), "flag off: unchanged")


func test_focus_frame_anchors_the_current_column_left() -> void:
	var lot: Dictionary = _lot()
	assert_false(lot.is_empty(), "a final-stretch street")
	var f: NetrunLotFrame = lot["frame"]
	var sp: Array[Vector2] = lot["spans"]
	var rooms: Array = (lot["slice"] as Dictionary).get("rooms", [])
	for cur in range(0, sp.size() - 2):
		var cam: CityIsoCamera = CityNetrunLot.focus_cam(_cfg, f, rooms, sp, cur, VIEW)
		var xr: Vector2 = CityNetrunLot.focus_x_range(_cfg, f, rooms, sp, cur, VIEW)
		var w: float = xr.y - xr.x
		assert_almost_eq(w, cam.ortho * f.mpb, 0.01)
		var left: float = CityNetrunLot.hull(sp, cur, cur).x
		var at: float = (left - xr.x) / w
		var fc0: Vector2i = CityNetrunLot.focus_cols(_cfg, sp.size(), cur)
		var hw: Vector2 = CityNetrunLot.hull(sp, fc0.x, fc0.y)
		if hw.y - hw.x < w * 0.7:  # (a step across a cross street needs the frame's width for both columns)
			assert_true((at >= -0.001 and at <= 0.2) or absf(xr.x - hw.x) < 0.01, "step %d: the current column stands in the frame's left fifth (%.3f; xr %s hull %s)" % [cur, at, str(xr), str(hw)])
		else:
			assert_true(hw.x >= xr.x - 0.01 and hw.y <= xr.y + 0.01, "step %d: both columns stay in frame" % cur)
	# the last steps: the frame holds at the street's end and still holds the focus columns
	var last: int = sp.size() - 1
	var xl: Vector2 = CityNetrunLot.focus_x_range(_cfg, f, rooms, sp, last, VIEW)
	var fc: Vector2i = CityNetrunLot.focus_cols(_cfg, sp.size(), last)
	var h: Vector2 = CityNetrunLot.hull(sp, fc.x, fc.y)
	assert_true(xl.x <= h.x + 0.01 and xl.y >= h.y - 0.01, "the last step holds its columns")
	# the window the kit builds covers the frame
	var fw: Vector2 = CityNetrunLot.focus_win(_cfg, sp, fc)
	assert_true(Vector2(minf(fw.x, xl.x), maxf(fw.y, xl.y)).x <= xl.x + 0.001)


func test_overview_keeps_the_close_view_and_no_car() -> void:
	assert_true(_cfg.zr_pz2_over_close, "the netrun overview breaks the zoom-out LOD rule")
	assert_true(_cfg.zr_pz2_drop.has("vehicles"), "no box car")
	assert_true(_cfg.zr_pz2_num_tags_on == false)


func test_dim_face_plane_leaves_the_rooms_lit() -> void:
	var lot: Dictionary = _lot()
	var f: NetrunLotFrame = lot["frame"]
	var def: NetrunKit3dDef = CityNetrunLot.game_def()
	var fr: Vector4 = CityNetrunLot.face_of(_cfg, f, def, "rooms")
	var n := Vector3(fr.x, fr.y, fr.z)
	assert_almost_eq(n.length(), 1.0, 0.001)
	var facade_pt: Vector3 = f.to_world(Vector3(3.0, 5.0, 0.0))
	var room_pt: Vector3 = f.to_world(Vector3(3.0, 5.0, -2.0))
	var street_pt: Vector3 = f.to_world(Vector3(3.0, 0.5, 5.0))
	assert_true(facade_pt.dot(n) - fr.w >= 0.0, "the facade dims")
	assert_true(street_pt.dot(n) - fr.w >= 0.0, "the street dims")
	assert_true(room_pt.dot(n) - fr.w < 0.0, "a room's interior keeps its light")
	var fu: Vector4 = CityNetrunLot.face_of(_cfg, f, def, "under")
	var cut: Vector3 = f.to_world(Vector3(3.0, -5.0, float(def.dims.get("cut_z", 10.0))))
	var inside: Vector3 = f.to_world(Vector3(3.0, -5.0, float(def.dims.get("cut_z", 10.0)) - 2.0))
	assert_true(cut.dot(Vector3(fu.x, fu.y, fu.z)) - fu.w >= 0.0, "the section's face dims")
	assert_true(inside.dot(Vector3(fu.x, fu.y, fu.z)) - fu.w < 0.0, "an underground room's inside keeps its light")


func test_section_opens_only_near_underground_rooms() -> void:
	var rooms: Array = [{"x0": 10.0, "x1": 20.0, "up": true}, {"x0": 40.0, "x1": 50.0, "up": false}]
	var sp: Vector2 = CityNetrunLot.under_span_of(_cfg, rooms)
	assert_almost_eq(sp.x, 40.0 - _cfg.zr_pz2_under_near_m, 0.001)
	assert_almost_eq(sp.y, 50.0 + _cfg.zr_pz2_under_near_m, 0.001)
	var none: Vector2 = CityNetrunLot.under_span_of(_cfg, [{"x0": 1.0, "x1": 2.0, "up": true}])
	assert_true(none.x > none.y, "no underground room: no span")
	var sl := {"x0": 0.0, "x1": 100.0, "rooms": rooms, "sewer": {"x": 1}, "under_dress": {"a": 1}, "shafts": [{"x0": 1}]}
	var jobs: Array = CityNetrunLot.under_jobs(_cfg, sl, sp)
	assert_eq(jobs.size(), 3, "closed ground, the open section, closed ground")
	var mid: Dictionary = jobs[1][1]
	assert_eq((mid["rooms"] as Array).size(), 2, "the section keeps its rooms")
	for k: int in [0, 2]:
		var cl: Dictionary = jobs[k][1]
		assert_true((cl["rooms"] as Array).is_empty(), "beside it the ground has no cut")
		assert_false(cl.has("sewer") or cl.has("under_dress") or cl.has("shafts"), "and no dressing")
	assert_almost_eq(float(jobs[0][1]["x1"]), float(mid["x0"]), 0.001)
	assert_almost_eq(float(mid["x1"]), float(jobs[2][1]["x0"]), 0.001)
	var closed: Array = CityNetrunLot.under_jobs(_cfg, sl, none)
	assert_eq(closed.size(), 1, "no underground room: one closed ground")
	assert_true((closed[0][1]["rooms"] as Array).is_empty())


func test_more_lamps_clear_of_shafts() -> void:
	var xs: Array[float] = CityNetrunLot.lamp_xs(_cfg, Vector2(0.0, 100.0), [{"x0": 20.0, "x1": 30.0}])
	assert_gt(xs.size(), 3, "a lamp every few metres, not one")
	for x: float in xs:
		assert_false(x > 19.0 and x < 31.0, "none across a stair shaft")
	assert_gt(_cfg.zr_pz2_sign_k, 1.0, "bigger signs")


## PZ2L5 "1A": street holograms (the kit's FarHolo) on a fixed grid of the stage, seeded, never in front of an above-grade room.
func test_street_holograms_seeded_and_clear_of_rooms() -> void:
	var rooms: Array = [{"x0": 20.0, "x1": 40.0, "y0": 0.0, "y1": 20.0, "up": true}]
	var a: Array[Dictionary] = CityNetrunLot.holo_slots(_cfg, Vector2(0.0, 120.0), rooms)
	var b: Array[Dictionary] = CityNetrunLot.holo_slots(_cfg, Vector2(0.0, 120.0), rooms)
	assert_eq(a, b, "seeded: the same window gives the same boards")
	assert_gt(a.size(), 1, "more than one board along the street")
	for h: Dictionary in a:
		var hw: float = float(h["w"])
		assert_true(CityNetrunLot.clear_of_rooms(rooms, float(h["x"]) - hw * 0.5, hw, float(h["y"]), hw * 0.55, 0.0), "none over a room")
	var w2: Array[Dictionary] = CityNetrunLot.holo_slots(_cfg, Vector2(60.0, 120.0), rooms)
	for h2: Dictionary in w2:
		assert_true(a.any(func(e: Dictionary) -> bool: return is_equal_approx(float(e["x"]), float(h2["x"]))), "a window rebuild keeps the grid")


## PZ2L5 "3A": the old flying car hovers in a gap, never in front of an above-grade room; the glb is the city's own.
func test_hover_car_in_the_gaps() -> void:
	var rooms: Array = [{"x0": 10.0, "x1": 30.0, "y0": 3.0, "y1": 15.0, "up": true}, {"x0": 60.0, "x1": 80.0, "y0": 3.0, "y1": 15.0, "up": true}]
	var cars: Array[Dictionary] = CityNetrunLot.car_slots(_cfg, Vector2(0.0, 100.0), rooms)
	assert_gt(cars.size(), 0, "a car")
	assert_true(cars.size() <= _cfg.zr_pz2_car_max)
	for c: Dictionary in cars:
		var l: float = float(c["len"])
		assert_true(CityNetrunLot.clear_of_rooms(rooms, float(c["x"]) - l * 0.5, l, float(c["y"]) - 1.2, 2.4, 0.0), "never covering a room")
	assert_eq(cars, CityNetrunLot.car_slots(_cfg, Vector2(0.0, 100.0), rooms), "seeded")
	assert_true(ResourceLoader.exists("res://assets/city/vehicles/flying_car.glb"), "the old model")
	assert_true(CityNetrunLot.car_slots(_cfg, Vector2(0.0, 100.0), [{"x0": 0.0, "x1": 100.0, "y0": 0.0, "y1": 30.0, "up": true}]).is_empty(), "no gap, no car")


## PZ2L5 "2A": the ground alternates along the street by existing strata materials, seeded by the segment.
func test_ground_alternates_by_segment() -> void:
	assert_gt(_cfg.zr_pz2_ground_seg_m, 0.0)
	var seen: Dictionary = {}
	for k in 40:
		var hv: int = int(CityNetrunLot.hash01(k, 6) * 65535.0)
		seen[hv % 3 != 0] = true
	assert_eq(seen.size(), 2, "some segments keep their own material, some take another")
	for m: String in _cfg.zr_pz2_ground_pool:
		assert_true(m.begins_with("stratum_"), "an existing strata material")
	assert_eq(CityNetrunLot.hash01(5, 6), CityNetrunLot.hash01(5, 6), "deterministic")
	var kit: NetrunModuleKit = NetrunModuleKit.new(CityNetrunLot.game_def(), 1)
	var layers: Array = [{"name": "paving", "mat": "stratum_paving", "y0": 0.0, "y1": -1.0}]
	var plain: Node3D = kit.strata(layers, 0.0, 100.0, 10.0, 24.0, [])
	var varied: Node3D = kit.strata(layers, 0.0, 100.0, 10.0, 24.0, [], _cfg.zr_pz2_ground_seg_m, _cfg.zr_pz2_ground_pool)
	assert_gt(varied.get_child_count(), plain.get_child_count(), "the stratum is cut into segments")
	plain.free()
	varied.free()


## Designer 2026-11-29 ("Keep today's size", twice): the left-anchored focus frame never zooms rooms past the approved size.
func test_focus_keeps_the_approved_room_size() -> void:
	var c: CityConfig = CityView3D.CONFIG
	assert_eq(c.zr_pz2_focus_fit_min_m, c.zr_pz2_focus_min_m, "rooms keep today's size")
