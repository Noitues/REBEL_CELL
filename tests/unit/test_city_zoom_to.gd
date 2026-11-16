extends GutTest
## Campaign B zoom to an exact building (designer 2026-11-16: "we zoom to those exact building. Nothing faked"):
## CityZoomTo ends IN the lot's own street looking down it at its frontage row, is deterministic for a city seed, crosses the zoom bands
## in order adding the frontage dress per band with no pop, keeps the frontage row out of the melt, lands its dress on the real
## prisms, reads the B street light from config, and stages nothing (no layers on the target: no CityZoomRun, no infill; no
## picked run; no widened road). Solace only. RC1b: the lots are the rules' room lots (BCityMap.room_lot, on drawn
## buildings: BCityMap.drawn_building) of the campaign's own city; the netrun street lands on the in-street pose
## (BStreetStage.street_pose) with every counted room's rect on its building on screen.

## Campaign seeds (the city is CampaignRules.city_seed_for each).
const SEEDS: Array[int] = [7, 11]
const VS := Vector2(1280, 680)
const SAFE := Rect2(16, 100, 1248, 514)

var _cfg: CityConfig = null
## campaign seed -> CityModel / BCityMap / BCampaignState of its city
var _models: Dictionary = {}
var _maps: Dictionary = {}
var _states: Dictionary = {}


func before_all() -> void:
	_cfg = CityView3D.CONFIG
	for s: int in SEEDS:
		var cs: int = CampaignRules.city_seed_for(s)
		_states[s] = BCampaignSession.new_campaign(s).c
		_maps[s] = BCitySource.map_for(_states[s], cs, BCampaignSession.TIERS)
		_models[s] = CityModel.shared(_cfg, cs)


## The first site's netrun street of campaign `s` (8 layers).
func _street(s: int) -> StreetState:
	var site: Dictionary = (_states[s] as BCampaignState).sites[0]
	return StreetGenerator.generate(int(site["seed"]), 2, StreetGenerator.options(0, false), TakeoverContent.shared())


func _site(s: int) -> String:
	return String((_states[s] as BCampaignState).sites[0]["id"])


func _rooms(s: int, st: StreetState) -> Dictionary:
	var out: Dictionary = {}
	for n in st.nodes():
		out[n.id] = (_maps[s] as BCityMap).room_lot(_site(s), st, n.id)
	return out


## The rules' first room lot (layer order, then node id) on a building with a street face: the building the zoom lands on.
func _lot(s: int) -> Vector2i:
	var st := _street(s)
	var rooms := _rooms(s, st)
	for li in st.layers.size():
		var ids: Array = []
		for n in st.layers[li]:
			ids.append((n as StreetNodeState).id)
		IdSort.sort_ids(ids)
		for id in ids:
			var rec: Dictionary = rooms[id]
			if bool(rec.get("building", false)) and bool(CityZoomTo.frontage(_models[s], rec["lot"])["ok"]):
				return rec["lot"]
	return Vector2i(-99999, -99999)


func test_the_lot_is_a_rules_room_on_a_drawn_building() -> void:
	for s: int in SEEDS:
		var m: CityModel = _models[s]
		var l := _lot(s)
		assert_ne(l, Vector2i(-99999, -99999), "campaign %d: a room lot with a street face" % s)
		var bm: BCityMap = _maps[s]
		assert_true(bm.drawn_building(bm.cell_index_at(l)), "campaign %d: the rules' drawn-building predicate holds" % s)
		assert_gte(CityZoomTo.prism_at(m, l), 0, "campaign %d: the 3D city has a building there" % s)


func test_the_pose_stands_in_the_lots_own_street_looking_down_it_at_the_frontage() -> void:
	for s: int in SEEDS:
		var m: CityModel = _models[s]
		var l := _lot(s)
		var f := CityZoomTo.frontage(m, l)
		assert_true(bool(f["ok"]))
		var streets := CityZoomTo.street_lots(m)
		assert_true(streets.has(f["street_lot"]), "seed %d: the lot in front of the face is a real street lot" % s)
		var fp: Rect2i = f["footprint"]
		assert_true(fp.has_point(l), "the footprint is the lot's own building")
		var cam := CityZoomTo.street_pose_for_lot(_cfg, m, l)
		assert_not_null(cam)
		var eye_lot := CityIsoCamera.world_to_lot(_cfg, cam.eye())
		assert_true(streets.has(Vector2i(floori(eye_lot.x), floori(eye_lot.y))), "seed %d: the eye stands on a real street lot (nothing relocated)" % s)
		var look: Vector2i = f["look"]
		var front: Vector2 = f["front"]
		assert_lt((eye_lot - front).dot(Vector2(look)), 0.0, "the eye is in front of the face, on the street side")
		var fw := cam.forward()
		var fl := Vector2(fw.x, fw.z).normalized()
		assert_gt(fl.dot(Vector2(look)), cos(deg_to_rad(_cfg.zr_to_yaw_max_deg)) - 0.001, "seed %d: the look is at most zr_to_yaw_max_deg off the face's normal" % s)
		assert_lt(fl.dot(Vector2(look)), 0.999, "seed %d: it looks down the street (the neighbours' frontages in frame), not square at one face" % s)
		# the optical axis meets the face line on the target's own frontage (aim zr_to_aim_ahead_lots past the lot)
		var to_face := (front - eye_lot).dot(Vector2(look)) / fl.dot(Vector2(look))
		var hit := eye_lot + fl * to_face
		var t := Vector2(-look.y, look.x)
		assert_almost_eq(absf((hit - front).dot(t)), _cfg.zr_to_aim_ahead_lots, 0.01, "the aim is on the target's face line")
		assert_almost_eq(cam.eye().y, maxf(m.ground_at(eye_lot), m.ground_at(front)) + _cfg.zr_eye_bu, 0.01, "the eye stands zr_eye_bu over the street (never under the frontage ground)")
		assert_almost_eq(cam.pitch_deg, 0.0, 0.001, "level look: verticals stay vertical")
		assert_almost_eq(cam.shift_y, _cfg.zr_to_horizon - 0.5, 0.0001, "the horizon at zr_to_horizon: the road shows below it")


func test_the_streets_two_walls_are_kept_out_of_the_melt() -> void:
	for s: int in SEEDS:
		var m: CityModel = _models[s]
		var l := _lot(s)
		var hosts := CityZoomTo.host_keys(_cfg, m, l)
		assert_true(hosts.has(int(m.prisms[CityZoomTo.prism_at(m, l)]["key"])), "seed %d: the target building is a host" % s)
		assert_gt(hosts.size(), 1, "seed %d: and its neighbours" % s)
		var f := CityZoomTo.frontage(m, l)
		var n: Vector2i = f["face"]
		var t := Vector2i(-n.y, n.x)
		var rows: Array[Vector2i] = [(f["street_lot"] as Vector2i) - n, (f["street_lot"] as Vector2i) + n * CityZoomTo.street_depth(_cfg, m, f)]
		var opp := CityZoomTo.prism_at(m, rows[1])
		if opp >= 0:
			assert_true(hosts.has(int(m.prisms[opp]["key"])), "seed %d: the opposite wall is a host (the camera stands in the street)" % s)
		var far := CityZoomTo.prism_at(m, (f["street_lot"] as Vector2i) - n * ((f["footprint"] as Rect2i).size.x + (f["footprint"] as Rect2i).size.y + 2))
		if far >= 0 and not (m.prisms[far]["cell"] as Rect2i).intersects(f["footprint"]):
			var near_row := false
			for k in range(-_cfg.zr_to_row_lots, _cfg.zr_to_row_lots + 1):
				near_row = near_row or (m.prisms[far]["cell"] as Rect2i).has_point(rows[0] + t * k)
			assert_true(near_row or not hosts.has(int(m.prisms[far]["key"])), "seed %d: a building behind the target's block is not a host" % s)


func test_detail_is_added_by_band_monotonic_without_a_pop() -> void:
	for s: int in SEEDS:
		var fin := CityZoomTo.street_pose_for_lot(_cfg, _models[s], _lot(s))
		var start := CityZoomTo.city_pose(_cfg, fin)
		var prev := -1.0
		var by_band := {}
		var step_max := 0.0
		for i in 241:
			var ppb := CityZoomLayers.focus_ppb(CityZoomTo.cam_at(_cfg, start, fin, float(i) / 240.0))
			var d := CityZoomTo.detail_at(_cfg, ppb)
			assert_gte(d, prev - 0.0001, "detail never falls (step %d)" % i)
			if prev >= 0.0:
				step_max = maxf(step_max, d - prev)
			prev = d
			var b := CityZoomRules.band_of(_cfg, ppb)
			by_band[b] = maxf(float(by_band.get(b, 0.0)), d)
		assert_eq(float(by_band.get(0, 0.0)), 0.0, "seed %d: the City band is the r43 pixels (no dress)" % s)
		assert_lt(float(by_band.get(2, 0.0)), float(by_band.get(3, 0.0)), "the Street band carries more than the Near band")
		assert_gt(float(by_band.get(3, 0.0)), 3.0, "the street lands with shopfronts, signs, props and the wet road in")
		assert_lt(step_max, 0.5, "seed %d: no class pops in (largest step %.2f over 1/240 of the path)" % [s, step_max])
	assert_eq(CityZoomTo.detail_at(_cfg, _cfg.zr_band_edges.y), 0.0, "nothing is already in where the dress starts building")


func test_the_dress_lands_on_the_real_frontage() -> void:
	var s: int = SEEDS[0]
	var m: CityModel = _models[s]
	var l := _lot(s)
	var fin := CityZoomTo.street_pose_for_lot(_cfg, m, l)
	var ppb := CityZoomLayers.focus_ppb(fin)
	var quads := CityStreetPlan.plan(_cfg, m.prisms, CityZoomPlan.street_set(m.streets, m.plazas), m.ground_at, CityZoomDress.rect_for(_cfg, fin), ppb, fin)
	var target := CityZoomTo.prism_at(m, l)
	var own := 0
	for q: Dictionary in quads:
		assert_lt(int(q["own"]), m.prisms.size(), "every dress quad belongs to a real prism (no view-only building)")
		if int(q["own"]) == target:
			own += 1
	assert_gt(own, 0, "the target building gets its shopfront dress")


func test_the_b_street_light_is_config_and_tuned() -> void:
	var light: Dictionary = _cfg.zr_b_street_light
	for k: Variant in light:
		assert_true(_cfg.get_property_list().any(func(p: Dictionary) -> bool: return String(p["name"]) == String(k)), "%s is a CityConfig key" % k)
	assert_eq(int(light.get("zr_stage_rows", -1)), 0, "no widened road: the camera stands in the real street")
	var st := CityZoomStreet.new()
	st._cfg = _cfg
	st.light = light
	for k: Variant in light:
		assert_eq(st._lv(StringName(String(k))), light[k], "the street look reads the B value of %s" % k)
	assert_eq(st._lv(&"zr_fog_pow"), _cfg.zr_fog_pow, "keys it does not set stay the config's")
	var sky: Color = st._lv(&"zr_sky_zenith")
	assert_gt(sky.b, sky.r, "a cool sky over the warm shop row")
	st.free()


func test_deterministic_for_a_seed() -> void:
	var s: int = SEEDS[0]
	var a := CityZoomTo.street_pose_for_lot(_cfg, _models[s], _lot(s))
	var again := CityModel.shared(_cfg, CampaignRules.city_seed_for(s))
	var b := CityZoomTo.street_pose_for_lot(_cfg, again, _lot(s))
	assert_eq(a.eye(), b.eye())
	assert_eq(a.target, b.target)
	var st := _street(s)
	var rooms := _rooms(s, st)
	var p1 := BStreetStage.street_pose(_cfg, (_maps[s] as BCityMap).street_polyline(_site(s), 8), st, rooms, VS, SAFE, again.ground_at, _street_ok(s))
	var p2 := BStreetStage.street_pose(_cfg, (_maps[s] as BCityMap).street_polyline(_site(s), 8), st, rooms, VS, SAFE, again.ground_at, _street_ok(s))
	if p1 != null:
		assert_eq(p1.eye(), p2.eye(), "the in-street pose is a function of the street")


func test_bands_rise_monotonically_from_city_to_street() -> void:
	for s: int in SEEDS:
		var fin := CityZoomTo.street_pose_for_lot(_cfg, _models[s], _lot(s))
		var start := CityZoomTo.city_pose(_cfg, fin)
		var b := CityZoomTo.bands(_cfg, start, fin, 61)
		assert_eq(b[0], 0, "starts in the City band")
		assert_eq(b[b.size() - 1], CityZoomRules.band_of(_cfg, CityZoomLayers.focus_ppb(fin)), "ends in the street pose's band")
		assert_gte(b[b.size() - 1], 3, "lands in the Street band or closer")
		var prev := -1.0
		for i in 61:
			var ppb := CityZoomLayers.focus_ppb(CityZoomTo.cam_at(_cfg, start, fin, float(i) / 60.0))
			assert_gte(ppb, prev - 0.0001, "focus ppb never falls (step %d)" % i)
			prev = ppb
		for i in range(1, b.size()):
			assert_gte(b[i], b[i - 1], "bands never step back")


func test_the_path_lands_exactly_on_the_street_pose_and_has_no_lens_jump() -> void:
	var s: int = SEEDS[0]
	var fin := CityZoomTo.street_pose_for_lot(_cfg, _models[s], _lot(s))
	var start := CityZoomTo.city_pose(_cfg, fin)
	var end := CityZoomTo.cam_at(_cfg, start, fin, 1.0)
	assert_almost_eq(end.eye().distance_to(fin.eye()), 0.0, 0.01)
	assert_almost_eq(end.fov_deg, fin.fov_deg, 0.001)
	var a := CityZoomTo.cam_at(_cfg, start, fin, _cfg.zr_to_push_share - 0.001)
	var b := CityZoomTo.cam_at(_cfg, start, fin, _cfg.zr_to_push_share + 0.001)
	assert_almost_eq(a.fov_deg, b.fov_deg, 0.05, "push to dolly: the lens does not jump")
	assert_almost_eq(CityZoomLayers.focus_ppb(a), CityZoomLayers.focus_ppb(b), 0.1, "nor the scale")


func test_no_staging_the_target_has_no_layers_and_the_street_view_picks_no_run() -> void:
	var s: int = SEEDS[0]
	var t := CityZoomTo.target_for_lot(_cfg, _models[s], _lot(s))
	assert_eq(t.layers, 0, "no layers: CityZoomStreet.set_target would build no CityZoomRun, so no infill")
	var src := FileAccess.get_file_as_string("res://scripts/ui/b/b_street_view.gd")
	for word in ["picked_target", "anchor_lot", "zr_b_street_anchor_hq", "CityZoomSegment", "set_target", "meridian", "lots_by_hq"]:
		assert_false(src.contains(word), "the street view does not use %s" % word)


## The netrun in-street pose has no lens shift, so CityView3D.set_iso gives it a plain perspective Camera3D and its
## projection (BStreetStage.pose_px, = CityIsoCamera.project) is the live Camera3D's (unproject_position): the view's
## room rects use it. Logs the gap on art's lens-shifted lot pose (a FRUSTUM Camera3D), where Camera3D.unproject_position
## and CityIsoCamera.project disagree (open: OPEN_ART_ITEMS #3; the view never uses unproject_position on a frustum).
func test_pose_px_is_the_camera3ds_projection() -> void:
	var s: int = SEEDS[0]
	var vp := SubViewport.new()
	vp.size = Vector2i(VS)
	add_child_autofree(vp)
	var c := Camera3D.new()
	c.keep_aspect = Camera3D.KEEP_WIDTH
	vp.add_child(c)
	var st := _street(s)
	var poses: Array[CityIsoCamera] = [CityZoomTo.street_pose_for_lot(_cfg, _models[s], _lot(s), VS)]
	var np := BStreetStage.street_pose(_cfg, (_maps[s] as BCityMap).street_polyline(_site(s), 8), st, _rooms(s, st), VS, SAFE, (_models[s] as CityModel).ground_at, _street_ok(s))
	assert_not_null(np, "the netrun street lands on an in-street pose")
	if np != null:
		poses.append(np)
	for cam in poses:
		c.global_transform = cam.transform()
		c.near = cam.near_bu
		if cam.shift_y != 0.0:
			var fw := 2.0 * c.near * tan(deg_to_rad(cam.fov_deg) * 0.5)
			c.projection = Camera3D.PROJECTION_FRUSTUM
			c.size = fw
			c.frustum_offset = Vector2(0.0, cam.shift_y * fw * VS.y / VS.x)
		else:
			c.projection = Camera3D.PROJECTION_PERSPECTIVE
			c.fov = cam.fov_deg
		var worst_iso := 0.0
		for k in 9:
			var w := cam.target + cam.right() * float(k - 4) * 2.0 + cam.up() * float(k % 3 - 1) * 2.0 - cam.forward() * float(k)
			var real := c.unproject_position(w)
			if cam.shift_y == 0.0:
				assert_lt(BStreetStage.pose_px(cam, w).distance_to(real), 0.5, "the netrun pose (no lens shift): pose_px is the live Camera3D's projection")
			worst_iso = maxf(worst_iso, cam.project(w).distance_to(real))
		gut.p("CityIsoCamera.project vs Camera3D (shift %.2f, %s): worst %.1f px of %d" % [cam.shift_y, VS, worst_iso, int(VS.y)])


## RC1b + art: walking the street, the in-street pose stands on the netrun street, and every counted room's rect (the
## current room and its options) lies in the safe rect and on its own building on screen (inside the screen box of its
## cell from the ground to its roof, BCityMap.tops), so clicks and hit tests land on the right building.
func test_in_street_pose_room_rects_land_on_their_buildings() -> void:
	for s: int in SEEDS:
		var m: CityModel = _models[s]
		var bm: BCityMap = _maps[s]
		var st := _street(s)
		var rooms := _rooms(s, st)
		var poly := bm.street_polyline(_site(s), st.layers.size())
		var posed := 0
		var first_posed := false
		var steps := 0
		while true:
			steps += 1
			var cam := BStreetStage.street_pose(_cfg, poly, st, rooms, VS, SAFE, m.ground_at, _street_ok(s))
			if steps == 1:
				first_posed = cam != null
			if cam != null:
				posed += 1
				var el := CityIsoCamera.world_to_lot(_cfg, cam.eye())
				var near := INF
				for p in poly:
					near = minf(near, p.distance_to(el))
				var on_street: bool = near < 0.75 or CityZoomTo.street_lots(m).has(Vector2i(el.floor()))
				assert_true(on_street, "campaign %d: the eye stands on the netrun street (or the street it came in by)" % s)
				var px := func(w: Vector3) -> Vector2: return BStreetStage.pose_px(cam, w)
				for id in BStreetStage.counted(st):
					var rec: Dictionary = rooms[id]
					var r := BStreetStage.pose_room_rect(_cfg, cam, rec, m.ground_at, px)
					assert_true(r.has_area() and SAFE.encloses(r), "campaign %d room %d in the safe rect: %s" % [s, id, r])
					var box := _screen_box(cam, rec, bm, m)
					assert_true(box.grow(2.0).has_point(r.get_center()), "campaign %d room %d's rect is on its building: %s in %s" % [s, id, r.get_center(), box])
					assert_eq(BStreetStage.pose_footprint(_cfg, rec, m.ground_at, px).size(), 4, "its footprint projects")
			var nx := st.next_nodes()
			if nx.is_empty():
				break
			st.pos = nx[0].id
			st.path.append(nx[0].id)
		gut.p("campaign %d: in-street pose on %d of %d steps" % [s, posed, steps])
		assert_true(first_posed, "campaign %d: the street lands in the street on entering (the zoom's landing)" % s)
		assert_gt(posed, steps / 2, "campaign %d: the street lands in the street on most steps" % s)


func _screen_box(cam: CityIsoCamera, rec: Dictionary, bm: BCityMap, m: CityModel) -> Rect2:
	var c: Rect2i = rec["cell"]
	var g := m.ground_at(rec["pos"])
	var k := bm.cell_index_at(rec["lot"])
	var top: float = g + (bm.tops[k] if k >= 0 and k < bm.tops.size() else 0.0)
	var box := Rect2()
	var first := true
	var low: float = g - float(rec.get("depth_bu", 0.0)) if bool(rec.get("underground", false)) else g  # RC2: below grade
	for y in [low, top]:
		for corner in [Vector2(c.position), Vector2(c.end.x, c.position.y), Vector2(c.end), Vector2(c.position.x, c.end.y)]:
			var p := BStreetStage.pose_px(cam, CityIsoCamera.lot_to_world(_cfg, corner, y))
			if p == Vector2.INF:
				continue
			if first:
				box = Rect2(p, Vector2.ZERO)
				first = false
			else:
				box = box.expand(p)
	return box


func test_the_run_lands_at_once_with_no_animation() -> void:
	# headless: Motion.seconds_live is 0, so the zoom ends on the street pose in the same call
	var r := CityZoomToRun.new()
	add_child_autofree(r)
	assert_false(r.motion_running())
	assert_true(r.is_in_group(MotionSkip.GROUP), "registered with MotionSkip")


func _street_ok(s: int) -> Callable:
	var streets := CityZoomTo.street_lots(_models[s])
	return func(l: Vector2i) -> bool: return streets.has(l)


## Every site's netrun street (the HQ's 10-layer street too) lands in the street on entering (before the first step:
## the first option's building and the other options in the safe rect) on nearly every site; the rest keep the RC1b iso
## framing (logged: options far apart on both sides of a staircase street).
func test_site_streets_land_in_the_street_on_entering() -> void:
	var landed := 0
	var total := 0
	for s: int in SEEDS:
		var c: BCampaignState = _states[s]
		var bm: BCityMap = _maps[s]
		var m: CityModel = _models[s]
		var sites: Array = c.sites.duplicate()
		sites.append(c.site(BCampaignState.HQ))
		for site: Dictionary in sites:
			var id := String(site["id"])
			var boss: bool = id == BCampaignState.HQ
			var st := StreetGenerator.generate(int(site["seed"]), 2, StreetGenerator.options(TakeoverContent.shared().lv("hqDepth") if boss else 0, boss), TakeoverContent.shared())
			var rooms: Dictionary = {}
			for n in st.nodes():
				rooms[n.id] = bm.room_lot(id, st, n.id)
			var poly := bm.street_polyline(id, st.layers.size())
			if poly.size() < 2:
				continue
			total += 1
			if BStreetStage.street_pose(_cfg, poly, st, rooms, VS, SAFE, m.ground_at, _street_ok(s)) != null:
				landed += 1
			else:
				gut.p("campaign %d site %s: no in-street pose on entering (iso framing kept)" % [s, id])
	gut.p("in-street pose on entering: %d of %d site streets" % [landed, total])
	assert_gte(float(landed), float(total) * 0.85, "nearly every site street lands in the street on entering")
