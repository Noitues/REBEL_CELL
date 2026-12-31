class_name CityNeonKit
extends RefCounted
## G1 round 10 (night-light guide and the cyberpunk colour refs): the city's own light on the buildings, as emissive quads. Pure and seeded (hashes of the layout, no RNG).
## 1. Hotspots: 1-2 per territory, at busy intersections ringed by buildings. Inside a hotspot the tall buildings carry giant screens and billboards on their street-facing walls (saturated cyan, magenta, green, orange, cream)
## and some roofs carry a flat screen; a wet colour streak of each screen lies on the street in front of it.
## 2. Storefront glow: a low gradient strip at the foot of buildings along busy streets (amber; a cool white second voice; tinted by the hotspot's neon inside one).
## 3. Crowns: tall towers get a thin cyan or white LED band round the top.
## Only the walls the raid camera sees (outward normal toward +x or +z) are drawn. Quads are (4 world points, 4 vertex colours = emission, a phase for the screen shader's scroll).

## A blade sign is 2 x BLADE_HALF BU wide: walls narrower than BLADE_MIN_WALL (quarter-lot buildings) carry none, wider ones keep it on the wall.
const BLADE_HALF := 1.4
const BLADE_MIN_WALL := 4.4
const SALT := 9300
## PG4q: the least height (BU) of the part a screen hangs on (a podium under a tall tower may carry one; a low part may not).
const SCREEN_MIN_PART_H := 10.0
## The neon palette: cyan, magenta, green, orange, cream (linear-ish display values; the neon shader writes them as emission).
const PALETTE: Array[Color] = [Color(0.10, 0.90, 1.0), Color(1.0, 0.14, 0.62), Color(0.25, 1.0, 0.40), Color(1.0, 0.52, 0.08), Color(1.0, 0.88, 0.62), Color(0.18, 0.42, 1.0)]
const PALETTE_W: Array[float] = [0.30, 0.30, 0.14, 0.16, 0.10]
const WARM := Color(1.0, 0.60, 0.22)
const COOL := Color(0.55, 0.88, 1.0)
## How far a wall's normal may point away from +x / +z and still count as seen.
const FACING := 0.5
## PG5c: how far outside a wall (BU) the plan looks for a neighbouring building: the audit probes 0.3 past the quad, which stands 0.16 off the wall (0.08 + its lift).
const WALL_PROBE_BU := 0.46
## The body tint of every building inside a hotspot (prism key -> Color, alpha = strength), refreshed by `plan`; CityMeshKit.instance_buffer lerps the base colour toward it.
static var body_tints: Dictionary = {}
## PG4q: the hotspots of the last `plan` (the census reads them).
static var last_hotspots: Array[Dictionary] = []
## The background signage colours (palette indices, cyan / magenta heavy: the neon pair, with acid green, orange and electric blue accents).
## The region size (lots) the hotspots are chosen in: each region of a territory gets up to `per_terr`.
const REGION := 30
const BG_COLOURS: Array[int] = [0, 1, 0, 1, 2, 3, 5, 1, 0]


## The hotspot lots: {"lot": Vector2i, "terr": String, "colours": Array[int] (palette indices, the hotspot's main pair first)}. Per territory the best `per_terr` busy intersections
## (traffic at least `min_traffic` of the busiest, at least `min_built` buildings round it), at least `sep_lots` apart. Sorted by (terr, rank).
static func hotspots(prisms: Array[Dictionary], streets: Array, per_terr: int, min_traffic: float, min_built: int, sep_lots: float, city_seed: int) -> Array[Dictionary]:
	var terr_at := {}
	var built := {}
	for pr in prisms:
		var cell: Rect2i = pr["cell"]
		for yy in range(cell.position.y, cell.end.y):
			for xx in range(cell.position.x, cell.end.x):
				terr_at[Vector2i(xx, yy)] = String(pr["terr"])
				built[Vector2i(xx, yy)] = true
	var max_tr := 0.001
	for s: Dictionary in streets:
		max_tr = maxf(max_tr, float(s["traffic"]))
	var tr_at := {}
	for s: Dictionary in streets:
		tr_at[s["lot"]] = float(s["traffic"])
	var cands := {}
	for s: Dictionary in streets:
		if not (bool(s["along_i"]) and bool(s["along_j"])):
			continue
		var l: Vector2i = s["lot"]
		# An intersection lot carries no traffic of its own: it is as busy as the busiest street that meets it.
		var tr := 0.0
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			tr = maxf(tr, float(tr_at.get(l + d, 0.0)))
		if tr < 0.1 * max_tr:
			continue
		var n := 0
		var t := ""
		for dj in range(-2, 3):
			for di in range(-2, 3):
				var q := l + Vector2i(di, dj)
				if built.has(q):
					n += 1
					if t == "":
						t = terr_at[q]
		if n < min_built or t == "solace":
			continue
		var rk := t + "|" + str(floori(float(l.x) / float(REGION))) + "," + str(floori(float(l.y) / float(REGION)))
		if not cands.has(rk):
			cands[rk] = []
		cands[rk].append({"lot": l, "tr": tr, "score": float(n) + 6.0 * CityMeshKit.hash01(l.x, l.y, SALT + city_seed % 97)})
	return _choose(cands, per_terr, min_traffic, sep_lots)


## PG4q: the chosen hotspots of the candidate crossings `cands` (region key -> [{"lot", "tr", "score"}]): per region the busiest, then per
## territory the best `per_terr` at least `sep_lots` apart.
static func _choose(cands: Dictionary, per_terr: int, min_traffic: float, sep_lots: float) -> Array[Dictionary]:
	# Per region the busiest crossings only (traffic relative to the region's own busiest), so quiet districts get hotspots too.
	for rk2: String in cands.keys():
		var rmax := 0.001
		for cd: Dictionary in cands[rk2]:
			rmax = maxf(rmax, float(cd["tr"]))
		var keep: Array = []
		for cd: Dictionary in cands[rk2]:
			if float(cd["tr"]) >= min_traffic * rmax:
				keep.append(cd)
		cands[rk2] = keep
	var terrs: Array = cands.keys()
	IdSort.sort_ids(terrs)
	var out: Array[Dictionary] = []
	for t: String in terrs:
		var list: Array = cands[t]
		list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			if not is_equal_approx(a["score"], b["score"]):
				return a["score"] > b["score"]
			var la: Vector2i = a["lot"]
			var lb: Vector2i = b["lot"]
			return la.y < lb.y or (la.y == lb.y and la.x < lb.x))
		var chosen: Array[Vector2i] = []
		for c in list:
			if chosen.size() >= per_terr:
				break
			var ok := true
			for q in chosen:
				if Vector2(q).distance_to(Vector2(c["lot"])) < sep_lots:
					ok = false
			if ok:
				chosen.append(c["lot"])
		for l in chosen:
			# The hotspot's voice: two main neon colours (cyan, magenta, green or orange, never the same twice) and two accents.
			var m1 := int(CityMeshKit.hash01(l.x, l.y, SALT + 1) * 4.0) % 4
			var m2 := (m1 + 1 + int(CityMeshKit.hash01(l.x, l.y, SALT + 2) * 3.0) % 3) % 4
			out.append({"lot": l, "terr": t.split("|")[0], "colours": [m1, m2, (m2 + 1) % 5, 4]})
	return out


## PG4q: hotspots from the street graph's crossings (S2 nodes of degree 3 or more: `crossings` = [{"lot": Vector2i, "class": street class index}], the busiest class of the node) instead of nine built lots round a crossing of the old lot raster (the road area of the graph is wider than a lot). A crossing needs `min_built` buildings (prisms) in the (2 radius + 1) lot square round it; its traffic is the class's (`class_tr`).
static func hotspots_graph(prisms: Array[Dictionary], crossings: Array, per_terr: int, min_traffic: float, min_built: int, sep_lots: float, city_seed: int, class_tr: PackedFloat32Array, radius: int) -> Array[Dictionary]:
	var terr_at := {}
	var built := {}
	for pr in prisms:
		var cell: Rect2i = pr["cell"]
		for yy in range(cell.position.y, cell.end.y):
			for xx in range(cell.position.x, cell.end.x):
				terr_at[Vector2i(xx, yy)] = String(pr["terr"])
				built[Vector2i(xx, yy)] = int(built.get(Vector2i(xx, yy), 0)) + 1
	var max_tr := 0.001
	for c: Dictionary in crossings:
		max_tr = maxf(max_tr, _class_tr_of(class_tr, int(c["class"])))
	var cands := {}
	for c: Dictionary in crossings:
		var l: Vector2i = c["lot"]
		var tr := _class_tr_of(class_tr, int(c["class"]))
		if tr < 0.1 * max_tr:
			continue
		var n := 0
		var t := ""
		for dj in range(-radius, radius + 1):
			for di in range(-radius, radius + 1):
				var q := l + Vector2i(di, dj)
				if built.has(q):
					n += int(built[q])
					if t == "":
						t = terr_at[q]
		if n < min_built or t == "" or t == "solace":
			continue
		var rk := t + "|" + str(floori(float(l.x) / float(REGION))) + "," + str(floori(float(l.y) / float(REGION)))
		if not cands.has(rk):
			cands[rk] = []
		cands[rk].append({"lot": l, "tr": tr, "score": float(n) + 6.0 * CityMeshKit.hash01(l.x, l.y, SALT + city_seed % 97)})
	return _choose(cands, per_terr, min_traffic, sep_lots)


## The traffic of street class `cls` (`class_tr`), -1 for none (CityParcels.NONE or out of range).
static func _class_tr_of(class_tr: PackedFloat32Array, cls: int) -> float:
	return class_tr[cls] if cls >= 0 and cls < class_tr.size() else -1.0


## One full neon avenue strip: the longest straight avenue line (traffic at least 0.8 of the busiest) whose lots lie farthest north (lowest j) among lines of at least `min_lots` lots; a hotspot-like entry every `every` lots along it ("strip": true).
static func avenue_strip(streets: Array, every: int, min_lots: int, city_seed: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var max_tr := 0.001
	for s: Dictionary in streets:
		max_tr = maxf(max_tr, float(s["traffic"]))
	var lines := {}
	for s: Dictionary in streets:
		var ai: bool = s["along_i"]
		var aj: bool = s["along_j"]
		if ai == aj or float(s["traffic"]) < 0.8 * max_tr:
			continue
		var l: Vector2i = s["lot"]
		var lk := (1 if ai else 0) * 100000 + (l.x if ai else l.y)
		if not lines.has(lk):
			lines[lk] = []
		lines[lk].append(l)
	var keys: Array = lines.keys()
	keys.sort_custom(func(a: int, b: int) -> bool: return a < b)
	var best_k := -1
	var best_j := INF
	for k: int in keys:
		var ls: Array = lines[k]
		if ls.size() < min_lots:
			continue
		var mj := 0.0
		for l: Vector2i in ls:
			mj += float(l.y)
		mj /= float(ls.size())
		if mj < best_j:
			best_j = mj
			best_k = k
	if best_k < 0:
		return out
	var lots: Array = lines[best_k]
	lots.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x))
	var m1 := int(CityMeshKit.hash01(best_k, SALT + 70, 0) * 4.0) % 4
	var m2 := (m1 + 1 + int(CityMeshKit.hash01(best_k, SALT + 71, 0) * 3.0) % 3) % 4
	var i := 0
	while i < lots.size():
		out.append({"lot": lots[i], "terr": "", "colours": [m1, m2, (m2 + 1) % 5, 4], "strip": true})
		i += maxi(every, 1)
	return out


## PG4q: S5 building id -> the whole building's top above its ground (BU), the highest of its parts (the layout rules may move a part's height after S5).
static func building_tops(prisms: Array[Dictionary]) -> Dictionary:
	var out := {}
	for pr: Dictionary in prisms:
		var bid := int(pr.get("bid", -1))
		if bid < 0:
			continue
		var top := float(pr["y0"]) - float(pr.get("ground", 0.0)) + float(pr["h"])
		if top > float(out.get(bid, 0.0)):
			out[bid] = top
	return out


## The hotspot (within `radius` lots) closest to lot point `l`, or -1.
static func hotspot_at(spots: Array[Dictionary], l: Vector2, radius: float) -> int:
	var best := -1
	var bd := radius
	for i in spots.size():
		var d := l.distance_to(Vector2(spots[i]["lot"]) + Vector2(0.5, 0.5))
		if d < bd:
			bd = d
			best = i
	return best


static func _pick(h: float, spot: Dictionary, u: float) -> Color:
	var cols: Array = spot["colours"]
	if u < 0.34:
		return PALETTE[cols[0]]
	if u < 0.68:
		return PALETTE[cols[1]]
	if u < 0.84:
		return PALETTE[cols[2]]
	return PALETTE[cols[3]]


## The quads of the whole city. `cfg` supplies lot_bu and the tuning (`neon_*`); `ground(lot) -> float` is the terrain height.
static func plan(cfg: CityConfig, prisms: Array[Dictionary], streets: Array, ground: Callable, city_seed: int, plazas: Array = [], crossings: Array = [],
		fields: CityBuildingFields = null) -> Array[Dictionary]:
	var quads: Array[Dictionary] = []
	var spots: Array[Dictionary]
	if not crossings.is_empty():
		spots = hotspots_graph(prisms, crossings, cfg.neon_hotspots_per_terr, cfg.neon_hotspot_min_traffic, cfg.neon_hotspot_min_built, cfg.neon_hotspot_sep_lots, city_seed,
			cfg.neon_class_tr, cfg.neon_hotspot_graph_radius)
	else:
		spots = hotspots(prisms, streets, cfg.neon_hotspots_per_terr, cfg.neon_hotspot_min_traffic, cfg.neon_hotspot_min_built, cfg.neon_hotspot_sep_lots, city_seed)
	if cfg.neon_hotspots_per_terr > 0:
		spots.append_array(avenue_strip(streets, cfg.neon_strip_every_lots, cfg.neon_strip_min_lots, city_seed))
	last_hotspots = spots
	var tops := building_tops(prisms) if fields != null else {}
	var street_at := {}
	var max_tr := 0.001
	for s: Dictionary in streets:
		street_at[s["lot"]] = float(s["traffic"])
		max_tr = maxf(max_tr, float(s["traffic"]))
	for pz in plazas:
		if not street_at.has(pz):
			street_at[pz] = 0.5 * max_tr
	# Hotspot crossings: the intersection lots near a hotspot glow bright white or amber (dithered coverage, so the colour stays saturated and the edge fades).
	for s: Dictionary in streets:
		if not (bool(s["along_i"]) and bool(s["along_j"])):
			continue
		var l: Vector2i = s["lot"]
		var sp := hotspot_at(spots, Vector2(l) + Vector2(0.5, 0.5), cfg.neon_cross_radius_lots)
		if sp < 0:
			continue
		var col := Color(1.0, 0.96, 0.88) if CityMeshKit.hash01(l.x, l.y, SALT + 21) < 0.5 else Color(1.0, 0.72, 0.30)
		var gy := float(ground.call(Vector2(l) + Vector2(0.5, 0.5))) + 0.09
		var hc0: Color = PALETTE[(spots[sp]["colours"] as Array)[0]]
		var cross_col := col.lerp(hc0, 0.8)
		quads.append_array(_ground_fan(cfg, Vector2(l) + Vector2(0.5, 0.5), 1.5, gy, Color(cross_col.r, cross_col.g, cross_col.b, cfg.neon_cross_alpha)))
	# Lots a building stands on: a sign never faces one (an HQ compound on a plaza, a neighbour across a one-lot gap).
	var occupied := {}
	for pr0: Dictionary in prisms:
		var c0: Rect2i = pr0["cell"]
		for yy in range(c0.position.y, c0.end.y):
			for xx in range(c0.position.x, c0.end.x):
				occupied[Vector2i(xx, yy)] = true
	var lot_prisms := _prisms_by_lot(prisms)
	for n in prisms.size():
		var pr: Dictionary = prisms[n]
		var poly: PackedVector2Array = pr["poly"]
		if poly.size() != 4:
			continue
		var key := int(pr["key"])
		if key >= 7919 and key < 7919 + 64:
			continue
		var h := float(pr["h"])
		var y0 := float(pr["y0"])
		var taper := float(pr["taper"])
		# PG4q (RECIPE 9.1): an S5 building is gated on its whole height and takes crowns, roof logos and holos on its top part only.
		var bid := int(pr.get("bid", -1))
		var s5 := fields != null and bid >= 0
		var h_gate := float(tops[bid]) if s5 else h
		var top_part := int(pr.get("part", 0)) == int(pr.get("parts_n", 1)) - 1  # BASE4: any multi-part building (an infill one too), not only an S5 one
		# A crown is the building's, not a wall's: an S5 tower with any street face (front or the open side of a corner) wears it on its seen walls.
		var on_street := false
		if s5:
			for fe in 4:
				if int(fields.face_class[bid * CityBuildingFields.FACES + fe]) != CityParcels.NONE:
					on_street = true
		var shape := CityShapeKit.pick(cfg, pr)
		var kind := -1 if shape.is_empty() else int(shape["kind"])
		var roof := 0 if shape.is_empty() else int(shape["roof"])
		var wall_ok := kind in [-1, CityShapeKit.Kind.PLAIN, CityShapeKit.Kind.SLANT, CityShapeKit.Kind.CHAMFER, CityShapeKit.Kind.ROUND, CityShapeKit.Kind.SETBACK]
		var cell: Rect2i = pr["cell"]
		var cl := Vector2(cell.position) + Vector2(cell.size) * 0.5
		var spot := hotspot_at(spots, cl, cfg.neon_hotspot_radius_lots)
		var c := (poly[0] + poly[1] + poly[2] + poly[3]) * 0.25
		var g0 := float(ground.call(cl))
		var rpoly := _rotated(poly, shape)
		# Background signage outside the hotspots (a sparse layer everywhere): blade signs on avenue-facing walls, glowing roof logos, floating holo ads over the tallest towers.
		if spot < 0 and h_gate >= cfg.neon_bg_min_h and top_part and kind in [-1, CityShapeKit.Kind.PLAIN, CityShapeKit.Kind.CHAMFER, CityShapeKit.Kind.ROUND, CityShapeKit.Kind.SLANT]:
			var bgc: Color = PALETTE[BG_COLOURS[int(CityMeshKit.hash01(key, SALT + 50, 0) * 9.0) % 9]]
			if CityMeshKit.hash01(key, SALT + 51, 0) < cfg.neon_roof_logo_share:
				var rl := minf(absf(poly[1].x - poly[0].x) + absf(poly[1].y - poly[0].y), absf(poly[3].x - poly[0].x) + absf(poly[3].y - poly[0].y)) * 0.9 * taper
				var rb := bgc * cfg.neon_screen_gain
				rb.a = 1.0
				var ry := y0 + h + 0.15
				quads.append({"pts": [Vector3(c.x - rl * 0.5, ry, c.y - rl * 0.5), Vector3(c.x + rl * 0.5, ry, c.y - rl * 0.5), Vector3(c.x + rl * 0.5, ry, c.y + rl * 0.5), Vector3(c.x - rl * 0.5, ry, c.y + rl * 0.5)],
					"cols": [rb, rb, rb, rb], "phase": CityMeshKit.hash01(key, SALT + 52, 0), "mode": 1, "cat": "roof_logo", "own": n, "sid": CityZoomFlicker.sign_id(key, 9, 0)})
			if h_gate >= cfg.neon_holo_min_h and String(pr["terr"]) != "solace" and CityMeshKit.hash01(key, SALT + 53, 0) < cfg.neon_holo_share:
				quads.append_array(_holo_quads(cfg, pr, n))
		# Solace campus buildings (the non-HQ Solace blocks): a green roof garden and a lit teal roof edge, so the pavilions read as a campus.
		if String(pr["terr"]) == "solace" and not pr.get("hq", false) and poly.size() == 4:
			var gy := y0 + h + 0.18
			var gs := minf(absf(poly[1].x - poly[0].x) + absf(poly[1].y - poly[0].y), absf(poly[3].x - poly[0].x) + absf(poly[3].y - poly[0].y)) * 0.5 * taper * 0.8
			var base_c := Color(0.03, 0.10, 0.05)
			base_c.a = 1.0
			quads.append({"pts": [Vector3(c.x - gs, gy, c.y - gs), Vector3(c.x + gs, gy, c.y - gs), Vector3(c.x + gs, gy, c.y + gs), Vector3(c.x - gs, gy, c.y + gs)], "cols": [base_c, base_c, base_c, base_c], "phase": 0.0, "mode": 0, "cat": "roof_garden", "own": n})
			# Tree tufts in varied dark greens (small lit-top domes) and a faint lit path across.
			for t in 5:
				var tx := c.x + (CityMeshKit.hash01(key, SALT + 90 + t, 0) - 0.5) * gs * 1.4
				var tz := c.y + (CityMeshKit.hash01(key, SALT + 100 + t, 0) - 0.5) * gs * 1.4
				var tg := lerpf(0.12, 0.3, CityMeshKit.hash01(key, SALT + 110 + t, 0))
				var tc := Color(tg * 0.35, tg, tg * 0.4)
				tc.a = 1.0
				var tr2 := gs * 0.2
				quads.append({"pts": [Vector3(tx - tr2, gy + 0.3, tz - tr2), Vector3(tx + tr2, gy + 0.3, tz - tr2), Vector3(tx + tr2, gy + 0.3, tz + tr2), Vector3(tx - tr2, gy + 0.3, tz + tr2)], "cols": [tc, tc, tc, tc], "phase": 0.0, "mode": 0, "cat": "roof_garden", "own": n})
			var pc := Color(0.5, 0.75, 0.55) * 0.35
			pc.a = 1.0
			quads.append({"pts": [Vector3(c.x - gs, gy + 0.05, c.y - 0.12), Vector3(c.x + gs, gy + 0.05, c.y - 0.12), Vector3(c.x + gs, gy + 0.05, c.y + 0.12), Vector3(c.x - gs, gy + 0.05, c.y + 0.12)], "cols": [pc, pc, pc, pc], "phase": 0.0, "mode": 0, "cat": "roof_garden", "own": n})
		# Rooftop decoration: lit edges of stepped roofs, rooftop gardens (green), spire tips.
		quads.append_array(_roof_lights(cfg, rpoly, shape, key, y0, h, taper, spot >= 0))
		for e in 4:
			var a := poly[e]
			var b := poly[(e + 1) % 4]
			var nrm := (b - a).orthogonal().normalized()
			if nrm.dot((a + b) * 0.5 - c) < 0.0:
				nrm = -nrm
			if nrm.x < FACING and nrm.y < FACING:
				continue
			var mid := (a + b) * 0.5
			var lw := a.distance_to(b)
			# PG5c: at plate density a neighbour can stand right against a wall; a screen, blade or crown there would sit inside it (the audit's
			# inside_other_building). The wall's quads are skipped where the point just outside it (at any taper) lies in another building that
			# reaches the quad's height (screens and blades: a quarter up the wall; the crown: its own top).
			var mt0 := c + (mid - c) * taper
			# COV4: the audit tests the quad's own centre pushed 0.3 out: a screen stands out by the facet bulge, a blade sits up to a quarter of
			# the wall off the middle. So the probes reach the bulge too and run along the wall to the blade's extremes (seed 1 blade + screen).
			var probe_d := WALL_PROBE_BU + CityMeshKit.wall_bulge(cfg, maxf((poly[1] - poly[0]).length(), (poly[3] - poly[0]).length()))
			var along := (b - a).normalized() * lw
			var wall_mid_blocked := false
			for t: float in [0.0, -0.25, 0.25]:
				for pt: Vector2 in [mid, mt0, (mid + mt0) * 0.5]:
					if _inside_other(cfg, prisms, lot_prisms, pt + along * t + nrm * probe_d, n, y0 + h * 0.25):
						wall_mid_blocked = true
			var wall_top_blocked := _inside_other(cfg, prisms, lot_prisms, mt0 + nrm * WALL_PROBE_BU, n, y0 + h - cfg.neon_crown_h_bu)
			var out_lot := _lot_of(cfg, mid + nrm * cfg.lot_bu * 0.55)
			var across := Vector2i(floori(out_lot.x), floori(out_lot.y))
			var tr: float = float(street_at[across]) / max_tr if street_at.has(across) else -1.0
			if s5:
				# PG4q: the street exposure of an S5 wall is its parcel's: the front face takes the front class, the open side of a corner parcel the
				# class of the block side it looks onto (CityBuildingFields.face_class); no lot is sampled outside the wall.
				tr = _class_tr_of(cfg.neon_class_tr, int(fields.face_class[bid * CityBuildingFields.FACES + e]))
			var u := CityMeshKit.hash01(key, SALT + 5, e)
			var g := float(ground.call(Vector2(across) + Vector2(0.5, 0.5)))
			# Storefront glow at the foot of a wall on a busy street (a dithered gradient up the wall: colour stays, coverage fades).
			if tr >= 0.0 and wall_ok and kind != CityShapeKit.Kind.SETBACK and u < cfg.neon_store_share * (0.4 + tr):
				var col := WARM
				var cu := CityMeshKit.hash01(key, SALT + 6, e)
				if cu < 0.22:
					col = COOL
				if spot >= 0:
					col = col.lerp(_pick(h, spots[spot], cu), 0.6)
				var sh := minf(cfg.neon_store_h_bu * (1.6 if spot >= 0 else 1.0), h * 0.22)
				var k := cfg.neon_store_gain * (0.55 + 0.45 * tr) * (1.0 + (0.6 if spot >= 0 else 0.0))
				var q := _wall_quad(a, b, nrm, y0 + 0.2, y0 + 0.2 + sh, Color(col.r, col.g, col.b, clampf(k, 0.0, 1.0)), Color(col.r, col.g, col.b, 0.0), 0.0, u, 2)
				q["kind"] = "store"
				q["own"] = n
				quads.append(q)
			# Hotspot screens: emissive content in the shader (frame, scanlines, animated blocks), a halo on the wall, spill and a long streak on the street.
			var faced := occupied.has(across) and not cell.has_point(across) and not s5
			if spot >= 0 and tr >= 0.0 and wall_ok and not faced and not wall_mid_blocked and h_gate >= cfg.neon_screen_min_h and h >= minf(cfg.neon_screen_min_h, SCREEN_MIN_PART_H) and u2(key, e) < cfg.neon_screen_share:
				var f := lerpf(0.34, 0.70, CityMeshKit.hash01(key, SALT + 8, e))
				var sh2 := minf(clampf(h * lerpf(0.26, 0.50, CityMeshKit.hash01(key, SALT + 9, e)), 7.0, 28.0), h * 0.55)
				var sw := lw * lerpf(0.9, 1.0, CityMeshKit.hash01(key, SALT + 10, e))
				if CityMeshKit.hash01(key, SALT + 18, e) < cfg.neon_strip_share:
					sw = lw * 0.16
					var strip_max := minf(36.0, h * 0.6)
					sh2 = clampf(h * lerpf(0.35, 0.55, CityMeshKit.hash01(key, SALT + 19, e)), minf(8.0, strip_max), strip_max)
				var yc := clampf(y0 + h * f, y0 + sh2 * 0.5 + 0.8, y0 + h - sh2 * 0.5 - 0.8)
				if kind == CityShapeKit.Kind.SETBACK:
					yc = y0 + minf(yc - y0, h * 0.5)
				var shrink := lerpf(1.0, taper, clampf((yc - y0) / maxf(h, 1.0), 0.0, 1.0))
				var col2 := CityCorpColor.sign_color(cfg, key, CityMeshKit.hash01(key, SALT + 61, e), _pick(h, spots[spot], CityMeshKit.hash01(key, SALT + 11, e)))
				var m2 := c + (mid - c) * shrink
				var dir := (b - a).normalized()
				# A213C: the tower's wall leans in with height; the screen is a vertical plane, so it stands at the wall's outermost point under it (its
				# foot), never inside the wall (the wall then hid the screen's lower part in a ragged dark shape that read as a figure).
				# The facet mesh also pushes interior wall points out along the normal (up to wall_bulge); the screen's lift clears them.
				var bulge := CityMeshKit.wall_bulge(cfg, maxf((poly[1] - poly[0]).length(), (poly[3] - poly[0]).length()))
				var mw := wall_at(c, mid, taper, y0, h, yc - sh2 * 0.5) + nrm * bulge
				var pa := mw - dir * sw * 0.5
				var pb := mw + dir * sw * 0.5
				var ph := CityMeshKit.hash01(key, SALT + 12, e)
				var bright := col2 * cfg.neon_screen_gain
				bright.a = 1.0
				# The halo on the wall round the screen: one smooth radial falloff (sign spill tinting the facade).
				quads.append_array(_wall_fan(Vector3(m2.x, yc, m2.y) + Vector3(nrm.x, 0.0, nrm.y) * (0.06 + bulge), Vector3(dir.x, 0.0, dir.y) * minf(sw * 1.1, lw * 0.5 - 0.2), Vector3(0, minf(sh2 * 1.1, maxf(minf(yc - y0, y0 + h - yc) - 0.2, 0.5)), 0),
					Color(col2.r, col2.g, col2.b, 0.6 * cfg.neon_spill_alpha)))
				quads.append(_tag(_wall_quad(pa, pb, nrm, yc - sh2 * 0.5, yc + sh2 * 0.5, bright, bright, 0.08, ph, 1), "screen", n, nrm))
				if tr >= 0.0:
					var gy := g + 0.07
					var nrm3 := Vector3(nrm.x, 0.0, nrm.y)
					var side3 := Vector3(-nrm.y, 0.0, nrm.x)
					var base := Vector3(m2.x, gy, m2.y) + nrm3 * (cfg.lot_bu * 0.3)
					# Spill: a smooth pool of the screen's colour on the street in front.
					var ls := cfg.neon_spill_len_bu
					var s1 := Color(col2.r, col2.g, col2.b, 0.0)
					var pc := base + nrm3 * ls * 0.4
					var ring: Array[Vector3] = []
					for kk in 12:
						var an := TAU * float(kk) / 12.0
						ring.append(pc + side3 * cos(an) * (sw * 0.8 + 3.0) + nrm3 * sin(an) * ls * 0.6)
					quads.append_array(_fan(pc, ring, Color(col2.r, col2.g, col2.b, 0.7 * cfg.neon_spill_alpha)))
					# Streak: the long vertical wet reflection (a narrow strip running away along the street).
					var lenb := cfg.neon_streak_bu
					var wk := maxf(sw * 0.16, 0.5)
					var k0 := Color(col2.r, col2.g, col2.b, cfg.neon_streak_alpha)
					quads.append({"pts": [base - side3 * wk, base + side3 * wk, base + nrm3 * lenb + side3 * wk * 0.5, base + nrm3 * lenb - side3 * wk * 0.5], "cols": [k0, k0, s1, s1], "phase": 0.0, "mode": 2})
			# Blade signs along the avenues, outside the hotspots.
			if spot < 0 and tr >= 0.4 and wall_ok and not faced and not wall_mid_blocked and lw >= BLADE_MIN_WALL and h_gate >= cfg.neon_bg_min_h and CityMeshKit.hash01(key, SALT + 56, e) < cfg.neon_blade_share:
				var bcol: Color = CityCorpColor.sign_color(cfg, key, CityMeshKit.hash01(key, SALT + 62, e), PALETTE[BG_COLOURS[int(CityMeshKit.hash01(key, SALT + 57, e) * 9.0) % 9]]) * cfg.neon_screen_gain
				bcol.a = 1.0
				var bdir := (b - a).normalized()
				var bshr := lerpf(1.0, taper, 0.4)
				var boff := clampf(lw * (CityMeshKit.hash01(key, SALT + 58, e) - 0.5) * 0.5, -(lw * 0.5 - BLADE_HALF), lw * 0.5 - BLADE_HALF)  # the blade stays on the wall
				var bm := c + (mid - c) * bshr + bdir * boff
				var bh_max := minf(34.0, h * 0.6)
				var bh := clampf(h * lerpf(0.3, 0.55, CityMeshKit.hash01(key, SALT + 59, e)), minf(8.0, bh_max), bh_max)
				var bq := _tag(_wall_quad(bm - bdir * 1.4, bm + bdir * 1.4, nrm, y0 + h * 0.2, y0 + h * 0.2 + bh, bcol, bcol, 0.1, CityMeshKit.hash01(key, SALT + 60, e), 1), "blade", n, nrm)
				bq["sid"] = CityZoomFlicker.sign_id(key, e, 8)  # round 7: the blade signs flicker, slowly (CityZoomFlicker)
				quads.append(bq)
			# A cyan or white LED crown on the tallest towers.
			if (tr >= 0.0 or on_street) and top_part and h_gate >= cfg.neon_crown_min_h and wall_ok and not wall_top_blocked and not (s5 and int(pr["part"]) == 0 and fields.party_h[bid * CityBuildingFields.FACES + e] > 0.0) and kind != CityShapeKit.Kind.SETBACK and CityMeshKit.hash01(key, SALT + 16, 0) < cfg.neon_crown_share:
				var col4 := CityCorpColor.sign_color(cfg, key, 1.0, Color(0.45, 0.95, 1.0) if CityMeshKit.hash01(key, SALT + 17, 0) < 0.6 else Color(1.0, 0.97, 0.9))
				var top := y0 + h
				var mt := c + (mid - c) * taper
				var dir2 := (b - a).normalized()
				var half := lw * 0.5 * taper
				var cc4 := col4 * cfg.neon_crown_gain
				cc4.a = 1.0
				quads.append(_tag(_wall_quad(mt - dir2 * half, mt + dir2 * half, nrm, top - cfg.neon_crown_h_bu, top - 0.1, cc4, cc4, 0.08, 0.0, 0), "crown", n, nrm))
	# Holo minimum: a plan with fewer than `neon_holo_min_count` holos gets the rest on its tallest non-Solace towers (any height of at least `neon_holo_floor_h`), hotspot or not.
	var have := {}
	for q in quads:
		if q.get("cat", "") == "holo":
			have[int(q["own"])] = true
	if have.size() < cfg.neon_holo_min_count:
		var cand: Array[Vector2i] = []
		for n4 in prisms.size():
			var p4: Dictionary = prisms[n4]
			var k4 := int(p4["key"])
			var s5c := fields != null and int(p4.get("bid", -1)) >= 0
			var hc := float(tops[int(p4["bid"])]) if s5c else float(p4["h"])
			if int(p4.get("part", 0)) != int(p4.get("parts_n", 1)) - 1:
				continue
			if have.has(n4) or (p4["poly"] as PackedVector2Array).size() != 4 or String(p4["terr"]) == "solace" or hc < cfg.neon_holo_floor_h or (k4 >= 7919 and k4 < 7919 + 64):
				continue
			cand.append(Vector2i(int(hc * 100.0), n4))
		cand.sort_custom(func(x: Vector2i, y: Vector2i) -> bool: return x.x > y.x or (x.x == y.x and x.y < y.y))
		for cd in cand:
			if have.size() >= cfg.neon_holo_min_count:
				break
			quads.append_array(_holo_quads(cfg, prisms[cd.y], cd.y))
			have[cd.y] = true
	# A flat roof screen on some hotspot roofs (once per building).
	for n in prisms.size():
		var pr2: Dictionary = prisms[n]
		var poly2: PackedVector2Array = pr2["poly"]
		if poly2.size() != 4:
			continue
		var key2 := int(pr2["key"])
		var cell2: Rect2i = pr2["cell"]
		var sp2 := hotspot_at(spots, Vector2(cell2.position) + Vector2(cell2.size) * 0.5, cfg.neon_hotspot_radius_lots)
		var h2 := float(pr2["h"])
		var s5r := fields != null and int(pr2.get("bid", -1)) >= 0
		if int(pr2.get("part", 0)) != int(pr2.get("parts_n", 1)) - 1:
			continue
		var h2g := float(tops[int(pr2["bid"])]) if s5r else h2
		if sp2 < 0 or h2g < cfg.neon_screen_min_h or key2 >= 7919 and key2 < 7919 + 64:
			continue
		var sh2k := CityShapeKit.pick(cfg, pr2)
		var kind2 := -1 if sh2k.is_empty() else int(sh2k["kind"])
		if not (kind2 in [-1, CityShapeKit.Kind.PLAIN, CityShapeKit.Kind.CHAMFER, CityShapeKit.Kind.ROUND, CityShapeKit.Kind.SLANT, CityShapeKit.Kind.L, CityShapeKit.Kind.T]) or CityMeshKit.hash01(key2, SALT + 13, 0) >= cfg.neon_roof_share:
			continue
		var col3 := _pick(h2, spots[sp2], CityMeshKit.hash01(key2, SALT + 14, 0))
		var cc := (poly2[0] + poly2[1] + poly2[2] + poly2[3]) * 0.25
		var ty := float(pr2["y0"]) + h2 + 0.12
		var s2 := minf(absf(poly2[1].x - poly2[0].x) + absf(poly2[1].y - poly2[0].y), absf(poly2[3].x - poly2[0].x) + absf(poly2[3].y - poly2[0].y)) * 0.9 * float(pr2["taper"])
		var bc := col3 * cfg.neon_screen_gain
		bc.a = 1.0
		quads.append({"pts": [Vector3(cc.x - s2 * 0.5, ty, cc.y - s2 * 0.5), Vector3(cc.x + s2 * 0.5, ty, cc.y - s2 * 0.5), Vector3(cc.x + s2 * 0.5, ty, cc.y + s2 * 0.5), Vector3(cc.x - s2 * 0.5, ty, cc.y + s2 * 0.5)],
			"cols": [bc, bc, bc, bc], "phase": CityMeshKit.hash01(key2, SALT + 15, 0), "mode": 1, "cat": "roof_screen", "own": n})
	# A faint continuous amber glow line down every avenue (traffic at least 0.8 of the busiest), a smooth cross-fade, so the grid reads even where towers hide the street.
	for s2: Dictionary in streets:
		var ai2: bool = s2["along_i"]
		var aj2: bool = s2["along_j"]
		if ai2 == aj2 or float(s2["traffic"]) < 0.8 * max_tr:
			continue
		var l2: Vector2i = s2["lot"]
		var c2 := Vector2(l2) + Vector2(0.5, 0.5)
		var dr := Vector2(0, 1) if ai2 else Vector2(1, 0)
		var lt := Vector2(1, 0) if ai2 else Vector2(0, 1)
		var gy2 := float(ground.call(c2)) + 0.08
		var amb := Color(1.0, 0.62, 0.2, cfg.neon_avenue_alpha)
		var zero := Color(1.0, 0.62, 0.2, 0.0)
		for sd in [-1.0, 1.0]:
			var pts2: Array = []
			for v: Vector2 in [c2 - dr * 0.5 + lt * sd * 0.42, c2 - dr * 0.5, c2 + dr * 0.5, c2 + dr * 0.5 + lt * sd * 0.42]:
				pts2.append(CityIsoCamera.lot_to_world(cfg, v, gy2))
			quads.append({"pts": pts2, "cols": [zero, amb, amb, zero], "phase": 0.0, "mode": 2})
	# Avenue traffic: short tail-light (one lane) and headlight (the other) dashes along every avenue lot, positions hashed.
	for s3: Dictionary in streets:
		var ai3: bool = s3["along_i"]
		var aj3: bool = s3["along_j"]
		if ai3 == aj3 or float(s3["traffic"]) < 0.8 * max_tr:
			continue
		var l3: Vector2i = s3["lot"]
		var c3 := Vector2(l3) + Vector2(0.5, 0.5)
		var dr3 := Vector2(0, 1) if ai3 else Vector2(1, 0)
		var lt3 := Vector2(1, 0) if ai3 else Vector2(0, 1)
		var gy3b := float(ground.call(c3)) + 0.11
		for k3 in cfg.avenue_traffic_per_lot:
			for lane in 2:
				var u3 := (float(k3) + 0.5) / float(cfg.avenue_traffic_per_lot)
				var a3 := c3 + dr3 * (u3 - 0.5) * 0.9 + lt3 * (0.13 if lane == 0 else -0.13)
				var tc3: Color = Color(1.0, 0.18, 0.08) if lane == 0 else Color(1.0, 0.96, 0.85)
				if CityCorpColor.traffic != null:
					# Art variant: the dash takes a seeded corporation (weighted by the lot), the tail in its dark tint, the head in its white tint.
					var cc3 := CityCorpColor.traffic.colour_of(c3, l3.x * 7919 + l3.y * 104729 + k3 * 31 + lane)
					tc3 = CityTrafficCorp.tail(cfg, cc3) * cfg.traffic_tail_gain if lane == 0 else CityTrafficCorp.head(cfg, cc3)
				tc3 = tc3 * cfg.avenue_traffic_gain * lerpf(0.7, 1.0, CityMeshKit.hash01(l3.x, l3.y, SALT + 81 + lane))
				if CityCorpColor.traffic != null:
					tc3 = tc3 * cfg.traffic_glow_gain
				tc3.a = 1.0
				var p3: Array = []
				for v3: Vector2 in [a3 - dr3 * 0.125 - lt3 * 0.03, a3 + dr3 * 0.125 - lt3 * 0.03, a3 + dr3 * 0.125 + lt3 * 0.03, a3 - dr3 * 0.125 + lt3 * 0.03]:
					p3.append(CityIsoCamera.lot_to_world(cfg, v3, gy3b))
				if CityCorpColor.traffic != null and cfg.traffic_halo_gain > 0.0:
					var hc3 := tc3 * cfg.traffic_halo_gain
					hc3.a = 1.0
					var ph3: Array = []
					for v3h: Vector2 in [a3 - dr3 * 0.19 - lt3 * 0.03 * cfg.traffic_halo_width, a3 + dr3 * 0.19 - lt3 * 0.03 * cfg.traffic_halo_width, a3 + dr3 * 0.19 + lt3 * 0.03 * cfg.traffic_halo_width, a3 - dr3 * 0.19 + lt3 * 0.03 * cfg.traffic_halo_width]:
						ph3.append(CityIsoCamera.lot_to_world(cfg, v3h, gy3b - 0.01))
					quads.append({"pts": ph3, "cols": [hc3, hc3, hc3, hc3], "phase": 0.0, "mode": 0, "cat": "avenue_traffic", "lot": l3})
				quads.append({"pts": p3, "cols": [tc3, tc3, tc3, tc3], "phase": 0.0, "mode": 0, "cat": "avenue_traffic", "lot": l3})
	body_tints.clear()
	for n3 in prisms.size():
		var pr3: Dictionary = prisms[n3]
		var cell3: Rect2i = pr3["cell"]
		var cc_l := Vector2(cell3.position) + Vector2(cell3.size) * 0.5
		var sp3 := hotspot_at(spots, cc_l, cfg.neon_hotspot_radius_lots)
		if sp3 >= 0:
			var d3 := cc_l.distance_to(Vector2(spots[sp3]["lot"]) + Vector2(0.5, 0.5)) / cfg.neon_hotspot_radius_lots
			var tc := _pick(float(pr3["h"]), spots[sp3], CityMeshKit.hash01(int(pr3["key"]), SALT + 40, 0))
			body_tints[int(pr3["key"])] = Color(tc.r, tc.g, tc.b, clampf(1.0 - d3, 0.0, 1.0))
	for sp in spots:
		var cl3 := Vector2(sp["lot"]) + Vector2(0.5, 0.5)
		var gy3 := float(ground.call(cl3))
		var cols3: Array = sp["colours"]
		# A colour haze over the block: two additive fans (mode 3) in the hotspot's two main neon colours.
		for lv in 2:
			var hc: Color = PALETTE[cols3[lv]]
			var hy := gy3 + 10.0 + 14.0 * float(lv)
			var cen := CityIsoCamera.lot_to_world(cfg, cl3, hy)
			var rad := cfg.neon_haze_radius_lots * (1.0 - 0.3 * float(lv))
			var cc3 := Color(hc.r, hc.g, hc.b, 1.0) * cfg.neon_haze_gain
			cc3.a = 1.0
			var segs := 14
			for k in segs:
				var a0 := TAU * float(k) / float(segs)
				var a1 := TAU * float(k + 1) / float(segs)
				var p0 := CityIsoCamera.lot_to_world(cfg, cl3 + Vector2(cos(a0), sin(a0)) * rad, hy)
				var p1 := CityIsoCamera.lot_to_world(cfg, cl3 + Vector2(cos(a1), sin(a1)) * rad, hy)
				var kc := Color(0, 0, 0, 1)
				quads.append({"pts": [cen, p0, p1, p1], "cols": [cc3, kc, kc, kc], "phase": 0.0, "mode": 3})
	return quads


## The footprint of `poly` turned by the shape's quarter turns (the same turn CityMeshKit.instance_buffer applies).
static func _rotated(poly: PackedVector2Array, shape: Dictionary) -> PackedVector2Array:
	if shape.is_empty() or int(shape["rot"]) == 0:
		return poly
	var q := PackedVector2Array()
	for ci in 4:
		q.append(poly[(ci + int(shape["rot"])) % 4])
	return q


## The world x, z of unit-footprint point `p` (x, z in -0.5..0.5) of a building whose (turned) footprint is `rpoly`, at height share `yk` (the taper pulls it toward the centre).
static func unit_to_world(rpoly: PackedVector2Array, p: Vector2, taper: float, yk: float) -> Vector2:
	var e1 := rpoly[1] - rpoly[0]
	var e3 := rpoly[3] - rpoly[0]
	var o := rpoly[0] + (e1 + e3) * 0.5
	if e1.cross(e3) < 0.0:
		var t := e1
		e1 = e3
		e3 = t
	var w := o + e1 * p.x + e3 * p.y
	return o + (w - o) * lerpf(1.0, taper, clampf(yk, 0.0, 1.0))


## Roof decoration of one building: a lit edge along the seen edges of stepped roofs (setback tiers), a green rooftop garden on some flat roofs (never pink), a bright tip on spires.
static func _roof_lights(cfg: CityConfig, rpoly: PackedVector2Array, shape: Dictionary, key: int, y0: float, h: float, taper: float, hot: bool) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var kind := -1 if shape.is_empty() else int(shape["kind"])
	var roof := 0 if shape.is_empty() else int(shape["roof"])
	var edge_cols: Array[Color] = [Color(0.45, 0.95, 1.0), Color(1.0, 0.95, 0.85), Color(1.0, 0.65, 0.25)]
	var ec := edge_cols[int(CityMeshKit.hash01(key, SALT + 30, 0) * 3.0) % 3] * cfg.neon_edge_gain
	ec.a = 1.0
	if kind == CityShapeKit.Kind.SETBACK and CityMeshKit.hash01(key, SALT + 32, 0) < cfg.neon_edge_share:
		# Tier tops: (half extent, height share).
		for tier: Array in [[0.37, 0.82], [0.25, 1.0]]:
			var r: float = tier[0]
			var yy := y0 + h * float(tier[1]) + 0.1
			var yk: float = tier[1]
			var corners: Array[Vector2] = []
			for pp: Vector2 in [Vector2(-r, -r), Vector2(r, -r), Vector2(r, r), Vector2(-r, r)]:
				corners.append(unit_to_world(rpoly, pp, taper, yk))
			for i in 4:
				var a := corners[i]
				var b := corners[(i + 1) % 4]
				var cen := (corners[0] + corners[2]) * 0.5
				var nrm := (b - a).orthogonal().normalized()
				if nrm.dot((a + b) * 0.5 - cen) < 0.0:
					nrm = -nrm
				if nrm.x < FACING and nrm.y < FACING:
					continue
				var w := nrm * cfg.neon_edge_bu
				out.append({"pts": [Vector3(a.x, yy, a.y), Vector3(b.x, yy, b.y), Vector3(b.x - w.x, yy, b.y - w.y), Vector3(a.x - w.x, yy, a.y - w.y)], "cols": [ec, ec, ec, ec], "phase": 0.0, "mode": 0})
	elif kind in [-1, CityShapeKit.Kind.PLAIN, CityShapeKit.Kind.CHAMFER, CityShapeKit.Kind.ROUND] and h < cfg.neon_garden_max_h and h > 9.0 and CityMeshKit.hash01(key, SALT + 31, 0) < cfg.neon_garden_share and roof == 0:
		var gcol := Color(0.30, 0.55, 0.06) * cfg.neon_garden_gain
		gcol.a = 1.0
		var yy2 := y0 + h + 0.14
		var pts: Array = []
		for pp: Vector2 in [Vector2(-0.34, -0.34), Vector2(0.34, -0.34), Vector2(0.34, 0.34), Vector2(-0.34, 0.34)]:
			var wv := unit_to_world(rpoly, pp, taper, 1.0)
			pts.append(Vector3(wv.x, yy2, wv.y))
		out.append({"pts": pts, "cols": [gcol, gcol, gcol, gcol], "phase": 0.0, "mode": 0})
	if roof == 1 and h >= cfg.shape_roof_tall_from:
		# A bright tip on the spire so it catches light.
		var tipc := Color(1.0, 0.97, 0.9) * 1.6
		tipc.a = 1.0
		var ap := unit_to_world(rpoly, Vector2.ZERO, taper, 1.0)
		var ty := y0 + h * (1.0 + CityShapeKit.SPIRE_H) + 0.2
		var r2 := 0.7
		out.append({"pts": [Vector3(ap.x - r2, ty, ap.y - r2), Vector3(ap.x + r2, ty, ap.y - r2), Vector3(ap.x + r2, ty, ap.y + r2), Vector3(ap.x - r2, ty, ap.y + r2)], "cols": [tipc, tipc, tipc, tipc], "phase": 0.0, "mode": 0})
	return out


## A smooth radial glow fan: `centre` carries `col` (alpha = strength), the ring points fade to nothing. Additive mode 2.
static func _fan(centre: Vector3, ring: Array[Vector3], col: Color) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var z := Color(col.r, col.g, col.b, 0.0)
	for k in ring.size():
		out.append({"pts": [centre, ring[k], ring[(k + 1) % ring.size()], ring[(k + 1) % ring.size()]], "cols": [col, z, z, z], "phase": 0.0, "mode": 2})
	return out


## Round 28 (round-6 look): antenna masts with a glowing tip in the building's corporation colour on `cfg.r6_mast_share` of the buildings (a thin crossed pair of quads and, A-213 2026-11-20, two crossed flat bars: the old diamond on a stick read as a head on a body). No "cat": they sit above the roof by construction.
static func masts(cfg: CityConfig, prisms: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if cfg.r6_mast_share <= 0.0:
		return out
	var tops := building_tops(prisms)
	for n in prisms.size():
		var pr: Dictionary = prisms[n]
		var key := int(pr["key"])
		# PG4q: one mast decision per S5 building: the top part, gated on the whole building's height.
		var s5 := int(pr.get("bid", -1)) >= 0
		if int(pr.get("part", 0)) != int(pr.get("parts_n", 1)) - 1:
			continue
		var hm := float(tops[int(pr["bid"])]) if s5 else float(pr["h"])
		if (key >= 7919 and key < 7919 + 64) or hm < 9.0 or CityMeshKit.hash01(key, SALT + 71, 0) >= cfg.r6_mast_share:
			continue
		var poly: PackedVector2Array = pr["poly"]
		var c := Vector2.ZERO
		for p in poly:
			c += p
		c /= float(poly.size())
		var top := float(pr["y0"]) + float(pr["h"])
		var mh := lerpf(cfg.r6_mast_h.x, cfg.r6_mast_h.y, CityMeshKit.hash01(key, SALT + 72, 0))
		var col := CityCorpColor.color_of(cfg, int(CityCorpColor.kinds.get(key, 0))) * 0.8
		col.a = 1.0
		var w := cfg.r6_mast_pole_w
		var d := cfg.r6_mast_tip_half
		var bar := cfg.r6_mast_tip_h
		var ty := top + mh
		for ax in 2:
			var ex := Vector3(1, 0, 0) if ax == 0 else Vector3(0, 0, 1)
			var b := Vector3(c.x, top, c.y)
			out.append({"pts": [b - ex * w, b + ex * w, b + ex * w + Vector3(0, mh, 0), b - ex * w + Vector3(0, mh, 0)], "cols": [col, col, col, col], "phase": 0.0, "mode": 0, "mast": true, "own": n})
			var t := Vector3(c.x, ty, c.y)
			out.append({"pts": [t - ex * d, t + ex * d, t + ex * d + Vector3(0, bar, 0), t - ex * d + Vector3(0, bar, 0)], "cols": [col, col, col, col], "phase": 0.0, "mode": 0, "mast": true, "own": n})
	return out


## Round 28 (round-6 look): coloured glowing avenues. A solid emissive strip down the centreline of each straight street lot with buildings beside it (at least two of the eight neighbours), never in a lot of `zone` (highway and ramp lots and
## their reach) or a river lot; one colour per street line (the corporation colours plus cyan, amber and violet; no pink), strength `cfg.r6_avenue_strength` (the A/B knob). Each carries cat "avenue_strip" and its lot for `audit_avenues`.
static func avenue_strips(cfg: CityConfig, streets: Array, ground: Callable, city_seed: int, built: Dictionary, is_river: Callable, zone: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if cfg.r6_avenue_strength <= 0.0:
		return out
	var pal: Array[Color] = cfg.r6_avenue_palette.duplicate()
	var by_lot := {}
	for st0: Dictionary in streets:
		by_lot[st0["lot"]] = st0
	# Round 37 (rule 18): candidate lots per axis line; a straight lot needs buildings on BOTH sides; an intersection lot is kept when its axis neighbours are street lots.
	var max_tr := 0.001
	for stm: Dictionary in streets:
		max_tr = maxf(max_tr, float(stm["traffic"]))
	var runs := {}  # Vector3i(axis, line, 0) -> Array[int] along coordinates of kept lots
	for st: Dictionary in streets:
		var ai: bool = st["along_i"]
		var aj: bool = st["along_j"]
		var l: Vector2i = st["lot"]
		var arterial := float(st["traffic"]) >= cfg.r6_arterial_frac * max_tr
		if zone.has(l) or bool(is_river.call(l.x, l.y)) or (not arterial and _open_run(built, by_lot, l)):
			continue
		var axes: Array[bool] = []
		if ai != aj:
			var latv := Vector2i(1, 0) if ai else Vector2i(0, 1)
			if arterial or (built.has(l + latv) and built.has(l - latv)):  # round 42: an arterial runs on without buildings beside it
				axes.append(ai)
		else:
			if by_lot.has(l + Vector2i(0, 1)) and by_lot.has(l - Vector2i(0, 1)):
				axes.append(true)
			if by_lot.has(l + Vector2i(1, 0)) and by_lot.has(l - Vector2i(1, 0)):
				axes.append(false)
		for along_i in axes:
			var key := Vector3i(0 if along_i else 1, l.x if along_i else l.y, 0)
			if not runs.has(key):
				runs[key] = []
			(runs[key] as Array).append(l.y if along_i else l.x)
	for key: Vector3i in runs:
		var al: Array = runs[key]
		al.sort_custom(func(a: int, b: int) -> bool: return a < b)  # lot coordinates (not ids)
		# Split into runs of consecutive lots; trim each run so it starts and ends at an intersection (a lot that is a street on both axes); a run with no intersection is dropped.
		var seg: Array[int] = []
		var segs: Array = []
		for a: int in al:
			if not seg.is_empty() and a != seg[seg.size() - 1] + 1:
				segs.append(seg)
				seg = []
			seg.append(a)
		if not seg.is_empty():
			segs.append(seg)
		var along_i := key.x == 0
		for sg_v: Variant in segs:
			var sg: Array = sg_v
			var lot_of_a := func(a: int) -> Vector2i: return Vector2i(key.y, a) if along_i else Vector2i(a, key.y)
			var is_x := func(a: int) -> bool:
				var sv: Dictionary = by_lot[lot_of_a.call(a)]
				return bool(sv["along_i"]) and bool(sv["along_j"])
			var lo := 0
			var hi := sg.size() - 1
			while lo <= hi and not is_x.call(sg[lo]):
				lo += 1
			while hi >= lo and not is_x.call(sg[hi]):
				hi -= 1
			if hi <= lo:
				continue
			for q in range(lo, hi + 1):
				var l_q: Vector2i = lot_of_a.call(sg[q])
				var sq: Dictionary = by_lot[l_q]
				if bool(sq["along_i"]) and bool(sq["along_j"]) and not _wins_crossing(cfg, city_seed, pal, l_q, along_i):
					continue  # round 39: at a crossing the brighter avenue runs over the other (one rule, no colour overlap)
				_avenue_lot(cfg, out, ground, city_seed, pal, key, sg[q], along_i)
	return out


## Round 31: true when street lot `l` is part of a real open-ground run: it has fewer than two buildings around it AND so does a street neighbour on one side along a street axis (a run of 2 or more lots with no buildings). A single open lot is bridged so the avenue stays continuous.
static func _open_run(built: Dictionary, by_lot: Dictionary, l: Vector2i) -> bool:
	if _built_around(built, l) >= 2:
		return false
	# Round 36: a real open run is 3 or more lots: this lot AND at least two street neighbours have fewer than two buildings around them (a one- or two-lot gap is bridged).
	var open_n := 0
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var q: Vector2i = l + d
		if by_lot.has(q) and _built_around(built, q) < 2:
			open_n += 1
	return open_n >= 2


## Round 39: true when the avenue along axis `along_i` wins the crossing at intersection lot `l`: the brighter hue (luma of its palette colour) wins, ties go to the axis along i.
static func _wins_crossing(cfg: CityConfig, city_seed: int, pal: Array[Color], l: Vector2i, along_i: bool) -> bool:
	var ci_i := int(CityMeshKit.hash01(l.x, SALT + 95, city_seed % 89) * float(pal.size())) % pal.size()
	var ci_j := int(CityMeshKit.hash01(l.y, SALT + 96, city_seed % 89) * float(pal.size())) % pal.size()
	var li := pal[ci_i].r * 0.2126 + pal[ci_i].g * 0.7152 + pal[ci_i].b * 0.0722
	var lj := pal[ci_j].r * 0.2126 + pal[ci_j].g * 0.7152 + pal[ci_j].b * 0.0722
	return (li >= lj) if along_i else (lj > li)


## Round 39: the bank highlight where the bay (the OuterLand expanse) meets the city: a thin bright line (the river bank's white-cyan) along every edge of the city rect whose outside lot is bay land (terrain above 0.4 BU there; the south sea is left to its own shore). Segments follow the ground. Each is cat "bay_bank".
static func bay_bank(cfg: CityConfig, terrain: CityA2Terrain, rect: Rect2i) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if cfg.bay_bank_gain <= 0.0 or terrain == null:
		return out
	var col := Color(0.75, 0.95, 1.0) * cfg.bay_bank_gain
	col.a = 1.0
	var hw := cfg.bay_bank_half_lots
	# Walk the four sides of the rect in 1-lot steps; an edge lot counts when the lot just outside it is bay land.
	var edges: Array = []
	for x in range(rect.position.x, rect.end.x):
		edges.append([Vector2(x, rect.position.y), Vector2(x + 1, rect.position.y), Vector2i(x, rect.position.y - 1)])
		edges.append([Vector2(x, rect.end.y), Vector2(x + 1, rect.end.y), Vector2i(x, rect.end.y)])
	for y in range(rect.position.y, rect.end.y):
		edges.append([Vector2(rect.position.x, y), Vector2(rect.position.x, y + 1), Vector2i(rect.position.x - 1, y)])
		edges.append([Vector2(rect.end.x, y), Vector2(rect.end.x, y + 1), Vector2i(rect.end.x, y)])
	for e: Array in edges:
		var o: Vector2i = e[2]
		if terrain.height_at(o.x, o.y) <= cfg.r6_seabed_from:
			continue
		var a: Vector2 = e[0]
		var b: Vector2 = e[1]
		var d := (b - a).normalized()
		var nrm := Vector2(-d.y, d.x)
		var pts: Array = []
		for v: Vector2 in [a + nrm * hw, b + nrm * hw, b - nrm * hw, a - nrm * hw]:
			pts.append(CityIsoCamera.lot_to_world(cfg, v, terrain.height_at(v.x, v.y) + 0.35))
		out.append({"pts": pts, "cols": [col, col, col, col], "phase": 0.0, "mode": 0, "cat": "bay_bank"})
	return out


## One avenue strip lot (round 37 helper of `avenue_strips`): the hue of its street line, the ground-following pieces and the halo.
static func _avenue_lot(cfg: CityConfig, out: Array[Dictionary], ground: Callable, city_seed: int, pal: Array[Color], key: Vector3i, a: int, along_i: bool) -> void:
	var l := Vector2i(key.y, a) if along_i else Vector2i(a, key.y)
	var line := key.y
	var ci := int(CityMeshKit.hash01(line, SALT + 95 + (0 if along_i else 1), city_seed % 89) * float(pal.size())) % pal.size()
	var col := pal[ci] * (cfg.r6_avenue_strength * lerpf(0.85, 1.0, CityMeshKit.hash01(l.x, l.y, SALT + 96)))
	col.a = 1.0
	var c := Vector2(l) + Vector2(0.5, 0.5)
	var dr := Vector2(0, 1) if along_i else Vector2(1, 0)
	var lt := Vector2(1, 0) if along_i else Vector2(0, 1)
	var core_hw := cfg.r6_avenue_core_half_lots
	var halo_hw := cfg.r6_avenue_half_lots
	var core := col * cfg.r6_avenue_core_gain
	var mx := maxf(core.r, maxf(core.g, core.b))
	if mx > cfg.r6_avenue_core_cap:
		core = core * (cfg.r6_avenue_core_cap / mx)
	core.a = 1.0
	var hc := col * cfg.r6_avenue_halo_gain
	hc.a = 1.0
	var zc := Color(0, 0, 0, 1)
	var nsub := maxi(cfg.r6_avenue_sub, 1)
	for q in nsub:
		var t0 := -0.505 + 1.01 * float(q) / float(nsub)
		var t1 := -0.505 + 1.01 * float(q + 1) / float(nsub)
		var h0 := _band_ground(ground, c + dr * t0, lt, halo_hw) + cfg.r6_avenue_lift
		var h1 := _band_ground(ground, c + dr * t1, lt, halo_hw) + cfg.r6_avenue_lift
		var pts: Array = []
		for vv: Array in [[t0, -core_hw, h0], [t1, -core_hw, h1], [t1, core_hw, h1], [t0, core_hw, h0]]:
			pts.append(CityIsoCamera.lot_to_world(cfg, c + dr * float(vv[0]) + lt * float(vv[1]), float(vv[2])))
		out.append({"pts": pts, "cols": [core, core, core, core], "phase": 0.0, "mode": 0, "cat": "avenue_strip", "lot": l, "ai": along_i})
		for sd in [-1.0, 1.0]:
			var hp: Array = []
			for vv: Array in [[t0, halo_hw * sd, h0 - 0.02], [t1, halo_hw * sd, h1 - 0.02], [t1, core_hw * sd, h1 - 0.02], [t0, core_hw * sd, h0 - 0.02]]:
				hp.append(CityIsoCamera.lot_to_world(cfg, c + dr * float(vv[0]) + lt * float(vv[1]), float(vv[2])))
			out.append({"pts": hp, "cols": [zc, zc, hc, hc], "phase": 0.0, "mode": 3, "cat": "avenue_strip", "lot": l, "ai": along_i})


## The highest ground height (BU) across a band of half width `half` lots (perpendicular `lt`) at lot point `at`.
static func _band_ground(ground: Callable, at: Vector2, lt: Vector2, half: float) -> float:
	var h := -INF
	for k in [-1.0, 0.0, 1.0]:
		h = maxf(h, float(ground.call(at + lt * half * k)))
	return h


static func _built_around(built: Dictionary, l: Vector2i) -> int:
	var n := 0
	for dj in range(-1, 2):
		for di in range(-1, 2):
			if (di != 0 or dj != 0) and built.has(l + Vector2i(di, dj)):
				n += 1
	return n


## Placement audit of the avenue strips (rules 18): every strip lot is a street lot outside `zone` and the river, not in an open run, and a straight lot has buildings on both sides; each run of consecutive strip lots on one line starts and ends at an intersection.
static func audit_avenues(quads: Array[Dictionary], streets: Array, built: Dictionary, is_river: Callable, zone: Dictionary, cfg: CityConfig = null) -> Array[String]:
	if cfg == null:
		cfg = load("res://content/config/city_config.tres")
	var audit_max := 0.001
	for stm: Dictionary in streets:
		audit_max = maxf(audit_max, float(stm["traffic"]))
	var by_lot := {}
	for st: Dictionary in streets:
		by_lot[st["lot"]] = st
	var bad: Array[String] = []
	var lines := {}
	for q: Dictionary in quads:
		if q.get("cat", "") != "avenue_strip":
			continue
		var l: Vector2i = q["lot"]
		if not by_lot.has(l):
			bad.append("avenue_strip:not_street")
			continue
		var ai: bool = q.get("ai", bool(by_lot[l]["along_i"]))
		var sv: Dictionary = by_lot[l]
		var straight := bool(sv["along_i"]) != bool(sv["along_j"])
		if zone.has(l):
			bad.append("avenue_strip:highway")
		elif bool(is_river.call(l.x, l.y)):
			bad.append("avenue_strip:river")
		elif _open_run(built, by_lot, l) and not (float(sv["traffic"]) >= cfg.r6_arterial_frac * audit_max):
			bad.append("avenue_strip:open_ground")
		elif straight and not (float(sv["traffic"]) >= cfg.r6_arterial_frac * audit_max):
			var latv := Vector2i(1, 0) if ai else Vector2i(0, 1)
			if not (built.has(l + latv) and built.has(l - latv)):
				bad.append("avenue_strip:one_sided")
		var key := Vector3i(0 if ai else 1, l.x if ai else l.y, 0)
		if not lines.has(key):
			lines[key] = {}
		(lines[key] as Dictionary)[l.y if ai else l.x] = l
	for key: Vector3i in lines:
		var d: Dictionary = lines[key]
		var al: Array = d.keys()
		al.sort_custom(func(a: int, b: int) -> bool: return a < b)  # lot coordinates (not ids)
		var ai_line := key.x == 0
		# A crossing the other avenue won has no strip of this axis: a one-lot hole at an intersection lot does not break the run.
		var hole := func(a: int) -> bool:
			var hl := Vector2i(key.y, a) if ai_line else Vector2i(a, key.y)
			if not by_lot.has(hl):
				return false
			var hv: Dictionary = by_lot[hl]
			return bool(hv["along_i"]) and bool(hv["along_j"])
		for i in al.size():
			var first: bool = i == 0 or (int(al[i - 1]) != int(al[i]) - 1 and not (int(al[i - 1]) == int(al[i]) - 2 and hole.call(int(al[i]) - 1)))
			var last: bool = i == al.size() - 1 or (int(al[i + 1]) != int(al[i]) + 1 and not (int(al[i + 1]) == int(al[i]) + 2 and hole.call(int(al[i]) + 1)))
			if first or last:
				var sv2: Dictionary = by_lot[d[al[i]]]
				var at_x := bool(sv2["along_i"]) and bool(sv2["along_j"])
				var beside_hole: bool = (first and hole.call(int(al[i]) - 1)) or (last and hole.call(int(al[i]) + 1))
				if not (at_x or beside_hole):
					bad.append("avenue_strip:end_not_intersection")
	return bad


## A ground glow of `radius` lots round lot point `at` (flat, at height `gy`).
static func _ground_fan(cfg: CityConfig, at: Vector2, radius: float, gy: float, col: Color) -> Array[Dictionary]:
	var ring: Array[Vector3] = []
	for k in 12:
		var an := TAU * float(k) / 12.0
		ring.append(CityIsoCamera.lot_to_world(cfg, at + Vector2(cos(an), sin(an)) * radius, gy))
	return _fan(CityIsoCamera.lot_to_world(cfg, at, gy), ring, col)


## A glow on a wall: `u` and `v` are the half axes of the ellipse (world vectors).
static func _wall_fan(centre: Vector3, u: Vector3, v: Vector3, col: Color) -> Array[Dictionary]:
	var ring: Array[Vector3] = []
	for k in 12:
		var an := TAU * float(k) / 12.0
		ring.append(centre + u * cos(an) + v * sin(an))
	return _fan(centre, ring, col)


## The holo ad over building `n` (a scanlined board floating 5 BU over the roof) and its faint projection beam.
static func _holo_quads(cfg: CityConfig, pr: Dictionary, n: int) -> Array[Dictionary]:
	var poly: PackedVector2Array = pr["poly"]
	var key := int(pr["key"])
	var h := float(pr["h"])
	var y0 := float(pr["y0"])
	var c := (poly[0] + poly[1] + poly[2] + poly[3]) * 0.25
	var hcol := PALETTE[[0, 1, 5][int(CityMeshKit.hash01(key, SALT + 54, 0) * 3.0) % 3]] * 1.5
	hcol.a = 1.0
	var hw := poly[0].distance_to(poly[1]) * 2.2
	var hh := clampf(h * 0.3, 14.0, 36.0)
	var hb := y0 + h + cfg.neon_holo_gap_bu  # round 39: the holo stands on its host's roof (no gap: nothing floats)
	var dx := 0.7071 * hw * 0.5
	var bw := 0.7
	var bc := hcol * cfg.neon_holo_beam
	bc.a = 1.0
	var out: Array[Dictionary] = []
	out.append({"pts": [Vector3(c.x - dx, hb, c.y + dx), Vector3(c.x + dx, hb, c.y - dx), Vector3(c.x + dx, hb + hh, c.y - dx), Vector3(c.x - dx, hb + hh, c.y + dx)],
		"cols": [hcol, hcol, hcol, hcol], "phase": CityMeshKit.hash01(key, SALT + 55, 0), "mode": 4, "cat": "holo", "own": n})
	out.append({"pts": [Vector3(c.x - bw, y0 + h, c.y - bw), Vector3(c.x + bw, y0 + h, c.y + bw), Vector3(c.x + bw, hb, c.y + bw), Vector3(c.x - bw, hb, c.y - bw)],
		"cols": [bc, bc, bc, bc], "phase": 0.0, "mode": 5, "cat": "holo_beam", "own": n})
	return out


static func _tag(q: Dictionary, cat: String, own: int, face: Vector2) -> Dictionary:
	q["cat"] = cat
	q["own"] = own
	q["face"] = face
	return q


## PLACEMENT AUDIT. Checks every tagged quad of `plan(...)` against its building and the street set; returns {"counts": category -> violations, "total": int, "list": Array of strings}.
## Wall quads (screen, blade sign, crown): all points inside the owner's footprint box (0.3 BU slack), y between the owner's base and roof, the wall faces a street lot (not a building, not open ground), and the quad is not inside another
## building. Roof quads (logo, screen): y at or over the owner's roof and inside the footprint box. Holos: over a building of at least `neon_holo_min_h`, not Solace, floating at or over the roof. Avenue traffic: on a street lot.
## PG4q: with `fields` an S5 wall's street exposure is its parcel's (the plan's rule, `CityBuildingFields.face_class`), not a lot of the raster: the raster check and the
## neighbour check against the building's own parts are skipped for S5 owners.
## PG5c: lot cell -> the indices of the prisms covering it (prism order).
static func _prisms_by_lot(prisms: Array[Dictionary]) -> Dictionary:
	var by_lot := {}
	for n in prisms.size():
		var cell: Rect2i = prisms[n]["cell"]
		for yy in range(cell.position.y, cell.end.y):
			for xx in range(cell.position.x, cell.end.x):
				var k := Vector2i(xx, yy)
				if not by_lot.has(k):
					by_lot[k] = []
				by_lot[k].append(n)
	return by_lot


## PG5c: whether world point `p` (x, z) lies inside a building other than prism `own` (or another part of its S5 building) that rises above `min_top`.
static func _inside_other(cfg: CityConfig, prisms: Array[Dictionary], by_lot: Dictionary, p: Vector2, own: int, min_top: float) -> bool:
	var lot := _lot_of(cfg, p)
	var own_bid := int(prisms[own].get("bid", -1))
	for o in by_lot.get(Vector2i(floori(lot.x), floori(lot.y)), []):
		if int(o) == own:
			continue
		var po: Dictionary = prisms[int(o)]
		if own_bid >= 0 and int(po.get("bid", -1)) == own_bid:
			continue
		if float(po["y0"]) + float(po["h"]) > min_top and Geometry2D.is_point_in_polygon(p, po["poly"]):
			return true
	return false


static func audit(cfg: CityConfig, prisms: Array[Dictionary], streets: Array, quads: Array[Dictionary], plazas: Array = [], fields: CityBuildingFields = null) -> Dictionary:
	var street_lots := {}
	for s: Dictionary in streets:
		street_lots[s["lot"]] = true
	var plaza_lots := {}
	for pz in plazas:
		plaza_lots[pz] = true
	var by_lot := {}
	for n in prisms.size():
		var cell: Rect2i = prisms[n]["cell"]
		for yy in range(cell.position.y, cell.end.y):
			for xx in range(cell.position.x, cell.end.x):
				var k := Vector2i(xx, yy)
				if not by_lot.has(k):
					by_lot[k] = []
				by_lot[k].append(n)
	var counts := {}
	var list: Array[String] = []
	var bad := func(cat: String, why: String) -> void:
		counts[cat + ":" + why] = int(counts.get(cat + ":" + why, 0)) + 1
		if list.size() < 60:
			list.append(cat + ":" + why)
	for q in quads:
		if not q.has("cat"):
			continue
		var cat: String = q["cat"]
		var pts: Array = q["pts"]
		if cat == "avenue_traffic":
			if not street_lots.has(q["lot"]):
				bad.call(cat, "off_street")
			continue
		var pr: Dictionary = prisms[int(q["own"])]
		var poly: PackedVector2Array = pr["poly"]
		var lo := Vector2(INF, INF)
		var hi := -lo
		for p in poly:
			lo = lo.min(p)
			hi = hi.max(p)
		var y0 := float(pr["y0"])
		var top := y0 + float(pr["h"])
		if cat == "holo" or cat == "holo_beam":
			var ok_h := float(pr["h"]) >= minf(cfg.neon_holo_min_h, cfg.neon_holo_floor_h) and String(pr["terr"]) != "solace"
			if not ok_h:
				bad.call(cat, "tower_too_low_or_solace")
			var low := INF
			for v: Vector3 in pts:
				low = minf(low, v.y)
				if v.y < top - 0.01:
					bad.call(cat, "below_roof")
					break
			if cat == "holo" and low > top + cfg.neon_holo_gap_bu + 0.5:
				bad.call(cat, "floating")  # round 39: the holo's base must sit within 0.5 BU of its host's roof (plus the mount gap)
			continue
		var is_roof := cat.begins_with("roof")
		var inside_box := true
		# A wall screen stands out of the wall by the facet bulge on top of the audit's slack (A213C).
		var slack := 0.3 + (CityMeshKit.wall_bulge(cfg, maxf(hi.x - lo.x, hi.y - lo.y)) if cat == "screen" else 0.0)
		var ymin := INF
		var ymax := -INF
		var cx := 0.0
		var cz := 0.0
		for v: Vector3 in pts:
			cx += v.x * 0.25
			cz += v.z * 0.25
			ymin = minf(ymin, v.y)
			ymax = maxf(ymax, v.y)
			if v.x < lo.x - slack or v.x > hi.x + slack or v.z < lo.y - slack or v.z > hi.y + slack:
				inside_box = false
		if not inside_box:
			bad.call(cat, "outside_footprint")
		if is_roof:
			if ymin < top - 0.01:
				bad.call(cat, "below_roof")
			continue
		if ymin < y0 - 0.01 or ymax > top + 0.5:
			bad.call(cat, "outside_height")
		var face: Vector2 = q["face"]
		var s5 := fields != null and int(pr.get("bid", -1)) >= 0
		var out_lot := _lot_of(cfg, Vector2(cx, cz) + face * cfg.lot_bu * 0.6)
		var out_cell := Vector2i(floori(out_lot.x), floori(out_lot.y))
		if not s5 and not street_lots.has(out_cell) and not plaza_lots.has(out_cell):
			bad.call(cat, "faces_non_street")
		var here := _lot_of(cfg, Vector2(cx, cz) + face * 0.3)
		var hc := Vector2i(floori(here.x), floori(here.y))
		for o in by_lot.get(hc, []):
			if int(o) == int(q["own"]):
				continue
			var po: Dictionary = prisms[int(o)]
			if s5 and int(po.get("bid", -1)) == int(pr["bid"]):
				continue  # another part of the same building
			if Geometry2D.is_point_in_polygon(Vector2(cx, cz) + face * 0.3, po["poly"]) and (ymin + ymax) * 0.5 < float(po["y0"]) + float(po["h"]):
				bad.call(cat, "inside_other_building")
				break
	var total := 0
	for k: String in counts:
		total += int(counts[k])
	return {"counts": counts, "total": total, "list": list}


static func u2(key: int, e: int) -> float:
	return CityMeshKit.hash01(key, SALT + 7, e)


static func _lot_of(cfg: CityConfig, w: Vector2) -> Vector2:
	return CityIsoCamera.world_to_lot(cfg, Vector3(w.x, 0.0, w.y))


## The world x, z of the wall's mid point at height `y` of a building part (floor `y0`, height `h`) whose footprint centre is `c` and edge mid point `mid` at the floor: the taper pulls it toward the centre linearly with height.
static func wall_at(c: Vector2, mid: Vector2, taper: float, y0: float, h: float, y: float) -> Vector2:
	return c + (mid - c) * lerpf(1.0, taper, clampf((y - y0) / maxf(h, 1.0), 0.0, 1.0))


## A vertical quad on a wall: from `a` to `b` (world x, z), y from `y0` to `y1`; colour `c0` at the bottom, `c1` at the top; `lift` out along `nrm`. `mode`: 0 plain, 1 screen (content in the shader), 2 dithered glow (alpha = coverage).
static func _wall_quad(a: Vector2, b: Vector2, nrm: Vector2, y0: float, y1: float, c0: Color, c1: Color, lift: float, phase: float, mode: int) -> Dictionary:
	var o := nrm * (0.08 + lift)
	return {"pts": [Vector3(a.x + o.x, y0, a.y + o.y), Vector3(b.x + o.x, y0, b.y + o.y), Vector3(b.x + o.x, y1, b.y + o.y), Vector3(a.x + o.x, y1, a.y + o.y)],
		"cols": [c0, c0, c1, c1], "phase": phase, "mode": mode}


## Round 7: the flicker id (0..1023) of a sign quad, or -1: the wall screens, blade signs, roof logos and roof screens (mode 0 / 1) flicker (CityZoomFlicker; slowly in the City band). The id is the quad's
## own "sid", else a hash of its first corner, so it is stable for a building's quad whatever else is built.
const FLICKER_CATS: Array[String] = ["screen", "blade", "roof_logo", "roof_screen"]


static func flicker_id(q: Dictionary, qm: int) -> int:
	if qm > 1:
		return -1
	if q.has("sid"):
		return int(q["sid"])
	if String(q.get("cat", "")) in FLICKER_CATS:
		var p0: Vector3 = (q["pts"] as Array)[0]
		return CityZoomFlicker.sign_id(roundi(p0.x * 8.0), roundi(p0.z * 8.0), roundi(p0.y * 8.0))
	return -1


## The neon mesh of `quads`: vertex colour = emission (alpha = coverage in the dithered mode), UV = (0..1 across, 0..1 up), UV2.x = the scroll phase, UV2.y = the mode (0 plain, 1 screen, 2 dithered glow).
static func mesh(quads: Array[Dictionary], haze: bool = false, dither: bool = false) -> ArrayMesh:
	return CityMeshKit.mesh_of_arrays(arrays(quads, haze, dither))


## PERF4: the surface arrays `mesh` builds its mesh from ([] when no quad is drawn): pure, a worker may make them.
static func arrays(quads: Array[Dictionary], haze: bool = false, dither: bool = false) -> Array:
	if quads.is_empty():
		return []
	# PERF1: packed arrays, the same vertices a SurfaceTool pass gave (a call per vertex cost seconds a city)
	var vs := PackedVector3Array()
	var cs := PackedColorArray()
	var u1 := PackedVector2Array()
	var u2 := PackedVector2Array()
	for q: Dictionary in quads:
		var qm := int(q["mode"])
		if ((qm == 2 and not dither) or qm >= 3) != haze:
			continue
		var pts: Array = q["pts"]
		var cols: Array = q["cols"]
		var sid_q := flicker_id(q, qm)
		var pre := qm == 2 and not dither
		# round 7: a sign quad (mode 0 / 1 with "sid") carries its flicker id in UV2.y as mode + 8 * (sid + 1); city_neon.gdshader decodes it
		var uv2 := Vector2(float(q["phase"]), float(q["mode"]) + (8.0 * float(sid_q + 1) if sid_q >= 0 else 0.0))
		for i: int in CityMeshKit.QUAD_TRIS:
			var cl: Color = cols[i]
			if pre:
				cl = Color(cl.r * cl.a, cl.g * cl.a, cl.b * cl.a, 1.0)
			vs.append(pts[i])
			cs.append(cl)
			u1.append(CityMeshKit.QUAD_UVS[i])
			u2.append(uv2)
	return CityMeshKit.tri_arrays(vs, cs, u1, u2)
