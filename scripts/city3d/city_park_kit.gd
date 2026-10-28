class_name CityParkKit
extends RefCounted
## LOOK L5 (whole-city plate parity, hybrid port): the city's park lots as lawn with tree clumps, ported from the Blender
## plate build (art-pass city_all_corps/scripts/city_world_a2.py `park_trees`, city_preset PARKS): `park_tree_share` of
## the park lots carry `park_clumps` clumps of `park_trees` trees, each a low dome in one of the tree colours. Pure: hashed
## per lot, no RNG stream.

const SEED_PICK := 7740
const SEED_TREE := 7741
const SEED_BLOOM := 7760
const DOME_SIDES := 6


## The park lots (CityA2Builder K_PARK) of seed `city_seed` inside `r` (lots).
## G1: the vertex alpha a tree dome carries (the lawn is 1): the ground shader reads it as the not-street class tag (city_ground `tag_rough`).
const TREE_TAG_ALPHA := 0.5
## The vertex alpha a bloom dome carries (under 0.45: the ground shader draws it as its own light, the post a park sub-class).
const BLOOM_TAG_ALPHA := 0.4


static func parks_in(city_seed: int, r: Rect2i) -> Array[Vector2i]:
	return lots_of(city_seed, r, CityA2Builder.K_PARK)


## The lots of kind `kind` (CityA2Builder K_*) of seed `city_seed` inside `r` (lots), row order.
static func lots_of(city_seed: int, r: Rect2i, kind_id: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var p := CityPlan.for_seed(city_seed)
	if p.a2 == null:
		return out
	var lots := CityA2Builder.lots_for(p, CityPlan.plan_config(), NeonCity.HQ_LOTS, NeonCity.FIST_TERRITORY,
			1.0 / CityView3D.CONFIG.height_px_bu)
	var R: Rect2i = lots["rect"]
	var kind: PackedByteArray = lots["kind"]
	var b := r.intersection(R)
	for j in range(b.position.y, b.end.y):
		for i in range(b.position.x, b.end.x):
			if kind[(j - R.position.y) * R.size.x + (i - R.position.x)] == kind_id:
				out.append(Vector2i(i, j))
	return out


## Lawn quads and tree domes for `parks` on `terrain` (null when there are none).
static func mesh(cfg: CityConfig, parks: Array[Vector2i], terrain: CityA2Terrain, solace_lots: Dictionary = {}) -> ArrayMesh:
	if parks.is_empty() or terrain == null:
		return null
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var is_park := {}
	for l in parks:
		is_park[l] = true
	var nd := maxi(cfg.park_lawn_div, 1)
	for l in parks:
		# Designer 2026-10-20: no hard lawn squares: each lot's lawn in nd x nd cells, its colour from the park field
		# (bilinear over the lot centres, broken by noise) fading to park_edge where the park ends, and two lawn tones.
		var lg: Array[Vector3] = []
		var lc: Array[Color] = []
		for vj in nd + 1:
			for vi in nd + 1:
				var at := Vector2(l) + Vector2(vi, vj) / float(nd)
				lg.append(CityIsoCamera.lot_to_world(cfg, at, terrain.height_at(at.x, at.y) + cfg.park_lawn_lift))
				lc.append(_lawn(cfg, is_park, terrain, at))
		for vj in nd:
			for vi in nd:
				var k := vj * (nd + 1) + vi
				var ks: Array[int] = [k, k + 1, k + nd + 2, k + nd + 1]
				for tri: Array in [[0, 1, 2], [0, 2, 3]]:
					for e: int in tri:
						st.set_color(lc[ks[e]])
						st.add_vertex(lg[ks[e]])
		if CityMeshKit.hash01(SEED_PICK, l.x, l.y) >= (cfg.solace_park_tree_share if solace_lots.has(l) else cfg.park_tree_share):
			continue
		var cols: Array = cfg.solace_park_tree_colors if solace_lots.has(l) and not cfg.solace_park_tree_colors.is_empty() else cfg.park_tree_colors  # LOOK Solace park: its trees are green
		var n := 0
		for cl in cfg.park_clumps:
			var cu := Vector2(0.2 + 0.6 * CityMeshKit.hash01(SEED_TREE, l.x * 31 + cl, l.y), 0.2 + 0.6 * CityMeshKit.hash01(SEED_TREE + 1, l.x, l.y * 31 + cl))
			var count := cfg.park_trees.x + int(CityMeshKit.hash01(SEED_TREE + 2, l.x + cl, l.y) * float(cfg.park_trees.y - cfg.park_trees.x + 1))
			for t in count:
				n += 1
				var hs := func(s: int) -> float: return CityMeshKit.hash01(SEED_TREE + s, l.x * 977 + n, l.y * 613 + cl)
				var at := Vector2(l) + cu + Vector2(hs.call(3) - 0.5, hs.call(4) - 0.5) * cfg.park_clump_spread
				var r := lerpf(cfg.park_tree_r.x, cfg.park_tree_r.y, hs.call(5))
				var col: Color = cols[int(hs.call(6) * cols.size()) % cols.size()]
				var g := lerpf(0.8, 1.15, hs.call(7))
				_dome(st, cfg, CityIsoCamera.lot_to_world(cfg, at, terrain.height_at(at.x, at.y)), r * cfg.park_tree_w, r,
						Color(col.r * g, col.g * g, col.b * g))
	# G1 round 9: the plum edge glow along the park boundary: on every park lot edge that meets non-park ground, two thin emissive strips (a bright inner line, a wider faint one).
	for l in parks:
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if is_park.has(l + d) or solace_lots.has(l):
				continue
			var e0 := Vector2(l) + (Vector2(1.0, 0.0) if d.x > 0 else Vector2.ZERO) if d.x != 0 else Vector2(l) + (Vector2(0.0, 1.0) if d.y > 0 else Vector2.ZERO)
			var along := Vector2(0, 1) if d.x != 0 else Vector2(1, 0)
			var inward := -Vector2(d)
			# One gradient quad: full glow on the boundary, fading to black over park_edge_glow_bu inside the lot (vertex colours interpolate: no hard line).
			var w: float = cfg.park_edge_glow_bu / cfg.lot_bu
			var bright := Color(cfg.park_edge_glow.r, cfg.park_edge_glow.g, cfg.park_edge_glow.b, BLOOM_TAG_ALPHA)
			var dark := Color(0.0, 0.0, 0.0, BLOOM_TAG_ALPHA)
			var pts: Array[Vector2] = [e0, e0 + along, e0 + along + inward * w, e0 + inward * w]
			var cols: Array[Color] = [bright, bright, dark, dark]
			var q: Array[Vector3] = []
			for pt: Vector2 in pts:
				q.append(CityIsoCamera.lot_to_world(cfg, pt, terrain.height_at(pt.x, pt.y) + cfg.park_lawn_lift * 2.0))
			for tri: Array in [[0, 1, 2], [0, 2, 3]]:
				for e: int in tri:
					st.set_color(cols[e])
					st.add_vertex(q[e])
	# G1 round 9: bloom clusters: small magenta / pink domes along the tree clumps (the plate's flowering parks).
	for l in parks:
		if CityMeshKit.hash01(SEED_PICK, l.x, l.y) >= (cfg.solace_park_tree_share if solace_lots.has(l) else cfg.park_tree_share):
			continue
		if CityMeshKit.hash01(SEED_BLOOM, l.x, l.y) >= cfg.park_bloom_share or cfg.park_bloom_colors.is_empty():
			continue
		var cu := Vector2(0.15 + 0.7 * CityMeshKit.hash01(SEED_BLOOM + 1, l.x, l.y), 0.15 + 0.7 * CityMeshKit.hash01(SEED_BLOOM + 2, l.x, l.y))
		var nb := cfg.park_bloom_n.x + int(CityMeshKit.hash01(SEED_BLOOM + 3, l.x, l.y) * float(cfg.park_bloom_n.y - cfg.park_bloom_n.x + 1))
		for b in nb:
			var hb := func(sd: int) -> float: return CityMeshKit.hash01(SEED_BLOOM + sd, l.x * 811 + b, l.y * 457 + b * 3)
			var at := Vector2(l) + cu + Vector2(hb.call(4) - 0.5, hb.call(5) - 0.5) * 0.55
			var rb := lerpf(cfg.park_bloom_r.x, cfg.park_bloom_r.y, hb.call(6))
			var cb: Color = cfg.park_bloom_colors[int(hb.call(7) * cfg.park_bloom_colors.size()) % cfg.park_bloom_colors.size()]
			_dome(st, cfg, CityIsoCamera.lot_to_world(cfg, at, terrain.height_at(at.x, at.y)), rb * 1.3, rb, cb, BLOOM_TAG_ALPHA)
	st.generate_normals()
	return st.commit()


## The lawn colour at lot point `at`: the park field there (1 deep in a park, 0 off it), noise-broken, between
## park_edge and the two lawn tones.
static func _lawn(cfg: CityConfig, is_park: Dictionary, terrain: CityA2Terrain, at: Vector2) -> Color:
	var p := at - Vector2(0.5, 0.5)
	var i0 := floori(p.x)
	var j0 := floori(p.y)
	var fx := p.x - i0
	var fy := p.y - j0
	var f := 0.0
	for dj in 2:
		for di in 2:
			var wgt := (fx if di == 1 else 1.0 - fx) * (fy if dj == 1 else 1.0 - fy)
			if is_park.has(Vector2i(i0 + di, j0 + dj)):
				f += wgt
	var n := terrain.noise_at(at.x * cfg.park_lawn_noise.x, at.y * cfg.park_lawn_noise.x)
	var h := CityMeshKit.hash01(SEED_PICK + 9, floori(at.x * 3.0), floori(at.y * 3.0))
	var s := smoothstep(0.15, 0.85, f + (h - 0.5) * cfg.park_lawn_noise.y)
	var lawn := cfg.park_lawn.lerp(cfg.park_lawn_b, clampf(n * 1.4 - 0.2, 0.0, 1.0))
	return cfg.park_edge.lerp(lawn, s)


## A low cone-dome of radius `w` (BU) and height `h` at `base` (a ring of DOME_SIDES faces to an apex).
static func _dome(st: SurfaceTool, cfg: CityConfig, base: Vector3, w: float, h: float, col: Color, tag: float = TREE_TAG_ALPHA) -> void:
	col.a = tag
	var apex := base + Vector3(0.0, h * cfg.park_tree_h, 0.0)
	var mid := base + Vector3(0.0, h * cfg.park_tree_h * 0.45, 0.0)
	for s in DOME_SIDES:
		var a0 := TAU * float(s) / float(DOME_SIDES)
		var a1 := TAU * float(s + 1) / float(DOME_SIDES)
		var p0 := mid + Vector3(cos(a0), 0.0, sin(a0)) * w
		var p1 := mid + Vector3(cos(a1), 0.0, sin(a1)) * w
		var b0 := base + Vector3(cos(a0), 0.0, sin(a0)) * w * 0.6
		var b1 := base + Vector3(cos(a1), 0.0, sin(a1)) * w * 0.6
		for v: Vector3 in [apex, p1, p0, p0, p1, b1, p0, b1, b0]:
			st.set_color(col)
			st.add_vertex(v)
