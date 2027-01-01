class_name NetrunLotMarks
extends RefCounted
## PZ2F (PZ2 plan S7; designer 2026-11-28 item 1: park, the walls dissolve, "draw the pencil"; NB1W 2.1: the pen stops at the
## room's drawn outline): the camera projector that feeds NetrunN3dMarks over the netrun lot's 3D rooms. Every point is a
## stage point (m) of the lot's frame (NetrunLotFrame.to_world -> world BU) put on screen by `px` (the street view's
## projection: the city camera's unproject_position, or CityIsoCamera.project headless), so the pen, the outlines, the
## stickers and the hover / click rects all come from the one projection, laid again on every camera move. Pure (given `px`).


## PZ2F (S6): each room's rank along street `s` for the walls' stagger (id -> its layer / the last layer: the street's start
## 0, its boss 1). Pure.
static func ranks_of(s: StreetState) -> Dictionary:
	var out: Dictionary = {}
	var n: int = s.layers.size()
	for li in n:
		for nd: Variant in s.layers[li]:
			out[(nd as StreetNodeState).id] = float(li) / float(maxi(n - 1, 1))
	return out


## The px rect of room face `r` (stage m rect, x right, y up) on the plane z `z` of `frame`, through `px` (world -> px,
## Vector2.INF behind the eye): the bounds of its four projected corners; {} (no area) when a corner is behind the eye.
static func face_rect(frame: NetrunLotFrame, r: Rect2, z: float, px: Callable) -> Rect2:
	var q: PackedVector2Array = face_quad(frame, r, z, px)
	if q.size() != 4:
		return Rect2()
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p: Vector2 in q:
		lo = lo.min(p)
		hi = hi.max(p)
	return Rect2(lo, hi - lo)


## The four projected corners of face `r` on z `z` (bottom-left, bottom-right, top-right, top-left); short when one is behind
## the eye.
static func face_quad(frame: NetrunLotFrame, r: Rect2, z: float, px: Callable) -> PackedVector2Array:
	var q := PackedVector2Array()
	for c: Vector2 in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
		var p: Vector2 = px.call(frame.to_world(Vector3(c.x, c.y, z)))
		if p == Vector2.INF:
			return PackedVector2Array()
		q.append(p)
	return q


## The z (stage m) of room `r`'s open face: the facade line above grade, the section plane (cut_z) under it.
static func face_z(dims: Dictionary, r: Dictionary) -> float:
	return 0.0 if bool(r.get("up", false)) else float(dims.get("cut_z", 10.0))


## The marks of street `s` over the lot: {"routes": [{state, pts (px)}], "outlines": [{state, rect}], "tags": [...], "rooms":
## Array[Rect2]} for NetrunN3dMarks.lay. `slice`: the lot's slice (its rooms, stage m); `dims`: the kit's dims (cut_z, tags,
## bridge.route_lift_m); `gap_m`: the bridge's gap (m) a leg between two stacked rooms steps out into; `rects`: the rooms'
## px rects (the view's hover / click rects: each outline is its room's rect); `screen`: the overlay's px rect. Legs join the
## open rooms (BStreetStage.e_cut_set) by the bridge's leg geometry, each by the street's state now; YOU on the current
## room, a pick sticker "NAME" on each next room (NetrunB4Marks.pick_numbers), in frame by half its rect.
static func lay_of(s: StreetState, slice: Dictionary, dims: Dictionary, gap_m: float, frame: NetrunLotFrame, px: Callable,
		rects: Dictionary, screen: Rect2) -> Dictionary:
	var states: Dictionary = NetrunLotSlice.room_states(s)
	var room_m: Dictionary = {}
	for r: Dictionary in slice.get("rooms", []):
		room_m[int(r["id"])] = Rect2(float(r["x0"]), float(r["y0"]), float(r["x1"]) - float(r["x0"]), float(r["y1"]) - float(r["y0"]))
	var lift: float = float((dims.get("bridge", {}) as Dictionary).get("route_lift_m", 0.3))
	var zc: float = float(dims.get("cut_z", 10.0))
	var routes: Array = []
	var open_ids: Array[int] = BStreetStage.e_cut_set(s)
	for nd in s.nodes():
		if not room_m.has(nd.id) or not open_ids.has(nd.id):
			continue
		var outs: Array = nd.links.duplicate()
		IdSort.sort_ids(outs)
		for l: Variant in outs:
			var b: int = int(l)
			if not room_m.has(b) or not open_ids.has(b):
				continue
			var sa: Dictionary = states.get(nd.id, {})
			var sb: Dictionary = states.get(b, {})
			var st: String = NetrunDioramaBridge._leg_state(String(sa.get("state", "ahead")), String(sb.get("state", "ahead")),
				bool(sa.get("cut", false)) or bool(sb.get("cut", false)))
			var leg: Dictionary = NetrunDioramaBridge._leg(room_m[nd.id], room_m[b], lift, zc, gap_m, {}, {})
			var pts := PackedVector2Array()
			for p3: Vector3 in leg["pts"]:
				var p: Vector2 = px.call(frame.to_world(p3))
				if p == Vector2.INF:
					pts = PackedVector2Array()
					break
				pts.append(p)
			if pts.size() >= 2:
				routes.append({"state": st, "pts": pts, "a": nd.id, "b": b})
	var outlines: Array = []
	var tags: Array = []
	var room_rects: Array[Rect2] = []
	var nums: Dictionary = NetrunB4Marks.pick_numbers(s)
	var tg: Dictionary = dims.get("tags", {})
	var ids: Array = rects.keys()
	IdSort.sort_ids(ids)
	for id: Variant in ids:
		var pr: Rect2 = rects[id]
		if not pr.has_area():
			continue
		room_rects.append(pr)
		var row: Dictionary = (states.get(int(id), {}) as Dictionary).duplicate()
		if screen.intersects(pr):  # PTN1 NR19: every room outlined by its state
			outlines.append({"state": NetrunLayerStack._outline_state(row), "rect": pr, "id": int(id)})
		var t: Dictionary = {}
		match String(row.get("state", "")):
			"current":
				t = (tg.get("you", {}) as Dictionary).duplicate()
				t["kind"] = "you"
			"next":
				if int(nums.get(int(id), 0)) > 0:
					t = (tg.get("pick", {}) as Dictionary).duplicate()
					t["kind"] = "pick"
					t["number"] = int(nums[int(id)])
					t["text"] = String(row.get("name", "")).to_upper()
		if t.is_empty() or screen.intersection(pr).get_area() < pr.get_area() * 0.5:
			continue
		t["room"] = pr
		t["id"] = int(id)
		t["at"] = Vector2(pr.position.x + pr.size.x * float(t.get("ax", 0.0)), pr.position.y + pr.size.y * float(t.get("ay", 0.0)))
		tags.append(t)
	return {"routes": routes, "outlines": outlines, "tags": tags, "rooms": room_rects}
