class_name CityMeshKit
extends RefCounted
## ART-1 1D: geometry of the real-time unified city (bible §1.2 Cv2, §6.1). Building
## families are unit prisms (square / hex / octagon footprints x facet-row classes) split
## into jittered triangles (concept `unified40.fgrid`: ~1.7 BU cells, interior points
## jittered, a tone value per triangle); each building extrusion is one MultiMesh instance
## (footprint basis, base, height; taper in INSTANCE_CUSTOM). Ground, street lots and lane
## glow are one mesh each. Deterministic: hashes of indices, no RNG.

## CUSTOM0 per vertex: x = tone 0-1 (per triangle), y = 1 on roofs, z = roof rim 0-1, w = 0.
## UV = the wall's start corner (unit footprint x/z), UV2 = the wall's edge vector.

const ROOF := 1.0
## The facet mesh pushes interior wall points along the wall normal by `facet_normal_jitter` times this, in unit footprint space.
const NORMAL_JITTER_SCALE := 0.1


## How far (BU) a wall's facet points can stand out of its plane: the unit-space normal jitter times the wall's depth (`depth` BU, the footprint's extent across it).
static func wall_bulge(cfg: CityConfig, depth: float) -> float:
	return cfg.facet_normal_jitter * NORMAL_JITTER_SCALE * depth


## Integer hash to 0-1 (the city's view hash; NeonCity._h style).
static func hash01(a: int, b: int, c: int = 0) -> float:
	var n := (a * 73856093) ^ (b * 19349663) ^ (c * 83492791)
	n = (n ^ (n >> 13)) * 1274126177
	n = n ^ (n >> 16)
	return float(n & 0xFFFF) / 65535.0


## Unit footprint of a family with `sides` corners, centred on 0 (square: -0.5..0.5;
## n-gon: radius 1, corner k at angle 2 pi k / n).
static func unit_footprint(sides: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	if sides == 4:
		out.append_array([Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)])
		return out
	for k in sides:
		var t := TAU * k / sides
		out.append(Vector2(cos(t), sin(t)))
	return out


## The instance transform mapping the unit footprint of `poly.size()` sides onto `poly`
## (world X/Z), base `y0`, height `h`; Transform3D() when the footprint does not fit.
static func instance_transform(poly: PackedVector2Array, y0: float, h: float) -> Transform3D:
	var n := poly.size()
	if n == 4:
		var e1 := poly[1] - poly[0]
		var e3 := poly[3] - poly[0]
		var o := poly[0] + (e1 + e3) * 0.5
		if e1.cross(e3) < 0.0:
			# Mirrored order: swap the axes (the unit square maps onto itself).
			var t := e1
			e1 = e3
			e3 = t
		return Transform3D(Basis(Vector3(e1.x, 0, e1.y), Vector3(0, h, 0), Vector3(e3.x, 0, e3.y)), Vector3(o.x, y0, o.y))
	var c := Vector2.ZERO
	for p in poly:
		c += p
	c /= n
	var r := poly[0] - c
	var ax := Vector3(r.x, 0, r.y)
	# The next corner fixes the turning direction.
	var r1 := poly[1] - c
	var bz := Vector3(-r.y, 0, r.x)
	if r.cross(r1) < 0.0:
		bz = -bz
	return Transform3D(Basis(ax, Vector3(0, h, 0), bz), Vector3(c.x, y0, c.y))


## A unit prism family: `sides` corners, `rows` facet rows, `cols` facet columns per wall,
## interior points jittered by `jitter` of a cell and `njitter` along the wall normal
## (unit space); `salt` varies the family's pattern.
static func unit_prism(sides: int, rows: int, cols: int, jitter: float, njitter: float, salt: int) -> ArrayMesh:
	var fp := unit_footprint(sides)
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var cust := PackedFloat32Array()
	var tri := 0
	for k in sides:
		var a := fp[k]
		var b := fp[(k + 1) % sides]
		var e := b - a
		var nrm := Vector2(e.y, -e.x).normalized()
		if nrm.dot((a + b) * 0.5) < 0.0:
			nrm = -nrm
		var grid: Array[PackedVector3Array] = []
		for j in rows + 1:
			var row := PackedVector3Array()
			for i in cols + 1:
				var u := float(i) / cols
				var v := float(j) / rows
				var p := a.lerp(b, u)
				var y := v
				if i > 0 and i < cols and j > 0 and j < rows:
					var ju := (hash01(k * 131 + i, j, salt) - 0.5) * 2.0 * jitter / cols
					var jv := (hash01(k * 131 + i, j, salt + 1) - 0.5) * 2.0 * jitter / rows
					var jn := (hash01(k * 131 + i, j, salt + 2) - 0.5) * 2.0 * njitter
					p += e * ju + nrm * jn
					y += jv
				row.append(Vector3(p.x, y, p.y))
			grid.append(row)
		for j in rows:
			for i in cols:
				var p00 := grid[j][i]
				var p10 := grid[j][i + 1]
				var p11 := grid[j + 1][i + 1]
				var p01 := grid[j + 1][i]
				var quads: Array = [[p00, p11, p10], [p00, p01, p11]] if (i + j) % 2 == 0 else [[p00, p01, p10], [p10, p01, p11]]
				for t3: Array in quads:
					var tone := hash01(tri, salt, 7)
					tri += 1
					for q: Vector3 in t3:
						verts.append(q)
						uvs.append(a)
						uv2s.append(e)
						cust.append_array([tone, 0.0, 0.0, 0.0])
	# Roof: a fan from a slightly pushed centre (facet_quad with jit 0.01).
	var top_c := Vector3(0, 1.0, 0)
	for k in sides:
		var a := fp[k]
		var b := fp[(k + 1) % sides]
		var tone := hash01(tri, salt, 9)
		tri += 1
		for q in [[top_c, 0.0], [Vector3(b.x, 1.0, b.y), 1.0], [Vector3(a.x, 1.0, a.y), 1.0]]:
			verts.append(q[0])
			uvs.append(Vector2.ZERO)
			uv2s.append(Vector2.ZERO)
			cust.append_array([tone, ROOF, float(q[1]), 0.0])
	return _mesh(verts, uvs, uv2s, cust)


static func _mesh(verts: PackedVector3Array, uvs: PackedVector2Array, uv2s: PackedVector2Array, cust: PackedFloat32Array) -> ArrayMesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_TEX_UV2] = uv2s
	arr[Mesh.ARRAY_CUSTOM0] = cust
	var normals := PackedVector3Array()
	normals.resize(verts.size())
	normals.fill(Vector3.UP)
	arr[Mesh.ARRAY_NORMAL] = normals
	var m := ArrayMesh.new()
	var fmt := Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, fmt)
	return m


## The facet-row class of height `h` (BU).
static func height_class(cfg: CityConfig, h: float) -> int:
	for k in cfg.height_classes.size():
		if h <= cfg.height_classes[k]:
			return k
	return cfg.height_classes.size() - 1


## Family key of a prism: sides * 16 + height class.
static func family_of(cfg: CityConfig, pr: Dictionary) -> int:
	return (pr["poly"] as PackedVector2Array).size() * 16 + height_class(cfg, float(pr["h"]))


## Groups the district's prisms by family: key -> Array of prism indices (prism order).
static func families(cfg: CityConfig, d: CityDistrict) -> Dictionary:
	var out := {}
	for n in d.prisms.size():
		var key := family_of(cfg, d.prisms[n])
		if not out.has(key):
			out[key] = []
		(out[key] as Array).append(n)
	return out


## The base colour of a building. LOOK L5 (hybrid port of the Blender plate build, city_preset DISTRICTS `mat` and
## DAY_MATS): the territory's district material (per building key) pulled `day_mats_k` toward a weighted facade family
## (concrete, glass, brick, rust, pale stone; the sprawl's own mix off-territory). Without district_mats: the old
## family mix + territory tint (unified40.city_building).
static func base_color(cfg: CityConfig, pr: Dictionary) -> Color:
	var key := absi(int(pr["key"]))
	var terr: StringName = pr["terr"]
	var ident := CityCorpIdentity.palette(terr)  # PROCGEN S9.1: a corporation with an identity table takes its palette whole
	if not ident.is_empty():
		var ic: Color = ident[key % ident.size()]
		var ig := 1.0 + cfg.facade_value_jitter * (hash01(key, DAY_MAT_SEED + 2) * 2.0 - 1.0)
		return Color(ic.r * ig, ic.g * ig, ic.b * ig)
	if not cfg.district_mats.is_empty():
		var mats: Array = cfg.district_mats.get(String(terr), cfg.district_mats.get("", []))
		if not mats.is_empty():
			var dm: Color = mats[key % mats.size()]
			var fams: Array = cfg.day_mats.get("sprawl" if terr == &"" else "city", [])
			var c := dm
			if not fams.is_empty():
				# Some buildings take their family colour whole (the plate's white concrete, dark glass, rust), the rest blend.
				var k := 1.0 if hash01(key, DAY_MAT_SEED + 1) < cfg.day_mats_pure_share else cfg.day_mats_k
				c = dm.lerp(_weighted(fams, hash01(key, DAY_MAT_SEED)), k)
			var g := 1.0 + cfg.facade_value_jitter * (hash01(key, DAY_MAT_SEED + 2) * 2.0 - 1.0)
			return Color(c.r * g, c.g * g, c.b * g)
	var fam := cfg.families[key % cfg.families.size()]
	if terr == &"":
		return fam
	return fam.lerp(Palette.corp_color(terr), cfg.territory_tint)


const DAY_MAT_SEED := 9001


## The colour of weighted list `fams` ([weight, Color] pairs) at `u` in [0, 1].
static func _weighted(fams: Array, u: float) -> Color:
	var total := 0.0
	for f: Array in fams:
		total += float(f[0])
	var t := u * total
	for f: Array in fams:
		t -= float(f[0])
		if t <= 0.0:
			return f[1]
	return (fams[fams.size() - 1] as Array)[1]


## The ground mesh: asphalt, plazas, street lots (lot quads at height 0).
static func ground_mesh(cfg: CityConfig, d: CityDistrict) -> ArrayMesh:
	var r := cfg.district_radius * cfg.lot_bu * 1.6
	return ground_mesh_of(cfg, Rect2(-r, -r, r * 2.0, r * 2.0), d.plazas, d.streets)


## ART-5 5a: the ground of world rect `area` (X/Z): asphalt, then plazas and street lots.
static func ground_mesh_of(cfg: CityConfig, area: Rect2, plazas: Array, streets: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var a := area.position
	var b := area.end
	_quad(st, Vector3(a.x, -0.02, a.y), Vector3(b.x, -0.02, a.y), Vector3(b.x, -0.02, b.y), Vector3(a.x, -0.02, b.y), cfg.ground)
	for p: Dictionary in plazas:
		var l: Vector2i = p["lot"]
		var col := cfg.plaza.lerp(Palette.corp_color(p["terr"]), 0.12)
		_lot_quad(st, cfg, l, 0.005, col)
	for s: Dictionary in streets:
		_lot_quad(st, cfg, s["lot"], 0.01, cfg.street)
	st.generate_normals()
	return st.commit()


## CITY-A2 step 2: the ground of lots `r` on `terrain`: one asphalt quad per lot at its corners' heights (so the ground,
## the streets and the plazas follow the hills and stay one surface), then plazas and street lots over them. `sink`: lot -> BU the lot's asphalt is lowered (CityParkKit.ground_sink).
static func ground_blueprint_on(cfg: CityConfig, r: Rect2i, plazas: Array, streets: Array, terrain: CityA2Terrain, sink: Dictionary = {}) -> MeshBlueprint:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var added := 0
	for j in range(r.position.y, r.end.y):
		for i in range(r.position.x, r.end.x):
			# LOOK L5: no floor over a lot under the sea (all corners at or below 0): the seabed shows through the water.
			if terrain.height_at(i, j) <= 0.0 and terrain.height_at(i + 1, j) <= 0.0 and terrain.height_at(i + 1, j + 1) <= 0.0 and terrain.height_at(i, j + 1) <= 0.0:
				continue
			# COV2: a river lot in its bed has no floor at the bank's height (the river is drawn `river_wall_h` under it, CityWater)
			if terrain.river_bed and terrain.is_river_lot(i, j):
				continue
			_lot_quad_land(st, cfg, terrain, Rect2i(i, j, 1, 1), -0.02 - float(sink.get(Vector2i(i, j), 0.0)))  # round 43: `sink` (lot -> BU) puts a lawn lot's asphalt under its lawn
			added += 1
	for p: Dictionary in plazas:
		_lot_quad_on(st, cfg, terrain, p["lot"], 0.005, cfg.plaza.lerp(Palette.corp_color(p["terr"]), 0.12))
		added += 1
	var street_lots := {}
	for s0: Dictionary in streets:
		street_lots[s0["lot"]] = true
	for s: Dictionary in streets:
		# G1 round 9: a street lot over river water is a bridge: a stone deck just over the water with a parapet along its open sides.
		var rl: Vector2i = s["lot"]
		if terrain.is_river_lot(rl.x, rl.y):
			_deck_on(st, cfg, terrain, s, street_lots)
			added += 1
			continue
		# Designer 2026-10-20 (the dark steps along the ring road): a lot under a raised deck (CityA2Features) keeps its
		# ground, not a street square, so the deck's smooth line is the road.
		var sl: Vector2i = s["lot"]
		if cfg.ground_deck_classes.has(terrain.road_class(sl.x, sl.y)):
			continue
		_lot_quad_on(st, cfg, terrain, sl, 0.01, cfg.street)
		added += 1
	if added == 0:
		return MeshBlueprint.of([])  # SurfaceTool.commit_to_arrays reports an error on an empty surface
	# LOOK L5 (designer 2026-10-20, "the stepped ground edge"): shared corners weld, so the slope shades smooth rather
	# than as each lot's two flat triangles (the shore's sawtooth).
	if cfg.ground_smooth_normals:
		st.index()
	st.generate_normals()
	return MeshBlueprint.of(st.commit_to_arrays())


## The ground of `ground_blueprint_on` as a mesh (main thread).
static func ground_mesh_on(cfg: CityConfig, r: Rect2i, plazas: Array, streets: Array, terrain: CityA2Terrain, sink: Dictionary = {}) -> ArrayMesh:
	return ground_blueprint_on(cfg, r, plazas, streets, terrain, sink).to_mesh()


## G1 round 9: the deck of bridge lot `s` (a street lot over river water): top at river_wall_h + river_deck_h, sides down into the water, and a parapet along each open
## lateral side (the neighbour across is river water that is not itself a street lot).
static func _deck_on(st: SurfaceTool, cfg: CityConfig, terrain: CityA2Terrain, s: Dictionary, street_lots: Dictionary) -> void:
	var l: Vector2i = s["lot"]
	# COV2: over a river in its bed the deck rides the banks' level (the lot's mean corner ground) instead of sea level
	var g := 0.0
	if terrain.river_bed:
		g = (terrain.height_at(l.x, l.y) + terrain.height_at(l.x + 1, l.y) + terrain.height_at(l.x + 1, l.y + 1) + terrain.height_at(l.x, l.y + 1)) * 0.25 			- cfg.river_wall_h
	var y1 := g + cfg.river_wall_h + cfg.river_deck_h
	var lo := Vector2(l)
	_prism(st, cfg, [lo, lo + Vector2(1, 0), lo + Vector2(1, 1), lo + Vector2(0, 1)], g - cfg.seawall_drop, y1, cfg.street)
	var ai: bool = s["along_i"]
	var aj: bool = s["along_j"]
	if ai == aj:
		return
	var w := cfg.river_rail_w_bu / cfg.lot_bu
	for sd in [-1, 1]:
		var n := l + (Vector2i(sd, 0) if ai else Vector2i(0, sd))
		if street_lots.has(n) or not terrain.is_river_lot(n.x, n.y):
			continue
		var e0 := lo + (Vector2(1.0 if sd > 0 else 0.0, 0.0) if ai else Vector2(0.0, 1.0 if sd > 0 else 0.0))
		var e1 := e0 + (Vector2(0, 1) if ai else Vector2(1, 0))
		var inward := Vector2(-sd, 0) if ai else Vector2(0, -sd)
		_prism(st, cfg, [e0, e1, e1 + inward * w, e0 + inward * w], y1 - 0.02, y1 + cfg.river_rail_h, cfg.river_rail_color)


## A prism on the lot-space quad `q` from y0 to y1 (BU): a top and four sides, the sides drawn from both faces.
static func _prism(st: SurfaceTool, cfg: CityConfig, q: Array, y0: float, y1: float, col: Color) -> void:
	var lo: Array[Vector3] = []
	var hi: Array[Vector3] = []
	for c: Vector2 in q:
		lo.append(CityIsoCamera.lot_to_world(cfg, c, y0))
		hi.append(CityIsoCamera.lot_to_world(cfg, c, y1))
	_quad(st, hi[0], hi[1], hi[2], hi[3], col)
	for k in 4:
		var k2 := (k + 1) % 4
		for tri: Array in [[lo[k], lo[k2], hi[k2]], [lo[k], hi[k2], hi[k]], [lo[k], hi[k2], lo[k2]], [lo[k], hi[k], hi[k2]]]:
			for p: Vector3 in tri:
				st.set_color(col)
				st.set_normal(Vector3.UP)
				st.add_vertex(p)



## CITY-A2 step 2 / r2: the land past the city, one surface with the chunks' ground: a quad per lot over the raster
## (snapped out to the coarse grid's lines) outside `hole` (lots; the chunks draw their own ground there, on the same
## corners), a quad per coarse cell past it; a quad with a land corner only, at its corners' heights (the sea mesh covers
## the water corners at sea level). The fine / coarse boundary lies where the heights are the coarse grid's own, so the
## two meet without a crack.
## (As a MeshBlueprint: plain arrays a worker thread builds; `land_mesh` makes the mesh, on the main thread.)
static func land_blueprint(cfg: CityConfig, terrain: CityA2Terrain, hole: Rect2i) -> MeshBlueprint:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var s := terrain.step
	var cr := terrain.coarse_rect
	var fr := terrain.fine_rect
	var p0 := cr.position + ((fr.position - cr.position) / s) * s
	var p1 := cr.position + ((fr.end - cr.position + Vector2i(s - 1, s - 1)) / s) * s
	var fine := Rect2i(p0, p1 - p0).intersection(cr)
	var any := false
	for j in range(cr.position.y, cr.end.y, s):
		for i in range(cr.position.x, cr.end.x, s):
			var cell := Rect2i(i, j, s, s)
			if fine.encloses(cell):
				for jj in range(j, j + s):
					for ii in range(i, i + s):
						if not hole.has_point(Vector2i(ii, jj)):
							any = _land_quad(st, cfg, terrain, Rect2i(ii, jj, 1, 1)) or any
			else:
				any = _land_quad(st, cfg, terrain, cell) or any
	if not any:
		return null
	if cfg.ground_smooth_normals:
		st.index()
	st.generate_normals()
	return MeshBlueprint.of(st.commit_to_arrays())


## The land mesh of `land_blueprint` (main thread; null when there is no land).
static func land_mesh(cfg: CityConfig, terrain: CityA2Terrain, hole: Rect2i) -> ArrayMesh:
	var b := land_blueprint(cfg, terrain, hole)
	return b.to_mesh() if b != null else null


## G1: the terrain height at lattice corner (x, y) for the VISUAL ground only: the beach (corners under `beach_bu`) is smoothed by a 5x5 binomial over the neighbours, so the
## shoreline contour (where the ground meets the sea plane) is a smooth curve instead of the lot-stepped staircase. Corners at or above `beach_bu` keep the terrain's own height,
## so building bases and the ownership / water mask (which read terrain.height_at) are untouched.
static func shore_h(cfg: CityConfig, terrain: CityA2Terrain, x: int, y: int) -> float:
	var h := terrain.height_at(x, y)
	if not cfg.shore_smooth_on or h >= cfg.shore_beach_bu:
		return h
	var acc := 0.0
	var ws := 0.0
	const W: Array[float] = [1.0, 4.0, 6.0, 4.0, 1.0]
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			var w: float = W[dx + 2] * W[dy + 2]
			acc += w * minf(terrain.height_at(x + dx, y + dy), cfg.shore_beach_bu)
			ws += w
	var sm := acc / ws
	# Never raise a corner above the land that is really there, never sink real land (h >= 0) under the sea plane.
	return minf(sm, cfg.shore_beach_bu) if h < 0.0 else maxf(sm, minf(h, 0.0))


static func _land_quad(st: SurfaceTool, cfg: CityConfig, terrain: CityA2Terrain, cell: Rect2i) -> bool:
	var q: Array[Vector3] = []
	var land := false
	for c: Vector2i in [cell.position, Vector2i(cell.end.x, cell.position.y), cell.end, Vector2i(cell.position.x, cell.end.y)]:
		var h := shore_h(cfg, terrain, c.x, c.y)
		# Which cells are land is the terrain's own answer (the water mask is untouched); only the heights are smoothed.
		land = land or terrain.height_at(c.x, c.y) > 0.0
		q.append(CityIsoCamera.lot_to_world(cfg, Vector2(c), h - 0.02))
	if land:
		_quad_c(st, q, _land_cols(cfg, terrain, cell))
	return land


## LOOK L5: a ground lot `cell` at its corners' heights + `y`, coloured per corner by CityTerrainColor.
static func _lot_quad_land(st: SurfaceTool, cfg: CityConfig, terrain: CityA2Terrain, cell: Rect2i, y: float) -> void:
	var q: Array[Vector3] = []
	for c: Vector2i in [cell.position, Vector2i(cell.end.x, cell.position.y), cell.end, Vector2i(cell.position.x, cell.end.y)]:
		q.append(CityIsoCamera.lot_to_world(cfg, Vector2(c), shore_h(cfg, terrain, c.x, c.y) + y))
	_quad_c(st, q, _land_cols(cfg, terrain, cell))


## The four corner colours of land cell `cell`: the terrain rule (CityTerrainColor) toward cfg.ground by cfg.terrain_ground_mix.
static func _land_cols(cfg: CityConfig, terrain: CityA2Terrain, cell: Rect2i) -> Array[Color]:
	var out: Array[Color] = []
	for c: Vector2i in [cell.position, Vector2i(cell.end.x, cell.position.y), cell.end, Vector2i(cell.position.x, cell.end.y)]:
		out.append(CityTerrainColor.at(cfg, terrain, c).lerp(cfg.ground, cfg.terrain_ground_mix))
	return out


## CITY-A2 step 2: a flat-topology grid over world rect `area` (X/Z) every `step_bu`, lifted `lift` BU over `terrain`
## (the network decal follows the hills; its shader reads world X/Z).
static func terrain_plane(cfg: CityConfig, area: Rect2, terrain: CityA2Terrain, lift: float, step_bu: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := maxi(ceili(area.size.x / step_bu), 1)
	var nz := maxi(ceili(area.size.y / step_bu), 1)
	var dx := area.size.x / nx
	var dz := area.size.y / nz
	for z in nz:
		for x in nx:
			var q: Array[Vector3] = []
			for c: Vector2 in [Vector2(x, z), Vector2(x + 1, z), Vector2(x + 1, z + 1), Vector2(x, z + 1)]:
				var w := Vector2(area.position.x + c.x * dx, area.position.y + c.y * dz)
				var l := CityIsoCamera.world_to_lot(cfg, Vector3(w.x, 0.0, w.y))
				q.append(Vector3(w.x, terrain.height_at(l.x, l.y) + lift, w.y))
			_quad(st, q[0], q[1], q[2], q[3], Color.WHITE)
	return st.commit()


static func _lot_quad_on(st: SurfaceTool, cfg: CityConfig, terrain: CityA2Terrain, l: Vector2i, y: float, col: Color) -> void:
	var q: Array[Vector3] = []
	for c: Vector2i in [l, l + Vector2i(1, 0), l + Vector2i(1, 1), l + Vector2i(0, 1)]:
		q.append(CityIsoCamera.lot_to_world(cfg, Vector2(c), terrain.height_at(c.x, c.y) + y))
	_quad(st, q[0], q[1], q[2], q[3], col)


## Lane glow strips (unified40 GLANE): a soft bed and 3-12 bright strokes per street lot
## in its lane colour (vertex colour = emission).
static func lane_mesh(cfg: CityConfig, d: CityDistrict) -> ArrayMesh:
	return lane_mesh_of(cfg, d.streets)


## ART-5 5a: lane glow strips of street lots `streets` (one chunk's).
## CITY-A2 step 2: with `terrain`, each strip's corners stand on the ground under them.
static func lane_blueprint_of(cfg: CityConfig, streets: Array, terrain: CityA2Terrain = null) -> MeshBlueprint:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var u := cfg.lot_bu
	var any := false
	for s: Dictionary in streets:
		if s["along_i"] and s["along_j"]:
			continue
		var l: Vector2i = s["lot"]
		var ai: bool = s["along_i"]
		var a := Vector2(l.x + 0.5, l.y) if ai else Vector2(l.x, l.y + 0.5)
		var b := Vector2(l.x + 0.5, l.y + 1) if ai else Vector2(l.x + 1, l.y + 0.5)
		var wa := CityIsoCamera.lot_to_world(cfg, a)
		var wb := CityIsoCamera.lot_to_world(cfg, b)
		var col: Color = s["col"]
		if cfg.traffic_corp_colour_on:
			col = cfg.traffic_lane_neutral * cfg.traffic_lane_neutral_gain  # art variant: the street lots carry no colour of their own
		var tr: float = s["traffic"]
		var strokes := 7 + int(tr * 23.0)
		var half := (1.5 + strokes * 0.42) / cfg.lane_bed_px * u
		var dir := (wb - wa).normalized()
		var nrm := Vector3(-dir.z, 0, dir.x)
		var bed := col * (cfg.lane_glow_base + tr * cfg.lane_glow_traffic)
		var deck := 0.0
		var bridge := terrain != null and terrain.is_river_lot(l.x, l.y)
		if bridge:
			deck = cfg.river_wall_h + cfg.river_deck_h
			bed *= 0.35
			half = minf(half, cfg.lot_bu * 0.3)
		_strip_on(st, cfg, terrain, wa - dir * 0.3, wb + dir * 0.3, nrm, half + 0.5, 0.02 + deck, bed)
		any = true
		var nl := mini(strokes, 3 + int(tr * 9.0))
		for k in nl:
			var t := (k + 0.5) / nl * 2.0 - 1.0
			var lane := t * half * 0.8 + (hash01(l.x * 7919 + l.y, k, 3) - 0.5) * 0.25
			var al := 0.55 + 0.35 * hash01(l.x, l.y * 31 + k, 4) + tr * 0.15
			var c2 := Color(minf(1.0, col.r * al), minf(1.0, col.g * al), minf(1.0, col.b * al))
			_strip_on(st, cfg, terrain, wa + nrm * lane - dir * 0.35, wb + nrm * lane + dir * 0.35, nrm, cfg.lane_stroke_bu * 0.5, 0.04 + deck, c2 * (0.5 if bridge else 1.0))
	return MeshBlueprint.of(st.commit_to_arrays()) if any else null


## The lane strips of `lane_blueprint_of` as a mesh (main thread; null when there are none).
static func lane_mesh_of(cfg: CityConfig, streets: Array, terrain: CityA2Terrain = null) -> ArrayMesh:
	var b := lane_blueprint_of(cfg, streets, terrain)
	return b.to_mesh() if b != null else null


## Car part ids (CUSTOM0.x): body, lane-colour light, headlight, tail light.
enum Part { BODY, LANE, HEAD, TAIL }


## A sky-lane car tier mesh (bible §4.1 car LOD; X = heading, Y up, Z side), its speed
## line `streak` BU long behind the nose. 0 FAR: head dot + lane line; 1 MEDIUM: small box
## + line; 2 CLOSE: wedge body, dark cabin, lane stripes, under-glow, head and tail lights
## + a thick line.
static func car_mesh(tier: int, streak: float) -> ArrayMesh:
	var v := PackedVector3Array()
	var c := PackedFloat32Array()
	match tier:
		0:
			_box(v, c, Vector3(-streak, -0.1, -0.12), Vector3(0, 0.1, 0.12), Part.LANE)
			_box(v, c, Vector3(-0.3, -0.3, -0.3), Vector3(0.3, 0.3, 0.3), Part.HEAD)
		1:
			_box(v, c, Vector3(-streak, -0.08, -0.1), Vector3(-1.2, 0.08, 0.1), Part.LANE)
			_box(v, c, Vector3(-1.2, -0.3, -0.6), Vector3(1.2, 0.3, 0.6), Part.BODY)
		_:
			_box(v, c, Vector3(-streak, -0.15, -0.3), Vector3(-1.5, 0.15, 0.3), Part.LANE)
			_box(v, c, Vector3(-1.5, -0.25, -0.7), Vector3(1.4, 0.2, 0.7), Part.BODY)
			_box(v, c, Vector3(-0.9, 0.2, -0.5), Vector3(0.6, 0.6, 0.5), Part.BODY)
			_box(v, c, Vector3(-1.5, -0.05, -0.74), Vector3(1.2, 0.05, 0.74), Part.LANE)
			_box(v, c, Vector3(-1.2, -0.35, -0.5), Vector3(1.0, -0.27, 0.5), Part.LANE)
			_box(v, c, Vector3(1.4, -0.15, -0.6), Vector3(1.5, 0.05, -0.3), Part.HEAD)
			_box(v, c, Vector3(1.4, -0.15, 0.3), Vector3(1.5, 0.05, 0.6), Part.HEAD)
			_box(v, c, Vector3(-1.6, -0.1, -0.6), Vector3(-1.5, 0.1, 0.6), Part.TAIL)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_CUSTOM0] = c
	var cols := PackedColorArray()
	cols.resize(v.size())
	cols.fill(Color.WHITE)
	arr[Mesh.ARRAY_COLOR] = cols
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return m


static func _box(v: PackedVector3Array, c: PackedFloat32Array, lo: Vector3, hi: Vector3, part: int) -> void:
	var p := [Vector3(lo.x, lo.y, lo.z), Vector3(hi.x, lo.y, lo.z), Vector3(hi.x, lo.y, hi.z), Vector3(lo.x, lo.y, hi.z),
		Vector3(lo.x, hi.y, lo.z), Vector3(hi.x, hi.y, lo.z), Vector3(hi.x, hi.y, hi.z), Vector3(lo.x, hi.y, hi.z)]
	for f in [[0, 1, 2, 3], [4, 7, 6, 5], [0, 4, 5, 1], [1, 5, 6, 2], [2, 6, 7, 3], [3, 7, 4, 0]]:
		for k in [0, 1, 2, 0, 2, 3]:
			v.append(p[f[k]])
			c.append_array([float(part), 0.0, 0.0, 0.0])


## `_strip` on the ground of `terrain` (null: flat at 0).
static func _strip_on(st: SurfaceTool, cfg: CityConfig, terrain: CityA2Terrain, a: Vector3, b: Vector3, nrm: Vector3, half: float, y: float,
		col: Color) -> void:
	if terrain == null:
		_strip(st, a, b, nrm, half, y, col)
		return
	var q: Array[Vector3] = []
	for p: Vector3 in [a + nrm * half, b + nrm * half, b - nrm * half, a - nrm * half]:
		var l := CityIsoCamera.world_to_lot(cfg, p)
		q.append(Vector3(p.x, terrain.height_at(l.x, l.y) + y, p.z))
	_quad(st, q[0], q[1], q[2], q[3], col)


static func _strip(st: SurfaceTool, a: Vector3, b: Vector3, nrm: Vector3, half: float, y: float, col: Color) -> void:
	var up := Vector3(0, y, 0)
	_quad(st, a + nrm * half + up, b + nrm * half + up, b - nrm * half + up, a - nrm * half + up, col)


static func _lot_quad(st: SurfaceTool, cfg: CityConfig, l: Vector2i, y: float, col: Color) -> void:
	var p0 := CityIsoCamera.lot_to_world(cfg, Vector2(l.x, l.y), y)
	var p1 := CityIsoCamera.lot_to_world(cfg, Vector2(l.x + 1, l.y), y)
	var p2 := CityIsoCamera.lot_to_world(cfg, Vector2(l.x + 1, l.y + 1), y)
	var p3 := CityIsoCamera.lot_to_world(cfg, Vector2(l.x, l.y + 1), y)
	_quad(st, p0, p1, p2, p3, col)


## Quad a-b-c-d, wound to face up (+Y).
## `_quad` with a colour per corner (q and cols in a, b, c, d order).
static func _quad_c(st: SurfaceTool, q: Array[Vector3], cols: Array[Color]) -> void:
	var up := (q[1] - q[0]).cross(q[3] - q[0]).y > 0.0
	var order: Array[int] = [0, 1, 2, 0, 2, 3]
	if up:
		order = [0, 2, 1, 0, 3, 2]
	for k in order:
		st.set_color(cols[k])
		st.set_normal(Vector3.UP)
		st.add_vertex(q[k])


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
	var up := (b - a).cross(d - a).y > 0.0
	var order := PackedVector3Array([a, b, c, a, c, d]) if not up else PackedVector3Array([a, c, b, a, d, c])
	for p in order:
		st.set_color(col)
		st.set_normal(Vector3.UP)
		st.add_vertex(p)


# --- ART-5 5a: the whole city's chunked building families and LODs --------------------------

## Floats per MultiMesh instance: transform (3x4), colour, custom.
const INSTANCE_FLOATS := 20
## Unit meshes made so far: "key|lod|rows|cols" -> ArrayMesh (pure functions of their key).
static var _unit_cache: Dictionary = {}


## Facet rows of height class `hc` at building LOD `lod` (CityLod.building_lod).
static func lod_rows(cfg: CityConfig, hc: int, lod: int) -> int:
	var share: float = cfg.lod_rows_share[clampi(lod, 0, cfg.lod_rows_share.size() - 1)]
	if share <= 0.0:
		return 1
	return maxi(1, roundi(cfg.height_class_rows[hc] * share))


## The unit prism of family `key` (sides * 16 + height class) at building LOD `lod`
## (cached: the same mesh for every chunk).
static func family_mesh(cfg: CityConfig, key: int, lod: int) -> ArrayMesh:
	if CitySolaceKit.is_kit_key(key):
		return CitySolaceKit.mesh(cfg, key, lod)
	if CityShapeKit.is_shape_key(key):
		return CityShapeKit.mesh(cfg, key, lod)
	var sides := key / 16
	var hc := key % 16
	var rows := lod_rows(cfg, hc, lod)
	var cols: int = cfg.lod_cols[clampi(lod, 0, cfg.lod_cols.size() - 1)]
	var k := "%d|%d|%d|%d|%s" % [key, lod, rows, cols, cfg.resource_path]
	if not _unit_cache.has(k):
		var jit := cfg.facet_jitter if rows > 1 else 0.0
		_unit_cache[k] = unit_prism(sides, rows, cols, jit, cfg.facet_normal_jitter * NORMAL_JITTER_SCALE if rows > 1 else 0.0, key)
	return _unit_cache[k]


## Groups prisms `idx` (indices into `prisms`) by family: key -> PackedInt32Array, in
## index order. With a layout seed (`city_seed` >= 0) the Solace prisms group under their kit's key (CitySolaceKit); without,
## every prism keeps its prism family.
static func families_of(cfg: CityConfig, prisms: Array[Dictionary], idx: PackedInt32Array, city_seed: int = -1) -> Dictionary:
	var out := {}
	for n in idx:
		var key := CitySolaceKit.family_key(cfg, prisms[n], city_seed) if city_seed >= 0 else -1
		if key < 0:
			var sh := CityShapeKit.pick(cfg, prisms[n])
			key = family_of(cfg, prisms[n]) if sh.is_empty() else CityShapeKit.key_of(int(sh["kind"]), int(sh["roof"]), height_class(cfg, float(prisms[n]["h"])))
		# Packed arrays are values: append through the dictionary, never a cast copy.
		if not out.has(key):
			out[key] = PackedInt32Array()
		out[key].append(n)
	return out


## The roof-trim ink palette of `prisms` (distinct inks by RGBA, sorted, at most 16: the
## building shader's `ink_colors`).
static func ink_palette(prisms: Array[Dictionary]) -> Array[Color]:
	var seen := {}
	for pr in prisms:
		seen[(pr["ink"] as Color).to_rgba32()] = pr["ink"]
	var keys: Array = seen.keys()
	keys.sort()
	var out: Array[Color] = []
	for k in keys:
		if out.size() >= 16:
			break
		out.append(seen[k])
	return out


## The ink palette slot of `c` (1-based; the nearest when the palette is full).
static func ink_slot(inks: Array[Color], c: Color) -> int:
	var best := 0
	var best_d := INF
	for k in inks.size():
		var d := Vector3(inks[k].r - c.r, inks[k].g - c.g, inks[k].b - c.b).length_squared()
		if d < best_d:
			best_d = d
			best = k + 1
	return best

## LOOK L5: the territory corps in COLOR.a's order (index + 1; 0 for any other territory), as city_building's terr_colors.
# LOOK L5: the Cell's own blocks are the city's ordinary mix (the designer): no territory tint for rebel_cell.
const TERR_CORPS: Array[StringName] = [&"solace", &"meridian", &"halcyon", &"orbital"]


## The MultiMesh buffer of prisms `idx` (TRANSFORM_3D + colours + custom data):
## transform rows, COLOR = base colour, INSTANCE_CUSTOM = (taper, trim ink slot or 0,
## seed, crest).
static func instance_buffer(cfg: CityConfig, prisms: Array[Dictionary], idx: PackedInt32Array, inks: Array[Color], city_seed: int = -1, art_look: bool = true, facade_index: bool = false) -> PackedFloat32Array:
	var buf := PackedFloat32Array()
	buf.resize(idx.size() * INSTANCE_FLOATS)
	var o := 0
	for n in idx:
		var pr := prisms[n]
		var poly: PackedVector2Array = pr["poly"]
		var sh := {} if city_seed >= 0 and CitySolaceKit.family_key(cfg, pr, city_seed) >= 0 else CityShapeKit.pick(cfg, pr)
		if not sh.is_empty() and int(sh["rot"]) > 0:
			var q := PackedVector2Array()
			for ci in 4:
				q.append(poly[(ci + int(sh["rot"])) % 4])
			poly = q
		var t := instance_transform(poly, pr["y0"], pr["h"])
		var b := t.basis
		var vals := [b.x.x, b.y.x, b.z.x, t.origin.x, b.x.y, b.y.y, b.z.y, t.origin.y, b.x.z, b.y.z, b.z.z, t.origin.z]
		for v: float in vals:
			buf[o] = v
			o += 1
		var col := base_color(cfg, pr)
		var terr_idx := TERR_CORPS.find(StringName(pr.get("terr", &""))) + 1
		var kind := 0
		if city_seed >= 0 and cfg.corp_color_on and art_look:
			kind = int(CityCorpColor.kinds.get(int(pr["key"]), 0))
		var dt: Variant = cfg.district_tints.get(String(pr.get("terr", &"")))
		if kind > 0:
			# Round 27: a dark body (a per-building value in `corp_body_value`) with a slight tint toward the corporation's light colour.
			var cc := CityCorpColor.color_of(cfg, kind)
			var fam := cfg.r6_families[int(hash01(int(pr["key"]), 9233, 2) * float(cfg.r6_families.size())) % cfg.r6_families.size()]
			var vv := lerpf(cfg.r6_value.x, cfg.r6_value.y, hash01(int(pr["key"]), 9231, 1))
			col = (fam * vv).lerp(Color(cc.r, cc.g, cc.b) * 0.55 * vv, cfg.corp_body_tint)
		elif dt != null:
			var dcol: Color = dt
			col = col.lerp(Color(dcol.r, dcol.g, dcol.b), cfg.district_tint_k)
		if kind == 0 and String(pr.get("terr", &"")) == "solace":
			col = col.lerp(cfg.solace_campus_tint, cfg.solace_campus_tint_k) * cfg.solace_body_dark
		var tn: Variant = CityNeonKit.body_tints.get(int(pr["key"]))
		if tn != null and kind == 0:
			var tcol: Color = tn
			col = col.lerp(Color(tcol.r, tcol.g, tcol.b), cfg.neon_body_tint * tcol.a) * (1.0 - cfg.neon_body_dark * tcol.a)
		buf[o] = col.r
		buf[o + 1] = col.g
		buf[o + 2] = col.b
		buf[o + 3] = CityCorpColor.pack(terr_idx, kind)
		o += 4
		var key_i := int(pr["key"])
		var trim := 0.0
		if float(pr["taper"]) > 0.05 and hash01(key_i, 42, 1) < cfg.roof_trim_share:
			trim = float(ink_slot(inks, pr["ink"]))
		buf[o] = float(pr["taper"])
		# A-186: with `facade_index` (prisms = the city model's own, so `n` indexes FacadeRules.specs) the facade spec index
		# rides over the trim ink (FacadeRules.pack_index); other prism lists (infill, labs) keep the trim alone.
		buf[o + 1] = FacadeRules.pack_index(trim, n) if facade_index else trim
		buf[o + 2] = hash01(key_i, 43, 2)
		buf[o + 3] = 0.0
		o += 4
	return buf

## PERF1: a quad's two triangles (corner indices 0..3) and its corner UVs, in the order the SurfaceTool passes used.
const QUAD_TRIS: PackedInt32Array = [0, 1, 2, 0, 2, 3]


## PERF2: the surface arrays of `parts` (Mesh.ARRAY_* sets of one primitive, as add_surface_from_arrays takes them) as one set: every
## array appended in order, the indices offset by the vertices before them. [] when the sets differ in which arrays they hold, an
## index array is missing in some, a custom array or bones are used, or no set has a vertex.
static func concat_arrays(parts: Array) -> Array:
	var live: Array = []
	for a: Array in parts:
		if a.size() > Mesh.ARRAY_VERTEX and a[Mesh.ARRAY_VERTEX] != null and not (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).is_empty():
			live.append(a)
	if live.is_empty():
		return []
	var first: Array = live[0]
	for a: Array in live:
		if a.size() != first.size():
			return []
		for i in a.size():
			if (a[i] == null) != (first[i] == null):
				return []
	for i in [Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM1, Mesh.ARRAY_CUSTOM2, Mesh.ARRAY_CUSTOM3, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS]:
		if i < first.size() and first[i] != null:
			return []
	var out: Array = []
	out.resize(first.size())
	var base := 0
	for a: Array in live:
		var nv := (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		for i in a.size():
			if a[i] == null:
				continue
			if i == Mesh.ARRAY_INDEX:
				var idx: PackedInt32Array = a[i]
				var shifted := idx.duplicate()
				if base != 0:
					for j in shifted.size():
						shifted[j] += base
				out[i] = shifted if out[i] == null else (out[i] as PackedInt32Array) + shifted
			else:
				out[i] = a[i].duplicate() if out[i] == null else out[i] + a[i]
		base += nv
	return out
const QUAD_UVS: PackedVector2Array = [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]


## PERF1: a non-indexed triangle mesh from packed vertices, colours and two UV sets (normals up), as SurfaceTool.commit made it;
## null when there are no vertices.
static func tri_mesh(vs: PackedVector3Array, cs: PackedColorArray, u1: PackedVector2Array, u2: PackedVector2Array) -> ArrayMesh:
	return mesh_of_arrays(tri_arrays(vs, cs, u1, u2))


## PERF3: tri_mesh's surface arrays ([] when there is no vertex): a worker builds them, the main thread makes the mesh.
static func tri_arrays(vs: PackedVector3Array, cs: PackedColorArray, u1: PackedVector2Array, u2: PackedVector2Array) -> Array:
	if vs.is_empty():
		return []
	var nr := PackedVector3Array()
	nr.resize(vs.size())
	nr.fill(Vector3.UP)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_NORMAL] = nr
	arr[Mesh.ARRAY_COLOR] = cs
	arr[Mesh.ARRAY_TEX_UV] = u1
	arr[Mesh.ARRAY_TEX_UV2] = u2
	return arr


## PERF3: a one-surface triangle mesh of `arr` (null for []).
static func mesh_of_arrays(arr: Array) -> ArrayMesh:
	if arr.is_empty():
		return null
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m
