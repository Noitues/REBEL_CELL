extends GutTest
## Art, netrun plate pass 2 (designer: any street can be a netrun street; tall buildings run off the top of the frame, no cut
## and no fade; the camera only has to keep every room node in frame; RC4 puts rooms on the bottom floors of towers): the plate
## camera fitted to the run's rooms (BStreetStage.fit_run_pose / fit_cam) keeps the plate's pitch, lens and yaw, moves only its
## target and distance within config bounds, and holds every room node of the run (box corners and hit rect) inside the view's
## safe rect less the fit margin, at the landing, a mid step and an underground step, for campaigns 1-8 on their own cities.
## The check uses the projection the screen uses: the view's Camera3D (perspective, KEEP_WIDTH, no lens shift), cross-checked
## against CityIsoCamera.project, which the fit uses (the plate camera has no lens shift, so OPEN_ART_ITEMS #3 does not apply).

const Driver := preload("res://tests/helpers/b_flow_driver.gd")
## The netrun screen's view (no class_name): its safe rect and reference size.
const SV := preload("res://scripts/ui/b/b_street_view.gd")
const SEEDS: Array[int] = [1, 2, 3, 4, 5, 6, 7, 8]
## Driver moves per campaign at most while looking for the mid and underground steps.
const MAX_MOVES := 900
## px: how far the view's Camera3D may disagree with CityIsoCamera.project.
const PROJ_TOL := 0.75

var _cfg: CityConfig = null
## Rooms checked on tall buildings (RC4: a room framed below its roof, frame_bu under height_bu).
var _tall: int = 0
## Stacked underground room pairs checked (RC4b: a tier-1 room under the tier-0 room on the same run lot).
var _stacked: int = 0


var _was_pz2_on: bool = true


## PZ2ON: this checks the old street stage (BStreetStage.plate_room over the RC4b run placement); with the netrun lot on (the default since
## PZ2ON) the game frames the lot instead (test_pz2c_lot_framing, test_pz2l_framing), so the flag is off here and restored after.
func before_all() -> void:
	_cfg = CityView3D.CONFIG
	_was_pz2_on = _cfg.zr_pz2_on
	_cfg.zr_pz2_on = false


func after_all() -> void:
	_cfg.zr_pz2_on = _was_pz2_on


## Campaign `s` on its city driven to the map, its first netrun launched on the first site whose street has a run (as the
## capture's --site jump and test_netrun_street_integrated launch it): the session, or null when no site has a run.
func _launch(s: int) -> BCampaignSession:
	var gs := BCampaignSession.new_campaign(s, null, null, BCitySource.maker())
	for i in 400:
		if gs.c.screen == BCampaignState.SCREEN_MAP and not gs.c.sites.is_empty():
			break
		var mv: String = Driver.next_move(gs)
		if mv == "" or not bool(gs.move(mv)["ok"]):
			break
	for site: Dictionary in gs.c.sites:
		site["tries"] = int(site["tries"]) + 1
		gs.c.district = {"site": site["id"], "st": 1, "name": site["name"], "seed": site["seed"], "streetNo": int(site["tries"]) - 1,
			"boss": String(site["id"]) == BCampaignState.HQ, "reclaim": false}
		gs.c.offer = null
		gs.start_street(gs.c.crew[0])
		if not gs.street_run().is_empty():
			return gs
	return null


## The fitted pose of `gs`'s current street as the view makes it (BStreetView._place: fit_run_pose over plate_room) for a
## view `vs` px big: {pose, rooms}.
func _fit(gs: BCampaignSession, m: CityModel, vs: Vector2) -> Dictionary:
	var run: Dictionary = gs.street_run()
	var ground: Callable = m.ground_at
	var s: StreetState = gs.c.street
	var place := func(pose: Dictionary) -> Dictionary:
		var out: Dictionary = {}
		for nd in s.nodes():
			out[nd.id] = BStreetStage.plate_room(_cfg, m, run, pose, gs.room_lot(nd.id), ground)
		return out
	return BStreetStage.fit_run_pose(_cfg, run, vs, SV.safe_rect_of(vs), place, ground)


## The view's own projection: a Camera3D set as CityView3D.set_iso sets it (perspective, horizontal fov, KEEP_WIDTH) in a
## SubViewport `vs` big.
func _screen_cam(vs: Vector2) -> Camera3D:
	var sv := SubViewport.new()
	sv.size = Vector2i(vs)
	sv.disable_3d = false
	var c3 := Camera3D.new()
	c3.keep_aspect = Camera3D.KEEP_WIDTH
	sv.add_child(c3)
	add_child_autofree(sv)
	return c3


## Checks one state: every room node of the run in frame (box corners and hit rect inside the fit's inner rect) under the
## screen's Camera3D, the pitch / lens / yaw the plate's, the distance within bounds. Returns the number of rooms checked.
func _check(tag: String, gs: BCampaignSession, m: CityModel, vs: Vector2, c3: Camera3D) -> int:
	var fit: Dictionary = _fit(gs, m, vs)
	assert_false(fit.is_empty(), "%s: a fitted pose" % tag)
	if fit.is_empty():
		return 0
	var pose: Dictionary = fit["pose"]
	var cam: CityIsoCamera = pose["cam"]
	var plate: CityIsoCamera = BStreetStage.run_pose(_cfg, gs.street_run(), vs, m.ground_at)["cam"]
	assert_almost_eq(cam.pitch_deg, _cfg.zr_net_pitch_deg, 0.0001, "%s: plate pitch" % tag)
	assert_almost_eq(cam.fov_deg, _cfg.zr_net_fov_h_deg, 0.0001, "%s: plate lens" % tag)
	assert_almost_eq(cam.yaw_deg, plate.yaw_deg, 0.0001, "%s: plate yaw" % tag)
	assert_almost_eq(cam.shift_y, 0.0, 0.0001, "%s: no lens shift" % tag)
	assert_between(cam.ortho / plate.ortho, 1.0 - 0.0001, _cfg.zr_net_fit_dist_max_k + 0.0001, "%s: distance within bounds" % tag)
	c3.fov = cam.fov_deg
	c3.near = cam.near_bu if cam.near_bu > 0.0 else 1.0
	c3.global_transform = cam.transform()
	var inner: Rect2 = BStreetStage.fit_inner(_cfg, SV.safe_rect_of(vs)).grow(0.5)
	var n := 0
	var slot_rects: Dictionary = {}
	var slot_x: Dictionary = {}
	var ids: Array = (fit["rooms"] as Dictionary).keys()
	IdSort.sort_ids(ids)
	for id in ids:
		var rec: Dictionary = fit["rooms"][id]
		if rec.is_empty() or (rec.get("box", {}) as Dictionary).is_empty():
			continue
		n += 1
		if bool(rec.get("building", false)) and float(rec.get("height_bu", 0.0)) > float(rec.get("frame_bu", INF)) + 0.01:
			_tall += 1  # RC4: a room on a tower's bottom storeys, the tower running off the top
		for w: Vector3 in BStreetRooms.corners(rec["box"]):
			assert_false(c3.is_position_behind(w), "%s: room %d in front of the eye" % [tag, int(id)])
			var p: Vector2 = c3.unproject_position(w)
			assert_lt(p.distance_to(cam.project(w)), PROJ_TOL, "%s: the screen camera agrees with project" % tag)
			assert_true(inner.has_point(p), "%s: room %d corner %s in frame %s" % [tag, int(id), str(p), str(inner)])
		var hr: Rect2 = BStreetStage.pose_room_rect(_cfg, cam, rec, m.ground_at, func(w: Vector3) -> Vector2: return c3.unproject_position(w))
		assert_true(inner.encloses(hr), "%s: room %d hit rect %s in frame" % [tag, int(id), str(hr)])
		if BStreetStage.plate_level(rec) == "slot":
			slot_rects[int(id)] = hr
			slot_x[int(id)] = Vector2(float(rec.get("x_along_bu", 0.0)), float(int(rec.get("tier", 0))))
	# RC4b (the lower tier is the main stage; stacked tier 0 / tier 1 rooms on one lot): every two section-slot rooms are distinct
	# selectable nodes, their hit rects never overlap
	var sids: Array = slot_rects.keys()
	IdSort.sort_ids(sids)
	for i in sids.size():
		for j in range(i + 1, sids.size()):
			var xa: Vector2 = slot_x[sids[i]]
			var xb: Vector2 = slot_x[sids[j]]
			if absf(xa.x - xb.x) < 0.01 and xa.y != xb.y:
				_stacked += 1  # stacked: tier 0 and tier 1 on one run lot
			var a: Rect2 = slot_rects[sids[i]]
			var b: Rect2 = slot_rects[sids[j]]
			assert_false(a.intersects(b), "%s: slot rooms %d and %d overlap on screen (%s, %s)" % [tag, int(sids[i]), int(sids[j]), str(a), str(b)])
	assert_true(BStreetStage.rooms_in_frame(_cfg, cam, (fit["rooms"] as Dictionary).values(), SV.safe_rect_of(vs), m.ground_at),
		"%s: rooms_in_frame" % tag)
	assert_eq(_fit(gs, m, vs)["pose"]["cam"].target, cam.target, "%s: pure (same inputs, same pose)" % tag)
	return n


func test_every_room_node_stays_in_frame_for_seeds_1_to_8() -> void:
	var vs: Vector2 = SV.REF_SIZE
	var c3: Camera3D = _screen_cam(vs)
	var seen := {"land": 0, "mid": 0, "under": 0, "widened": 0, "slid": 0}
	for s: int in SEEDS:
		var gs: BCampaignSession = _launch(s)
		assert_not_null(gs, "campaign %d has a netrun on a straight run" % s)
		if gs == null:
			continue
		var m: CityModel = CityModel.shared(_cfg, gs.c.city_seed)
		var street: String = gs.c.street.name
		var got := {"land": false, "mid": false, "under": false}
		for i in MAX_MOVES:
			var c: BCampaignState = gs.c
			if c.screen != BCampaignState.SCREEN_NETRUN or c.street == null or c.street.name != street:
				if c.screen == BCampaignState.SCREEN_MAP:
					break
			elif not gs.street_run().is_empty():
				var st: StreetState = c.street
				var tag := ""
				if st.pos < 0 and not got["land"]:
					tag = "land"
				elif st.pos >= 0 and int(gs.room_lot(st.pos).get("tier", -1)) >= 0 and not got["under"]:
					tag = "under"
				elif st.pos >= 0 and not got["mid"]:
					tag = "mid"
				if tag != "":
					got[tag] = true
					seen[tag] = int(seen[tag]) + 1
					var n: int = _check("seed %d %s" % [s, tag], gs, m, vs, c3)
					assert_gt(n, 0, "seed %d %s: rooms checked" % [s, tag])
					if tag == "land":
						var cam: CityIsoCamera = _fit(gs, m, vs)["pose"]["cam"]
						var plate: CityIsoCamera = BStreetStage.run_pose(_cfg, gs.street_run(), vs, m.ground_at)["cam"]
						if cam.ortho > plate.ortho + 0.001:
							seen["widened"] = int(seen["widened"]) + 1
						if not cam.target.is_equal_approx(plate.target):
							seen["slid"] = int(seen["slid"]) + 1
				if got["land"] and got["mid"] and got["under"]:
					break
			var mv: String = Driver.next_move(gs)
			if gs.c.screen == BCampaignState.SCREEN_NETRUN and gs.c.street != null and not got["under"]:
				# head for an underground room when one is on offer (the driver alone may never take one)
				var opts: Array = []
				for nd in gs.c.street.next_nodes():
					if int(gs.room_lot(nd.id).get("tier", -1)) >= 0:
						opts.append(nd.id)
				IdSort.sort_ids(opts)
				if not opts.is_empty():
					mv = "go:%d" % int(opts[0])
			if mv == "" or not bool(gs.move(mv)["ok"]):
				break
	seen["tall_rooms"] = _tall
	seen["stacked_rooms"] = _stacked
	gut.p("frame fit, seeds 1-8: %s" % str(seen))
	assert_eq(int(seen["land"]), SEEDS.size(), "every campaign's landing checked")
	assert_gt(int(seen["mid"]), 0, "mid steps checked")
	assert_gt(int(seen["under"]), 0, "underground steps checked")


func test_a_room_set_already_in_frame_keeps_the_plate_framing() -> void:
	# a room in the middle of the plate frame: the fit leaves the plate camera alone (target and distance)
	var vs: Vector2 = SV.REF_SIZE
	var cam0: CityIsoCamera = BStreetStage.plate_cam(_cfg, Vector2(7.5, -35.5), Vector2(0, -1), vs)
	var w: Vector3 = cam0.target
	var box := {"centre": w, "half": Vector3(1.0, 1.0, 1.0), "s": Vector2(1, 0), "t": Vector2(0, -1)}
	var cam: CityIsoCamera = BStreetStage.fit_cam(_cfg, cam0, [{"box": box, "pos": Vector2(7.5, -35.5)}], SV.safe_rect_of(vs))
	assert_eq(cam.target, cam0.target)
	assert_eq(cam.ortho, cam0.ortho)


func test_a_room_high_on_a_tower_or_off_to_the_side_pulls_the_frame_to_it() -> void:
	# rooms the plate frame misses (high on a tower, past the frame's side, and one below grade): the fit slides / widens to
	# hold them all, within the distance bound, pitch and yaw unchanged
	var vs: Vector2 = SV.REF_SIZE
	var cam0: CityIsoCamera = BStreetStage.plate_cam(_cfg, Vector2(7.5, -35.5), Vector2(0, -1), vs)
	var t: Vector3 = cam0.target
	var recs: Array = []
	# BASE2b: offsets from the plate frame's own size (cam0.ortho is its width, 16:9), so a bigger plate scale still leaves them out
	var w_bu: float = cam0.ortho
	for off: Vector3 in [Vector3(0, w_bu * 0.5, -w_bu * 0.03), Vector3(w_bu * 0.7, 0, -w_bu * 0.025), Vector3(-w_bu * 0.1, -w_bu * 0.04, w_bu * 0.015)]:
		recs.append({"box": {"centre": t + off, "half": Vector3(1.2, 1.5, 1.2), "s": Vector2(1, 0), "t": Vector2(0, -1)}, "pos": Vector2(7.5, -35.5)})
	var safe: Rect2 = SV.safe_rect_of(vs)
	assert_false(BStreetStage.rooms_in_frame(_cfg, cam0, recs, safe), "the plate frame misses them")
	var cam: CityIsoCamera = BStreetStage.fit_cam(_cfg, cam0, recs, safe)
	assert_true(BStreetStage.rooms_in_frame(_cfg, cam, recs, safe), "the fitted frame holds them")
	assert_eq(cam.pitch_deg, cam0.pitch_deg)
	assert_eq(cam.yaw_deg, cam0.yaw_deg)
	assert_eq(cam.fov_deg, cam0.fov_deg)
	assert_true(cam.ortho <= cam0.ortho * _cfg.zr_net_fit_dist_max_k + 0.001, "within the distance bound")
