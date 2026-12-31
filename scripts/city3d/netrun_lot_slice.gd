class_name NetrunLotSlice
extends RefCounted
## PZ2 S1 (designer 2026-11-28, option c: the netrun diorama built on the real lot): the diorama's slice
## (NetrunDioramaBridge.slice_from) fed from the REAL street instead of the composer's invented frontage: the run's frontage
## buildings are the city's own prisms on the frontage lots (each building's street-facing front edge, BStreetRooms.front_edge,
## gives its span along the street; its tallest prism its storeys, capped at zr_pz2_storeys), and every room stands where
## the city put it (BStreetStage.plate_room: a frontage room cut at its storey in its building, an underground room in its
## section slot). The rooms and buildings go in as the composer's px records, so the bridge's own passes (room looks,
## stairwells and shafts, strata, infill, street dressing, wear, under dressing, the PLU1 depth lanes) run unchanged.
## Stage x by NetrunLotFrame (the run's frontage, left to right facing it), y from each lot's own curb grade. Pure.


## The slice of street run `run` (BCityMap.street_run) of street `s` on model `m`: {"slice" (the bridge's slice), "frame"
## (NetrunLotFrame), "hide" (Array[int]: the frontage prisms the slice replaces), "expect" (room id -> Rect2 stage m, x
## right, y up: the kit room on the real room's centre and floor), "res", "inp" (the bridge's input), "cap_m" (the kit
## buildings' highest top, m), "off" (the rooms the city seats off the frame: the site's own far building)}. `recs`: node id -> room record
## (BCityMap.room_lot); `plan`: the run's PG8a plan ({}: none); `seed`: the city seed. {} for an empty run.
static func from_run(cfg: CityConfig, kit: NetrunKitDef, def3d: NetrunKit3dDef, run: Dictionary, s: StreetState, recs: Dictionary,
		m: CityModel, seed: int, plan: Dictionary = {}) -> Dictionary:
	var cells: Array = run.get("cells", [])
	if cells.is_empty() or s == null:
		return {}
	var ppm: float = maxf(kit.px_per_m, 0.001)
	var gf: float = float(def3d.dims.get("ground_floor_m", 3.8))
	var sm: float = float(def3d.dims.get("storey_m", 3.2))
	var cap: int = maxi(cfg.zr_pz2_storeys, 2)
	var f0: NetrunLotFrame = NetrunLotFrame.of_run(cfg, run, NAN, NAN, cfg.zr_pz2_pad_lots)
	var ground := func(lot: Vector2) -> float: return m.ground_at(lot) if m != null else 0.0
	var grades: PackedFloat32Array = (run.get("section", {}) as Dictionary).get("grade_bu", PackedFloat32Array())
	# ---- the frontage buildings: one per building id, from its prisms on the frontage lots
	var fr: Array = run.get("frontage", [])
	var kb: Array[Dictionary] = NetrunKitBuildings.of_run(cfg, run, seed)
	var groups: Dictionary = {}  # bid -> {x0, x1, top, grade, i, prisms: [], face: [] (facade offsets, BU)}
	var order: Array[String] = []
	for i in fr.size():
		var fe: Dictionary = fr[i]
		var bid: String = String(fe.get("bid", ""))
		if bid == "" or m == null:
			continue
		var lot: Vector2i = fe["lot"]
		var sp3: Vector3 = CityIsoCamera.lot_to_world(cfg, Vector2(cells[i]) + Vector2(0.5, 0.5))
		var sp := Vector2(sp3.x, sp3.z)
		for n: int in CityNetrunPlate.prisms_on(m, Rect2i(lot, Vector2i.ONE)):
			var pr: Dictionary = m.prisms[n]
			var pb: String = str(pr.get("bid", bid))
			if not groups.has(pb):
				groups[pb] = {"x0": INF, "x1": -INF, "top": -INF, "grade": float(fe.get("ground_z_bu", 0.0)), "i": i, "prisms": [], "face": []}
				order.append(pb)
			var g: Dictionary = groups[pb]
			if not (g["prisms"] as Array).has(n):
				(g["prisms"] as Array).append(n)
			g["top"] = maxf(float(g["top"]), float(pr["y0"]) + float(pr.get("h", 0.0)))
			if float(pr["y0"]) > float(g["grade"]) + cfg.zr_floor_bu:
				continue  # a tier over the base: its height counts, its front edge does not
			var e: Array = BStreetRooms.front_edge(pr["poly"], sp)
			if e.size() < 3 or (e[2] as Vector2).dot(-f0.look) < cfg.zr_pz2_face_min:
				continue
			for q: Vector2 in [e[0] as Vector2, e[1] as Vector2]:
				var x: float = f0.to_stage(Vector3(q.x, 0.0, q.y)).x
				g["x0"] = minf(float(g["x0"]), x)
				g["x1"] = maxf(float(g["x1"]), x)
			var mid: Vector2 = ((e[0] as Vector2) + (e[1] as Vector2)) * 0.5
			(g["face"] as Array).append((mid - f0.c0).dot(f0.look))
	var faces: Array = []
	for pb: String in order:
		faces.append_array(groups[pb]["face"])
	IdSort.sort_ids(faces)
	var facade_bu: float = float(faces[faces.size() / 2]) if not faces.is_empty() else NAN
	# PZ2C: the kit stands on the columns' own grade (the mean of their curb grades; the run's first lot on a PZ2A run). On a
	# sloped street the run's first lot lies far off the final stretch (seed 11: the kit sat under the hill's ground).
	var g_kit: float = float(grades[0]) if grades.size() > 0 else NAN
	var cols: Array = run.get("columns", [])
	if not cols.is_empty() and grades.size() > 0:
		var sum: float = 0.0
		for ci: Variant in cols:
			sum += float(grades[clampi(int(ci), 0, grades.size() - 1)])
		g_kit = sum / float(cols.size())
	var frame: NetrunLotFrame = NetrunLotFrame.of_run(cfg, run, facade_bu, g_kit, cfg.zr_pz2_pad_lots)
	var hide: Array[int] = []
	var blds: Array = []
	for pb: String in order:
		var g: Dictionary = groups[pb]
		for n: int in g["prisms"]:
			if not hide.has(n):
				hide.append(n)
		var x0: float = clampf(float(g["x0"]), 0.0, frame.length_m)
		var x1: float = clampf(float(g["x1"]), 0.0, frame.length_m)
		if x1 - x0 < cfg.zr_pz2_min_span_m:
			continue
		var h_m: float = (float(g["top"]) - float(g["grade"])) * frame.mpb
		var n_st: int = clampi(int(round((h_m - gf) / maxf(sm, 0.1))) + 1, 1, cap)
		var kd: Dictionary = kb[int(g["i"])] if int(g["i"]) < kb.size() else {}
		blds.append({"bid": pb, "x0": x0, "x1": x1, "storeys": n_st, "type": String(kd.get("type", "walkup")) if String(kd.get("type", "")) != "" else "walkup",
			"age": float(kd.get("age", 0.5))})
	blds.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["x0"]) < float(b["x0"]) or (float(a["x0"]) == float(b["x0"]) and String(a["bid"]) < String(b["bid"])))
	var kept: Array = []
	var end: float = 0.0
	for b: Dictionary in blds:
		b["x0"] = maxf(float(b["x0"]), end)
		if float(b["x1"]) - float(b["x0"]) < cfg.zr_pz2_min_span_m:
			continue
		if not kept.is_empty() and float(b["x0"]) - end < cfg.zr_pz2_min_span_m:
			(kept.back() as Dictionary)["x1"] = float(b["x0"])  # a sliver between two buildings: the left one runs on over it
		end = float(b["x1"])
		kept.append(b)
	# ---- the rooms where the city put them (plate_room), each on its own lot's curb grade
	var rp: Dictionary = BStreetStage.run_pose(cfg, run, Vector2(1920, 1080), ground)
	var states: Dictionary = room_states(s)
	var expect: Dictionary = {}
	var off: Array[int] = []
	var px_rooms: Dictionary = {}
	var rin: Array = []
	var deepest: float = 0.0
	var ids: Array = recs.keys()
	IdSort.sort_ids(ids)
	var ups: Dictionary = {}
	for id: Variant in ids:
		var rec0: Dictionary = recs[id]
		if rec0.is_empty():
			continue
		var rec: Dictionary = BStreetStage.plate_room(cfg, m, run, rp, rec0, ground)
		var box: Dictionary = rec.get("box", {})
		if box.is_empty():
			continue
		var ri: int = clampi(int(rec0.get("run_i", 0)), 0, maxi(grades.size() - 1, 0))
		var g0: float = float(grades[ri]) if grades.size() > 0 else frame.origin.y
		var lo := Vector2(INF, INF)
		var hi := Vector2(-INF, -INF)
		for c: Vector3 in BStreetRooms.corners(box):
			var p: Vector3 = frame.to_stage(c)
			var y: float = (c.y - g0) * frame.mpb
			lo = Vector2(minf(lo.x, p.x), minf(lo.y, y))
			hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, y))
		# above or under grade by the city's own placement (a lot's ground off the run's curb grade moves the box, not its level)
		var up: bool = String(rec0.get("place", "")) != BStreetRun.PLACE_UNDERGROUND and int(rec0.get("tier", -1)) < 0
		if up:
			lo.y = maxf(lo.y, 0.0)
		# the city's room box is a whole lot wide and two storeys tall: the kit's room (zr_pz2_room_m) stands on its floor
		# at its centre (above grade), or at its centre (under grade)
		var rw: float = clampf(hi.x - lo.x, 1.0, cfg.zr_pz2_room_m.x)
		var rh: float = cfg.zr_pz2_room_m.y
		var cx: float = (lo.x + hi.x) * 0.5
		if rec0.has("column"):
			cx = frame.along_x(float(rec0.get("x_along_bu", 0.0)))  # PZ2B: a column's rooms on its own lot (a wide building spans several)
		var y0: float = lo.y if up else minf((lo.y + hi.y) * 0.5 - rh * 0.5, -cfg.zr_pz2_grade_eps_m - rh)
		if rec0.has("column"):
			y0 = band_y(cfg, gf, sm, rec0, y0)
		if cx < 0.0 or cx > frame.length_m:
			off.append(int(id))  # the site's own building off the run's frontage: not on this lot
			continue
		expect[int(id)] = Rect2(cx - rw * 0.5, y0, rw, rh)
		ups[int(id)] = up
	stack_columns(cfg, s, recs, expect)
	for id: Variant in ids:
		if not expect.has(int(id)):
			continue
		var r: Rect2 = expect[int(id)]
		deepest = minf(deepest, r.position.y)
		px_rooms[int(id)] = Rect2(r.position.x * ppm, -r.end.y * ppm, r.size.x * ppm, r.size.y * ppm)
		var st: Dictionary = states.get(int(id), {})
		var row: Dictionary = st.duplicate()
		row["id"] = int(id)
		row["up"] = bool(ups[int(id)])
		rin.append(row)
	# every building holds the rooms cut into it (two storeys over the highest), its real height permitting the cap
	var cap_m: float = 0.0
	for b: Dictionary in kept:
		for id2: Variant in expect:
			var er: Rect2 = expect[id2]
			if er.position.y >= 0.0 and er.end.x > float(b["x0"]) and er.position.x < float(b["x1"]):
				b["storeys"] = maxi(int(b["storeys"]), int(ceil((er.end.y - gf) / maxf(sm, 0.1))) + 2)
		cap_m = maxf(cap_m, gf + sm * float(int(b["storeys"]) - 1))
	# ---- the bridge's input, in the composer's px (y down from grade)
	var top_m: float = maxf(gf + sm * float(cap), cap_m)
	var depth_m: float = maxf(-deepest + cfg.zr_pz2_under_pad_m, cfg.zr_pz2_under_min_m)
	var res := {"size": Vector2(frame.length_m * ppm, (top_m + depth_m) * ppm), "origin": Vector2(0.0, -top_m * ppm), "rooms": px_rooms, "picks": {}}
	var px_blds: Array = []
	for b: Dictionary in kept:
		px_blds.append({"bid": b["bid"], "x0": float(b["x0"]) * ppm, "x1": float(b["x1"]) * ppm, "storeys": b["storeys"], "type": b["type"], "age": b["age"]})
	var links: Array = []
	var open_ids: Array[int] = BStreetStage.e_cut_set(s)
	for nd in s.nodes():
		var outs: Array = nd.links.duplicate()
		IdSort.sort_ids(outs)
		for l: Variant in outs:
			if px_rooms.has(nd.id) and px_rooms.has(int(l)) and open_ids.has(nd.id) and open_ids.has(int(l)):
				links.append([nd.id, int(l)])
	var bands: Array = ["fill", "rock"]
	var inp := {"street_id": String(run.get("run_id", "")), "rooms": rin, "buildings": px_blds, "links": links, "under": [], "bands": bands}
	var sl: Dictionary = NetrunDioramaBridge.slice_from(res, inp, kit, def3d, {}, _vault_id(s), seed)
	return {"slice": sl, "frame": frame, "hide": hide, "expect": expect, "res": res, "inp": inp, "cap_m": cap_m, "off": off,
		"spans": layer_spans(frame, run, recs, expect)}


## PZ2E: the stage x span (m) of each layer of a final-stretch run (`run` "columns", one per layer): the hull of its rooms
## (`expect`, by their records' "layer"), a layer with no room on the lot its column lot's span. The framings' inputs
## (CityNetrunLot.build): several layers share a lot, so a layer's span is its rooms', not its lot's. [] off the final
## stretch. Pure.
static func layer_spans(frame: NetrunLotFrame, run: Dictionary, recs: Dictionary, expect: Dictionary) -> Array[Vector2]:
	var cols: Array = run.get("columns", [])
	var out: Array[Vector2] = []
	if cols.is_empty() or frame == null:
		return out
	for l in cols.size():
		out.append(Vector2(INF, -INF))
	for id: Variant in expect:
		var l: int = int((recs.get(id, {}) as Dictionary).get("layer", -1))
		if l < 0 or l >= out.size():
			continue
		var r: Rect2 = expect[id]
		out[l] = Vector2(minf(out[l].x, r.position.x), maxf(out[l].y, r.end.x))
	for l in out.size():
		if out[l].x > out[l].y:
			out[l] = frame.lots_x(int(cols[l]), int(cols[l]))
	return out


## PZ2D (designer 1A: the rows band near the street): a final-stretch room's floor (stage m over the curb grade) at its real
## level, not the plate's box (BStreetStage.plate_room composes the plate's taller storeys and deeper slots: a storey-1 room
## stood 16-24 m up, a 1-4.6 m basement 37 m down). Above grade: the kit's own floor of its storey (`gf`, `sm`: the kit's
## ground floor and storey heights, the facades' floors); under grade: centred on its seated slot (metres under grade, kept at
## least zr_pz2_grade_eps_m under it); no slot: `fallback`. Pure.
static func band_y(cfg: CityConfig, gf: float, sm: float, rec: Dictionary, fallback: float) -> float:
	var rh: float = cfg.zr_pz2_room_m.y
	if not bool(rec.get("underground", false)):
		var s: int = int(rec.get("storey", 0))
		return 0.0 if s <= 0 else gf + sm * float(s - 1)
	var sl: Dictionary = rec.get("slot", {})
	if sl.is_empty():
		return fallback
	var zc: float = -(float(sl["z0"]) + float(sl["z1"])) * 0.5
	return minf(zc - rh * 0.5, -cfg.zr_pz2_grade_eps_m - rh)


## PZ2B: the rooms of each final-stretch column (records carrying "column", BStreetRun.place_final; PZ2E: each sub-column,
## "sub", one layer's vertical line) in row order, top to bottom, without overlap: above grade the lowest room stays and each one over it sits at least zr_pz2_room_gap_m over the
## one under it; under grade the shallowest stays and each one under it at least the gap under the one over it (the city's
## room boxes, a whole storey or slot each, can be shorter than the kit's room). `expect` (id -> Rect2, stage m, y up) is
## changed in place. Pure.
static func stack_columns(cfg: CityConfig, s: StreetState, recs: Dictionary, expect: Dictionary) -> void:
	var cols: Dictionary = {}  # column (PZ2E: and its sub-column) -> [[row, id], ...]
	for nd in s.nodes():
		var rec: Dictionary = recs.get(nd.id, {})
		if not rec.has("column") or not expect.has(nd.id):
			continue
		var c: String = "%d/%d" % [int(rec["column"]), int(rec.get("sub", 0))]
		if not cols.has(c):
			cols[c] = []
		(cols[c] as Array).append([nd.row, nd.id])
	var gap: float = cfg.zr_pz2_room_gap_m
	for c: Variant in cols:
		var col: Array = cols[c]
		col.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) < int(b[0]) or (int(a[0]) == int(b[0]) and int(a[1]) < int(b[1])))
		var above: Array = []
		var under: Array = []
		for e: Array in col:
			if (expect[int(e[1])] as Rect2).position.y >= 0.0:
				above.append(int(e[1]))
			else:
				under.append(int(e[1]))
		for j in range(above.size() - 2, -1, -1):  # bottom up: each room over the one under it
			var lo_r: Rect2 = expect[above[j + 1]]
			var r: Rect2 = expect[above[j]]
			if r.position.y < lo_r.end.y + gap:
				r.position.y = lo_r.end.y + gap
				expect[above[j]] = r
		for j in range(1, under.size()):  # top down: each room under the one over it
			var hi_r: Rect2 = expect[under[j - 1]]
			var r2: Rect2 = expect[under[j]]
			if r2.end.y > hi_r.position.y - gap:
				r2.position.y = hi_r.position.y - gap - r2.size.y
				expect[under[j]] = r2


## Each node's room row for the bridge (as BStreetView._kit_compose writes it): type, name, kind, state (current / next /
## walked / ahead by the street's rings), cut, open, crew. Pure.
static func room_states(s: StreetState) -> Dictionary:
	var cfg: CityConfig = CityView3D.CONFIG
	var out: Dictionary = {}
	var reach: Dictionary = BStreetStage.reach(s)
	var open_ids: Array[int] = BStreetStage.e_cut_set(s)
	var fin: StreetNodeState = BStreetInfo.final_node(s)
	for nd in s.nodes():
		var st: String = "ahead"
		var ring_of: int = BStreetStage.ring(s, nd.id, reach)
		match ring_of:
			BStreetStage.Ring.YOU:
				st = "current"
			BStreetStage.Ring.NEXT:
				st = "next"
			BStreetStage.Ring.WALKED, BStreetStage.Ring.CUT:
				st = "walked"
		var typ: String = StreetNodeState.T_BOSS if nd == fin else nd.type
		out[nd.id] = {"type": typ, "name": BWords.node_word(nd.type), "kind": BStreetRooms.kit_kind(nd.type), "state": st,
			"cut": ring_of == BStreetStage.Ring.CUT, "open": open_ids.has(nd.id),
			"crew": st == "current" or cfg.zr_e_kit_crew_types.has(typ)}
	return out


## The street's vault room (its last layer's one room), -1 for none (BStreetView._vault_id).
static func _vault_id(s: StreetState) -> int:
	if s.layers.is_empty():
		return -1
	var last: Array = s.layers[s.layers.size() - 1]
	return (last[0] as StreetNodeState).id if last.size() == 1 else -1


## The slice `sl` cut to stage x [x0, x1] (m): every listed entry whose x (x0 / x / at.x) falls outside is dropped, the
## strata and the ends clipped to the window (the lot builds only what the parked camera frames). Pure.
static func window(sl: Dictionary, x0: float, x1: float) -> Dictionary:
	var out: Dictionary = sl.duplicate(true)
	out["x0"] = maxf(float(sl.get("x0", 0.0)), x0)
	out["x1"] = minf(float(sl.get("x1", x1)), x1)
	for k: String in out.keys():
		if out[k] is Array and k != "strata":
			out[k] = _keep_in(out[k], x0, x1)
		elif out[k] is Dictionary:
			var d: Dictionary = out[k]
			for k2: String in d.keys():
				if d[k2] is Array:
					d[k2] = _keep_in(d[k2], x0, x1)
	if sl.has("lamp_x") and (float(sl["lamp_x"]) < x0 or float(sl["lamp_x"]) > x1):
		out.erase("lamp_x")
	return out


static func _keep_in(a: Array, x0: float, x1: float) -> Array:
	var out: Array = []
	for e: Variant in a:
		if not (e is Dictionary):
			out.append(e)
			continue
		var d: Dictionary = e
		var lo: float = NAN
		var hi: float = NAN
		if d.has("x0") and d.has("x1"):
			lo = float(d["x0"])
			hi = float(d["x1"])
		elif d.has("x"):
			lo = float(d["x"])
			hi = lo
		elif d.get("at") is Vector3:
			lo = (d["at"] as Vector3).x
			hi = lo
		elif d.has("pts") and not (d["pts"] as Array).is_empty():
			lo = INF
			hi = -INF
			for p: Vector3 in d["pts"]:
				lo = minf(lo, p.x)
				hi = maxf(hi, p.x)
		if is_nan(lo) or (hi >= x0 and lo <= x1):
			out.append(d)
	return out
