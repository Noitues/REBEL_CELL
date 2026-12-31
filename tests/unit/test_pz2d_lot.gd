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
	assert_between(d.x, 0.15, 0.6, "the towers darken (designer: but not too much; PZ2L tuned on the sheet; PZ2L4 note 4: darker on the reveal)")
	assert_between(d.y, 0.15, 0.5, "and desaturate a little")
	assert_gt(d.z, 0.0, "eased in under the cap")


func test_merge_keeps_every_pane_and_drops_the_parts() -> void:
	var def3d: NetrunKit3dDef = CityNetrunLot.game_def()
	var kit := NetrunModuleKit.new(def3d, 7)
	var dio := Node3D.new()
	var content := Node3D.new()  # as NetrunDiorama: the facades sit under its content node
	content.position = Vector3(5.0, 0.0, 0.0)
	dio.add_child(content)
	var f: Node3D = kit.facade({"id": "t1", "x0": 0.0, "x1": 24.0, "storeys": 6, "type": "walkup"})
	content.add_child(f)
	var g: Node3D = kit.facade({"id": "t2", "x0": 30.0, "x1": 60.0, "storeys": 8, "type": "office_tower"})
	content.add_child(g)
	var aabb0: AABB = _bounds(dio)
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
	# the plan (the renderer keeps a MultiMesh's buffer: headless reads it back empty): same bounds, same lights
	var plan: Dictionary = CityNetrunLot.merge_plan(dio)
	var bb := AABB()
	var first: bool = true
	var pane_n: int = 0
	var lit_m: float = 0.0
	var unit := AABB(Vector3(-0.5, -0.5, -0.5), Vector3.ONE)
	for gr: Dictionary in plan["groups"]:
		for xf: Transform3D in gr["xf"]:
			var b: AABB = xf * (unit if String(gr["shape"]) == "box" else AABB(Vector3(-0.5, -0.5, 0.0), Vector3(1.0, 1.0, 0.0)))
			bb = b if first else bb.merge(b)
			first = false
		if String(gr["shape"]) == "pane":
			pane_n += (gr["xf"] as Array).size()
			for cu: Color in gr["cust"]:
				lit_m += cu.r
	assert_eq(pane_n, panes, "every pane is in the plan")
	assert_almost_eq(lit_m, lit_sum, 0.001, "each pane keeps its own light (lit per instance)")
	assert_true(aabb0.encloses(bb.grow(-0.01)), "the merged parts stand within where the parts stood")
	var merged: int = CityNetrunLot.merge_static(dio)
	var after: int = 0
	var pane_mm: MultiMeshInstance3D = null
	st = [dio]
	while not st.is_empty():
		var n2: Node = st.pop_back()
		st.append_array(n2.get_children())
		if n2 is GeometryInstance3D:
			after += 1
			var m2 := (n2 as GeometryInstance3D).material_override as ShaderMaterial
			assert_ne(m2.shader if m2 != null else null, NetrunModuleKit.WINDOW, "no pane left on the instance-uniform shader")
			if n2.name == &"MergedPanes":
				pane_mm = n2
	gut.p("PZ2D merge: %d mesh parts -> %d (%d merged, %d panes)" % [before, after, merged, panes])
	assert_lt(after * 4, before, "the static parts merge into a few multimeshes")
	assert_not_null(pane_mm, "the panes merge into one multimesh")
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


## The bounds (dio space) of every mesh under `dio`.
func _bounds(dio: Node3D) -> AABB:
	var out := AABB()
	var first: bool = true
	var st: Array = [[dio, Transform3D.IDENTITY]]
	while not st.is_empty():
		var e: Array = st.pop_back()
		for ch: Node in (e[0] as Node).get_children():
			if not (ch is Node3D):
				continue
			var xf: Transform3D = (e[1] as Transform3D) * (ch as Node3D).transform
			st.append([ch, xf])
			var boxes: Array[AABB] = []
			if ch is MeshInstance3D and (ch as MeshInstance3D).mesh != null:
				boxes.append(xf * (ch as MeshInstance3D).mesh.get_aabb())
			elif ch is MultiMeshInstance3D:
				var mm: MultiMesh = (ch as MultiMeshInstance3D).multimesh
				for j in mm.instance_count:
					boxes.append(xf * mm.get_instance_transform(j) * mm.mesh.get_aabb())
			for bb: AABB in boxes:
				out = bb if first else out.merge(bb)
				first = false
	return out


func test_multimesh_buffer_layout() -> void:
	var t := Transform3D(Basis(Vector3(1, 2, 3), Vector3(4, 5, 6), Vector3(7, 8, 9)), Vector3(10, 11, 12))
	var b: PackedFloat32Array = CityNetrunLot.mm_buffer([t], [Color(0.1, 0.2, 0.3, 1.0)], [Color(0.5, 0.6, 0.7, 0.0)])
	assert_eq(b.size(), 20, "12 transform floats, a colour and a custom datum")
	assert_eq(Array(b.slice(0, 12)), [1.0, 4.0, 7.0, 10.0, 2.0, 5.0, 8.0, 11.0, 3.0, 6.0, 9.0, 12.0], "row-major 3x4 (Godot's TRANSFORM_3D)")
	assert_almost_eq(b[12], 0.1, 0.0001, "the colour after the transform")
	assert_almost_eq(b[16], 0.5, 0.0001, "the custom data after the colour")
	assert_eq(CityNetrunLot.mm_buffer([t, t], [], []).size(), 24, "transforms only")
