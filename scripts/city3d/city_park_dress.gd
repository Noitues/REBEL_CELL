class_name CityParkDress
extends RefCounted
## G1 round 39 (designer: dress the big north park like the Solace district): for every park of at least `cfg.park_dress_min_lots` connected lots (outside the Solace park): lawn clearings without trees, winding paths (a lit core line), one or two ponds, tree clumps elsewhere, and
## lawn (no trees) under the highway decks so trees never press against the pylons. View-side only: it reads the park lots and the highway zone, never edits them. Pure and seeded (hashes of the lot and the city seed). No pink.

## lot -> true: the park lots that carry no trees (clearings, paths, ponds, the deck strip). CityParkKit.mesh reads it.
static var no_tree: Dictionary = {}


## The components of `parks` (4-connected), each an Array[Vector2i] sorted by (y, x); components in order of their first lot.
static func components(parks: Array[Vector2i]) -> Array:
	var is_park := {}
	for l in parks:
		is_park[l] = true
	var seen := {}
	var out: Array = []
	var order := parks.duplicate()
	order.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x))
	for l: Vector2i in order:
		if seen.has(l):
			continue
		var comp: Array[Vector2i] = []
		var stack: Array[Vector2i] = [l]
		seen[l] = true
		while not stack.is_empty():
			var c: Vector2i = stack.pop_back()
			comp.append(c)
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q: Vector2i = c + d
				if is_park.has(q) and not seen.has(q):
					seen[q] = true
					stack.append(q)
		comp.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x))
		out.append(comp)
	return out


## The dressing plan: {"paths": Array[PackedVector2Array] (lot points), "ponds": Array[Dictionary {"c": Vector2, "r": float}]}; fills `no_tree`. `solace` (lot -> true) lots are left alone; `zone` is the highway zone (lots under and beside decks).
static func plan(cfg: CityConfig, city_seed: int, parks: Array[Vector2i], zone: Dictionary, solace: Dictionary, into: Variant = null) -> Dictionary:
	var nt: Dictionary = no_tree if into == null else into  # PERF3: a worker fills its own set
	nt.clear()
	var paths: Array[PackedVector2Array] = []
	var ponds: Array[Dictionary] = []
	if not cfg.park_dress_on:
		return {"paths": paths, "ponds": ponds}
	for comp_v: Variant in components(parks):
		var comp: Array[Vector2i] = []
		for l: Vector2i in comp_v:
			if not solace.has(l):
				comp.append(l)
		if comp.size() < cfg.park_dress_min_lots:
			continue
		var inside := {}
		for l in comp:
			inside[l] = true
		for l in comp:
			var h := CityMeshKit.hash01(l.x, l.y, 9701 + city_seed % 83)
			if zone.has(l) or h < cfg.park_clearing_share:
				nt[l] = true
		# Paths: a deterministic wandering walk between two far-apart lots of the component, a few per park.
		var n_paths := clampi(comp.size() / 25, 1, 4)
		for k in n_paths:
			var a: Vector2i = comp[int(CityMeshKit.hash01(k, comp[0].x, 9711 + city_seed % 83) * float(comp.size())) % comp.size()]
			var b: Vector2i = comp[int(CityMeshKit.hash01(k, comp[0].y, 9712 + city_seed % 83) * float(comp.size())) % comp.size()]
			if a == b:
				continue
			var walk := _walk(inside, a, b, city_seed + k)
			if walk.size() >= 3:
				var pts := PackedVector2Array()
				for l in walk:
					pts.append(Vector2(l) + Vector2(0.5, 0.5) + Vector2(CityMeshKit.hash01(l.x, l.y, 9721) - 0.5, CityMeshKit.hash01(l.x, l.y, 9722) - 0.5) * 0.5)
					nt[l] = true
				paths.append(_chaikin(pts, 2))
		# Ponds: one or two clearing lots away from the deck zone.
		var cand: Array[Vector2i] = []
		for l in comp:
			if not zone.has(l) and inside.has(l + Vector2i(1, 0)) and inside.has(l - Vector2i(1, 0)) and inside.has(l + Vector2i(0, 1)) and inside.has(l - Vector2i(0, 1)):
				cand.append(l)
		var n_ponds := clampi(comp.size() / 60 + 1, 1, 2)
		for k in n_ponds:
			if cand.is_empty():
				break
			var l: Vector2i = cand[int(CityMeshKit.hash01(k, comp.size(), 9731 + city_seed % 83) * float(cand.size())) % cand.size()]
			ponds.append({"c": Vector2(l) + Vector2(0.5, 0.5), "r": 0.32 + 0.12 * CityMeshKit.hash01(l.x, l.y, 9732)})
			nt[l] = true
	return {"paths": paths, "ponds": ponds}


## A greedy wandering route from lot `a` to lot `b` through the component's lots (4-neighbour steps, a hash-chosen sideways wobble).
static func _walk(inside: Dictionary, a: Vector2i, b: Vector2i, salt: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = [a]
	var cur := a
	var guard := 0
	while cur != b and guard < 400:
		guard += 1
		var opts: Array[Vector2i] = []
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var q: Vector2i = cur + d
			if inside.has(q) and (q.distance_squared_to(b) < cur.distance_squared_to(b) or CityMeshKit.hash01(q.x, q.y, 9741 + salt) < 0.15):
				opts.append(q)
		if opts.is_empty():
			break
		opts.sort_custom(func(x: Vector2i, y: Vector2i) -> bool: return x.distance_squared_to(b) < y.distance_squared_to(b))
		var pick := 0 if CityMeshKit.hash01(cur.x, cur.y, 9742 + salt) < 0.6 else mini(1, opts.size() - 1)
		cur = opts[pick]
		if out.size() > 1 and cur == out[out.size() - 2]:
			break
		out.append(cur)
	return out


static func _chaikin(pts: PackedVector2Array, passes: int) -> PackedVector2Array:
	var p := pts
	for _i in passes:
		var q := PackedVector2Array()
		q.append(p[0])
		for k in p.size() - 1:
			q.append(p[k] * 0.75 + p[k + 1] * 0.25)
			q.append(p[k] * 0.25 + p[k + 1] * 0.75)
		q.append(p[p.size() - 1])
		p = q
	return p


## The meshes of `dress` on `terrain`: {"ground": ArrayMesh (path ribbons, pond discs; vertex alpha 0.9 = the park class, ground material), "glow": ArrayMesh (the paths' thin lit core, lane material)} (either may be null).
static func meshes(cfg: CityConfig, dress: Dictionary, terrain: CityA2Terrain) -> Dictionary:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sg := SurfaceTool.new()
	sg.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any := false
	var anyg := false
	var path_col := Color(cfg.park_path_color.r, cfg.park_path_color.g, cfg.park_path_color.b, 0.9)
	for pl: PackedVector2Array in dress["paths"]:
		any = true
		anyg = true
		_ribbon(st, cfg, pl, cfg.park_path_half_lots, terrain, 0.06, path_col)
		_ribbon(sg, cfg, pl, cfg.park_path_half_lots * cfg.park_path_glow_k, terrain, 0.09, cfg.park_path_glow * 1.6)
		# Lamp points along the path, inside the park only (the rule against lamps is for open areas and highways).
		var acc := 0.0
		for k in pl.size() - 1:
			acc += pl[k].distance_to(pl[k + 1])
			if acc >= cfg.park_path_lamp_every:
				acc = 0.0
				var lp := pl[k]
				var g := terrain.height_at(lp.x, lp.y)
				for i in [0, 1, 2, 0, 2, 3]:
					var q: Array[Vector2] = [lp + Vector2(-0.06, -0.06), lp + Vector2(0.06, -0.06), lp + Vector2(0.06, 0.06), lp + Vector2(-0.06, 0.06)]
					sg.set_color(cfg.park_lamp_color * 2.0)
					sg.set_normal(Vector3.UP)
					sg.add_vertex(CityIsoCamera.lot_to_world(cfg, q[i], g + 0.8))
	for pd: Dictionary in dress["ponds"]:
		any = true
		var c: Vector2 = pd["c"]
		var r: float = pd["r"]
		var pcol := Color(cfg.park_pond_color.r, cfg.park_pond_color.g, cfg.park_pond_color.b, 0.9)
		for k in 16:
			var a0 := TAU * float(k) / 16.0
			var a1 := TAU * float(k + 1) / 16.0
			for v: Vector2 in [c, c + Vector2(cos(a0), sin(a0)) * r, c + Vector2(cos(a1), sin(a1)) * r]:
				st.set_color(pcol)
				st.set_normal(Vector3.UP)
				st.add_vertex(CityIsoCamera.lot_to_world(cfg, v, terrain.height_at(v.x, v.y) + 0.07))
	var out := {"ground": null, "glow": null}
	if any:
		out["ground"] = st.commit()
	if anyg:
		out["glow"] = sg.commit()
	return out


static func _ribbon(st: SurfaceTool, cfg: CityConfig, pts: PackedVector2Array, half: float, terrain: CityA2Terrain, lift: float, col: Color) -> void:
	for k in pts.size() - 1:
		var a := pts[k]
		var b := pts[k + 1]
		if a.is_equal_approx(b):
			continue
		var d := (b - a).normalized()
		var n := Vector2(-d.y, d.x)
		var q: Array[Vector2] = [a + n * half, b + n * half, b - n * half, a - n * half]
		var w: Array[Vector3] = []
		for v in q:
			w.append(CityIsoCamera.lot_to_world(cfg, v, terrain.height_at(v.x, v.y) + lift))
		for i in [0, 1, 2, 0, 2, 3]:
			st.set_color(col)
			st.set_normal(Vector3.UP)
			st.add_vertex(w[i])
