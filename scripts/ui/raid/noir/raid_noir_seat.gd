class_name RaidNoirSeat
extends RefCounted
## A-196 raid noir stage (integration): what the raid view hands its noir stage, read from the real raid (never
## writes): the route's legs as lot walks with their ink (the destination stop's role: TARGET gold, THEN pink,
## END HQ purple) and strength (into the stop fought: full; walked: dim; later: between), the stop buildings as lit
## nodes in their role's ink, the focus (the stop fought's board) and the stage camera at the N5 pose. Pure helpers
## over the view's own seams (RaidLookSkin.stop_cell / leg lots / compact route, BRaidView.target_lot).

## Lots looked back along a leg for its incoming direction.
const IN_BACK_LOTS := 14
## Rings of lots searched round a stop's lot for its building.
const NODE_SEARCH := 6


## The ink of a route role (RaidStopMarks.TARGET / THEN / END).
static func role_ink(role: String) -> Color:
	match role:
		RaidStopMarks.TARGET:
			return Palette.NOIR_LEG_TARGET
		RaidStopMarks.END:
			return Palette.NOIR_LEG_END
	return Palette.NOIR_LEG_THEN


## The role stop `i` plays now, with the stop fought at `cur` among `n` stops (the stop strip's words,
## BRaidMoments.ribbon_role): the stop fought is the TARGET (our HQ, END), a later stop THEN, the last END; a stop
## already passed "" (walked). Pure.
static func live_role(i: int, cur: int, n: int, hq: bool) -> String:
	if i < cur:
		return ""
	if hq or i == n - 1:
		return RaidStopMarks.END
	return RaidStopMarks.TARGET if i == cur else RaidStopMarks.THEN


## The route of view `v` for the stage: {legs: [{lots, ink, k, kind}], nodes: [{cell, ink, id}], stops, cur,
## in_dir (lot-space unit vector the leg into the stop fought arrives along; ZERO when none)}.
static func route(v: BRaidView) -> Dictionary:
	var lk: RaidNoirStageLook = RaidNoirStageLook.shared()
	var sk: RaidLookSkin = v.look_skin()
	var b: Dictionary = v.gs.raid.route_banner() if v.gs.raid != null else {}
	var out: Dictionary = {"legs": [], "nodes": [], "stops": [], "cur": -1, "in_dir": Vector2.ZERO}
	if b.is_empty():
		return out
	var sp: String = v.step()
	var st: Array[Dictionary] = RaidStopMarks.stops(b, sp, false)
	var cur: int = int(b.get("stop", 1)) - 1
	for s in st:
		s["live"] = live_role(int(s["i"]), cur, st.size(), bool(s["hq"]))
	out["stops"] = st
	out["cur"] = cur
	var cells: Array[Rect2i] = []
	for s in st:
		cells.append(sk.stop_cell(String(s["id"]), int(s["i"]) == cur))
	var legs: Array = []
	# the corp's approach to the first stop (its HQ door to the TARGET) and our end past the HQ stop, along the real
	# streets (RaidLookSkin.noir_end_walks: [corp walk, home walk] on a compact raid)
	var ends: Array[PackedVector2Array] = sk.noir_end_walks()
	if not ends.is_empty() and ends[0].size() > 1:
		legs.append({"lots": ends[0], "ink": role_ink(RaidStopMarks.TARGET), "k": _k(lk, 0, cur), "kind": "target" if cur == 0 else "walked", "to": 0})
	for lg in RaidStopMarks.legs(st):
		var fi: int = int(lg["from"])
		var ti: int = int(lg["to"])
		if not cells[fi].has_area() or not cells[ti].has_area():
			continue
		var lots: PackedVector2Array = sk._leg_lots(String(st[fi]["id"]), String(st[ti]["id"]), cells[fi], cells[ti])
		var role: String = String(st[ti]["live"])
		var kind: String = {RaidStopMarks.TARGET: "target", RaidStopMarks.THEN: "then", RaidStopMarks.END: "end"}.get(role, "walked")
		legs.append({"lots": lots, "ink": role_ink(role) if role != "" else Palette.NOIR_STRAND_MID, "k": _k(lk, ti, cur), "kind": kind, "to": ti})
	if ends.size() > 1 and ends[1].size() > 1:
		legs.append({"lots": ends[1], "ink": role_ink(RaidStopMarks.END), "k": float(lk.leg_k.get("end", 0.6)), "kind": "end", "to": -1})
	for lg1: Dictionary in legs:
		lg1["active"] = int(lg1["to"]) == cur
	out["legs"] = legs
	# the leg into the stop fought, for the camera's yaw
	var into: PackedVector2Array = PackedVector2Array()
	for lg2: Dictionary in legs:
		if int(lg2["to"]) == cur:
			into = lg2["lots"]
	if into.size() > 1:
		var e: Vector2 = into[into.size() - 1]
		var s0: Vector2 = into[maxi(0, into.size() - 1 - IN_BACK_LOTS)]
		if e != s0:
			out["in_dir"] = (e - s0).normalized()
	var nodes: Array = []
	var m: BCityMap = v.gs.city
	for i in st.size():
		if m == null or not cells[i].has_area():
			continue
		var cell: Rect2i = node_cell(m, String(st[i]["id"]), cells[i])
		if cell.has_area():
			var lr: String = String(st[i]["live"])
			# a passed stop: dark when the corp took it, cyan when we held it
			var lost: bool = lr == "" and RaidStopMarks.label(st[i]) == RaidStopMarks.FELL
			nodes.append({"cell": cell, "ink": role_ink(lr) if lr != "" else (Palette.NOIR_NODE_LOST if lost else Palette.NOIR_NODE_CYAN),
				"id": String(st[i]["id"]), "lost": lost})
	# int19: our other stash sites (not on the route) stand lit too, so every site on screen carries its tag
	if m != null:
		var on_route: Dictionary = {}
		for s2 in st:
			on_route[String(s2["id"])] = true
		var lots: Dictionary = sk.compact_route().get("lots", {})
		for site: Dictionary in v.gs.c.sites:
			var sid: String = String(site.get("id", ""))
			# only a site the compact raid seats near the route (the map elsewhere is not the raid's ground)
			if sid == "" or on_route.has(sid) or not lots.has(sid):
				continue
			var sp2: Dictionary = m.site_place(sid)
			if sp2.is_empty():
				continue
			var sz2: Vector2i = (sp2["cell"] as Rect2i).size
			var at2 := Rect2i(Vector2i(lots[sid]) - sz2 / 2, sz2)
			var cell2: Rect2i = node_cell(m, sid, at2)
			if cell2.has_area():
				nodes.append({"cell": cell2, "ink": Palette.NOIR_NODE_CYAN, "id": sid})
	out["nodes"] = nodes
	return out


## A-196 blend: the camera `e` (0..1) of the way from `a` to `b`: yaw the short way, pitch, target, width (by its
## log) and lens; an orthographic end is reached as a perspective of `fov_min` degrees. Pure.
static func cam_lerp(a: CityIsoCamera, b: CityIsoCamera, e: float, fov_min: float) -> CityIsoCamera:
	var c: CityIsoCamera = b.copy()
	c.yaw_deg = a.yaw_deg + wrapf(b.yaw_deg - a.yaw_deg, -180.0, 180.0) * e
	c.pitch_deg = lerpf(a.pitch_deg, b.pitch_deg, e)
	c.target = a.target.lerp(b.target, e)
	c.ortho = exp(lerpf(log(maxf(a.ortho, 0.001)), log(maxf(b.ortho, 0.001)), e))
	c.fov_deg = lerpf(a.fov_deg if a.perspective() else fov_min, b.fov_deg if b.perspective() else fov_min, e)
	c.shift_y = lerpf(a.shift_y if a.perspective() else 0.0, b.shift_y if b.perspective() else 0.0, e)
	c.near_bu = maxf(a.near_bu, b.near_bu)
	return c


static func _k(lk: RaidNoirStageLook, to_i: int, cur: int) -> float:
	if to_i == cur:
		return float(lk.leg_k.get("next", 1.0))
	if to_i < cur:
		return float(lk.leg_k.get("walked", 0.25))
	return float(lk.leg_k.get("later", 0.8))


## The building cell a stop stands in: its site's own cell when that touches the stop's lot rect `at` (a compact
## raid seats the stop at its door), else the tallest drawn building cell round `at` (nearest ring first, then by
## index); an empty rect when none.
static func node_cell(m: BCityMap, id: String, at: Rect2i) -> Rect2i:
	var own: Dictionary = m.place_at(0, m.our_row) if id == RaidRoute.HQ else m.site_place(id)
	if not own.is_empty() and (own["cell"] as Rect2i).has_area() and (own["cell"] as Rect2i).grow(1).intersects(at):
		return own["cell"]
	var mid := Rect2i(at.position + at.size / 2, Vector2i.ONE)
	for r in range(1, NODE_SEARCH + 1):
		var best: int = -1
		var top: float = -1.0
		var g: Rect2i = mid.grow(r)
		for j in range(g.position.y, g.end.y):
			for i in range(g.position.x, g.end.x):
				var k: int = m.cell_index_at(Vector2i(i, j))
				if k < 0 or (k < m.tops.size() and m.tops[k] <= 0.0):
					continue
				var t: float = m.tops[k] if k < m.tops.size() else 0.0
				if t > top or (t == top and k < best):
					top = t
					best = k
		if best >= 0:
			return m.cells[best]
	return Rect2i()


## The stage camera (perspective, N5's lens, pitch and distance) on lot point `focus` for a picture `size` px: its
## yaw fixed, or (RaidNoirStageLook auto_yaw) the one that brings the leg into the stop fought in from the screen
## angle `in_from_deg`; the stop shifted on screen by `focus_shift`.
static func camera(cfg: CityConfig, lk: RaidNoirStageLook, focus: Vector2, in_dir: Vector2, size: Vector2) -> CityIsoCamera:
	var cam := CityIsoCamera.new()
	cam.viewport = size
	cam.fov_deg = lk.fov_deg
	cam.pitch_deg = lk.pitch_deg
	cam.yaw_deg = lk.yaw_deg
	if lk.auto_yaw and in_dir != Vector2.ZERO:
		cam.yaw_deg = best_yaw(-in_dir, lk.in_from_deg, lk.yaw_step_deg)
	var dist: float = lk.bu(lk.dist_m)
	cam.ortho = 2.0 * dist * tan(deg_to_rad(lk.fov_deg) * 0.5)
	cam.distance = dist
	var w: Vector3 = CityIsoCamera.lot_to_world(cfg, focus)
	var fh := Vector3(cam.forward().x, 0.0, cam.forward().z).normalized()
	var aspect: float = size.y / maxf(size.x, 1.0)
	cam.target = w - cam.right() * lk.focus_shift.x * cam.ortho - fh * lk.focus_shift.y * cam.ortho * aspect / maxf(sin(deg_to_rad(lk.pitch_deg)), 0.1)
	cam.near_bu = lk.bu(lk.near_m)
	return cam


## The yaw (degrees, `step` apart from 0) under which ground direction `from_dir` (lot space, pointing from the stop
## back along the incoming leg) shows on screen at angle `want_deg` (0 = right, 90 = up, counter-clockwise). Pure.
static func best_yaw(from_dir: Vector2, want_deg: float, step: float) -> float:
	var want: Vector2 = Vector2.from_angle(deg_to_rad(want_deg))
	var best: float = 0.0
	var best_d: float = -INF
	var y: float = 0.0
	while y < 360.0:
		var yr: float = deg_to_rad(y)
		# screen right = (sin yaw, cos yaw), screen up on the ground = (cos yaw, -sin yaw) (CityIsoCamera)
		var sx: float = from_dir.x * sin(yr) + from_dir.y * cos(yr)
		var sy: float = from_dir.x * cos(yr) - from_dir.y * sin(yr)
		var d: float = Vector2(sx, sy).normalized().dot(want)
		if d > best_d + 0.000001:
			best_d = d
			best = y
		y += maxf(step, 0.1)
	return best
