class_name LandmarkMaterials
extends RefCounted
## ART-5 5b: puts the landmark materials on an instanced landmark glTF (assets/city/landmarks/<corp>/<job>.glb).
## The glTF carries one material per ROLE (lm_toon, lm_lit, lm_neon, lm_win, ... see the corp's manifest.json);
## this maps each role to the landmark toon or light-cone shader with the LandmarkLook values for the corp and the
## time of day. View-side only: it never touches game state.

const TOON_SHADER := preload("res://assets/city/landmarks/landmark_toon.gdshader")
const BEAM_SHADER := preload("res://assets/city/landmarks/landmark_beam.gdshader")
const LOOK_PATH := "res://assets/city/landmarks/landmark_look.tres"
## glTF material name -> landmark_toon.gdshader `role` (lm_beam uses the light-cone shader).
const ROLES := {"lm_toon": 0, "lm_toon_lines": 1, "lm_lit": 2, "lm_neon": 3, "lm_win": 4, "lm_win_ring": 5,
	"lm_win_lines": 6, "lm_win_fist_home": 7, "lm_win_fist_dispatch": 7, "lm_sign": 8}
const BEAM := "lm_beam"
## The glTF's ground node (tools/art_pipeline/city/id_ground.py) and the resource name of its house-street copy.
const GROUND_NODE := "id_ground"
const HOUSE_GROUND := "house_ground"
const NEON := "lm_neon"
## The glTF part (node name suffix) holding a landmark's building neon: for the Cell's district, the roof rims.
const NEON_PART := "__neon"


## The role of glTF material `material_name` (-1 for the light cones, -2 when unknown).
static func role_of(material_name: String) -> int:
	if material_name == BEAM:
		return -1
	return int(ROLES.get(material_name, -2))


## Replaces every landmark material under `root` with its shader material for corporation `corp` (by day when
## `day`); returns the materials by glTF material name so the caller can drive the reveal (set_reveal) or swap the
## DISPATCH fist in (show_dispatch).
static func apply(root: Node, look: LandmarkLook, corp: StringName, day: bool) -> Dictionary:
	var mats := {}
	if look.house_ground_corps.has(corp):
		for mi: MeshInstance3D in _meshes(root):
			if String(mi.name) == GROUND_NODE and mi.mesh != null and mi.mesh.resource_name != HOUSE_GROUND:
				mi.mesh = house_ground(mi.mesh, look)
			elif look.house_roof_neon_off and String(mi.name).ends_with(NEON_PART):
				mi.visible = false
	for mi: MeshInstance3D in _meshes(root):
		for s in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(s)
			var nm := src.resource_name if src != null else ""
			if not mats.has(nm):
				mats[nm] = make(nm, look, corp, day)
			if mats[nm] != null:
				mi.set_surface_override_material(s, mats[nm])
	return mats


## The shader material for glTF material `material_name`, or null when it is not a landmark role.
static func make(material_name: String, look: LandmarkLook, corp: StringName, day: bool) -> ShaderMaterial:
	var role := role_of(material_name)
	if role == -2:
		return null
	var m := ShaderMaterial.new()
	m.resource_name = material_name
	if role == -1:
		m.shader = BEAM_SHADER
		m.set_shader_parameter("beam_alpha", look.beam_alpha)
		return m
	m.shader = TOON_SHADER
	m.set_shader_parameter("role", role)
	var ramp: Array[Color] = look.ramp_day if day else look.ramp_night
	if not day:
		# A-208 fill2 (art): a landmark in city_look.tres `landmark_ramp_corps` (the Cell district) takes the city look's night ramp.
		var lr := CityLookApply.landmark_ramp(load(CityLookConfigData.CONFIG_PATH) as CityLookConfigData, corp)
		if not lr.is_empty():
			ramp = lr
	var tint: Color = look.corp_tint.get(corp, Color(1, 1, 1))
	m.set_shader_parameter("ramp_shadow", _tinted(ramp[0], tint))
	m.set_shader_parameter("ramp_mid", _tinted(ramp[1], tint))
	m.set_shader_parameter("ramp_lit", _tinted(ramp[2], tint))
	m.set_shader_parameter("ramp_edges", look.ramp_edges)
	m.set_shader_parameter("lit_emission", look.lit_emission)
	m.set_shader_parameter("neon_gain", look.neon_gain_day if day else look.neon_gain_night)
	m.set_shader_parameter("window_gain", look.window_gain_day if day else look.window_gain_night)
	var glass := look.window_glass_day
	m.set_shader_parameter("glass", Vector3(glass.r, glass.g, glass.b))
	m.set_shader_parameter("glass_mix", look.window_glass_mix_day if day else 0.0)
	m.set_shader_parameter("sign_gain", look.sign_gain)
	m.set_shader_parameter("occ_share", float(look.window_occupancy_by_corp.get(corp, 1.0)))
	m.set_shader_parameter("occ_floor", look.occupancy_floor_m)
	m.set_shader_parameter("flicker_band", look.flicker_band)
	m.set_shader_parameter("fist_gain", look.fist_gain)
	m.set_shader_parameter("lines_window_share", look.lines_window_share)
	m.set_shader_parameter("lines_dark", Vector3(look.lines_dark.r, look.lines_dark.g, look.lines_dark.b))
	m.set_shader_parameter("lines_dark_k", look.lines_dark_k)
	return m


## REBEL_CELL: sets the reveal (0 = the sector fully lit, 1 = the fist revealed) on every material of `mats`.
static func set_reveal(mats: Dictionary, q: float) -> void:
	for m: ShaderMaterial in mats.values():
		if m != null and m.shader == TOON_SHADER:
			m.set_shader_parameter("reveal_q", q)


## REBEL_CELL: shows the DISPATCH fist windows (true) or the home ones (false) under `root`.
static func show_dispatch(root: Node, dispatch: bool) -> void:
	for mi: MeshInstance3D in _meshes(root):
		var nm := String(mi.name)
		if nm.ends_with("win_fist_home"):
			mi.visible = not dispatch
		elif nm.ends_with("win_fist_dispatch"):
			mi.visible = dispatch


static func _tinted(c: Color, t: Color) -> Vector3:
	return Vector3(minf(1.0, c.r * t.r), minf(1.0, c.g * t.g), minf(1.0, c.b * t.b))


static func _meshes(root: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	if root is MeshInstance3D:
		out.append(root)
	for c in root.get_children():
		out.append_array(_meshes(c))
	return out


## City HOUSE 1: a copy of landmark ground mesh `src` (never the loaded one) whose lm_neon surface keeps only its street
## beds, rebuilt as a grid in `look.house_asphalt` with sodium pools (`house_sodium`, every `house_pool_every_bu` along a
## street on alternate kerbs, radius `house_pool_r_bu`); the lane strokes (a vertex colour channel over
## `look.house_stroke_min`) are dropped. Every other surface is copied as it is. The beds are axis-aligned rectangles
## (id_ground.py); the pool field is one function of the position, so two crossing beds agree where they overlap.
static func house_ground(src: Mesh, look: LandmarkLook) -> ArrayMesh:
	var out := ArrayMesh.new()
	out.resource_name = HOUSE_GROUND
	for s in src.get_surface_count():
		var mat := src.surface_get_material(s)
		var arrays := src.surface_get_arrays(s)
		if mat != null and mat.resource_name == NEON:
			arrays = _house_beds(arrays, look)
			if arrays.is_empty():
				continue
		out.add_surface_from_arrays(src.surface_get_primitive_type(s), arrays)
		out.surface_set_material(out.get_surface_count() - 1, mat)
	return out


## The street beds of lm_neon surface `arrays` as asphalt grids with sodium pools ([] when it has no bed).
static func _house_beds(arrays: Array, look: LandmarkLook) -> Array:
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var cols: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	if idx.is_empty():
		idx = PackedInt32Array(range(verts.size()))
	# The bed rectangles: {Rect2 (x, z) -> [y, part value]}, keys sorted for a fixed build order.
	var beds := {}
	for t in range(0, idx.size() - 2, 3):
		var stroke := false
		var lo := Vector2(INF, INF)
		var hi := Vector2(-INF, -INF)
		for k in 3:
			var c := cols[idx[t + k]]
			if maxf(c.r, maxf(c.g, c.b)) > look.house_stroke_min:
				stroke = true
			var v := verts[idx[t + k]]
			lo = lo.min(Vector2(v.x, v.z))
			hi = hi.max(Vector2(v.x, v.z))
		if stroke:
			continue
		var r := Rect2(lo.snappedf(0.01), (hi - lo).snappedf(0.01))
		if not beds.has(r):
			beds[r] = [verts[idx[t]].y, cols[idx[t]].a]
	if beds.is_empty():
		return []
	var rects: Array = beds.keys()
	rects.sort_custom(_rect_before)
	var pools := _pool_grid(rects, look)
	var nv := PackedVector3Array()
	var nc := PackedColorArray()
	var ni := PackedInt32Array()
	for r: Rect2 in rects:
		var y: float = beds[r][0]
		var part: float = beds[r][1]
		var along_x := r.size.x >= r.size.y
		var length := r.size.x if along_x else r.size.y
		var n_along := maxi(1, ceili(length / look.house_bed_step_bu))
		const N_ACROSS := 4
		var base := nv.size()
		for i in n_along + 1:
			for j in N_ACROSS + 1:
				var u := float(i) / n_along
				var w := float(j) / N_ACROSS
				var p := r.position + (Vector2(u * r.size.x, w * r.size.y) if along_x else Vector2(w * r.size.x, u * r.size.y))
				nv.append(Vector3(p.x, y, p.y))
				var c := look.house_asphalt.lerp(look.house_asphalt + look.house_sodium, _pool_at(pools, p, look))
				c.a = part
				nc.append(c)
		for i in n_along:
			for j in N_ACROSS:
				var a := base + i * (N_ACROSS + 1) + j
				var b := a + N_ACROSS + 1
				ni.append_array(PackedInt32Array([a, b, b + 1, a, b + 1, a + 1]))
	var res := []
	res.resize(Mesh.ARRAY_MAX)
	res[Mesh.ARRAY_VERTEX] = nv
	res[Mesh.ARRAY_COLOR] = nc
	res[Mesh.ARRAY_INDEX] = ni
	return res


## Bed order: by position x, then z, then size.
static func _rect_before(a: Rect2, b: Rect2) -> bool:
	if a.position.x != b.position.x:
		return a.position.x < b.position.x
	if a.position.y != b.position.y:
		return a.position.y < b.position.y
	if a.size.x != b.size.x:
		return a.size.x < b.size.x
	return a.size.y < b.size.y


## The sodium pool centres of bed rectangles `rects`, bucketed by `house_pool_every_bu` cells: {Vector2i -> [Vector2]}.
## Along each bed, one pool per spacing, alternating kerbs (0.3 of the bed's width off its centre line).
static func _pool_grid(rects: Array, look: LandmarkLook) -> Dictionary:
	var grid := {}
	for r: Rect2 in rects:
		var along_x := r.size.x >= r.size.y
		var length := r.size.x if along_x else r.size.y
		var width := r.size.y if along_x else r.size.x
		var n := maxi(1, floori(length / look.house_pool_every_bu))
		for k in n:
			var a := (float(k) + 0.5) * length / n
			var side := width * (0.3 if k % 2 == 0 else -0.3)
			var c := r.get_center()
			var p := Vector2(r.position.x + a, c.y + side) if along_x else Vector2(c.x + side, r.position.y + a)
			var cell := Vector2i(floori(p.x / look.house_pool_every_bu), floori(p.y / look.house_pool_every_bu))
			if not grid.has(cell):
				grid[cell] = []
			(grid[cell] as Array).append(p)
	return grid


## The sodium share (0..1) at ground point `p`: the strongest pool within reach, a smooth falloff to its radius.
static func _pool_at(grid: Dictionary, p: Vector2, look: LandmarkLook) -> float:
	var cell := Vector2i(floori(p.x / look.house_pool_every_bu), floori(p.y / look.house_pool_every_bu))
	var best := 0.0
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			for q: Vector2 in grid.get(cell + Vector2i(dx, dy), []):
				var f := 1.0 - smoothstep(0.0, look.house_pool_r_bu, p.distance_to(q))
				best = maxf(best, f * f)
	return best
