class_name CityKitLayer
extends RefCounted
## Art city kit 1: draws CityKit208's quads for a CityView3D as two meshes beside the city's neon (the neon material and the additive
## haze material, the same shaders and flicker clock as `CityView3D._build_neon`). Build's hook calls `attach(view, model, shown)` at
## the end of `_build_neon` (D:/rc_tmp/city_kit/hooks/city_view_kit208.patch); the kit's capture tool calls it after `model_ready`.
## `attach` frees the layer it built before, so a rebuild never stacks two.

const NODE_NAME := "CityKit208"


## The prisms of `m` the view draws (its `_build_neon` filter: zoom-hidden and flattened, wall / pocket skips, cleared landmark rects).
static func shown_prisms(view: CityView3D, m: CityModel) -> Array[Dictionary]:
	var shown: Array[Dictionary] = []
	for n in m.prisms.size():
		var p: Dictionary = m.prisms[n]
		if view.zr_hidden.has(n) or view.zr_flat.has(n) or view.wall_skip.has(n) or view._in_cleared(p["centre"]) \
				or (not view.pocket_lots.is_empty() and view.pocket_lots.has((p["cell"] as Rect2i).position) and (p["cell"] as Rect2i).size == Vector2i.ONE):
			continue
		shown.append(p)
	return shown


## Builds (or rebuilds) the kit layer of `view` for model `m` (`shown`: the drawn prisms, computed when empty). Returns the layer's
## root (null when the kit is off, nothing is placed or the view cannot render).
static func attach(view: CityView3D, m: CityModel, shown: Array[Dictionary] = [], kc: CityKitConfigData = null, mast_overdraw: bool = true) -> Node3D:
	var old := view.layer(&"props").get_node_or_null(NODE_NAME)
	if old != null:
		old.free()
	if kc == null:
		kc = CityKitConfigData.shipped()
	if not kc.kit_on or m == null or m.fields == null or not CityView3D.can_render():
		return null
	if shown.is_empty():
		shown = shown_prisms(view, m)
	var quads := CityKit208.plan(view.cfg, kc, shown, m.fields, m.streets, func(l: Vector2) -> float: return m.ground_at(l), m.city_seed, view.lamp_lots)
	return attach_quads(view, m, quads, kc, mast_overdraw)


## PERF1: the kit layer of `view` from kit quads already planned (CityKit208.plan), plus the mast tips' overdraw and glows.
static func attach_quads(view: CityView3D, m: CityModel, quads: Array[Dictionary], kc: CityKitConfigData = null, mast_overdraw: bool = true) -> Node3D:
	if kc == null:
		kc = CityKitConfigData.shipped()
	if not CityView3D.can_render():
		attach_data(view, {})
		return null
	return attach_data(view, kit_data(view.cfg, kc, m, quads, view.art_look, mast_overdraw))


## PERF4: the kit layer's surface arrays for `quads` (with the mast overdraw and beacon glows): {"kc", "main", "haze"}, or {} when
## the kit is off or the model has no fields. Pure: a worker may make it.
static func kit_data(cfg: CityConfig, kc: CityKitConfigData, m: CityModel, quads: Array[Dictionary], art_look: bool, mast_overdraw: bool) -> Dictionary:
	if not kc.kit_on or m == null or m.fields == null:
		return {}
	quads = quads.duplicate()
	if kc.beacon_on:
		# Without build's in-place recolour (the hook's second line) the recoloured mast tips are drawn a touch larger over the view's own.
		if mast_overdraw and cfg.corp_color_on and cfg.r6_look:
			quads.append_array(CityKit208.mast_overdraw(kc, CityNeonKit.masts(cfg, m.prisms), 1.25, CityKit208.mast_keep(cfg, kc, m.prisms)))
		# A-223.5: a glow sprite on every mast tip (the view recolours the tips themselves in place, the hook's first line).
		if art_look and cfg.corp_color_on and cfg.r6_look:
			quads.append_array(CityKit208.beacon_glows(cfg, kc, CityNeonKit.masts(cfg, m.prisms), m.prisms, CityKit208.mast_keep(cfg, kc, m.prisms)))
	return {"kc": kc, "main": arrays(quads, false, cfg.neon_dither), "haze": arrays(quads, true)}


## PERF4: the kit layer of `view` from kit_data `d` (the old layer goes; none for {}).
static func attach_data(view: CityView3D, d: Dictionary) -> Node3D:
	var old := view.layer(&"props").get_node_or_null(NODE_NAME)
	if old != null:
		old.free()
	if d.is_empty():
		return null
	var kc: CityKitConfigData = d["kc"]
	var root := Node3D.new()
	root.name = NODE_NAME
	view.add_to_layer(&"props", root)
	var msh := _mesh_of(d["main"])
	if msh != null:
		var mat := ShaderMaterial.new()
		mat.shader = load("res://shaders/city/city_neon.gdshader")
		mat.set_shader_parameter(&"legacy", 1.0 if view.cfg.neon_r12 else 0.0)
		mat.set_shader_parameter(&"kit_backing", Vector3(kc.backing.r, kc.backing.g, kc.backing.b))
		view.flicker_clock().register(mat, false)
		root.add_child(_mi("KitNeon", msh, mat, view))
	var hz := _mesh_of(d["haze"])
	if hz != null:
		var hm := ShaderMaterial.new()
		hm.shader = load("res://shaders/city/city_neon_haze.gdshader")
		hm.set_shader_parameter(&"beacon_core", Vector3(kc.beacon_core_col.r, kc.beacon_core_col.g, kc.beacon_core_col.b))
		hm.set_shader_parameter(&"beacon_blink", Vector3(kc.beacon_blink_s, kc.beacon_blink_duty, kc.beacon_blink_floor))
		hm.set_shader_parameter(&"beacon_halo_a", kc.beacon_halo_a)
		root.add_child(_mi("KitHaze", hz, hm, view))
	return root


static func _mi(nm: String, mesh: Mesh, mat: Material, view: CityView3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = mesh
	mi.material_override = mat
	mi.layers = 1 << (CityView3D.WORLD_LAYER - 1)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## The kit's quads as one indexed mesh in CityNeonKit.mesh's attribute layout (vertex colour = emission, UV, UV2 = (phase, mode +
## flicker id), normal up) plus CUSTOM0 / CUSTOM1 (a kit sign's second colour + kind and its numbers: `ck`, `kp`), built from packed
## arrays (CityNeonKit.mesh's SurfaceTool path is too slow for the kit's quad count). `haze`: the additive set (modes 3-6, the street light
## modes 8-10, and mode 2
## without `dither`); else the rest (modes 0, 1, the kit signs' 7, and dithered 2). Null when the set is empty.
static func mesh(quads: Array[Dictionary], haze: bool = false, dither: bool = false) -> ArrayMesh:
	return _mesh_of(arrays(quads, haze, dither))


## The kit's surface format: CUSTOM0 / CUSTOM1 as RGBA floats.
const KIT_FMT := (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)


## PERF4: the kit mesh of surface arrays `arr` (null for []).
static func _mesh_of(arr: Array) -> ArrayMesh:
	if arr.is_empty():
		return null
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, KIT_FMT)
	return m


## PERF4: the surface arrays `mesh` builds from ([] when no quad is drawn): pure, a worker may make them.
static func arrays(quads: Array[Dictionary], haze: bool = false, dither: bool = false) -> Array:
	var verts := PackedVector3Array()
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var c0 := PackedFloat32Array()
	var c1 := PackedFloat32Array()
	var idx := PackedInt32Array()
	var corner_uv: Array[Vector2] = [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	for q: Dictionary in quads:
		var qm := int(q["mode"])
		if ((qm == 2 and not dither) or (qm >= 3 and qm != CityKit208.SIGN_MODE)) != haze:
			continue
		var pts: Array = q["pts"]
		var qc: Array = q["cols"]
		var sid := CityNeonKit.flicker_id(q, qm)
		var u2 := Vector2(float(q["phase"]), float(qm) + (8.0 * float(sid + 1) if sid >= 0 else 0.0))
		var ck: Color = q.get("ck", Color(0, 0, 0, 0))
		var kp: Color = q.get("kp", Color(0, 0, 0, 0))
		var base := verts.size()
		for i in 4:
			var cl: Color = qc[i]
			if qm == 2 and not dither:
				cl = Color(cl.r * cl.a, cl.g * cl.a, cl.b * cl.a, 1.0)
			verts.append(pts[i])
			cols.append(cl)
			uvs.append(corner_uv[i])
			uv2s.append(u2)
			c0.append_array([ck.r, ck.g, ck.b, ck.a])
			c1.append_array([kp.r, kp.g, kp.b, kp.a])
		idx.append_array([base, base + 1, base + 2, base, base + 2, base + 3])
	if verts.is_empty():
		return []
	var nrm := PackedVector3Array()
	nrm.resize(verts.size())
	nrm.fill(Vector3.UP)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = nrm
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_TEX_UV2] = uv2s
	arr[Mesh.ARRAY_CUSTOM0] = c0
	arr[Mesh.ARRAY_CUSTOM1] = c1
	arr[Mesh.ARRAY_INDEX] = idx
	return arr
