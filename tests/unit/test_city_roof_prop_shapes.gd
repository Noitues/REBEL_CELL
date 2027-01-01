extends GutTest
## Art city kit 1, A-213 (tier fast): no roof prop the city draws reads as a standing figure. 4 of 6 kit1 panel judges took the
## exported water tank (a body on legs) and antenna (a pole with a bulge and a cap) for figures; CityRoofPropShapes replaces both, and
## its silhouette test (`figure_reason`) runs on every prop `CityRoofProps.mesh_of` serves. The test is checked on known shapes both ways.


func after_all() -> void:
	CityRoofProps.force_shapes(true, true)


func _box(st: SurfaceTool, c: Vector3, s: Vector3) -> void:
	CityRoofPropShapes._box(st, c, s, Color(0.2, 0.2, 0.2))


func _mesh(boxes: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b: Array in boxes:
		_box(st, b[0], b[1])
	return st.commit()


func test_the_figure_test_catches_figures_and_passes_props() -> void:
	# A stick figure: legs, torso, a head.
	var person := _mesh([[Vector3(-0.15, 0.4, 0), Vector3(0.1, 0.8, 0.1)], [Vector3(0.15, 0.4, 0), Vector3(0.1, 0.8, 0.1)],
		[Vector3(0, 1.1, 0), Vector3(0.45, 0.6, 0.25)], [Vector3(0, 1.6, 0), Vector3(0.12, 0.2, 0.12)], [Vector3(0, 1.85, 0), Vector3(0.3, 0.3, 0.3)]])
	assert_ne(CityRoofPropShapes.figure_reason(person), "", "a stick figure reads as a figure")
	# A ball on a pole (head on a stick).
	var lolly := _mesh([[Vector3(0, 2.0, 0), Vector3(0.1, 4.0, 0.1)], [Vector3(0, 4.2, 0), Vector3(0.5, 0.5, 0.5)]])
	assert_ne(CityRoofPropShapes.figure_reason(lolly), "", "a ball on a pole reads as a head on a stick")
	# A squat body on four legs.
	var legs := []
	for sx: float in [-0.6, 0.6]:
		for sz: float in [-0.6, 0.6]:
			legs.append([Vector3(sx, 0.45, sz), Vector3(0.12, 0.9, 0.12)])
	legs.append([Vector3(0, 1.5, 0), Vector3(1.3, 1.2, 1.3)])
	assert_ne(CityRoofPropShapes.figure_reason(_mesh(legs)), "", "a body on legs reads as a figure")
	# Props and near misses: a crate, a mast with a cross-arm (a figure), a bare mast with a top bar, a wide sign on two legs.
	assert_eq(CityRoofPropShapes.figure_reason(_mesh([[Vector3(0, 0.5, 0), Vector3(1.0, 1.0, 0.8)]])), "", "a crate is no figure")
	var cross := _mesh([[Vector3(0, 2.5, 0), Vector3(0.09, 5.0, 0.09)], [Vector3(0, 3.6, 0), Vector3(1.6, 0.15, 0.15)]])
	assert_ne(CityRoofPropShapes.figure_reason(cross), "", "a mast with a cross-arm below its top reads as arms out under a head")
	var bare := _mesh([[Vector3(0, 2.5, 0), Vector3(0.09, 5.0, 0.09)], [Vector3(0, 5.04, 0), Vector3(0.45, 0.08, 0.08)]])
	assert_eq(CityRoofPropShapes.figure_reason(bare), "", "a bare mast with a flat light bar on top is no figure")
	var sign := _mesh([[Vector3(-1.5, 0.75, 0), Vector3(0.12, 1.5, 0.12)], [Vector3(1.5, 0.75, 0), Vector3(0.12, 1.5, 0.12)], [Vector3(0, 2.5, 0), Vector3(7.0, 2.0, 0.15)]])
	assert_eq(CityRoofPropShapes.figure_reason(sign), "", "a wide sign on legs is no figure")


func test_the_exported_tank_and_antenna_were_figures() -> void:
	for nm: StringName in [CityRoofProps.TANK, CityRoofProps.ANTENNA]:
		var m := CityRoofProps.exported_of(nm)
		assert_not_null(m, "%s is exported" % nm)
		if m != null:
			assert_ne(CityRoofPropShapes.figure_reason(m), "", "the export's %s reads as a figure (the panel's A-213 flag)" % nm)


func test_no_roof_prop_reads_as_a_figure() -> void:
	CityRoofProps.force_shapes(true, true)
	assert_true(CityKitConfigData.shipped().roof_shapes_on, "the A-213 shapes ship on")
	for nm in CityRoofProps.names():
		var m := CityRoofProps.mesh_of(nm)
		assert_not_null(m, "%s is served" % nm)
		if m != null:
			assert_eq(CityRoofPropShapes.figure_reason(m), "", "%s is no figure (A-213)" % nm)
	CityRoofProps.force_shapes(false)
	assert_eq(CityRoofProps.mesh_of(CityRoofProps.TANK), CityRoofProps.exported_of(CityRoofProps.TANK), "off: the export's own tank")


func test_the_shapes_keep_the_export_layout_and_no_red_light() -> void:
	var kc := CityKitConfigData.shipped()
	var tank := CityRoofPropShapes.tank(kc)
	var ant := CityRoofPropShapes.antenna(kc)
	assert_eq(tank.get_surface_count(), 1)
	assert_eq(tank.surface_get_material(0).resource_name, "lm_toon")
	assert_eq(ant.get_surface_count(), 2)
	assert_eq(ant.surface_get_material(0).resource_name, "lm_toon")
	assert_eq(ant.surface_get_material(1).resource_name, "lm_neon")
	assert_almost_eq(tank.get_aabb().position.y, 0.0, 0.001, "the tank stands on the roof")
	assert_lt(tank.get_aabb().size.y, tank.get_aabb().size.x, "the tank is wider than tall")
	assert_almost_eq(ant.get_aabb().size.y, CityRoofProps.ANTENNA_DRAWN + kc.antenna_light.y, 0.001, "the antenna is drawn ANTENNA_DRAWN tall")
	var light: PackedColorArray = ant.surface_get_arrays(1)[Mesh.ARRAY_COLOR]
	var bc := kc.beacon_cols[0]
	assert_true(absf(light[0].r - bc.r) < 0.01 and absf(light[0].g - bc.g) < 0.01 and absf(light[0].b - bc.b) < 0.01, "the antenna light is the beacon colour (A-223.5: red beacons)")
	assert_gt(kc.antenna_light.x, kc.antenna_light.y * 3.0, "the light is a flat bar, not a ball on a stick")
	assert_eq(kc.antenna_arms.size(), 0, "a bare mast: crossed arms read as a stick figure in the kit1 captures")


func test_a_flat_panel_facing_the_camera_on_a_post_is_no_head() -> void:
	# The exported roof billboards: a panel across the screen (SCREEN_T), no depth, on one post.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	CityRoofPropShapes._box(st, Vector3(0, 0.75, 0), Vector3(0.14, 1.5, 0.14), Color(0.2, 0.2, 0.2))
	var t := CityRoofPropShapes.SCREEN_T * 2.9
	var n := CityRoofPropShapes.SCREEN_N * 0.05
	CityRoofPropShapes._quad(st, [n - t + Vector3(0, 1.5, 0), n + t + Vector3(0, 1.5, 0), n + t + Vector3(0, 4.4, 0), n - t + Vector3(0, 4.4, 0)], Color(0.2, 0.2, 0.2))
	assert_eq(CityRoofPropShapes.figure_reason(st.commit()), "", "a flat sign facing the camera is no head")


## The building shapes' own roof mast (CityShapeKit roof feature 2, drawn into the building mesh, so roof props hidden still show it):
## at a tall tower's real size (a lot wide, 120 BU tall) it is a bare line, never a figure.
func test_the_shape_kit_roof_mast_is_no_figure() -> void:
	var cfg: CityConfig = load("res://content/config/city_config.tres")
	var m := CityShapeKit.mesh(cfg, CityShapeKit.key_of(0, 2, 2), 0)
	var v: PackedVector3Array = m.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = m.surface_get_arrays(0)[Mesh.ARRAY_INDEX] if m.surface_get_arrays(0)[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	var top := m.get_aabb().end.y
	var floor_y := top - CityShapeKit.MAST_H - 0.0001
	var tri := PackedVector3Array()
	var n := idx.size() if not idx.is_empty() else v.size()
	for t in range(0, n - 2, 3):
		var ps: Array[Vector3] = []
		for k in 3:
			ps.append(v[idx[t + k]] if not idx.is_empty() else v[t + k])
		if ps[0].y >= floor_y and ps[1].y >= floor_y and ps[2].y >= floor_y:
			for p in ps:
				tri.append(Vector3(p.x * cfg.lot_bu, p.y * 120.0, p.z * cfg.lot_bu))
	assert_gt(tri.size(), 0, "the mast is in the mesh")
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = tri
	var mast := ArrayMesh.new()
	mast.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	assert_eq(CityRoofPropShapes.figure_reason(mast), "", "the shape kit's roof mast is no figure (A-213)")


## A-223.5 / A-213: a red beacon on a mast is a flat glow sprite in the screen plane (a disc and flare, wider than tall), so a mast with
## its glow is no head on a stem; the same light drawn as a ball would be.
func test_a_mast_with_its_beacon_glow_is_no_figure() -> void:
	var kc := CityKitConfigData.shipped()
	var cfg: CityConfig = load("res://content/config/city_config.tres")
	var mb := 1.0 / cfg.fr_m_per_bu
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	CityRoofPropShapes._box(st, Vector3(0, 3.0, 0), Vector3(0.16, 6.0, 0.16), Color(0.2, 0.2, 0.2))
	CityRoofPropShapes._box(st, Vector3(0, 6.09, 0), Vector3(1.1, 0.18, 1.1), Color(1, 0.1, 0.06))
	var r := kc.beacon_glow_m * mb
	var t := CityRoofPropShapes.SCREEN_T * (r * kc.beacon_flare)
	var c := Vector3(0, 6.09, 0)
	var up := Vector3(0, r, 0)
	CityRoofPropShapes._quad(st, [c - t - up, c + t - up, c + t + up, c - t + up], Color(1, 0.1, 0.06))
	assert_eq(CityRoofPropShapes.figure_reason(st.commit()), "", "a mast with a flat beacon glow is no figure")
	var ball := SurfaceTool.new()
	ball.begin(Mesh.PRIMITIVE_TRIANGLES)
	CityRoofPropShapes._box(ball, Vector3(0, 3.0, 0), Vector3(0.16, 6.0, 0.16), Color(0.2, 0.2, 0.2))
	CityRoofPropShapes._box(ball, Vector3(0, 6.5, 0), Vector3(1.0, 1.0, 1.0), Color(1, 0.1, 0.06))
	assert_ne(CityRoofPropShapes.figure_reason(ball.commit()), "", "the same light as a ball on the mast would read as a head")
