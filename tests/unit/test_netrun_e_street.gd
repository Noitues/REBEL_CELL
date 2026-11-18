extends GutTest
## Art lane A (netrun E on the real street, A-184; look targets alts/netrun_E/alt_E3_overview / alt_E3_close): the side-on
## overview and the close camera (fixed angles, every room fitted, the close view centred on the current room, the route's
## left-to-right rule), the room light by state (NetrunELight), the cut-off room's shutter (CityStreetRooms.shutter_mesh and
## show_street), and the pins (in their room, never overlapping, none on a cut-off room, the next rooms numbered). Headless.

var C: TakeoverContent = null
var cfg: CityConfig = null


func before_all() -> void:
	C = TakeoverContent.shared()
	cfg = CityView3D.CONFIG


func _street(seed: int) -> StreetState:
	return StreetGenerator.generate(seed, 2, StreetGenerator.options(0, false), C)


func _walk(s: StreetState, steps: int) -> void:
	for i in steps:
		var ids: Array = []
		for n in s.next_nodes():
			ids.append(n.id)
		IdSort.sort_ids(ids)
		s.pos = int(ids[0])
		s.path.append(s.pos)


## A room box (BStreetRooms box shape) on frontage lot `lot` (frontage toward -y: the street at +y), storey `st`.
func _box(lot: Vector2, st: int) -> Dictionary:
	var h := Vector3(cfg.lot_bu * 0.35, cfg.zr_floor_bu * 0.5, cfg.lot_bu * 0.3)
	var c: Vector3 = CityIsoCamera.lot_to_world(cfg, lot + Vector2(0.5, 0.5), h.y + st * cfg.zr_floor_bu)
	return {"centre": c, "half": h, "s": Vector2(1, 0), "t": Vector2(0, -1), "door": Vector2(c.x, c.z + h.z), "base": c.y - h.y,
		"top": c.y + h.y, "underground": false}


func _run_recs(n: int, mid: Vector2) -> Array:
	var out: Array = []
	for i in n:
		out.append({"box": _box(mid + Vector2(i - n / 2, -1), i % 3)})
	return out


# ---------------------------------------------------------------- E1 camera

func test_e_camera_angles_are_fixed_and_side_on() -> void:
	var mid := Vector2(10, 20)
	var look := Vector2(0, -1)
	var head := Vector2(1, 0)
	var vs := Vector2(1920, 1080)
	var o: CityIsoCamera = BStreetStage.e_cam(cfg, mid, look, head, vs)
	var z: CityIsoCamera = BStreetStage.e_cam(cfg, mid, look, head, vs, Callable(), true)
	assert_almost_eq(o.pitch_deg, cfg.zr_e_pitch_deg, 0.001, "overview pitch")
	assert_almost_eq(o.fov_deg, cfg.zr_e_fov_h_deg, 0.001, "overview lens")
	assert_almost_eq(z.pitch_deg, cfg.zr_e_close_pitch_deg, 0.001, "close pitch")
	assert_almost_eq(z.fov_deg, cfg.zr_e_close_fov_h_deg, 0.001, "close lens")
	var hw: Vector3 = CityIsoCamera.lot_to_world(cfg, mid + head) - CityIsoCamera.lot_to_world(cfg, mid)
	var lw: Vector3 = CityIsoCamera.lot_to_world(cfg, mid + look) - CityIsoCamera.lot_to_world(cfg, mid)
	var f := Vector2(o.forward().x, o.forward().z).normalized()
	assert_almost_eq(absf(rad_to_deg(f.angle_to(Vector2(lw.x, lw.z).normalized()))), cfg.zr_e_yaw_deg, 0.01,
		"overview turned zr_e_yaw_deg off square-on")
	assert_gt(f.dot(Vector2(hw.x, hw.z).normalized()), 0.0, "turned toward the run's heading")
	var fz := Vector2(z.forward().x, z.forward().z).normalized()
	assert_almost_eq(absf(rad_to_deg(fz.angle_to(Vector2(lw.x, lw.z).normalized()))), cfg.zr_e_close_yaw_deg, 0.01, "close yaw")


func test_route_reads_left_to_right_only_on_the_minus_side() -> void:
	# the camera stands on the street looking at the frontage: screen right runs along the heading when frontage_side is -1
	for dir: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		assert_true(BStreetStage.route_ltr(cfg, {"dir": dir, "frontage_side": -1}), "side -1 reads left to right (%s)" % str(dir))
		assert_false(BStreetStage.route_ltr(cfg, {"dir": dir, "frontage_side": 1}), "side +1 reads right to left (%s)" % str(dir))


func test_overview_fits_every_room_across_the_safe_rect() -> void:
	var vs := Vector2(1920, 1080)
	var safe := Rect2(16, 100, 1500, 900)
	var mid := Vector2(10, 20)
	var recs: Array = _run_recs(9, mid)
	var c0: CityIsoCamera = BStreetStage.e_cam(cfg, mid, Vector2(0, -1), Vector2(1, 0), vs)
	var c: CityIsoCamera = BStreetStage.e_fit(cfg, c0, recs, safe)
	var b: Dictionary = BStreetStage.boxes_px(c, recs)
	var inner: Rect2 = BStreetStage.fit_inner(cfg, safe)
	assert_true(bool(b["ok"]), "every room in front of the eye")
	var r: Rect2 = b["rect"]
	assert_true(inner.grow(2.0).encloses(r), "every room inside the safe rect (%s in %s)" % [str(r), str(inner)])
	assert_almost_eq(r.size.x, inner.size.x * cfg.zr_e_fill_k, inner.size.x * 0.05, "the route spans the safe width")
	assert_almost_eq(r.get_center().x, inner.get_center().x, 4.0, "centred across")
	assert_almost_eq(r.get_center().y, vs.y * cfg.zr_e_band_y_k, 4.0, "the band at zr_e_band_y_k")
	assert_eq(c.pitch_deg, c0.pitch_deg, "the fit keeps the angle")
	assert_eq(str(BStreetStage.e_fit(cfg, c0, recs, safe).target), str(c.target), "pure")


func test_close_view_centres_the_current_room_with_its_options() -> void:
	var vs := Vector2(1920, 1080)
	var safe := Rect2(16, 100, 1500, 900)
	var mid := Vector2(10, 20)
	var all: Array = _run_recs(9, mid)
	var cur: Dictionary = all[3]
	var fit: Array = [cur, all[4], all[5]]
	var c0: CityIsoCamera = BStreetStage.e_cam(cfg, mid, Vector2(0, -1), Vector2(1, 0), vs, Callable(), true)
	var c: CityIsoCamera = BStreetStage.e_fit(cfg, c0, fit, safe, cur, true)
	var inner: Rect2 = BStreetStage.fit_inner(cfg, safe)
	var cb: Rect2 = BStreetStage.boxes_px(c, [cur])["rect"]
	assert_almost_eq(cb.get_center().x, inner.get_center().x, 6.0, "the current room centred")
	var r: Rect2 = BStreetStage.boxes_px(c, fit)["rect"]
	assert_true(inner.grow(2.0).encloses(r), "its options in frame")
	var ov: CityIsoCamera = BStreetStage.e_fit(cfg, BStreetStage.e_cam(cfg, mid, Vector2(0, -1), Vector2(1, 0), vs), all, safe)
	assert_gt(cb.size.x, (BStreetStage.boxes_px(ov, [cur])["rect"] as Rect2).size.x * 1.5, "the close view is closer")


# ---------------------------------------------------------------- E2 room light

func test_state_to_light() -> void:
	var R := BStreetStage.Ring
	var cur: Dictionary = NetrunELight.room_light(cfg, R.YOU, false, 0)
	var walked: Dictionary = NetrunELight.room_light(cfg, R.WALKED, false, -1)
	var nxt: Dictionary = NetrunELight.room_light(cfg, R.NEXT, false, 1)
	var hov: Dictionary = NetrunELight.room_light(cfg, R.NEXT, true, 1)
	var near: Dictionary = NetrunELight.room_light(cfg, R.AHEAD, false, cfg.zr_e_ahead_steps)
	var far: Dictionary = NetrunELight.room_light(cfg, R.AHEAD, false, cfg.zr_e_ahead_steps + 1)
	var cut: Dictionary = NetrunELight.room_light(cfg, R.CUT, false, 2)
	assert_eq(cur["state"], NetrunStreetInk.STATE_WALKED, "the current room is on the walked route")
	assert_true(bool(cur["current"]), "and marked current")
	assert_eq(cur["ring"], NetrunStreetInk.WALKED, "lime frame")
	assert_eq(nxt["ring"], NetrunStreetInk.NEXT, "orange frame")
	assert_eq(hov["ring"], NetrunStreetInk.HOVERED, "pink frame")
	assert_eq(hov["state"], NetrunStreetInk.STATE_HOVERED, "hovered")
	assert_gt(float(hov["k"]), float(nxt["k"]), "the hovered room is the brightest")
	assert_almost_eq(float(nxt["k"]), float(cur["k"]), 0.0001, "next and current at full light")
	assert_lt(float(walked["k"]), float(cur["k"]), "walked rooms dimmed")
	assert_gt(float(walked["desat"]), 0.0, "and greyed")
	assert_gt(float(near["k"]), float(far["k"]), "ahead fades after zr_e_ahead_steps")
	assert_gt(float(far["k"]), 0.0, "ahead rooms stay legible")
	for d: Dictionary in [cur, walked, nxt, hov, near, far]:
		assert_eq(float(d["open"]), 1.0, "a live room is open")
		assert_false(bool(d["shutter"]), "and not shuttered")
		assert_true(bool(d["pin"]), "and pinned")
	assert_eq(float(cut["k"]), 0.0, "a cut-off room is unlit")
	assert_true(bool(cut["shutter"]), "cut off -> shutter")
	assert_eq(float(cut["open"]), 0.0, "its wall closed")
	assert_false(bool(cut["pin"]), "no pin")
	assert_eq(NetrunELight.room_light(cfg, R.CUT, true, 2)["state"], NetrunStreetInk.STATE_CUT, "hover never lights a cut-off room")
	var g: Color = NetrunELight.desaturate(Color(1, 0.5, 0), 1.0)
	assert_almost_eq(g.r, g.b, 0.0001, "desaturate 1 is grey")


func test_link_light_by_state_and_steps() -> void:
	assert_eq(NetrunELight.link_k(cfg, NetrunStreetInk.STATE_WALKED, 0), 1.0, "walked lit")
	assert_eq(NetrunELight.link_k(cfg, NetrunStreetInk.STATE_NEXT, 1), 1.0, "next lit")
	assert_eq(NetrunELight.link_k(cfg, NetrunStreetInk.STATE_AHEAD, cfg.zr_e_ahead_steps), cfg.zr_e_link_ahead_k.x, "ahead near")
	assert_eq(NetrunELight.link_k(cfg, NetrunStreetInk.STATE_AHEAD, cfg.zr_e_ahead_steps + 1), cfg.zr_e_link_ahead_k.y, "ahead far")
	assert_eq(NetrunELight.link_k(cfg, NetrunStreetInk.STATE_CUT, 1), 0.0, "cut off unlit")


func test_room_states_on_a_walked_street() -> void:
	var s: StreetState = _street(2)
	_walk(s, 2)
	var reach: Dictionary = BStreetStage.reach(s)
	for n in s.nodes():
		var rg: int = BStreetStage.ring(s, n.id, reach)
		var lt: Dictionary = NetrunELight.room_light(cfg, rg, false, NetrunELight.steps_to(s, n.id))
		assert_eq(bool(lt["shutter"]), rg == BStreetStage.Ring.CUT, "room %d: shuttered iff cut off" % n.id)
		if rg == BStreetStage.Ring.NEXT:
			assert_eq(NetrunELight.steps_to(s, n.id), 1, "a next room is one step on")


# ---------------------------------------------------------------- E2 cut-off shutter

func test_cut_off_shutter_covers_the_opening() -> void:
	var box: Dictionary = _box(Vector2(10, 19), 1)
	var m: ArrayMesh = CityStreetRooms.shutter_mesh(cfg, box)
	assert_not_null(m, "a shutter mesh")
	var arr: Array = m.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var cols: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	assert_gt(v.size(), 0, "it has faces")
	var c: Vector3 = box["centre"]
	var h: Vector3 = box["half"]
	var t: Vector2 = box["t"]
	var face: float = Vector2(c.x, c.z).dot(t) - h.z
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p in v:
		var d: float = Vector2(p.x, p.z).dot(t)
		assert_true(d <= face + 0.0001, "every face in front of the opening (street side)")
		lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.y))
		hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.y))
	assert_almost_eq(lo.y, c.y - h.y, 0.001, "down to the floor")
	assert_almost_eq(hi.y, c.y + h.y, 0.001, "up to the lintel")
	assert_true(lo.x <= c.x - h.x + 0.001 and hi.x >= c.x + h.x - 0.001, "the opening's full width")
	assert_true(_has_col(cols, cfg.zr_e_shutter_hatch_col), "the hatch is on it")
	assert_true(_has_col(cols, cfg.zr_e_shutter_col), "the slats are on it")
	var m2: ArrayMesh = CityStreetRooms.shutter_mesh(cfg, box)
	assert_eq(m2.surface_get_arrays(0)[Mesh.ARRAY_VERTEX], v, "pure: the same box, the same shutter")
	assert_null(CityStreetRooms.shutter_mesh(cfg, {}), "no box, no shutter")


## True when `cols` holds `c` (the mesh stores vertex colours at 8 bits).
func _has_col(cols: PackedColorArray, c: Color) -> bool:
	for k in cols:
		if absf(k.r - c.r) < 0.01 and absf(k.g - c.g) < 0.01 and absf(k.b - c.b) < 0.01:
			return true
	return false


func test_cut_off_room_is_shown_shuttered_and_unlit() -> void:
	var crs := CityStreetRooms.new()
	crs._cfg = cfg
	add_child_autofree(crs)
	var R := BStreetStage.Ring
	var rooms: Array[Dictionary] = []
	for pair: Array in [[5, R.CUT], [6, R.NEXT]]:
		var lt: Dictionary = NetrunELight.room_light(cfg, int(pair[1]), false, 1)
		rooms.append({"id": int(pair[0]), "box": _box(Vector2(10 + int(pair[0]), 19), 0), "kind": "router", "elite": false,
			"col": CityStreetRooms.kit_color("router", false), "energy": cfg.zr_room_energy_lit * float(lt["k"]), "ring": lt["ring"],
			"open": float(lt["open"]), "sign": "", "sign_col": Palette.CELL_ACID, "prop": Palette.TEXT_HI,
			"light": cfg.zr_room_light_energy * float(lt["k"]), "shutter": bool(lt["shutter"])})
	crs.show_street(rooms, [])
	assert_not_null(crs.get_node_or_null("Shutter_5"), "the cut-off room is shuttered")
	assert_null(crs.get_node_or_null("Shutter_6"), "a live room is not")
	assert_null(crs.get_node_or_null("Lamp_5"), "the cut-off room has no lamp")
	assert_not_null(crs.get_node_or_null("Lamp_6"), "the next room is lit")


# ---------------------------------------------------------------- E3 pins

func _opens(s: StreetState) -> Dictionary:
	var out: Dictionary = {}
	for li in s.layers.size():
		for n in s.layers[li]:
			var nd: StreetNodeState = n
			out[nd.id] = Rect2(Vector2(80 + li * 140, 640 - nd.row * 110), Vector2(96, 80))
	return out


func test_pins_sit_in_their_rooms_and_never_overlap() -> void:
	for seed: int in [2, 3, 5]:
		var s: StreetState = _street(seed)
		_walk(s, 2)
		var o: Dictionary = _opens(s)
		var hover: int = s.next_nodes()[0].id
		var m: Dictionary = NetrunB4Marks.marks_of(cfg, s, o, hover, Rect2(), {"open": o, "close": false, "walks": {}})
		assert_true(bool(m.get("e", false)), "E marks")
		var reach: Dictionary = BStreetStage.reach(s)
		var feet: Array[Rect2] = []
		for rm: Dictionary in m["rooms"]:
			var id: int = int(rm["id"])
			assert_ne(StringName(rm["state"]), NetrunStreetInk.STATE_CUT, "seed %d: no pin on a cut-off room" % seed)
			assert_true((o[id] as Rect2).has_point(rm["at"]), "seed %d: room %d's pin in its own opening" % [seed, id])
			assert_almost_eq(Vector2(rm["at"]).distance_to(NetrunB4Marks.pin_at(cfg, o[id], float(rm["px"]))), 0.0, 0.001,
				"seed %d: never moved out (no stalk)" % seed)
			feet.append(NetrunB4Marks.foot_rect(rm["at"], float(rm["fp"])))
		for i in feet.size():
			for j in range(i + 1, feet.size()):
				assert_false(feet[i].intersects(feet[j]), "seed %d: pins %d and %d overlap" % [seed, i, j])
		for n in s.nodes():
			if BStreetStage.ring(s, n.id, reach) == BStreetStage.Ring.NEXT or n.id == s.pos:
				var found := false
				for rm: Dictionary in m["rooms"]:
					found = found or int(rm["id"]) == n.id
				assert_true(found, "seed %d: the loud room %d is pinned" % [seed, n.id])


func test_next_rooms_are_numbered_and_tags_only_close() -> void:
	var s: StreetState = _street(3)
	_walk(s, 1)
	var o: Dictionary = _opens(s)
	var nums: Dictionary = NetrunB4Marks.pick_numbers(s)
	assert_eq(nums.size(), s.next_nodes().size(), "every next room numbered")
	var seen: Array = nums.values()
	seen.sort()
	for i in seen.size():
		assert_eq(int(seen[i]), i + 1, "numbered 1..n")
	var m: Dictionary = NetrunB4Marks.marks_of(cfg, s, o, -1, Rect2(), {"open": o, "close": false, "walks": {}})
	assert_eq((m["nums"] as Array).size(), nums.size(), "a number tag per next room")
	for nm: Dictionary in m["nums"]:
		assert_true((o[int(nm["id"])] as Rect2).encloses(nm["rect"]), "the number tag sits in its room")
		assert_eq(int(nm["n"]), int(nums[int(nm["id"])]), "the pick key's number")
	assert_eq((m["tags"] as Array).size(), 0 if cfg.zr_e_tags_close_only else nums.size(), "no type tags on the overview")
	var mc: Dictionary = NetrunB4Marks.marks_of(cfg, s, o, -1, Rect2(), {"open": o, "close": true, "walks": {}})
	assert_eq((mc["tags"] as Array).size(), nums.size(), "type tags on the close view")


func test_walkway_links_are_not_drawn_twice_and_far_ahead_links_drop() -> void:
	var s: StreetState = _street(2)
	_walk(s, 1)
	var o: Dictionary = _opens(s)
	var all: Dictionary = NetrunB4Marks.marks_of(cfg, s, o, -1, Rect2(), {"open": o, "close": false, "walks": {}})
	var walks: Dictionary = {}
	for nd in s.next_nodes():
		walks["%d-%d" % [s.pos, nd.id]] = true
	var less: Dictionary = NetrunB4Marks.marks_of(cfg, s, o, -1, Rect2(), {"open": o, "close": false, "walks": walks})
	assert_eq((less["links"] as Array).size(), (all["links"] as Array).size() - walks.size(), "a catwalk link has no cable")
	var b4: Dictionary = NetrunB4Marks.marks_of(cfg, s, o, -1)
	assert_true((all["links"] as Array).size() <= (b4["links"] as Array).size(), "E keeps only ahead links within two steps")


func test_e_marks_are_deterministic() -> void:
	var s: StreetState = _street(5)
	_walk(s, 3)
	var o: Dictionary = _opens(s)
	var e := {"open": o, "close": true, "walks": {}}
	assert_eq(str(NetrunB4Marks.marks_of(cfg, s, o, -1, Rect2(), e)), str(NetrunB4Marks.marks_of(cfg, s, o, -1, Rect2(), e)), "same street, same pins")
