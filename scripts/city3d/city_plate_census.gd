class_name CityPlateCensus
extends RefCounted
## PG4q (the plate-parity gate, designer 11-18): a data-side census of what a cyberpunk map reads by, counted on a built `CityModel`
## and the kits' own outputs (no pixels): neon crowns, screens, blades, holos, roof logos / screens, masts, tall towers by
## whole-building height, the HQ landmarks per corp, roof props, storefront strips, exposed window units and the presence of rails,
## glow roads, parks and coast. The stack lands only when every element's stack-on count is at least a floor
## (`CityLookConfigData.floor_of`) of its stack-off count at each pose. Poses are lot rectangles: the whole city (map), a district
## square and a street square, centred on the first corp's HQ.

const POSES: Array[StringName] = [&"map", &"district", &"street"]
## Half sides (lots) of the district and street squares.
const DISTRICT_HALF := 30
const STREET_HALF := 8
## Whole-building heights (m) counted as towers.
const TOWER_MIN_M: Array[float] = [100.0, 150.0, 200.0]
## Window lattice (shader defaults, BU): the pitch of a pane column / row and the first row.
const WIN_PITCH := Vector2(1.6, 1.9)
const WIN_FIRST := 1.6


## The pose rectangle (lots) for `pose` of model `m`: the whole city (map); a square round the first corp's HQ (district); a square round the
## Site lot nearest that HQ (street: `lots["sites"]`, the lot of a street run), clipped to the city.
static func pose_rect(m: CityModel, pose: StringName, lots: Dictionary = {}) -> Rect2i:
	if pose == &"map":
		return m.cfg.city_rect
	var ids: Array = m.hqs.keys()
	IdSort.sort_ids(ids)
	var c := m.cfg.city_rect.get_center()
	if not ids.is_empty():
		c = (m.hqs[ids[0]] as Rect2i).get_center()
	if pose == &"street":
		var best := INF
		var sites: Dictionary = lots.get("sites", {})
		var keys: Array = sites.keys()
		keys.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x))
		var hq_c := c
		for s: Vector2i in keys:
			var d := Vector2(s - hq_c).length()
			if d < best:
				best = d
				c = s
	var half := DISTRICT_HALF if pose == &"district" else STREET_HALF
	return Rect2i(c - Vector2i(half, half), Vector2i(half * 2, half * 2)).intersection(m.cfg.city_rect)


## {pose: {element: int}} of `m`, with `quads` the neon plan of the whole city (`CityNeonKit.plan` over `m.prisms`, plus the masts)
## and `lots` the `CityA2Builder.lots_for` result of its seed.
static func census(m: CityModel, quads: Array[Dictionary], lots: Dictionary) -> Dictionary:
	var out := {}
	var cfg := m.cfg
	var tops := _building_tops(m)
	var ids: Array = m.hqs.keys()
	IdSort.sort_ids(ids)
	for pose: StringName in POSES:
		var r := pose_rect(m, pose, lots)
		var row := {}
		var in_pose := PackedByteArray()
		in_pose.resize(m.prisms.size())
		for n in m.prisms.size():
			var c: Rect2i = m.prisms[n]["cell"]
			in_pose[n] = 1 if r.has_point(c.position + c.size / 2) else 0
		var cats := {"crown": 0, "screen": 0, "blade": 0, "roof_logo": 0, "roof_screen": 0}
		var holo_owners := {}
		var store := 0
		var masts := 0
		var hq_neon := {}
		for q: Dictionary in quads:
			var own := int(q.get("own", -1))
			if own < 0 or in_pose[own] == 0:
				continue
			if bool(q.get("mast", false)):
				masts += 1
				continue
			var cat := String(q.get("cat", ""))
			if cats.has(cat):
				cats[cat] = int(cats[cat]) + 1
			elif cat == "holo":
				holo_owners[own] = true
			elif String(q.get("kind", "")) == "store":
				store += 1
			var terr := StringName(m.prisms[own]["terr"])
			if m.hqs.has(terr) and (m.hqs[terr] as Rect2i).grow(int(cfg.neon_hotspot_radius_lots)).has_point((m.prisms[own]["cell"] as Rect2i).get_center()):
				hq_neon[terr] = int(hq_neon.get(terr, 0)) + 1
		row[&"neon_crown"] = cats["crown"]
		row[&"neon_screen"] = cats["screen"]
		row[&"neon_blade"] = cats["blade"]
		row[&"neon_roof_logo"] = cats["roof_logo"]
		row[&"neon_roof_screen"] = cats["roof_screen"]
		row[&"neon_holo"] = holo_owners.size()
		row[&"neon_store"] = store
		row[&"masts"] = masts
		row[&"signs"] = int(cats["screen"]) + int(cats["blade"]) + int(cats["roof_logo"]) + int(cats["roof_screen"])
		for lo in TOWER_MIN_M:
			var cnt := 0
			for b: Dictionary in tops.values():
				if r.has_point(b["cell"]) and float(b["h_m"]) >= lo:
					cnt += 1
			row[StringName("towers_%dm" % int(lo))] = cnt
		for cid: StringName in ids:
			var tiers := 0
			for n in m.prisms.size():
				var pr: Dictionary = m.prisms[n]
				if bool(pr["hq"]) and StringName(pr["terr"]) == cid and in_pose[n] == 1:
					tiers += 1
			row[StringName("hq_tiers_%s" % cid)] = tiers
			row[StringName("hq_neon_%s" % cid)] = int(hq_neon.get(cid, 0))
		var idx := PackedInt32Array()
		var units := 0.0
		for n in m.prisms.size():
			if in_pose[n] == 0:
				continue
			idx.append(n)
			units += _window_units(m, n)
		var props := CityRoofProps.place(cfg, m.prisms, idx)
		var pn := 0
		for k: Variant in props:
			pn += (props[k] as Array).size()
		row[&"roof_props"] = pn
		row[&"window_units"] = int(units)
		var glow_n := 0
		var max_tr := 0.001
		for s: Dictionary in m.streets:
			max_tr = maxf(max_tr, float(s["traffic"]))
		for s: Dictionary in m.streets:
			if r.has_point(s["lot"]):
				if float(s["traffic"]) >= 0.8 * max_tr and bool(s["along_i"]) != bool(s["along_j"]):
					glow_n += 1
		row[&"glow_road_lots"] = glow_n
		var park_n := 0
		var rail_n := 0
		var kind: PackedByteArray = lots.get("kind", PackedByteArray())
		var R: Rect2i = lots.get("rect", Rect2i())
		if not kind.is_empty():
			for y in range(r.position.y, r.end.y):
				for x in range(r.position.x, r.end.x):
					if R.has_point(Vector2i(x, y)) and kind[(y - R.position.y) * R.size.x + (x - R.position.x)] == CityA2Builder.K_PARK:
						park_n += 1
		for l: Variant in (lots.get("corridor_kept", {}) as Dictionary):
			if r.has_point(l):
				rail_n += 1
		row[&"park_lots"] = park_n
		row[&"rail_lots"] = rail_n
		row[&"coast_points"] = 1 if (pose == &"map" and not CityPlan.for_seed(m.city_seed).coast.is_empty()) else 0
		out[pose] = row
	return out


## The whole-building tops: building key (S5 building id, else the lot record id) -> {"h_m": height above ground, "cell": a lot of it}.
static func _building_tops(m: CityModel) -> Dictionary:
	var out := {}
	var k_m := m.cfg.fr_m_per_bu
	for pr: Dictionary in m.prisms:
		if bool(pr["hq"]):
			continue
		var key: int = int(pr["bid"]) if int(pr.get("bid", -1)) >= 0 else -2 - int(pr["building"])
		var h := (float(pr["y0"]) - float(pr["ground"]) + float(pr["h"])) * k_m
		var c: Rect2i = pr["cell"]
		if not out.has(key) or h > float(out[key]["h_m"]):
			out[key] = {"h_m": h, "cell": c.position + c.size / 2}
	return out


## The window lattice units of the camera-facing walls (normal toward +x / +z) of prism `n`, minus a party wall's covered rows.
static func _window_units(m: CityModel, n: int) -> float:
	var pr: Dictionary = m.prisms[n]
	var poly: PackedVector2Array = pr["poly"]
	if poly.size() != 4 or float(pr["taper"]) < 0.99:
		return 0.0
	var h := float(pr["h"])
	var c := (poly[0] + poly[1] + poly[2] + poly[3]) * 0.25
	var u := 0.0
	for e in 4:
		var a := poly[e]
		var b := poly[(e + 1) % 4]
		var nrm := (b - a).orthogonal().normalized()
		if nrm.dot((a + b) * 0.5 - c) < 0.0:
			nrm = -nrm
		if nrm.x < 0.5 and nrm.y < 0.5:
			continue
		var L := a.distance_to(b)
		var nx := floorf((L - 0.6) / WIN_PITCH.x)
		var rows_total := floorf((h - WIN_FIRST) / WIN_PITCH.y)
		if nx < 1.0 or rows_total < 1.0:
			continue
		var cover := m.prism_party_fraction(n, FacadeRules.dir_of(nrm))
		u += nx * rows_total * (1.0 - cover)
	return u
