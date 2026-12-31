class_name CityRoofPropShapes
extends RefCounted
## Art city kit 1 (A-213 check, 2026-11-20): GDScript replacements for the two roof props of the round 40 export that read as standing
## figures at the street and district poses (4 of 6 kit1 panel judges): the water tank (a squat body on four legs) and the antenna (a
## pole with a mid bulge and a red tip: head, torso, legs). The new shapes are built so no part of them reads as a figure:
##   tank     a cylinder on a solid square plinth (no legs, no gap under it), a low cone cap inside its rim; wider than tall;
##   antenna  a bare thin mast on a small base (cross-arms only from config, none shipped: in the kit1 captures crossed arms read as
##            a stick figure with its arms out) and a flat amber / white beacon bar (no red, A-214 / RECIPE 6).
## Each mesh has the export's layout: one surface per material (`lm_toon` body, `lm_neon` light), vertex colour = linear base colour,
## origin on the roof at its middle, the antenna drawn `CityRoofProps.ANTENNA_DRAWN` tall. Numbers live in CityKitConfigData
## ("Roof prop shapes"). `figure_like` is the A-213 silhouette test the tests run on every roof prop.

const SEGMENTS := 12
## The tank's cone cap sits inside its body (no overhang: an overhanging cap read as a hat brim).
const CAP_R := 0.96


## The tank mesh.
static func tank(kc: CityKitConfigData) -> ArrayMesh:
	var body := SurfaceTool.new()
	body.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := kc.tank_r
	var p := kc.tank_plinth_h
	_box(body, Vector3(0, p * 0.5, 0), Vector3(r * 2.1, p, r * 2.1), kc.tank_plinth_col)
	_cylinder(body, Vector3(0, p, 0), r, kc.tank_body_h, kc.tank_col)
	_cone(body, Vector3(0, p + kc.tank_body_h, 0), r * CAP_R, kc.tank_cap_h, kc.tank_col.darkened(0.15))
	return _commit([body], ["lm_toon"])


## The antenna mesh (drawn `CityRoofProps.ANTENNA_DRAWN` tall; the placement scales its height).
static func antenna(kc: CityKitConfigData) -> ArrayMesh:
	var h := CityRoofProps.ANTENNA_DRAWN
	var body := SurfaceTool.new()
	body.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w := kc.antenna_mast_w
	_box(body, Vector3(0, kc.antenna_base_h * 0.5, 0), Vector3(w * 6.0, kc.antenna_base_h, w * 6.0), kc.antenna_col)
	_box(body, Vector3(0, h * 0.5, 0), Vector3(w, h, w), kc.antenna_col)
	for k in kc.antenna_arms.size():
		var arm: Vector2 = kc.antenna_arms[k]  # x: height share, y: arm length (BU)
		var ax := Vector3(arm.y, w * 0.7, w * 0.7) if k % 2 == 0 else Vector3(w * 0.7, w * 0.7, arm.y)
		_box(body, Vector3(0, h * arm.x, 0), ax, kc.antenna_col)
	var light := SurfaceTool.new()
	light.begin(Mesh.PRIMITIVE_TRIANGLES)
	var s := kc.antenna_light
	_box(light, Vector3(0, h + s.y * 0.5, 0), Vector3(s.x, s.y, s.y), kc.beacon_cols[0] if not kc.beacon_cols.is_empty() else Color(1.0, 0.62, 0.15))
	return _commit([body, light], ["lm_toon", "lm_neon"])


## The camera's screen-horizontal axis and its view axis on the ground (the raid / city camera sees the +x / +z walls: CityKit208).
const SCREEN_T := Vector3(0.70710678, 0.0, -0.70710678)
const SCREEN_N := Vector3(0.70710678, 0.0, 0.70710678)


## A-213 silhouette test: the reason `mesh` reads like a standing figure on screen ("" when it does not). The mesh is cut by `samples`
## horizontal planes (each cut the exact cross-section of its triangles); a cut's width is its extent across the screen (SCREEN_T),
## its depth its extent along the view (SCREEN_N). It reads as a figure when
##   head     a wide part (at least `bulge` times as wide as the narrowest cut below it) sits in the top 60 % on a narrower stem, is
##            roundish (its height at least `head_aspect` of its width) and solid (its depth at least `head_depth` of its width): a
##            head, a hat or shoulders on a body or a pole. Flat cross-arms (much wider than tall) and a flat sign panel facing the
##            camera (no depth) do not count;
##   arms     a wide bar across a stem in the top 60 % with the stem going on above it at least `arms_neck` of the bar's width (a cross:
##            arms out under a neck and head). A bar at the very top (a T, a lamp head, a sign) does not count;
##   legs     the bottom `legs_share` of the height stands on two or more separate feet (a gap along x, z or the screen) under a body
##            no wider than `torso_aspect` times its height (a squat body on legs; a wide sign on legs is not a figure).
static func figure_reason(mesh: Mesh, samples: int = 64, bulge: float = 1.5, head_aspect: float = 0.5, head_depth: float = 0.35, arms_neck: float = 0.15,
		legs_share: float = 0.2, torso_aspect: float = 1.8) -> String:
	var tris := PackedVector3Array()
	for si in mesh.get_surface_count():
		var arr := mesh.surface_get_arrays(si)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		if idx.is_empty():
			tris.append_array(v)
		else:
			for i in idx:
				tris.append(v[i])
	if tris.size() < 3:
		return ""
	var ab := mesh.get_aabb()
	var ht := ab.size.y
	if ht <= 0.0:
		return ""
	var width := PackedFloat32Array()
	var depth := PackedFloat32Array()
	var segs: Array = []  # per cut: Array of [Vector4 lo, Vector4 hi] per segment, in (x, z, screen t, view n)
	for s in samples:
		var y := ab.position.y + ht * (float(s) + 0.5) / samples
		var lo := Vector4(INF, INF, INF, INF)
		var hi := -lo
		var parts := []
		for t in range(0, tris.size() - 2, 3):
			var cut := _cut(tris[t], tris[t + 1], tris[t + 2], y)
			if cut.is_empty():
				continue
			var a := _proj(cut[0])
			var b := _proj(cut[1])
			var slo := a.min(b)
			var shi := a.max(b)
			lo = lo.min(slo)
			hi = hi.max(shi)
			parts.append([slo, shi])
		width.append(hi.z - lo.z if hi.x > -INF else 0.0)
		depth.append(hi.w - lo.w if hi.x > -INF else 0.0)
		segs.append(parts)
	var dy := ht / samples
	# Head: runs of cuts in the top 60 % at least `bulge` times the narrowest non-empty cut below the run.
	var s := int(samples * 0.4)
	while s < samples:
		var neck := INF
		for c in range(0, s):
			if width[c] > 0.0:
				neck = minf(neck, width[c])
		if width[s] <= 0.0 or neck == INF or width[s] < bulge * neck:
			s += 1
			continue
		var e := s
		var wmax := 0.0
		var dmax := 0.0
		while e < samples and width[e] >= bulge * neck:
			wmax = maxf(wmax, width[e])
			dmax = maxf(dmax, depth[e])
			e += 1
		var run_h := float(e - s) * dy
		if run_h >= head_aspect * wmax and dmax >= head_depth * wmax:
			return "head: %.2f BU wide, %.2f deep, %.2f tall over a %.2f BU stem at %.0f %% height" % [wmax, dmax, run_h, neck, 100.0 * s / samples]
		# Arms: a wide bar across the stem with the stem going on above it (a neck and head over outstretched arms: a cross).
		var above := 0
		for c in range(e, samples):
			if width[c] > 0.0 and width[c] < bulge * neck:
				above += 1
			else:
				break
		if float(above) * dy >= arms_neck * wmax:
			return "arms: a %.2f BU bar across a %.2f BU stem that goes on %.2f BU above it at %.0f %% height" % [wmax, neck, float(above) * dy, 100.0 * s / samples]
		s = e
	# Legs: separate feet in the bottom `legs_share`, under a compact body.
	var feet_top := -1
	for c in range(0, int(samples * 0.5)):
		if width[c] <= 0.0:
			continue
		if _components(segs[c], 0) >= 2 or _components(segs[c], 1) >= 2 or _components(segs[c], 2) >= 2:
			feet_top = c
		else:
			break
	if feet_top >= 0 and float(feet_top + 1) * dy >= legs_share * ht:
		var body_w := 0.0
		for c in range(feet_top + 1, samples):
			body_w = maxf(body_w, width[c])
		var body_h := ht - float(feet_top + 1) * dy
		if body_h > 0.0 and body_w <= torso_aspect * body_h:
			return "legs: %.2f BU of legs under a %.2f x %.2f BU body" % [float(feet_top + 1) * dy, body_w, body_h]
	return ""


static func _proj(p: Vector3) -> Vector4:
	return Vector4(p.x, p.z, p.dot(SCREEN_T), p.dot(SCREEN_N))


## True when `mesh` reads like a standing figure (`figure_reason` is not empty).
static func figure_like(mesh: Mesh) -> bool:
	return figure_reason(mesh) != ""


## The segment where triangle a b c crosses the plane y = `y` ([] when it does not).
static func _cut(a: Vector3, b: Vector3, c: Vector3, y: float) -> Array:
	var out := []
	for e: Array in [[a, b], [b, c], [c, a]]:
		var p: Vector3 = e[0]
		var q: Vector3 = e[1]
		if (p.y - y) * (q.y - y) < 0.0:
			out.append(p.lerp(q, (y - p.y) / (q.y - p.y)))
	return out if out.size() == 2 else []


## How many separate pieces the cut segments `parts` make along axis `ax` (0: x, 1: z, 2: screen), with a gap tolerance of 2 % of their span.
static func _components(parts: Array, ax: int) -> int:
	if parts.is_empty():
		return 0
	var iv := []
	var lo := INF
	var hi := -INF
	for p: Array in parts:
		var a: float = (p[0] as Vector4)[ax]
		var b: float = (p[1] as Vector4)[ax]
		iv.append(Vector2(a, b))
		lo = minf(lo, a)
		hi = maxf(hi, b)
	iv.sort_custom(func(u: Vector2, w: Vector2) -> bool: return u.x < w.x)
	var tol := (hi - lo) * 0.02
	var n := 1
	var end: float = (iv[0] as Vector2).y
	for k in range(1, iv.size()):
		var u: Vector2 = iv[k]
		if u.x > end + tol:
			n += 1
		end = maxf(end, u.y)
	return n


static func _commit(sts: Array, mats: Array) -> ArrayMesh:
	var m := ArrayMesh.new()
	for i in sts.size():
		var st: SurfaceTool = sts[i]
		st.generate_normals()
		st.commit(m)
		var mat := StandardMaterial3D.new()
		mat.resource_name = String(mats[i])
		mat.vertex_color_use_as_albedo = true
		m.surface_set_material(m.get_surface_count() - 1, mat)
	return m


static func _box(st: SurfaceTool, c: Vector3, s: Vector3, col: Color) -> void:
	var h := s * 0.5
	var faces := [
		[Vector3(-1, -1, 1), Vector3(1, -1, 1), Vector3(1, 1, 1), Vector3(-1, 1, 1)],
		[Vector3(1, -1, -1), Vector3(-1, -1, -1), Vector3(-1, 1, -1), Vector3(1, 1, -1)],
		[Vector3(1, -1, 1), Vector3(1, -1, -1), Vector3(1, 1, -1), Vector3(1, 1, 1)],
		[Vector3(-1, -1, -1), Vector3(-1, -1, 1), Vector3(-1, 1, 1), Vector3(-1, 1, -1)],
		[Vector3(-1, 1, 1), Vector3(1, 1, 1), Vector3(1, 1, -1), Vector3(-1, 1, -1)],
	]
	for f: Array in faces:
		var q: Array[Vector3] = []
		for v: Vector3 in f:
			q.append(c + v * h)
		_quad(st, q, col)


static func _cylinder(st: SurfaceTool, base: Vector3, r: float, h: float, col: Color) -> void:
	for i in SEGMENTS:
		var a0 := TAU * i / SEGMENTS
		var a1 := TAU * (i + 1) / SEGMENTS
		var p0 := base + Vector3(cos(a0) * r, 0, sin(a0) * r)
		var p1 := base + Vector3(cos(a1) * r, 0, sin(a1) * r)
		_quad(st, [p1, p0, p0 + Vector3(0, h, 0), p1 + Vector3(0, h, 0)], col)


static func _cone(st: SurfaceTool, base: Vector3, r: float, h: float, col: Color) -> void:
	var tip := base + Vector3(0, h, 0)
	for i in SEGMENTS:
		var a0 := TAU * i / SEGMENTS
		var a1 := TAU * (i + 1) / SEGMENTS
		st.set_color(col)
		st.add_vertex(base + Vector3(cos(a1) * r, 0, sin(a1) * r))
		st.set_color(col)
		st.add_vertex(base + Vector3(cos(a0) * r, 0, sin(a0) * r))
		st.set_color(col)
		st.add_vertex(tip)


static func _quad(st: SurfaceTool, q: Array, col: Color) -> void:
	for i: int in [0, 1, 2, 0, 2, 3]:
		st.set_color(col)
		st.add_vertex(q[i])
