class_name NetrunDioramaBridge
extends RefCounted
## N3D spike 3 (integration): turns NetrunKitCompose's placements and its input (NetrunKitInput.make) into the layered
## diorama's slice (NetrunKit3dDef.slice shape), so the 2D layout engine and its rules carry over unchanged and only the
## renderer is new (docs/netrun3d/COMPOSER_BRIDGE.md). Frame: stage metres with x from the street's left edge (the kit
## stage's own frame: NetrunKitStage.px_of), y up from grade; above-grade rooms on the facade plane z 0, under-grade
## rooms on the ground cut `dims.cut_z`. Mapped: rooms (the composer's rects, kinds, states, names), the frontage
## buildings (A-208 family and wealth by type), the PG8a ground bands as strata, a gallery and a sewer from the PG8a
## volumes, one stair shaft per gap a leg runs under grade in (R2c: grade is crossed only inside a shaft), the route
## legs by state (walked, next, the ahead path to the vault), and the street's dressing drawn on the kit stream (shops,
## shutters, blades, a lamp, cars, a drone, steam, graffiti marks, posters, under-grade dressing; no people, A-213).
## Numbers: `dims.bridge` in content/netrun/netrun_3d_kit.tres. Pure (no Node).



## Kit px -> stage metres.
static func m(px: float, kit: NetrunKitDef) -> float:
	return px / maxf(kit.px_per_m, 0.001)


## A 0..1 draw on the kit stream for `keys` under street `street` of `seed`.
static func u(seed: int, street: String, keys: Array) -> float:
	return ArtSeed.uniform(ArtSeed.derive(seed, String(RngStreams.NETRUN_KIT_STREAM), ["n3d", "bridge", street] + keys))


## The slice for composed street `res` (NetrunKitCompose.make) of input `inp`, its pick numbers `nums` (id -> n) and
## vault room `vault_id` (-1: none), drawn on `seed`.
static func slice_from(res: Dictionary, inp: Dictionary, kit: NetrunKitDef, def3d: NetrunKit3dDef, nums: Dictionary = {},
		vault_id: int = -1, seed: int = 0) -> Dictionary:
	var bd: Dictionary = def3d.dims.get("bridge", {})
	var street: String = String(inp.get("street_id", ""))
	var size: Vector2 = res.get("size", Vector2(4000, 1400))
	var width_m: float = m(size.x, kit)
	var zc: float = float(def3d.dims.get("cut_z", 10.0))
	var out: Dictionary = {"x0": 0.0, "x1": width_m, "rooms": [], "buildings": [], "strata": [], "route": [], "shafts": [],
		"shops": [], "blades": [], "vehicles": [], "steam": [], "drones": [], "neon_spill": [],
		"turmoil": {"graffiti": [], "posters": [], "shutters": [], "patches": [], "barricades": []},
		"under_dress": {"rubble": [], "cables": [], "foundations": [], "boxes": []}}
	# ---- rooms: the composer's own rect per room (width classes, host variants, neighbour rules already resolved)
	var rects: Dictionary = res.get("rooms", {})
	var room_m: Dictionary = {}  # id -> Rect2 (m, y up)
	var ups: Dictionary = {}
	var states: Dictionary = {}
	var room_cut: Dictionary = {}  # PTN1 NR19: id -> past and unvisited (gray)
	for r: Dictionary in inp.get("rooms", []):
		var id: int = int(r["id"])
		if not rects.has(id):
			continue
		var rr: Rect2 = rects[id]
		var rm := Rect2(m(rr.position.x, kit), -m(rr.end.y, kit), m(rr.size.x, kit), m(rr.size.y, kit))
		room_m[id] = rm
		ups[id] = bool(r.get("up", true))
		states[id] = String(r.get("state", "ahead"))
		room_cut[id] = bool(r.get("cut", false))
		var kind: String = String(res.get("picks", {}).get(id, String(r.get("kind", "terminal")))).get_slice("/", 0)
		if not def3d.light_presets.has(kind):
			kind = String(bd.get("kind_fallback", "terminal"))
		out["rooms"].append({"id": id, "kind": kind, "up": ups[id], "state": states[id], "name": String(r.get("name", "")),
			"n": int(nums.get(id, 0)), "vault": id == vault_id, "cut": bool(r.get("cut", false)), "x0": rm.position.x, "x1": rm.end.x, "y0": rm.position.y,
			"y1": rm.end.y, "lived": states[id] == "current" or bool(r.get("crew", false))})  # A-213: crew -> traces, never a body
	# ---- buildings: the frontage spans (A-208 family and wealth by type)
	var fam: Dictionary = bd.get("type_family", {})
	var wl: Dictionary = bd.get("type_wealth", {})
	for b: Dictionary in inp.get("buildings", []):
		var t: String = String(b.get("type", "walkup"))
		out["buildings"].append({"id": String(b.get("bid", "")), "x0": m(float(b["x0"]), kit), "x1": m(float(b["x1"]), kit),
			"storeys": int(ceil(float(b.get("storeys", 3.0)))), "type": t, "family": String(fam.get(t, fam.get("_", "concrete"))),
			"age": float(b.get("age", 0.5)), "wealth": float(wl.get(t, wl.get("_", 0.4)))})
	_room_looks(out, inp, res, bd, seed, street, def3d.dims.get("interior", {}))
	# ---- strata: the PG8a ground bands in order (paving, then each band its thickness; the last to the section floor)
	var th: Dictionary = bd.get("strata_m", {})
	var org: Vector2 = res.get("origin", Vector2.ZERO)
	var floor_m: float = -m(size.y + org.y, kit)
	var y: float = -float(th.get("paving", 0.6))
	out["strata"].append({"name": "paving", "mat": "stratum_paving", "y0": 0.0, "y1": y})
	var bands: Array = (inp.get("bands", ["fill", "rock"]) as Array).duplicate()
	for k0: Variant in bd.get("bands_always", []):
		if not bands.has(String(k0)):
			bands.insert(mini(1, bands.size()), String(k0))  # e.g. clay under the fill, as the lab slice
	for i in bands.size():
		var k: String = String(bands[i])
		var last: bool = i == bands.size() - 1
		var yb: float = floor_m if last else y - float(th.get(k, 2.5))
		if last and k == "rock":
			# spike 4: the rock in beds (plum rock and darker shale, a seam of indigo seep) so the floor is never one plane
			var beds: Array = bd.get("rock_beds", [])
			var bi: int = 0
			while y > yb + 0.5 and not beds.is_empty():
				var bed: Dictionary = beds[bi % beds.size()]
				var y2: float = maxf(y - float(bed.get("m", 2.0)), yb)
				out["strata"].append({"name": "%s_%d" % [String(bed.get("name", "rock")), bi], "mat": String(bed.get("mat", "stratum_rock")), "y0": y, "y1": y2})
				y = y2
				bi += 1
			if y > yb:
				out["strata"].append({"name": "rock_end", "mat": "stratum_rock", "y0": y, "y1": yb})
			y = yb
			continue
		out["strata"].append({"name": k, "mat": String((bd.get("band_mat", {}) as Dictionary).get(k, "stratum_fill")), "y0": y, "y1": yb})
		y = yb
	# ---- route legs by state, and a shaft in every gap a leg runs under grade in
	var lift: float = float(bd.get("route_lift_m", 0.3))
	var gap_m: float = m(float(bd.get("gap_px", 120.0)), kit)
	var shafts: Dictionary = {}  # gap x (cm) -> {x0, x1, y_bot}
	var ups_sh: Dictionary = {}  # gap x (cm) -> {x0, x1, y0, y1}: a stairwell cut into the facade above grade
	var adj: Dictionary = {}
	for l: Variant in inp.get("links", []):
		var a: int = int((l as Array)[0])
		var b2: int = int((l as Array)[1])
		if not room_m.has(a) or not room_m.has(b2):
			continue
		if not adj.has(a):
			adj[a] = []
		(adj[a] as Array).append(b2)
		var st: String = _leg_state(String(states[a]), String(states[b2]), bool((room_cut.get(a, false))) or bool(room_cut.get(b2, false)))
		# PTN1 NR19: every link is a pen path, but only the walked / next links open their gap (the diorama's geometry as before)
		var digs: bool = st == "next" or (st == "past" and not bool(room_cut.get(a, false)) and not bool(room_cut.get(b2, false))
				and String(states[a]) != "ahead" and String(states[b2]) != "ahead")
		var leg: Dictionary = _leg(room_m[a], room_m[b2], lift, zc, gap_m, shafts if digs else {}, ups_sh if digs else {})
		leg["state"] = st
		leg["a"] = a
		leg["b"] = b2
		out["route"].append(leg)
	# the ahead path from the next rooms on to the vault opens its gaps too (its legs are already drawn above)
	if vault_id >= 0 and room_m.has(vault_id):
		var path: Array = _path_to(adj, states, vault_id)
		for i in path.size() - 1:
			_leg(room_m[path[i]], room_m[path[i + 1]], lift, zc, gap_m, shafts, ups_sh)
	var ux: Array = ups_sh.keys()
	IdSort.sort_ids(ux)
	out["up_shafts"] = []
	for k3: Variant in ux:
		var us: Dictionary = ups_sh[k3]
		out["up_shafts"].append({"x0": float(us["x0"]), "x1": float(us["x1"]), "y0": float(us["y0"]), "y1": float(us["y1"]) + float(bd.get("up_shaft_head_m", 2.2))})
	var gx: Array = shafts.keys()
	IdSort.sort_ids(gx)
	for k2: Variant in gx:
		var sh: Dictionary = shafts[k2]
		out["shafts"].append({"x0": float(sh["x0"]), "x1": float(sh["x1"]), "y_bot": float(sh["y_bot"]) - 0.3,
			"z0": float(bd.get("shaft_z0", 1.0)), "open_z1": float(bd.get("shaft_open_z1", 4.0))})
	# ---- PG8a volumes: every sewer section as a bore, every other volume (cable vault, sump, pump room, duct bank, the
	# deep corridor) as a cut gallery, clear of the rooms and shafts (no basement slabs: they are ground), at most max_vols
	out["sewers"] = []
	out["galleries"] = []
	var placed: Array = []
	var vols: Array = (inp.get("under", []) as Array).duplicate()
	# spike 4: the big volumes (vaults, sumps, pump rooms, the deep corridor) claim the free band first, then the rest
	vols.sort_custom(func(p: Dictionary, q: Dictionary) -> bool:
		var ap: float = (float(p["x1"]) - float(p["x0"])) * (float(p["y1"]) - float(p["y0"]))
		var aq: float = (float(q["x1"]) - float(q["x0"])) * (float(q["y1"]) - float(q["y0"]))
		return ap > aq if not is_equal_approx(ap, aq) else String(p.get("id", "")) < String(q.get("id", "")))
	for v: Dictionary in vols:
		var form: String = String(v.get("form", ""))
		var kind2: String = String(v.get("kind", ""))
		var vr := Rect2(m(float(v["x0"]), kit), -m(float(v["y1"]), kit), m(float(v["x1"]) - float(v["x0"]), kit), m(float(v["y1"]) - float(v["y0"]), kit))
		if form == "duct_bank":
			# a duct bank is a cable bundle where the ground is free, not a gallery
			if not _meets(vr.grow(0.2), room_m.values()) and not _meets_shafts(vr, out["shafts"]):
				out["under_dress"]["cables"].append({"id": "db_" + String(v.get("id", "")), "n": 3, "x0": vr.position.x, "x1": vr.end.x, "y": vr.position.y})
			continue
		# inside its column, clear of the gaps (the shafts stand there)
		vr = vr.grow_individual(-float(bd.get("vol_inset_m", 0.5)), 0.0, -float(bd.get("vol_inset_m", 0.5)), 0.0)
		if form == "slab" or vr.size.x < 1.0 or vr.size.y < 0.6:
			continue
		var tries: int = 0
		if bool(bd.get("lane_lock", false)):
			# PLU1 NR6 rule 1 (depth lanes): a volume keeps its own depth lane; where it meets a room, a shaft or an earlier
			# volume it is clipped to its widest free run along the street (never shifted to another depth), dropped when
			# the run is under lane_min_span_m
			vr = lane_clip(vr, room_m.values(), out["shafts"], placed, float(bd.get("lane_min_span_m", 2.0)))
			if vr.size.x <= 0.0:
				continue
		while tries < int(bd.get("vol_shift_tries", 8)) and not bool(bd.get("lane_lock", false)) and (_meets(vr.grow(0.3), room_m.values()) or _meets_shafts(vr, out["shafts"])
				or _meets(vr.grow(0.2), placed)):
			# spike 4: down below what it meets, a band at a time, never under the section floor
			vr.position.y -= float(bd.get("vol_shift_m", 1.6))
			tries += 1
		if vr.position.y < floor_m + 0.6 or _meets(vr.grow(0.3), room_m.values()) or _meets_shafts(vr, out["shafts"]) or _meets(vr.grow(0.2), placed):
			continue
		if (out["sewers"] as Array).size() + (out["galleries"] as Array).size() >= int(bd.get("max_vols", 12)):
			break
		placed.append(vr)
		if kind2 == "sewer":
			var hw: float = minf(vr.size.y, vr.size.x) * 0.5
			out["sewers"].append({"x": vr.get_center().x, "y": vr.get_center().y, "hw": hw, "r": hw * 0.72, "len": 14.0})
		else:
			out["galleries"].append({"x0": vr.position.x, "x1": vr.end.x, "y0": vr.position.y, "y1": vr.end.y,
				"depth": float(bd.get("gallery_depth_m", 4.5)), "kind": kind2, "form": form,
				"id": String(v.get("id", "g%d" % (out["galleries"] as Array).size()))})
	_atria(out, bd)
	_infill(out, bd, def3d, room_m, ups)
	# ---- the street's dressing (seeded on the kit stream)
	_dress_street(out, bd, def3d, seed, street, room_m, ups)
	_dress_wear(out, bd, def3d, seed, street, room_m, ups)
	_dress_strata(out, bd, seed, street, room_m, ups)
	_dress_under(out, bd, seed, street, room_m, ups)
	return out


## Spike 4: each room's look: its host ("corp" when the building over it is a corp / office type: clean cold glass;
## else "work": warm clutter), a variant drawn from its id and pick (prop set, mirror, wear), never the same as its left
## or upper neighbour's of the same kind, and a light temperature (cold for corp, warm for work, by the draw).
static func _room_looks(out: Dictionary, inp: Dictionary, res: Dictionary, bd: Dictionary, seed: int, street: String,
		interior: Dictionary = {}) -> void:
	var corp_types: Array = bd.get("corp_types", ["corp_tower", "office_tower", "office_slab"])
	var nv: int = int(bd.get("variants", 8))
	var cells: Dictionary = {}  # Vector2i(col, row signed) -> {kind, variant}
	var info: Dictionary = {}
	for r0: Dictionary in inp.get("rooms", []):
		info[int(r0["id"])] = r0
	var rooms: Array = out["rooms"]
	rooms.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return int(p["id"]) < int(q["id"]))
	for r: Dictionary in rooms:
		var id: int = int(r["id"])
		var ri: Dictionary = info.get(id, {})
		var col: int = int(ri.get("col", 0))
		var row: int = int(ri.get("row", 0)) * (1 if bool(r["up"]) else -1) + (0 if bool(r["up"]) else -1)
		var cx: float = (float(r["x0"]) + float(r["x1"])) * 0.5
		var host: String = "work"
		for b: Dictionary in out["buildings"]:
			if float(b["x0"]) <= cx and cx < float(b["x1"]) and corp_types.has(String(b["type"])):
				host = "corp"
		var v: int = int(u(seed, street, ["room", id, String(res.get("picks", {}).get(id, ""))]) * float(nv))
		# spike 7: and no two adjacent rooms (any kind) get the same modeled interior set, where the kind has a choice
		var best: int = v
		var best_n: int = 1 << 20
		for i in nv:
			var n_clash: int = 0
			var sv: String = NetrunModuleKit.interior_set_in(interior, String(r["kind"]), host, v)
			for nb: Vector2i in [Vector2i(col - 1, row), Vector2i(col + 1, row), Vector2i(col, row + 1), Vector2i(col, row - 1)]:
				var c: Dictionary = cells.get(nb, {})
				if c.is_empty():
					continue
				if String(c["kind"]) == String(r["kind"]) and int(c["variant"]) == v:
					n_clash += 2
				if sv != "" and String(c.get("set", "")) == sv:
					n_clash += 1
			if n_clash < best_n:
				best_n = n_clash
				best = v
			if n_clash == 0:
				break
			v = (v + 1) % nv
		v = best
		var set_v: String = NetrunModuleKit.interior_set_in(interior, String(r["kind"]), host, v)
		# spike 5 (rooms at overview: silhouette and value): the back wall's structure, the hard key's side and how dark the
		# room is, so no two adjacent rooms (any kind) share a value pattern: differ from every placed neighbour in two of
		# the three
		var nb_: int = int(bd.get("backs", 4))
		var nf: int = nb_ * 9
		var f: int = int(u(seed, street, ["room", id, "frame"]) * float(nf))
		for i2 in nf:
			var bad: bool = false
			for nb2: Vector2i in [Vector2i(col - 1, row), Vector2i(col + 1, row), Vector2i(col, row + 1), Vector2i(col, row - 1)]:
				var c2: Dictionary = cells.get(nb2, {})
				if not c2.is_empty() and same_value_pattern(int(c2["frame"]), f):
					bad = true
			if not bad:
				break
			f = (f + int(bd.get("frame_step", 7))) % nf
		# craft pass (lower rows read as cloned blue rooms): the set's light rig family, its home unless that repeats the
		# rig of the room to the left (then the one two to the left, the room above / below); a fixed-hue set keeps it
		var rig: int = 0
		var fams: Array = NetrunModuleKit.rig_families_in(interior, set_v)
		var rb_n: int = 1 << 20
		for i3 in fams.size():
			var key: String = NetrunModuleKit.rig_key_in(interior, set_v, i3)
			var rn: int = 0
			if String(cells.get(Vector2i(col - 1, row), {}).get("rig_key", "")) == key:
				rn += 2
			if String(cells.get(Vector2i(col - 2, row), {}).get("rig_key", "")) == key:
				rn += 1  # and turn over: not the one two to the left either, where the set allows
			for nb3: Vector2i in [Vector2i(col, row + 1), Vector2i(col, row - 1)]:
				if String(cells.get(nb3, {}).get("rig_key", "")) == key:
					rn += 1
			if rn < rb_n:
				rb_n = rn
				rig = i3
			if rn == 0:
				break
		var rig_key: String = NetrunModuleKit.rig_key_in(interior, set_v, rig) if set_v != "" else ""
		cells[Vector2i(col, row)] = {"kind": String(r["kind"]), "variant": v, "frame": f, "set": set_v, "rig_key": rig_key}
		r["rig"] = rig
		r["rig_key"] = rig_key
		r["back"] = f / 9
		r["key_side"] = (f / 3) % 3
		r["dim"] = f % 3
		r["soffit"] = int(u(seed, street, ["room", id, "soffit"]) * 3.0)
		r["ladder"] = u(seed, street, ["room", id, "ladder"]) < float(bd.get("ladder_share", 0.3))
		var tu: float = u(seed, street, ["room", id, "temp"])
		r["host"] = host
		r["variant"] = v
		r["interior"] = set_v
		r["mirror"] = v % 2 == 1
		r["wear"] = (v / 2) % 4
		r["temp"] = (-0.45 - 0.4 * tu) if host == "corp" else (0.1 + 0.55 * tu)


## Spike 5: two room frames (back * 9 + key_side * 3 + dim) read as the same value pattern at overview when they
## differ in fewer than two of back wall, key side and darkness. Pure.
static func same_value_pattern(fa: int, fb: int) -> bool:
	var n: int = 0
	if fa / 9 != fb / 9:
		n += 1
	if (fa / 3) % 3 != (fb / 3) % 3:
		n += 1
	if fa % 3 != fb % 3:
		n += 1
	return n < 2


## Spike 4 (spatial truth): the route's segments that cross solid ground or a solid facade: every sample along a leg must
## be inside a room, a shaft (under grade), a stairwell cut in the facade (above grade), or the street's band at grade.
## [{leg, i, at}] for each offending segment (empty: truthful). Pure.
static func leg_violations(s: Dictionary, step_m: float = 0.25) -> Array[Dictionary]:
	var open: Array[Rect2] = []
	for r: Dictionary in s.get("rooms", []):
		open.append(Rect2(float(r["x0"]), float(r["y0"]), float(r["x1"]) - float(r["x0"]), float(r["y1"]) - float(r["y0"])).grow(0.35))
	for sh: Dictionary in s.get("shafts", []):
		open.append(Rect2(float(sh["x0"]), float(sh["y_bot"]), float(sh["x1"]) - float(sh["x0"]), -float(sh["y_bot"]) + 0.6).grow(0.05))
	for us: Dictionary in s.get("up_shafts", []):
		open.append(Rect2(float(us["x0"]), float(us["y0"]), float(us["x1"]) - float(us["x0"]), float(us["y1"]) - float(us["y0"])).grow(0.05))
	var out: Array[Dictionary] = []
	var legs: Array = s.get("route", [])
	for li in legs.size():
		var pts: Array = (legs[li] as Dictionary).get("pts", [])
		for i in pts.size() - 1:
			var a: Vector3 = pts[i]
			var b: Vector3 = pts[i + 1]
			var n: int = maxi(1, int(ceil(Vector2(b.x - a.x, b.y - a.y).length() / step_m)))
			for k in n + 1:
				var q: Vector3 = a.lerp(b, float(k) / float(n))
				# the street's band at grade, walked along only (spike 5: a climb across it must be in a shaft / stairwell)
				var ok: bool = absf(q.y) <= 0.35 and absf(b.y - a.y) < 0.05
				for o: Rect2 in open:
					if o.has_point(Vector2(q.x, q.y)):
						ok = true
						break
				if not ok:
					out.append({"leg": li, "i": i, "at": Vector2(q.x, q.y)})
					break
	return out


## A leg's state from its rooms' states: walked (between walked / current rooms), next (current -> next), else none.
static func _leg_state(sa: String, sb: String, cut: bool = false) -> String:
	# PTN1 NR19: every link is drawn: behind us / unreachable gray ("past"), the next orange, the future reachable white
	if cut:
		return "past"
	if (sa == "walked" or sa == "current") and (sb == "walked" or sb == "current"):
		return "past"
	if (sa == "current" and sb == "next") or (sa == "next" and sb == "current"):
		return "next"
	if sa == "walked" or sb == "walked":
		return "past"
	return "ahead"


## A leg from room `a` to room `b` (m): a's floor to the gap between them, along the gap (down or up, across the street at
## grade), b's floor into b: {pts: [Vector3], z on the facade (0) above grade and on the cut (zc) under it}. A gap a leg
## runs under grade in widens `shafts`. Pure.
static func _leg(a: Rect2, b: Rect2, lift: float, zc: float, gap_m: float, shafts: Dictionary, ups: Dictionary = {}) -> Dictionary:
	var ya: float = a.position.y + lift
	var yb: float = b.position.y + lift
	var gx0: float = 0.0
	var gx1: float = 0.0
	if a.end.x <= b.position.x + 0.01:
		gx0 = a.end.x
		gx1 = b.position.x
	elif b.end.x <= a.position.x + 0.01:
		gx0 = b.end.x
		gx1 = a.position.x
	else:
		gx0 = maxf(a.end.x, b.end.x)
		gx1 = gx0 + gap_m
	var xg: float = (gx0 + gx1) * 0.5
	var za: float = 0.0 if ya > 0.0 else zc
	var zb: float = 0.0 if yb > 0.0 else zc
	var pts: Array = [Vector3(a.get_center().x, ya, za), Vector3(xg, ya, za)]
	if absf(ya - yb) > 0.05:
		if (ya > 0.0) != (yb > 0.0):
			pts.append(Vector3(xg, 0.0, za))
			pts.append(Vector3(xg, 0.0, zb))
		pts.append(Vector3(xg, yb, zb))
	# spike 4 (spatial truth): the gap the leg runs through is open: above grade a stairwell / passage cut in the facade
	# from the lower floor (or grade) to the upper one, under grade a shaft down to the lower floor
	var hi: float = maxf(ya, yb)
	var lo: float = minf(ya, yb)
	if hi > 0.0:
		var ku: int = int(round(xg * 100.0))
		var us: Dictionary = ups.get(ku, {"x0": gx0, "x1": gx1, "y0": INF, "y1": -INF})
		us["y0"] = minf(float(us["y0"]), maxf(lo, 0.0) - lift)
		us["y1"] = maxf(float(us["y1"]), hi)
		ups[ku] = us
	if lo < 0.0:
		var k: int = int(round(xg * 100.0))
		var sh: Dictionary = shafts.get(k, {"x0": gx0, "x1": gx1, "y_bot": 0.0})
		sh["y_bot"] = minf(float(sh["y_bot"]), lo - lift)
		shafts[k] = sh
	pts.append(Vector3(b.get_center().x, yb, zb))
	return {"pts": pts}


## The first shortest path (by id) from any next room to `vault`, through `adj`. Pure.
static func _path_to(adj: Dictionary, states: Dictionary, vault: int) -> Array:
	var starts: Array = []
	for id: Variant in states.keys():
		if String(states[id]) == "next":
			starts.append(int(id))
	IdSort.sort_ids(starts)
	var prev: Dictionary = {}
	var q: Array = starts.duplicate()
	for s0: int in starts:
		prev[s0] = -1
	while not q.is_empty():
		var c: int = int(q.pop_front())
		if c == vault:
			var path: Array = [c]
			while int(prev[path[0]]) >= 0:
				path.push_front(int(prev[path[0]]))
			return path
		var nb: Array = (adj.get(c, []) as Array).duplicate()
		IdSort.sort_ids(nb)
		for n: Variant in nb:
			if not prev.has(int(n)):
				prev[int(n)] = c
				q.append(int(n))
	return []


static func _meets(r: Rect2, rs: Array) -> bool:
	for o: Variant in rs:
		if (o as Rect2).intersects(r):
			return true
	return false


## PLU1 NR6 (depth lanes): the widest run of `vr` (same y band) clear of the rooms `rooms`, the shafts `shafts` and the volumes
## `placed` (grown like the placement test), or a zero-width Rect2 when no run is `min_span` wide. Pure; ties go to the left run.
static func lane_clip(vr: Rect2, rooms: Array, shafts: Array, placed: Array, min_span: float) -> Rect2:
	var blocks: Array = []
	for r: Variant in rooms:
		blocks.append((r as Rect2).grow(0.1))
	for sh: Dictionary in shafts:
		blocks.append(Rect2(float(sh["x0"]) - 0.1, float(sh["y_bot"]), float(sh["x1"]) - float(sh["x0"]) + 0.2, -float(sh["y_bot"])))
	for p: Variant in placed:
		blocks.append(p)
	var best := Rect2(vr.position, Vector2(0.0, vr.size.y))
	for sp: Vector2 in free_spans(vr.position.x, vr.end.x, vr.position.y, vr.end.y, blocks, 0.3):
		if sp.y - sp.x >= min_span and sp.y - sp.x > best.size.x:
			best = Rect2(sp.x, vr.position.y, sp.y - sp.x, vr.size.y)
	return best


static func _meets_shafts(r: Rect2, shafts: Array) -> bool:
	for sh: Dictionary in shafts:
		if r.intersects(Rect2(float(sh["x0"]) - 0.4, float(sh["y_bot"]), float(sh["x1"]) - float(sh["x0"]) + 0.8, -float(sh["y_bot"]))):
			return true
	return false


## The free x-intervals of [x0, x1] in the band [y0, y1] (y0 < y1) clear of `blocks` (Rect2, m) grown by `pad`. Pure.
static func free_spans(x0: float, x1: float, y0: float, y1: float, blocks: Array, pad: float) -> Array[Vector2]:
	var cuts: Array[Vector2] = []
	for o: Variant in blocks:
		var r: Rect2 = (o as Rect2).grow(pad)
		if r.end.y > y0 and r.position.y < y1:
			cuts.append(Vector2(r.position.x, r.end.x))
	cuts.sort_custom(func(p: Vector2, q: Vector2) -> bool: return p.x < q.x)
	var out: Array[Vector2] = []
	var x: float = x0
	for c: Vector2 in cuts:
		if c.x > x:
			out.append(Vector2(x, minf(c.x, x1)))
		x = maxf(x, c.y)
	if x < x1:
		out.append(Vector2(x, x1))
	return out


## Shops, shutters, blades, posters and graffiti marks on the free ground floor; the lamp, cars, a drone and steam.
static func _dress_street(out: Dictionary, bd: Dictionary, def3d: NetrunKit3dDef, seed: int, street: String, room_m: Dictionary,
		ups: Dictionary) -> void:
	var gf: float = float(def3d.dims.get("ground_floor_m", 3.8))
	var x1: float = float(out["x1"])
	var up_rects: Array = []
	for id: Variant in room_m.keys():
		if bool(ups[id]):
			up_rects.append(room_m[id])
	for at: Dictionary in out.get("atria", []):
		up_rects.append(Rect2(float(at["x0"]), float(at["y0"]), float(at["x1"]) - float(at["x0"]), float(at["y1"]) - float(at["y0"])))
	var shaft_rects: Array = []
	for sh: Dictionary in out["shafts"]:
		shaft_rects.append(Rect2(float(sh["x0"]), -1.0, float(sh["x1"]) - float(sh["x0"]), 2.0))
	var shop_words: PackedStringArray = bd.get("shop_words", PackedStringArray(["NOODLES 24H"]))
	var blade_words: PackedStringArray = bd.get("blade_words", PackedStringArray(["TEA"]))
	var cols: PackedColorArray = def3d.sign_cols
	var i: int = 0
	for b: Dictionary in out["buildings"]:
		var bid: String = String(b["id"])
		var bx0: float = float(b["x0"]) + 0.4
		var bx1: float = float(b["x1"]) - 0.4
		for sp: Vector2 in free_spans(bx0, bx1, 0.0, gf, up_rects + shaft_rects, 0.35):
			if sp.y - sp.x < float(bd.get("shop_min_m", 3.0)):
				continue
			var w: float = minf(sp.y - sp.x, float(bd.get("shop_max_m", 6.5)))
			var sx: float = lerpf(sp.x, sp.y - w, u(seed, street, ["shop", i, "x"]))
			var c: Color = cols[int(u(seed, street, ["shop", i, "c"]) * 97.0) % cols.size()]
			var key: String = "s%d" % i
			if u(seed, street, ["shop", i, "k"]) < float(bd.get("shop_share", 0.6)):
				out["shops"].append({"id": key, "x0": sx, "x1": sx + w, "col": c,
					"text": shop_words[int(u(seed, street, ["shop", i, "w"]) * 97.0) % shop_words.size()]})
				out["neon_spill"].append({"at": Vector3(sx + w * 0.5, minf(gf, 3.5) * 0.7, 2.0), "col": c, "e": 2.2, "r": 7.0})
			else:
				out["turmoil"]["shutters"].append({"id": key, "x0": sx, "x1": sx + w})
				out["turmoil"]["graffiti"].append({"id": "g" + key, "x": sx + w * 0.5, "y": 1.1, "z": 0.14})
			# a poster or a graffiti mark on the wall beside it
			var rest: float = sp.y - (sx + w)
			if rest > 1.6:
				if u(seed, street, ["shop", i, "p"]) < 0.5:
					out["turmoil"]["posters"].append({"id": "p" + key, "x": sx + w + rest * 0.5, "y": 1.9})
				else:
					out["turmoil"]["graffiti"].append({"id": "h" + key, "x": sx + w + rest * 0.5, "y": 1.6})
			i += 1
		# a blade sign on a walk-up or mixed front, up its first storey, clear of the rooms
		if not (bd.get("no_blade_types", []) as Array).has(String(b["type"])) and u(seed, street, ["blade", bid]) < float(bd.get("blade_share", 0.6)):
			for sp2: Vector2 in free_spans(bx0, bx1, gf, gf + 3.4, up_rects, 0.6):
				if sp2.y - sp2.x > 1.2:
					var bc: Color = cols[int(u(seed, street, ["blade", bid, "c"]) * 97.0) % cols.size()]
					var bx: float = lerpf(sp2.x + 0.4, sp2.y - 0.4, u(seed, street, ["blade", bid, "x"]))
					out["blades"].append({"id": "b" + bid, "x": bx, "y0": gf + 0.3, "h": 3.0, "col": bc, "yaw": -35.0,
						"text": blade_words[int(u(seed, street, ["blade", bid, "w"]) * 97.0) % blade_words.size()]})
					out["neon_spill"].append({"at": Vector3(bx, gf + 1.5, 1.6), "col": bc, "e": 2.0, "r": 6.0})
					break
	# the lamp, cars, a drone, steam
	var best := Vector2(x1 * 0.5, x1 * 0.5)
	for sp3: Vector2 in free_spans(2.0, x1 - 2.0, 0.0, gf + 3.5, up_rects + shaft_rects, 1.5):
		if sp3.y - sp3.x > best.y - best.x:
			best = sp3
	out["lamp_x"] = lerpf(best.x + 0.5, best.y - 0.5, u(seed, street, ["lamp"])) if best.y - best.x > 1.0 else best.x
	var nv: int = maxi(1, int(x1 / float(bd.get("car_every_m", 16.0))))
	var car_half: float = float(bd.get("car_half_m", 2.6))
	for k in nv:
		var vx: float = (float(k) + 0.2 + 0.6 * u(seed, street, ["car", k])) * x1 / float(nv)
		# spike 5: never parked over a shaft's stair cut (it runs across the street to the kerb)
		for sh4: Dictionary in out["shafts"]:
			if vx + car_half > float(sh4["x0"]) and vx - car_half < float(sh4["x1"]):
				vx = float(sh4["x1"]) + car_half + 0.3
		out["vehicles"].append({"id": "c%d" % k, "x": vx,
			"z": lerpf(5.6, 7.4, u(seed, street, ["car", k, "z"])), "right": u(seed, street, ["car", k, "r"]) < 0.5})
	out["drones"].append({"id": "d1", "at": Vector3(lerpf(x1 * 0.3, x1 * 0.7, u(seed, street, ["drone"])), gf + 3.0, 6.0),
		"col": cols[1 % cols.size()]})
	for k2 in int(bd.get("steam_n", 2)):
		var sx2: float = lerpf(2.0, x1 - 2.0, u(seed, street, ["steam", k2]))
		if not _meets(Rect2(sx2 - 1.0, -1.0, 2.0, 2.0), shaft_rects):
			out["steam"].append({"id": "v%d" % k2, "at": Vector3(sx2, 0.0, lerpf(5.8, 8.2, u(seed, street, ["steam", k2, "z"]))), "h": 3.0})


## Rubble (few, big), cable runs with a live line and old foundations, all on the cut face clear of the voids.
## Spike 5 (turmoil and exploitation, `bridge.wear_street`): on the working buildings only (the corp tower stays clean,
## the contrast), boarded facade panels clear of the rooms and stairwells, at least one shutter with its scrawl, puddles
## on the street holding a sign's colour, and a cable mess at every seam between a corp and a working building.
static func _dress_wear(out: Dictionary, bd: Dictionary, def3d: NetrunKit3dDef, seed: int, street: String, room_m: Dictionary,
		ups: Dictionary) -> void:
	var ws: Dictionary = bd.get("wear_street", {})
	if ws.is_empty():
		return
	var tm: Dictionary = out["turmoil"]
	for key: String in ["boards", "puddles", "cable_mess"]:
		if not tm.has(key):
			tm[key] = []
	var corp_types: Array = bd.get("corp_types", [])
	var gf: float = float(def3d.dims.get("ground_floor_m", 3.8))
	var storey: float = float(def3d.dims.get("storey_m", 3.25))
	var solid: Array = []
	for id: Variant in room_m.keys():
		if bool(ups[id]):
			solid.append((room_m[id] as Rect2).grow(0.4))
	for us: Dictionary in out.get("up_shafts", []):
		solid.append(Rect2(float(us["x0"]), float(us["y0"]), float(us["x1"]) - float(us["x0"]), float(us["y1"]) - float(us["y0"])).grow(0.4))
	var bl: Array = out["buildings"]
	var work_bs: Array = []
	for bi in bl.size():
		var b: Dictionary = bl[bi]
		var corp: bool = corp_types.has(String(b["type"]))
		if not corp:
			work_bs.append(b)
			var top: float = gf + float(int(b["storeys"]) - 1) * storey
			for k in int(ws.get("boards_per", 2)):
				var w: float = lerpf(1.1, 2.0, u(seed, street, ["board", String(b["id"]), k, "w"]))
				var h: float = lerpf(0.9, 1.6, u(seed, street, ["board", String(b["id"]), k, "h"]))
				var x: float = lerpf(float(b["x0"]) + w, float(b["x1"]) - w, u(seed, street, ["board", String(b["id"]), k, "x"]))
				var y: float = lerpf(gf + h, maxf(top - h * 0.5, gf + h), u(seed, street, ["board", String(b["id"]), k, "y"]))
				if not _meets(Rect2(x - w * 0.5, y - h * 0.5, w, h), solid):
					tm["boards"].append({"id": "bd_%s_%d" % [String(b["id"]), k], "x": x, "y": y, "w": w, "h": h})
		if bi > 0 and corp != corp_types.has(String((bl[bi - 1] as Dictionary)["type"])):
			# the seam's first clear storey, from the ground floor up
			var sx: float = float(b["x0"])
			var lo_n: int = mini(int(b["storeys"]), int((bl[bi - 1] as Dictionary)["storeys"]))
			for st in range(-1, lo_n):
				var my: float = gf + float(ws.get("mess_y_m", 1.4)) + float(st) * storey
				if not _meets(Rect2(sx - 1.0, my - 1.4, 2.0, 1.8), solid):
					tm["cable_mess"].append({"id": "cm%d" % bi, "x": sx, "y": my, "span": float(ws.get("mess_span_m", 2.6))})
					break
	# at least one shutter, on a working building: its last shop pulls the shutter down
	if (tm["shutters"] as Array).is_empty():
		for si in range((out["shops"] as Array).size() - 1, -1, -1):
			var sh: Dictionary = out["shops"][si]
			var on_work: bool = false
			for wb: Dictionary in work_bs:
				if float(sh["x0"]) >= float(wb["x0"]) and float(sh["x1"]) <= float(wb["x1"]):
					on_work = true
			if on_work:
				(out["shops"] as Array).remove_at(si)
				tm["shutters"].append({"id": String(sh["id"]), "x0": float(sh["x0"]), "x1": float(sh["x1"])})
				break
	if (tm["shutters"] as Array).is_empty():
		# no shop to pull down: a shuttered bay in the first clear ground-floor span of a working building
		var ground: Array = []
		for id2: Variant in room_m.keys():
			if bool(ups[id2]):
				ground.append(room_m[id2])
		for sh3: Dictionary in out["shafts"]:
			ground.append(Rect2(float(sh3["x0"]), -1.0, float(sh3["x1"]) - float(sh3["x0"]), 2.0))
		for wb2: Dictionary in work_bs:
			var done: bool = false
			for sp: Vector2 in free_spans(float(wb2["x0"]) + 0.4, float(wb2["x1"]) - 0.4, 0.0, gf, ground, 0.35):
				var w2: float = minf(sp.y - sp.x, float(ws.get("shutter_max_m", 3.2)))
				if w2 >= float(ws.get("shutter_min_m", 1.6)):
					tm["shutters"].append({"id": "sw0", "x0": sp.x, "x1": sp.x + w2})
					done = true
					break
			if done:
				break
	var walk: float = float(def3d.dims.get("walk_m", 4.0))
	var zc: float = float(def3d.dims.get("cut_z", 10.0))
	var cols: PackedColorArray = def3d.sign_cols
	for k2 in int(ws.get("puddles", 3)):
		var px: float = lerpf(1.5, float(out["x1"]) - 1.5, u(seed, street, ["puddle", k2, "x"]))
		var c: Color = cols[int(u(seed, street, ["puddle", k2, "c"]) * 97.0) % cols.size()]
		for sh2: Dictionary in out["shops"]:
			if absf((float(sh2["x0"]) + float(sh2["x1"])) * 0.5 - px) < 4.0:
				c = sh2["col"]
		tm["puddles"].append({"id": "pd%d" % k2, "x": px, "z": lerpf(walk + 0.6, zc - 1.2, u(seed, street, ["puddle", k2, "z"])),
			"w": lerpf(1.2, 2.4, u(seed, street, ["puddle", k2, "w"])), "col": c})


## Craft pass 2 (A-220 panel: the violet atrium under YOU was a flat glow): the void under a room raised at least
## bridge.atrium_min_m above grade is an atrium (x of the room, from grade to under the room's slab), cut open in the
## facade and built in the rooms layer (the shop fronts keep clear of it, as of the rooms).
static func _atria(out: Dictionary, bd: Dictionary) -> void:
	out["atria"] = []
	var mn: float = float(bd.get("atrium_min_m", 0.0))
	if mn <= 0.0:
		return
	var slab: float = float(bd.get("atrium_slab_m", 0.3))
	var rooms: Array = (out["rooms"] as Array).duplicate()
	rooms.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return int(p["id"]) < int(q["id"]))
	for r: Dictionary in rooms:
		if not bool(r["up"]) or float(r["y0"]) < mn:
			continue
		var x0: float = float(r["x0"])
		var x1: float = float(r["x1"])
		var clash: bool = false
		for r2: Dictionary in rooms:
			if bool(r2["up"]) and r2 != r and float(r2["x1"]) > x0 and float(r2["x0"]) < x1 and float(r2["y1"]) <= float(r["y0"]) + 0.01:
				clash = true  # a room under it: no void there
		if not clash:
			out["atria"].append({"id": "at%s" % str(r["id"]), "x0": x0, "x1": x1, "y0": 0.0, "y1": float(r["y0"]) - slab})


## Craft pass (A-220 panel: flat pale slabs and black voids at the top left): a frontage span no building covers showed
## the sky layer's far skyline (flat pale) or the dark behind a neighbour through it. Each such gap gets an infill
## building (bridge.infill: its type, so the facade finish, windows and dressing are the same kit's) as tall as its
## lower neighbour, and at least tall enough to hold the rooms and stairwells cut open in it; a sliver narrower than
## infill.narrow_m is closed by the building to its left running on over it.
static func _infill(out: Dictionary, bd: Dictionary, def3d: NetrunKit3dDef, room_m: Dictionary, ups: Dictionary) -> void:
	var inf: Dictionary = bd.get("infill", {})
	if inf.is_empty():
		return
	var bl: Array = (out["buildings"] as Array).duplicate()
	bl.sort_custom(func(p: Dictionary, q: Dictionary) -> bool:
		return float(p["x0"]) < float(q["x0"]) if not is_equal_approx(float(p["x0"]), float(q["x0"])) else String(p["id"]) < String(q["id"]))
	var gf: float = float(def3d.dims.get("ground_floor_m", 3.8))
	var sm: float = float(def3d.dims.get("storey_m", 3.2))
	var t: String = String(inf.get("type", "walkup"))
	var fam: Dictionary = bd.get("type_family", {})
	var wl: Dictionary = bd.get("type_wealth", {})
	var min_m: float = float(inf.get("min_m", 0.4))
	var x: float = float(out["x0"])
	var prev: Dictionary = {}
	var add: Array = []
	for i in bl.size() + 1:
		var b: Dictionary = bl[i] if i < bl.size() else {}
		var bx0: float = float(b["x0"]) if not b.is_empty() else float(out["x1"])
		if bx0 - x >= min_m and bx0 - x < float(inf.get("narrow_m", 2.5)) and not prev.is_empty():
			prev["x1"] = bx0  # a sliver: the building to its left runs on over it (no one-window infill)
		elif bx0 - x >= min_m:
			var nb: Array = []
			if not prev.is_empty():
				nb.append(int(prev["storeys"]))
			if not b.is_empty():
				nb.append(int(b["storeys"]))
			var n: int = int(inf.get("storeys", 3)) if nb.is_empty() else int(nb.min())
			var top: float = 0.0
			for id: Variant in room_m.keys():
				var rr: Rect2 = room_m[id]
				if bool(ups[id]) and rr.end.x > x and rr.position.x < bx0:
					top = maxf(top, rr.end.y)
			for us: Dictionary in out.get("up_shafts", []):
				if float(us["x1"]) > x and float(us["x0"]) < bx0:
					top = maxf(top, float(us["y1"]))
			if top > 0.0:
				n = maxi(n, int(ceil((top + float(inf.get("over_m", 0.6)) - gf) / sm)) + 1)
			add.append({"id": "infill:%d" % roundi(x * 100.0), "x0": x, "x1": bx0, "storeys": n, "type": t,
				"family": String(inf.get("family", fam.get(t, fam.get("_", "concrete")))), "age": float(inf.get("age", 0.6)),
				"wealth": float(wl.get(t, wl.get("_", 0.4)))})
		if not b.is_empty():
			x = maxf(x, float(b["x1"]))
			prev = b
	(out["buildings"] as Array).append_array(add)


## Craft pass (A-220 panel: the under-street band read as empty filler and tiling): the E7 section's strata get their
## works (bridge.strata_dress). A deep volume longer than seg_m is shown as runs of different works (deep_styles: a
## service corridor, a metro bore, a conduit run) with a rock pillar between; the free strata band under the rooms gets
## sewer bores, pipe galleries and conduit runs along it, spaced, at most feat_max, clear of every room, shaft and volume.
## Seeded on the kit stream (u): the same street gives the same works.
static func _dress_strata(out: Dictionary, bd: Dictionary, seed: int, street: String, room_m: Dictionary, ups: Dictionary) -> void:
	var sd: Dictionary = bd.get("strata_dress", {})
	if sd.is_empty():
		return
	var seg_m: float = float(sd.get("seg_m", 14.0))
	var pillar: float = float(sd.get("pillar_m", 1.2))
	var styles: Array = sd.get("deep_styles", [])
	var gl: Array = []
	for g: Dictionary in out["galleries"]:
		var gx0: float = float(g["x0"])
		var gx1: float = float(g["x1"])
		if styles.is_empty() or String(g.get("form", "")) != "deep" or gx1 - gx0 <= seg_m * 1.5:
			gl.append(g)
			continue
		var n: int = maxi(2, roundi((gx1 - gx0) / seg_m))
		var cuts: Array[float] = [gx0]
		for i in range(1, n):
			var j: float = (u(seed, street, ["deep", String(g["id"]), i]) - 0.5) * float(sd.get("seg_jitter", 0.35))
			cuts.append(lerpf(gx0, gx1, (float(i) + j) / float(n)))
		cuts.append(gx1)
		var s0: int = int(u(seed, street, ["deep", String(g["id"]), "style"]) * float(styles.size()))
		for i in n:
			var st: Dictionary = styles[(s0 + i) % styles.size()]
			var g2: Dictionary = g.duplicate()
			g2["x0"] = cuts[i] + (pillar * 0.5 if i > 0 else 0.0)
			g2["x1"] = cuts[i + 1] - (pillar * 0.5 if i < n - 1 else 0.0)
			g2["kind"] = String(st.get("kind", g.get("kind", "")))
			g2["style"] = String(st.get("style", ""))
			g2["id"] = "%s/%d" % [String(g["id"]), i]
			gl.append(g2)
	out["galleries"] = gl
	# the free band: what the rooms, shafts and volumes leave of it
	var voids: Array = []
	for id: Variant in room_m.keys():
		if not bool(ups[id]):
			voids.append(room_m[id])
	for sh: Dictionary in out["shafts"]:
		voids.append(Rect2(float(sh["x0"]), float(sh["y_bot"]), float(sh["x1"]) - float(sh["x0"]), -float(sh["y_bot"])))
	for g3: Dictionary in out["galleries"]:
		voids.append(Rect2(float(g3["x0"]), float(g3["y0"]), float(g3["x1"]) - float(g3["x0"]), float(g3["y1"]) - float(g3["y0"])))
	for sw: Dictionary in out["sewers"]:
		voids.append(Rect2(float(sw["x"]) - float(sw["hw"]), float(sw["y"]) - float(sw["hw"]), float(sw["hw"]) * 2.0, float(sw["hw"]) * 2.0))
	var feats: Array = sd.get("feats", [])
	if feats.is_empty():
		return
	var n_max: int = int(sd.get("feat_max", 5))
	var gap: Vector2 = sd.get("gap_m", Vector2(1.5, 4.0))
	var k: int = 0
	var last: int = -1
	for band: Vector2 in sd.get("bands", []):
		var by0: float = minf(band.x, band.y)
		var by1: float = maxf(band.x, band.y)
		for sp: Vector2 in free_spans(0.0, float(out["x1"]), by0, by1, voids, float(sd.get("pad_m", 0.6))):
			var x: float = sp.x + lerpf(gap.x, gap.y, u(seed, street, ["feat", k, "lead"])) * 0.5
			while k < n_max:
				var fi: int = int(u(seed, street, ["feat", k]) * float(feats.size()))
				if fi == last and feats.size() > 1:
					fi = (fi + 1) % feats.size()  # never the same work twice running
				var f: Dictionary = feats[fi]
				var wr: Vector2 = f.get("w_m", Vector2(3.0, 6.0))
				var w: float = lerpf(wr.x, wr.y, u(seed, street, ["feat", k, "w"]))
				var h: float = minf(float(f.get("h_m", 1.6)), by1 - by0)
				if x + w > sp.y:
					break
				var yc: float = lerpf(by0 + h * 0.5, by1 - h * 0.5, u(seed, street, ["feat", k, "y"]))
				match String(f.get("as", "gallery")):
					"sewer":
						var hw: float = h * 0.5
						out["sewers"].append({"x": x + hw, "y": yc, "hw": hw, "r": hw * 0.72, "len": float(f.get("len_m", 14.0))})
						w = h
					"cables":
						out["under_dress"]["cables"].append({"id": "sf%d" % k, "n": int(f.get("n", 4)), "x0": x, "x1": x + w, "y": yc - h * 0.5})
					_:
						out["galleries"].append({"x0": x, "x1": x + w, "y0": yc - h * 0.5, "y1": yc + h * 0.5,
							"depth": float(f.get("depth_m", 3.0)), "kind": String(f.get("kind", "pipe_gallery")),
							"style": String(f.get("style", "")), "form": "strata", "id": "sf%d" % k})
				last = fi
				k += 1
				x += w + lerpf(gap.x, gap.y, u(seed, street, ["feat", k, "gap"]))


static func _dress_under(out: Dictionary, bd: Dictionary, seed: int, street: String, room_m: Dictionary, ups: Dictionary) -> void:
	var x1: float = float(out["x1"])
	var voids: Array = []
	for id: Variant in room_m.keys():
		if not bool(ups[id]):
			voids.append(room_m[id])
	for sh: Dictionary in out["shafts"]:
		voids.append(Rect2(float(sh["x0"]), float(sh["y_bot"]), float(sh["x1"]) - float(sh["x0"]), -float(sh["y_bot"])))
	for g: Dictionary in out.get("galleries", []):
		voids.append(Rect2(float(g["x0"]), float(g["y0"]), float(g["x1"]) - float(g["x0"]), float(g["y1"]) - float(g["y0"])))
	for sw: Dictionary in out.get("sewers", []):
		voids.append(Rect2(float(sw["x"]) - float(sw["hw"]), float(sw["y"]) - float(sw["hw"]), float(sw["hw"]) * 2.0, float(sw["hw"]) * 2.0))
	var per_m: float = float(bd.get("rubble_per_m", 0.12))
	var k: int = 0
	for band: Vector2 in bd.get("rubble_bands", [Vector2(-0.9, -2.6)]):
		for sp: Vector2 in free_spans(0.0, x1, band.y, band.x, voids, 0.6):
			var n: int = int((sp.y - sp.x) * per_m)
			if n > 0:
				out["under_dress"]["rubble"].append({"id": "rb%d" % k, "n": n, "x0": sp.x, "x1": sp.y, "y0": band.x, "y1": band.y})
			k += 1
	k = 0
	var cys: Array = (bd.get("cable_ys", [-1.5]) as Array).duplicate()
	for cy: float in cys:
		for sp2: Vector2 in free_spans(0.0, x1, cy - 0.1, cy + 0.6, voids, 0.3):
			if sp2.y - sp2.x > 2.0:
				out["under_dress"]["cables"].append({"id": "cr%d" % k, "n": 2 + int(u(seed, street, ["cable", k]) * 3.0), "x0": sp2.x, "x1": sp2.y, "y": cy})
			k += 1
	k = 0
	for b: Dictionary in out["buildings"]:
		if bool(bd.get("lane_lock", false)):
			# PLU1 NR6 rule 3: a footing stands under each side of a building (never at a drawn place), unless the ground is dug
			for side in 2:
				var ex: float = float(b["x0"]) + float(bd.get("footing_inset_m", 1.0)) if side == 0 else float(b["x1"]) - float(bd.get("footing_inset_m", 1.0))
				if not _meets(Rect2(ex - 1.6, -2.4, 3.2, 2.4), voids):
					out["under_dress"]["foundations"].append({"id": "fd%d" % k, "x": ex, "y": -0.7})
					k += 1
			continue
		var fx: float = lerpf(float(b["x0"]) + 1.0, float(b["x1"]) - 1.0, u(seed, street, ["found", String(b["id"])]))
		if not _meets(Rect2(fx - 1.6, -2.4, 3.2, 2.4), voids) and u(seed, street, ["found", String(b["id"]), "k"]) < 0.5:
			out["under_dress"]["foundations"].append({"id": "fd%d" % k, "x": fx, "y": -0.7})
			k += 1
