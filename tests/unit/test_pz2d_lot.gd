extends GutTest
## PZ2D (designer answers on the PZ2C sheet): the netrun lot's overview markers (2A: a room's pen box and sticker sized for the
## overview, not scaled with the room), the towers' light dim (3A), the perf merge (one mesh per material for a facade's
## static parts, one mesh for its window panes with their per-window light carried per vertex: the same panes, no instance
## uniforms left on them), the final-stretch rooms at their real level (not the plate's taller box).


func test_marker_rect_is_sized_for_the_overview() -> void:
	var c: CityConfig = CityView3D.CONFIG
	var small := Rect2(100, 200, 40, 20)
	var m: Rect2 = CityNetrunLot.marker_rect(c, small, 1.0)
	assert_eq(m.size, c.zr_pz2_marker_px, "a ~40 px room gets the overview's marker size")
	assert_almost_eq(m.get_center(), small.get_center(), Vector2(0.01, 0.01), "on the room's centre")
	var half: Rect2 = CityNetrunLot.marker_rect(c, small, 0.5)
	assert_eq(half.size, Vector2(maxf(40.0, c.zr_pz2_marker_px.x * 0.5), maxf(20.0, c.zr_pz2_marker_px.y * 0.5)), "scaled by the view's share")
	var big := Rect2(0, 0, 300, 200)
	assert_eq(CityNetrunLot.marker_rect(c, big, 1.0), big, "a room larger than the marker keeps its own box")


func test_tower_dim_is_light() -> void:
	var c: CityConfig = CityView3D.CONFIG
	var d: Vector3 = CityNetrunLot.dim_of(c, null)
	assert_between(d.x, 0.15, 0.35, "the towers darken a little (designer: but not too much)")
	assert_between(d.y, 0.15, 0.35, "and desaturate a little")
	assert_gt(d.z, 0.0, "eased in under the cap")


func test_merge_keeps_every_pane_and_drops_the_parts() -> void:
	var def3d: NetrunKit3dDef = CityNetrunLot.game_def()
	var kit := NetrunModuleKit.new(def3d, 7)
	var dio := Node3D.new()
	var f: Node3D = kit.facade({"id": "t1", "x0": 0.0, "x1": 24.0, "storeys": 6, "type": "walkup"})
	dio.add_child(f)
	var g: Node3D = kit.facade({"id": "t2", "x0": 30.0, "x1": 60.0, "storeys": 8, "type": "office_tower"})
	dio.add_child(g)
	var panes: int = 0
	var lit_sum: float = 0.0
	var before: int = 0
	var st: Array[Node] = [dio]
	while not st.is_empty():
		var n: Node = st.pop_back()
		st.append_array(n.get_children())
		if n is MeshInstance3D:
			before += 1
			var mat := (n as MeshInstance3D).material_override as ShaderMaterial
			if mat != null and mat.shader == NetrunModuleKit.WINDOW:
				panes += 1
				var lv: Variant = (n as MeshInstance3D).get_instance_shader_parameter(&"lit")
				lit_sum += float(lv) if lv != null else 0.0
	assert_gt(panes, 10, "the facades have window panes")
	var merged: int = CityNetrunLot.merge_static(dio)
	var after: int = 0
	var pane_mesh: MeshInstance3D = null
	st = [dio]
	while not st.is_empty():
		var n2: Node = st.pop_back()
		st.append_array(n2.get_children())
		if n2 is MeshInstance3D:
			after += 1
			var m2 := (n2 as MeshInstance3D).material_override as ShaderMaterial
			assert_ne(m2.shader if m2 != null else null, NetrunModuleKit.WINDOW, "no pane left on the instance-uniform shader")
			if n2.name == &"MergedPanes":
				pane_mesh = n2
	gut.p("PZ2D merge: %d mesh parts -> %d (%d merged, %d panes)" % [before, after, merged, panes])
	assert_lt(after * 4, before, "the static parts merge into a few meshes")
	assert_not_null(pane_mesh, "the panes merge into one mesh")
	var arr: Array = (pane_mesh.mesh as ArrayMesh).surface_get_arrays(0)
	var cust: PackedFloat32Array = arr[Mesh.ARRAY_CUSTOM0]
	var nv: int = (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	assert_eq(nv, panes * 4, "four corners a pane")
	var lit_m: float = 0.0
	for j in range(0, nv, 4):
		lit_m += cust[j * 4 + 3]
	assert_almost_eq(lit_m, lit_sum, 0.001, "each pane keeps its own light (lit per vertex)")
	dio.free()


func test_final_stretch_rooms_at_their_real_level() -> void:
	var c: CityConfig = CityView3D.CONFIG
	var gf: float = 3.0
	var sm: float = 3.0
	assert_eq(NetrunLotSlice.band_y(c, gf, sm, {"underground": false, "storey": 0}, 99.0), 0.0, "street level on grade")
	assert_eq(NetrunLotSlice.band_y(c, gf, sm, {"underground": false, "storey": 2}, 99.0), gf + sm, "storey 2 on the kit's floor")
	var u: float = NetrunLotSlice.band_y(c, gf, sm, {"underground": true, "slot": {"z0": 1.0, "z1": 4.6}}, 99.0)
	assert_lt(u + c.zr_pz2_room_m.y, 0.0, "an underground room stays under grade")
	assert_gt(u, -10.0, "a shallow basement stays shallow (the plate's box put it 37 m down)")
	assert_eq(NetrunLotSlice.band_y(c, gf, sm, {"underground": true}, -7.0), -7.0, "no slot: the plate's level")
