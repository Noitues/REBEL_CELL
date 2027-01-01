class_name CityA2Coverage
extends RefCounted
## COV1 (designer 2026-11-23, "restarting the city build with a complete city coverage, then replace areas with the pre-defined
## corporations, roads, highways, rivers, etc."): the per-lot coverage tally of a built city (`CityA2Builder.lots_for`'s result).
## Every lot of the plan rect inside the outer ring gets one reason: `built` (a surface building's record or footprint covers it) or
## the carve that leaves it empty, from the ruling's list only: a corp HQ lot, the Solace HQ park, a street (a street lot or a road
## band of the street graph), a highway / ramp / wall deck or a rail line (a lot within its class's `city_a2_corridor_m` of the
## polyline, where CityParcels drops the parcels that reach the corridor), water, a Site (a Site's lot keeps
## its gameplay place even when its building stands underground). Any other empty lot is `unexplained`: the ruling says it must not
## exist. Pure: reads the lots, the plan and the configs, draws nothing.

const BUILT := &"built"
const HQ := &"hq"
const SOLACE_PARK := &"solace_park"
const STREET := &"street"
const DECK := &"deck"
const RAIL := &"rail"
const WATER := &"water"
const SITE := &"site"
const UNEXPLAINED := &"unexplained"
## Sample points per lot side of the footprint test.
const SAMPLES := 4
## Every reason, in report order.
const REASONS: Array[StringName] = [BUILT, HQ, SOLACE_PARK, STREET, DECK, RAIL, WATER, SITE, UNEXPLAINED]


## {"reasons": {lot -> reason}, "counts": {reason -> n}, "unexplained": Array[Vector2i] (row order)} over the lots of `lots["rect"]`
## inside the outer ring. `hq_lots`: the HQ rect side (NeonCity.HQ_LOTS).
static func tally(lots: Dictionary, plan: CityPlan, hq_lots: int) -> Dictionary:
	var reasons := {}
	var counts := {}
	for r: StringName in REASONS:
		counts[r] = 0
	var unexplained: Array[Vector2i] = []
	var out := {"reasons": reasons, "counts": counts, "unexplained": unexplained}
	if plan.a2 == null or plan.terrain == null or lots.is_empty():
		return out
	var R: Rect2i = lots["rect"]
	var w := R.size.x
	var kind: PackedByteArray = lots["kind"]
	var covered := covered_lots(lots)
	var cs := CityA2Builder.pg_streets_if_built(plan)
	var corr := CityA2Corridors.lot_classes(plan, CityPlan.plan_config(), CityView3D.CONFIG, R)
	var rects := plan.hq_rects(hq_lots)
	var ras: CityA2Raster = plan.a2
	for k in kind.size():
		var l := Vector2i(R.position.x + k % w, R.position.y + k / w)
		if plan.terrain.outside_ring(l.x + 0.5, l.y + 0.5) > 0.0:
			continue
		var why := UNEXPLAINED
		var kd := kind[k]
		if covered[k] == 1:
			why = BUILT
		elif kd == CityA2Builder.K_WATER or ras.is_water(l.x, l.y):
			why = WATER
		elif kd == CityA2Builder.K_PLAZA or in_hq_rects(l, rects):
			why = HQ
		elif ras.territory(l.x, l.y) == CitySolaceDistrict.TERR:
			why = SOLACE_PARK
		elif kd == CityA2Builder.K_STREET or (cs != null and cs.class_at(l.x, l.y) < CityStreetsConfigData.NETWORK_CLASSES):
			why = STREET  # a whole street lot (a local street's band is no carve: the blocks beside it stand on the rest of the lot)
		elif corr.has(l):
			why = RAIL if corr[l] == &"rail" else DECK
		elif plan.a2_sites.has(l):
			why = SITE
		reasons[l] = why
		counts[why] = int(counts[why]) + 1
		if why == UNEXPLAINED:
			unexplained.append(l)
	return out


## The lots (1 per lot of `lots["rect"]`, row order) a surface building covers: the cell rect of every lot record that is no underground
## seat, and every lot with one of its SAMPLES x SAMPLES points in the base of a ground-standing extrusion (a lot a local street's band
## crosses keeps its centre on the road; the parcels beside the band cover its other points).
static func covered_lots(lots: Dictionary) -> PackedByteArray:
	var R: Rect2i = lots["rect"]
	var w := R.size.x
	var covered := PackedByteArray()
	covered.resize(R.size.x * R.size.y)
	for rec: Dictionary in lots["cells"]:
		if rec.has("underground"):
			continue
		var cr: Rect2i = rec["cell"]
		for j in range(cr.position.y, cr.end.y):
			for i in range(cr.position.x, cr.end.x):
				if R.has_point(Vector2i(i, j)):
					covered[(j - R.position.y) * w + (i - R.position.x)] = 1
		for e: Dictionary in rec["extrusions"]:
			if float(e["z0"]) > 0.0:
				continue
			var base: PackedVector2Array = e["base"]
			var lo := base[0]
			var hi := base[0]
			for p in base:
				lo = lo.min(p)
				hi = hi.max(p)
			for j in range(floori(lo.y), floori(hi.y) + 1):
				for i in range(floori(lo.x), floori(hi.x) + 1):
					if not R.has_point(Vector2i(i, j)):
						continue
					var k := (j - R.position.y) * w + (i - R.position.x)
					if covered[k] == 1:
						continue
					for sj in SAMPLES:
						for si in SAMPLES:
							if covered[k] == 0 and Geometry2D.is_point_in_polygon(Vector2(i + (si + 0.5) / SAMPLES, j + (sj + 0.5) / SAMPLES), base):
								covered[k] = 1
	return covered


## True when lot `l` lies in one of `rects` (CityPlan.hq_rects).
static func in_hq_rects(l: Vector2i, rects: Dictionary) -> bool:
	for id: StringName in rects:
		if (rects[id] as Rect2i).has_point(l):
			return true
	return false
