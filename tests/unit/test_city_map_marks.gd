extends GutTest
## Art lane B, B-106 (the integrated city map): CityMapMarks lays the map's marks as 3D light: every station outlined on its
## real building in its state's colour (ours with a light column), the links along the real streets (ours solid lime, the rest
## dashed), a called raid's route as evenly spaced dots with the TARGET / THEN / END rings at its stops. The geometry is pure
## and exact; the marks are read from the session (view only); every size from CityConfig zr_mm_*.

const EPS := 0.0001

var _cfg: CityConfig = null


func before_all() -> void:
	_cfg = CityView3D.CONFIG


func _session() -> BCampaignSession:
	return BCampaignSession.new_campaign(7, null, null, BCitySource.maker())


func _places(gs: BCampaignSession) -> Dictionary:
	var out: Dictionary = {}
	for s in gs.c.sites:
		var p: Dictionary = gs.city.site_place(String(s["id"]))
		if not p.is_empty():
			out[String(s["id"])] = p
	var home: Dictionary = gs.city.place_at(0, gs.city.our_row)
	if not home.is_empty():
		out["_home"] = home
	return out


func test_dots_are_evenly_spaced_along_the_route() -> void:
	var pts := PackedVector3Array([Vector3.ZERO, Vector3(10, 0, 0), Vector3(10, 0, 7)])
	var d: PackedVector3Array = CityMapMarks.dots_along(pts, 2.0)
	assert_eq(d.size(), 9, "17 BU of route at 2 BU: the start and 8 more")
	assert_true(d[0].is_equal_approx(Vector3.ZERO), "the first dot at the source")
	assert_true(d[6].is_equal_approx(Vector3(10, 0, 2)), "spacing carries round the corner")
	for i in range(1, d.size()):
		var walked: float = absf(d[i].x - d[i - 1].x) + absf(d[i].z - d[i - 1].z)
		assert_almost_eq(walked, 2.0, EPS, "every dot one step on along the street")


func test_dashes_and_gaps_alternate() -> void:
	var pts := PackedVector3Array([Vector3.ZERO, Vector3(20, 0, 0)])
	var parts: Array[PackedVector3Array] = CityMapMarks.dashed(pts, 4.0, 3.0)
	assert_eq(parts.size(), 3, "dash 0-4, 7-11, 14-18")
	assert_almost_eq(parts[1][0].x, 7.0, EPS, "the second dash after a gap")
	assert_almost_eq(parts[2][parts[2].size() - 1].x, 18.0, EPS, "the last dash ends at its own length")


func test_ribbon_and_ring_geometry() -> void:
	var r: ArrayMesh = CityMapMarks.ribbon_mesh(PackedVector3Array([Vector3.ZERO, Vector3(5, 1, 0)]), 2.0, Palette.CELL_ACID)
	var v: PackedVector3Array = r.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	assert_eq(v.size(), 4, "two points, two sides")
	assert_almost_eq(v[0].distance_to(v[1]), 2.0, EPS, "the ribbon is its width across")
	assert_null(CityMapMarks.ribbon_mesh(PackedVector3Array([Vector3.ZERO]), 1.0, Palette.CELL_ACID), "one point: no ribbon")
	var ring: PackedVector3Array = CityMapMarks.ring_points(Vector3(1, 2, 3), 4.0, 16)
	assert_true(ring[0].is_equal_approx(ring[16]), "the ring closes")
	for p in ring:
		assert_almost_eq(Vector2(p.x - 1, p.z - 3).length(), 4.0, EPS, "on the radius")


## The marks read the session: each station once in its state, ours solid, a called raid's route with TARGET first, THEN after
## it and END at our HQ; the same session gives the same marks.
func test_marks_follow_the_session() -> void:
	var gs := _session()
	if gs.city == null:
		pass_test("no city mode here")
		return
	var places: Dictionary = _places(gs)
	var m: Dictionary = CityMapMarks.marks_for(gs, places, PackedVector2Array())
	assert_eq((m["sites"] as Array).size(), places.size() - 1, "every station but our HQ")
	for s: Dictionary in m["sites"]:
		assert_eq(String(s["state"]), gs.site_state(gs.c.site(String(s["id"]))), "station %s in its state" % s["id"])
	assert_false((m["links"] as Array).is_empty(), "the stations are linked along the streets")
	assert_true((m["stops"] as Array).is_empty(), "no raid called: no stops")
	var claimed: Array[String] = []
	var ids: Array = places.keys()
	IdSort.sort_ids(ids)
	for id in ids:
		if String(id) != "_home":
			claimed.append(String(id))
		if claimed.size() == 3:
			break
	gs.c.rctx = {"route": {"path": [], "sites": [{"id": claimed[0], "claimed": false, "source": true},
		{"id": claimed[1], "claimed": true, "source": false}, {"id": claimed[2], "claimed": true, "source": false}]}}
	var route: PackedVector2Array = PackedVector2Array([Vector2(1, 1), Vector2(4, 1)])
	var m2: Dictionary = CityMapMarks.marks_for(gs, places, route)
	var stops: Array = m2["stops"]
	assert_eq(stops.size(), 3, "two claimed stops and our HQ")
	assert_eq([String(stops[0]["role"]), String(stops[1]["role"]), String(stops[2]["role"])],
		[CityMapMarks.R_TARGET, CityMapMarks.R_THEN, CityMapMarks.R_END], "TARGET > THEN > END")
	assert_eq(String(stops[0]["id"]), claimed[1], "the source is no stop")
	assert_eq(str(CityMapMarks.marks_for(gs, places, route)), str(m2), "deterministic")


func test_laid_marks_name_each_part() -> void:
	var mk := CityMapMarks.new(_cfg)
	add_child_autofree(mk)
	var cell := Rect2i(2, 2, 2, 2)
	mk.show_marks({"sites": [{"id": "A1", "cell": cell, "state": "claimed"}, {"id": "B1", "cell": Rect2i(6, 2, 2, 2), "state": "open"}],
		"home": Rect2i(0, 0, 1, 1), "links": [{"lots": PackedVector2Array([Vector2(1, 1), Vector2(9, 1)]), "ours": true},
		{"lots": PackedVector2Array([Vector2(1, 3), Vector2(30, 3)]), "ours": false}],
		"route": PackedVector2Array([Vector2(1, 5), Vector2(9, 5)]),
		"stops": [{"id": "A1", "cell": cell, "role": CityMapMarks.R_TARGET}, {"id": "_home", "cell": Rect2i(0, 0, 1, 1), "role": CityMapMarks.R_END}]},
		Callable())
	var names: PackedStringArray = mk.mark_names()
	for want in ["MarkFoot_A1", "MarkFoot_B1", "MarkFoot__home"]:
		assert_true(names.has(want), "%s laid" % want)
	for want in ["MarkRing_target", "MarkRing_end"]:
		assert_eq(names.has(want), not _cfg.zr_mm_stops_screen, "%s is 3D only when the stops are not drawn in screen space" % want)
	assert_eq(mk.stop_rings.size(), 2, "both stops' rings for the map's screen-space draw")
	assert_eq(String(mk.stop_rings[0]["role"]), CityMapMarks.R_TARGET, "the TARGET first")
	assert_eq((mk.stop_rings[0]["parts"] as Array).size(), 5, "the TARGET: its ring and four hairs")
	assert_eq((mk.stop_rings[0]["parts"][0] as PackedVector3Array).size(), _cfg.zr_mm_ring_n + 1, "the ring closed")
	assert_true(CityMapMarks.stop_colour(CityMapMarks.R_TARGET).is_equal_approx(Palette.PENCIL_THREAT), "TARGET corp red")
	assert_true(CityMapMarks.stop_colour(CityMapMarks.R_END).is_equal_approx(Palette.CELL_PINK), "END our pink")
	assert_eq(names.has("MarkRoute"), not _cfg.zr_mm_route_screen, "the route is 3D only when not drawn in screen space")
	assert_eq(mk.route_world.size(), 2, "the route's world points for the map's screen-space line")
	assert_almost_eq(mk.route_world[0].y - mk.route_world[1].y, 0.0, EPS, "at one height on flat ground")
	assert_almost_eq(mk.route_world[0].y, _cfg.zr_mm_lift_bu + _cfg.zr_mm_stop_float_bu + _cfg.zr_mm_over_lift_bu, EPS,
		"at the stop rings' float")
	var links: int = 0
	for n in names:
		if n.begins_with(CityMapMarks.P_LINK):
			links += 1
	assert_gt(links, 2, "ours one ribbon, the other dashed into several")
	mk.clear()
	await get_tree().process_frame
	assert_eq(mk.mark_names().size(), 0, "cleared")


func test_a_stop_ring_keeps_its_screen_minimum() -> void:
	var mk: CityMapMarks = autofree(CityMapMarks.new(_cfg))
	var bpp: float = 2.0
	assert_almost_eq(mk.ring_r(Rect2i(0, 0, 1, 1), bpp), _cfg.zr_mm_ring_min_px * bpp, EPS,
		"a one-lot site's ring is zr_mm_ring_min_px on screen")
	var big := Rect2i(0, 0, 400, 400)
	assert_almost_eq(mk.ring_r(big, bpp), Vector2(big.size).length() * 0.5 * _cfg.lot_bu * _cfg.zr_mm_ring_r_k, EPS,
		"a big cell's ring follows the cell")


func test_sizes_come_from_config() -> void:
	var c: CityConfig = _cfg.duplicate()
	c.zr_mm_foot_w_px = 3.0
	var mk := CityMapMarks.new(c)
	add_child_autofree(mk)
	mk.show_marks({"sites": [{"id": "A1", "cell": Rect2i(0, 0, 1, 1), "state": "open"}]}, Callable(), 2.0)
	var mi: MeshInstance3D = mk.get_node("MarkFoot")
	var v: PackedVector3Array = (mi.mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	assert_almost_eq(v[0].distance_to(v[1]), 6.0, EPS, "the outline is zr_mm_foot_w_px wide on screen (3 px at 2 BU per px)")
	assert_true(CityMapMarks.state_colour("claimed").is_equal_approx(Palette.CELL_ACID), "ours lime (Palette)")


func test_marks_draw_as_one_mesh_per_kind() -> void:
	var mk := CityMapMarks.new(_cfg)
	add_child_autofree(mk)
	var sites: Array = []
	for i in 12:
		sites.append({"id": "S%d" % i, "cell": Rect2i(i * 3, 0, 2, 2), "state": "claimed" if i % 2 == 0 else "open"})
	mk.show_marks({"sites": sites, "links": [{"lots": PackedVector2Array([Vector2(0, 5), Vector2(60, 5)]), "ours": false}]}, Callable())
	assert_gt(mk.mark_names().size(), 20, "many parts")
	assert_eq(mk.get_child_count(), 2, "drawn as two meshes: the footprints and the links")


## Critic r1 C3: with the map view's inks, an open link is one solid ribbon in the open ink and a locked one dashed; the
## outlines take the state inks.
func test_c3_inks_open_links_solid_locked_dashed() -> void:
	var inks: Dictionary = BMapLook.mark_inks()
	var mk := CityMapMarks.new(_cfg)
	add_child_autofree(mk)
	mk.show_marks({"sites": [], "inks": inks, "links": [{"lots": PackedVector2Array([Vector2(0, 5), Vector2(60, 5)]), "ours": false, "open": true}]}, Callable())
	var open_parts: int = 0
	for n in mk.mark_names():
		if n.begins_with(CityMapMarks.P_LINK):
			open_parts += 1
	assert_eq(open_parts, 1, "an open link is one solid ribbon")
	mk.show_marks({"sites": [], "inks": inks, "links": [{"lots": PackedVector2Array([Vector2(0, 5), Vector2(60, 5)]), "ours": false, "open": false}]}, Callable())
	var locked_parts: int = 0
	for n in mk.mark_names():
		if n.begins_with(CityMapMarks.P_LINK):
			locked_parts += 1
	assert_gt(locked_parts, 1, "a locked link is dashed")
	assert_eq(inks["link_open"], BMapLook.OPEN, "open links in the beacons' orange")
	assert_eq(inks["open"], BMapLook.OPEN, "open outlines too")
