class_name CityApronDress
extends RefCounted
## G1 round 41: dresses the bare lots of the city rect (view-side; the layout is untouched). The bay apron (the band of bare lots within `cfg.apron_dress_reach` lots of a rect edge whose outside is bay land) becomes a waterfront: the lot at the edge is a quay
## promenade (a pale ribbon with lamp points), the next lot a tree line, then alternating low warehouse blocks and linear-park lawn. Bare lots elsewhere (plazas, empty slabs) become lawn with tree clumps. Pure: hashes only.

## The bare lots: inside `rect`, not built, not a street, not a park, not in `zone`, not plan water. Returns lot -> true.
static func bare_lots(rect: Rect2i, built: Dictionary, streets: Dictionary, parks: Dictionary, zone: Dictionary, is_water: Callable) -> Dictionary:
	var out := {}
	for j in range(rect.position.y, rect.end.y):
		for i in range(rect.position.x, rect.end.x):
			var l := Vector2i(i, j)
			if built.has(l) or streets.has(l) or parks.has(l) or zone.has(l) or bool(is_water.call(i, j)):
				continue
			out[l] = true
	return out


## Round 43: the street lots that count as streets for the dressing: a lot with a street neighbour (an isolated stub is a grey diamond of the layout and is dressed like the bare lots
## round it, round 42), and not a lot under a raised deck (`is_deck(lot)`: it draws no street quad, so its ground would stay bare grey).
static func live_streets(street_set: Dictionary, is_deck: Callable) -> Dictionary:
	var out := {}
	for sl: Vector2i in street_set:
		if bool(is_deck.call(sl)):
			continue
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if street_set.has(sl + d):
				out[sl] = true
				break
	return out


## The distance in lots of `l` to the nearest edge of `rect` (0 on the edge lot).
static func edge_dist(rect: Rect2i, l: Vector2i) -> int:
	return mini(mini(l.x - rect.position.x, rect.end.x - 1 - l.x), mini(l.y - rect.position.y, rect.end.y - 1 - l.y))


## The plan: {"quay": Array[PackedVector2Array] (promenade centre lines, lot points), "tree_lots": Array[Vector2i], "lawn_lots": Array[Vector2i] (lawn + clumps), "boxes": Array[Dictionary {"lot", "h", "col"}], "lamps": Array[Vector2]}.
static func plan(cfg: CityConfig, city_seed: int, rect: Rect2i, bare: Dictionary, zone: Dictionary = {}) -> Dictionary:
	var quay: Array[PackedVector2Array] = []
	var tree_lots: Array[Vector2i] = []
	var lawn: Array[Vector2i] = []
	var boxes: Array[Dictionary] = []
	var lamps: Array[Vector2] = []
	var keys: Array = bare.keys()
	keys.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x))
	for l: Vector2i in keys:
		var d := edge_dist(rect, l)
		if d > cfg.apron_dress_reach:
			lawn.append(l)
			continue
		var h := CityMeshKit.hash01(l.x, l.y, 9801 + city_seed % 83)
		if d == 0:
			# The quay: a promenade ribbon along the edge lot's centre; a lamp every other lot.
			var c := Vector2(l) + Vector2(0.5, 0.5)
			var along := Vector2(0, 1) if (l.x == rect.position.x or l.x == rect.end.x - 1) else Vector2(1, 0)
			quay.append(PackedVector2Array([c - along * 0.5, c + along * 0.5]))
			if (l.x + l.y) % 2 == 0:
				lamps.append(c)
		elif d == 1:
			tree_lots.append(l)
		elif h < cfg.apron_warehouse_share and not zone.has(l):
			boxes.append({"lot": l, "h": lerpf(3.0, 6.5, CityMeshKit.hash01(l.x, l.y, 9802)), "col": h})
		else:
			lawn.append(l)
	return {"quay": quay, "tree_lots": tree_lots, "lawn_lots": lawn, "boxes": boxes, "lamps": lamps}


## The ground mesh (quay ribbons, warehouse boxes: vertex alpha 0.9 = the park class tag, ground material) and the glow mesh (lamp points, lane material).
static func meshes(cfg: CityConfig, dress: Dictionary, terrain: CityA2Terrain) -> Dictionary:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sg := SurfaceTool.new()
	sg.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any := false
	var anyg := false
	var qc := Color(cfg.apron_quay_color.r, cfg.apron_quay_color.g, cfg.apron_quay_color.b, 0.9)
	for pl: PackedVector2Array in dress["quay"]:
		any = true
		CityParkDress._ribbon(st, cfg, pl, 0.42, terrain, 0.06, qc)
	for bx: Dictionary in dress["boxes"]:
		any = true
		var l: Vector2i = bx["lot"]
		var h: float = bx["h"]
		var fam: Color = cfg.apron_warehouse_colors[int(float(bx["col"]) * 977.0) % cfg.apron_warehouse_colors.size()]
		var lo := Vector2(l) + Vector2(0.12, 0.12)
		var hi := Vector2(l) + Vector2(0.88, 0.88)
		var corners: Array[Vector2] = [lo, Vector2(hi.x, lo.y), hi, Vector2(lo.x, hi.y)]
		var base: Array[Vector3] = []
		var top: Array[Vector3] = []
		for v in corners:
			var g := terrain.height_at(v.x, v.y)
			base.append(CityIsoCamera.lot_to_world(cfg, v, g))
			top.append(CityIsoCamera.lot_to_world(cfg, v, g + h))
		var c9 := Color(fam.r, fam.g, fam.b, 0.9)
		var tc := Color(fam.r * 1.4, fam.g * 1.4, fam.b * 1.4, 0.9)
		for i in [0, 1, 2, 0, 2, 3]:
			st.set_color(tc)
			st.set_normal(Vector3.UP)
			st.add_vertex(top[i])
		for k in 4:
			var k2 := (k + 1) % 4
			for i in [0, 1, 2, 0, 2, 3]:
				var pts: Array[Vector3] = [base[k], base[k2], top[k2], top[k]]
				st.set_color(c9)
				st.set_normal(Vector3.UP)
				st.add_vertex(pts[i])
	for lp: Vector2 in dress["lamps"]:
		anyg = true
		var g := terrain.height_at(lp.x, lp.y)
		var col := cfg.apron_lamp_color
		var hs := 0.07
		for i in [0, 1, 2, 0, 2, 3]:
			var q: Array[Vector2] = [lp + Vector2(-hs, -hs), lp + Vector2(hs, -hs), lp + Vector2(hs, hs), lp + Vector2(-hs, hs)]
			sg.set_color(col)
			sg.set_normal(Vector3.UP)
			sg.add_vertex(CityIsoCamera.lot_to_world(cfg, q[i], g + 0.9))
	var out := {"ground": null, "glow": null}
	if any:
		out["ground"] = st.commit()
	if anyg:
		out["glow"] = sg.commit()
	return out
