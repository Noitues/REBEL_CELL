class_name CityParkKit
extends RefCounted
## LOOK L5 (whole-city plate parity, hybrid port): the city's park lots as lawn with tree clumps, ported from the Blender
## plate build (art-pass city_all_corps/scripts/city_world_a2.py `park_trees`, city_preset PARKS): `park_tree_share` of
## the park lots carry `park_clumps` clumps of `park_trees` trees, each a low dome in one of the tree colours. Pure: hashed
## per lot, no RNG stream.

const SEED_PICK := 7740
const SEED_TREE := 7741
const SEED_CANOPY := 7750
const DOME_SIDES := 6
## SOLACE PARK A: the tree types of the Solace park, in CityConfig.solace_tree_species order, and their shape: width and height
## multipliers of the canopy radius, and how many stacked tiers (a conifer is two narrowing cones).
const SPECIES: Array[StringName] = [&"round", &"conifer", &"columnar", &"spreading"]
const SPECIES_SHAPE: Array[Vector3] = [Vector3(1.0, 0.55, 1.0), Vector3(0.5, 1.5, 2.0), Vector3(0.38, 1.9, 1.0), Vector3(1.45, 0.38, 1.0)]
const SEED_SPECIES := 7760


## The park lots (CityA2Builder K_PARK) of seed `city_seed` inside `r` (lots).
## G1: the vertex alpha a tree dome carries (the lawn is 1): the ground shader reads it as the not-street class tag (city_ground `tag_rough`).
const TREE_TAG_ALPHA := 0.5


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


## Round 43: how far (BU, 0 = not at all) the chunk's ground quad of lot `l` must sink so it lies under the lawn drawn over it. The ground is two triangles
## on the lot's corner heights (diagonal corner 0 - corner 2) at y -0.02; the lawn follows the terrain's own samples at `park_lawn_div` cells per side at
## `park_lawn_lift`; on a twisted slope the flat triangles rise over the lawn (round 42: grey diamonds on the north park). Pure.
static func ground_sink(cfg: CityConfig, terrain: CityA2Terrain, l: Vector2i) -> float:
	var h00 := CityMeshKit.shore_h(cfg, terrain, l.x, l.y)
	var h10 := CityMeshKit.shore_h(cfg, terrain, l.x + 1, l.y)
	var h01 := CityMeshKit.shore_h(cfg, terrain, l.x, l.y + 1)
	var h11 := CityMeshKit.shore_h(cfg, terrain, l.x + 1, l.y + 1)
	var nd := maxi(cfg.park_lawn_div, 1)
	var worst := 0.0
	for vj in nd + 1:
		for vi in nd + 1:
			var u := float(vi) / float(nd)
			var v := float(vj) / float(nd)
			var ground := (h00 + (h10 - h00) * u + (h11 - h10) * v) if v <= u else (h00 + (h11 - h01) * u + (h01 - h00) * v)
			ground -= 0.02
			var lawn := terrain.height_at(float(l.x) + u, float(l.y) + v) + cfg.park_lawn_lift
			worst = maxf(worst, ground - lawn)
	return worst + cfg.park_ground_sink_margin if worst > 0.0 else 0.0


## Lawn quads and tree domes for `parks` on `terrain` (null when there are none).
## `dress` false: the view's park dressing (CityParkDress.no_tree, view state) is not read, so the result depends on its inputs only
## (CityChunkGeometry builds it on worker threads and shares it between views).
static func blueprint(cfg: CityConfig, parks: Array[Vector2i], terrain: CityA2Terrain, solace_lots: Dictionary = {}, force_trees: bool = false, dress: bool = true, apron: bool = false, no_tree: Variant = null) -> MeshBlueprint:
	if parks.is_empty() or terrain == null:
		return null
	var nt: Dictionary = CityParkDress.no_tree if no_tree == null else no_tree  # PERF3: a worker passes its own set
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var kc := CityKitConfigData.shipped()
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
						st.set_color(Color(lc[ks[e]].r, lc[ks[e]].g, lc[ks[e]].b, 0.9))  # round 27: the lawn takes the park class tag (green ground under parks), not the street class
						st.add_vertex(lg[ks[e]])
		if dress and nt.has(l):
			continue  # round 39: a clearing, a path, a pond or the strip under a deck
		if not force_trees and CityMeshKit.hash01(SEED_PICK, l.x, l.y) >= (cfg.solace_park_tree_share if solace_lots.has(l) else cfg.park_tree_share):
			continue
		if solace_lots.has(l) and not cfg.solace_park_tree_colors.is_empty():
			if terrain.noise_at(float(l.x) * cfg.solace_meadow.x, float(l.y) * cfg.solace_meadow.x) < cfg.solace_meadow.y:
				continue  # a meadow
			for d: Dictionary in solace_trees(cfg, kc, l, cfg.solace_park_tree_colors):
				var at2: Vector2 = d["at"]
				var b := CityIsoCamera.lot_to_world(cfg, at2, terrain.height_at(at2.x, at2.y)) + Vector3(0.0, float(d["lift"]), 0.0)
				_dome(st, cfg, b, float(d["w"]), float(d["h"]) / maxf(cfg.park_tree_h, 0.001), d["col"], TREE_TAG_ALPHA, kc.park_canopy_rim)
			continue
		var cols: Array = cfg.solace_park_tree_colors if solace_lots.has(l) and not cfg.solace_park_tree_colors.is_empty() else cfg.park_tree_colors  # LOOK Solace park: its trees are green
		if kc.park_canopy_on:
			# A-213: one merged canopy per clump (no lone person-sized dark dots); the Solace parks keep their greens.
			var ccols: Array = cols if solace_lots.has(l) or kc.park_canopy_cols.is_empty() else kc.park_canopy_cols
			for canopy: Array in canopies(cfg, kc, l, ccols, 1.0 if solace_lots.has(l) else (kc.apron_canopy_k if apron else kc.park_canopy_k)):
				for d: Dictionary in canopy:
					var at: Vector2 = d["at"]
					_dome(st, cfg, CityIsoCamera.lot_to_world(cfg, at, terrain.height_at(at.x, at.y)), float(d["w"]), float(d["h"]) / maxf(cfg.park_tree_h, 0.001),
							d["col"], TREE_TAG_ALPHA, kc.park_canopy_rim)
			continue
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
	st.generate_normals()
	return MeshBlueprint.of(st.commit_to_arrays())


## A-213: the merged canopies of park lot `l` in colours `cols`: one per clump (`park_clumps`, at the clump's hashed centre), each an
## Array of domes {"at": Vector2 (lot point), "w": half-width BU, "h": height BU, "col": Color}, the main dome first; every lobe's
## centre lies inside the main dome (`park_canopy_spread` < 1), so a canopy is one silhouette, never a lone dot. Pure (hashed).
## DENSE4B: `scale` multiplies every canopy radius (the apron's shore lots draw `apron_canopy_k` times larger, so a clump reads as a tree mass, never a lone person-sized speck).
static func canopies(cfg: CityConfig, kc: CityKitConfigData, l: Vector2i, cols: Array, scale: float = 1.0) -> Array[Array]:
	var out: Array[Array] = []
	if cols.is_empty():
		return out
	for cl in cfg.park_clumps:
		var cu := Vector2(0.2 + 0.6 * CityMeshKit.hash01(SEED_TREE, l.x * 31 + cl, l.y), 0.2 + 0.6 * CityMeshKit.hash01(SEED_TREE + 1, l.x, l.y * 31 + cl))
		var hs := func(s: int, k: int) -> float: return CityMeshKit.hash01(SEED_CANOPY + s, l.x * 977 + k, l.y * 613 + cl)
		var c := Vector2(l) + cu
		var r: float = lerpf(kc.park_canopy_r_bu.x, kc.park_canopy_r_bu.y, hs.call(0, 0)) * scale
		var col: Color = cols[int(hs.call(1, 0) * cols.size()) % cols.size()]
		var domes: Array = [{"at": c, "w": r, "h": r * kc.park_canopy_h_k, "col": col}]
		var nl: int = mini(kc.park_canopy_lobes.y, kc.park_canopy_lobes.x + int(hs.call(2, 0) * float(kc.park_canopy_lobes.y - kc.park_canopy_lobes.x + 1)))
		for k in nl:
			var a: float = TAU * (float(k) + 0.6 * hs.call(3, k)) / float(nl)
			var d: float = r * kc.park_canopy_spread * lerpf(0.6, 1.0, hs.call(4, k))
			var lr: float = r * kc.park_canopy_lobe_k * lerpf(0.85, 1.1, hs.call(5, k))
			var g: float = lerpf(0.9, 1.1, hs.call(6, k))
			domes.append({"at": c + Vector2(cos(a), sin(a)) * (d / cfg.lot_bu), "w": lr, "h": lr * kc.park_canopy_h_k, "col": Color(col.r * g, col.g * g, col.b * g)})
		out.append(domes)
	return out


## SOLACE PARK A: the trees of Solace park lot `l`: `solace_park_clumps` trees, each a type picked by `solace_tree_species`
## (hashed), as domes {"at": Vector2 (lot point), "lift": BU above the ground, "w": half-width BU, "h": height BU, "col": Color};
## a conifer is two stacked narrowing cones. Pure (hashed).
static func solace_trees(cfg: CityConfig, kc: CityKitConfigData, l: Vector2i, cols: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if cols.is_empty():
		return out
	var wsum := 0.0
	for w in cfg.solace_tree_species:
		wsum += w
	for cl in cfg.solace_park_clumps:
		var hs := func(s: int) -> float: return CityMeshKit.hash01(SEED_SPECIES + s, l.x * 977 + cl, l.y * 613 + cl * 7)
		var pick: float = float(hs.call(0)) * wsum
		var sp := 0
		while sp < cfg.solace_tree_species.size() - 1 and pick >= cfg.solace_tree_species[sp]:
			pick -= cfg.solace_tree_species[sp]
			sp += 1
		var shape: Vector3 = SPECIES_SHAPE[mini(sp, SPECIES_SHAPE.size() - 1)]
		var tint: Color = cfg.solace_tree_tint[sp] if sp < cfg.solace_tree_tint.size() else Color(1, 1, 1)
		var base_col: Color = cols[int(hs.call(1) * cols.size()) % cols.size()]
		var g: float = lerpf(0.85, 1.12, float(hs.call(2)))
		var col := Color(base_col.r * tint.r * g, base_col.g * tint.g * g, base_col.b * tint.b * g)
		var at: Vector2 = Vector2(l) + Vector2(0.12 + 0.76 * float(hs.call(3)), 0.12 + 0.76 * float(hs.call(4)))
		var r: float = lerpf(kc.park_canopy_r_bu.x, kc.park_canopy_r_bu.y, float(hs.call(5))) * lerpf(0.7, 1.1, float(hs.call(6)))
		var tiers := int(shape.z)
		for t in tiers:
			var k := 1.0 - 0.35 * float(t)
			out.append({"at": at, "lift": r * shape.y * 0.55 * float(t), "w": r * shape.x * k, "h": r * shape.y * k, "col": col})
	return out


## The lawn and trees of `blueprint` as a mesh (main thread; null when there are no parks).
static func mesh(cfg: CityConfig, parks: Array[Vector2i], terrain: CityA2Terrain, solace_lots: Dictionary = {}, force_trees: bool = false, apron: bool = false, no_tree: Variant = null) -> ArrayMesh:
	var b := blueprint(cfg, parks, terrain, solace_lots, force_trees, true, apron, no_tree)
	return b.to_mesh() if b != null else null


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
	return cfg.park_edge.lerp(lawn, maxf(s, cfg.park_lawn_floor))  # round 42: no grey diamonds at the lawn's edge


## A low cone-dome of radius `w` (BU) and height `h` at `base` (a ring of DOME_SIDES faces to an apex); `rim` scales the colour of
## the lower band under the widest ring (A-213: an inked rim round the canopy; 1 = none).
static func _dome(st: SurfaceTool, cfg: CityConfig, base: Vector3, w: float, h: float, col: Color, tag: float = TREE_TAG_ALPHA, rim: float = 1.0) -> void:
	col.a = tag
	var rc := Color(col.r * rim, col.g * rim, col.b * rim, tag)
	var apex := base + Vector3(0.0, h * cfg.park_tree_h, 0.0)
	var mid := base + Vector3(0.0, h * cfg.park_tree_h * 0.45, 0.0)
	for s in DOME_SIDES:
		var a0 := TAU * float(s) / float(DOME_SIDES)
		var a1 := TAU * float(s + 1) / float(DOME_SIDES)
		var p0 := mid + Vector3(cos(a0), 0.0, sin(a0)) * w
		var p1 := mid + Vector3(cos(a1), 0.0, sin(a1)) * w
		var b0 := base + Vector3(cos(a0), 0.0, sin(a0)) * w * 0.6
		var b1 := base + Vector3(cos(a1), 0.0, sin(a1)) * w * 0.6
		var vs: Array[Vector3] = [apex, p1, p0, p0, p1, b1, p0, b1, b0]
		for i in vs.size():
			st.set_color(col if i < 3 else rc)
			st.add_vertex(vs[i])
