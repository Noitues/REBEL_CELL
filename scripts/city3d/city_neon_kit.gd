class_name CityNeonKit
extends RefCounted
## G1 round 10 (night-light guide and the cyberpunk colour refs): the city's own light on the buildings, as emissive quads. Pure and seeded (hashes of the layout, no RNG).
## 1. Hotspots: 1-2 per territory, at busy intersections ringed by buildings. Inside a hotspot the tall buildings carry giant screens and billboards on their street-facing walls (saturated cyan, magenta, green, orange, cream)
## and some roofs carry a flat screen; a wet colour streak of each screen lies on the street in front of it.
## 2. Storefront glow: a low gradient strip at the foot of buildings along busy streets (amber; a cool white second voice; tinted by the hotspot's neon inside one).
## 3. Crowns: tall towers get a thin cyan or white LED band round the top.
## Only the walls the raid camera sees (outward normal toward +x or +z) are drawn. Quads are (4 world points, 4 vertex colours = emission, a phase for the screen shader's scroll).

const SALT := 9300
## The neon palette: cyan, magenta, green, orange, cream (linear-ish display values; the neon shader writes them as emission).
const PALETTE: Array[Color] = [Color(0.10, 0.90, 1.0), Color(1.0, 0.14, 0.62), Color(0.25, 1.0, 0.40), Color(1.0, 0.52, 0.08), Color(1.0, 0.88, 0.62)]
const PALETTE_W: Array[float] = [0.30, 0.30, 0.14, 0.16, 0.10]
const WARM := Color(1.0, 0.60, 0.22)
const COOL := Color(0.55, 0.88, 1.0)
## How far a wall's normal may point away from +x / +z and still count as seen.
const FACING := 0.5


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
		if tr < min_traffic * max_tr:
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
		if n < min_built:
			continue
		if not cands.has(t):
			cands[t] = []
		cands[t].append({"lot": l, "score": float(n) + 6.0 * CityMeshKit.hash01(l.x, l.y, SALT + city_seed % 97)})
	var terrs: Array = cands.keys()
	terrs.sort()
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
			out.append({"lot": l, "terr": t, "colours": [m1, m2, (m2 + 1) % 5, 4]})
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
static func plan(cfg: CityConfig, prisms: Array[Dictionary], streets: Array, ground: Callable, city_seed: int) -> Array[Dictionary]:
	var quads: Array[Dictionary] = []
	var spots := hotspots(prisms, streets, cfg.neon_hotspots_per_terr, cfg.neon_hotspot_min_traffic, cfg.neon_hotspot_min_built, cfg.neon_hotspot_sep_lots, city_seed)
	var street_at := {}
	var max_tr := 0.001
	for s: Dictionary in streets:
		street_at[s["lot"]] = float(s["traffic"])
		max_tr = maxf(max_tr, float(s["traffic"]))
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
		var shape := CityShapeKit.pick(cfg, pr)
		var kind := -1 if shape.is_empty() else int(shape["kind"])
		var wall_ok := kind in [-1, CityShapeKit.Kind.PLAIN, CityShapeKit.Kind.SLANT, CityShapeKit.Kind.CHAMFER, CityShapeKit.Kind.ROUND, CityShapeKit.Kind.SETBACK]
		var cell: Rect2i = pr["cell"]
		var cl := Vector2(cell.position) + Vector2(cell.size) * 0.5
		var spot := hotspot_at(spots, cl, cfg.neon_hotspot_radius_lots)
		var c := (poly[0] + poly[1] + poly[2] + poly[3]) * 0.25
		for e in 4:
			var a := poly[e]
			var b := poly[(e + 1) % 4]
			var nrm := (b - a).orthogonal().normalized()
			if nrm.dot((a + b) * 0.5 - c) < 0.0:
				nrm = -nrm
			# Only the walls the camera sees (+x or +z faces).
			if nrm.x < FACING and nrm.y < FACING:
				continue
			var mid := (a + b) * 0.5
			var lw := a.distance_to(b)
			var out_lot := _lot_of(cfg, mid + nrm * cfg.lot_bu * 0.55)
			var across := Vector2i(floori(out_lot.x), floori(out_lot.y))
			var tr: float = float(street_at[across]) / max_tr if street_at.has(across) else -1.0
			var u := CityMeshKit.hash01(key, SALT + 5, e)
			var g := float(ground.call(Vector2(across) + Vector2(0.5, 0.5)))
			# Storefront glow along a busy street: a gradient strip at the wall's foot.
			if tr >= 0.0 and wall_ok and kind != CityShapeKit.Kind.SETBACK:
				if u < cfg.neon_store_share * (0.4 + tr):
					var col := WARM
					var cu := CityMeshKit.hash01(key, SALT + 6, e)
					if cu < 0.22:
						col = COOL
					if spot >= 0:
						col = col.lerp(_pick(h, spots[spot], cu), 0.6)
					var sh := cfg.neon_store_h_bu * (1.6 if spot >= 0 else 1.0)
					var k := cfg.neon_store_gain * (0.55 + 0.45 * tr) * (1.0 + (0.6 if spot >= 0 else 0.0))
					var inset := lerpf(1.0, taper, 0.0)
					quads.append(_wall_quad(a, b, nrm, y0 + 0.2, y0 + 0.2 + sh, g, col * k, Color(0, 0, 0), 0.0, 1.0, u))
			# Hotspot screens and billboards.
			if spot >= 0 and wall_ok and h >= cfg.neon_screen_min_h and u2(key, e) < cfg.neon_screen_share:
				var f := lerpf(0.34, 0.70, CityMeshKit.hash01(key, SALT + 8, e))
				var sh2 := clampf(h * lerpf(0.18, 0.40, CityMeshKit.hash01(key, SALT + 9, e)), 5.0, 18.0)
				var sw := lw * lerpf(0.8, 0.98, CityMeshKit.hash01(key, SALT + 10, e))
				if CityMeshKit.hash01(key, SALT + 18, e) < cfg.neon_strip_share:
					# A tall narrow strip sign (the Shibuya blade signs) instead of a wide screen.
					sw = lw * 0.16
					sh2 = clampf(h * lerpf(0.4, 0.7, CityMeshKit.hash01(key, SALT + 19, e)), 8.0, 36.0)
				var yc := y0 + h * f
				if kind == CityShapeKit.Kind.SETBACK:
					yc = y0 + minf(yc - y0, h * 0.5)
				# A tapered building's wall leans in by the taper over its height.
				var shrink := lerpf(1.0, taper, clampf((yc - y0) / maxf(h, 1.0), 0.0, 1.0))
				var col2 := _pick(h, spots[spot], CityMeshKit.hash01(key, SALT + 11, e))
				var m2 := c + (mid - c) * shrink
				var dir := (b - a).normalized()
				var pa := m2 - dir * sw * 0.5
				var pb := m2 + dir * sw * 0.5
				quads.append(_wall_quad(pa, pb, nrm, yc - sh2 * 0.5, yc + sh2 * 0.5, g - y0 + y0, col2 * cfg.neon_screen_gain, col2 * cfg.neon_screen_gain, 0.08, 2.0, CityMeshKit.hash01(key, SALT + 12, e), true))
				# The wet streak of the screen on the street in front of it.
				if tr >= 0.0:
					var lenb := cfg.neon_streak_bu
					var q0 := m2 - dir * sw * 0.55 + nrm * (cfg.lot_bu * 0.3)
					var q1 := m2 + dir * sw * 0.55 + nrm * (cfg.lot_bu * 0.3)
					var gy := g + 0.07
					var near_c := col2 * cfg.neon_streak_gain
					quads.append({"pts": [Vector3(q0.x, gy, q0.y), Vector3(q1.x, gy, q1.y), Vector3(q1.x + nrm.x * lenb, gy, q1.y + nrm.y * lenb), Vector3(q0.x + nrm.x * lenb, gy, q0.y + nrm.y * lenb)],
						"cols": [near_c, near_c, Color(0, 0, 0), Color(0, 0, 0)], "phase": 0.0, "screen": false})
			# A flat roof screen on some hotspot roofs (once per building, on the first seen wall).
			if spot >= 0 and e == 1 and h >= cfg.neon_screen_min_h and kind in [-1, CityShapeKit.Kind.PLAIN, CityShapeKit.Kind.CHAMFER, CityShapeKit.Kind.ROUND] \
					and CityMeshKit.hash01(key, SALT + 13, 0) < cfg.neon_roof_share:
				var col3 := _pick(h, spots[spot], CityMeshKit.hash01(key, SALT + 14, 0))
				var ty := y0 + h * taper * 0 + h + 0.12
				var s2 := (a - b).length() * 0.8 * taper
				var cc := c
				var p0 := Vector3(cc.x - s2 * 0.5, ty, cc.y - s2 * 0.5)
				var p1 := Vector3(cc.x + s2 * 0.5, ty, cc.y - s2 * 0.5)
				var p2 := Vector3(cc.x + s2 * 0.5, ty, cc.y + s2 * 0.5)
				var p3 := Vector3(cc.x - s2 * 0.5, ty, cc.y + s2 * 0.5)
				quads.append({"pts": [p0, p1, p2, p3], "cols": [col3 * cfg.neon_screen_gain, col3 * cfg.neon_screen_gain, col3 * cfg.neon_screen_gain, col3 * cfg.neon_screen_gain],
					"phase": CityMeshKit.hash01(key, SALT + 15, 0), "screen": true})
			# A cyan or white LED crown on the tallest towers.
			if h >= cfg.neon_crown_min_h and wall_ok and kind != CityShapeKit.Kind.SETBACK and CityMeshKit.hash01(key, SALT + 16, 0) < cfg.neon_crown_share:
				var col4 := Color(0.45, 0.95, 1.0) if CityMeshKit.hash01(key, SALT + 17, 0) < 0.6 else Color(1.0, 0.97, 0.9)
				var top := y0 + h
				var shr := taper
				var mt := c + (mid - c) * shr
				var dir2 := (b - a).normalized()
				var half := lw * 0.5 * shr
				quads.append(_wall_quad(mt - dir2 * half, mt + dir2 * half, nrm, top - cfg.neon_crown_h_bu, top - 0.1, g - y0 + y0, col4 * cfg.neon_crown_gain, col4 * cfg.neon_crown_gain, 0.08, 1.0, 0.0))
	return quads


static func u2(key: int, e: int) -> float:
	return CityMeshKit.hash01(key, SALT + 7, e)


static func _lot_of(cfg: CityConfig, w: Vector2) -> Vector2:
	return CityIsoCamera.world_to_lot(cfg, Vector3(w.x, 0.0, w.y))


## A vertical quad on a wall: from `a` to `b` (world x, z), y from `y0` to `y1`; colour `c0` at the bottom, `c1` at the top; `lift` out along `nrm`. `screen` quads scroll in the shader.
static func _wall_quad(a: Vector2, b: Vector2, nrm: Vector2, y0: float, y1: float, _ground: float, c0: Color, c1: Color, lift: float, _scale: float, phase: float, screen: bool = false) -> Dictionary:
	var o := nrm * (0.08 + lift)
	return {"pts": [Vector3(a.x + o.x, y0, a.y + o.y), Vector3(b.x + o.x, y0, b.y + o.y), Vector3(b.x + o.x, y1, b.y + o.y), Vector3(a.x + o.x, y1, a.y + o.y)],
		"cols": [c0, c0, c1, c1], "phase": phase, "screen": screen}


## The neon mesh of `quads`: vertex colour = emission, UV = (0..1 across, 0..1 up), UV2.x = the scroll phase, UV2.y = 1 for a screen (scrolling bands), 0 for a plain glow.
static func mesh(quads: Array[Dictionary]) -> ArrayMesh:
	if quads.is_empty():
		return null
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var uvs: Array[Vector2] = [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	for q: Dictionary in quads:
		var pts: Array = q["pts"]
		var cols: Array = q["cols"]
		for tri: Array in [[0, 1, 2], [0, 2, 3]]:
			for i: int in tri:
				st.set_color(cols[i])
				st.set_uv(uvs[i])
				st.set_uv2(Vector2(float(q["phase"]), 1.0 if bool(q["screen"]) else 0.0))
				st.set_normal(Vector3.UP)
				st.add_vertex(pts[i])
	return st.commit()
