extends GutTest
## Art lane A (netrun E on the real street, A-184; look targets alts/netrun_E/alt_E3_overview / alt_E3_close): the side-on
## overview and the close camera (fixed angles, every room fitted, the close view centred on the current room, the route's
## left-to-right rule), the room light by state (NetrunELight), the cut-off room's shutter (CityStreetRooms.shutter_mesh and
## show_street), and the pins (in their room, never overlapping, none on a cut-off room, the next rooms numbered). Headless.

const STREET_VIEW := preload("res://scripts/ui/b/b_street_view.gd")

var C: TakeoverContent = null
var cfg: CityConfig = null


func before_all() -> void:
	C = TakeoverContent.shared()
	cfg = CityView3D.CONFIG


## FASTPATH R2 (coordinator): the shelved 3D E street's checks (its camera, frame fit, under mesh and pre-kit marks) run
## only with the 3D section stage on (zr_e_stage_on); the 2D kit stage (NetrunKitCompose) replaced it.
func _shelved() -> bool:
	if cfg.zr_e_stage_on:
		return false
	pass_test("shelved with the 3D E street (zr_e_stage_on off)")
	return true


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


## As _box, the room sized in metres (7 m wide, 6 m deep: the section's volumes are laid in metres through fr_m_per_bu),
## so the fixture keeps its size whatever lot_bu the city's scale derives (PG0, merge of 660d7678f).
func _box_m(lot: Vector2, st: int) -> Dictionary:
	var b: Dictionary = _box(lot, st)
	var mpb: float = maxf(cfg.fr_m_per_bu, 0.001)
	var c: Vector3 = b["centre"]
	var h := Vector3(3.5 / mpb, cfg.zr_floor_bu * 0.5, 3.0 / mpb)
	b["half"] = h
	b["door"] = Vector2(c.x, c.z + h.z)
	return b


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
	assert_almost_eq(r.end.y, vs.y * cfg.zr_e_base_y_k, 4.0, "E4: the row's foot at zr_e_base_y_k (the road a strip below)")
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
	assert_gt(cb.size.x, (BStreetStage.boxes_px(ov, [cur])["rect"] as Rect2).size.x * 1.25, "the close view is closer (E5: 40 mm, face-on)")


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
	assert_lt(float(cur["k"]), float(nxt["k"]), "E5: the current room dimmed (a lit interior), the next ones at full light")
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
			var px: float = float(rm["px"])
			var sq := Rect2(Vector2(rm["at"]) - Vector2(px, px) * 0.5, Vector2(px, px))
			assert_true((o[id] as Rect2).grow(0.01).encloses(sq), "seed %d: room %d's pin inside its opening" % [seed, id])
			assert_gt(Vector2(rm["at"]).y, (o[id] as Rect2).get_center().y, "seed %d: room %d's pin on the lower edge" % [seed, id])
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
	if _shelved():
		return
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


func test_pin_never_outgrows_a_small_opening() -> void:
	var r := Rect2(100, 100, 30, 20)
	var px: float = NetrunB4Marks.pin_px(cfg, r, NetrunStreetInk.STATE_NEXT)
	assert_true(px <= maxf(20.0 * cfg.zr_e_pin_open_k, cfg.zr_e_pin_floor_px) + 0.001, "a pin fits its opening")
	assert_true(px >= cfg.zr_e_pin_floor_px, "but never under the floor size")


func test_overview_keeps_a_section_room_in_frame() -> void:
	var vs := Vector2(1920, 1080)
	var safe := Rect2(16, 100, 1500, 900)
	var mid := Vector2(10, 20)
	var front: Array = _run_recs(5, mid)
	var deep: Dictionary = {"box": _box(mid + Vector2(0, 1), -6)}  # a room far below grade, in front of the row
	var keep: Array = front.duplicate()
	keep.append(deep)
	var c0: CityIsoCamera = BStreetStage.e_cam(cfg, mid, Vector2(0, -1), Vector2(1, 0), vs)
	var c: CityIsoCamera = BStreetStage.e_fit(cfg, c0, front, safe, {}, false, keep)
	var inner: Rect2 = BStreetStage.fit_inner(cfg, safe)
	assert_true(inner.grow(2.0).encloses(BStreetStage.boxes_px(c, keep)["rect"]), "the section room is kept in frame")


func test_vault_chip_is_cyan_not_red() -> void:
	if _shelved():
		return
	assert_eq(NetrunStreetInk.TARGET_E, Palette.NIGHT_LIGHT_COOL, "the vault's E mark is the cool night cyan (not the v2 chrome NET_CYAN)")
	assert_ne(NetrunStreetInk.TARGET_E, Palette.PENCIL_THREAT, "no red")
	var s: StreetState = _street(5)
	_walk(s, 1)
	var o: Dictionary = _opens(s)
	var m: Dictionary = NetrunB4Marks.marks_of(cfg, s, o, -1, Rect2(), {"open": o, "close": false, "walks": {}})
	if m.has("vault_at"):
		var lr: Rect2 = m["vault_label"]
		assert_almost_eq(lr.size.x, NetrunB4Marks.vault_chip_size(cfg).x, 0.01, "the vault label is the chip")


func test_e_marks_are_deterministic() -> void:
	var s: StreetState = _street(5)
	_walk(s, 3)
	var o: Dictionary = _opens(s)
	var e := {"open": o, "close": true, "walks": {}}
	assert_eq(str(NetrunB4Marks.marks_of(cfg, s, o, -1, Rect2(), e)), str(NetrunB4Marks.marks_of(cfg, s, o, -1, Rect2(), e)), "same street, same pins")


func test_storefront_spans_the_whole_lot_face() -> void:
	var rec := {"lot": Vector2i(10, 19), "cell": Rect2i(10, 19, 1, 1), "street": Vector2i(10, 20), "pos": Vector2(10.5, 19.5)}
	var r: Dictionary = BStreetRooms.storefront_box(cfg, rec, 0.0, [], 1)
	var b: Dictionary = r["box"]
	var narrow: Dictionary = BStreetRooms.storey_box(cfg, rec, 0.0, [], 1)["box"]
	assert_almost_eq((b["half"] as Vector3).x * 2.0, cfg.lot_bu - cfg.zr_e_room_side_bu * 2.0, 0.001, "the lot's whole face")
	assert_true((b["half"] as Vector3).x >= (narrow["half"] as Vector3).x, "never narrower than the plain room")
	assert_almost_eq(float(b["base"]), float(narrow["base"]), 0.001, "same storey")
	assert_almost_eq(float(b["top"]), float(narrow["top"]), 0.001, "same height")
	var street: Vector3 = CityIsoCamera.lot_to_world(cfg, Vector2(10.5, 20.5))
	var t: Vector2 = b["t"]
	assert_lt(t.dot(Vector2(street.x, street.z) - Vector2((b["centre"] as Vector3).x, (b["centre"] as Vector3).z)), 0.0,
		"its depth runs away from the street")
	assert_eq(str(BStreetRooms.storefront_box(cfg, rec, 0.0, [], 1)), str(r), "pure")


func test_corner_storefront_opens_on_the_run_street() -> void:
	# netrun E7: a corner lot whose own street lot is the cross street (east) opens on the run street's face (south, toward the
	# camera) when given that direction; the box spans that face, its depth runs away from the camera
	var rec := {"lot": Vector2i(10, 19), "cell": Rect2i(10, 19, 1, 1), "street": Vector2i(11, 19), "pos": Vector2(10.5, 19.5)}
	var cross: Dictionary = BStreetRooms.storefront_box(cfg, rec, 0.0, [], 1)["box"]
	var south: Vector3 = CityIsoCamera.lot_to_world(cfg, Vector2(0, 1)) - CityIsoCamera.lot_to_world(cfg, Vector2.ZERO)
	var out := Vector2(south.x, south.z).normalized()
	assert_lt(absf((cross["t"] as Vector2).dot(out)), 0.01, "without it: the cross street's face, edge-on to the camera")
	var r: Dictionary = BStreetRooms.storefront_box(cfg, rec, 0.0, [], 1, out)
	var b: Dictionary = r["box"]
	assert_almost_eq((b["t"] as Vector2).dot(out), -1.0, 0.001, "its open front faces the run street")
	assert_almost_eq((b["half"] as Vector3).x * 2.0, cfg.lot_bu - cfg.zr_e_room_side_bu * 2.0, 0.001, "the whole run-street face")
	var f: Array[Vector3] = BStreetRooms.front_face(b)
	var edge: Vector3 = CityIsoCamera.lot_to_world(cfg, Vector2(10.5, 20.0))
	var on: float = (Vector2(f[0].x, f[0].z) - Vector2(edge.x, edge.z)).dot(out)
	assert_almost_eq(on, -cfg.zr_room_inset_bu, 0.001, "its front on the lot's run-street edge (less the inset)")
	assert_eq(str(BStreetRooms.storefront_box(cfg, rec, 0.0, [], 1, out)), str(r), "pure")


func test_rooms_on_one_face_share_it_side_by_side() -> void:
	# netrun E7: two rooms of one corner lot, both on the run street's face one storey apart, take a bay each (id order along
	# s); a room alone on its face keeps its whole face; records unchanged in place
	var south: Vector3 = CityIsoCamera.lot_to_world(cfg, Vector2(0, 1)) - CityIsoCamera.lot_to_world(cfg, Vector2.ZERO)
	var out := Vector2(south.x, south.z).normalized()
	var mk := func(lot: Vector2i, street: Vector2i, storey: int) -> Dictionary:
		var rec := {"lot": lot, "cell": Rect2i(lot, Vector2i.ONE), "street": street, "pos": Vector2(lot) + Vector2(0.5, 0.5),
			"place": BStreetRun.PLACE_FRONTAGE}
		return BStreetRooms.storefront_box(cfg, rec, 0.0, [], storey, out)
	var rooms := {5: mk.call(Vector2i(10, 19), Vector2i(10, 20), 1), 9: mk.call(Vector2i(10, 19), Vector2i(11, 19), 2),
		7: mk.call(Vector2i(12, 19), Vector2i(12, 20), 1)}
	var before: String = str(rooms)
	var got: Dictionary = BStreetStage.e_share_faces(cfg, rooms)
	assert_eq(str(rooms), before, "the input untouched")
	var a: Dictionary = got[5]["box"]
	var b: Dictionary = got[9]["box"]
	var whole: float = (rooms[5]["box"]["half"] as Vector3).x
	assert_almost_eq((a["half"] as Vector3).x + (b["half"] as Vector3).x + cfg.zr_e_room_side_bu, whole, 0.001, "two bays and a gap")
	var sd: Vector2 = a["s"]
	var da: float = Vector2((a["centre"] as Vector3).x, (a["centre"] as Vector3).z).dot(sd)
	var db: float = Vector2((b["centre"] as Vector3).x, (b["centre"] as Vector3).z).dot(sd)
	assert_lt(da, db, "the lower id first along the face")
	assert_almost_eq(absf(db - da), (a["half"] as Vector3).x + (b["half"] as Vector3).x + cfg.zr_e_room_side_bu * 2.0, 0.001,
		"side by side, never overlapping")
	assert_eq(str(got[7]), str(rooms[7]), "a room alone on its face keeps it")
	assert_eq(str(BStreetStage.e_share_faces(cfg, rooms)), str(got), "pure")


# ---------------------------------------------------------------- A-186 rulings

func test_walked_rooms_stay_open_with_their_lights_off() -> void:
	var w: Dictionary = NetrunELight.room_light(cfg, BStreetStage.Ring.WALKED, false, -1)
	assert_eq(float(w["open"]), 1.0, "a walked room stays open")
	assert_eq(float(w["lamp"]), 0.0, "its lights off")
	var n: Dictionary = NetrunELight.room_light(cfg, BStreetStage.Ring.NEXT, false, 1)
	assert_eq(float(n["lamp"]), float(n["k"]), "a live room's lamp follows its light")


func test_no_words_for_position_and_the_current_room_is_marked() -> void:
	var s: StreetState = _street(3)
	_walk(s, 2)
	var o: Dictionary = _opens(s)
	var m: Dictionary = NetrunB4Marks.marks_of(cfg, s, o, -1, Rect2(), {"open": o, "close": false, "walks": {}})
	assert_false(m.has("you"), "no YOU")
	assert_false(m.has("jack_in"), "no JACK IN")
	assert_true(m.has("cur"), "the current room is marked")
	assert_eq((m["walked"] as Array).size(), s.path.size() - 1, "every walked room but the current one")
	var st: Array[PackedVector2Array] = NetrunB4Marks.cur_strokes(cfg, m["cur"], 7)
	assert_eq(st.size(), 0, "A-210: no ring and no arrow over the current room")


func test_pen_inks_match_the_state_colours() -> void:
	assert_eq(GreasePencilMark.ink_color(NetrunB4Marks.pen_ink(NetrunStreetInk.STATE_WALKED)), NetrunStreetInk.WALKED, "walked lime")
	assert_eq(GreasePencilMark.ink_color(NetrunB4Marks.pen_ink(NetrunStreetInk.STATE_NEXT)), NetrunStreetInk.NEXT, "next orange")
	assert_eq(GreasePencilMark.ink_color(NetrunB4Marks.pen_ink(NetrunStreetInk.STATE_HOVERED)), NetrunStreetInk.HOVERED, "hovered pink")


func test_outlines_follow_the_camera() -> void:
	var s: StreetState = _street(2)
	_walk(s, 1)
	var o: Dictionary = _opens(s)
	var q: Dictionary = {}
	for id in o.keys():
		var r: Rect2 = o[id]
		q[id] = PackedVector2Array([r.position + Vector2(0, r.size.y), r.end, r.position + Vector2(r.size.x, 6), r.position + Vector2(0, -6)])
	var m: Dictionary = NetrunB4Marks.marks_of(cfg, s, o, -1, Rect2(), {"open": o, "quad": q, "close": false, "walks": {}})
	for rm: Dictionary in m["rooms"]:
		assert_eq(rm.get("quad"), q[int(rm["id"])], "room %d carries its projected opening" % int(rm["id"]))


func test_under_fill_is_deterministic_and_skips_rooms() -> void:
	var slots: Array = [{"at": 0.55, "w": cfg.lot_bu * 0.9, "tier": 0}]  # the middle of cell 5 of 10
	var a: Array[Dictionary] = NetrunUnderFill.plan(cfg, cfg.lot_bu * 10.0, slots, 42, "run")
	var b: Array[Dictionary] = NetrunUnderFill.plan(cfg, cfg.lot_bu * 10.0, slots, 42, "run")
	assert_eq(str(a), str(b), "same section, same fill")
	assert_ne(str(a), str(NetrunUnderFill.plan(cfg, cfg.lot_bu * 10.0, slots, 43, "run")), "another seed, another fill")
	var t0: int = 0
	var t1: int = 0
	for f: Dictionary in a:
		assert_true(NetrunUnderFill.KINDS.has(String(f["kind"])), "a known kind")
		if int(f["tier"]) == 0:
			t0 += 1
			assert_false(float(f["at0"]) < 0.55 and float(f["at1"]) > 0.55, "no fill over a room slot")
		else:
			t1 += 1
	assert_eq(t0, 9, "tier 0: every cell but the room's")
	assert_eq(t1, 10, "tier 1: every cell")


func test_under_fill_weights_and_neighbour_rule() -> void:
	var w := {"pipes": 1.0, "tunnel": 0.0, "strata": 1.0}
	for i in 20:
		assert_ne(NetrunUnderFill.pick(cfg, w, [], float(i) / 20.0), "tunnel", "a zero weight is never drawn")
	assert_eq(NetrunUnderFill.pick(cfg, {}, [], 0.5), "", "no weights, no fill")
	# the neighbour's kind is weighted up: with run_k > 1 it takes a bigger share of u
	var near_share: float = cfg.zr_e_fill_run_k / (cfg.zr_e_fill_run_k + 1.0)
	assert_eq(NetrunUnderFill.pick(cfg, {"pipes": 1.0, "strata": 1.0}, ["strata"], 1.0 - near_share + 0.01), "strata", "runs carry on")


# ---------------------------------------------------------------- E5: framing, the current room's light, the HUD

## A real campaign session (golden mode) on the first site's street, walked `steps` rooms.
func _session(steps: int) -> BCampaignSession:
	var g := BCampaignSession.new_campaign(3)
	var id: String = String(g.c.sites[0]["id"])
	var st: StreetState = StreetGenerator.generate(int(g.c.site(id)["seed"]), 2, StreetGenerator.options(0, false), C)
	st.site_id = id
	g.c.street = st
	g.ss = StreetSession.make(g.c, g.K)
	_walk(st, steps)
	return g


## A colour reads as red: a saturated hue within 0.06 of red (the threat's own hue).
func _is_red(c: Color) -> bool:
	return c.s > 0.5 and (c.h < 0.06 or c.h > 0.94)


func test_overview_frames_the_layers_round_the_current_one() -> void:
	var s: StreetState = _street(11)
	_walk(s, 3)
	var cur: int = BStreetStage.cur_layer(s)
	var ids: Array = STREET_VIEW.e_span_ids(s, cfg.zr_e_over_layers)
	for id in BStreetStage.counted(s):
		assert_true(ids.has(id), "the current room and its options framed")
	for li in s.layers.size():
		var inside: bool = li >= cur + cfg.zr_e_over_layers.x and li <= cur + cfg.zr_e_over_layers.y
		for n in s.layers[li]:
			if not BStreetStage.counted(s).has((n as StreetNodeState).id):
				assert_eq(ids.has((n as StreetNodeState).id), inside, "layer %d %s the overview" % [li, "in" if inside else "out of"])
	var sorted: Array = ids.duplicate()
	IdSort.sort_ids(sorted)
	assert_eq(ids, sorted, "id order")
	assert_lt(ids.size(), s.nodes().size(), "the overview no longer squeezes the whole run in")
	assert_eq(STREET_VIEW.e_span_ids(_street(11), cfg.zr_e_over_layers).is_empty(), false, "the street's start framed too")


func test_close_camera_is_face_on() -> void:
	if _shelved():
		return
	assert_lt(cfg.zr_e_close_yaw_deg, 15.0, "E5: the frontage row face-on, not down a crossing")
	assert_almost_eq(cfg.zr_e_close_fov_h_deg, rad_to_deg(2.0 * atan(18.0 / 40.0)), 0.05, "a 40 mm lens")
	assert_lt(cfg.zr_e_light_cur_k, cfg.zr_e_light_next_k, "the current room dimmer than the next ones")


func test_current_room_keeps_its_own_light() -> void:
	var kit := Color(0.22, 0.62, 1.0)
	assert_eq(NetrunELight.ours_col(cfg, kit, BStreetStage.Ring.YOU), kit.lerp(Palette.CELL_ACID, cfg.zr_e_ours_k), "ours: zr_e_ours_k")
	assert_eq(NetrunELight.ours_col(cfg, kit, BStreetStage.Ring.NEXT), kit, "the rest: the kit colour")
	assert_eq(NetrunELight.ours_col(cfg, kit, BStreetStage.Ring.YOU), kit, "shipped: no lime wash (the pen marks ours)")


func test_no_room_kind_is_red() -> void:
	for k in BStreetInfo.KIND_ORDER:
		var n := StreetNodeState.new()
		n.type = String(k)
		assert_false(_is_red(STREET_VIEW.kind_col(n)), "%s is not red" % k)
	assert_false(_is_red(BStreetLook.FINAL), "the final target is not red")
	assert_eq(BStreetLook.HEAT, Palette.HEAT_FLAGGED, "Heat in heat orange")


## POLISH1 S2: the hover card docks beside the room it shows (right of it, else left), never at the far edge.
func test_hover_card_docks_beside_its_room() -> void:
	var g: BCampaignSession = _session(2)
	var vs := Vector2(1600, 900)
	var hud := BStreetHud.new()
	add_child_autofree(hud)
	hud.build(g, vs)
	var pick: int = BStreetInfo.final_node(g.c.street).id
	hud.set_focus(pick, pick, pick)
	await get_tree().process_frame
	var gap: float = float(cfg.zr_e_kit_c_dock["pad"])
	var near_px: float = gap * 3.0
	for room in [Rect2(300, 300, 200, 120), Rect2(1000, 500, 220, 140)]:
		hud.dock([room] as Array[Rect2], vs, [50.0] as Array[float], room)
		await get_tree().process_frame
		var card: Rect2 = hud.card_rect()
		assert_true(card.has_area(), "the card is laid out")
		assert_false(card.intersects(room), "the card does not cover its room")
		var dx: float = maxf(maxf(room.position.x - card.end.x, card.position.x - room.end.x), 0.0)
		assert_lte(dx, near_px, "the card stands within %d px beside its room (x gap %.1f)" % [int(near_px), dx])
		assert_lte(absf(card.get_center().y - room.get_center().y), card.size.y * 0.5 + room.size.y * 0.5, "level with the room")


func test_hud_has_no_side_panels_and_no_legend_strip() -> void:
	var g: BCampaignSession = _session(2)
	var hud := BStreetHud.new()
	add_child(hud)
	hud.build(g, Vector2(1280, 720))
	for nm in ["RouteKey", "TypeKey", "FinalTarget"]:
		assert_null(hud.find_child(nm, true, false), "E5: no %s panel" % nm)
	assert_null(hud.find_child("StateLegend", true, false), "CO2-b1 (A-210): no state key under the street map")
	var col: Node = hud.find_child("Column", true, false)
	assert_eq(col.get_child_count(), 1, "the column is the hover card alone")
	# CO2-b7 row 9a: the target line is the final rack's hover card, not a floating strip
	var pick: int = BStreetInfo.final_node(g.c.street).id
	hud.set_focus(pick, pick, pick)
	assert_not_null(hud.find_child("TargetLine", true, false), "the final target is one line of the card")
	var lpos := RegEx.create_from_string(r"\bL\d|R-\d")
	var labels: Array = col.find_children("*", "Label", true, false)
	assert_null(hud.find_child("Minimap", true, false), "PTS1 NR7: no bottom-left mini-map")
	for l in labels:
		var t: String = (l as Label).text
		assert_null(lpos.search(t), "no layer numbers or room ids on the card or the map: '%s'" % t)
		assert_false(_is_red((l as Label).get_theme_color("font_color")), "no red words: '%s'" % t)
	var go: Button = hud.find_child("GoRoom", true, false)
	assert_false(go.visible, "PTS1 NR8: no GO button on the street")
	var head: Label = go.get_child(0).get_child(0)
	assert_eq(head.get_theme_color("font_color"), BStreetLook.ROUTE_HOVERED, "GO in the hovered accent, never the room's kind")
	hud.free()
	BView.free_buried()  # the cards set_focus buried (BGame frees them before a move; here, now)


func test_camera_side_follows_the_run_side() -> void:
	# NS1 (b): both cameras face the run's own frontage (side -1 or +1, never mirrored to the other side); a +1 run reads right
	# to left, and the street map turns with it
	var vs := Vector2(1920, 1080)
	var mid := Vector2(10, 20)
	for dir: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		for side: int in [-1, 1]:
			var look := Vector2(Vector2i(-dir.y, dir.x) * side)
			var lw3: Vector3 = CityIsoCamera.lot_to_world(cfg, mid + look) - CityIsoCamera.lot_to_world(cfg, mid)
			var lw := Vector2(lw3.x, lw3.z).normalized()
			var front3: Vector3 = CityIsoCamera.lot_to_world(cfg, mid + look * 0.5)
			for close: bool in [false, true]:
				var c: CityIsoCamera = BStreetStage.e_cam(cfg, mid, look, Vector2(dir), vs, Callable(), close)
				var f := Vector2(c.forward().x, c.forward().z).normalized()
				assert_gt(f.dot(lw), 0.0, "dir %s side %d close %s: the camera faces the run's frontage" % [str(dir), side, str(close)])
				var e: Vector3 = c.eye()
				assert_lt(Vector2(e.x - front3.x, e.z - front3.z).dot(lw), 0.0, "and stands on the street in front of it")
			assert_eq(BStreetStage.route_ltr(cfg, {"dir": dir, "frontage_side": side}), side == -1, "side %d reading order" % side)
	assert_eq(BStreetHud.mini_col(0, 8, false), 0, "left to right: the first layer at the left")
	assert_eq(BStreetHud.mini_col(0, 8, true), 7, "right to left: the first layer at the right")
	assert_eq(BStreetHud.mini_col(7, 8, true), 0)


# ---------------------------------------------------------------- E6: fit by room size, edge pointers, outlines

func _face_px(c: CityIsoCamera, box: Dictionary) -> float:
	# the projected width of a box's front face (the s edge at the face, at mid-height)
	var ctr: Vector3 = box["centre"]
	var h: Vector3 = box["half"]
	var t: Vector2 = box["t"]
	var sd: Vector2 = box["s"]
	var f: Vector2 = Vector2(ctr.x, ctr.z) - t * h.z
	var a: Vector2 = c.project(Vector3(f.x - sd.x * h.x, ctr.y, f.y - sd.y * h.x))
	var b: Vector2 = c.project(Vector3(f.x + sd.x * h.x, ctr.y, f.y + sd.y * h.x))
	return a.distance_to(b)


func test_close_view_is_sized_by_the_current_room() -> void:
	var vs := Vector2(1920, 1080)
	var safe := Rect2(16, 100, 1500, 900)
	var mid := Vector2(10, 20)
	var recs: Array = _run_recs(9, mid)
	var cur: Dictionary = recs[3]
	var grade: float = float((cur["box"] as Dictionary)["base"])
	var c0: CityIsoCamera = BStreetStage.e_cam(cfg, mid, Vector2(0, -1), Vector2(1, 0), vs, Callable(), true)
	var c: CityIsoCamera = BStreetStage.e_room_fit(cfg, c0, cur, safe, true, [], Vector3.INF, grade)
	var cb: Rect2 = BStreetStage.boxes_px(c, [cur])["rect"]
	assert_almost_eq(cb.size.x, vs.x * cfg.zr_e_close_room_frac, vs.x * cfg.zr_e_close_room_frac * 0.2,
		"the room (as the camera sees it) spans about zr_e_close_room_frac")
	var want_eye: float = grade + cfg.zr_e_close_eye_storeys * cfg.zr_floor_bu
	if cfg.zr_e_one_angle:
		assert_almost_eq(c.pitch_deg, c0.pitch_deg, 0.001, "A-192: the close view keeps the one angle (no eye height)")
	elif c.pitch_deg > cfg.zr_e_close_pitch_clamp.x and c.pitch_deg < cfg.zr_e_close_pitch_clamp.y:
		assert_almost_eq(c.eye().y, want_eye, 0.05, "the eye 1.5 storeys over grade")
	var inner: Rect2 = BStreetStage.fit_inner(cfg, safe)
	assert_almost_eq(cb.get_center().x, inner.get_center().x, cb.size.x * 0.15, "the room centred across")
	# the option set never widens it: the same camera with far rooms around
	var c2: CityIsoCamera = BStreetStage.e_room_fit(cfg, c0, cur, safe, true, recs, Vector3.INF, grade)
	assert_eq(str(c2.target), str(c.target), "close: the option set does not move the frame")
	assert_eq(c2.ortho, c.ortho, "nor widen it")


func test_overview_is_sized_by_the_current_room() -> void:
	var vs := Vector2(1920, 1080)
	var safe := Rect2(16, 100, 1500, 900)
	var mid := Vector2(10, 20)
	var recs: Array = _run_recs(9, mid)
	var cur: Dictionary = recs[4]
	var c0: CityIsoCamera = BStreetStage.e_cam(cfg, mid, Vector2(0, -1), Vector2(1, 0), vs)
	var c: CityIsoCamera = BStreetStage.e_room_fit(cfg, c0, cur, safe, false, recs.slice(2, 7))
	var px: float = _face_px(c, cur["box"])
	assert_almost_eq(px, vs.x * cfg.zr_e_over_room_frac, vs.x * 0.02, "the room spans zr_e_over_room_frac")
	assert_between(px, 150.0, 300.0, "rooms read at a usable size at 1920 (E9: the street band 1.4x)")
	assert_eq(c.pitch_deg, c0.pitch_deg, "the overview keeps its angle")
	# a deep section option is not in the fit: adding one changes nothing
	var deep: Dictionary = {"box": _box(mid + Vector2(0, -1), -3)}
	var c2: CityIsoCamera = BStreetStage.e_room_fit(cfg, c0, cur, safe, false, recs.slice(2, 7))
	var with_deep: Array = recs.slice(2, 7)
	with_deep.append(deep)
	assert_eq(str(c2.target), str(c.target), "pure")
	assert_eq(c2.ortho, BStreetStage.e_room_fit(cfg, c0, cur, safe, false, with_deep).ortho, "a section room never makes the frame bigger")


## PZ2ON: the pointers carry the shown numbers, which are off on the real-street lot by design (PZ2L4 note 1: zr_pz2_num_tags_on), so
## the rule is checked with the number tags on.
func test_off_frame_options_get_edge_pointers() -> void:
	var was: bool = cfg.zr_pz2_num_tags_on
	cfg.zr_pz2_num_tags_on = true
	_off_frame_pointers()
	cfg.zr_pz2_num_tags_on = was
	var s: StreetState = _street(11)
	_walk(s, 2)
	var below: Dictionary = {}
	for n in s.next_nodes():
		below[(n as StreetNodeState).id] = Rect2(400, 900, 100, 80)
	assert_eq(NetrunB4Marks.edge_pointers(cfg, s, below, Rect2(0, 0, 1000, 600)).size(), 0, "lot default (no number tags): no edge pointers")


func _off_frame_pointers() -> void:
	var s: StreetState = _street(11)
	_walk(s, 2)
	var nx: Array = []
	for n in s.next_nodes():
		nx.append((n as StreetNodeState).id)
	IdSort.sort_ids(nx)
	var bounds := Rect2(0, 0, 1000, 600)
	var rects: Dictionary = {}
	rects[nx[0]] = Rect2(400, 900, 100, 80)  # below the frame
	if nx.size() > 1:
		rects[nx[1]] = Rect2(400, 200, 100, 80)  # in frame
	var e: Array[Dictionary] = NetrunB4Marks.edge_pointers(cfg, s, rects, bounds)
	assert_eq(e.size(), 1, "only the off-frame option gets a pointer")
	assert_eq(int(e[0]["id"]), int(nx[0]))
	assert_eq(int(e[0]["n"]), int(NetrunB4Marks.pick_numbers(s)[nx[0]]), "it carries the room's number")
	var at: Vector2 = e[0]["at"]
	assert_almost_eq(at.y, bounds.end.y - cfg.zr_e_edge_inset_px, 0.01, "at the bottom edge")
	assert_gt((e[0]["dir"] as Vector2).y, 0.9, "pointing down at the room")
	assert_eq(NetrunB4Marks.edge_pointers(cfg, s, rects, Rect2()).size(), 0, "no bounds, no pointers")
	if nx.size() > 1:
		rects[nx[1]] = Rect2(400, -20, 100, 80)  # mostly in frame: its own tag shows, no second badge
		assert_eq(NetrunB4Marks.edge_pointers(cfg, s, rects, bounds).size(), 1, "a mostly seen room takes no pointer")


func test_room_outlines_by_state() -> void:
	assert_eq(NetrunB4Marks.frame_of(cfg, NetrunStreetInk.STATE_WALKED)["col"], NetrunStreetInk.WALKED, "walked lime")
	assert_eq(NetrunB4Marks.frame_of(cfg, NetrunStreetInk.STATE_NEXT)["col"], NetrunStreetInk.NEXT, "next orange")
	assert_eq(NetrunB4Marks.frame_of(cfg, NetrunStreetInk.STATE_HOVERED)["col"], NetrunStreetInk.HOVERED, "hovered pink")
	assert_almost_eq((NetrunB4Marks.frame_of(cfg, NetrunStreetInk.STATE_AHEAD)["col"] as Color).a, cfg.zr_e_frame_ahead_a, 0.001,
		"ahead dim")
	assert_true(bool(NetrunB4Marks.frame_of(cfg, NetrunStreetInk.STATE_CUT)["x"]), "cut off crossed out")
	assert_false(bool(NetrunB4Marks.frame_of(cfg, NetrunStreetInk.STATE_NEXT)["x"]))


func test_cameras_anchor_on_the_frontage() -> void:
	var mid := Vector2(10, 20)
	var front: Array = []
	for i in 3:
		front.append({"box": _box(mid + Vector2(i, -1), 0), "place": BStreetRun.PLACE_FRONTAGE})
	var slot: Dictionary = {"box": _box(mid + Vector2(1.2, -1), -2), "slot": {"tier": 1}}
	assert_eq(BStreetStage.e_anchor(front[2], front), front[2], "a frontage room anchors itself")
	assert_eq(BStreetStage.e_anchor(slot, front), front[1], "a section room: the nearest frontage room (the facade face-on)")
	assert_eq(BStreetStage.e_anchor(slot, []), slot, "no frontage: itself")
	# sized by its width across the view, whichever way its own face points
	var vs := Vector2(1920, 1080)
	var c0: CityIsoCamera = BStreetStage.e_cam(cfg, mid, Vector2(0, -1), Vector2(1, 0), vs, Callable(), true)
	var turned: Dictionary = {"box": (front[1]["box"] as Dictionary).duplicate()}
	turned["box"]["s"] = Vector2(0, 1)
	turned["box"]["t"] = Vector2(1, 0)
	var c: CityIsoCamera = BStreetStage.e_room_fit(cfg, c0, turned, Rect2(16, 100, 1500, 900), true)
	var r: Rect2 = BStreetStage.boxes_px(c, [turned])["rect"]
	assert_lt(r.size.x, vs.x * cfg.zr_e_close_room_frac * 1.6, "a side-on box is not blown up past the frame")


# ---------------------------------------------------------------- E8: the route in full, clear of the HUD; links in frame

func test_frame_is_cut_above_the_street_map() -> void:
	var safe := Rect2(16, 100, 1500, 900)
	var mini := Rect2(20, 840, 420, 230)
	var r: Rect2 = BStreetStage.clear_of(safe, [mini])
	assert_almost_eq(r.end.y, mini.position.y, 0.001, "the frame stops above the map")
	assert_eq(r.position, safe.position, "its top and left kept")
	assert_eq(BStreetStage.clear_of(safe, []), safe, "no panels: unchanged")
	assert_eq(BStreetStage.clear_of(safe, [Rect2(2000, 840, 10, 10)]), safe, "a panel off the frame changes nothing")


func test_links_stay_out_of_the_foreground() -> void:
	var bounds := Rect2(0, 0, 1000, 600)
	var map := Rect2(0, 450, 300, 150)
	var line := func(a: Vector2, b: Vector2) -> PackedVector2Array:
		var p := PackedVector2Array()
		for i in 21:
			p.append(a.lerp(b, float(i) / 20.0))
		return p
	var inside: PackedVector2Array = line.call(Vector2(400, 200), Vector2(700, 300))
	assert_eq(NetrunB4Marks.in_frame(inside, bounds, [map], 70.0), inside, "in frame: drawn whole")
	var out: PackedVector2Array = line.call(Vector2(500, 300), Vector2(900, 1400))
	var stub: PackedVector2Array = NetrunB4Marks.in_frame(out, bounds, [map], 70.0)
	assert_gt(stub.size(), 1, "one end off frame: a stub")
	assert_eq(stub[0], out[0], "from the end in frame")
	var ln := 0.0
	for i in range(1, stub.size()):
		ln += stub[i - 1].distance_to(stub[i])
	assert_almost_eq(ln, 70.0, 0.5, "the stub's length")
	assert_eq(NetrunB4Marks.in_frame(out, bounds, [map], 0.0).size(), 0, "no stub length: not drawn (the default)")
	var under: PackedVector2Array = line.call(Vector2(150, 520), Vector2(600, 200))
	var u: PackedVector2Array = NetrunB4Marks.in_frame(under, bounds, [map], 70.0)
	assert_false(map.has_point(u[0]), "never starting under the street map")
	assert_eq(u[0], under[under.size() - 1], "the stub runs from the end clear of it")
	var gone: PackedVector2Array = line.call(Vector2(-100, 700), Vector2(1200, 900))
	assert_eq(NetrunB4Marks.in_frame(gone, bounds, [map], 70.0).size(), 0, "no end in frame: not drawn")


func test_group_fit_shows_the_current_room_and_its_forks() -> void:
	if _shelved():
		return
	var vs := Vector2(1920, 1080)
	var safe := Rect2(16, 100, 1500, 740)
	var mid := Vector2(10, 20)
	var recs: Array = _run_recs(9, mid)
	var cur: Dictionary = recs[4]
	var group: Array = [cur, recs[5], {"box": _box(mid + Vector2(1, -1), -1)}]  # a fork one layer on, one a storey down
	for close: bool in [true, false]:
		var c0: CityIsoCamera = BStreetStage.e_cam(cfg, mid, Vector2(0, -1), Vector2(1, 0), vs, Callable(), close)
		var c1: CityIsoCamera = BStreetStage.e_room_fit(cfg, c0, cur, safe, close, recs.slice(2, 7), Vector3.INF,
			float((cur["box"] as Dictionary)["base"]))
		var c: CityIsoCamera = BStreetStage.e_group_fit(cfg, c1, group, safe, close)
		var b: Dictionary = BStreetStage.boxes_px(c, group)
		var inner: Rect2 = BStreetStage.fit_inner(cfg, safe)
		assert_true(bool(b["ok"]), "the group in front of the eye")
		assert_true(inner.grow(0.5).encloses(b["rect"]), "the current room and both forks in full (close %s)" % str(close))
		assert_almost_eq((b["rect"] as Rect2).get_center().x, inner.get_center().x, 4.0, "centred across")
		assert_eq(c.yaw_deg, c1.yaw_deg, "the yaw kept")
		assert_between(c.pitch_deg, cfg.zr_e_group_pitch_clamp.x, cfg.zr_e_group_pitch_clamp.y, "tilted within the clamp")
		assert_true(c.eye().y >= c1.eye().y - (c.ortho - c1.ortho) * 0.5, "the eye never slides down under the street")
		assert_true(c.ortho >= c1.ortho - 0.001, "it only ever pulls back")
		assert_true(c.ortho <= c1.ortho * (cfg.zr_e_close_group_max_k if close else cfg.zr_e_group_max_k) + 0.001, "never past the cap")
		assert_eq(str(BStreetStage.e_group_fit(cfg, c1, group, safe, close).target), str(c.target), "pure")
	var c2: CityIsoCamera = BStreetStage.e_cam(cfg, mid, Vector2(0, -1), Vector2(1, 0), vs)
	assert_eq(str(BStreetStage.e_group_fit(cfg, c2, [{}], safe, false).target), str(c2.target), "no boxes: unchanged")


func test_group_fit_never_pulls_back_past_its_cap() -> void:
	var vs := Vector2(1920, 1080)
	var safe := Rect2(16, 100, 1500, 740)
	var mid := Vector2(10, 20)
	var recs: Array = _run_recs(9, mid)
	var cur: Dictionary = recs[4]
	var far: Dictionary = {"box": _box(mid + Vector2(40, -1), 12)}  # a fork far down the street and high: not to be chased
	var c0: CityIsoCamera = BStreetStage.e_cam(cfg, mid, Vector2(0, -1), Vector2(1, 0), vs, Callable(), true)
	var c1: CityIsoCamera = BStreetStage.e_room_fit(cfg, c0, cur, safe, true, [], Vector3.INF, float((cur["box"] as Dictionary)["base"]))
	var c: CityIsoCamera = BStreetStage.e_group_fit(cfg, c1, [cur, far], safe, true)
	assert_eq(str(c.target), str(c1.target), "close: a group that cannot fit leaves the room fit (the fork keeps its pointer)")
	assert_eq(c.ortho, c1.ortho)
	var o0: CityIsoCamera = BStreetStage.e_cam(cfg, mid, Vector2(0, -1), Vector2(1, 0), vs)
	var o1: CityIsoCamera = BStreetStage.e_room_fit(cfg, o0, cur, safe, false, recs.slice(2, 7))
	var o: CityIsoCamera = BStreetStage.e_group_fit(cfg, o1, [cur, far], safe, false)
	assert_almost_eq(o.ortho, o1.ortho * cfg.zr_e_group_max_k, 0.001, "overview: stops at the cap")


func test_edge_pointer_is_lifted_off_a_hud_panel() -> void:
	var map := Rect2(0, 450, 300, 150)
	var edges: Array[Dictionary] = [{"id": 1, "n": 1, "at": Vector2(150, 560), "dir": Vector2(0, 1)},
		{"id": 2, "n": 2, "at": Vector2(700, 560), "dir": Vector2(0, 1)}]
	var got: Array[Dictionary] = NetrunB4Marks.clear_pointers(edges, [map], cfg)
	assert_almost_eq((got[0]["at"] as Vector2).y, map.position.y - cfg.zr_e_edge_inset_px, 0.001, "over the map: lifted above it")
	assert_eq(got[1]["at"], edges[1]["at"], "clear of it: at the frame's edge")
	assert_eq(edges[0]["at"], Vector2(150, 560), "the input untouched")


# ---------------------------------------------------------------- E9: close scale, ground links, leader

func test_close_room_is_capped_in_height() -> void:
	var vs := Vector2(1920, 1080)
	var mid := Vector2(10, 20)
	var recs: Array = _run_recs(9, mid)
	var cur: Dictionary = recs[4]
	var c0: CityIsoCamera = BStreetStage.e_cam(cfg, mid, Vector2(0, -1), Vector2(1, 0), vs, Callable(), true)
	var c1: CityIsoCamera = BStreetStage.e_room_fit(cfg, c0, cur, Rect2(16, 100, 1500, 740), true, [], Vector3.INF,
		float((cur["box"] as Dictionary)["base"]))
	var c: CityIsoCamera = BStreetStage.e_cap_height(cfg, c1, cur)
	var r: Rect2 = BStreetStage.boxes_px(c, [cur])["rect"]
	assert_true(r.size.y <= vs.y * cfg.zr_e_close_room_h_max + 0.5, "the room at most zr_e_close_room_h_max of the height")
	assert_eq(c.yaw_deg, c1.yaw_deg, "the angle kept")
	assert_eq(c.pitch_deg, c1.pitch_deg)
	assert_eq(BStreetStage.e_cap_height(cfg, c1, {}).ortho, c1.ortho, "no room: unchanged")
	assert_between(cfg.zr_e_close_pitch_deg, 6.0, 10.0, "A-192: the close camera looks 6-10 deg down")


func test_links_run_along_the_ground() -> void:
	var a := Vector2(300, 400)
	var b := Vector2(700, 250)
	var p: PackedVector2Array = NetrunB4Marks.ground_path(cfg, a, b)
	assert_eq(p[0], a, "from the first pin")
	assert_eq(p[p.size() - 1], b, "to the second")
	var low: float = maxf(a.y, b.y) + cfg.zr_e_link_drop_px
	for q in p:
		assert_true(q.y <= low + 0.001, "never under its ground line")
	var lows := 0
	for q in p:
		if absf(q.y - low) < 0.001:
			lows += 1
	assert_gt(lows, 10, "it runs across at the ground line, under both rooms")
	for i in range(1, p.size()):
		assert_true(p[i - 1].distance_to(p[i]) <= NetrunB4Marks.LINK_STEP + 0.001, "sampled for the pen and the trim")
	assert_eq(NetrunB4Marks.ground_path(cfg, a, b), p, "pure")


func test_hover_card_leader_reaches_its_room() -> void:
	if _shelved():
		return
	var card := Rect2(1400, 100, 500, 420)
	var room := Rect2(600, 300, 200, 120)
	var l: PackedVector2Array = NetrunB4Marks.leader(card, room)
	assert_almost_eq(l[0].x, card.position.x, 0.001, "from the card's edge facing the room")
	assert_true(room.grow(0.5).has_point(l[1]), "to the room")
	assert_true(card.grow(0.5).has_point(l[0]))


# ---------------------------------------------------------------- E10: the section cut

func test_cut_set_is_every_reachable_room() -> void:
	var s: StreetState = _street(11)
	_walk(s, 2)
	var got: Array[int] = BStreetStage.e_cut_set(s)
	var r: Dictionary = BStreetStage.reach(s)
	for id in r.keys():
		assert_true(got.has(int(id)), "reachable room %d is cut open" % int(id))
	assert_true(got.has(s.pos), "the current room")
	for id in s.path:
		assert_true(got.has(int(id)), "the walked rooms")
	for n in s.nodes():
		if BStreetStage.ring(s, n.id, r) == BStreetStage.Ring.CUT:
			assert_false(got.has(n.id), "a cut-off room stays shut (%d)" % n.id)
	var sorted: Array[int] = got.duplicate()
	sorted.sort()
	assert_eq(got, sorted, "sorted ids")
	assert_eq(BStreetStage.e_cut_set(s), got, "pure")


func test_cut_plane_stands_at_the_kerb_and_lays_the_ground_open() -> void:
	var mid := Vector2(10, 20)
	var rooms: Dictionary = {}
	var ids: Array = []
	for i in 5:
		var rec: Dictionary = {"box": _box(mid + Vector2(i - 2, -1), i % 2), "place": BStreetRun.PLACE_FRONTAGE}
		rooms[i] = rec
		ids.append(i)
	rooms[9] = {"box": _box(mid + Vector2(4, 0), -3), "slot": {"tier": 1}}  # a section room far along, under grade
	ids.append(9)
	var grade: float = float((rooms[0]["box"] as Dictionary)["base"])
	var pl: Dictionary = BStreetStage.e_cut_plane(cfg, rooms, ids, Vector2(0, -1), grade)
	assert_false(pl.is_empty())
	var n: Vector2 = pl["n"]
	var lw: Vector3 = CityIsoCamera.lot_to_world(cfg, Vector2(0, -1)) - CityIsoCamera.lot_to_world(cfg, Vector2.ZERO)
	assert_almost_eq(n.dot(-Vector2(lw.x, lw.z).normalized()), 1.0, 0.001, "its normal toward the camera")
	var off: float = pl["off"]
	var span: Vector4 = pl["span"]
	var earth: Vector4 = pl["earth"]
	var ax := Vector2(-n.y, n.x)
	var front: float = -INF
	for id in ids:
		for w: Vector3 in BStreetRooms.corners(rooms[id]["box"]):
			var a: float = ax.dot(Vector2(w.x, w.z))
			assert_between(a, span.x, span.y, "every room of the set inside the span (along)")
			assert_between(w.y, span.z, span.w, "and in height")
			assert_true(n.dot(Vector2(w.x, w.z)) < off, "every room of the set whole, behind the plane")
			front = maxf(front, n.dot(Vector2(w.x, w.z)))
	assert_almost_eq(off - front, cfg.zr_e_cut_kerb_bu, 0.001, "the plane at the kerb: zr_e_cut_kerb_bu before the frontmost face")
	assert_almost_eq(earth.x, grade, 0.001, "the ground block's top is the grade")
	for w: Vector3 in BStreetRooms.corners(rooms[9]["box"]):
		assert_true(w.y >= earth.y and n.dot(Vector2(w.x, w.z)) > earth.z, "the room under grade lies in the ground block")
	assert_true(earth.y <= grade - cfg.zr_e_cut_earth_min_bu + 0.001, "at least zr_e_cut_earth_min_bu deep")
	assert_true(BStreetStage.e_cut_plane(cfg, {}, [], Vector2(0, -1)).is_empty(), "no box: no plane")
	assert_eq(str(BStreetStage.e_cut_plane(cfg, rooms, ids, Vector2(0, -1), grade)), str(pl), "pure")


# ---------------------------------------------------------------- E11: one angle, the whole run, plain cut-off rooms

func test_close_and_overview_share_one_long_lens_angle() -> void:
	var vs := Vector2(1920, 1080)
	var o: CityIsoCamera = BStreetStage.e_cam(cfg, Vector2(10, 20), Vector2(0, -1), Vector2(1, 0), vs)
	var z: CityIsoCamera = BStreetStage.e_cam(cfg, Vector2(10, 20), Vector2(0, -1), Vector2(1, 0), vs, Callable(), true)
	assert_true(cfg.zr_e_one_angle)
	assert_almost_eq(z.yaw_deg, o.yaw_deg, 0.001, "A-192: the close view is a zoom of the overview (yaw)")
	assert_almost_eq(z.pitch_deg, o.pitch_deg, 0.001, "pitch")
	assert_almost_eq(z.fov_deg, o.fov_deg, 0.001, "lens")
	assert_between(cfg.zr_e_yaw_deg, 8.0, 12.0, "a slight oblique along the street")
	assert_between(cfg.zr_e_pitch_deg, 6.0, 10.0, "6-10 deg down")
	assert_true(cfg.zr_e_fov_h_deg <= 24.0, "a long lens")


func test_level_fit_frames_every_room_without_tilting() -> void:
	var vs := Vector2(1920, 1080)
	var safe := Rect2(16, 100, 1500, 740)
	var mid := Vector2(10, 20)
	var recs: Array = _run_recs(9, mid)
	recs.append({"box": _box(mid + Vector2(0, 0), -3)})  # one deep under grade
	var c0: CityIsoCamera = BStreetStage.e_cam(cfg, mid, Vector2(0, -1), Vector2(1, 0), vs)
	var c1: CityIsoCamera = BStreetStage.e_room_fit(cfg, c0, recs[4], safe, false, recs.slice(0, 9))
	var c: CityIsoCamera = BStreetStage.e_level_fit(cfg, c1, recs, safe, cfg.zr_e_group_y_k, cfg.zr_e_over_max_k)
	var b: Dictionary = BStreetStage.boxes_px(c, recs)
	assert_true(bool(b["ok"]))
	assert_true(BStreetStage.fit_inner(cfg, safe).grow(0.5).encloses(b["rect"]), "the whole run in frame, the deep room too")
	assert_eq(c.pitch_deg, c1.pitch_deg, "never tilted (the deep room shows through the ground cut)")
	assert_eq(c.yaw_deg, c1.yaw_deg)
	assert_true(c.ortho <= c1.ortho * cfg.zr_e_over_max_k + 0.001, "within its cap")
	assert_eq(str(BStreetStage.e_level_fit(cfg, c1, recs, safe, cfg.zr_e_group_y_k, cfg.zr_e_over_max_k).target), str(c.target), "pure")
	assert_eq(str(BStreetStage.e_level_fit(cfg, c1, [{}], safe, 0.5, 2.0).target), str(c1.target), "no boxes: unchanged")


func test_cut_off_rooms_are_plain_facade() -> void:
	var s: StreetState = _street(2)
	_walk(s, 2)
	var o: Dictionary = _opens(s)
	var q: Dictionary = {}
	for id in o.keys():
		var r: Rect2 = o[id]
		q[id] = PackedVector2Array([r.position + Vector2(0, r.size.y), r.end, r.position + Vector2(r.size.x, 0), r.position])
	var m: Dictionary = NetrunB4Marks.marks_of(cfg, s, o, -1, Rect2(), {"open": o, "quad": q, "close": false, "walks": {}})
	assert_true(cfg.zr_e_cut_off_plain)
	assert_eq((m.get("cut_quads", []) as Array).size(), 0, "A-192 (1): no crossed-out outline")
	var reach: Dictionary = BStreetStage.reach(s)
	var any_cut := false
	for n in s.nodes():
		if BStreetStage.ring(s, n.id, reach) == BStreetStage.Ring.CUT:
			any_cut = true
			for rm: Dictionary in m["rooms"]:
				assert_ne(int(rm["id"]), n.id, "no pin or tag on cut-off room %d" % n.id)
	assert_true(any_cut, "the street has a cut-off room to check")


# ---------------------------------------------------------------- E11b: the underground plan, section framing, no labels

func _overlap(p: Dictionary, q: Dictionary) -> bool:
	return float(p["x0"]) < float(q["x1"]) - 0.0001 and float(q["x0"]) < float(p["x1"]) - 0.0001 \
		and float(p["z0"]) < float(q["z1"]) - 0.0001 and float(q["z0"]) < float(p["z1"]) - 0.0001


func test_under_stub_is_banded_continuous_and_deterministic() -> void:
	var edge := {"length_m": 180.0, "seed": 7, "key": "run_a"}
	var a: Dictionary = NetrunUnderStub.slots_along(cfg, edge)
	assert_eq(str(a), str(NetrunUnderStub.slots_along(cfg, edge)), "the same edge, the same plan")
	assert_ne(str(a), str(NetrunUnderStub.slots_along(cfg, {"length_m": 180.0, "seed": 8, "key": "run_a"})), "another seed")
	var st: Array = a["strata"]
	for i in st.size():
		for j in range(i + 1, st.size()):
			if not (bool(st[i]["band"]) or bool(st[j]["band"])):
				assert_false(_overlap(st[i], st[j]), "no two strata overlap (%s, %s)" % [st[i]["id"], st[j]["id"]])
	var b: PackedFloat32Array = cfg.zr_e_ug_bands_m
	for band in b.size():
		var d: float = (b[band] + (b[band - 1] if band > 0 else 0.0)) * 0.5
		var at := 0.0
		while at < 180.0:
			var hit := false
			for s: Dictionary in st:
				if at >= float(s["x0"]) - 0.001 and at <= float(s["x1"]) + 0.001 and d >= float(s["z0"]) and d <= float(s["z1"]):
					hit = true
			assert_true(hit, "band %d is continuous: something at %.0f m" % [band, at])
			at += 7.5
	var kinds: Dictionary = {}
	for s: Dictionary in st:
		kinds[String(s["kind"])] = true
	for s: Dictionary in st:
		kinds[String(s["form"])] = true
		for f: String in ["id", "kind", "form", "material", "zone", "room", "band", "lot0", "lot1", "x0", "x1", "y0", "y1", "z0", "z1", "path"]:
			assert_true(s.has(f), "PG8a's stratum field %s" % f)
	for k: String in ["utility", "basement", "footing", "sewer", "rock", "metro", "station"]:
		assert_true(kinds.has(k), "a %s run" % k)
	for k: String in ["edge", "lot_m", "lots", "strata", "slots"]:
		assert_true(a.has(k), "PG8a's to_dict field %s" % k)
	for sl: Dictionary in a["slots"]:
		assert_true(NetrunUnderStub.HOSTS.has(String(sl["kind"])), "slots are host volumes only")
	assert_eq((NetrunUnderStub.slots_along(cfg, {"length_m": 0.5})["strata"] as Array).size(), 0, "too short: nothing")


func test_section_rooms_are_laid_into_host_volumes() -> void:
	var mid := Vector2(10, 20)
	var rooms: Dictionary = {}
	for i in 4:
		rooms[10 + i] = {"box": _box_m(mid + Vector2(i - 2, -1), 1), "place": BStreetRun.PLACE_FRONTAGE}
	var grade: float = float((rooms[10]["box"] as Dictionary)["base"]) - cfg.zr_floor_bu
	for i in 5:
		rooms[20 + i] = {"box": _box_m(mid + Vector2(i - 2, 2), -2), "slot": {"tier": i % 2}}  # build's two tiers, spread in depth
	var got: Dictionary = BStreetStage.e_layout_under(cfg, rooms, Vector2(0, -1), grade, 11, "k")
	assert_false(got.is_empty())
	var out: Dictionary = got["rooms"]
	var plan: Dictionary = got["plan"]
	var n: Vector2 = plan["n"]
	var ax: Vector2 = plan["ax"]
	for i in 4:
		assert_eq(str(out[10 + i]), str(rooms[10 + i]), "a frontage room is untouched")
	var fronts: Array[float] = []
	var spans: Array[Vector4] = []
	for i in 5:
		var rec: Dictionary = out[20 + i]
		assert_true(rec.has("host"), "section room %d has a host volume" % (20 + i))
		var lo := INF
		var hi := -INF
		var f := -INF
		for w: Vector3 in BStreetRooms.corners(rec["box"]):
			lo = minf(lo, ax.dot(Vector2(w.x, w.z)))
			hi = maxf(hi, ax.dot(Vector2(w.x, w.z)))
			f = maxf(f, n.dot(Vector2(w.x, w.z)))
		fronts.append(f)
		var inside := false
		for st: Dictionary in plan["strata"]:
			if String(st["kind"]) == String(rec["host"]) and lo >= float(st["a0"]) - 0.001 and hi <= float(st["a1"]) + 0.001 \
					and float((rec["box"] as Dictionary)["base"]) >= float(st["y0"]) - 0.001 and float((rec["box"] as Dictionary)["top"]) <= float(st["y1"]) + 0.001:
				inside = true
		assert_true(inside, "room %d lies inside a %s volume" % [20 + i, rec["host"]])
		spans.append(Vector4(lo, hi, float((rec["box"] as Dictionary)["base"]), float((rec["box"] as Dictionary)["top"])))
	for i in 5:
		assert_almost_eq(fronts[i], float(plan["front"]), 0.001, "one plane: the frontage's front line")
		for j in range(i + 1, 5):
			var p: Vector4 = spans[i]
			var q: Vector4 = spans[j]
			assert_false(p.x < q.y - 0.001 and q.x < p.y - 0.001 and p.z < q.w - 0.001 and q.z < p.w - 0.001, "no two rooms overlap")
	assert_eq(str(BStreetStage.e_layout_under(cfg, rooms, Vector2(0, -1), grade, 11, "k")), str(got), "pure")
	var none: Dictionary = {10: rooms[10]}
	assert_true(BStreetStage.e_layout_under(cfg, none, Vector2(0, -1), grade, 11, "k").is_empty(), "no section room: {}")


func test_section_frame_keeps_rooms_readable() -> void:
	if _shelved():
		return
	var vs := Vector2(1920, 1080)
	var recs: Array = _run_recs(9, Vector2(10, 20))
	var c: CityIsoCamera = BStreetStage.e_cam(cfg, Vector2(10, 20), Vector2(0, -1), Vector2(1, 0), vs)
	var cap: float = BStreetStage.e_h_cap(c, recs, cfg.zr_e_over_room_h_min)
	var h: float = float((recs[0]["box"] as Dictionary)["top"]) - float((recs[0]["box"] as Dictionary)["base"])
	assert_almost_eq(h / (cap * vs.y / vs.x), cfg.zr_e_over_room_h_min, 0.0001, "at the cap a room is the minimum share")
	assert_eq(BStreetStage.e_h_cap(c, [{}], 0.1), INF, "no box: no cap")
	var base: Vector3 = (recs[4]["box"] as Dictionary)["centre"]
	var safe := Rect2(16, 100, 1500, 740)
	var g: CityIsoCamera = BStreetStage.e_grade_at(cfg, c, base, safe)
	var inner: Rect2 = BStreetStage.fit_inner(cfg, safe)
	assert_almost_eq(g.project(base).y, inner.position.y + inner.size.y * cfg.zr_e_grade_y_k, 1.0, "the grade at zr_e_grade_y_k")
	assert_eq(g.pitch_deg, c.pitch_deg, "never tilted")
	assert_between(cfg.zr_e_close_room_h_min, 0.15, 0.25, "close rooms 15-25 % of the height")


func test_no_room_labels_on_the_e_street() -> void:
	var s: StreetState = _street(3)
	_walk(s, 1)
	var o: Dictionary = _opens(s)
	assert_false(cfg.zr_e_room_tags, "A-195 (1)")
	for close: bool in [false, true]:
		var m: Dictionary = NetrunB4Marks.marks_of(cfg, s, o, -1, Rect2(), {"open": o, "close": close, "walks": {}})
		assert_eq((m.get("tags", []) as Array).size(), 0, "no name tags (close %s)" % str(close))


func test_under_mesh_draws_strata_and_outlines() -> void:
	if _shelved():
		return
	var plan := {"strata": [{"kind": "basement", "a0": 0.0, "a1": 10.0, "y0": -6.0, "y1": -1.0},
		{"kind": "rock", "a0": 0.0, "a1": 10.0, "y0": -20.0, "y1": -6.0}], "n": Vector2(0, 1), "ax": Vector2(-1, 0), "grade": 0.0}
	var voids: Array[Dictionary] = [_box(Vector2(2, 2), -2)]
	var m: ArrayMesh = CityStreetRooms.under_mesh(cfg, plan, voids, -5.0, 0.0)
	assert_not_null(m)
	var v: PackedVector3Array = m.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	assert_eq(v.size(), 6 * (2 * 5 + 4 + 1), "two strata and their outlines, a void's outline, the grade line")
	assert_eq(m.surface_get_arrays(0)[Mesh.ARRAY_VERTEX], CityStreetRooms.under_mesh(cfg, plan, voids, -5.0, 0.0).surface_get_arrays(0)[Mesh.ARRAY_VERTEX], "pure")
	assert_null(CityStreetRooms.under_mesh(cfg, {}, voids, 0.0, 0.0), "no plan: nothing")
