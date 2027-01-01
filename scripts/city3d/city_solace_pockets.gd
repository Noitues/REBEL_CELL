class_name CitySolacePockets
extends RefCounted
## G1 round 10: a few small pocket parks in the Solace sector (designer: "a few mini city-block parks"). The Solace layout leaves no unbuilt lot, so this draws them on the sector's smallest single-lot buildings that stand
## on a street: the view leaves those buildings out and draws lawn, trees (CityParkKit, Solace greens), a path from the street edge across the lot and one or two lamps at the street edge. VISUAL ONLY: the model, the layout, the
## lots and the sites are untouched; the proper fix is a Solace pass that reserves the lots as parks (BUILD SPEC in NOTES_ROUND10.md). Pure and seeded (hashes only).
const SALT := 9400
const DIRS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]


## Chooses up to `count` pocket lots from `cands` ({"lot": Vector2i, "h": float, "street": Vector2i (the direction of a street lot beside it)}): lowest buildings first with a seeded tie break, at least `sep_lots` apart.
## Returns {"lot", "street"} in pick order.
static func pick(cands: Array[Dictionary], count: int, sep_lots: float, city_seed: int) -> Array[Dictionary]:
	var list := cands.duplicate()
	var sd := city_seed % 89
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ka := float(a["h"]) + 6.0 * CityMeshKit.hash01((a["lot"] as Vector2i).x, (a["lot"] as Vector2i).y, SALT + sd)
		var kb := float(b["h"]) + 6.0 * CityMeshKit.hash01((b["lot"] as Vector2i).x, (b["lot"] as Vector2i).y, SALT + sd)
		if not is_equal_approx(ka, kb):
			return ka < kb
		var la: Vector2i = a["lot"]
		var lb: Vector2i = b["lot"]
		return la.y < lb.y or (la.y == lb.y and la.x < lb.x))
	var out: Array[Dictionary] = []
	for c in list:
		if out.size() >= count:
			break
		var ok := true
		for o in out:
			if Vector2(o["lot"]).distance_to(Vector2(c["lot"])) < sep_lots:
				ok = false
		if ok:
			out.append({"lot": c["lot"], "street": c["street"]})
	return out


## The lamps of a pocket park (lot space): on the street edge at a quarter of its length and, on some pockets (seeded), at three quarters, a little inside the lot.
static func lamps(pocket: Dictionary, city_seed: int) -> PackedVector2Array:
	var l: Vector2i = pocket["lot"]
	var d: Vector2i = pocket["street"]
	var c := Vector2(l.x + 0.5, l.y + 0.5)
	var dir := Vector2(d)
	var along := Vector2(absf(dir.y), absf(dir.x))
	var edge := c + dir * 0.58
	var out := PackedVector2Array()
	out.append(edge - along * 0.3)
	if CityMeshKit.hash01(l.x, l.y, SALT + 3 + city_seed % 53) < 0.65:
		out.append(edge + along * 0.3)
	return out


## The path quad (4 world points) of a pocket: from the street edge's middle straight across the lot, `width_bu` wide, `lift` over the ground. `to_world(lot_point, lift) -> Vector3`.
static func path_quad(pocket: Dictionary, width_bu: float, lot_bu: float, to_world: Callable, lift: float) -> Array[Vector3]:
	var l: Vector2i = pocket["lot"]
	var d: Vector2i = pocket["street"]
	var c := Vector2(l.x + 0.5, l.y + 0.5)
	var dir := Vector2(d)
	var across := Vector2(absf(dir.y), absf(dir.x))
	var w := width_bu / lot_bu * 0.5
	var a := c + dir * 0.5
	var b := c - dir * 0.5
	var out: Array[Vector3] = [to_world.call(a - across * w, lift), to_world.call(a + across * w, lift), to_world.call(b + across * w, lift), to_world.call(b - across * w, lift)]
	return out


## The pocket picks of city model `m` (pure): single-lot low buildings on a street, within `pocket_park_radius_lots` of the Solace HQ, outside Solace's own territory, off the water.
static func select(cfg: CityConfig, m: CityModel) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var plan := CityPlan.for_seed(m.city_seed)
	var ras: CityA2Raster = plan.a2
	if ras == null:
		return out
	var street := {}
	for st: Dictionary in m.streets:
		street[st["lot"]] = true
	var hq_sum := Vector2.ZERO
	var hq_n := 0
	for pr: Dictionary in m.prisms:
		if pr.get("hq", false) and String(pr["terr"]) == "solace":
			hq_sum += Vector2((pr["cell"] as Rect2i).get_center())
			hq_n += 1
	if hq_n == 0:
		return out
	var hq_c := hq_sum / float(hq_n)
	var cands: Array[Dictionary] = []
	for pr: Dictionary in m.prisms:
		var cell: Rect2i = pr["cell"]
		if cell.size != Vector2i.ONE or pr.get("hq", false) or float(pr["h"]) > cfg.pocket_park_max_h or String(pr["terr"]) == "solace":
			continue
		var l := cell.position
		if ras.is_water(l.x, l.y) or Vector2(l).distance_to(hq_c) > cfg.pocket_park_radius_lots:
			continue
		for d in DIRS:
			if street.has(l + d):
				cands.append({"lot": l, "h": float(pr["h"]), "street": d})
				break
	return pick(cands, cfg.pocket_park_count, cfg.pocket_park_sep_lots, m.city_seed)


## PLACEMENT AUDIT of the pockets: each pocket lot holds a single-lot building of the model (the one the view leaves out), has a street lot on its `street` side, and every vertex of the lawn / tree `mesh` lies over
## a pocket lot (trees may lean `slack` lots over the edge). `to_lot(world) -> Vector2` maps a world point to lot space. Returns the violation count.
static func audit(picks: Array[Dictionary], m: CityModel, mesh: ArrayMesh, to_lot: Callable, slack: float = 0.45) -> int:
	var bad := 0
	var street := {}
	for st: Dictionary in m.streets:
		street[st["lot"]] = true
	var built := {}
	for pr: Dictionary in m.prisms:
		var cell: Rect2i = pr["cell"]
		if cell.size == Vector2i.ONE:
			built[cell.position] = true
	var lots := {}
	for pk in picks:
		var l: Vector2i = pk["lot"]
		lots[l] = true
		if not built.has(l) or not street.has(l + (pk["street"] as Vector2i)):
			bad += 1
	if mesh != null:
		var v: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for p in v:
			var lp: Vector2 = to_lot.call(p)
			var ok := false
			for dj in range(-1, 2):
				for di in range(-1, 2):
					var l2 := Vector2i(floori(lp.x) + di, floori(lp.y) + dj)
					if lots.has(l2) and lp.x > l2.x - slack and lp.x < l2.x + 1.0 + slack and lp.y > l2.y - slack and lp.y < l2.y + 1.0 + slack:
						ok = true
			if not ok:
				bad += 1
	return bad
