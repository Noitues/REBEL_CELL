class_name BStreetRooms
extends RefCounted
## Art (the integrated netrun street, B-106 / B-107; designer: "highlighting specific buildings, specific roads, following
## those roads and paths, a look-into the real city"): the pure maths of the netrun street's rooms on the real city. Each
## room is a box in its own building (`room_box`): a street room on its drawn building's ground-floor storefront (the wall
## that faces the room's street lot), an underground room (RC2) below grade under its open lot. The view cuts the city
## away in front of that box as seen from the street camera (CityStreetRooms, shaders/city/street_room_cut.gdshaderinc) and
## places our 3D room kit in it (StreetRoomKit, `kit_room`); the links between rooms are lines on the road that follow the
## netrun street's own lots (`link_path`). The MAINFRAME sign is the real MAINFRAME shop's, on its building only inside
## Rebel Cell territory (`mainframe_sign`). No state, no Node: the same records give the same boxes and paths.


## The box of room `rec` (a BCityMap.room_lot record) on ground `ground_y` (BU): {centre: Vector3, half: Vector3 (local x along
## the face, y up, z into the building), s: Vector2 (world x/z of local x), t: Vector2 (world x/z of local z, away from the
## street), door: Vector2 (world x/z: the middle of the room's open front), base: float, top: float, underground: bool}.
## A street room stands on its building's wall facing the room's street lot: `foot` is the drawn building's ground footprint
## (world x/z; CityModel prism "poly") on `base_y` (its "y0"); empty, the record's cell. An underground room spans its cell
## (less zr_room_side_bu a side) from depth_bu below grade up to zr_room_grade_bu under it, its front the cell edge nearest
## the street lot. Empty for an empty record. S8R: `height` > 0 (a real storey's, storey_box) stands the box from `base_y`
## exactly that tall (no sill); otherwise zr_room_floors x zr_floor_bu over a zr_room_sill_bu sill (the fallback).
static func room_box(cfg: CityConfig, rec: Dictionary, ground_y: float, foot: PackedVector2Array = PackedVector2Array(),
		base_y: float = INF, height: float = -1.0) -> Dictionary:
	if rec.is_empty():
		return {}
	var street_w: Vector3 = CityIsoCamera.lot_to_world(cfg, Vector2(rec.get("street", rec["lot"])) + Vector2(0.5, 0.5))
	var sp := Vector2(street_w.x, street_w.z)
	var ug: bool = bool(rec.get("underground", false))
	var poly: PackedVector2Array = foot if foot.size() >= 3 and not ug else cell_poly(cfg, rec["cell"])
	var face: Array = front_edge(poly, sp)
	var a: Vector2 = face[0]
	var b: Vector2 = face[1]
	var s: Vector2 = (b - a).normalized()
	var n_out: Vector2 = face[2]
	var t: Vector2 = -n_out
	var length: float = a.distance_to(b)
	var deep: float = 0.0
	for p in poly:
		deep = maxf(deep, (p - a).dot(t))
	var floor_bu: float = cfg.zr_floor_bu
	if ug:
		var depth: float = float(rec.get("depth_bu", 0.0))
		var w_u: float = maxf(length - cfg.zr_room_side_bu * 2.0, length * 0.5)
		var d_u: float = maxf(deep - cfg.zr_room_side_bu * 2.0, deep * 0.5)
		var top_u: float = ground_y - cfg.zr_room_grade_bu
		var bot_u: float = ground_y - maxf(depth, floor_bu)
		var mid_u: Vector2 = (a + b) * 0.5 + t * (cfg.zr_room_side_bu + d_u * 0.5)
		return {"centre": Vector3(mid_u.x, (top_u + bot_u) * 0.5, mid_u.y), "half": Vector3(w_u * 0.5, (top_u - bot_u) * 0.5, d_u * 0.5),
			"s": s, "t": t, "door": (a + b) * 0.5 + t * cfg.zr_room_side_bu, "base": bot_u, "top": top_u, "underground": true}
	var w: float = minf(cfg.zr_room_w_bu, length - cfg.zr_room_side_bu * 2.0)
	if w <= cfg.zr_room_side_bu:
		w = length * 0.5
	var d: float = minf(cfg.zr_room_depth_bu, deep * cfg.zr_room_depth_share)
	var h: float = cfg.zr_room_floors * floor_bu
	var y0: float = (base_y if base_y != INF else ground_y) + cfg.zr_room_sill_bu
	if height > 0.0 and base_y != INF:
		h = height
		y0 = base_y
	var mid: Vector2 = (a + b) * 0.5
	var c: Vector2 = mid + t * (cfg.zr_room_inset_bu + d * 0.5)
	return {"centre": Vector3(c.x, y0 + h * 0.5, c.y), "half": Vector3(w * 0.5, h * 0.5, d * 0.5), "s": s, "t": t,
		"door": mid, "base": y0, "top": y0 + h, "underground": false}


## RC3 (build's street run: a frontage room stands at its `storey`, always under its building's floors): record `rec` with the
## box of its room cut at storey `storey` of its building (`prisms`: the CityModel prism records standing on its cell): the
## floor `storey` x zr_floor_bu over the building's base (its lowest prism's y0), in the wall of the prism that holds that
## floor (a setback tower's upper prism), else the lowest prism's. Never moved or clamped (the rules guarantee storey < floors).
static func storey_box(cfg: CityConfig, rec: Dictionary, ground_y: float, prisms: Array[Dictionary], storey: int) -> Dictionary:
	if rec.is_empty():
		return rec
	var r: Dictionary = rec.duplicate()
	r["underground"] = false
	if prisms.is_empty():
		return with_box(cfg, r, ground_y)
	var low: Dictionary = prisms[0]
	for pr: Dictionary in prisms:
		if float(pr["y0"]) < float(low["y0"]) - 0.001:
			low = pr
	var y: float = float(low["y0"]) + float(storey) * cfg.zr_floor_bu
	var h: float = cfg.zr_room_floors * cfg.zr_floor_bu
	# S8R: the room is a real storey of its S5 unit (BCityMap's "unit" box, metres over the building's ground), scaled
	# by the drawn building's height over the unit's; no unit (golden mode): the zr_room_* / zr_floor_bu fallback above.
	var ub: Dictionary = unit_span(rec, prisms)
	var real_h: float = -1.0
	if not ub.is_empty():
		y = float(ub["base"])
		h = float(ub["top"]) - float(ub["base"])
		real_h = h
	var foot: PackedVector2Array = low["poly"]
	for pr: Dictionary in prisms:
		if float(pr["y0"]) <= y + 0.01 and float(pr["y0"]) + float(pr["h"]) >= y + h - 0.01 and float(pr["y0"]) > float(low["y0"]) + 0.001:
			foot = pr["poly"]
	return with_box(cfg, r, ground_y, foot, y, real_h)


## S8R: the world y span {base, top} (BU) of frontage room `rec`'s S5 storey (its "unit" box: z0_m / z1_m over the
## building's ground, h_m the unit's roof) on the drawn building `prisms` (CityModel prism records on its cell): the
## metres scale by the drawn height (lowest y0 to highest top) over h_m, so the storey lies inside the drawn unit.
## {} when the record has no unit (golden mode, no S5 data) or there is no prism: the caller keeps its fallback.
static func unit_span(rec: Dictionary, prisms: Array[Dictionary]) -> Dictionary:
	var u: Dictionary = rec.get("unit", {})
	if u.is_empty() or prisms.is_empty() or float(u.get("h_m", 0.0)) <= 0.0:
		return {}
	var y0: float = INF
	var y1: float = -INF
	for pr: Dictionary in prisms:
		y0 = minf(y0, float(pr["y0"]))
		y1 = maxf(y1, float(pr["y0"]) + float(pr["h"]))
	var k: float = (y1 - y0) / float(u["h_m"])
	return {"base": y0 + float(u["z0_m"]) * k, "top": y0 + float(u["z1_m"]) * k}


## Art lane A (netrun E4: rooms as full storefronts): storey_box's record with its box widened to the whole street face of
## the room's frontage lot (`rec.lot`) less zr_e_room_side_bu a side, its front on that lot face, same storey, height and
## depth. The building's own face may be narrower (a setback tower): the box then stands proud of it and the kit's walls close
## it. `face_out` (world x/z, netrun E7): when set, the front is the lot face whose outward normal is nearest that direction
## (the run street's, toward the camera), not the face toward the record's own street lot (a corner lot's cross street). Pure.
static func storefront_box(cfg: CityConfig, rec: Dictionary, ground_y: float, prisms: Array[Dictionary], storey: int,
		face_out: Vector2 = Vector2.ZERO) -> Dictionary:
	var r: Dictionary = storey_box(cfg, rec, ground_y, prisms, storey)
	var b: Dictionary = r.get("box", {}) if not r.is_empty() else {}
	if b.is_empty():
		return r
	var lot: Vector2i = rec.get("lot", Vector2i.ZERO)
	var street_w: Vector3 = CityIsoCamera.lot_to_world(cfg, Vector2(rec.get("street", lot)) + Vector2(0.5, 0.5))
	var lp: PackedVector2Array = cell_poly(cfg, Rect2i(lot, Vector2i.ONE))
	var face: Array = facing_edge(lp, face_out) if face_out != Vector2.ZERO else front_edge(lp, Vector2(street_w.x, street_w.z))
	var fa: Vector2 = face[0]
	var fb: Vector2 = face[1]
	var s: Vector2 = (fb - fa).normalized()
	var t: Vector2 = -(face[2] as Vector2)
	var h: Vector3 = b["half"]
	var hx: float = maxf(fa.distance_to(fb) * 0.5 - cfg.zr_e_room_side_bu, h.x)
	var mid: Vector2 = (fa + fb) * 0.5
	var c: Vector2 = mid + t * (cfg.zr_room_inset_bu + h.z)
	var out: Dictionary = r.duplicate()
	out["box"] = {"centre": Vector3(c.x, (b["centre"] as Vector3).y, c.y), "half": Vector3(hx, h.y, h.z), "s": s, "t": t, "door": mid,
		"base": b["base"], "top": b["top"], "underground": false}
	return out


## BASE2b: whether prism `n` of `prisms` (CityModel.prisms) is a better storefront host for the room's cell than prism `best`
## (-1: none yet). The host is the lowest prism of the cell's building; among equally low ones (a parcel-split plinth of
## several pieces, whose cell key is the lot it starts in) the piece standing most over the room's own cell, then the lower
## index. `cell_rect` is the cell's world x/z rect (`cell_rect_of`). Pure.
static func host_beats(prisms: Array[Dictionary], n: int, best: int, cell_rect: Rect2) -> bool:
	if best < 0:
		return true
	var y_n: float = float(prisms[n]["y0"])
	var y_b: float = float(prisms[best]["y0"])
	if absf(y_n - y_b) > 0.001:
		return y_n < y_b
	var o_n: float = poly_overlap(prisms[n]["poly"], cell_rect)
	var o_b: float = poly_overlap(prisms[best]["poly"], cell_rect)
	if absf(o_n - o_b) > 0.001:
		return o_n > o_b
	return n < best


## The world x/z rect of lot rect `cell`.
static func cell_rect_of(cfg: CityConfig, cell: Rect2i) -> Rect2:
	var p: PackedVector2Array = cell_poly(cfg, cell)
	var lo: Vector2 = p[0]
	var hi: Vector2 = p[0]
	for q in p:
		lo = Vector2(minf(lo.x, q.x), minf(lo.y, q.y))
		hi = Vector2(maxf(hi.x, q.x), maxf(hi.y, q.y))
	return Rect2(lo, hi - lo)


## BASE2b: host footprint `poly` cut to the room's own cell rect `r` (a parcel piece may reach past its lot: its storefront
## then stands on the part over the room's cell): Sutherland-Hodgman against the rect's four sides; no overlap keeps `poly`.
static func foot_in_cell(poly: PackedVector2Array, r: Rect2) -> PackedVector2Array:
	var cur: PackedVector2Array = poly
	for side in 4:
		var nxt := PackedVector2Array()
		for k in cur.size():
			var a: Vector2 = cur[k]
			var b: Vector2 = cur[(k + 1) % cur.size()]
			var da: float = _side_d(a, r, side)
			var db: float = _side_d(b, r, side)
			if da >= 0.0:
				nxt.append(a)
			if (da >= 0.0) != (db >= 0.0):
				nxt.append(a + (b - a) * (da / (da - db)))
		cur = nxt
		if cur.size() < 3:
			return poly
	return cur


## Signed distance of `p` inside side `side` (0 left, 1 right, 2 top, 3 bottom) of rect `r` (>= 0: inside).
static func _side_d(p: Vector2, r: Rect2, side: int) -> float:
	match side:
		0:
			return p.x - r.position.x
		1:
			return r.end.x - p.x
		2:
			return p.y - r.position.y
	return r.end.y - p.y


## The area of the bounding box of `poly` that lies over `r` (the prisms' footprints are axis-aligned boxes).
static func poly_overlap(poly: PackedVector2Array, r: Rect2) -> float:
	if poly.is_empty():
		return 0.0
	var lo: Vector2 = poly[0]
	var hi: Vector2 = poly[0]
	for q in poly:
		lo = Vector2(minf(lo.x, q.x), minf(lo.y, q.y))
		hi = Vector2(maxf(hi.x, q.x), maxf(hi.y, q.y))
	var i: Rect2 = Rect2(lo, hi - lo).intersection(r)
	return maxf(i.size.x, 0.0) * maxf(i.size.y, 0.0)


## Record `rec` with its box (`room_box`) under "box" (a copy; the rules' record is never changed).
static func with_box(cfg: CityConfig, rec: Dictionary, ground_y: float, foot: PackedVector2Array = PackedVector2Array(),
		base_y: float = INF, height: float = -1.0) -> Dictionary:
	if rec.is_empty():
		return rec
	var out: Dictionary = rec.duplicate()
	out["box"] = room_box(cfg, rec, ground_y, foot, base_y, height)
	return out


## The world x/z corners of lot rect `c` (counter-clockwise on the lot grid).
static func cell_poly(cfg: CityConfig, c: Rect2i) -> PackedVector2Array:
	var out := PackedVector2Array()
	for corner in [Vector2(c.position), Vector2(c.end.x, c.position.y), Vector2(c.end), Vector2(c.position.x, c.end.y)]:
		var w: Vector3 = CityIsoCamera.lot_to_world(cfg, corner)
		out.append(Vector2(w.x, w.z))
	return out


## The edge of polygon `poly` (world x/z) that faces point `sp` (the room's street lot): [a, b, outward normal]. Of the edges
## whose outward side holds `sp`, the one whose middle is nearest it (ties: the first edge); none: the edge facing it most.
static func front_edge(poly: PackedVector2Array, sp: Vector2) -> Array:
	var c := Vector2.ZERO
	for p in poly:
		c += p
	c /= float(maxi(poly.size(), 1))
	var best: int = -1
	var best_d: float = INF
	var most: int = 0
	var most_k: float = -INF
	for i in poly.size():
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[(i + 1) % poly.size()]
		if a.distance_squared_to(b) < 0.0001:
			continue
		var n: Vector2 = _outward(a, b, c)
		var mid: Vector2 = (a + b) * 0.5
		var k: float = n.dot((sp - mid).normalized())
		if k > most_k:
			most_k = k
			most = i
		if k > 0.0:
			var dd: float = mid.distance_squared_to(sp)
			if dd < best_d - 0.0001:
				best_d = dd
				best = i
	return _edge_out(poly, best if best >= 0 else most, c)


## Netrun E7: the edge of polygon `poly` (world x/z) whose outward normal is nearest direction `out` (ties: the first edge),
## in front_edge's form: [a, b, outward normal], a on the left of someone looking at it. Pure.
static func facing_edge(poly: PackedVector2Array, out: Vector2) -> Array:
	var c := Vector2.ZERO
	for p in poly:
		c += p
	c /= float(maxi(poly.size(), 1))
	var o: Vector2 = out.normalized()
	var best: int = 0
	var best_k: float = -INF
	for i in poly.size():
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[(i + 1) % poly.size()]
		if a.distance_squared_to(b) < 0.0001:
			continue
		var k: float = _outward(a, b, c).dot(o)
		if k > best_k + 0.0001:
			best_k = k
			best = i
	return _edge_out(poly, best, c)


## Edge `e` of `poly` (centroid `c`) as [a, b, outward normal]: the face reads left to right from outside (a on the left).
static func _edge_out(poly: PackedVector2Array, e: int, c: Vector2) -> Array:
	var ea: Vector2 = poly[e]
	var eb: Vector2 = poly[(e + 1) % poly.size()]
	var no: Vector2 = _outward(ea, eb, c)
	if (eb - ea).cross(no) > 0.0:
		var tmp: Vector2 = ea
		ea = eb
		eb = tmp
	return [ea, eb, no]


static func _outward(a: Vector2, b: Vector2, c: Vector2) -> Vector2:
	var n := Vector2(b.y - a.y, a.x - b.x).normalized()
	return n if n.dot((a + b) * 0.5 - c) >= 0.0 else -n


## The 8 world corners of box `box` (room_box).
static func corners(box: Dictionary) -> Array[Vector3]:
	var out: Array[Vector3] = []
	if box.is_empty():
		return out
	var c: Vector3 = box["centre"]
	var h: Vector3 = box["half"]
	var s: Vector2 = box["s"]
	var t: Vector2 = box["t"]
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				var q: Vector2 = Vector2(c.x, c.z) + s * (h.x * sx) + t * (h.z * sz)
				out.append(Vector3(q.x, c.y + h.y * sy, q.y))
	return out


## The 4 world corners of box `box`'s open front (the face toward the camera, -t): bottom left, bottom right, top left, top
## right along s. [] for an empty box.
static func front_face(box: Dictionary) -> Array[Vector3]:
	var out: Array[Vector3] = []
	if box.is_empty():
		return out
	var c: Vector3 = box["centre"]
	var h: Vector3 = box["half"]
	var s: Vector2 = box["s"]
	var t: Vector2 = box["t"]
	var f: Vector2 = Vector2(c.x, c.z) - t * h.z
	for sy in [-1.0, 1.0]:
		for sx in [-1.0, 1.0]:
			var q: Vector2 = f + s * (h.x * sx)
			out.append(Vector3(q.x, c.y + h.y * sy, q.y))
	return out


## True when world point `w` lies inside box `box` (grown `pad` BU).
static func box_has(box: Dictionary, w: Vector3, pad: float = 0.0) -> bool:
	if box.is_empty():
		return false
	var c: Vector3 = box["centre"]
	var h: Vector3 = box["half"]
	var d := Vector2(w.x - c.x, w.z - c.z)
	return absf(d.dot(box["s"])) <= h.x + pad and absf(d.dot(box["t"])) <= h.z + pad and absf(w.y - c.y) <= h.y + pad


## The street room's cut as the shader makes it (street_room_cut.gdshaderinc, the face test: a negative reach): true when world
## point `w` (a pixel of the city) lies in box `box`'s front face rectangle, from the box's back to `reach` BU in front of its
## face. Its own storefront wall goes; the floors above, the side walls and every other building stay.
static func face_cut(box: Dictionary, w: Vector3, reach: float) -> bool:
	if box.is_empty():
		return false
	var c: Vector3 = box["centre"]
	var h: Vector3 = box["half"]
	var d := Vector2(w.x - c.x, w.z - c.z)
	var z: float = d.dot(box["t"])
	return absf(d.dot(box["s"])) <= h.x and absf(w.y - c.y) <= h.y and z <= h.z and z >= -h.z - reach


## The room kit's derive record (StreetRoomKit.frame_of: plan x = world x, plan y = -world z, z = height) of box `box`: the
## open front on the box's street face, the back wall at its far side, `kit_h` BU tall from the box's base (0: the whole box).
static func kit_room(box: Dictionary, kit_h: float = 0.0) -> Dictionary:
	var c: Vector3 = box["centre"]
	var h: Vector3 = box["half"]
	var s: Vector2 = box["s"]
	var t: Vector2 = box["t"]
	var z0: float = float(box["base"])
	var z1: float = minf(z0 + kit_h, float(box["top"])) if kit_h > 0.0 else float(box["top"])
	var cc := Vector2(c.x, c.z)
	var f0: Vector2 = cc - t * h.z - s * h.x
	var f1: Vector2 = cc - t * h.z + s * h.x
	var b0: Vector2 = cc + t * h.z - s * h.x
	var b1: Vector2 = cc + t * h.z + s * h.x
	var plan := func(p: Vector2, z: float) -> Array: return [p.x, -p.y, z]
	return {"front": [plan.call(f0, z0), plan.call(f1, z0), plan.call(f1, z1), plan.call(f0, z1)],
		"back": [plan.call(b0, z0), plan.call(b1, z0), plan.call(b1, z1), plan.call(b0, z1)], "ground_z": 0.0}


## The room kit kind of a street node type (StreetRoomKit.KINDS; the v5 T2 mapping: fight ROUTER, elite ELITE ROUTER, event
## TERMINAL, shop MAINFRAME, rack the server room; lane A pass 4: the boss, the BLOCK SERVER, its bio lab).
static func kit_kind(node_type: String) -> String:
	match node_type:
		StreetNodeState.T_FIGHT, StreetNodeState.T_ELITE:
			return "router"
		StreetNodeState.T_EVENT:
			return "terminal"
		StreetNodeState.T_SHOP:
			return "mainframe"
		StreetNodeState.T_BOSS:
			return "bio_lab"
	return "server_rack"


## B-107: the MAINFRAME sign hangs on a MAINFRAME room's building only inside Rebel Cell territory (`terr`, the city territory of
## the room's building, against `home`, b_city_config.home_territory); elsewhere the shop keeps its 3D room and no sign.
static func mainframe_sign(node_type: String, terr: StringName, home: StringName) -> bool:
	return node_type == StreetNodeState.T_SHOP and terr != &"" and terr == home


## The point (world x/z) where a link leaves room `rec`'s door (its box's open front; the record's lot centre without a box).
static func door_of(cfg: CityConfig, rec: Dictionary) -> Vector2:
	var box: Dictionary = rec.get("box", {})
	if not box.is_empty():
		return box["door"]
	var w: Vector3 = CityIsoCamera.lot_to_world(cfg, rec["pos"])
	return Vector2(w.x, w.z)


## The link from room `a` to room `b` (BCityMap.room_lot records with their boxes) as a line on the road (world points,
## `lift` BU over `ground(lot) -> float`): out of a's door onto its street lot, along the netrun street `poly` (lot centres)
## from a's lot to b's, `lane` BU across the road (its own lane beside its siblings), onto b's street lot and into b's door.
## `a` empty: from the street's start (the entry). Consecutive duplicates dropped.
static func link_path(cfg: CityConfig, poly: PackedVector2Array, a: Dictionary, b: Dictionary, ground: Callable, lift: float,
		lane: float = 0.0) -> PackedVector3Array:
	var out := PackedVector3Array()
	if poly.is_empty() or b.is_empty():
		return out
	var ia: int = int(a.get("along", 0)) if not a.is_empty() else 0
	var ib: int = int(b.get("along", 0))
	ia = clampi(ia, 0, poly.size() - 1)
	ib = clampi(ib, 0, poly.size() - 1)
	var street: Array[Vector2] = []
	var step: int = 1 if ib >= ia else -1
	var i: int = ia
	while true:
		street.append(poly[i])
		if i == ib:
			break
		i += step
	var lots: Array[Vector2] = []
	for k in street.size():
		lots.append(street[k] + _lane_off(street, k) * (lane / cfg.lot_bu))
	var at := func(lot: Vector2) -> Vector3:
		return CityIsoCamera.lot_to_world(cfg, lot, (float(ground.call(lot)) if ground.is_valid() else 0.0) + lift)
	if not a.is_empty():
		var da: Vector2 = door_of(cfg, a)
		out.append(_on(cfg, da, ground, lift))
	for lp in lots:
		out.append(at.call(lp))
	var db: Vector2 = door_of(cfg, b)
	out.append(_on(cfg, db, ground, lift))
	var dedup := PackedVector3Array()
	for p in out:
		if dedup.is_empty() or dedup[dedup.size() - 1].distance_to(p) > 0.01:
			dedup.append(p)
	return dedup


## The route between two street rooms as the plate draws it (golden_plates/hq_rebel_cell_decision: lit stairs and walkways on the
## frontage, not lines on the road): a gallery `zr_walk_off_bu` out from the facade at room A's floor, along the frontage toward B,
## then a stair at `zr_stair_deg` to B's floor and on to B's door. World points (the deck's centre line), from A's door to B's door;
## empty when either box is missing. Pure: the same boxes give the same path.
static func walk_path(cfg: CityConfig, a: Dictionary, b: Dictionary) -> PackedVector3Array:
	var out := PackedVector3Array()
	if a.is_empty() or b.is_empty():
		return out
	var fa: Vector2 = _front_of(a, cfg.zr_walk_off_bu)
	var fb: Vector2 = _front_of(b, cfg.zr_walk_off_bu)
	var ya: float = float(a["base"]) + cfg.zr_room_sill_bu * 0.0
	var yb: float = float(b["base"])
	var s: Vector2 = a["s"]
	var da: float = fa.dot(s)
	var db: float = fb.dot(s)
	var span: float = db - da
	var rise: float = yb - ya
	var run: float = minf(absf(rise) / tan(deg_to_rad(cfg.zr_stair_deg)), absf(span) * cfg.zr_stair_span_k)
	var k0: float = clampf(1.0 - run / maxf(absf(span), 0.001), 0.0, 1.0)
	out.append(Vector3(fa.x, ya, fa.y))
	var m: Vector2 = fa.lerp(fb, k0)
	out.append(Vector3(m.x, ya, m.y))
	out.append(Vector3(fb.x, yb, fb.y))
	return out


## The shop band of the frontage (the plate's continuous lit storefronts at street level): for each frontage building of `fronts`
## ({key: int (prism key), poly: PackedVector2Array (its ground footprint, world x/z), base: float (its y0), street: Vector2 (world
## x/z of its street lot's centre)}) the storefront on its wall facing the street: {a, b: Vector2 (world x/z ends, read left to right
## from the street, less zr_sb_side_bu a side), n: Vector2 (unit, out toward the street), base: float, col: int (index into
## zr_sb_cols by the building's key and bay), key: int (the building's), bay / bays: int (the bay's index, the face's count),
## sign_key: int (its signs' pick)}, one per bay of about zr_sb_bay_bu. Faces shorter than zr_sb_min_bu are left out. Pure.
static func shop_fronts(cfg: CityConfig, fronts: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for f: Dictionary in fronts:
		var poly: PackedVector2Array = f["poly"]
		if poly.size() < 3 or cfg.zr_sb_cols.is_empty():
			continue
		var e: Array = front_edge(poly, f["street"])
		var a: Vector2 = e[0]
		var b: Vector2 = e[1]
		var s: Vector2 = (b - a).normalized()
		var length: float = a.distance_to(b) - cfg.zr_sb_side_bu * 2.0
		if length < cfg.zr_sb_min_bu:
			continue
		# pass 2 (the plate's storefront band is dense): the face split into bays about zr_sb_bay_bu wide, zr_sb_bay_gap_bu apart
		# (none under zr_sb_min_bu), each its own shop: colour and sign by the building's key and the bay's index
		var bay: float = maxf(cfg.zr_sb_bay_bu, cfg.zr_sb_min_bu)
		var gap: float = cfg.zr_sb_bay_gap_bu
		var nb: int = maxi(1, floori((length + gap) / (bay + gap))) if cfg.zr_sb_bay_bu > 0.0 else 1
		var bw: float = (length - gap * float(nb - 1)) / float(nb)
		var a0: Vector2 = a + s * cfg.zr_sb_side_bu
		var key: int = int(f["key"])
		for i in nb:
			var p0: Vector2 = a0 + s * ((bw + gap) * float(i))
			out.append({"a": p0, "b": p0 + s * bw, "n": e[2], "base": float(f["base"]),
				"col": posmod(key * 7919 + 13 + i * cfg.zr_sb_bay_col_step, cfg.zr_sb_cols.size()), "key": key, "bay": i, "bays": nb,
				"sign_key": key * cfg.zr_sb_bay_key_k + i, "infill": bool(f.get("infill", false))})
	return out


## The point `off` BU out from the middle of box `box`'s open front (world x/z).
static func _front_of(box: Dictionary, off: float) -> Vector2:
	var c: Vector3 = box["centre"]
	var t: Vector2 = box["t"]
	var hz: float = (box["half"] as Vector3).z
	return Vector2(c.x, c.z) - t * (hz + off)


## The unit across-the-road direction (lots) at point k of the street run `pts` (left of the direction of travel).
static func _lane_off(pts: Array[Vector2], k: int) -> Vector2:
	if pts.size() < 2:
		return Vector2.ZERO
	var d: Vector2 = pts[mini(k + 1, pts.size() - 1)] - pts[maxi(k - 1, 0)]
	if d.length() < 0.0001:
		return Vector2.ZERO
	d = d.normalized()
	return Vector2(-d.y, d.x)


static func _on(cfg: CityConfig, xz: Vector2, ground: Callable, lift: float) -> Vector3:
	var lot: Vector2 = CityIsoCamera.world_to_lot(cfg, Vector3(xz.x, 0.0, xz.y))
	return Vector3(xz.x, (float(ground.call(lot)) if ground.is_valid() else 0.0) + lift, xz.y)
